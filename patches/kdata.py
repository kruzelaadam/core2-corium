"""Tables of corium_k.c: cities, harbours, name days, magnetic model, Czech texts and letters -> gen/kdata.c, gen/font_cz.bin"""
import os, re

HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(HERE, "data")
REGIONS = ("EU", "NA", "SA", "AS", "AF", "OC")
CZ = "áčďéěíňóřšťúůýžÁČĎÉÍŇÓŘŠŤÚÝŽ"          # codes 0x98.. in the 7 px font
CZ0 = 0x98


def enc(s):
    out = bytearray()
    for c in s:
        if c in CZ:
            out.append(CZ0 + CZ.index(c))
        elif c == "°":
            out.append(0x81)
        else:
            assert 0x20 <= ord(c) < 0x7F, "no glyph for %r in %r" % (c, s)
            out.append(ord(c))
    return bytes(out)


def dec(b):
    return "".join(CZ[c - CZ0] if 0 <= c - CZ0 < len(CZ) else chr(c) for c in b)


def lines(name):
    for l in open(os.path.join(DATA, name), encoding="utf8"):
        l = l.rstrip("\n")
        if l and not l.startswith("#"):
            yield l


def tree(name):
    """[(region, [(country, [record])])]"""
    reg = {r: [] for r in REGIONS}
    for l in lines(name):
        if l.startswith("C "):
            r, c = l[2:].split(";")
            reg[r].append((c, []))
            cur = reg[r][-1][1]
        else:
            cur.append(l.split(";"))
    return [(r, reg[r]) for r in REGIONS]


def country(c, cs):
    n = cs.get(c, "")
    return enc(c) + b"\0" + enc(n if n != c else "") + b"\0"


def cities(cs):
    zones, out = [], bytearray()
    for r, cc in tree("cities.txt"):
        out.append(len(cc))
        for c, recs in cc:
            out += bytes([len(recs)]) + country(c, cs)
            for n, la, lo, alt, off, dst in recs:
                z = (int(off), int(dst))
                if z not in zones:
                    zones.append(z)
                a = max(0, min(1023, round(int(alt) / 5)))
                la, lo = round(float(la) * 100), round(float(lo) * 100)
                assert abs(la) <= 9000 and abs(lo) <= 18000, n
                out += la.to_bytes(2, "little", signed=True) + lo.to_bytes(2, "little", signed=True)
                out += (a | zones.index(z) << 10).to_bytes(2, "little") + enc(n) + b"\0"
    assert len(zones) <= 64
    return bytes(out), b"".join(bytes([o & 0xFF, d]) for o, d in zones)


NC = 15


def harbours(cs):
    """scale (0.1 cm per amplitude step), z0 (cm, u16), 15 amplitudes, 15 phases in 1/256 turn, name"""
    out = bytearray()
    for r, cc in tree("harbours.txt"):
        out.append(len(cc))
        for c, recs in cc:
            out += bytes([len(recs)]) + country(c, cs)
            for rec in recs:
                n, z0 = rec[0], int(rec[1])
                ap = [tuple(map(float, x.split("/"))) for x in rec[2].split()]
                assert len(ap) == NC, n
                sc = max(1, -(-round(max(a for a, _ in ap) * 10) // 255))
                out += bytes([sc]) + z0.to_bytes(2, "little")
                out += bytes(min(255, round(a * 10 / sc)) for a, _ in ap)
                ph = [round(p / 360 * 4096) & 4095 for _, p in ap]
                for i in range(0, NC, 2):                  # 12 bits each
                    a, b = ph[i], ph[i + 1] if i + 1 < NC else 0
                    out += bytes([a & 255, a >> 8 | (b & 15) << 4, b >> 4][:3 if i + 1 < NC else 2])
                out += enc(n) + b"\0"
    return bytes(out)


def namedays():
    d = [l.split(";")[1] for l in lines("namedays.txt")]
    assert len(d) == 366
    return b"".join(enc(x) + b"\0" for x in d)


def wmm():
    """n = 1: 1 nT, others 0.1 nT; {g, h, dg, dh} s16 for n = 1..12, m = 0..n"""
    v = []
    for l in lines("wmm2025.txt"):
        n, m, g, h, dg, dh = l.split()[:6]
        k = 1 if n == "1" else 10
        v += [round(float(g) * k), round(float(h) * k), round(float(dg) * 10), round(float(dh) * 10)]
    assert len(v) == 90 * 4 and max(map(abs, v)) < 32768
    return v


def czech():
    """{English text: Czech text}; 'label: text' lines override one string by its label"""
    d, by = {}, {}
    for l in lines("czech.txt"):
        k, v = l.split("|")
        if k.startswith("@"):
            by[k[1:]] = enc(v)
        else:
            assert k not in d, "twice: " + k
            d[k] = enc(v)
    return d, by


def labels():
    """labels of the .asciz texts in our sources"""
    out = []
    for f in sorted(os.listdir(HERE)):
        if re.fullmatch(r"corium(_\w)?\.s", f):
            out += re.findall(r'^(\w+):\s*\.asciz\s+"', open(os.path.join(HERE, f), encoding="utf8").read(), re.M)
    return out + ["cvN%d" % i for i in range(32)]                       # quantities of the converter, gen/units.inc


# Texts drawn next to a number: the longest number that can follow. The row is 49 px wide, stock labels in a field of
# their own (no number given) are overwritten by the number and must not be wider than the English word.
ROW = {"Alti": "", "baro": "", "ref.": "", "asc %0%1": "29527 ft", "dsc %0%1": "29527 ft", "peak %0%1": "29527 ft", "High ": "12:59 pm",
       "Low ": "12:59 pm", "Now ": "12:59 pm", "Lap ": "64 59:59.9", "Top ": "29527 ft", "Rise ": "12:59 pm", "First ": "31.12.26",
       "Log ": "99:59:59", "Asc ": "99999 ft", "Dsc ": "99999 ft", "Split ": "23:59:59", "Level ": "-12.34 m", "Reading ": "99%",
       "Dive ": "23:59'59", "Step ": "75 cm", "Al ": "12:59 pm", "Set ": "12:59 pm", "SR ": "12:59 pm", "SS ": "12:59 pm", "Batt ": "100%",
       "Line ": "3/3", "Days: ": "36500", "Height ": "29527 ft", "Alt ": "-90.5", "Lon ": "179.99 W", "Go ": "100.0 km",
       "Pool ": "200 yd", "Rest ": "59:59", "at ": "12:59 pm"}


def row_check(d, font0):
    for k, v in ROW.items():
        e = k.split("%")[0]
        z = dec(d[k]).split("%")[0]
        w, we = width(font0, enc(z + v)), width(font0, enc(e + v))
        assert w <= (max(49, we) if v else we), "czech.txt: '%s%s' is %d px, English %d px" % (z, v, w, we)


def cz_entries(b, load, ptrs, sym, font0):
    """[(address, Czech bytes)] for every translated text of the image, English texts without a translation"""
    d, by = czech()
    want, missing, used = {}, {}, set()
    row_check(d, font0)
    for l in labels():
        if l in sym:
            want.setdefault(sym[l], l)
    for p in ptrs:
        want.setdefault(p, None)
    ent = []
    for a in sorted(want):
        if not load <= a < load + len(b):
            continue
        e = b[a - load:b.index(0, a - load)]
        t = e.decode("latin1")
        l = want[a]
        if l in by:
            z = by[l]
            used.add("@" + l)
        elif t in d:
            z = d[t]
            used.add(t)
        else:
            if re.search("[A-Za-z]{2}", t) and not re.match("app[A-Z]", t):
                missing.setdefault(t, l or "id %d" % (ptrs.index(a) if a in ptrs else -1))
            continue
        w, we = width(font0, z), width(font0, e)
        if w > max(47, we):
            print("too wide: %s %d px (%s %d px)" % (dec(z), w, t, we))
        if z != e:
            ent.append((a, z))
    unused = [k for k in list(d) + ["@" + k for k in by] if k not in used]
    if unused:
        print("czech.txt, not in the image:", unused)
    return ent, ["%s\t%s" % (k, v) for k, v in missing.items()]


def write_cz(path, ent):
    pool, off = bytearray(), {}
    for t in sorted({z for _, z in ent}, key=lambda z: (-len(z), z)):        # a text that ends another one shares it
        i = pool.find(t + b"\0")
        if i < 0:
            i = len(pool)
            pool += t + b"\0"
        off[t] = i
    assert len(pool) < 65536
    ent = sorted(ent)
    bank = [sum(a < (k + 1) << 16 for a, _ in ent) for k in range(8)]
    h = lambda v: ", ".join(map(str, v))
    rows = lambda op, v, n: "".join("    %s %s\n" % (op, h(v[i:i + n])) for i in range(0, len(v), n))
    with open(path, "w") as f:
        f.write("@ generated by kdata.py, do not edit\n    .section .cz, \"a\"\n    .align 2\n    .global czBank, czKey, czTxt, czStr\n")
        f.write("czBank:\n" + rows(".hword", bank, 8) + "czKey:\n" + rows(".hword", [a & 0xFFFF for a, _ in ent], 16))
        f.write("czTxt:\n" + rows(".hword", [off[z] for _, z in ent], 16) + "czStr:\n" + rows(".byte", pool or b"\0", 32))


def width(font0, t):
    """px of a text in the 7 px font (glyph cell 5, first 0x21)"""
    w = 0
    for c in t:
        if c == 32:
            w += 3
            continue
        g = font0[(c - 0x21) * 5:(c - 0x21) * 5 + 5].rstrip(b"\0")
        w += len(g) + 1
    return w - 1


def countries_cs():
    return dict(l.split("|") for l in lines("countries_cs.txt"))


def font(img_font, first, cell):
    """stock glyphs up to 0x97 + the Czech ones"""
    n = (CZ0 - first) * cell
    out = bytearray(img_font[:n])
    g = {}
    for l in lines("font_cz.txt"):
        c, rows = l.split(" ", 1)
        rows = rows.split()
        assert len(rows) == 7 and len({len(x) for x in rows}) == 1 and len(rows[0]) <= cell, l
        g[c] = bytes(sum((rows[y][x] == "#") << y for y in range(7)) for x in range(len(rows[0]))).ljust(cell, b"\0")
    for c in CZ:
        out += g[c]
    return bytes(out)


def c_arr(name, b, typ="unsigned char"):
    s = ",".join(str(x) for x in b)
    return "const %s %s[%d]={%s};\n" % (typ, name, len(b), re.sub(r"((?:[^,]*,){40})", r"\1\n", s))


def write(gen, img_font, first, cell):
    cs = countries_cs()
    ci, zo = cities(cs)
    ha, nd = harbours(cs), namedays()
    with open(os.path.join(gen, "kdata.c"), "w") as f:
        f.write("/* generated by kdata.py, do not edit */\n#include \"kdata.h\"\n")
        f.write(c_arr("kCities", ci) + c_arr("kZones", zo, "signed char") + c_arr("kHarb", ha) + c_arr("kNames", nd))
        f.write(c_arr("kWmm", wmm(), "short") + c_arr("kFont", font(img_font, first, cell)))
    with open(os.path.join(gen, "czstr.inc"), "w") as f:
        for l, t in (("cestStr", "Čeština"), ("gFriStr", "Velký pátek"), ("eMonStr", "Vel. pondělí")):
            f.write("%s: .byte %s\n" % (l, ", ".join(map(str, enc(t) + b"\0"))))
    n = lambda f: sum(len(recs) for _, cc in tree(f) for _, recs in cc)
    with open(os.path.join(gen, "kdata.h"), "w") as f:
        f.write("/* generated by kdata.py, do not edit */\n#define N_CITY %d\n#define N_HARB %d\n" % (n("cities.txt"), n("harbours.txt")))
        f.write("extern const unsigned char kCities[], kHarb[], kNames[];\nextern const signed char kZones[];\nextern const short kWmm[];\nextern const unsigned char kFont[];\n")
    return dict(cities=len(ci), harbours=len(ha), names=len(nd), wmm=720)
