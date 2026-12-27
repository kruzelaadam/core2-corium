#!/usr/bin/env python3
"""Locate Corium patch anchors in a new Suunto Core 2 Application image.

Usage:
    python patches/find_anchors.py \\
        --ref  path/to/Application_v1.14.2.bin --ref-port 1_14_2 \\
        --target path/to/Application_vX.Y.Z.bin \\
        [--out patches/port_X_Y_Z.py]

Uses three complementary strategies so porting to a new official firmware
(~98% similar) is mostly mechanical:
  1. Named UI objects & string table scans (independent of code layout).
  2. Masked Cortex-M0+ Thumb code signatures (ignores BL targets and PC-rel
     literal offsets).
  3. Literal-pool transfer: once a function is matched, any RAM/flash literal
     loaded by a PC-relative LDR inside that function is read at the same
     instruction offset in the target image.

Any entry that cannot be located uniquely is marked TODO in the generated
port map and reported on stderr so it can be verified manually.
"""
import argparse
import binascii
import importlib.util
import os
import struct
import sys

LOAD = 0x12000
RESIDUE = 558161692
HERE = os.path.dirname(os.path.abspath(__file__))


def load_port(ver):
    spec = importlib.util.spec_from_file_location("port", os.path.join(HERE, "port_%s.py" % ver))
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


class Fw:
    def __init__(self, data):
        self.b = data
        self.end = LOAD + len(data)

    def u32(self, va):
        return struct.unpack_from("<I", self.b, va - LOAD)[0]

    def u16(self, va):
        return struct.unpack_from("<H", self.b, va - LOAD)[0]

    def raw(self, va, n):
        return self.b[va - LOAD:va - LOAD + n]

    def in_flash(self, va):
        return LOAD <= va < self.end

    def cstr(self, va, maxlen=80):
        if not self.in_flash(va):
            return None
        o = va - LOAD
        e = self.b.find(b"\x00", o, min(len(self.b), o + maxlen))
        if e < 0:
            return None
        s = self.b[o:e]
        if not all(32 <= c < 127 for c in s):
            return None
        return s.decode("ascii")

    def find_all(self, needle, step=1):
        out = []
        pos = 0
        while True:
            i = self.b.find(needle, pos)
            if i < 0:
                break
            if i % step == 0:
                out.append(LOAD + i)
            pos = i + 1
        return out

    def find_u32_refs(self, val):
        return self.find_all(struct.pack("<I", val), step=4)

    def find_named_obj(self, name, name_field_off=0):
        """Find flash struct whose word at +name_field_off points to ASCII name."""
        hits = []
        for s_va in self.find_all(name.encode("ascii") + b"\x00"):
            for ref in self.find_u32_refs(s_va):
                hits.append(ref - name_field_off)
        return sorted(set(hits))


def mask_thumb(data):
    """Build (pattern, mask) halfword arrays for Cortex-M0+ Thumb code.

    Masks out address-dependent fields:
      - 32-bit BL (0xF000..0xF7FF, 0xD000..0xDFFF)
      - 16-bit LDR Rt, [PC, #imm8] (0x4800..0x4FFF)
      - 16-bit ADR Rt, [PC, #imm8] (0xA000..0xA7FF)
    """
    n = len(data) // 2
    hw = struct.unpack_from("<%dH" % n, data, 0)
    pat = []
    msk = []
    i = 0
    while i < n:
        w = hw[i]
        if (w & 0xF800) == 0xF000 and i + 1 < n and (hw[i + 1] & 0xD000) == 0xD000:
            pat.append(0xF000)
            msk.append(0xF800)
            pat.append(0xD000)
            msk.append(0xD000)
            i += 2
            continue
        if (w & 0xF800) == 0x4800:  # LDR Rt, [PC, #imm8]
            pat.append(w & 0xFF00)
            msk.append(0xFF00)
        elif (w & 0xF800) == 0xA000:  # ADR Rt, [PC, #imm8]
            pat.append(w & 0xFF00)
            msk.append(0xFF00)
        else:
            pat.append(w)
            msk.append(0xFFFF)
        i += 1
    return pat, msk


def search_thumb_sig(fw, pat, msk, limit_va=None):
    """Search halfword-aligned Thumb code for (pat, msk)."""
    n_pat = len(pat)
    end_off = (limit_va - LOAD) if limit_va else len(fw.b)
    n_hw = end_off // 2
    hw = struct.unpack_from("<%dH" % n_hw, fw.b, 0)

    # Pick an exact anchor halfword (preferring non-zero, non-NOP) to filter fast.
    anchor_idx = 0
    for idx in range(n_pat):
        if msk[idx] == 0xFFFF and pat[idx] not in (0x0000, 0x46C0, 0xBF00):
            anchor_idx = idx
            break
    a_val = pat[anchor_idx]
    a_msk = msk[anchor_idx]

    hits = []
    for i in range(0, n_hw - n_pat + 1):
        if (hw[i + anchor_idx] & a_msk) != a_val:
            continue
        ok = True
        for j in range(n_pat):
            if (hw[i + j] & msk[j]) != pat[j]:
                ok = False
                break
        if ok:
            hits.append(LOAD + i * 2)
    return hits


def match_code(ref, tgt, ref_va, lengths=(64, 48, 36, 28, 20, 16), pre=0):
    """Match Thumb code at ref_va in tgt using masked signatures."""
    start = ref_va - pre
    for ln in lengths:
        if start + ln > ref.end:
            continue
        pat, msk = mask_thumb(ref.raw(start, ln))
        # Ensure signature is unique in ref first (or take the longest if not)
        tgt_hits = search_thumb_sig(tgt, pat, msk)
        if len(tgt_hits) == 1:
            return tgt_hits[0] + pre, "sig(%dB)" % ln
        if len(tgt_hits) > 1 and ln == lengths[0]:
            # Try extending if ambiguous
            for ext in (80, 96, 128):
                if start + ext > ref.end:
                    break
                p2, m2 = mask_thumb(ref.raw(start, ext))
                h2 = search_thumb_sig(tgt, p2, m2)
                if len(h2) == 1:
                    return h2[0] + pre, "sig(%dB)" % ext
    return None, "no unique sig match"


def decode_bl(fw, va):
    """Decode Thumb-2 BL at va -> target even VA, or None if not a BL."""
    w1 = fw.u16(va)
    w2 = fw.u16(va + 2)
    if (w1 & 0xF800) != 0xF000 or (w2 & 0xD000) != 0xD000:
        return None
    s = (w1 >> 10) & 1
    imm10 = w1 & 0x3FF
    j1 = (w2 >> 13) & 1
    j2 = (w2 >> 11) & 1
    imm11 = w2 & 0x7FF
    i1 = (~(j1 ^ s)) & 1
    i2 = (~(j2 ^ s)) & 1
    off = (s << 23) | (i1 << 22) | (i2 << 21) | (imm10 << 11) | imm11
    if s:
        off -= 1 << 24
    return (va + 4 + (off << 1)) & 0xFFFFFFFF


def ldr_pc_literal_va(fw, insn_va):
    """If insn_va is 16-bit LDR Rt, [PC, #imm8], return the literal pool VA."""
    w = fw.u16(insn_va)
    if (w & 0xF800) != 0x4800:
        return None
    imm8 = w & 0xFF
    return ((insn_va + 4) & ~3) + imm8 * 4


def transfer_literal(ref, tgt, ref_lit_va, ref_code_va=None, tgt_code_va=None):
    """Find a 16-bit LDR [PC, #imm8] in ref pointing to ref_lit_va, match the
    surrounding code in tgt, and return (tgt_lit_va, tgt_lit_val, note)."""
    # Scan backwards up to 1020 bytes from ref_lit_va for LDR [PC, #imm8] referencing it.
    lo = max(LOAD, ref_lit_va - 1024)
    for va in range(lo, ref_lit_va, 2):
        if ldr_pc_literal_va(ref, va) == ref_lit_va:
            if ref_code_va is not None and tgt_code_va is not None:
                # Direct offset transfer inside an already matched function
                t_insn = tgt_code_va + (va - ref_code_va)
                t_lit = ldr_pc_literal_va(tgt, t_insn)
                if t_lit is not None and tgt.in_flash(t_lit):
                    return t_lit, tgt.u32(t_lit), "lit@+0x%X" % (va - ref_code_va)
            # Otherwise match a window around the LDR instruction
            for pre in (16, 8, 24, 0):
                t_insn, note = match_code(ref, tgt, va, lengths=(48, 36, 28, 20), pre=pre)
                if t_insn is not None:
                    t_lit = ldr_pc_literal_va(tgt, t_insn)
                    if t_lit is not None and tgt.in_flash(t_lit):
                        return t_lit, tgt.u32(t_lit), "ldr-%s" % note
    return None, None, "literal not transferred"


def find_ram_via_refs(ref, tgt, ref_ram_va, matched_funcs, ref_funcs):
    """Locate a RAM address in tgt by finding a literal pool word holding
    ref_ram_va in ref, matching its loading instruction in tgt, and reading
    the corresponding literal."""
    # Prefer literals referenced inside already-matched functions first.
    ref_lits = ref.find_u32_refs(ref_ram_va)
    # 1) Try inside matched_funcs
    for name, ref_fn in ref_funcs.items():
        tgt_fn = matched_funcs.get(name)
        if tgt_fn is None:
            continue
        for lit in ref_lits:
            if ref_fn <= lit < ref_fn + 0x400:
                t_lit, t_val, note = transfer_literal(ref, tgt, lit, ref_fn, tgt_fn)
                if t_val is not None and 0x20000000 <= t_val < 0x20010000:
                    return t_val, "via %s (%s)" % (name, note)
    # 2) Try any literal pool reference anywhere in ref
    votes = {}
    for lit in ref_lits[:12]:
        t_lit, t_val, note = transfer_literal(ref, tgt, lit)
        if t_val is not None and 0x20000000 <= t_val < 0x20010000:
            votes[t_val] = votes.get(t_val, 0) + 1
            if votes[t_val] >= 2:
                return t_val, "via literal vote (%s)" % note
    if len(votes) == 1:
        val = next(iter(votes))
        return val, "via literal"
    return None, "no RAM ref matched"


def locate_all(ref, P, tgt):
    res = {"FUNC": {}, "DATA": {}, "RAM": {}, "IDS": {}, "SITE": {}}
    notes = {}
    missing = []

    def record(cat, k, val, note):
        res[cat][k] = val
        notes["%s.%s" % (cat, k)] = note
        if val is None:
            missing.append("%s.%s (%s)" % (cat, k, note))

    # ---- 1. Named views & panels ----
    for k, name in (
        ("TD_VIEW", "appTimeDateSettingsMenuView"),
        ("DISP_VIEW", "appDisplaySettingView"),
        ("TONES_VIEW", "appTonesSettingsMenuView"),
        ("CMP_VIEW", "appCompassSettingsMenuView"),
        ("GEN_VIEW", "appGeneralSettingsMenuView"),
        ("GENA_VIEW", "appGeneralSettingsMenuWithAppView"),
        ("TEST_VIEW", "appTestMenuView"),
        ("AB_VIEW", "appAltiBaroSettingsMenuView"),
        ("REF_VIEW", "appReferenceSettingsMenuView"),
        ("TOOLS_VIEW", "appToolMenuView"),
    ):
        hits = tgt.find_named_obj(name, name_field_off=0)
        record("SITE", k, hits[0] if len(hits) == 1 else None,
               "named '%s'" % name if len(hits) == 1 else "named hits=%d" % len(hits))

    hits = [tgt.find_named_obj("appAbout%sView" % n, name_field_off=0) for n in ("Sw", "Serial", "Model", "Hw", "Bt", "Cmiit", "Fcc", "Ic", "Anatel")]
    ok = all(len(h) == 1 for h in hits)
    record("SITE", "ABOUT_VIEWS", [h[0] for h in hits] if ok else None, "About screens" if ok else "About screens: not all found")

    for k, name in (
        ("VIEW_OTA", "appBtOtaConnectView"),     # General > Update (OTA)
        ("VIEW_DEBUG", "appDebugMainView"),      # Developer > Debug
    ):
        hits = tgt.find_named_obj(name, name_field_off=0)
        record("DATA", k, hits[0] if len(hits) == 1 else None,
               "named '%s'" % name if len(hits) == 1 else "named hits=%d" % len(hits))

    for k, name in (
        ("PNL_FRAME", "appToolModeFramePanel"),
        ("PNL_ARROW_L", "appArrowLeftPanel"),
        ("PNL_ARROW_R", "appArrowRightPanel"),
        ("PNL_ARROW_U", "appArrowUpPanel"),
        ("PNL_ARROW_D", "appArrowDownPanel"),
        ("PNL_DATE_TOP", "appClockUpperDatePanel"),
        ("PNL_SEC_EMPTY", "appClockSecEmptyPanel"),
        ("PNL_AL_TIME", "appClockAlmSelectPanel"),
        ("PNL_CLOCK_SEL", "appClockSelectPanel"),
        ("PNL_AL_24H", "appClockAlm24hPanel"),
        ("PNL_ALTI_FRAME", "appAltiModeFramePanel"),
        ("PNL_BARO_FRAME", "appBaroModeFramePanel"),
        ("PNL_DIVE_FRAME", "appDiveModeFramePanel"),
        ("PNL_TIME_FRAME", "appTimeModeFramePanel"),
    ):
        hits = tgt.find_named_obj(name, name_field_off=4)
        record("DATA", k, hits[0] if len(hits) == 1 else None,
               "named '%s'" % name if len(hits) == 1 else "named hits=%d" % len(hits))

    # Raise to wake option panel {0, name, field, data} and the view's key table
    hits = tgt.find_named_obj("appRaiseToWakeOptionPanel", name_field_off=4)
    rtw_opt = hits[0] if len(hits) == 1 else None
    record("SITE", "RTW_OPT_PANEL", rtw_opt, "named 'appRaiseToWakeOptionPanel'" if rtw_opt else "named hits=%d" % len(hits))
    record("IDS", "FLD_RTW", tgt.u32(rtw_opt + 8) if rtw_opt else None, "RTW_OPT_PANEL field" if rtw_opt else "not found")

    # Snooze? view frame (child 4)
    hits = tgt.find_named_obj("appClockSnoozeView", name_field_off=0)
    snz_fr = None
    if len(hits) == 1 and tgt.u32(hits[0] + 8) & 0xFF == 5:
        snz_fr = tgt.u32(tgt.u32(hits[0] + 4) + 4 * 12 + 8)
    record("DATA", "PNL_SNZ_FRAME", snz_fr, "appClockSnoozeView child 4" if snz_fr else "not found")

    # Watch face: the child of appClockView that draws appTimeModeFramePanel (-> ALTI/BARO/DIVE select)
    hits = tgt.find_named_obj("appClockView", name_field_off=0)
    clk_fr = None
    tf = res["DATA"].get("PNL_TIME_FRAME")
    if len(hits) == 1 and tf is not None:
        ch, n = tgt.u32(hits[0] + 4), tgt.u32(hits[0] + 8) & 0xFF
        c = [ch + 12 * i + 8 for i in range(n) if tgt.u32(ch + 12 * i + 8) == tf]
        clk_fr = c[0] if len(c) == 1 else None
    record("SITE", "CLOCK_FRAME", clk_fr, "appClockView child -> appTimeModeFramePanel" if clk_fr else "not found")

    # Alarm clock: repeat value panel, field ids of the stock alarm panels, Tools > Alarm item
    hits = tgt.find_named_obj("appAlarmFrequencyValuePanel", name_field_off=4)
    al_fp = hits[0] if len(hits) == 1 else None
    record("SITE", "AL_FREQ_PANEL", al_fp, "named 'appAlarmFrequencyValuePanel'" if al_fp else "named hits=%d" % len(hits))
    record("IDS", "FLD_AL_FREQ", tgt.u32(al_fp + 8) if al_fp else None, "AL_FREQ_PANEL field" if al_fp else "not found")
    for k, name in (("FLD_AL_ON", "appAlarmOnOffPanel"), ("FLD_AL_HOUR", "appAlarmHourPanel"),
                    ("FLD_AL_MIN", "appAlarmMinutePanel"), ("FLD_AL_BELL", "appClockAlarmBellPanel")):
        hits = tgt.find_named_obj(name, name_field_off=4)
        record("IDS", k, tgt.u32(hits[0] + 8) if len(hits) == 1 else None,
               "field of '%s'" % name if len(hits) == 1 else "named hits=%d" % len(hits))

    # ---- 2. Framework handlers from TD_VIEW ----
    td_view = res["SITE"]["TD_VIEW"]
    pnl_frame = res["DATA"]["PNL_FRAME"]
    hnd_panel = hnd_keys = hnd_open = None
    if td_view is not None:
        td_items = tgt.u32(td_view - 12)
        hnd_open = tgt.u32(td_items)
        children = tgt.u32(td_view + 4)
        n_children = tgt.u32(td_view + 8) & 0xFF
        for idx in range(n_children):
            h = tgt.u32(children + idx * 12)
            arg = tgt.u32(children + idx * 12 + 8)
            if pnl_frame is not None and arg == pnl_frame:
                hnd_panel = h
        for idx in range(n_children):
            h = tgt.u32(children + idx * 12)
            arg = tgt.u32(children + idx * 12 + 8)
            if h != hnd_panel and arg != td_view - 12 and tgt.in_flash(arg):
                if tgt.in_flash(tgt.u32(arg)) and 1 <= tgt.u32(arg + 4) <= 32:
                    hnd_keys = h
                    break
    record("DATA", "HND_PANEL", hnd_panel, "from TD_VIEW PNL_FRAME child" if hnd_panel else "TD_VIEW missing")
    record("DATA", "HND_KEYS", hnd_keys, "from TD_VIEW key child" if hnd_keys else "TD_VIEW missing")
    record("DATA", "HND_OPEN", hnd_open, "from TD_VIEW items[0]" if hnd_open else "TD_VIEW missing")
    hits = tgt.find_named_obj("appClockAlarmSettingView", name_field_off=0)
    tools_al = None
    if len(hits) == 1:
        c = [r - 8 for r in tgt.find_u32_refs(hits[0]) if tgt.u32(r - 8) == res["DATA"].get("HND_OPEN")]
        tools_al = c[0] if len(c) == 1 else None
    record("SITE", "TOOLS_ALARM", tools_al, "menu item -> appClockAlarmSettingView" if tools_al else "not found")

    rtw_keys = None
    hits = tgt.find_named_obj("appRaiseToWakeMenuView", name_field_off=0)
    if len(hits) == 1 and hnd_keys is not None:
        ch, n = tgt.u32(hits[0] + 4), tgt.u32(hits[0] + 8) & 0xFF
        for idx in range(n):
            if tgt.u32(ch + idx * 12) == hnd_keys:
                kt = tgt.u32(ch + idx * 12 + 8)
                if tgt.u32(kt + 4) == 9:
                    rtw_keys = tgt.u32(kt)
    record("SITE", "RTW_KEYS", rtw_keys, "appRaiseToWakeMenuView key table" if rtw_keys else "not found")

    # ---- 3. BEEP_PAT ----
    bp = [h for h in tgt.find_all(b"  1 1\x00", step=4) if tgt.find_u32_refs(h)]
    if not bp:
        bp = tgt.find_all(b"  1 1\x00", step=4)
    bp.sort(key=lambda h: -len(tgt.find_u32_refs(h)))
    record("DATA", "BEEP_PAT", bp[0] if bp else None,
           "literal '  1 1' (refs=%d)" % len(tgt.find_u32_refs(bp[0])) if bp else "not found")

    # ---- 4. appModeView -> REC0, REC1, MODE_NEXT, MODE_FWD ----
    mode_views = tgt.find_named_obj("appModeView", name_field_off=0)
    rec0 = rec1 = mode_next = mode_fwd = None
    if len(mode_views) == 1:
        mv = mode_views[0]
        children = tgt.u32(mv + 4)
        n_children = tgt.u32(mv + 8) & 0xFF
        if n_children >= 2 and tgt.u32(children + 4) == 0x51:
            rec0 = children
            rec1 = children + 12
            mode_next = tgt.u32(rec0) & ~1
            mode_fwd = tgt.u32(rec1) & ~1
    record("SITE", "REC0", rec0, "from appModeView children[0]" if rec0 else "appModeView not found")
    record("SITE", "REC1", rec1, "from appModeView children[1]" if rec1 else "appModeView not found")

    # ---- 4b. ROOT_LIGHT_KEY & TOOL_LIGHT_KEY ----
    for k, vname in (("ROOT_LIGHT_KEY", "appRootView"), ("TOOL_LIGHT_KEY", "appToolMenuView")):
        vs = tgt.find_named_obj(vname, name_field_off=0)
        key_va = None
        if len(vs) == 1:
            ch = tgt.u32(vs[0] + 4)
            if tgt.in_flash(ch) and tgt.u32(ch + 4) == 0x60:
                key_va = ch + 4
        record("SITE", k, key_va, "from %s child[0]+4" % vname if key_va else "%s not found" % vname)

    # ---- 5. FUNC via masked Thumb signatures (with structural overrides) ----
    for k, ref_va in P.FUNC.items():
        if k == "MODE_NEXT" and mode_next is not None:
            record("FUNC", k, mode_next, "from appModeView Rec0")
            continue
        if k == "MODE_FWD" and mode_fwd is not None:
            record("FUNC", k, mode_fwd, "from appModeView Rec1")
            continue
        va, note = match_code(ref, tgt, ref_va)
        record("FUNC", k, va, note)

    # Fallback for tiny functions (e.g. LIGHT_ON / LIGHT_OFF) via callers or neighboring code
    for k in ("LIGHT_ON", "LIGHT_OFF"):
        if res["FUNC"][k] is None:
            # Try matching with a pre-context window (preceding function bytes)
            va, note = match_code(ref, tgt, P.FUNC[k], lengths=(32, 24, 16), pre=16)
            if va is not None:
                res["FUNC"][k] = va
                notes["FUNC.%s" % k] = "pre16-" + note
                missing = [m for m in missing if not m.startswith("FUNC.%s " % k)]

    # ---- 6. Date panels & ARG_MONTH / ARG_DAY from PNL_DATE_TOP ----
    pnl_date = res["DATA"]["PNL_DATE_TOP"]
    date_dm = date_md = arg_month = arg_day = None
    if pnl_date is not None:
        # Select panel: {kind=3, name, pairsPtr} -> pairs of {panelPtr, keyVal} for D.M (0) and M.D (1)
        sel = tgt.u32(pnl_date + 8)
        arg_arrays = []
        for idx in range(4):
            p = tgt.u32(sel + idx * 8)
            if not tgt.in_flash(p):
                break
            tpl_data = tgt.u32(p + 12)
            if tgt.in_flash(tpl_data) and tgt.u32(tpl_data) == 10:
                tpl_obj = tgt.u32(tpl_data + 4)
                if tgt.in_flash(tpl_obj) and tgt.u32(tpl_obj + 8) == 3:
                    args_ptr = tgt.u32(tpl_obj + 4)
                    arg_arrays.append((args_ptr, tgt.u32(args_ptr), tgt.u32(args_ptr + 4), tgt.u32(args_ptr + 8)))
        if len(arg_arrays) >= 2:
            for i in range(len(arg_arrays)):
                for j in range(i + 1, len(arg_arrays)):
                    a, b = arg_arrays[i], arg_arrays[j]
                    if a[2] == b[3] and a[3] == b[2]:
                        w1_a2 = tgt.u32(a[2] + 4) & 0xFF
                        w1_a3 = tgt.u32(a[3] + 4) & 0xFF
                        if w1_a2 < w1_a3:  # a[2]=DAY, a[3]=MONTH -> a is D.M, b is M.D
                            arg_day, arg_month = a[2], a[3]
                            date_dm, date_md = a[0] + 8, b[0] + 8
                        else:
                            arg_day, arg_month = a[3], a[2]
                            date_dm, date_md = b[0] + 8, a[0] + 8
                        break
    record("DATA", "ARG_MONTH", arg_month, "from PNL_DATE_TOP" if arg_month else "date panels not found")
    record("DATA", "ARG_DAY", arg_day, "from PNL_DATE_TOP" if arg_day else "date panels not found")
    record("SITE", "DATE_DM_ARG2", date_dm, "from PNL_DATE_TOP" if date_dm else "date panels not found")
    record("SITE", "DATE_MD_ARG2", date_md, "from PNL_DATE_TOP" if date_md else "date panels not found")

    # ---- 7. Styles (match exact 12-byte style descriptors referenced by panels) ----
    for k in ("STY_LABEL_TOP", "STY_TPL_MID", "STY_TPL_BIG_MID", "STY_TPL_BOTTOM", "STY_TPL_TOP"):
        blob = ref.raw(P.DATA[k], 12)
        hits = [h for h in tgt.find_all(blob, step=4) if tgt.find_u32_refs(h)]
        hits.sort(key=lambda h: -len(tgt.find_u32_refs(h)))
        record("DATA", k, hits[0] if hits else None,
               "12B style (refs=%d)" % len(tgt.find_u32_refs(hits[0])) if hits else "not found")

    # ---- 7b. VIEW_LIGHT_COLOR (item 2 of DISP_VIEW), DATA_LIGHT_COLOR & LIGHT_TICK_CB ----
    disp_view = res["SITE"]["DISP_VIEW"]
    vlc = dlc = None
    if disp_view is not None:
        ds_items = tgt.u32(disp_view - 12)
        vlc = tgt.u32(ds_items + 2 * 12 + 8)
        if vlc is not None and tgt.in_flash(vlc):
            ch = tgt.u32(vlc + 4)
            if tgt.in_flash(ch):
                dlc = tgt.u32(ch + 8)
    record("DATA", "VIEW_LIGHT_COLOR", vlc, "from DISP_VIEW item[2]" if vlc else "DISP_VIEW missing")
    record("DATA", "DATA_LIGHT_COLOR", dlc, "from VIEW_LIGHT_COLOR child[0]" if dlc else "VIEW_LIGHT_COLOR missing")

    lt_cb = lt_lit = None
    ref_on = P.FUNC.get("LIGHT_ON_TMR")
    tgt_on = res["FUNC"].get("LIGHT_ON_TMR")
    if ref_on is not None and tgt_on is not None:
        ref_lits = ref.find_u32_refs(P.DATA["LIGHT_TICK_CB"])
        for lit in ref_lits:
            if ref_on <= lit < ref_on + 0x100:
                tl, tv, _ = transfer_literal(ref, tgt, lit, ref_on, tgt_on)
                if tv is not None:
                    lt_cb, lt_lit = tv, tl
                    break
    record("DATA", "LIGHT_TICK_CB", lt_cb, "from LIGHT_ON_TMR literal" if lt_cb else "not found")
    record("SITE", "LIGHT_TICK_LIT", lt_lit, "LIGHT_ON_TMR literal" if lt_lit else "not found")

    # ---- 8. String table, STR_LIT, STR_BOUND, TOOL_STR, string IDs ----
    t_lit, str_tab, note = transfer_literal(ref, tgt, P.SITE["STR_LIT"])
    t_bnd, bnote = match_code(ref, tgt, P.SITE["STR_BOUND"], lengths=(32, 24, 16), pre=6)
    if t_bnd is not None and (tgt.u16(t_bnd) & 0xFF00) == 0x3200:
        str_n = 255 + (tgt.u16(t_bnd) & 0xFF)
    else:
        t_bnd = None
        str_n = 0

    # Fallback: locate string table directly via pointers to "Calibration", "Software", "%0"
    if str_tab is None:
        cal_refs = []
        for s_va in tgt.find_all(b"Calibration\x00"):
            cal_refs.extend(tgt.find_u32_refs(s_va))
        for cref in cal_refs:
            # Walk backward to find the start of the pointer table (entries all point to ASCII strings)
            start = cref
            while start - 4 >= LOAD and tgt.cstr(tgt.u32(start - 4)) is not None:
                start -= 4
            end = cref
            while end + 4 < tgt.end and tgt.cstr(tgt.u32(end + 4)) is not None:
                end += 4
            cnt = (end - start) // 4 + 1
            if cnt >= 200:
                str_tab = start
                if str_n == 0:
                    str_n = cnt
                lits = tgt.find_u32_refs(str_tab)
                if len(lits) == 1:
                    t_lit = lits[0]
                    note = "direct strtab scan (%d entries)" % cnt
                break

    record("SITE", "STR_LIT", t_lit, note)
    record("SITE", "STR_BOUND", t_bnd, "pre6-" + bnote if t_bnd else "adds r2,#imm not matched")

    # Scan target string table for IDs and "Tool\0\0"
    str_ids = {"STR_CALIBRATION": "Calibration", "STR_TPL_ARG0": "%0", "STR_SOFTWARE": "Software",
               "STR_ON": "On", "STR_OFF": "Off", "STR_CUSTOM": "Custom", "STR_ALARM": "Alarm",
               "STR_REPEAT": "Repeat", "STR_ONCE": "Once", "STR_EVERYDAY": "Everyday", "STR_WEEKDAYS": "Weekdays",
               "STR_STORM": "Storm alarm", "STR_REFERENCE": "Reference", "STR_STEPTARGET": "Step target",
               "STR_AIRP": "Air pressure", "STR_COUNTDOWN": "Countdown", "STR_SEALEVEL": "Sea level",
               "STR_TIME": "Time", "STR_STOPW": "Stopwatch"}
    found_ids = {}
    tool_str = None
    if str_tab is not None and str_n > 0:
        for idx in range(str_n):
            p = tgt.u32(str_tab + idx * 4)
            s = tgt.cstr(p)
            if s is None:
                continue
            for idk, target_s in str_ids.items():
                if s == target_s and idk not in found_ids:
                    found_ids[idk] = idx
            if s == "Tool" and tgt.raw(p, 6) == b"Tool\x00\x00" and tool_str is None:
                tool_str = p
    if tool_str is None:
        # Fallback: direct search for "Tool\0\0" referenced by a pointer
        for va in tgt.find_all(b"Tool\x00\x00"):
            if tgt.find_u32_refs(va):
                tool_str = va
                break
    record("SITE", "TOOL_STR", tool_str, "string table / ref" if tool_str else "not found")
    for idk in str_ids:
        record("IDS", idk, found_ids.get(idk), "string table scan" if idk in found_ids else "not found")
    # Constant/chosen IDs (carried over; verify against firmware fields/EEPROM if needed)
    for idk in ("FLD_EDIT", "FLD_HOUR", "FLD_MINUTE", "FLD_BATT", "FLD_BATT_V", "FLD_LIGHT", "FLD_CONTRAST", "EE_CAL", "EE_LIGHT", "EE_CONTRAST", "EE_LIGHT_DUR", "EE_SECRING",
                "EE_ALERTS", "EE_APPL", "EE_CSLEEP", "EE_ALARMS", "EE_SNOOZE", "EE_ALLIGHT", "EE_FADE", "EE_ZULU", "EE_ALREF", "EE_ALSTEP", "EE_DST", "EE_NORTH", "EE_ALOCK",
                "EE_DRAIN", "EE_BIND", "EE_IND", "EE_REFS", "EE_NAP", "EE_TIND", "EE_HB", "EE_SNZC", "EE_TOFF", "EE_RTWS", "EE_ABSENS", "EE_TCXO", "EE_TIDE", "EE_AALT", "FLD_CRIT",
                "EE_CDRPT", "EE_DSTZ", "EE_BATTC", "EE_PMODE", "EE_ATONE",
                "EE_VOL", "EE_TALLY", "EE_SRA", "EE_TZ", "EE_RECIV",
                "EE_AEXIT", "EE_DTOFF", "EE_AZ", "EE_TILT", "EE_TILTZ", "EE_PIN", "EE_STORMS", "EE_HOLD", "EE_TIDEH",
                "FLD_STEPS", "EE_STEPL", "EE_BATCF", "EE_VARL", "EE_TOPL", "EE_DAYS", "EE_GO", "EE_POOL", "EE_TOPX",
                "LED_BIT"):
        record("IDS", idk, P.IDS[idk], "carried over (verify on major change)")
    for k in ("T16_PWM", "LED_PORT", "CLG_IOSC"):
        record("DATA", k, P.DATA[k], "hardware register (same chip)")

    # ---- 9. Formatter TYPES_LIT & TYPECNT_LIT ----
    t_tl, _, tln = transfer_literal(ref, tgt, P.SITE["TYPES_LIT"])
    record("SITE", "TYPES_LIT", t_tl, tln)
    t_tc, _, tcn = transfer_literal(ref, tgt, P.SITE["TYPECNT_LIT"])
    record("SITE", "TYPECNT_LIT", t_tc, tcn)

    # ---- 10. Bottom row (LOWER_PANEL, LOWER_LITS, LOWER_N_IMMS) ----
    lower_lits = []
    low_list_vals = set()
    for lit in P.SITE["LOWER_LITS"]:
        tl, tv, _ = transfer_literal(ref, tgt, lit)
        if tl is not None:
            lower_lits.append(tl)
            low_list_vals.add(tv)
    record("SITE", "LOWER_LITS", lower_lits if len(lower_lits) == len(P.SITE["LOWER_LITS"]) else None,
           "transferred %d/%d" % (len(lower_lits), len(P.SITE["LOWER_LITS"])))

    low_panel = None
    if len(low_list_vals) == 1:
        low_list_va = next(iter(low_list_vals))
        # LOWER_PANEL is {low_list_va, n, ramVar} where 4 <= n <= 12 and ramVar in SRAM
        for cand in tgt.find_u32_refs(low_list_va):
            if 4 <= tgt.u32(cand + 4) <= 12 and 0x20000000 <= tgt.u32(cand + 8) < 0x20010000:
                low_panel = cand
                break
    record("SITE", "LOWER_PANEL", low_panel, "from LOWER_LITS" if low_panel else "not found")

    lower_imms = []
    for va in P.SITE["LOWER_N_IMMS"]:
        m, _ = match_code(ref, tgt, va, lengths=(32, 24, 16), pre=10)
        if m is not None:
            lower_imms.append(m)
    record("SITE", "LOWER_N_IMMS", lower_imms if len(lower_imms) == len(P.SITE["LOWER_N_IMMS"]) else None,
           "matched %d/%d" % (len(lower_imms), len(P.SITE["LOWER_N_IMMS"])))

    # ---- 11. BL hooks ----
    for k, target_fn_key in (
        ("BL_LOAD", "PERS_LOAD"),
        ("BL_TICK", "SEC_TICK"),
        ("BL_CONTRAST", "CONTRAST_APPLY"),
        ("BL_LIGHT_DUR", "LIGHT_RELOAD"),
        ("BL_LIGHT_BTN", "LIGHT_ON_TMR"),
        ("BL_KEY_LIGHT", "LIGHT_IS_LONG"),
        ("BL_CROWN_CHK1", "CROWN_CHK"),
        ("BL_CROWN_CHK2", "CROWN_CHK"),
        ("BL_RING_TICK", "NOTIFY"),
        ("BL_CROWN_NTF", "NOTIFY"),
        ("BL_RING_START1", "RING_START_1S"),
        ("BL_RING_START2", "RING_START_1S"),
        ("BL_RING_START3", "RING_START_1S"),
        ("BL_RTW_ACTIVE", "RTW_ACTIVE"),
        ("BL_ALERT_PLAY", "SND_PLAY"),
        ("BL_AL_OFF", "AL_OFF"),
        ("BL_SNZ_RING", "AL_SHOW"),
        ("BL_SNZ_OPEN", "OPEN_VIEW"),
        ("BL_STORM_OPEN", "STORM_OPEN"),
        ("BL_RESET_YES", "REPLACE_VIEW"),
        ("BL_AL_LIGHT", "LIGHT_ON"),
        ("BL_LROW_HIDE", "LROW_HIDE"),
        ("BL_LROW_INIT", "LROW_OBJ_INIT"),
        ("BL_TIME_SYNC", "TIME_SYNC"),
        ("BL_AB_NOTIFY", "NOTIFY"),
        ("BL_TIME_DISPATCH", "TIME_DISPATCH"),
        ("BL_HEAD_CALC", "HEAD_CALC"),
        ("BL_MAG_START", "MAG_START"),
    ):
        m, note = match_code(ref, tgt, P.SITE[k], lengths=(40, 32, 24, 16), pre=12)
        if m is not None:
            dst = decode_bl(tgt, m)
            exp = res["FUNC"].get(target_fn_key)
            if dst is not None and (exp is None or dst == exp):
                record("SITE", k, m, "BL->0x%X (%s)" % (dst, note))
            else:
                record("SITE", k, None, "BL target mismatch (got %s, exp %s)" % (hex(dst) if dst else None, hex(exp) if exp else None))
        else:
            record("SITE", k, None, note)

    # BL hook lists (several call sites of one function)
    for k, target_fn_key in (("BL_LIGHT_UPD", "LIGHT_UPD"), ("BL_SUN_HM", "SUN_HM"), ("BL_AB_WATER", "AB_SET"), ("BL_STATUS_BATT", "PANEL_SET")):
        got = []
        for va in P.SITE[k]:
            m, _ = match_code(ref, tgt, va, lengths=(40, 32, 24, 16), pre=12)
            if m is not None and decode_bl(tgt, m) == res["FUNC"].get(target_fn_key):
                got.append(m)
        record("SITE", k, got if len(got) == len(P.SITE[k]) else None,
               "BL->%s %d/%d" % (target_fn_key, len(got), len(P.SITE[k])))
    got = []
    for va, fn in zip(P.SITE["BL_ROWS_INIT"], ("ALTI_SEL_INIT", "BARO_SEL_INIT", "DIVE_SEL_INIT")):
        m, _ = match_code(ref, tgt, va, lengths=(40, 32, 24, 16), pre=12)
        if m is not None and decode_bl(tgt, m) == res["FUNC"].get(fn):
            got.append(m)
    record("SITE", "BL_ROWS_INIT", got if len(got) == 3 else None, "BL->*_SEL_INIT %d/3" % len(got))
    vt = res["FUNC"].get("VIEW_TMO")
    calls = [va for va in range(LOAD, LOAD + 0x40000, 2) if vt is not None and decode_bl(tgt, va) == vt]
    record("SITE", "BL_VIEW_TMO", calls if len(calls) == len(P.SITE["BL_VIEW_TMO"]) else None, "callers of VIEW_TMO: %d" % len(calls))
    # PWM interrupt vector: the vector-table word holding PWM_ISR|1
    isr = res["FUNC"].get("PWM_ISR")
    vec = [va for va in range(LOAD, LOAD + 0x100, 4) if isr is not None and tgt.u32(va) == isr | 1]
    record("SITE", "PWM_VEC", vec[0] if len(vec) == 1 else None, "vector table" if len(vec) == 1 else "hits=%d" % len(vec))

    m, note = match_code(ref, tgt, P.SITE["SECV_EXPIRE"], lengths=(32, 24, 16), pre=6)
    if m is not None and tgt.u16(m) & 0xFF00 != 0xD100:
        m, note = None, "not a bne"
    record("SITE", "SECV_EXPIRE", m, note)

    # ---- 11b. single-instruction sites (matched by surrounding code, checked by opcode) ----
    for k, want in (("CS_LIM1", 0x21B4), ("CS_LIM2", 0x22B4), ("LROW_FB_RESET", 0x7181),
                    ("DEPTH_MAX_BLT", 0xDB02), ("ALT_IDX_CMP", 0x2910), ("ALT_IDX_MAX", 0x200F),
                    ("AL_DISMISS_BNE", 0xD106), ("SNZ_ARM", 0x2005), ("SNZ_RELOAD", 0x2005), ("DECL_SIGN", 0x200F), ("IRQ_PWM_PRIO", 0x2103),
                    ("SNZ_REP_ARM", 0x200C), ("TEMP_STORE", 0x8800), ("CROWN_STEP", 0x310B),
                    ("HOLD_INIT1", 0x200F), ("HOLD_INIT2", 0x210F), ("HOLD_GATE", 0x7800), ("STORM_CMP", 0x1A40),
                    ("PRES_REQ_IN", 0x0006), ("PROF_IN", 0x4C00), ("HOLD_LEFT", 0x4D00), ("RTW_PARAM", 0xA804),
                    ("MAG_ACAL", 0x7EA0)):
        m, note = match_code(ref, tgt, P.SITE[k], lengths=(32, 24, 16), pre=8)
        if m is not None and tgt.u16(m) & (0xFF00 if k in ("HOLD_LEFT", "PROF_IN") else 0xFFFF) != want:
            m, note = None, "opcode 0x%04X != 0x%04X" % (tgt.u16(m), want)
        if m is not None and k in ("SNZ_REP_ARM", "TEMP_STORE") and tgt.u16(m + 2) & 0xFF00 != 0x4900:
            m, note = None, "next opcode 0x%04X != ldr r1,=" % tgt.u16(m + 2)
        if m is not None and k == "RTW_PARAM" and tgt.u16(m + 2) != 0xE003:
            m, note = None, "next opcode 0x%04X != b.n +6" % tgt.u16(m + 2)
        if m is not None and k == "IRQ_PWM_PRIO" and tgt.u16(m + 2) != 0x200D:
            m, note = None, "next opcode 0x%04X != movs r0,#13" % tgt.u16(m + 2)
        record("SITE", k, m, note)
    for k in ("ALT_RANGE_LIT", "ALT_TAB_LIT"):
        tl, _, tn = transfer_literal(ref, tgt, P.SITE[k])
        record("SITE", k, tl, tn)
    # altitude display number formats: s16 {.., -500, 10363} (type 3) and s32 {.., -1640, 33988} (type 0x0e)
    m16 = [h for h in tgt.find_all(struct.pack("<hh", -500, 10363), step=4) if tgt.u32(h - 8) & 0xFF == 3]
    record("SITE", "ALT_DISP_MIN", m16 if len(m16) == len(P.SITE["ALT_DISP_MIN"]) else None,
           "s16 -500/10363 formats: %d" % len(m16))
    m32 = [h for h in tgt.find_all(struct.pack("<ii", -1640, 33988), step=4) if tgt.u32(h - 8) & 0xFF == 0x0E]
    record("SITE", "ALT_DISP_MIN_FT", m32 if len(m32) == len(P.SITE["ALT_DISP_MIN_FT"]) else None,
           "s32 -1640/33988 formats: %d" % len(m32))

    # ---- 12. RAM addresses via literal transfer ----
    for k, ref_ram in P.RAM.items():
        if k in ("UP_ICON", "UP_ICON_SEL"):
            # only referenced from panel data: appClockUpperRightIconSelectPanel = {3, name, list, n, var}
            hits = tgt.find_named_obj("appClockUpperRightIconSelectPanel", name_field_off=4)
            val = tgt.u32(hits[0] + (16 if k == "UP_ICON" else 20)) if len(hits) == 1 else None
            record("RAM", k, val, "var of appClockUpperRightIconSelectPanel" if val else "panel hits=%d" % len(hits))
            continue
        if k == "FREE_RAM":
            # FREE_RAM is at the end of .bss / crash record — must be checked against startup zero-fill / SP.
            record("RAM", k, None, "MANUAL: check .bss end + crash record before CSTACK")
            continue
        val, note = find_ram_via_refs(ref, tgt, ref_ram, res["FUNC"], P.FUNC)
        record("RAM", k, val, note)

    # members of structures: no literal of their own
    for k, rec, off in (("CS_OFFS", (18, 0x35), 1), ("SUN_LAT", (5, 0xA3), 10)):
        hits = [tgt.u32(h + 4) for h in tgt.find_all(struct.pack("<I", rec[0]), step=4)
                if tgt.in_flash(h + 12) and tgt.u32(h + 8) == 0 and tgt.u32(h + 12) == rec[1] and tgt.u32(h + 4) >> 16 == 0x2000]
        record("RAM", k, hits[0] + off if len(hits) == 1 else None, "persObj size %d ee 0x%X + %d (verify)" % (rec[0], rec[1], off))
        missing[:] = [m for m in missing if not m.startswith("RAM.%s (no" % k)]
    # selects used by code: transfer every literal that points to them
    for k in ("ALTI_ROWS", "BARO_ROWS", "DIVE_ROWS", "MODE_SEL"):
        vals = set()
        for lit in ref.find_u32_refs(P.DATA[k]):
            try:
                tl, tv, _ = transfer_literal(ref, tgt, lit)
            except Exception:
                continue
            if tl is not None:
                vals.add(tv)
        record("DATA", k, vals.pop() if len(vals) == 1 else None, "literals: %d values" % len(vals))

    # ---- 13. FIELD_TAB: field getter table {1, getter, arg} x n; fields 0x0C and 0x0D are {1, GET_U8, AL_ON} ----
    ft = None
    gu8, alon = res["FUNC"].get("GET_U8"), res["RAM"].get("AL_ON")
    if gu8 is not None and alon is not None:
        hits = tgt.find_all(struct.pack("<III", 1, gu8 | 1, alon), step=4)
        if len(hits) == 2 and hits[1] == hits[0] + 12:
            ft = hits[0] - 0x0C * 12
    record("DATA", "FIELD_TAB", ft, "fields 0x0C/0x0D = {1, GET_U8, AL_ON}" if ft else "not found")
    # battery low flag: arg of the battery board field (0x81)
    if ft is not None and "FLD_BATT" in P.IDS:
        res["RAM"]["BATT_LOW"] = tgt.u32(ft + 12 * P.IDS["FLD_BATT"] + 8)
        notes["RAM.BATT_LOW"] = "FIELD_TAB[FLD_BATT].arg"
        missing[:] = [m for m in missing if not m.startswith("RAM.BATT_LOW ")]

    # ---- 14. Corium 1.2.2: named panels / views and their child slots ----
    for k, name, off in (("PNL_COMP_FRAME", "appCompassModeFramePanel", 4), ("PNL_BARO_TREND", "appBaroTrendPanel", 4),
                         ("PNL_BATT_LOW", "appBatteryLowPanel", 4), ("PNL_TEMP", "appTemperaturePanel", 4),
                         ("PNL_BGRAPH", "appBaroGraphPanel", 4), ("PNL_DT", "appDTPanel", 4),
                         ("VIEW_ANATEL", "appAboutAnatelView", 0), ("VIEW_SNOOZE", "appClockSnoozeView", 0),
                         ("VIEW_SW", "appStopWatchView", 0), ("VIEW_TIMER", "appTimerView", 0),
                         ("VIEW_TIMER_SET", "appTimerSettingView", 0), ("VIEW_DT_SET", "appDualTimeSettingView", 0)):
        hits = tgt.find_named_obj(name, name_field_off=off)
        record("DATA", k, hits[0] if len(hits) == 1 else None,
               "named '%s'" % name if len(hits) == 1 else "named hits=%d" % len(hits))

    # seconds circle panel data (Analog ring) and the type 8 ring renderer call
    hits = tgt.find_named_obj("appTimeSecondCirclePanel", name_field_off=4)
    scd = tgt.u32(hits[0] + 12) if len(hits) == 1 else None
    record("DATA", "SEC_CIRCLE_DATA", scd if scd and tgt.u32(scd) == 8 else None, "appTimeSecondCirclePanel data (type 8)")
    m, note = match_code(ref, tgt, P.SITE["RING_DRAW"], lengths=(32, 24, 16), pre=8)
    ra = res["FUNC"].get("RING_ARC")
    if m is not None and (tgt.u16(m) != 0x6840 or ra is None or decode_bl(tgt, m + 2) != ra):
        m, note = None, "not 'ldr r0,[r0,#4]; bl RING_ARC'"
    record("SITE", "RING_DRAW", m, note)
    m, note = match_code(ref, tgt, P.SITE["AB_MOVE_ABS"], lengths=(32, 24, 16), pre=8)
    ab = res["FUNC"].get("ABS16")
    if m is not None and (ab is None or decode_bl(tgt, m) != ab or tgt.u16(m + 4) != 0x2805):
        m, note = None, "not 'bl ABS; cmp r0,#5'"
    record("SITE", "AB_MOVE_ABS", m, note)

    # lock toggle key table: {fn, 0x64} where fn flips KEYLOCK bit 0 and notifies 4; SITE = the {table, 4} reference
    lk = None
    kl_ram = res["RAM"].get("KEYLOCK")
    for h in tgt.find_all(struct.pack("<I", 0x64), step=4):
        fn = tgt.u32(h - 4)
        if not (fn & 1) or not tgt.in_flash(fn):
            continue
        f = fn - 1
        if tgt.raw(f + 4, 12) != bytes.fromhex("017849 1cca07d20f0270 0420".replace(" ", "")):
            continue
        lit = (f + 2 + 4 + (tgt.u16(f + 2) & 0xFF) * 4) & ~3
        if tgt.u32(lit) != kl_ram:
            continue
        refs_ = [r for r in tgt.find_u32_refs(h - 4) if tgt.u32(r + 4) == 4]
        if len(refs_) == 1:
            lk = refs_[0]
    record("SITE", "LOCK_KEYS_REF", lk, "lock toggle key table ref" if lk else "not found")

    def child_slot(vname, panel):
        vs = tgt.find_named_obj(vname, name_field_off=0)
        if len(vs) != 1 or panel is None:
            return None
        ch, n = tgt.u32(vs[0] + 4), tgt.u32(vs[0] + 8) & 0xFF
        got = [ch + 12 * i + 8 for i in range(n) if tgt.u32(ch + 12 * i + 8) == panel]
        return got[0] if len(got) == 1 else None

    mode_views = ("appAltiBaroView", "appBarometerView", "appCompassView", "appSnorkelingView")
    frames = [child_slot(v, res["DATA"].get(f)) for v, f in zip(mode_views, ("PNL_ALTI_FRAME", "PNL_BARO_FRAME",
                                                                            "PNL_COMP_FRAME", "PNL_DIVE_FRAME"))]
    record("SITE", "MODE_FRAMES", frames if None not in frames else None, "mode view frame children")
    ct = child_slot("appClockView", res["DATA"].get("PNL_BARO_TREND"))
    record("SITE", "CLOCK_TREND", ct, "appClockView trend child" if ct else "not found")
    at = child_slot("appAltimeterView", res["DATA"].get("PNL_BARO_TREND"))
    record("SITE", "ALTI_TREND", at, "appAltimeterView trend child" if at else "not found")
    lows = [child_slot(v, res["DATA"].get("PNL_BATT_LOW")) for v in ("appClockView",) + mode_views]
    record("SITE", "BATT_LOW_REFS", lows if None not in lows else None, "battery low children")
    tl, _, tn = transfer_literal(ref, tgt, P.SITE["BATT_LOW_LIT"])
    if tl is not None and tgt.u32(tl) != res["DATA"].get("PNL_BATT_LOW"):
        tl, tn = None, "literal is not appBatteryLowPanel"
    record("SITE", "BATT_LOW_LIT", tl, tn)
    got = []
    for va in P.SITE["BL_LROW_NEXT"]:
        m, _ = match_code(ref, tgt, va, lengths=(40, 32, 24, 16), pre=12)
        if m is not None and decode_bl(tgt, m) == res["FUNC"].get("LROW_NEXT"):
            got.append(m)
    lp = tgt.find_named_obj("appClockUpperRightIconSelectPanel", name_field_off=4)
    record("SITE", "UP_ICON_PNL", lp[0] if len(lp) == 1 else None, "icon select panel hits=%d" % len(lp))
    ba = tgt.find_named_obj("appClockBackArrowSelectPanel", name_field_off=4)
    record("SITE", "BACK_ARR_PNL", ba[0] if len(ba) == 1 else None, "back arrow select panel hits=%d" % len(ba))
    m, note = match_code(ref, tgt, P.SITE["LROW_ICON_CLR"], lengths=(40, 32, 24, 16), pre=12)
    if m is not None and (tgt.u16(m) != 0x7720 or tgt.u16(m + 2) != 0x2102):
        m, note = None, "not 'strb r0,[r4,#28]; movs r1,#2'"
    record("SITE", "LROW_ICON_CLR", m, note)
    record("SITE", "UP_ICON_LIST", tgt.u32(lp[0] + 8) if len(lp) == 1 else None, "icon select list hits=%d" % len(lp))
    record("SITE", "BL_LROW_NEXT", got if len(got) == len(P.SITE["BL_LROW_NEXT"]) else None,
           "BL->LROW_NEXT %d/%d" % (len(got), len(P.SITE["BL_LROW_NEXT"])))
    m, note = match_code(ref, tgt, P.SITE["LOCK_VIEW_CMP"], lengths=(32, 24, 16), pre=8)
    if m is not None and (tgt.u16(m) & 0xFF00 != 0x4900 or tgt.u16(m + 2) != 0x4288):
        m, note = None, "not 'ldr r1,=..; cmp r0,r1'"
    record("SITE", "LOCK_VIEW_CMP", m, note)

    # ---- 15. Corium 1.4.2: countdown repeat, Baro mode graph / pressure, Reference QNH / Real, alarm tone ----
    for k, name, off in (("PNL_SNZ_YESNO", "appClockSnoozeYesNoPanel", 4), ("PNL_CD_UPPER", "appTimerSettingUpperContainerPanel", 4),
                         ("PNL_CD_TITLE", "appTimerSettingUpperLabelPanel", 4), ("PNL_BARO_MID", "appBarometerViewPanel", 4),
                         ("VIEW_SL_ED", "appSealevelSettingView", 0), ("LV_BGRAPH", "appBaroGraphLowerView", 0),
                         ("PNL_RING_IND", "appSettingsMenuIndPanel", 4)):
        hits = tgt.find_named_obj(name, name_field_off=off)
        record("DATA", k, hits[0] if len(hits) == 1 else None,
               "named '%s'" % name if len(hits) == 1 else "named hits=%d" % len(hits))

    def keys_child(view):
        """{HND_KEYS, 0, data} child of a view -> (slot of data, data)"""
        if view is None:
            return None, None
        ch, n = tgt.u32(view + 4), tgt.u32(view + 8) & 0xFF
        got = [ch + 12 * i + 8 for i in range(n) if tgt.u32(ch + 12 * i) == P.DATA["HND_KEYS"]] if "HND_KEYS" in P.DATA else []
        return (got[0], tgt.u32(got[0])) if len(got) == 1 else (None, None)

    slot, data = keys_child(res["DATA"].get("VIEW_SL_ED"))
    record("SITE", "SL_ED_KEYS_CHILD", slot, "appSealevelSettingView key child" if slot else "not found")
    record("DATA", "SL_ED_KEYS", data, "its data {table, 2}" if data else "not found")
    slot, _ = keys_child(res["DATA"].get("VIEW_TIMER_SET"))
    record("SITE", "CD_KEYS_REF", slot and tgt.u32(slot), "appTimerSettingView key child data" if slot else "not found")
    bm = child_slot("appBarometerView", res["DATA"].get("PNL_BARO_MID"))
    record("SITE", "BARO_MID_CHILD", bm, "appBarometerView middle child" if bm else "not found")
    lv = res["DATA"].get("LV_BGRAPH")
    ll = [r for r in tgt.find_u32_refs(lv)] if lv else []
    record("SITE", "BARO_LOWER_LIST", ll[0] if len(ll) == 1 else None, "Baro bottom-row list refs=%d" % len(ll))
    ae = res["DATA"].get("VIEW_SL_ED")
    ri = [r for r in tgt.find_u32_refs(ae) if tgt.in_flash(tgt.u32(r - 8)) and tgt.u32(r - 8) & 1 and tgt.u32(r - 4) < 0x200] if ae else []
    record("SITE", "REF_SL_ITEM", ri[0] if len(ri) == 1 else None, "menu item -> pressure editor refs=%d" % len(ri))
    cp = res["RAM"].get("CROWN_PROG")
    sel = [h for h in tgt.find_all(struct.pack("<I", cp - 1), step=4) if tgt.u32(h - 8) == 1 and tgt.in_flash(tgt.u32(h - 4))] if cp else []
    record("SITE", "SEL_SPIN_FN", sel[0] - 4 if len(sel) == 1 else None, "selector {1, fn, &spinner flag} hits=%d" % len(sel))
    st = tgt.find_all(b"002244    \x00")
    record("DATA", "AT_STOCK", st[0] if len(st) == 1 else None, "alarm melody hits=%d" % len(st))
    for k, fn in (("BL_CD_TSTOP", "TIMER_STOP"), ("BL_CD_STOP", "CD_STOP"), ("BL_CD_RELOAD", "CD_RELOAD"),
                  ("BL_BG_SHIFT", "BG_SHIFT"), ("BL_BG_ADJ", "BG_ADJ")):
        m, note = match_code(ref, tgt, P.SITE[k], lengths=(32, 24, 16), pre=8)
        if m is not None and decode_bl(tgt, m) != res["FUNC"].get(fn):
            m, note = None, "not bl %s" % fn
        record("SITE", k, m, note)

    m, note = match_code(ref, tgt, P.FUNC["IOSC_OFF"], lengths=(32, 24, 16), pre=0)
    record("FUNC", "IOSC_OFF", m, note)
    m, note = match_code(ref, tgt, P.SITE["BL_IOSC_OFF"], lengths=(32, 24, 16), pre=8)
    if m is not None and decode_bl(tgt, m) != res["FUNC"].get("IOSC_OFF"):
        m, note = None, "not bl IOSC_OFF"
    record("SITE", "BL_IOSC_OFF", m, note)
    m, note = match_code(ref, tgt, P.SITE["TOOL_FRAME_CHK"], lengths=(32, 24, 16), pre=8)
    record("SITE", "TOOL_FRAME_CHK", m, note)
    m, note = match_code(ref, tgt, P.FUNC["UDIV"], lengths=(32, 24, 16), pre=0)
    record("FUNC", "UDIV", m, note)
    m, note = match_code(ref, tgt, P.SITE["BL_BZ_DUTY"], lengths=(32, 24, 16), pre=8)
    if m is not None and decode_bl(tgt, m) != res["FUNC"].get("UDIV"):
        m, note = None, "not bl UDIV"
    record("SITE", "BL_BZ_DUTY", m, note)
    vs = tgt.find_named_obj("appBtSyncSyncView", 0)
    record("DATA", "VIEW_SYNC", vs[0] if len(vs) == 1 else None, "named view hits=%d" % len(vs))
    si = sorted(tgt.find_u32_refs(res["DATA"]["VIEW_SYNC"])) if res["DATA"].get("VIEW_SYNC") else []
    record("SITE", "SYNC_ITEMS", si if len(si) == 2 else None, "VIEW_SYNC menu refs=%d" % len(si))
    vr = tgt.find_named_obj("appRootView", 0)
    record("DATA", "VIEW_ROOT", vr[0] if len(vr) == 1 else None, "named view hits=%d" % len(vr))
    # 1.7.3: watch-face steps view, General > Step, RTC interrupt vector
    for sec, k, nm in (("DATA", "VIEW_STEP", "appStepCountView"), ("SITE", "STEP_VIEW", "appStepSettingView")):
        hits = tgt.find_named_obj(nm, 0)
        record(sec, k, hits[0] if len(hits) == 1 else None, "named view hits=%d" % len(hits))
    sl = [transfer_literal(ref, tgt, lit) for lit in P.SITE["STEP_VIEW_LITS"]]
    sl = [t[0] for t in sl if t[0] is not None and t[1] == res["DATA"].get("VIEW_STEP")]
    record("SITE", "STEP_VIEW_LITS", sl if len(sl) == len(P.SITE["STEP_VIEW_LITS"]) else None, "literals: %d" % len(sl))
    isr = res["FUNC"].get("RTC_ISR")
    vec = LOAD + 4 * (16 + 4)
    record("SITE", "RTC_VEC", vec if isr is not None and tgt.u32(vec) == isr | 1 else None, "vector 20 (IRQ 4)")
    lt_ref = res["SITE"].get("LOCK_KEYS_REF")
    lt_fn = (tgt.u32(tgt.u32(lt_ref)) & ~1) if lt_ref else None
    record("FUNC", "LOCK_TOGGLE", lt_fn, "lockKeys[0].fn" if lt_fn else "not found")
    ft = res["DATA"].get("FIELD_TAB")
    sr_hm = tgt.u32(ft + 0x1D * 12 + 8) if ft else None
    record("RAM", "SR_HM", sr_hm, "FIELD_TAB[0x1D].arg" if sr_hm else "not found")
    t_unit = tgt.u32(ft + 0x35 * 12 + 8) if ft else None
    record("RAM", "TEMP_UNIT", t_unit, "FIELD_TAB[0x35].arg" if t_unit else "not found")
    dt_hm = tgt.u32(ft + 0x19 * 12 + 8) if ft else None
    record("RAM", "DT_HM", dt_hm, "FIELD_TAB[0x19].arg" if dt_hm else "not found")
    for k in ("EE_WRITE", "DT_APPLY", "DT_SAVE", "IMU_READ", "IMU_SENS_EN", "FAST_OFF", "BZ_SET", "CLK_REQ", "CLK_REL", "WDT_KICK", "BLIT"):
        m, note = match_code(ref, tgt, P.FUNC[k], lengths=(32, 24, 16), pre=0)
        record("FUNC", k, m, note)
    bz = res["FUNC"].get("BZ_SET")
    bz_calls = []
    if bz:
        for off in range(0, len(tgt.b) - 4, 2):
            va = LOAD + off
            if decode_bl(tgt, va) == bz:
                bz_calls.append(va)
    record("SITE", "BL_BZ_SET", bz_calls if len(bz_calls) == 2 else None, "bl BZ_SET hits=%d" % len(bz_calls))
    fo = res["FUNC"].get("FAST_OFF")
    fo_calls = []
    if fo:
        for off in range(0, len(tgt.b) - 4, 2):
            va = LOAD + off
            if decode_bl(tgt, va) == fo:
                fo_calls.append(va)
    record("SITE", "BL_FAST_OFF", fo_calls if len(fo_calls) == 4 else None, "bl FAST_OFF hits=%d" % len(fo_calls))
    dtr = tgt.find_u32_refs(res["DATA"]["VIEW_DT_SET"]) if res["DATA"].get("VIEW_DT_SET") else []
    record("SITE", "DT_SET_LIT", dtr[0] if len(dtr) == 1 else None, "VIEW_DT_SET literal refs=%d" % len(dtr))
    for k, nm in (("SET_VIEW", "appSettingsMenuView"), ("SETS_VIEW", "appSettingsMenuWithSyncView")):
        h = tgt.find_named_obj(nm, 0)
        record("SITE", k, h[0] if len(h) == 1 else None, "named view hits=%d" % len(h))

    # 1.7.3: Stealth (buzzer start of the sound player), step counter client, COMP bottom rows, pressure driver
    for k in ("STEP_CL", "CS_ROWS_INIT"):
        m, note = match_code(ref, tgt, P.FUNC[k], lengths=(32, 24, 16), pre=0)
        record("FUNC", k, m, note)
    m, note = match_code(ref, tgt, P.SITE["BL_SND_BZ"], lengths=(32, 24, 16), pre=8)
    if m is not None and decode_bl(tgt, m) != res["FUNC"].get("BZ_START"):
        m, note = None, "not bl BZ_START"
    record("SITE", "BL_SND_BZ", m, note)
    m, note = match_code(ref, tgt, P.SITE["COMP_ROWS_N"], lengths=(32, 24, 16), pre=8)
    if m is not None and tgt.u16(m) != 0x2206:
        m, note = None, "not movs r2,#6"
    record("SITE", "COMP_ROWS_N", m, note)
    tl, _, tn = transfer_literal(ref, tgt, P.SITE["COMP_ROWS_HIDE"])
    record("SITE", "COMP_ROWS_HIDE", tl, tn)
    for site, k, n in (("COMP_ROWS", "COMP_ROW", 6), ("COMPS_ROWS", "COMP_ROW_S", 5)):
        val = res["RAM"].get(k)
        cr = [r - 8 for r in tgt.find_u32_refs(val) if tgt.in_flash(tgt.u32(r - 8)) and tgt.u32(r - 4) == n] if val else []
        record("SITE", site, cr[0] if len(cr) == 1 else None, "{list, %d, %s} hits=%d" % (n, k, len(cr)))
    ci = res["FUNC"].get("CS_ROWS_INIT")
    calls = [va for va in range(LOAD, LOAD + 0x40000, 2) if ci is not None and decode_bl(tgt, va) == ci]
    record("SITE", "BL_CS_ROWS", calls if len(calls) == 3 else None, "bl CS_ROWS_INIT hits=%d" % len(calls))
    vals = {t[1] for t in (transfer_literal(ref, tgt, lit) for lit in ref.find_u32_refs(P.DATA["PRES_DRV"]) if lit < 0x40000) if t[0] is not None}
    record("DATA", "PRES_DRV", vals.pop() if len(vals) == 1 else None, "literals: %d values" % len(vals))

    # 2.0.1: Stealth light, sunrise location, texts, bearing screen, 7 px font
    def code_at(va):
        for pre in (0, 8, 16, 24):
            m, note = match_code(ref, tgt, va, lengths=(48, 32, 24, 16), pre=pre)
            if m is not None:
                return m, note
        return None, "no unique sig match"
    for k, fn in (("BL_COLOR", "COLOR_APPLY"), ("BL_RTW_LIGHT", "LIGHT_ON_TMR"), ("BL_GET_STR", "GET_STR"), ("BL_BLIT", "BLIT")):
        vas = P.SITE[k] if isinstance(P.SITE[k], list) else [P.SITE[k]]
        ms = [code_at(va)[0] for va in vas]
        good = all(m is not None and decode_bl(tgt, m) == res["FUNC"].get(fn) for m in ms)
        record("SITE", k, (ms if isinstance(P.SITE[k], list) else ms[0]) if good else None, "bl %s" % fn)
    for k in ("SUN_LOC_LD", "SUN_DST_LD", "LANG_GET", "STOCK_LANG"):
        m, note = code_at(P.SITE[k])
        record("SITE", k, m, note)
    # the screen is opened by the bearing code: its literal, then children, headings and keys hang from it
    bv = {t[1] for t in (transfer_literal(ref, tgt, lit) for lit in ref.find_u32_refs(P.DATA["VIEW_BEARING"])) if t[0] is not None}
    bv = bv.pop() if len(bv) == 1 else None
    record("DATA", "VIEW_BEARING", bv, "literals of the bearing code")
    lit, val, note = transfer_literal(ref, tgt, P.SITE["BRG_CONT_LIT"])
    record("SITE", "BRG_CONT_LIT", lit, note)
    record("SITE", "BRG_CONT", val, "from BRG_CONT_LIT")
    row = [i for i in range(16) if ref.u32(ref.u32(P.DATA["VIEW_BEARING"] + 4) + 4 * i) == P.SITE["BRG_KEYS"]]
    kv = tgt.u32(tgt.u32(bv + 4) + 4 * row[0]) if bv and row else None
    good = kv and tgt.in_flash(kv) and tgt.u32(kv + 4) == ref.u32(P.SITE["BRG_KEYS"] + 4) and tgt.u32(tgt.u32(kv)) == res["FUNC"].get("BRG_UP", 0) | 1
    record("SITE", "BRG_KEYS", kv if good else None, "handler of VIEW_BEARING")
    glyphs = ref.raw(P.SITE["FONT0"], 64)
    f0 = tgt.find_all(glyphs)
    fp = tgt.find_u32_refs(f0[0]) if len(f0) == 1 else []
    record("SITE", "FONT0", f0[0] if len(f0) == 1 else None, "glyphs hits=%d" % len(f0))
    record("SITE", "FONT0_PTR", fp[0] if len(fp) == 1 else None, "pointer to FONT0 hits=%d" % len(fp))

    # view stack: its literals, and the depth limit (a u8 7 in flash, next to VIEW_SP in the literal pools)
    vs, vsp = res["RAM"].get("VIEW_STACK"), res["RAM"].get("VIEW_SP")
    word = tgt.u32
    words = range(LOAD, tgt.end - 3, 4)
    lits = [va for va in words if vs is not None and word(va) == vs]
    record("SITE", "VS_LITS", lits if len(lits) == 3 else None, "literals of VIEW_STACK: %d" % len(lits))
    cand = [word(va - 4) for va in lits if word(va - 8) == vsp and tgt.in_flash(word(va - 4)) and tgt.raw(word(va - 4), 1) == b"\x07"]
    lim = [va for va in words if cand and word(va) == cand[0]]
    record("SITE", "VS_MAX_LITS", lim if len(lim) == 2 else None, "literals of the view stack limit: %d" % len(lim))
    return res, notes, missing


def format_port_py(fw_ver_word, res, notes, ver_label):
    lines = [
        "# Port map for the Corium patches: Suunto Core 2 Application %s (load 0x12000)." % ver_label,
        "# Auto-generated by patches/find_anchors.py — review every entry, especially any None/MANUAL items.",
        "",
        "FW_VERSION_WORD = 0x%08X" % fw_ver_word,
        "",
    ]
    for sec in ("FUNC", "DATA", "RAM", "IDS", "SITE"):
        lines.append("%s = {" % sec)
        for k, v in res[sec].items():
            note = notes.get("%s.%s" % (sec, k), "")
            if v is None:
                val_s = "None  # TODO"
            elif isinstance(v, list):
                val_s = "[" + ", ".join("0x%X" % x for x in v) + "]"
            elif sec == "IDS" and v < 0x100 and not k.startswith("EE_") and k != "FLD_LIGHT":
                val_s = "%d" % v
            else:
                val_s = "0x%X" % v
            lines.append('    %-18s %s,  # %s' % ('"%s":' % k, val_s, note))
        lines.append("}")
        lines.append("")
    return "\n".join(lines)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--ref", required=True, help="reference sealed Application image (e.g. 1.14.2)")
    ap.add_argument("--ref-port", default="1_14_2", help="reference port map suffix")
    ap.add_argument("--target", required=True, help="target Application image to scan")
    ap.add_argument("--out", help="optional output path for generated port_<ver>.py")
    ap.add_argument("--verify-port", help="compare found values against an existing port map")
    a = ap.parse_args()

    P = load_port(a.ref_port)
    ref = Fw(open(a.ref, "rb").read())
    tgt = Fw(open(a.target, "rb").read())
    fw_ver_word = tgt.u32(LOAD + 0x34)
    maj = (fw_ver_word >> 24) & 0xFF
    minor = (fw_ver_word >> 16) & 0xFF
    patch = fw_ver_word & 0xFFFF
    ver_label = "%d.%d.%d" % (maj, minor, patch)

    res, notes, missing = locate_all(ref, P, tgt)

    total = sum(len(res[s]) for s in res)
    found = total - len(missing)
    print("Target %s (FW_VERSION_WORD=0x%08X): located %d/%d anchors" % (ver_label, fw_ver_word, found, total))
    if missing:
        print("Missing / manual (%d):" % len(missing))
        for m in missing:
            print("  - %s" % m)

    if a.verify_port:
        VP = load_port(a.verify_port)
        mismatches = 0
        for sec in ("FUNC", "DATA", "RAM", "IDS", "SITE"):
            exp_d = getattr(VP, sec)
            for k, exp_v in exp_d.items():
                got_v = res[sec].get(k)
                if k == "FREE_RAM" and got_v is None:
                    continue
                if got_v != exp_v:
                    print("MISMATCH %s.%s: got %r, expected %r (%s)" % (sec, k, got_v, exp_v, notes.get("%s.%s" % (sec, k))))
                    mismatches += 1
        print("Verification against port_%s.py: %d mismatches (excluding FREE_RAM)" % (a.verify_port, mismatches))

    if a.out:
        with open(a.out, "w", encoding="utf-8") as f:
            f.write(format_port_py(fw_ver_word, res, notes, ver_label))
        print("Wrote %s" % a.out)


if __name__ == "__main__":
    main()
