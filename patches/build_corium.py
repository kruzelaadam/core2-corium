#!/usr/bin/env python3
"""Build a Corium Application image from an original Suunto Core 2 Application.

    python patches/build_corium.py --app Application_orig.bin --port 1_14_2 \
        --out Application-corium.bin [--version-text "Corium 1.2.0"] [--cave-at 0x5591C]

Reads every firmware address from patches/port_<ver>.py, copies the firmware
tables the patches extend (string table, formatter types, two menus, bottom
row) out of the input image into patches/gen/, assembles patches/corium.s
into a code cave appended after the image, rewrites the patch sites and
re-seals the image. Each patch site is checked against its expected
original value first, so a wrong port map fails loudly instead of building
a broken image. See Patches.md.

Needs the Arm GNU toolchain (arm-none-eabi-as/ld/objcopy/nm). Set
ARM_TOOLCHAIN to its bin directory if it is not on PATH.
"""
import argparse, binascii, bisect, hashlib, importlib.util, os, re, shutil, struct, subprocess, sys

LOAD = 0x12000
RESIDUE = 558161692            # crc32 of a sealed image (body + LE crc32 trailer)
MAGIC = 0xDA11C10C
HERE = os.path.dirname(os.path.abspath(__file__))
GEN = os.path.join(HERE, "gen")
sys.path.insert(0, HERE)
import kdata


def tool(name):
    d = os.environ.get("ARM_TOOLCHAIN",
                       "C:/Program Files (x86)/Arm GNU Toolchain arm-none-eabi/14.2 rel1/bin")
    exe = "arm-none-eabi-" + name + (".exe" if os.name == "nt" else "")
    p = os.path.join(d, exe)
    if os.path.exists(p):
        return p
    p = shutil.which(exe)
    if not p:
        sys.exit("arm-none-eabi-%s not found, set ARM_TOOLCHAIN" % name)
    return p


def load_port(ver):
    spec = importlib.util.spec_from_file_location("port", os.path.join(HERE, "port_%s.py" % ver))
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


def blenc(src, dst):
    """Thumb-2 BL at src calling dst."""
    off = (dst - (src + 4)) >> 1
    assert -(1 << 21) <= off < (1 << 21), "bl out of range"
    off &= 0x3FFFFF
    s = (off >> 21) & 1; i1 = (off >> 20) & 1; i2 = (off >> 19) & 1
    j1 = (1 - i1) ^ s; j2 = (1 - i2) ^ s
    return struct.pack("<HH", 0xF000 | (s << 10) | ((off >> 11) & 0x3FF),
                       0xD000 | (j1 << 13) | (j2 << 11) | (off & 0x7FF))


def check_pointers(img, src, cave, funcs):
    """No word we write may point at code with an even address: blx / a callback there is a HardFault."""
    out = subprocess.run([tool("nm"), "-n", "--special-syms", os.path.join(GEN, "corium.elf")],
                         check=True, capture_output=True, text=True).stdout
    marks = [(int(x[0], 16), x[2][:2]) for x in (l.split() for l in out.splitlines())
             if len(x) == 3 and x[2][:2] in ("$t", "$d")]
    code = [(a, marks[i + 1][0] if i + 1 < len(marks) else a) for i, (a, t) in enumerate(marks) if t == "$t"]
    assert len(code) > 100, "no mapping symbols"
    starts = [a for a, _ in code]
    entry = {int(x[0], 16) for x in (l.split() for l in out.splitlines())
             if len(x) == 3 and x[1] in "tT" and x[2][0] != "$"}
    entry = {a for a in entry if any(b <= a < e for b, e in code)} | {v for v in funcs.values() if isinstance(v, int)}
    syms = sorted((int(x[0], 16), x[2]) for x in (l.split() for l in out.splitlines())
                  if len(x) == 3 and x[2][0] != "$")
    tables = []                                        # packed numbers, no pointers: some of them can look like an address
    for name in ("kWmm", "kCities"):
        a0 = next(a for a, n in syms if n == name)
        tables.append((a0, next(a for a, _ in syms if a > a0)))
    bad = []
    for o in range(0, len(img.b) - 3, 4):
        va, w = LOAD + o, struct.unpack_from("<I", img.b, o)[0]
        if (o + 4 <= len(src) and src[o:o + 4] == img.b[o:o + 4]) or w & 1:
            continue
        if va >= cave and any(a <= va < e for a, e in code[max(0, bisect.bisect_right(starts, va) - 1):][:1]):
            continue                                   # an instruction, not data
        if w in entry and not any(a <= va < e for a, e in tables):
            bad.append("0x%X -> 0x%X" % (va, w))
    assert not bad, "pointers to code without the Thumb bit: " + ", ".join(bad)


class Image:
    def __init__(self, data):
        self.b = bytearray(data)

    def u32(self, va):
        return struct.unpack_from("<I", self.b, va - LOAD)[0]

    def u16(self, va):
        return struct.unpack_from("<H", self.b, va - LOAD)[0]

    def raw(self, va, n):
        return bytes(self.b[va - LOAD:va - LOAD + n])

    def cstr(self, va):
        o = va - LOAD
        if not 0 <= o < len(self.b):
            return None
        e = self.b.find(b"\0", o)
        return self.b[o:e].decode("latin1")

    def put(self, va, val, old, what):
        cur = self.u32(va)
        assert cur == old, "%s @0x%X: found 0x%X, expected 0x%X" % (what, va, cur, old)
        struct.pack_into("<I", self.b, va - LOAD, val)

    def put16(self, va, val, old, what):
        cur = self.u16(va)
        assert cur == old, "%s @0x%X: found 0x%04X, expected 0x%04X" % (what, va, cur, old)
        struct.pack_into("<H", self.b, va - LOAD, val)

    def putraw(self, va, new, old, what):
        assert self.raw(va, len(old)) == old, "%s @0x%X: found %s" % (what, va, self.raw(va, len(old)).hex())
        self.b[va - LOAD:va - LOAD + len(new)] = new

    def putbl(self, va, dst, olddst, what):
        assert self.raw(va, 4) == blenc(va, olddst), "%s @0x%X is not bl 0x%X" % (what, va, olddst)
        self.b[va - LOAD:va - LOAD + 4] = blenc(va, dst)


def alt_std(p):
    """standard atmosphere altitude in m, p in 0.1 hPa"""
    return 44330.8 * (1 - (p / 10132.5) ** 0.190263)


def alt_eval(tab, p):
    """firmware altitude formula for pressure p (0.1 hPa) with segment table tab [(slope, b1, base)]"""
    idx = min((p - 2500) // 500, len(tab) - 1)
    slope, _, base = tab[idx]
    v = (base - (slope * p + 50) // 100) & 0xFFFF
    return v - 0x10000 if v & 0x8000 else v


def alt_extend(orig, n_total):
    """keep the stock 16 segments, add segments 16..n_total-1 (50 hPa each) fitted to the standard atmosphere"""
    tab = [struct.unpack_from("<BBH", orig, 4 * i) for i in range(len(orig) // 4)]
    for k in range(len(tab), n_total):
        p0 = 2500 + 500 * k
        ps = range(p0, p0 + 500)
        slope = round((alt_std(p0) - alt_std(p0 + 500)) / 5)       # m per 0.1 hPa, x100
        assert 0 < slope < 256
        base = round(sum(alt_std(p) + (slope * p + 50) // 100 for p in ps) / len(ps))
        tab.append((slope, 0, base & 0xFFFF))
        err = max(abs(alt_eval(tab, p) - alt_std(p)) for p in ps)
        assert err < 5, "altitude segment %d error %.1f m" % (k, err)
    return b"".join(struct.pack("<BBH", *e) for e in tab)


MENUS = (("TONES", "TONES_VIEW"), ("CMP", "CMP_VIEW"), ("GEN", "GEN_VIEW"), ("GENA", "GENA_VIEW"),
         ("AB", "AB_VIEW"), ("REF", "REF_VIEW"), ("TOOLS", "TOOLS_VIEW"), ("STEP", "STEP_VIEW"))
ALT_P_MAX = 20500                                            # 2050 hPa: the sensor word (hPa*4096, 24-bit signed) ends at 2048 hPa = std -6351 m
VIEW_STACK_NEW, VIEW_MAX = 0x2001DC40, 10                    # view stack: upper SRAM behind NX_RAM (not cleared by boot_f), factory 7 views
# factory menu items the folders pick by index (corium_j.s)
FACTORY_ITEMS = {
    "gen": ("About", "Update", "Time-date", "Sunrise", "Language", "Units", "Step", "Reset settings"),
    "td": ("Time", "Dual time", "Date"), "disp": ("Light button", "Raise to wake", "Light color"),
    "ab": ("Reference", "Storm alarm"), "cmp": ("Calibration", "Declination"),
}
ALT_MIN_M = -9999                                            # altitude display floor (stock -500 m)


# Apps > Converter: quantity, units and their size in a common base unit (temperature: handled in the code)
UNITS = [
    ("Length", [("m", 1), ("ft", .3048), ("km", 1000), ("mi", 1609.344), ("NM", 1852), ("yd", .9144), ("in", .0254), ("cm", .01), ("mm", .001)]),
    ("Mass", [("kg", 1), ("lb", .45359237), ("g", .001), ("oz", .028349523125), ("t", 1000), ("st", 6.35029318)]),
    ("Temperat.", [("\x81C", None), ("\x81F", None), ("K", None)]),
    ("Speed", [("km/h", 1 / 3.6), ("m/s", 1), ("kn", 1852 / 3600), ("mph", .44704), ("m/h", 1 / 3600), ("ft/m", .3048 / 60)]),
    ("Pressure", [("hPa", 100), ("mmHg", 133.322387415), ("inHg", 3386.389), ("bar", 1e5), ("psi", 6894.757293168), ("atm", 101325), ("kPa", 1000), ("Pa", 1)]),
    ("Volume", [("l", 1), ("gal", 3.785411784), ("ml", .001), ("floz", .0295735295625), ("cup", .2365882365), ("pt", .473176473), ("dl", .1), ("m3", 1000), ("ft3", 28.316846592)]),
    ("Area", [("m2", 1), ("ft2", .09290304), ("ha", 1e4), ("ac", 4046.8564224), ("km2", 1e6), ("mi2", 2589988.110336), ("a", 100)]),
    ("Energy", [("kJ", 1000), ("kcal", 4184), ("J", 1), ("Wh", 3600), ("kWh", 3.6e6), ("BTU", 1055.05585262)]),
    ("Power", [("W", 1), ("hp", 745.6998715822702), ("kW", 1000), ("PS", 735.49875)]),
    ("Force", [("N", 1), ("kgf", 9.80665), ("lbf", 4.4482216152605), ("kN", 1000)]),
    ("Time", [("min", 60), ("h", 3600), ("s", 1), ("day", 86400), ("wk", 604800), ("yr", 31557600)]),
    ("Angle", [("\x81", 1), ("mil", 360 / 6400), ("rad", 57.29577951308232), ("grad", .9), ("'", 1 / 60)]),
]


def factor(x):
    """x = m * 10^e, m = 6 digits -> m | (e + 64) << 24"""
    e = -40
    while round(x / 10.0 ** e) > 999999:
        e += 1
    m = round(x / 10.0 ** e)
    assert 100000 <= m <= 999999 and -64 < e < 64
    return m | (e + 64) << 24


def units_inc():
    o, strs = ["    .equ CV_CATS, %d" % len(UNITS), "cvCats:"], []
    for i, (name, us) in enumerate(UNITS):
        o.append("    .word cvN%d, cvU%d, %s, %d" % (i, i, "0" if us[0][1] is None else "cvF%d" % i, len(us)))
        strs.append('cvN%d: .asciz "%s"' % (i, name))
    for i, (name, us) in enumerate(UNITS):
        o.append("cvU%d: .word " % i + ", ".join("cvS%d_%d" % (i, k) for k in range(len(us))))
        strs += ["cvS%d_%d: .byte %s, 0" % (i, k, ", ".join(str(ord(c)) for c in u)) for k, (u, _) in enumerate(us)]
        if us[0][1] is not None:
            o.append("cvF%d:" % i)
            for _, a in us:
                o.append("    .word " + ", ".join("0x%08X" % factor(a / b) for _, b in us))
    return "@ generated by build_corium.py (UNITS), do not edit\n" + "\n".join(o + strs) + "\n    .align 2\n"


MOON_LON = [(6.288774, 0, 0, 1, 0), (1.274027, 2, 0, -1, 0), (0.658314, 2, 0, 0, 0), (0.213618, 0, 0, 2, 0),
            (-0.185116, 0, 1, 0, 0), (-0.114332, 0, 0, 0, 2), (0.058793, 2, 0, -2, 0), (0.057066, 2, -1, -1, 0),
            (0.053322, 2, 0, 1, 0), (0.045758, 2, -1, 0, 0), (-0.040923, 0, 1, -1, 0), (-0.034720, 1, 0, 0, 0),
            (-0.030383, 0, 1, 1, 0)]                          # Meeus: degrees, multiples of D, M, M', F
MOON_LAT = [(5.128122, 0, 0, 0, 1), (0.280602, 0, 0, 1, 1), (0.277693, 0, 0, 1, -1), (0.173237, 2, 0, 0, -1),
            (0.055413, 2, 0, -1, 1), (0.046271, 2, 0, -1, -1), (0.032573, 2, 0, 0, 1)]


def polaris(year):
    """mean right ascension and distance from the pole in degrees at the start of the year (precession, proper motion)"""
    from math import radians as r, degrees as d, sin, cos, atan2, hypot
    t = (year - 2000) / 100
    ra = 37.95456067 + 0.04422 / 3600 / cos(r(89.26410897)) * (year - 2000)
    de = 89.26410897 - 0.01175 / 3600 * (year - 2000)
    z0 = (2306.2181 * t + 0.30188 * t * t + 0.017998 * t ** 3) / 3600
    z = (2306.2181 * t + 1.09468 * t * t + 0.018203 * t ** 3) / 3600
    th = (2004.3109 * t - 0.42665 * t * t - 0.041833 * t ** 3) / 3600
    a = cos(r(de)) * sin(r(ra + z0))
    b = cos(r(th)) * cos(r(de)) * cos(r(ra + z0)) - sin(r(th)) * sin(r(de))
    return (d(atan2(a, b)) + z) % 360, d(hypot(a, b))


def astro_inc():
    """sky constants: angles in 2^-32 turns, time from 2000-01-01 0 h UTC (d = -0.5 against J2000.0)"""
    turn = lambda x: round(x / 360 * 2 ** 32) & 0xFFFFFFFF

    def lin(name, a0, rate):
        return "%s .word 0x%08X, 0x%08X, 0x%08X" % (name, turn(a0 - rate / 2), turn(rate), round(rate / 360 * 2 ** 32 / 86400))

    r0, _ = polaris(2027)
    r1, _ = polaris(2037)
    rate = (r1 - r0) / 3652.5
    o = [lin("asGmst:", 280.46061837, 360.98564736629), lin("asMoonL:", 218.3164477, 13.17639648),
         lin("asMoon:", 297.8501921, 12.19074912), lin("", 357.5291092, 0.98560028),
         lin("", 134.9633964, 13.06499295), lin("", 93.2720950, 13.22935024),
         lin("asPolRa:", r0 - rate * (27 * 365.25 - 0.5), rate),
         "    .equ AS_POLP, %d" % round(polaris(2031)[1] * 100), "    .equ AS_CE, 15032", "    .equ AS_SE, 6516"]
    for name, tab in (("Lon", MOON_LON), ("Lat", MOON_LAT)):
        o.append("as%s:" % name)
        for c, *m in tab:
            o.append("    .word %d\n    .byte %s" % (round(c / 360 * 2 ** 32 / 16384), ", ".join(str(x & 255) for x in m)))
        o.append("    .equ AS_N%s, %d" % (name.upper(), len(tab)))
    return "@ generated by build_corium.py, do not edit\n    .align 2\n" + "\n".join(o) + "\n"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--app", required=True, help="original sealed Application image")
    ap.add_argument("--port", default="1_14_2")
    ap.add_argument("--out", required=True)
    ap.add_argument("--version-text", default="Corium 1.2.0")
    ap.add_argument("--cave-at", type=lambda x: int(x, 0), help="force cave address (default: end of image)")
    a = ap.parse_args()
    P = load_port(a.port)
    F, D, R, I, S = P.FUNC, P.DATA, P.RAM, P.IDS, P.SITE

    src = open(a.app, "rb").read()
    assert binascii.crc32(src) & 0xFFFFFFFF == RESIDUE, "input is not a sealed Application"
    img = Image(src[:-4])                                    # body without trailer
    hdr = lambda o: struct.unpack_from("<I", src, o)[0]
    assert hdr(0x1C) == MAGIC == hdr(0x28), "Application magic missing"
    assert hdr(0x24) == LOAD + len(src) - 4, "end pointer @0x24 mismatch"
    assert hdr(0x34) == P.FW_VERSION_WORD, "version word 0x%08X, port map is for 0x%08X" % (hdr(0x34), P.FW_VERSION_WORD)

    # ---- patch 1: "Tool" -> "Tools" (in-slot, the slot has trailing zeros) ----
    t = S["TOOL_STR"]
    assert img.raw(t, 6) == b"Tool\0\0", "Tool label slot @0x%X" % t
    img.b[t + 4 - LOAD] = ord("s")

    # ---- extract the tables the patches extend ----
    os.makedirs(GEN, exist_ok=True)
    bound_insn = img.u16(S["STR_BOUND"])
    assert bound_insn & 0xFF00 == 0x3200, "getString bound is not 'adds r2,#imm'"
    str_n = 255 + (bound_insn & 0xFF)
    str_tab = img.u32(S["STR_LIT"])
    types_tab = img.u32(S["TYPES_LIT"])
    types_n = img.raw(img.u32(S["TYPECNT_LIT"]), 1)[0]
    td_items, td_cnt = img.u32(S["TD_VIEW"] - 12), img.u32(S["TD_VIEW"] - 8)
    td_n, td_cur = img.u32(td_cnt), img.u32(td_cnt + 4)
    ds_items, ds_cnt = img.u32(S["DISP_VIEW"] - 12), img.u32(S["DISP_VIEW"] - 8)
    ds_n, ds_cur = img.u32(ds_cnt), img.u32(ds_cnt + 4)
    low_list, low_n = img.u32(S["LOWER_PANEL"]), img.u32(S["LOWER_PANEL"] + 4)
    for lit in S["LOWER_LITS"]:
        assert img.u32(lit) == low_list, "bottom-row literal @0x%X" % lit
    for va in S["LOWER_N_IMMS"]:
        assert img.u16(va) & 0xFF == low_n, "bottom-row count imm @0x%X" % va
    tables = {
        "strtab.bin": img.raw(str_tab, str_n * 4),
        "types.bin": img.raw(types_tab, types_n * 4),
        "td_items.bin": img.raw(td_items, td_n * 12),
        "ax_excl.bin": struct.pack("<%dI" % (len(D["AX_EXCL"]) + 1), *D["AX_EXCL"], 0),
        "disp_items.bin": img.raw(ds_items, ds_n * 12),
        "lower_list.bin": img.raw(low_list, low_n * 4),
        "alti_rows.bin": img.raw(img.u32(D["ALTI_ROWS"]), 5 * 4),
        "baro_rows.bin": img.raw(img.u32(D["BARO_ROWS"]), 5 * 4),
        "dive_rows.bin": img.raw(img.u32(D["DIVE_ROWS"]), 3 * 4),
    }
    menus = {}
    for key, view in MENUS:
        items, cnt = img.u32(S[view] - 12), img.u32(S[view] - 8)
        menus[key] = (items, cnt, img.u32(cnt), img.u32(cnt + 4))
        tables["%s_items.bin" % key.lower()] = img.raw(items, menus[key][2] * 12)
    # General: both variants get the list with Update, without Sync App (its view stays in the firmware)
    ga = tables["gena_items.bin"]
    keep_ = b"".join(ga[k:k + 12] for k in range(0, len(ga), 12) if struct.unpack_from("<I", ga, k + 8)[0] != D["VIEW_SYNC"])
    assert len(ga) - len(keep_) == 12 and struct.pack("<I", D["VIEW_OTA"]) in keep_, "General items"
    assert tables["gen_items.bin"] == b"".join(ga[k:k + 12] for k in range(0, len(ga), 12)
                                               if struct.unpack_from("<I", ga, k + 8)[0] != D["VIEW_OTA"]), "General variants"
    for key in ("GEN", "GENA"):
        tables["%s_items.bin" % key.lower()] = keep_
        menus[key] = menus[key][:2] + (len(keep_) // 12, menus[key][3])
    for key, names in FACTORY_ITEMS.items():
        t = tables[key + "_items.bin"]
        assert tuple(img.cstr(img.u32(str_tab + 4 * struct.unpack_from("<I", t, k + 4)[0])) for k in range(0, len(t), 12)) == names, key + " items"
    # 3 alarms: the Alarm menu copies the Tones menu children (menu handler + frame, keys, arrows)
    tch = img.u32(S["TONES_VIEW"] + 4)
    assert img.u32(S["TONES_VIEW"] + 8) & 0xFF == 5 and img.u32(tch + 8) == S["TONES_VIEW"] - 12, "Tones menu children"
    hnd_menu = img.u32(tch)
    tables["menu_children.bin"] = img.raw(tch + 12, 48)
    mk = img.u32(tch + 12 + 12 + 8)                          # menu keys child {table, n}
    assert img.u32(tch + 12 + 12) == D["HND_KEYS"] and img.u32(mk + 4) == 5, "menu keys child"
    mkt = img.u32(mk)
    assert [img.u32(mkt + 8 * k + 4) for k in range(5)] == [0x41, 0x49, 0x51, 0x59, 0x5C], "menu key codes"
    tables["menu_keys.bin"] = img.raw(mkt, 40)
    # Tools: Tool, Countdown, Stopwatch, Alarm, Settings -> + Flashlight, Apps before Settings
    ti, tc = menus["TOOLS"][:2]
    assert menus["TOOLS"][2] == 5 and ti + 36 == S["TOOLS_ALARM"], "Tools items"
    tables["tools_head.bin"] = img.raw(ti, 36)
    tables["tools_tail.bin"] = img.raw(ti + 48, 12)
    # North: the declination sign load in the heading calculation
    assert img.raw(S["DECL_SIGN"], 4) == bytes.fromhex("0f203056") and img.u16(S["DECL_SIGN"] + 4) == 0x8A31, "declination sign"
    ta = S["TOOLS_ALARM"]
    assert img.u32(ta) == D["HND_OPEN"] and img.u32(ta + 4) == I["STR_ALARM"], "Tools Alarm item"
    al_view = img.u32(ta + 8)
    fp = S["AL_FREQ_PANEL"]
    assert img.u32(fp + 8) == I["FLD_AL_FREQ"], "alarm repeat panel field"
    fd = img.u32(fp + 12)
    assert img.u32(fd) == 0x307 and struct.unpack("<HHH", img.raw(img.u32(fd + 4), 6)) == \
        (I["STR_ONCE"], I["STR_EVERYDAY"], I["STR_WEEKDAYS"]), "alarm repeat list"
    tables["al_freq_sty.bin"] = img.raw(fd + 8, 8)
    # Developer: the factory test menu items (count lives in RAM, so count the HND_OPEN records)
    test_items = img.u32(S["TEST_VIEW"] - 12)
    test_n = 0
    while img.u32(test_items + 12 * test_n) == D["HND_OPEN"]:
        test_n += 1
    assert test_n == 12, "test menu items %d" % test_n
    tables["test_items.bin"] = img.raw(test_items, test_n * 12)
    assert img.u32(D["VIEW_DEBUG"] + 8) & 0xFF == 6, "debug view"
    # Fade / Alarm light / underline / Zulu hook sites
    for va in S["BL_LIGHT_UPD"]:
        assert img.raw(va, 4) == blenc(va, F["LIGHT_UPD"]), "light update call @0x%X" % va
    assert img.raw(S["BL_AL_LIGHT"], 4) == blenc(S["BL_AL_LIGHT"], F["LIGHT_ON"]), "alarm light call"
    assert img.u32(S["PWM_VEC"]) == F["PWM_ISR"] | 1, "PWM vector"
    assert img.raw(S["BL_LROW_HIDE"], 4) == blenc(S["BL_LROW_HIDE"], F["LROW_HIDE"]), "bottom-row hide call"
    assert img.raw(S["BL_TIME_DISPATCH"], 4) == blenc(S["BL_TIME_DISPATCH"], F["TIME_DISPATCH"]), "time dispatch call"
    assert img.u32(S["CLOCK_FRAME"]) == D["PNL_TIME_FRAME"], "watch-face frame child"
    assert img.raw(S["BL_AB_NOTIFY"], 4) == blenc(S["BL_AB_NOTIFY"], F["NOTIFY"]) and img.u16(S["BL_AB_NOTIFY"] - 2) == 0x2045, \
        "profile notify"
    assert img.raw(F["AL_MIN_OBS"], 10) == bytes.fromhex("80b50948007800280bd0"), "alarm minute observer body"
    assert img.u16(S["AL_DISMISS_BNE"]) == 0xD106, "alarm dismiss branch"
    alt_tab = img.u32(S["ALT_TAB_LIT"])
    assert img.u32(S["ALT_RANGE_LIT"]) == 8300, "altitude range literal"
    assert img.u16(S["ALT_IDX_CMP"]) == 0x2910 and img.u16(S["ALT_IDX_MAX"]) == 0x200F, "altitude clamp"
    alt_n = (ALT_P_MAX - 2500) // 500
    tables["alt_tab.bin"] = alt_extend(img.raw(alt_tab, 64), alt_n)
    rtw_data = img.u32(S["RTW_OPT_PANEL"] + 12)
    assert img.u32(S["RTW_OPT_PANEL"] + 8) == I["FLD_RTW"], "Raise to wake option field"
    assert img.u32(rtw_data) == 0x207, "Raise to wake option is not a 2-entry string list"
    assert struct.unpack("<HH", img.raw(img.u32(rtw_data + 4), 4)) == (I["STR_OFF"], I["STR_CUSTOM"]), \
        "Raise to wake option strings"
    tables["rtw_tail.bin"] = img.raw(rtw_data + 8, 8)
    # 1.2.2: battery fields, last About screen, dual time "D", trend / frame selects
    ft = D["FIELD_TAB"]
    e_b, e_v, e_c = (ft + 12 * I[k] for k in ("FLD_BATT", "FLD_BATT_V", "FLD_CRIT"))
    assert img.u32(e_b) == 1 and img.u32(e_b + 8) == R["BATT_LOW"], "battery board field"
    assert img.u32(e_v) == 1 and img.u32(e_v + 8) == R["BATT_LOW"], "battery level field"
    assert img.u32(e_c) == 2, "spare field for the last battery segment"
    bl_p = D["PNL_BATT_LOW"]
    assert img.u32(bl_p) == 0 and img.u32(bl_p + 8) == I["FLD_BATT"], "battery low panel"
    for va in S["BATT_LOW_REFS"]:
        assert img.u32(va) == bl_p and img.u32(va - 8) == D["HND_PANEL"], "battery low child @0x%X" % va
    ana = D["VIEW_ANATEL"]
    ana_ch = img.u32(ana + 4)
    assert img.u32(ana + 8) == 0x1E07, "last About view"
    ana_k = [img.u32(ana_ch + 12 * k + 8) for k in range(7) if img.u32(ana_ch + 12 * k) == D["HND_KEYS"]]
    assert len(ana_k) == 1, "last About view keys"
    ana_kref = ana_k[0]
    ana_kt = img.u32(ana_kref)
    assert img.u32(ana_kref + 4) == 4 and [img.u32(ana_kt + 8 * k + 4) for k in range(4)] == [0x59, 0x5C, 0x41, 0x4F], \
        "last About key table"
    tables["ana_children.bin"] = img.raw(ana_ch, 7 * 12)
    tables["ana_keys.bin"] = img.raw(ana_kt, 32)
    dt_d = img.u32(D["PNL_DT"] + 12)
    assert img.u32(dt_d) == 10, "dual time panel data"
    dt_o = img.u32(dt_d + 4)
    dt_s = img.u32(str_tab + 4 * img.u32(dt_o))
    assert img.u32(dt_o + 8) == 3 and img.raw(dt_s, 8) == b"%0:%1%2\0", "dual time template"
    tp = D["PNL_BARO_TREND"]
    assert img.u32(tp) == 3 and img.u32(tp + 12) == 3 and img.u32(tp + 20) == R["AB_STATE"], "trend select"
    assert img.u32(S["CLOCK_TREND"]) == tp, "watch-face trend child"
    assert img.u32(S["ALTI_TREND"]) == tp, "ALTI mode trend child"
    for va, fr in zip(S["MODE_FRAMES"], ("PNL_ALTI_FRAME", "PNL_BARO_FRAME", "PNL_COMP_FRAME", "PNL_DIVE_FRAME")):
        assert img.u32(va) == D[fr], "mode frame child @0x%X" % va
    lv = S["LOCK_VIEW_CMP"]
    assert img.u16(lv) & 0xFF00 == 0x4900 and img.u16(lv + 2) == 0x4288 and \
        img.u32(((lv + 4) & ~3) + 4 * (img.u16(lv) & 0xFF)) == D["VIEW_SNOOZE"], "key-lock view check"
    for k in ("PNL_TEMP", "PNL_BGRAPH"):
        assert img.u32(D[k]) in (0, 2), k
    # ---- stopwatch laps: appStopWatchView lower panel (time) and key table ----
    swc = img.u32(D["VIEW_SW"] + 4)
    sw_low = sw_keys = None
    for i in range(10):
        h, dat = img.u32(swc + 12 * i), img.u32(swc + 12 * i + 8)
        if h == D["HND_KEYS"] and sw_keys is None:
            sw_keys = swc + 12 * i + 8
        elif h == D["HND_PANEL"] and img.u32(dat) == 2 and img.cstr(img.u32(dat + 4)) == "appStopWatchLowerPanel":
            sw_low = swc + 12 * i + 8
    assert sw_low and sw_keys, "appStopWatchView children"
    swl = img.u32(sw_low)
    assert img.u32(swl + 12) == 2, "stopwatch lower panel count"
    sw_arrows, sw_tpnl = img.u32(img.u32(swl + 8)), img.u32(img.u32(swl + 8) + 4)
    assert img.cstr(img.u32(sw_tpnl + 4)) == "appTimeShortcutPanel", "stopwatch bottom time panel"
    skr = img.u32(sw_keys)
    skt, skn = img.u32(skr), img.u32(skr + 4)
    sk = {}
    keep = b""
    for i in range(skn):
        fn, code = img.u32(skt + 8 * i), img.u32(skt + 8 * i + 4)
        if code in (0x01, 0x04, 0x59):
            sk[code] = fn
        else:
            if code == 0x41:
                sk[code] = fn                                # UP start / stop stays, hold UP stops through it
            keep += img.raw(skt + 8 * i, 8)
            assert code not in (0x44, 0x49, 0x51), "stopwatch already handles NEXT/DOWN/hold UP"
    assert set(sk) == {0x01, 0x04, 0x41, 0x59}, "stopwatch enter/exit/UP/BACK keys"
    tables["sw_keys.bin"] = keep
    # ---- countdown repeat: screen title, key table (+ hold UP, UP wrapper) ----
    cup = D["PNL_CD_UPPER"]
    assert img.u32(cup) == 2 and img.u32(cup + 12) == 3, "countdown top container"
    cul = img.u32(cup + 8)
    assert img.u32(cul) == D["PNL_CD_TITLE"], "countdown title panel"
    cts = img.u32(D["PNL_CD_TITLE"] + 8)
    assert img.u32(D["PNL_CD_TITLE"]) == 1 and img.u16(cts + 2) == I["STR_COUNTDOWN"], "countdown title label"
    ckr = S["CD_KEYS_REF"]
    ckt, ckn = img.u32(ckr), img.u32(ckr + 4)
    ck = {}
    ckeep = b""
    for i in range(ckn):
        fn, code = img.u32(ckt + 8 * i), img.u32(ckt + 8 * i + 4)
        assert code != 0x44, "countdown already handles hold UP"
        if code in (0x41, 0x59):                           # UP / BACK go through own wrappers
            ck[code] = fn
        else:
            ckeep += img.raw(ckt + 8 * i, 8)
    assert set(ck) == {0x41, 0x59}, "countdown UP / BACK keys"
    tables["cd_keys.bin"] = ckeep
    for va, fn in ((S["BL_CD_TSTOP"], F["TIMER_STOP"]), (S["BL_CD_STOP"], F["CD_STOP"]), (S["BL_CD_RELOAD"], F["CD_RELOAD"])):
        assert img.raw(va, 4) == blenc(va, fn), "countdown end call @0x%X" % va
    assert img.u32(((S["BL_CD_TSTOP"] - 2 + 4) & ~3) + 4 * (img.u16(S["BL_CD_TSTOP"] - 2) & 0xFF)) == F["CD_TICK"] | 1, \
        "countdown timer id"
    # 1.7.3: watch-face steps view (container, graph, keys), date select of the top band
    stc = img.u32(D["VIEW_STEP"] + 4)
    assert img.u32(D["VIEW_STEP"] + 8) == 3 and [img.u32(stc + 12 * k) for k in range(3)] == [D["HND_PANEL"], D["HND_PANEL"], D["HND_KEYS"]], "step view"
    st_graph, st_keys = img.u32(stc + 20), img.u32(stc + 32)
    dts_ = D["PNL_DATE_TOP"]
    assert img.u32(dts_) == 3 and img.u32(dts_ + 12) == 2 and img.u32(dts_ + 20) == R["DATE_FMT"], "date select"
    assert low_list and img.u32(low_list + 12) == D["VIEW_STEP"], "bottom row 3 = steps"
    # text argument type 9 (weekday): {9, index ptr, halfword string table, count}; take the factory object whole
    wd_arg = [o for o in range(LOAD, LOAD + len(img.b) - 16, 4) if img.u32(o) == 9 and img.u32(o + 4) == R["WEEKDAY"]]
    assert len(wd_arg) == 1, "weekday object"
    wd_arg = wd_arg[0]
    assert img.u32(wd_arg + 12) == 7 and not img.u32(wd_arg + 8) & 1 and LOAD < img.u32(wd_arg + 8) < wd_arg, "weekday object"
    for k, v in tables.items():
        open(os.path.join(GEN, k), "wb").write(v)

    equ = dict(F); equ.update(D); equ.update(R); equ.update(I)
    # reset code: ldr r0,=SystemInit ; blx r0 ; ldr r0,=cstartup ; bx r0
    rst = img.u32(LOAD + 4) & ~1
    assert [img.u16(rst + 2 * k) for k in range(4)] == [0x4801, 0x4780, 0x4801, 0x4700], "reset code"
    sys_init = img.u32(rst + 8)
    assert sys_init & 1 and LOAD < sys_init < rst, "SystemInit"
    gi = struct.unpack("<24I", tables["gen_items.bin"])       # General: Sunrise and Language move into our folders
    ci = struct.unpack("<6I", tables["cmp_items.bin"])
    equ.update(SUNL_VIEW=gi[11], LANG_STR=gi[13], DECL_STR=ci[4], DECL_VIEW=ci[5], GET_STR=F["GET_STR"])
    assert VIEW_STACK_NEW == 0x2001D900 + 0x340, "early_init clears NX_RAM and the view stack in one go"
    equ.update(VIEW_STACK=VIEW_STACK_NEW, VIEW_MAX=VIEW_MAX)
    equ.update(SYS_INIT=sys_init)
    equ.update(WD_ARG=wd_arg, STR_N=str_n, TYPES_N=types_n, TYPE0_RENDER=img.u32(types_tab) & ~1,
               TD_N=td_n, TD_CURSOR=td_cur, DISP_N=ds_n, DISP_CURSOR=ds_cur, LOWER_N=low_n,
               TONES_N=menus["TONES"][2], TONES_CURSOR=menus["TONES"][3],
               CMP_N=menus["CMP"][2], CMP_CURSOR=menus["CMP"][3], HND_MENU=hnd_menu,
               GEN_N=menus["GEN"][2], GEN_CURSOR=menus["GEN"][3],
               GENA_N=menus["GENA"][2], GENA_CURSOR=menus["GENA"][3], TEST_N=test_n,
               AB_N=menus["AB"][2], AB_CURSOR=menus["AB"][3],
               REF_N=menus["REF"][2], REF_CURSOR=menus["REF"][3],
               STEP_N=menus["STEP"][2], STEP_CURSOR=menus["STEP"][3], TYPE9_RENDER=img.u32(types_tab + 36) & ~1,
               PNL_STEP_GRAPH=st_graph, STEP_KEYS=st_keys,
               TOOLS_N=menus["TOOLS"][2], TOOLS_CURSOR=menus["TOOLS"][3],
               BLOW_NAME=img.u32(bl_p + 4), BLOW_DATA=img.u32(bl_p + 12), DT_ARGS=img.u32(dt_o + 4),
               TREND_NAME=img.u32(tp + 4), TREND_LIST=img.u32(tp + 8),
               ANA_K_BACK=img.u32(ana_kt), ANA_K_TOP=img.u32(ana_kt + 8),
               LROW_EN=img.u32(S["LOWER_PANEL"] + 12), LOG_ARRI=img.u32(S["BACK_ARR_PNL"] + 16), UP_ICON_PNL=S["UP_ICON_PNL"],
               UPI_PLAY1=img.u32(S["UP_ICON_LIST"] + 8), UPI_PAUSE1=img.u32(S["UP_ICON_LIST"] + 16),
               UPI_PLAY2=img.u32(S["UP_ICON_LIST"] + 24), UPI_PAUSE2=img.u32(S["UP_ICON_LIST"] + 32), LOWER_PNL=S["LOWER_PANEL"],
               SW_ARROWS=sw_arrows, SW_TIME_PNL=sw_tpnl, SW_K_EXIT=sk[0x04] & ~1, SW_K_BACK=sk[0x59] & ~1,
               SW_K_ENTER=sk[0x01] & ~1, SW_K_UP=sk[0x41] & ~1,
               FLD_DATE=img.u32(img.u32(img.u32(D["PNL_DATE_TOP"] + 8)) + 8), CD_UP_ICON=img.u32(cul + 4), CD_UP_ARROW=img.u32(cul + 8), CD_K_UP=ck[0x41] & ~1, CD_K_BACK=ck[0x59] & ~1,
               CD_KEYS_N=len(ckeep) // 8,
               SW_KEYS_N=len(keep) // 8)
    names = {}                                                  # one name = one address: the maps are merged for the sources
    for k, v in re.findall(r'^    "(\w+)":\s*(0x[0-9A-Fa-f]+|\d+)\s*,', open(os.path.join(HERE, "port_%s.py" % a.port), encoding="utf8").read(), re.M):
        assert names.setdefault(k, int(v, 0)) == int(v, 0), "port name %s has two values" % k
    with open(os.path.join(GEN, "port.inc"), "w") as f:
        f.write("@ generated by build_corium.py from port_%s.py, do not edit\n" % a.port)
        for k, v in equ.items():
            if isinstance(v, list):
                continue
            f.write("    .equ %-16s 0x%X\n" % (k + ",", v))
    with open(os.path.join(GEN, "units.inc"), "w") as f:
        f.write(units_inc())
    with open(os.path.join(GEN, "astro.inc"), "w") as f:
        f.write(astro_inc())
    assert img.u32(S["FONT0_PTR"]) == S["FONT0"], "font 0"
    kdata.write(GEN, img.raw(S["FONT0"], (0x98 - 0x21) * 5), 0x21, 5)
    with open(os.path.join(GEN, "kport.h"), "w") as f:
        f.write("/* generated by build_corium.py, do not edit */\n")
        for k, v in list(equ.items()) + [("KR", 0x2001DC80), ("KR_SIZE", 0x100), ("GE_SUN", 27), ("LROW_N", 20)]:
            if not isinstance(v, list):
                f.write("#define A_%s 0x%Xu\n" % (k, v))
    with open(os.path.join(GEN, "version.inc"), "w") as f:
        f.write('    .asciz "%s"\n' % a.version_text.replace('"', ''))

    # ---- assemble and link the cave ----
    body_end = LOAD + len(img.b)
    cave = a.cave_at if a.cave_at else (body_end + 3) & ~3
    assert cave >= body_end and cave % 4 == 0
    img.b += b"\xA5" * (cave - body_end)                     # non-erase filler, never 0xFF/0x00
    obj, elf, binf = (os.path.join(GEN, "corium" + e) for e in (".o", ".elf", ".bin"))
    subprocess.check_call([tool("as"), "-mcpu=cortex-m0plus", "-mthumb", "-I", HERE,
                           "-o", obj, os.path.join(HERE, "corium.s")], cwd=HERE)
    kobj, kdat, czs, czo = (os.path.join(GEN, x) for x in ("corium_k.o", "kdata.o", "corium_cz.s", "corium_cz.o"))
    cc = [tool("gcc"), "-c", "-Os", "-mcpu=cortex-m0plus", "-mthumb", "-ffreestanding", "-std=gnu11", "-Wall", "-Wextra",
          "-Werror", "-fno-common", "-fno-tree-loop-distribute-patterns", "-I", HERE]
    subprocess.check_call(cc + ["-o", kobj, os.path.join(HERE, "corium_k.c")])
    subprocess.check_call(cc + ["-o", kdat, os.path.join(GEN, "kdata.c")])
    for o in (kobj, kdat):
        for l in subprocess.check_output([tool("size"), "-A", o], text=True).splitlines():
            p = l.split()
            assert not (len(p) == 3 and p[0].split(".")[1:2] in (["data"], ["bss"]) and p[1] != "0"), "%s: %s" % (o, l)
    libgcc = subprocess.check_output([tool("gcc"), "-mcpu=cortex-m0plus", "-mthumb", "-print-libgcc-file-name"], text=True).strip()
    lds = os.path.join(GEN, "corium.ld")
    with open(lds, "w") as f:
        f.write("SECTIONS { .text 0x%X : { *corium.o(.text) *corium_k.o(.text*) *(.text*) *(.rodata*) . = ALIGN(4); *corium_cz.o(.cz) } "
                "/DISCARD/ : { *(.ARM*) *(.comment) *(.eh_frame*) } }\n" % cave)

    def link(entries):
        """entries: [(address of the English text, Czech bytes)]"""
        kdata.write_cz(czs, entries)
        subprocess.check_call([tool("as"), "-mcpu=cortex-m0plus", "-mthumb", "-o", czo, czs])
        subprocess.check_call([tool("ld"), "-e", "cave", "-T", lds, "-o", elf, obj, kobj, kdat, czo, libgcc])
        sy = {}
        for l in subprocess.check_output([tool("nm"), elf], text=True).splitlines():
            p = l.split()
            if len(p) == 3:
                sy[p[2]] = int(p[0], 16)
        subprocess.check_call([tool("objcopy"), "-O", "binary", elf, binf])
        return sy

    s1 = link([])                                            # addresses of our texts; the Czech ones are the last thing in the cave
    whole = Image(bytes(img.b[:cave - LOAD]) + open(binf, "rb").read())
    ent, missing = kdata.cz_entries(whole.b, LOAD, [whole.u32(s1["strtab"] + 4 * k) for k in range((s1["strtabEnd"] - s1["strtab"]) // 4)], s1,
                                   whole.raw(s1["kFont"], (0x98 + len(kdata.CZ) - 0x21) * 5))
    s2 = link(ent)
    assert all(s2[k] == v for k, v in s1.items() if v < s1["czBank"]), "texts moved"
    if missing:
        open(os.path.join(GEN, "cz_missing.txt"), "w", encoding="latin1").write("\n".join(missing))
        print("no Czech text: %d, see gen/cz_missing.txt" % len(missing))
    subprocess.check_call([tool("objcopy"), "-O", "binary", elf, binf])
    # Cortex-M0+ faults on unaligned words (the emulator does not): every pointer in the cave must be 4-aligned
    for l in subprocess.check_output([tool("objdump"), "-r", obj], text=True).splitlines():
        p = l.split()
        if len(p) == 3 and p[1] == "R_ARM_ABS32":
            assert int(p[0], 16) % 4 == 0, "unaligned word at cave+0x%s (%s)" % (p[0], p[2])
    sym = s2
    assert sym["cave"] == cave
    img.b += open(binf, "rb").read()
    assert LOAD + len(img.b) + 4 <= 0x7DC00, "0x%X: over the factory data at 0x7DC00" % (LOAD + len(img.b))

    # ---- patch sites ----
    img.put(S["REC1"], sym["cave"] | 1, F["MODE_FWD"] | 1, "mode Rec1 (UP -> Tools)")
    img.put(S["REC0"], sym["next_rec"] | 1, F["MODE_NEXT"] | 1, "mode Rec0 (NEXT fix)")
    st = sym["strtab"] - LOAD                                # version text replaces "Software"
    struct.pack_into("<I", img.b, st + I["STR_SOFTWARE"] * 4, sym["corium"])
    img.put(S["STR_LIT"], sym["strtab"], str_tab, "string table")
    str_add = (sym["strtabEnd"] - sym["strtab"]) // 4 - str_n
    assert 0 < str_add and (bound_insn & 0xFF) + str_add < 256
    img.put16(S["STR_BOUND"], bound_insn + str_add, bound_insn, "string bound")
    img.put(S["TYPES_LIT"], sym["types"], types_tab, "formatter types")
    img.put(S["TYPECNT_LIT"], sym["typeCount"], img.u32(S["TYPECNT_LIT"]), "formatter type count")
    img.put(S["DATE_DM_ARG2"], sym["argMonthYY"], D["ARG_MONTH"], "date D.M arg")
    img.put(S["DATE_MD_ARG2"], sym["argDayYY"], D["ARG_DAY"], "date M.D arg")
    img.put(S["TD_VIEW"] - 12, sym["td_items"], td_items, "Time-date items")
    img.put(S["TD_VIEW"] - 8, sym["td_count"], td_cnt, "Time-date count")
    img.put(S["DISP_VIEW"] - 12, sym["disp_items"], ds_items, "Display items")
    img.put(S["DISP_VIEW"] - 8, sym["disp_count"], ds_cnt, "Display count")
    img.put(S["LOWER_PANEL"], sym["lowerList"], low_list, "bottom-row panel list")
    low_add = (sym["lowerListEnd"] - sym["lowerList"]) // 4 - low_n   # battery + date only
    img.put(S["LOWER_PANEL"] + 4, low_n + low_add, low_n, "bottom-row panel count")
    for lit in S["LOWER_LITS"]:
        img.put(lit, sym["lowerList"], low_list, "bottom-row literal")
    for va in S["LOWER_N_IMMS"]:
        insn = img.u16(va)
        img.put16(va, insn + low_add, insn, "bottom-row count")
    img.put(rst + 8, sym["early_init"] | 1, sys_init, "reset code: clear the Corium RAM first")
    img.putbl(S["BL_LOAD"], sym["load_hook"], F["PERS_LOAD"], "settings load hook")
    img.putbl(S["BL_TICK"], sym["tick_hook"], F["SEC_TICK"], "RTC tick hook")
    img.putbl(S["BL_CONTRAST"], sym["contrast_hook"], F["CONTRAST_APPLY"], "contrast load hook")
    img.putbl(S["BL_LIGHT_DUR"], sym["light_dur_hook"], F["LIGHT_RELOAD"], "backlight duration hook")
    img.putbl(S["BL_LIGHT_BTN"], sym["light_btn_hook"], F["LIGHT_ON_TMR"], "light button toggle hook")
    kl = S["BL_KEY_LIGHT"]            # stock skips the key reload in the long menu mode: always reload
    img.putraw(kl, struct.pack("<HH", 0x2000, 0xBF00), blenc(kl, F["LIGHT_IS_LONG"]), "keys extend the backlight in menus")
    img.putbl(S["BL_CROWN_CHK1"], sym["crown_chk_hook"], F["CROWN_CHK"], "crown spinner tick check hook")
    img.putbl(S["BL_CROWN_CHK2"], sym["crown_chk_hook"], F["CROWN_CHK"], "crown spinner start check hook")
    # Dual time editor: drop the seconds step (it edits the main clock seconds and makes no sense for an offset)
    dtc = img.u32(D["VIEW_DT_SET"] + 4)
    assert img.u32(dtc + 12) == F["OPT_EDIT"] | 1, "appDualTimeSettingView child 1 is not the step editor"
    dts = img.u32(dtc + 20)
    img.putraw(dts + 4, b"\x02", b"\x03", "Dual time steps 3 -> 2")
    img.putraw(S["RTW_PARAM"], blenc(S["RTW_PARAM"], sym["rtw_param_hook"]), struct.pack("<HH", 0xA804, 0xE003), "IMU wrist wear params -> rtw_param_hook")
    img.putbl(S["AB_MOVE_ABS"], sym["ab_sens_abs"], F["ABS16"], "altimeter/barometer switch threshold")
    img.putraw(S["RING_DRAW"], struct.pack("<H", 0x0004), struct.pack("<H", 0x6840), "ring renderer: movs r4,r0")
    img.putbl(S["RING_DRAW"] + 2, sym["ring_draw_hook"], F["RING_ARC"], "ring renderer -> ring_draw_hook")
    img.putraw(S["CROWN_STEP"] - 2, blenc(S["CROWN_STEP"] - 2, sym["crown_step"]), bytes.fromhex("01780b31"), "crown spinner step -> General > Hold time")
    for k, fn, w0x, w1x in (("HOLD_INIT1", "hold_init1", 0x200F, 0x49), ("HOLD_INIT2", "hold_init2", 0x210F, 0x4A),
                         ("HOLD_LEFT", "hold_left", None, None), ("HOLD_GATE", "hold_gate", 0x7800, None)):
        w0, w1 = img.u16(S[k]), img.u16(S[k] + 2)
        assert (w0 == w0x if w0x else w0 >> 8 == 0x4D) and (w1 >> 8 == w1x if w1x else w1 == (0x7828 if k == "HOLD_LEFT" else 0x280F)), k
        img.putraw(S[k], blenc(S[k], sym[fn]), struct.pack("<HH", w0, w1), "long press length: " + k)
    img.putraw(S["PRES_REQ_IN"], blenc(S["PRES_REQ_IN"], sym["pres_req_hook"]), bytes.fromhex("06000c00"), "pressure requests")
    w0 = img.u16(S["PROF_IN"])
    assert w0 >> 8 == 0x4C and img.u16(S["PROF_IN"] + 2) == 0x7820, "PROF_IN"
    img.putraw(S["PROF_IN"], blenc(S["PROF_IN"], sym["prof_gate"]), struct.pack("<HH", w0, 0x7820), "profile switching skips the log's measurements")
    img.putbl(S["BL_STORM_OPEN"], sym["stm_open"], F["STORM_OPEN"], "storm alarm screen stays until confirmed")
    img.putraw(S["STORM_CMP"], blenc(S["STORM_CMP"], sym["storm_cmp"]), bytes.fromhex("401a2828"), "storm alarm threshold")
    img.putraw(S["IRQ_PWM_PRIO"], struct.pack("<H", 0x2100), struct.pack("<HH", 0x2102, 0x200D), "backlight PWM IRQ priority 2 -> 0")
    img.putbl(S["BL_IOSC_CAL"], sym["tone_cal_hook"], F["IOSC_CAL"], "no clock calibration per note")
    img.putbl(S["BL_IOSC_OFF"], sym["iosc_off_hook"], F["IOSC_OFF"], "CLK_OFF(0) keep IOSC while PWM runs")
    for va in S["BL_FAST_OFF"]:
        img.putbl(va, sym["fast_off_hook"], F["FAST_OFF"], "FAST_OFF keep IOSC while PWM runs")
    img.put16(S["TOOL_FRAME_CHK"], 0x46C0, 0xD108, "MENU underline in Settings/menus/Tools")
    img.putbl(S["BL_BZ_DUTY"], sym["bz_duty_hook"], F["UDIV"], "buzzer T16B duty -> Volume 1..10")
    for va in S["BL_BZ_SET"]:
        img.putbl(va, sym["bz_set_hook"], F["BZ_SET"], "buzzer note play duty -> Volume 1..10")
    for va in S["SYNC_ITEMS"]:
        img.put(va, sym["btSyncView"], D["VIEW_SYNC"], "Bluetooth confirm before Sync")
    # Also redirect VIEW_OTA and VIEW_SYNC inside the copied General menu tables (gen_items / gena_items)
    for mkey in ("gen_items", "gena_items"):
        base = sym[mkey]
        cnt = menus[mkey[:-6].upper()][2]
        for k in range(cnt):
            slot = base + k * 12 + 8
            v = img.u32(slot)
            if v == D["VIEW_OTA"]:
                img.put(slot, sym["btOtaView"], D["VIEW_OTA"], mkey + " Update -> Bluetooth confirm")
            elif v == D["VIEW_SYNC"]:
                img.put(slot, sym["btSyncView"], D["VIEW_SYNC"], mkey + " Sync -> Bluetooth confirm")
    lr_ = S["LOCK_KEYS_REF"]          # lock key table: stock entries + Light hold spinner
    lt, ln = img.u32(lr_), img.u32(lr_ + 4)
    assert ln == 4 and img.u32(lt + 4) == 0x64, "lock key table"
    img.putraw(sym["lockKeys"], img.raw(lt, 32), bytes(32), "lock key table copy")
    img.putraw(lr_, struct.pack("<II", sym["lockKeys"], 7), struct.pack("<II", lt, 4), "lock key table -> lockKeys")
    for k, fn, what in (("SNZ_REP_ARM", "snzc_arm", "snooze re-rings"), ("TEMP_STORE", "temp_off", "temperature offset")):
        va = S[k]
        lit = (va + 2 + 4 + (img.u16(va + 2) & 0xFF) * 4) & ~3
        assert img.u32(lit) == R[{"SNZ_REP_ARM": "SNZ_REP", "TEMP_STORE": "TEMP_VAL"}[k]], what + " literal"
        img.putraw(va, blenc(va, sym[fn]), img.raw(va, 4), what)
    img.put(S["ROOT_LIGHT_KEY"], 0x61, 0x60, "appRootView light key (short release 0x61)")
    img.put(S["TOOL_LIGHT_KEY"], 0xFF, 0x60, "appToolMenuView dup light key (disabled)")
    img.putbl(S["BL_RING_TICK"], sym["ring_tick_hook"], F["NOTIFY"], "seconds ring 1 s tick hook")
    img.putbl(S["BL_CROWN_NTF"], sym["spin_tick_ntf"], F["NOTIFY"], "crown spinner tick redraw (re-select ring area)")
    assert img.u16(S["BL_CROWN_NTF"] - 2) == 0x2077, "crown tick notify 0x77"
    assert img.u32(S["SEL_SPIN_FN"] + 4) == R["CROWN_PROG"] - 1 and img.u32(S["SEL_SPIN_FN"] - 4) == 1, "selector 0x76 entry"
    img.put(S["SEL_SPIN_FN"], sym["sel_spin"] | 1, img.u32(S["SEL_SPIN_FN"]), "selector 0x76 -> spinner shown late")
    for va in S["BL_VIEW_TMO"]:
        img.putbl(va, sym["auto_exit_hook"], F["VIEW_TMO"], "view timeout -> General > Auto exit")
    for va in D["AX_EXCL"]:
        assert img.cstr(img.u32(va)).startswith("app") and img.u32(va + 8) >> 8 == 30, "Auto exit exception 0x%X" % va
    rv77 = D["FIELD_TAB"] + 0x77 * 12
    assert img.u32(rv77 + 8) == R["CROWN_PROG"], "field 0x77 entry"
    img.put(rv77 + 4, sym["ring_val"] | 1, img.u32(rv77 + 4), "field 0x77 -> 0 while the global hold circle runs")
    img.putbl(S["BL_RING_START1"], sym["ring_start_hook"], F["RING_START_1S"], "seconds ring start hook 1")
    img.putbl(S["BL_RING_START2"], sym["ring_start_hook"], F["RING_START_1S"], "seconds ring start hook 2")
    img.putbl(S["BL_RING_START3"], sym["ring_start_hook"], F["RING_START_1S"], "seconds ring start hook 3")

    # bottom-row seconds never expire: 'bne keep' -> 'b' to 'return 1' (skips the countdown)
    sv = S["SECV_EXPIRE"]
    keep = sv + 4 + 2 * (img.u16(sv) & 0xFF)                # the bne target: counter-- ; return 1
    assert img.u16(keep) == 0x1E49 and img.u16(keep + 2) == 0x7001, "seconds view keep path"
    ret1 = keep + 4                                         # movs r0,#1 ; pop
    assert img.u16(ret1) == 0x2001
    img.put16(sv, 0xE000 | ((ret1 - sv - 4) >> 1), 0xD10A, "seconds view expiry branch")
    # Raise to wake: On option
    img.putbl(S["BL_RTW_ACTIVE"], sym["rtw_active_hook"], F["RTW_ACTIVE"], "raise to wake window hook")
    img.put(S["RTW_OPT_PANEL"] + 12, sym["rtwData"], rtw_data, "Raise to wake option list")
    keys = {0x40: "rtw_up", 0x45: "rtw_up", 0x48: "rtw_down", 0x4D: "rtw_down", 0x51: "rtw_next"}
    for k in range(9):
        e = S["RTW_KEYS"] + 8 * k
        code = img.u32(e + 4)
        if code in keys:
            img.put(e, sym[keys.pop(code)] | 1, img.u32(e), "Raise to wake key 0x%X" % code)
    assert not keys, "Raise to wake keys not found: %s" % keys

    # Sounds > Alerts, Compass > Sleep + North, General > Auto-lock + Developer, Alti-baro > Abs. pres., Tools > Flashlight + Apps
    for key, view in MENUS:
        items, cnt = menus[key][:2]
        img.put(S[view] - 12, sym["%s_items" % key.lower()], items, "%s items" % key)
        img.put(S[view] - 8, sym["%s_count" % key.lower()], cnt, "%s count" % key)
    # View stack: 7 -> VIEW_MAX places, the folders of Settings need one more level
    refs = [LOAD + o for o in range(0, body_end - LOAD - 3, 4) if struct.unpack_from("<I", img.b, o)[0] in range(R["VIEW_STACK"], R["VIEW_STACK"] + 28)]
    assert refs == S["VS_LITS"], "view stack literals: %s" % [hex(x) for x in refs]
    lim = img.u32(S["VS_MAX_LITS"][0])
    refs = [LOAD + o for o in range(0, body_end - LOAD - 3, 4) if struct.unpack_from("<I", img.b, o)[0] == lim]
    assert refs == S["VS_MAX_LITS"], "view stack limit literals: %s" % [hex(x) for x in refs]
    for va in S["VS_LITS"]:
        img.put(va, VIEW_STACK_NEW, R["VIEW_STACK"], "view stack")
    img.putraw(lim, bytes([VIEW_MAX]), bytes([7]), "view stack limit")
    # Alerts off: storm alarm, reference reminder and step goal are not played (alarm clock always is)
    img.putbl(S["BL_ALERT_PLAY"], sym["alert_play_hook"], F["SND_PLAY"], "alert sound hook")
    # App light: backlight timer runs light_tick (half rate for timeouts > 255 s)
    img.put(S["LIGHT_TICK_LIT"], sym["light_tick"] | 1, D["LIGHT_TICK_CB"], "backlight tick callback")
    # Compass sleep: both 360-tick limits and the 'compass active' predicate follow CSLP
    img.putraw(S["CS_LIM1"], blenc(S["CS_LIM1"], sym["cs_lim_r1"]), bytes.fromhex("b4214900"), "compass limit 1")
    img.putraw(S["CS_LIM2"], blenc(S["CS_LIM2"], sym["cs_lim_r2"]), bytes.fromhex("b4225200"), "compass limit 2")
    ca = F["COMPASS_ACTIVE"]
    assert ca % 4 == 0
    img.putraw(ca, struct.pack("<HHI", 0x4B00, 0x4718, sym["cs_active"] | 1), bytes.fromhex("64480078002806d0"),
               "compass active predicate")
    # Altitude: 36 segments (to 2050 hPa) instead of 16 (to 1080 hPa); display floor -500 m -> -9999 m
    img.put(S["ALT_TAB_LIT"], sym["altTab"], alt_tab, "altitude table")
    assert sym["altTabEnd"] - sym["altTab"] == 4 * alt_n
    img.put(S["ALT_RANGE_LIT"], ALT_P_MAX - 2500, 8300, "altitude range")
    img.put16(S["ALT_IDX_CMP"], 0x2900 | alt_n, 0x2910, "altitude segment clamp")
    img.put16(S["ALT_IDX_MAX"], 0x2000 | (alt_n - 1), 0x200F, "altitude segment max")
    # Bottom row: TIME enter no longer resets the timer/stopwatch fallback to seconds (lrow_sync keeps it)
    img.put16(S["LROW_FB_RESET"], 0x46C0, 0x7181, "bottom-row fallback reset")
    for va in S["ALT_DISP_MIN"]:
        img.put(va, (ALT_MIN_M & 0xFFFF) | (10363 << 16), 0xFE0C | (10363 << 16), "altitude display range")
    for va in S["ALT_DISP_MIN_FT"]:
        img.put(va, -32767 & 0xFFFFFFFF, -1640 & 0xFFFFFFFF, "altitude ft display min")
        assert img.u32(va + 4) == 33988
    # 3 alarms: Tools > Alarm opens Alarm 1/2/3, the minute observer checks all three
    img.put(ta + 8, sym["alMenuView"], al_view, "Tools Alarm item view")
    ob = F["AL_MIN_OBS"]
    assert ob % 4 == 2                                       # ldr r3,[pc,#4] reads ob+6 (word aligned)
    img.putraw(ob, struct.pack("<HHHI", 0x4B01, 0x4718, 0x46C0, sym["al_minute"] | 1),
               bytes.fromhex("80b50948007800280bd0"), "alarm minute observer")
    img.put16(S["AL_DISMISS_BNE"], 0x46C0, 0xD106, "alarm dismiss repeat check")
    img.putbl(S["BL_AL_OFF"], sym["al_dismiss"], F["AL_OFF"], "alarm dismiss Once hook")
    # Snooze: 3/5/10/15 min or Off ("Turn off?" view, no re-ring)
    sa = S["SNZ_ARM"]
    assert img.u32(((sa + 6) & ~3) + 4 * 0x0B) == R["SNZ_CNT"], "snooze counter literal"
    img.putraw(sa, blenc(sa, sym["snz_arm"]), bytes.fromhex("05200b49"), "snooze arm")
    img.putbl(S["BL_SNZ_RING"], sym["snz_ring"], F["AL_SHOW"], "snooze re-ring")
    img.put16(S["SNZ_RELOAD"], 0x46C0, 0x2005, "snooze reload")
    img.putbl(S["BL_RESET_YES"], sym["rst_hook"], F["REPLACE_VIEW"], "reset settings")
    img.putbl(S["BL_SNZ_OPEN"], sym["snz_open"], F["OPEN_VIEW"], "snooze view open")
    # Alarm light: AL_SHOW lights up only when Alarm light is On
    for va in S["BL_COLOR"]:
        img.putbl(va, sym["st_col"], F["COLOR_APPLY"], "backlight colour")
    img.putbl(S["BL_RTW_LIGHT"], sym["st_light"], F["LIGHT_ON_TMR"], "raise to wake light")
    img.putbl(S["BL_AL_LIGHT"], sym["al_light"], F["LIGHT_ON"], "alarm light")
    # Fade: light updates go through light_upd, the PWM interrupt ramps the duty
    for va in S["BL_LIGHT_UPD"]:
        img.putbl(va, sym["light_upd"], F["LIGHT_UPD"], "light update (fade)")
    img.put(S["PWM_VEC"], sym["fade_isr"] | 1, F["PWM_ISR"] | 1, "PWM interrupt vector")
    # Zulu time: hidden in the bottom row while off
    img.putbl(S["BL_LROW_HIDE"], sym["zu_hide"], F["LROW_HIDE"], "bottom-row hide (Zulu)")
    # Watch face: ALTI / BARO / DIVE underline from the barometer profile
    img.put(S["CLOCK_FRAME"], sym["abSel"], D["PNL_TIME_FRAME"], "watch-face frame -> profile underline")
    img.putbl(S["BL_AB_NOTIFY"], sym["ab_notify"], F["NOTIFY"], "profile change redraw")
    img.putbl(S["BL_TIME_DISPATCH"], sym["dst_main"], F["TIME_DISPATCH"], "time update (DST)")
    bell = D["FIELD_TAB"] + I["FLD_AL_BELL"] * 12
    assert img.u32(bell) == 1 and img.u32(bell + 8) == R["AL_ON"], "bell field entry"
    img.put(bell + 4, sym["bell_get"] | 1, F["GET_U8"] | 1, "bell icon field getter")
    for va in S["BL_AB_WATER"]:
        img.putbl(va, sym["ab_water"], F["AB_SET"], "water profile redraw")
    for va in S["BL_STATUS_BATT"]:
        img.putbl(va, sym["batt_status_draw"], F["PANEL_SET"], "menu status battery: blink-aware draw")
    # North: Magnetic drops the declination from the heading
    assert img.raw(S["DECL_SIGN"] + 4, 4) == bytes.fromhex("318a4843"), "declination product"
    img.putraw(S["DECL_SIGN"], blenc(S["DECL_SIGN"], sym["decl_sign"]) + bytes.fromhex("c046c046"), bytes.fromhex("0f203056318a4843"), "declination")
    # 1.2.2: battery Only low / critical, About > Battery, dual time "D", Indicator selects
    img.put(e_b + 4, sym["batt_get_board"] | 1, img.u32(e_b + 4), "battery board getter")
    img.put(e_v + 4, sym["batt_get_seg"] | 1, img.u32(e_v + 4), "battery level getter")
    img.put(e_c, 1, 2, "last segment field kind")
    img.put(e_c + 4, sym["batt_get_low"] | 1, img.u32(e_c + 4), "last segment getter")
    img.put(e_c + 8, R["BATT_LOW"], img.u32(e_c + 8), "last segment arg")
    for va in S["BATT_LOW_REFS"] + [S["BATT_LOW_LIT"]]:
        img.put(va, sym["critPanel"], bl_p, "battery low panel -> own field")
    img.put(ana + 4, sym["anaChildren"], ana_ch, "last About children")
    img.put(ana + 8, 0x1E08, 0x1E07, "last About child count")
    img.put(ana_kref, sym["anaKeys"], ana_kt, "last About keys")
    img.put(ana_kref + 4, 5, 4, "last About key count")
    img.put(dt_d + 4, sym["dtObj"], dt_o, "dual time template")
    img.put(S["UP_ICON_PNL"] + 8, sym["upIconL"], S["UP_ICON_LIST"], "watch-face icon at UP: no icon draws the date again, + log")
    img.put(S["UP_ICON_PNL"] + 12, 7, 5, "watch-face icon at UP: count")
    img.putbl(S["BL_TIME_SYNC"], sym["sync_hook"], F["TIME_SYNC"], "clock from the phone")
    img.putbl(S["BL_LROW_INIT"], sym["lrow_init"], F["LROW_OBJ_INIT"], "bottom row on the watch face: open log")
    img.putraw(S["LROW_ICON_CLR"], blenc(S["LROW_ICON_CLR"], sym["lrow_icon_hook"]), bytes.fromhex("20770221"), "bottom row: icon of the log")
    for va in S["BL_LROW_NEXT"]:
        img.putbl(va, sym["lrow_next"], F["LROW_NEXT"], "bottom-row order")
    img.putraw(lv, blenc(lv, sym["lock_view_cmp"]), img.raw(lv, 4), "key lock: Turn off? view")
    img.put(S["CLOCK_TREND"], sym["trSel"], tp, "watch-face trend -> Indicator select")
    img.put(S["ALTI_TREND"], sym["trSel"], tp, "ALTI mode trend -> Indicator select")
    img.put(sw_low, sym["swLower"], swl, "stopwatch lower panel -> time / lap select")
    img.put(sw_keys, sym["swKeysRef"], skr, "stopwatch keys + lap / DOWN")
    for va, fr, sel in zip(S["MODE_FRAMES"], ("PNL_ALTI_FRAME", "PNL_BARO_FRAME", "PNL_COMP_FRAME", "PNL_DIVE_FRAME"),
                           ("mfAlti", "mfBaro", "mfComp", "mfDive")):
        img.put(va, sym[sel], D[fr], "mode frame -> Indicator select")
    # Countdown repeat
    img.put(cup + 8, sym["cdUpList"], cul, "countdown top list -> Countdown / Repeat title")
    img.put(ckr, sym["cdKeys"], ckt, "countdown keys (+ hold UP Repeat, UP wrapper)")
    img.put(ckr + 4, len(ckeep) // 8 + 5, ckn, "countdown key count")
    img.put(cup + 12, 4, 3, "countdown top list count (+ long-press circle)")
    rg = img.u32(img.u32(D["PNL_RING_IND"] + 12) + 4)
    assert img.u32(D["PNL_RING_IND"] + 8) == 0x77 and img.raw(rg, 1)[0] == 120, "long-press circle geometry"
    rgo = img.u32(D["PNL_RING_IND"] + 12) + 8
    assert img.raw(rgo, 2) == bytes((26, 120)), "long-press circle start, length"
    img.putraw(rgo, bytes((sym["RING_FROM"], 120)), bytes((26, 120)), "long-press circle starts at the right middle")
    img.put(sym["spcData"] + 4, rg, 0, "circle clear panel: stock circle geometry")
    img.put(sym["glRingGeom"], rg, 0, "global lock ring geometry")
    # Global lock: copy appRootView's 4 stock children (after ROOT_LIGHT_KEY patch) + append rootLockKeys
    rv = D["VIEW_ROOT"]
    rch = img.u32(rv + 4)
    assert img.u32(rv + 8) == 4, "appRootView child count"
    img.putraw(sym["rootChildren"], img.raw(rch, 48), bytes(48), "appRootView stock children copy")
    img.put(rv + 4, sym["rootChildren"], rch, "appRootView children -> rootChildren")
    img.put(rv + 8, 5, 4, "appRootView child count 4 -> 5")
    # Dual time On -> Custom / UTC / Home city / region, country, city
    img.put(S["DT_SET_LIT"], sym["pkDView"], D["VIEW_DT_SET"], "Dual time On -> picker")
    cz = S["BL_CD_TSTOP"]                                       # cd_zero returns to cz + 12 (AL_RING_BUSY .. BEEP) or behind it
    assert S["BL_CD_STOP"] == cz + 4 and S["BL_CD_RELOAD"] == cz + 8, "countdown end calls"
    assert img.raw(cz + 12, 4) == blenc(cz + 12, F["AL_RING_BUSY"]) and img.raw(cz + 30, 4) == blenc(cz + 30, F["BEEP"]), "countdown end beeps"
    img.putbl(cz, sym["cd_zero"], F["TIMER_STOP"], "countdown end")
    # Baro mode: big graph in the middle, pressure in the bottom row; Reference > Pressure QNH / Real
    img.putbl(S["BL_BG_SHIFT"], sym["bg_shift_hook"], F["BG_SHIFT"], "baro log shift")
    img.putbl(S["BL_BG_ADJ"], sym["bg_adj_hook"], F["BG_ADJ"], "baro log reference shift")
    img.put(S["BARO_MID_CHILD"], sym["bgMidPanel"], D["PNL_BARO_MID"], "Baro mode middle -> big graph")
    img.put(S["BARO_LOWER_LIST"], sym["bpLowView"], D["LV_BGRAPH"], "Baro mode bottom row: graph -> pressure")
    img.put(S["REF_SL_ITEM"], sym["pmView"], D["VIEW_SL_ED"], "Reference > Sea level -> pmView")
    img.put(S["REF_SL_ITEM"] - 4, (sym["strPrIdx"] - sym["strtab"]) // 4, I["STR_SEALEVEL"], "Reference > Sea level -> Pressure")
    img.put(S["SL_ED_KEYS_CHILD"], sym["pmEdKeysRef"], D["SL_ED_KEYS"], "pressure editor keys")
    skt = img.u32(D["SL_ED_KEYS"])
    assert img.u32(D["SL_ED_KEYS"] + 4) == 2 and img.u32(skt) == F["SL_ED_ENTER"] | 1 and img.u32(skt + 8) == F["SL_ED_EXIT"] | 1, "pressure editor key table"
    assert img.u32(0x442DC + 8) == D["AT_STOCK"] and img.cstr(D["AT_STOCK"]).startswith("002244"), "alarm melody"
    # Log recorder rows of the ALTI / BARO / DIVE modes (Core 1)
    for obj, lst, n, add, bl, hook, fn in zip(("ALTI_ROWS", "BARO_ROWS", "DIVE_ROWS"), ("altiRows", "baroRows", "diveRows"),
                                              (5, 5, 3), (5, 5, 3), S["BL_ROWS_INIT"],
                                              ("alti_rows_init", "baro_rows_init", "dive_rows_init"),
                                              ("ALTI_SEL_INIT", "BARO_SEL_INIT", "DIVE_SEL_INIT")):
        img.put(D[obj], sym[lst], img.u32(D[obj]), "%s list" % obj)
        img.put(D[obj] + 4, n + add, n, "%s count" % obj)
        img.putbl(bl, sym[hook], F[fn], "%s cycler" % obj)
    # Compass > Tilt 3D: heading from (x, y) and the start of a measurement
    img.putbl(0x2E054, sym["k_brg_wake"], F["CS_CALASK"], "compass woken with a locked azimuth")
    img.putbl(S["BL_HEAD_CALC"], sym["tilt_hook"], F["HEAD_CALC"], "heading")
    img.putbl(S["BL_MAG_START"], sym["tilt_pre"], F["MAG_START"], "compass measurement")
    img.putraw(S["MAG_ACAL"], blenc(S["MAG_ACAL"], sym["tilt_acal"]), struct.pack("<HH", 0x7EA0, 0x2800), "running auto calibration")
    # Depth: max depth keeps counting below 12.1 m
    img.put16(S["DEPTH_MAX_BLT"], 0xE002, 0xDB02, "max depth cap")

    # About: stays open (the stock screens return to the watch face after 30 s)
    for va in S["ABOUT_VIEWS"]:
        n = img.u32(va + 8)
        assert n >> 8 == 0x1E and img.cstr(img.u32(va)).startswith("appAbout"), "About view 0x%X" % va
        img.put(va + 8, n & 0xFF, n, "About view timeout")

    # 1.7.3: steps row with the distance, top line, metronome interrupt
    img.put(sym["lowerList"] + 12, sym["sfView"], D["VIEW_STEP"], "bottom row: steps view")
    for va in S["STEP_VIEW_LITS"]:
        img.put(va, sym["sfView"], D["VIEW_STEP"], "steps view literal (top band overridden)")
    img.put(dts_ + 8, sym["tpList"], img.u32(dts_ + 8), "date select -> Top line")
    img.put(dts_ + 20, sym["TL_V"], R["DATE_FMT"], "date select value -> narrow / full")
    img.put(S["RTC_VEC"], sym["rtc_isr"] | 1, F["RTC_ISR"] | 1, "RTC interrupt vector")

    # 1.7.3: Stealth, Compass > Steps to go
    img.putbl(S["BL_SND_BZ"], sym["st_bz"], F["BZ_START"], "sound player: buzzer start")
    img.put(sym["lockKeys"], sym["st_lock"] | 1, F["LOCK_TOGGLE"] | 1, "lock key -> st_lock")
    cr = S["COMP_ROWS"]
    assert img.u32(cr + 4) == 6 and img.u32(cr + 8) == R["COMP_ROW"], "COMP rows"
    img.putraw(sym["cgList"], img.raw(img.u32(cr), 24), bytes(24), "COMP rows copy")
    img.put(cr, sym["cgList"], img.u32(cr), "COMP rows list")
    img.put(cr + 4, 7, 6, "COMP rows count")
    img.put16(S["COMP_ROWS_N"], 0x2207, 0x2206, "COMP rows cycler count")
    assert img.raw((img.u32(S["COMP_ROWS_HIDE"]) & ~1), 4) == bytes.fromhex("00207047"), "COMP rows filter"
    img.put(S["COMP_ROWS_HIDE"], sym["k_go_hide"] | 1, img.u32(S["COMP_ROWS_HIDE"]), "COMP rows filter")

    cr = S["COMPS_ROWS"]
    assert img.u32(cr + 4) == 5 and img.u32(cr + 8) == R["COMP_ROW_S"], "COMP rows asleep"
    img.putraw(sym["csList"], img.raw(img.u32(cr), 20), bytes(20), "COMP rows asleep copy")
    img.put(cr, sym["csList"], img.u32(cr), "COMP rows asleep list")
    img.put(cr + 4, 6, 5, "COMP rows asleep count")
    for va in S["BL_CS_ROWS"]:
        img.putbl(va, sym["cs_rows_hook"], F["CS_ROWS_INIT"], "COMP rows asleep cycler")

    # 2.0.1: sunrise location, texts, font, locked azimuth
    img.putraw(S["SUN_LOC_LD"], blenc(S["SUN_LOC_LD"], sym["hk_sun_loc"]), img.raw(S["SUN_LOC_LD"], 4), "sunrise location")
    img.putraw(S["SUN_DST_LD"], blenc(S["SUN_DST_LD"], sym["hk_sun_dst"]), img.raw(S["SUN_DST_LD"], 4), "sunrise location, summer time")
    for va in S["BL_SUN_HM"]:
        img.putbl(va, sym["hk_sun_hm"], F["SUN_HM"], "sunrise and sunset within the day")
    for va in S["BL_GET_STR"]:
        img.putbl(va, sym["hk_str"], F["GET_STR"], "Czech texts")
    img.put16(S["STOCK_LANG"], 0x2500, 0x7805, "stock language: always English, the Language setting is ours")
    img.put(S["LANG_GET"], sym["hk_str"] | 1, F["GET_STR"] | 1, "Czech texts, by language")
    bv, bch = D["VIEW_BEARING"], img.u32(D["VIEW_BEARING"] + 4)
    assert img.cstr(img.u32(bv)) == "appCompassBearingView" and img.u32(bv + 8) == 9, "bearing view"
    img.putraw(sym["brgCh"], img.raw(bch, 108), bytes(108), "bearing view children")
    for k in range(9):
        va = sym["brgCh"] + 12 * k + 8
        if img.u32(va) == S["BRG_KEYS"]:
            kt = img.u32(S["BRG_KEYS"])
            assert img.u32(S["BRG_KEYS"] + 4) == 5 and [img.u32(kt + 8 * j + 4) for j in range(5)] == [0x41, 0x49, 0x59, 0x5C, 0x51], "bearing keys"
            assert img.u32(kt) == F["BRG_UP"] | 1 and img.u32(kt + 8) == F["BRG_DOWN"] | 1, "bearing keys"
            img.putraw(sym["brgKeysS"], img.raw(kt + 16, 24), bytes(24), "bearing keys")
            img.put(va, sym["brgKeysRef"], S["BRG_KEYS"], "bearing keys")
        elif img.u32(va) == S["BRG_CONT"]:
            bl = img.u32(S["BRG_CONT"] + 8)
            assert img.u32(S["BRG_CONT"] + 12) == 6, "bearing bottom"
            img.putraw(sym["brgL"], img.raw(bl, 12), bytes(12), "bearing bottom")
            img.putraw(sym["brgLockL"], img.raw(bl + 12, 12), bytes(12), "bearing bottom")
            img.put(va, sym["brgCont"], S["BRG_CONT"], "bearing bottom")
    img.put(S["BRG_CONT_LIT"], sym["brgCont"], S["BRG_CONT"], "bearing bottom, enter event")
    img.put(bv + 4, sym["brgCh"], bch, "bearing view children")
    img.put(bv + 8, 10, 9, "bearing view children")
    img.put(S["FONT0_PTR"], sym["kFont"], S["FONT0"], "font with the Czech letters")

    check_pointers(img, src, cave, F)

    for va in S["BL_BLIT"]:
        img.putbl(va, sym["k_blit"], F["BLIT"], "faster drawing")

    # ---- seal ----
    d = img.b + b"\0\0\0\0"
    struct.pack_into("<I", d, 0x24, LOAD + len(d) - 4)
    assert struct.unpack_from("<I", d, 0x34)[0] == P.FW_VERSION_WORD
    assert len(d) != len(src)
    struct.pack_into("<I", d, len(d) - 4, binascii.crc32(bytes(d[:-4])) & 0xFFFFFFFF)
    assert binascii.crc32(bytes(d)) & 0xFFFFFFFF == RESIDUE
    open(a.out, "wb").write(d)
    print("wrote %s len %d cave 0x%X end 0x%X md5 %s" % (a.out, len(d), cave, LOAD + len(d) - 4,
                                                         hashlib.md5(d).hexdigest()))


if __name__ == "__main__":
    main()
