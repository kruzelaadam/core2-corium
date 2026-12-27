/* Corium 2.0.1, the parts that need tables: cities, sun / moon / sidereal location, summer time of the world, magnetic
 * declination (WMM2025), harbour tides (TICON-4), Czech name days and texts, Steps to go. No .data / .bss: everything
 * that changes lives in the KR block of corium_k.s, cleared at every start by early_init. Tables: kdata.py. */
typedef unsigned char u8;
typedef signed char s8;
typedef unsigned short u16;
typedef short s16;
typedef unsigned int u32;
typedef int s32;
typedef unsigned long long u64;

#include "gen/kdata.h"          /* N_CITY, N_HARB */
#include "gen/kport.h"          /* A_*: firmware addresses */

#define F(a) ((int (*)())((a) | 1))
/* RAM of the assembler part, exported by corium_k.s */
#define X(n) extern u8 x_##n[];
X(STL) X(GE_ID) X(GE_EDIT) X(TX_NAR) X(NE_ID) X(DT_CITY) X(NORTH) X(CG_ON) X(CG_DONE) X(CG_SUM) X(CG_PREV)
X(DEF_TZ) X(DSTZ) X(DST_ST) X(DT_CCUR) X(AL_SLOTS) X(AL_FIRE)
X(NAP_ON) X(NAP_REM) X(NAP_S) X(NAP_STEP) X(NAP_TON) X(NAP_TIDX)
#define A_STL ((u32)x_STL)
#define A_GE_ID ((u32)x_GE_ID)
#define A_GE_EDIT ((u32)x_GE_EDIT)
#define A_TX_NAR ((u32)x_TX_NAR)
#define A_NE_ID ((u32)x_NE_ID)
#define A_DT_CITY ((u32)x_DT_CITY)
#define A_NORTH ((u32)x_NORTH)
#define A_CG_ON ((u32)x_CG_ON)
#define A_CG_DONE ((u32)x_CG_DONE)
#define A_CG_SUM ((u32)x_CG_SUM)
#define A_CG_PREV ((u32)x_CG_PREV)

#define A_DEF_TZ ((u32)x_DEF_TZ)
#define A_DSTZ ((u32)x_DSTZ)
#define A_DST_ST ((u32)x_DST_ST)
#define A_DT_CCUR ((u32)x_DT_CCUR)

#define M8(a) (*(volatile u8 *)(a))
#define M16(a) (*(volatile u16 *)(a))

#define NONE 0xFFFF
#define LROW_N ((int)A_LROW_N)
#define D_CUSTOM 0xFFFF
#define D_HOME 0xFFFE
#define D_UTC 0xFFFD
#define D_NONE 0xFFFC

typedef struct { u8 r0, r1; s16 lat, lon; s8 zone; u8 dst; } Loc;       /* the stock sunrise location */
typedef struct { const char *name; s8 off; u8 reg, x, y; } Dt;          /* one entry of the old dtCities table */

typedef struct {
    u16 city, dtc, harb;                    /* 0   saved (EE_K, 13 bytes) */
    u8 srcs, srcm, srci;                    /* 6   sunrise, moon, sidereal: 0 the city, 1 custom */
    u8 decl, names, lang, tsrc;             /* 9   declination, name days, language, tide wave: 0 manual, 1 database / on / Czech */
    u8 bgo;                                 /* 13  bottom of the locked azimuth: 0 the azimuth, B_* */
    u16 go;                                 /* 14  Steps to go, not saved: 0 off, 1..99 x 10 m, 100.. = 1.0 km + x 0.1 km */
    Loc loc[3];                             /* 16  sunrise, moon, sidereal */
    Dt dt;                                  /* 40  the city of Dual time */
    s16 dval;                               /* 48  declination from the model, 0.1 degree, east + */
    u16 ged;                                /* 50  edited Steps to go */
    u32 dkey;                               /* 52  what dval was computed for */
    u8 lk, wasl, pk, lvl;                   /* 56  bearing locked; picker: kind, level */
    u8 pr, pc, pi, sel[3];                  /* 60  picker: region (with the special choices), country, record; select panels */
    u16 cidx, pad;                          /* 66  cp belongs to this city */
    const u8 *cp;                           /* 72 */
    u16 hidx, pad2;                         /* 76 */
    const u8 *hp;                           /* 80  harbour record */
    u32 t0;                                 /* 84  tide phases belong to this UTC minute */
    u32 ph[15];                             /* 88 */
    s16 am[15];                             /* 148 mm */
    s16 z0, big;                            /* 178 cm, mm */
    u32 en, et;                             /* 184 the last event asked for: now, its time */
    u8 ei, eh, cur[2];                      /* 192 its index, 0 high 1 low; Location menu */
    u32 hv, ht, hs;                         /* 196 hashes of the texts on the watch face */
    const char *ndp;                        /* 208 the name day of date ndk */
    u16 ndk, pad3;                          /* 212 */
    u32 lkey;                               /* 216 what loc[] was made from */
    u32 mask;                               /* 220 saved (EE_X, 7 bytes): bottom rows the user took away, a bit for each */
    u16 hz;                                 /* 224 the city of the main clock: D_HOME that of `city`, NONE custom (DEF_TZ, DSTZ) */
    u8 cyc;                                 /* 226 seconds of one turn of Cycle - 1 */
    u8 hreg;                                /* 227 summer time region of the main clock */
    u32 last;                               /* 228 minute of the last summer time check, 0: take the clock as it is */
    s16 mis;                                /* 232 minutes the clock runs off its zone: the phone is in another one */
    u8 syn, ri;                             /* 234 the phone has set the clock; Bottom rows: line */
    s16 nao;                                /* 236 Name day app: days from today */
    u8 chg, alp;                            /* alp: alarms that ring or snooze, a bit for each */
} K_;
#define K (*(K_ *)A_KR)
_Static_assert(sizeof(K_) == 240, "KR");
_Static_assert(sizeof(K_) <= 240, "KR: 240.. belongs to the .s files");

extern void ae_puts(const char *), pnum(u32, int), pdec(int, int), beep_ok(void), hb_redraw(void), clk_hm(int, int);
extern void lr_hold_end(void), li_alt(void), li_pres(void), li_temp(void), li_steps(void);
#define putc_(c) F(A_PUT_CHAR)(c)
extern int ph2(void), hold_mul(int), sinT(u32), cosT(u32), now2k(void), ne_put(int), steps_now(void);
extern void dt_apply_tz(Dt *), dt_fmt_utc(int), st_power(void);
extern const char dtEuStr[], dtAsStr[], dtAfStr[], dtOcStr[], dtCustStr[], dtUtcStr[], dtManStr[], offStr[], onStr[], dtLocStr[];
extern const char nAmStr[], sAmStr[], homeCStr[], cityStr[], tideStr[], notSetStr[], regionStr[], to2029Str[], gFriStr[], eMonStr[];
extern const char cgGoStr[], cgHereStr[], spMStr[], spYdStr[], spKmStr[], spMiStr[];
extern const u8 tdEdView[], cgPat[];
extern void lrow_fix(void);
extern u8 persK[], persX[], tzRec[], dzRec[];
extern const u8 defTzView[], lrowOrd[];
extern const char byCityStr[], *const rowNames[], *const dayNames[];
int zu_off(void);
extern const u8 brgSel[];

void *memcpy(void *d, const void *s, unsigned n)                /* the compiler calls it for struct copies */
{
    u8 *a = d;
    const u8 *b = s;
    while (n--) *a++ = *b++;
    return d;
}

static void redraw(void) { hb_redraw(); }
static int ft(void) { return M8(A_ALT_UNIT) == 1; }

/* ---------------------------------------------------------------- the tables of cities and harbours */

typedef struct { u8 r, c, i, nc, ni; u16 idx; const u8 *cty, *rec; } W;

static const u8 *skip(const u8 *p) { while (*p++); return p; }
#define RSZ(kind) ((kind) == 2 ? 41 : 6)
#define RNAME(kind, p) ((const char *)(p) + RSZ(kind))

/* record number idx, or (idx < 0) record i of country c of region r */
static int walk(W *w, int kind, int idx, int r, int c, int i)
{
    const u8 *p = kind == 2 ? kHarb : kCities;
    int n = 0;
    for (w->r = 0; w->r < 6; w->r++) {
        w->nc = *p++;
        for (w->c = 0; w->c < w->nc; w->c++) {
            w->ni = *p++;
            w->cty = p;
            p = skip(skip(p));
            for (w->i = 0; w->i < w->ni; w->i++, n++) {
                if (idx >= 0 ? n == idx : w->r == r && w->c == c && w->i == i) {
                    w->idx = n;
                    w->rec = p;
                    return 1;
                }
                p = skip(p + RSZ(kind));
            }
        }
    }
    return 0;
}

static int rd16(const u8 *p) { return (s16)(p[0] | p[1] << 8); }

static const u8 *city_rec(int idx)
{
    W w;
    if (K.cidx != idx || !K.cp) {
        if (!walk(&w, 0, idx, 0, 0, 0)) return 0;
        K.cp = w.rec;
        K.cidx = idx;
    }
    return K.cp;
}

/* ---------------------------------------------------------------- calendar, summer time of the world */

static int mdays(int y, int m) { return m == 2 ? 28 + !(y & 3) : 30 + ((m + (m >> 3)) & 1); }

/* minutes since 2000 -> date */
static void date_of(u32 min, int *y, int *m, int *d)
{
    int n = min / 1440, k;
    *y = 2000 + n * 4 / 1461;
    n -= ((*y - 2000) * 1461 + 3) / 4;
    for (*m = 1; n >= (k = mdays(*y, *m)); ++*m) n -= k;
    *d = n + 1;
}

/* region: month, not before this day, weekday (0 = Sunday), hour of standard time; then the same for its end; EU: UTC hours */
static const u8 dstR[7][8] = {
    {3, 25, 0, 1, 10, 25, 0, 1},            /* 1 EU */
    {3, 8, 0, 2, 11, 1, 0, 1},              /* 2 USA */
    {10, 1, 0, 2, 4, 1, 0, 2},              /* 3 Australia */
    {9, 24, 0, 2, 4, 1, 0, 2},              /* 4 New Zealand */
    {9, 2, 0, 0, 4, 1, 6, 23},              /* 5 Chile */
    {4, 24, 5, 0, 10, 25, 4, 23},           /* 6 Egypt */
    {3, 23, 5, 2, 10, 25, 0, 1},            /* 7 Israel */
};

/* 1 while the region has summer time at this UTC minute; off = its standard offset, 15 min */
static int dst_at(int reg, int off, int now)
{
    int y, m, d, k, day[2], t;
    const u8 *q;
    if (reg < 1 || reg > 7 || now < 1440) return 0;
    now += reg == 1 ? 0 : off * 15;
    date_of(now, &y, &m, &d);
    t = (m * 32 + d) * 24 + now % 1440 / 60;
    for (k = 0, q = dstR[reg - 1]; k < 2; k++, q += 4) {
        int i, w, dd = (y - 2000) * 365 + (y - 1997) / 4;       /* 1 January since 2000-01-01 (a Saturday) */
        for (i = 1; i < q[0]; i++) dd += mdays(y, i);
        w = (dd + q[1] - 1 + 6) % 7;                            /* weekday of the first possible day */
        day[k] = (q[0] * 32 + q[1] + (q[2] + 7 - w) % 7) * 24 + q[3];
    }
    return day[0] < day[1] ? t >= day[0] && t < day[1] : t >= day[0] || t < day[1];
}

int k_dst(int reg, int off) { return dst_at(reg, off, now2k() - zu_off()); }

static int city_off(const u8 *p)                                /* offset of a city now, 15 min */
{
    const s8 *z = kZones + 2 * (((p[5] << 8 | p[4]) >> 10) & 63);
    return z[0] + 4 * k_dst(z[1], z[0]);
}

/* ---------------------------------------------------------------- locations */

/* the clock runs this many minutes ahead of UTC */
int zu_off(void) { return (s8)M8(A_DEF_TZ) * 15 + (K.hreg && M8(A_DST_ST) == 1 ? 60 : 0) + K.mis; }

static void k_loc(void)
{
    const u8 *src = &K.srcs, *p = K.city != NONE ? city_rec(K.city) : 0;
    int k, sun = 0;
    for (k = 0; k < 3; k++) {
        Loc l = *(Loc *)A_SUN_LOC;
        if (p && !src[k]) {
            l.lat = rd16(p);
            l.lon = rd16(p + 2);
        }
        if ((p && !src[k]) || K.syn || K.hz != NONE) {          /* sunrise and sunset in the time of the watch */
            l.zone = zu_off() / 15;
            l.dst = 0;
        }
        if (((u32 *)&l)[0] != ((u32 *)&K.loc[k])[0] || ((u32 *)&l)[1] != ((u32 *)&K.loc[k])[1]) {
            K.loc[k] = l;
            if (!k) sun = 1;
        }
    }
    if (!sun) return;
    if (p && !src[0]) F(A_SUN_PHONE_CLR)();                     /* today's times from the phone are those of another place */
    F(A_SUN_CALC)(1);
}

static void k_dt(void)                                          /* the entry Dual time counts with */
{
    int i = K.dtc == D_HOME ? K.city : K.dtc;
    const u8 *p;
    W w;
    K.dt.name = dtUtcStr;
    K.dt.off = K.dt.reg = 0;
    if (i >= N_CITY || !(p = i == K.city ? city_rec(i) : walk(&w, 0, i, 0, 0, 0) ? w.rec : 0)) return;
    i = ((p[5] << 8 | p[4]) >> 10) & 63;
    K.dt.name = RNAME(0, p);
    K.dt.off = kZones[2 * i];
    K.dt.reg = kZones[2 * i + 1];
}

/* a city of Dual time minus the main clock, 15 min */
int dt_delta(const Dt *e)
{
    if (K.hz == NONE && !M8(A_DSTZ) && !K.syn) return e->off - (s8)M8(A_DEF_TZ);        /* no summer time wanted here */
    return e->off + 4 * k_dst(e->reg, e->off) - zu_off() / 15;
}

/* ---------------------------------------------------------------- the main clock: its zone and summer time */

static void set_clock(int min)                                  /* minutes since 2000; the seconds go on */
{
    int y, m, d;
    u16 dat[2];
    date_of(min, &y, &m, &d);
    M8(A_TIME + 4) = min % 1440 / 60;
    M8(A_TIME + 5) = min % 60;
    if (d != M8(A_TIME + 3)) {
        dat[0] = y;
        dat[1] = m | d << 8;
        F(A_DATE_SET)(dat);
        F(A_TIME_SET_POST)();                                   /* as after a synchronisation */
        F(A_DAY_CHECK)();
    }
    F(A_NOTIFY)(A_FLD_HOUR);
    F(A_NOTIFY)(A_FLD_MINUTE);
}

static void k_home(void)                                        /* DEF_TZ, hreg of the chosen city */
{
    W w;
    int id = K.hz == D_HOME ? K.city : K.hz;
    if (K.hz == NONE) K.hreg = M8(A_DSTZ) < 4 ? M8(A_DSTZ) : 0;
    else if (id < N_CITY && walk(&w, 0, id, 0, 0, 0)) {
        id = 2 * (w.rec[5] >> 2);
        M8(A_DEF_TZ) = kZones[id];
        K.hreg = kZones[id + 1];
    }
}

static int utc_now(void) { int n = now2k(); return n ? n - zu_off() : 0; }

static void zone_apply(int utc)                                 /* the zone has changed: the clock moves with it */
{
    k_home();
    K.mis = 0;
    M8(A_DST_ST) = dst_at(K.hreg, (s8)M8(A_DEF_TZ), utc);
    if (utc) set_clock(utc + zu_off());
    K.last = now2k();
    k_loc();
    k_dt();
    if (M8(A_DT_CITY) != 0xFF) dt_apply_tz(&K.dt);
}

/* the phone has set the clock (UTC seconds, its zone, its summer time flag): the clock stays as it is now, only what we
 * think of it follows. So an hour that is in it already is never added again. */
void k_sync(u32 utc, int zone, int dst)
{
    int st = dst_at(K.hreg, (s8)M8(A_DEF_TZ), (utc - 946684800u) / 60);
    M8(A_DST_ST) = st;
    K.mis = 0;
    K.mis = zone + (dst ? 60 : 0) - zu_off();
    K.last = now2k();
    K.syn = 1;
    K.lkey = 0;
}

void k_dst_tick(void)                                           /* 1 s: summer time comes and goes without the phone */
{
    int now = now2k(), st = M8(A_DST_ST), want, d = now - K.last;
    if (now == (int)K.last) return;
    if (!K.hreg) M8(A_DST_ST) = 0;
    else if ((want = k_dst(K.hreg, (s8)M8(A_DEF_TZ))) != st) {
        M8(A_DST_ST) = want;
        if (st < 2 && K.last && d > 0 && d <= 180) {            /* the clock ran on normally; set by hand it stays */
            d = want ? 60 : -60;
            if (K.mis) K.mis -= d;                              /* it shows the time of another place */
            else set_clock(now += d);
        }
    }
    K.last = now;
}

/* ---------------------------------------------------------------- alarms */

typedef struct { u8 on, h, m, mode, mask; } Al;
#define AL ((Al *)x_AL_SLOTS)
extern int al_daymask(int, int), sra_check_min(void);
extern void al_sync(void), persSave(const void *);
extern const u8 almRec[];
extern const u16 napTab[];
extern const char napAtStr[];
#define NAP_ON M8(x_NAP_ON)
#define NAP_REM (*(volatile u16 *)x_NAP_REM)
#define NAP_S M8(x_NAP_S)

/* 1 the clock has just skipped an hour, 2 this hour is here for the second time */
static int al_dst(void)
{
    int u = utc_now(), z = (s8)M8(A_DEF_TZ);
    if (!u || K.mis) return 0;                                  /* the clock of another place does not move with ours */
    return dst_at(K.hreg, z, u) ? !dst_at(K.hreg, z, u - 1) : 2 * dst_at(K.hreg, z, u - 60);
}

static void al_ring(int f)                                      /* as stock AL_CHECK: close a pending alert, then ring */
{
    M8(x_AL_FIRE) = f;
    M8(A_AL_HM) = M8(A_TIME + 4);                               /* the alert screen shows this time */
    M8(A_AL_HM + 1) = M8(A_TIME + 5);
    if (F(A_AL_RING_BUSY)()) F(A_AL_RING_END)();
    F(A_AL_RING_START)();
}

int al_minute(void)                                             /* minute observer (replaces the stock AL_MIN_OBS body) */
{
    int i, f = -1, t = M8(A_TIME + 4) * 60 + M8(A_TIME + 5), d = al_dst();
    if (M8(A_SNZ_IDLE)) K.alp = 0;
    for (i = 2; i >= 0; i--) {
        const Al *a = AL + i;
        u32 x = t - a->h * 60 - a->m;
        if (!a->on || x > (d == 1 ? 60 : 0) || (d == 2 && a->mode)) continue;
        if (!(al_daymask(a->mode, a->mask) >> M8(A_WEEKDAY) & 1)) continue;
        K.alp |= 1 << i;                                        /* all of this minute ring as one */
        f = i;
    }
    if (f < 0 && sra_check_min()) f = 5;
    if (f >= 0) al_ring(f);
    F(A_NOTIFY)(A_FLD_AL_BELL);                                 /* the icon follows the day of the next alarm (bell_get) */
    return 1;
}

void al_dismiss(void)                                           /* replaces bl AL_OFF in the alarm dismiss handler: Once switches itself off */
{
    int i, p = K.alp, c = 0;
    M8(x_AL_FIRE) = 0xFF;
    K.alp = 0;
    for (i = 0; i < 3; i++)
        if (p >> i & 1 && !AL[i].mode) c = 1, AL[i].on = 0;
    if (!c) return;
    persSave(almRec);
    al_sync();
}

void k_nap_tick(void)                                           /* 1 s */
{
    int s = M8(A_TIME + 6), d;
    if (NAP_ON == 2 && M8(A_SNZ_IDLE)) {                        /* dismissed, or the end of snoozing */
        NAP_ON = 0;
        al_sync();
    }
    if (NAP_ON != 1) return;
    d = s - NAP_S;                                              /* a busy watch may skip a second */
    if (d < 0) d += 60;
    NAP_S = s;
    d = NAP_REM - d;
    NAP_REM = d > 0 ? d : 0;
    if (d > 0) return;
    NAP_ON = 2;                                                 /* on (bell) until the ring / snooze ends */
    al_ring(4);
}

int k_nap_min(int s)                                            /* minute of the day (it may be tomorrow) in s seconds */
{
    return M8(A_TIME + 4) * 60 + M8(A_TIME + 5) + (M8(A_TIME + 6) + s) / 60;
}

void k_nap_bot(void)                                            /* "at 14:05" of the armed nap, or of the duration being picked */
{
    int s;
    if (M8(x_NAP_STEP)) s = napTab[M8(x_NAP_TIDX)] * 60;
    else if (NAP_ON == 1 && M8(x_NAP_TON)) s = NAP_REM;
    else return;
    s = k_nap_min(s) % 1440;
    ae_puts(napAtStr);
    clk_hm(s / 60, s % 60);
}

/* ---------------------------------------------------------------- picker: kind 0 city, 1 dual time, 2 harbour, 3 main clock */

static int specials(void) { return K.pk == 1 ? 2 + (K.city != NONE) : 1 + (K.pk == 3 && K.city != NONE); }

static int regions(int r)                                       /* record of region r */
{
    static const char *const n[6] = {dtEuStr, nAmStr, sAmStr, dtAsStr, dtAfStr, dtOcStr};
    return (int)n[r];
}

static const char *cname(const u8 *p)                           /* country in the chosen language */
{
    const u8 *q = skip(p);
    return (const char *)(K.lang && *q ? q : p);
}

void k_pk_enter(int kind)
{
    W w;
    int id;
    K.pk = kind;
    K.lvl = K.pc = K.pi = K.pr = 0;
    id = kind == 0 ? K.city : kind == 1 ? K.dtc : kind == 3 ? K.hz : K.tsrc ? K.harb : NONE;
    if (kind == 1 && M8(A_DT_CITY)) id = D_CUSTOM;
    if (id == D_UTC) K.pr = 1;
    else if (id == D_HOME) K.pr = specials() - 1;
    else if (walk(&w, kind, id, 0, 0, 0)) K.pr = specials() + w.r;
}

static void preset(void)                                        /* going deeper: on the saved choice when it is there */
{
    W w;
    int id = K.pk == 0 ? K.city : K.pk == 1 ? K.dtc : K.pk == 3 ? K.hz : K.harb;
    if (id >= D_NONE || !walk(&w, K.pk, id, 0, 0, 0) || w.r != K.pr - specials()) return;
    if (K.lvl == 1) K.pc = w.c;
    else if (w.c == K.pc) K.pi = w.i;
}

static int pwalk(W *w) { return walk(w, K.pk, -1, K.pr - specials(), K.pc, K.pi); }

int k_pk_step(int dir)
{
    W w;
    int n;
    u8 *v = &K.pr + K.lvl;
    if (!K.lvl) n = specials() + 6;
    else {
        pwalk(&w);
        n = K.lvl == 1 ? w.nc : w.ni;
    }
    n = *v + dir < 0 ? n - 1 : *v + dir >= n ? 0 : *v + dir;
    *v = n;
    if (K.lvl == 1) K.pi = 0;
    redraw();
    return 1;
}

static void save(void) { F(A_PERS_SAVE)(persK); }
static void save_x(void) { F(A_PERS_SAVE)(persX); }

int k_pk_next(void)
{
    W w;
    int s = specials(), id, utc = utc_now();
    if (K.lvl < 2 && K.pr >= s) {
        K.lvl++;
        if (K.lvl == 1) K.pc = 0;
        K.pi = 0;
        preset();
        redraw();
        return 1;
    }
    id = NONE;
    if (K.lvl == 2) {
        pwalk(&w);
        id = w.idx;
    }
    if (K.pk == 0) {
        if (id == NONE && K.hz == D_HOME) {                     /* no city: the clock keeps the zone of the last one */
            K.hz = K.city;
            save_x();
        }
        K.city = id;
        save();
        if (K.hz == D_HOME) zone_apply(utc);
        k_loc();
        k_dt();
        K.dkey = 0;
    } else if (K.pk == 1) {
        if (!K.lvl) id = K.pr == 0 ? D_CUSTOM : K.pr == 1 ? D_UTC : D_HOME;
        K.dtc = id;
        M8(A_DT_CITY) = id == D_CUSTOM ? 0xFF : 0;
        save();
        F(A_PERS_SAVE)(tzRec);
        if (id == D_CUSTOM) {
            F(A_REPLACE_VIEW)(A_VIEW_DT_SET);
            return 1;
        }
        k_dt();
        dt_apply_tz(&K.dt);
    } else if (K.pk == 3) {
        if (!K.lvl && !K.pr) {
            F(A_REPLACE_VIEW)(defTzView);                       /* UTC, then DST: k_ge_ok */
            return 1;
        }
        K.hz = K.lvl ? id : D_HOME;
        save_x();
        zone_apply(utc);
    } else {
        K.tsrc = K.lvl == 2;
        if (K.lvl == 2) K.harb = id;
        save();
        K.t0 = K.en = 0;
        if (!K.lvl) {
            F(A_REPLACE_VIEW)(tdEdView);
            return 1;
        }
    }
    beep_ok();
    F(A_GO_BACK)();
    return 1;
}

int k_pk_back(void)
{
    if (!K.lvl) {
        F(A_GO_BACK)();
        return 1;
    }
    K.lvl--;
    redraw();
    return 1;
}

void k_pk_top(void)
{
    W w;
    if (!K.lvl) ae_puts(K.pk == 0 ? cityStr : K.pk == 1 ? dtLocStr : K.pk == 3 ? (const char *)F(A_GET_STR)(A_STR_TIME) : tideStr);
    else if (K.lvl == 1) ae_puts((const char *)regions(K.pr - specials()));
    else if (pwalk(&w)) ae_puts(cname(w.cty));
}

void k_pk_mid(void)
{
    W w;
    int s = specials();
    if (!K.lvl) ae_puts(K.pr >= s ? (const char *)regions(K.pr - s) : K.pk == 0 ? offStr : K.pk == 2 ? dtManStr
                        : K.pr == 0 ? dtCustStr : K.pk == 3 ? byCityStr : K.pr == 1 ? dtUtcStr : homeCStr);
    else if (pwalk(&w)) ae_puts(K.lvl == 1 ? cname(w.cty) : RNAME(K.pk, w.rec));
}

static void height(int m) { pnum(ft() ? (m * 3281 + 500) / 1000 : m, 1); ae_puts(ft() ? " ft" : " m"); }

static void hm(int min)
{
    min %= 1440;
    clk_hm(min / 60, min % 60);
}

void k_pk_bot(void)
{
    W w;
    const u8 *p;
    int o;
    if (!K.lvl) {
        if (((K.pk == 1 && K.pr == 2) || (K.pk == 3 && K.pr == 1)) && (p = city_rec(K.city))) ae_puts(RNAME(0, p));
        else if (K.pk == 3 && !K.pr) dt_fmt_utc((s8)M8(A_DEF_TZ));
        else if (K.pr >= specials()) ae_puts(regionStr);
        return;
    }
    if (K.lvl == 1 || K.pk == 2 || !pwalk(&w)) {
        if (pwalk(&w)) {
            pnum(K.lvl == 1 ? K.pc + 1 : K.pi + 1, 1);
            putc_('/');
            pnum(K.lvl == 1 ? w.nc : w.ni, 1);
        }
        return;
    }
    p = w.rec;
    if (K.pk == 3 && ph2()) dt_fmt_utc(city_off(p));
    else if (ph2()) height((p[4] | (p[5] & 3) << 8) * 5);
    else if (K.pk == 0) dt_fmt_utc(kZones[2 * (p[5] >> 2)]);
    else {
        o = now2k() - zu_off() + city_off(p) * 15;
        hm(o);
    }
}

/* ---------------------------------------------------------------- magnetic declination, WMM2025 */

static float f_abs(float x) { return x < 0 ? -x : x; }

static float f_sqrt(float x)
{
    union { float f; u32 u; } v = {x};
    int i;
    if (x <= 0) return 0;
    v.u = 0x1FBD1DF5 + (v.u >> 1);
    for (i = 0; i < 3; i++) v.f = .5f * (v.f + x / v.f);
    return v.f;
}

static float f_sin(float x)                                     /* radians, any size of a few turns */
{
    float q;
    while (x > 3.14159265f) x -= 6.28318531f;
    while (x < -3.14159265f) x += 6.28318531f;
    if (x > 1.57079633f) x = 3.14159265f - x;
    if (x < -1.57079633f) x = -3.14159265f - x;
    q = x * x;
    return x * (1 + q * (-1.6666667e-1f + q * (8.3333310e-3f + q * (-1.9840874e-4f + q * 2.7525562e-6f))));
}
static float f_cos(float x) { return f_sin(x + 1.57079633f); }

static float f_atan2(float y, float x)                          /* degrees */
{
    float a = f_abs(y), b = f_abs(x), t = a > b ? b / a : b ? a / b : 0, q = t * t;
    t *= 57.2957795f * (.99997726f + q * (-.33262347f + q * (.19354346f + q * (-.11643287f + q * (.05265332f - q * .01172120f)))));
    if (a > b) t = 90 - t;
    if (x < 0) t = 180 - t;
    return y < 0 ? -t : t;
}

/* lat, lon 0.01 degree, height m, minutes since 2000 -> declination in 0.1 degree, east + */
int k_wmm(int lat, int lon, int alt, u32 min)
{
    const float R = .0174532925f;
    float fi = lat * .01f * R, la = lon * .01f * R, yr = (float)min / 525960.f - 25;
    float s = f_sin(fi), c = f_cos(fi), rc, x, z, r, st, ct, sm = 0, cm = 1, sl = f_sin(la), cl = f_cos(la);
    float pmm = 1, dmm = 0, bx = 0, by = 0, bz = 0, rn, rm;
    int n, m;
    if (yr > 5.5f) yr = 5.5f;
    rc = 6378.137f / f_sqrt(1 - 6.69437999e-3f * s * s);
    x = (rc + alt * .001f) * c;
    z = (rc * (1 - 6.69437999e-3f) + alt * .001f) * s;
    r = f_sqrt(x * x + z * z);
    ct = z / r;                                                 /* colatitude */
    st = x / r;
    if (st < 1e-4f) st = 1e-4f;
    rm = 6371.2f / r;
    rm *= rm;                                                   /* (a / r)^(m + 2) */
    for (m = 0; m <= 12; m++) {
        F(A_WDT_KICK)();
        float p1 = pmm, d1 = dmm, p2 = 0, d2 = 0, t;
        rn = rm;
        for (n = m; n <= 12; n++) {
            float p, d;
            if (n == m) p = p1, d = d1;
            else {
                float q = f_sqrt((float)((n - 1) * (n - 1) - m * m)), k = 1 / f_sqrt((float)(n * n - m * m)), g = 2 * n - 1;
                p = (g * ct * p1 - q * p2) * k;
                d = (g * (ct * d1 - st * p1) - q * d2) * k;
                p2 = p1, d2 = d1, p1 = p, d1 = d;
            }
            if (n) {
                const s16 *w = kWmm + 4 * (n * (n + 1) / 2 + m - 1);
                float f = n == 1 ? 1 : .1f, g = w[0] * f + w[2] * .1f * yr, h = w[1] * f + w[3] * .1f * yr;
                t = (g * cm + h * sm) * rn;
                bx += t * d;
                bz -= t * p * (n + 1);
                by += (g * sm - h * cm) * rn * m * p;
            }
            rn *= 6371.2f / r;
        }
        /* next m */
        t = m ? f_sqrt((float)(2 * m + 1) / (2 * m + 2)) : 1;
        d1 = t * (st * dmm + ct * pmm);
        pmm = t * st * pmm;
        dmm = d1;
        t = sm * cl + cm * sl;
        cm = cm * cl - sm * sl;
        sm = t;
        rm *= 6371.2f / r;
    }
    by /= st;
    /* down and north back to the ellipsoid: the angle between the two verticals */
    {
        float sd = ct * c - st * s, cd = st * c + ct * s;       /* sin, cos (geocentric - geodetic latitude) */
        bx = bx * cd - bz * sd;
    }
    s = f_atan2(by, bx) * 10;
    return (int)(s + (s < 0 ? -.5f : .5f));
}

static void k_decl(void)
{
    const u8 *p = K.city != NONE ? city_rec(K.city) : 0;
    Loc *l = (Loc *)A_SUN_LOC;
    int la = p ? rd16(p) : l->lat, lo = p ? rd16(p + 2) : l->lon;
    u32 t = now2k(), key;
    if (!t) t = 13148 * 1440;                                   /* no date: 2036 would be wrong, 2026 is near enough */
    key = (t / 43200 << 20) ^ (la * 257 + lo) ^ 0x80000000;
    if (key == K.dkey || !K.decl) return;
    K.dkey = key;
    F(A_CLK_REQ)();                                             /* 730 k instructions: 30 s on the 32 kHz idle clock, the watchdog bites after 8 s */
    K.dval = k_wmm(la, lo, p ? (p[4] | (p[5] & 3) << 8) * 5 : 0, t);
    F(A_CLK_REL)();
}

/* heading: what is added to the magnetic one, 0.1 degree; r6 of the caller = the stock settings */
int k_declination(const u8 *cfg)
{
    if (M8(A_NORTH)) return 0;
    if (K.decl) return K.dval;
    return (s8)cfg[15] * *(const u16 *)(cfg + 16);
}

/* ---------------------------------------------------------------- option views (GE_VIEW): bottom line, NEXT */

static void deg(int v, int pos, int neg)                        /* 0.01 degree */
{
    pdec((v < 0 ? -v : v) + 5, 2);
    putc_(' ');
    putc_(v < 0 ? neg : pos);
}

static void nd_print(void);

void k_ge_bot(void)
{
    int id = M8(A_GE_ID) - A_GE_SUN, e = M8(A_GE_EDIT), v;
    const u8 *p;
    if (id < 0) return;
    if (id < 3) {
        if (!e && K.city == NONE) ae_puts(notSetStr);
        else if (!e) {
            if ((p = city_rec(K.city))) ae_puts(RNAME(0, p));
        } else {
            Loc *l = (Loc *)A_SUN_LOC;
            if (ph2()) deg(l->lon, 'E', 'W');
            else deg(l->lat, 'N', 'S');
        }
    } else if (id == 3 && e) nd_print();
    else if (id == 5) {
        if (!e) v = (s8)M8(A_DECL_CFG + 15) * *(u16 *)(A_DECL_CFG + 16);
        else if (ph2()) {
            ae_puts(to2029Str);
            return;
        } else {
            u8 d = K.decl;
            K.decl = 1;
            k_decl();
            K.decl = d;
            v = K.dval;
        }
        pdec(v < 0 ? -v : v, 1);
        ae_puts(v < 0 ? "\x81 W" : "\x81 E");
    }
}

int k_ge_ok(void)                                               /* 1 = done here, or the choice opened another screen */
{
    if (M8(A_GE_ID) == 8) {                                     /* Time > Custom: UTC and DST chosen */
        int utc = utc_now();
        M8(A_DEF_TZ) = M8(A_DT_CCUR);
        M8(A_DSTZ) = M8(A_GE_EDIT);
        K.hz = NONE;
        F(A_PERS_SAVE)(tzRec);
        F(A_PERS_SAVE)(dzRec);
        save_x();
        zone_apply(utc);
        beep_ok();
        F(A_GO_BACK)();
        return 1;
    }
    if (M8(A_GE_ID) != A_GE_SUN + 5 || M8(A_GE_EDIT)) return 0;
    if (K.decl) {
        K.decl = 0;
        save();
    }
    F(A_REPLACE_VIEW)(A_DECL_VIEW);
    return 1;
}

/* ---------------------------------------------------------------- Czech holidays and name days */

static const char *nd_find(int y, int m, int d)
{
    int n, i, a, b, c;
    const u8 *p = kNames;
    if (m < 1 || m > 12 || d < 1) return "";
    /* Easter Sunday (1900..2099) as a day of March */
    a = y % 19, b = (19 * a + 24) % 30, c = (2 * (y & 3) + 4 * (y % 7) + 6 * b + 5) % 7;
    n = 22 + b + c;
    if (b == 29 && c == 6) n -= 7;
    if (b == 28 && c == 6 && a > 10) n -= 7;
    i = m == 3 ? d : m == 4 ? d + 31 : 0;
    if (i == n - 2) return gFriStr;
    if (i == n + 1) return eMonStr;
    for (i = 1, n = d - 1; i < m; i++) n += mdays(2000, i);
    while (n--) p = skip(p);
    return (const char *)p;
}

static const char *nd_of(int y, int m, int d)                   /* the search takes 20 000 instructions: once a day */
{
    u16 k = (y & 127) << 9 | m << 5 | d;
    if (k != K.ndk || !K.ndp) {
        K.ndp = nd_find(y, m, d);
        K.ndk = k;
    }
    return K.ndp;
}
static const char *nd_today(void) { return nd_of(M16(A_TIME), M8(A_TIME + 2), M8(A_TIME + 3)); }

static void nd_put(const char *s)
{
    int n = 0;
    while (*s && !(M8(A_TX_NAR) && n >= 8)) {
        putc_(*s++);
        n++;
    }
    if (*s) putc_('.');
}
static void nd_print(void) { nd_put(nd_today()); }
void k_nd(void) { nd_print(); }

/* Apps > Clocks > Name day: UP / DOWN other days, NEXT today */
int k_na_enter(void)
{
    K.nao = 0;
    redraw();
    return 1;
}
int k_na_step(int dir)
{
    int d = hold_mul(1), n = K.nao + (dir > 0 ? d : -d);
    K.nao = n > 366 ? -366 : n < -366 ? 366 : n;
    redraw();
    return 1;
}
void k_na_r(int part)
{
    int y, m, d, t = now2k() + K.nao * 1440, us = M8(A_DATE_FMT) == 1;
    if (t < 0) t = 0;
    date_of(t, &y, &m, &d);
    if (part == 1) nd_put(nd_of(y, m, d));
    else if (part == 2) ae_puts(dayNames[(t / 1440 + 5) % 7]);
    else {
        pnum(us ? m : d, 1);
        putc_('.');
        pnum(us ? d : m, 1);
        putc_('.');
        pnum(y, 1);
    }
}

/* ---------------------------------------------------------------- Watch face > Cycle speed, Bottom rows */

int k_turn(int sec)                                             /* number of the turn now; sec: seconds since it began */
{
    const volatile u8 *t = (const volatile u8 *)A_TIME;
    u32 s = ((t[3] * 24 + t[4]) * 60 + t[5]) * 60 + t[6], n = K.cyc + 1;
    return sec ? s % n : s / n;
}

int k_rw_enter(void)
{
    K.ri = 0;
    F(A_BLINK_START)(A_FLD_EDIT);
    redraw();
    return 1;
}
int k_rw_step(int dir)
{
    int n = K.ri + dir;
    K.ri = n < 0 ? LROW_N - 1 : n >= LROW_N ? 0 : n;
    redraw();
    F(A_BLINK_HOLD)();
    return 1;
}
int k_rw_ok(void)
{
    u32 m = K.mask ^ 1u << lrowOrd[K.ri];
    if (m == (1u << LROW_N) - 1) return 1;                    /* one row has to stay */
    K.mask = m;
    K.chg = 1;
    beep_ok();
    redraw();
    return 1;
}
int k_rw_exit(void)                                             /* however the screen is left: one write for all changes */
{
    F(A_BLINK_STOP)(A_FLD_EDIT);
    if (K.chg) save_x();
    K.chg = 0;
    lrow_fix();
    return 1;
}
void k_rw_top(void)
{
    pnum(K.ri + 1, 1);
    putc_('/');
    pnum(LROW_N, 1);
}
void k_rw_mid(void)
{
    const char *s = rowNames[lrowOrd[K.ri]];
    ae_puts((u32)s < 1024 ? (const char *)F(A_GET_STR)(s) : s);
}
void k_rw_bot(void) { ae_puts(K.mask >> lrowOrd[K.ri] & 1 ? offStr : onStr); }
int k_nd_on(void) { return K.names && *nd_today(); }

/* ---------------------------------------------------------------- Czech texts */

extern const u16 czKey[], czTxt[];                              /* gen/corium_cz.s */
extern const u8 czStr[];
extern const u16 czBank[];                                      /* first entry of every 64 KB from 0x10000 */

const char *cz_map(const char *s)
{
    u32 a = (u32)s;
    int lo, hi, k = (a >> 16) - 1;
    if (!K.lang || (u32)k > 6) return s;
    lo = czBank[k];
    hi = czBank[k + 1];
    a &= 0xFFFF;
    while (lo < hi) {
        k = (lo + hi) >> 1;
        if (czKey[k] == a) return (const char *)czStr + czTxt[k];
        if (czKey[k] < a) lo = k + 1;
        else hi = k;
    }
    return s;
}

/* ---------------------------------------------------------------- tides */

/* multiples of T s h p, a quarter turns, kind of the nodal factors */
static const s8 tCon[15][6] = {
    {2, -2, 2, 0, 0, 1}, {2, 0, 0, 0, 0, 0}, {2, -3, 2, 1, 0, 1}, {2, 0, 2, 0, 0, 2}, {2, -3, 4, -1, 0, 1},
    {2, -4, 4, 0, 0, 1}, {2, -1, 2, -1, 2, 5}, {2, -4, 2, 2, 0, 1}, {1, 0, 1, 0, -1, 3}, {1, -2, 1, 0, 1, 4},
    {1, 0, -1, 0, 1, 0}, {1, -3, 1, 1, 1, 4}, {4, -4, 4, 0, 0, 6}, {4, -2, 2, 0, 0, 1}, {0, 0, 1, 0, 0, 0}};
/* turn per minute * 2^32 of T s h p */
static const s32 tRate[4] = {2982616, 109166, 8166, 922};

static s32 tide_rate(int i)
{
    const s8 *c = tCon[i];
    return c[0] * tRate[0] + c[1] * tRate[1] + c[2] * tRate[2] + c[3] * tRate[3];
}

static u32 ang(u32 a0, u64 rate, u32 min) { return a0 + (u32)(rate * min >> 16); }      /* rate * 2^48 turns / min */

#define TURN(d) ((u32)(long long)((d) / 360. * 4294967296.))
#define RATE(cy) ((u64)((cy) / 360. / 36525. / 1440. * 281474976710656.))               /* degrees per century */

int k_td_db(void) { return K.tsrc && K.harb < N_HARB; }

static int td_prep(u32 t)                                       /* t = UTC minute; phases and factors, once a day */
{
    u32 v[4], N;
    int i, sn, cn, s2, c2;
    const u8 *p;
    W w;
    if (!K.hp || K.hidx != K.harb) {
        if (!walk(&w, 2, K.harb, 0, 0, 0)) return 0;
        K.hp = w.rec;
        K.hidx = K.harb;
        K.t0 = 0;
    }
    t -= t % 1440;
    if (K.t0 == t && t) return 1;
    K.t0 = t;
    K.en = 0;
    p = K.hp;
    K.z0 = rd16(p + 1);
    v[0] = 0x80000000u;                                         /* t is midnight: hour angle of the mean sun */
    v[1] = ang(TURN(218.3164477 - 481267.88123421 / 36525. / 2), RATE(481267.88123421), t);
    v[2] = ang(TURN(280.46646 - 36000.76983 / 36525. / 2), RATE(36000.76983), t);
    v[3] = ang(TURN(83.3532465 - 4069.0137287 / 36525. / 2), RATE(4069.0137287), t);
    N = TURN(125.04452 + 1934.136261 / 36525. / 2) - (u32)(RATE(1934.136261) * t >> 16);
    sn = sinT(N), cn = cosT(N), s2 = sinT(2 * N), c2 = cosT(2 * N);
    K.big = 0;
    for (i = 0; i < 15; i++) {
        const s8 *c = tCon[i];
        const u8 *q = p + 18 + i / 2 * 3;
        int g = i & 1 ? q[1] >> 4 | q[2] << 4 : q[0] | (q[1] & 15) << 8;
        int f = 16384, u = 0;                                   /* u in 0.01 degree * 16384 */
        switch (c[5]) {
        case 6:
        case 1:
            f = 16384 - 37 * cn / 1000;
            u = -210 * sn;
            if (c[5] == 6) f = f * f >> 14, u *= 2;
            break;
        case 2:
            f = 16777 + 286 * cn / 1000 + 8 * c2 / 1000;
            u = -1770 * sn + 70 * s2;
            break;
        case 3:
            f = 16482 + 115 * cn / 1000 - 9 * c2 / 1000;
            u = -890 * sn + 70 * s2;
            break;
        case 4:
            f = 16531 + 187 * cn / 1000 - 15 * c2 / 1000;
            u = 1080 * sn - 130 * s2;
            break;
        case 5:
            f = 16384 - 25 * cosT(2 * v[3]) / 100;
            u = -1435 * sinT(2 * v[3]);
        }
        K.ph[i] = c[0] * v[0] + c[1] * v[1] + c[2] * v[2] + c[3] * v[3] + ((u32)c[4] << 30) + (u >> 14) * 119305 - ((u32)g << 20);
        K.am[i] = p[3 + i] * p[0] * f >> 14;
        if (i < 14) K.big += K.am[i];
    }
    return 1;
}

/* local minute -> level above the lowest tide, mm */
static int td_mm(u32 t)
{
    int i, v = 0;
    t = t - zu_off() - K.t0;
    for (i = 0; i < 15; i++) v += K.am[i] * cosT(K.ph[i] + tide_rate(i) * t);
    return K.z0 * 10 + (v >> 14);
}

static int td_slope(u32 t)                                      /* its change, any unit */
{
    int i, v = 0;
    t = t - zu_off() - K.t0;
    for (i = 0; i < 15; i++) v -= (K.am[i] * (tide_rate(i) >> 14) >> 6) * (sinT(K.ph[i] + tide_rate(i) * t) >> 1);
    return v >> 4;
}

int k_td_level(u32 t)                                           /* cm */
{
    int v;
    if (!td_prep(now2k() - zu_off())) return 0;
    v = td_mm(t);
    return (v + (v < 0 ? -5 : 5)) / 10;
}

/* event i from now on -> its local minute | (low << 31) */
u32 k_td_event(int i)
{
    u32 now = now2k(), t;
    int a, b, st = 20;
    if (!td_prep(now - zu_off())) return now;
    if (K.en != now || i < K.ei || !K.et) {
        K.en = now;
        K.ei = 0xFF;
        K.et = now;
    }
    while (K.ei != (u8)i) {
        t = K.et + (K.ei == 0xFF ? 0 : st);                     /* a step past the last turn, or it would be found again */
        a = td_slope(t);
        for (;;) {
            b = td_slope(t + st);
            if ((a < 0) != (b < 0) || t - now > 90 * 1440) break;
            a = b;
            t += st;
        }
        a = a < 0 ? -a : a;
        b = b < 0 ? -b : b;
        K.eh = td_slope(t) < 0;
        t += (a * (st / 4) + ((a + b) >> 3)) / (((a + b) >> 2) + 1);
        if (t <= K.et) t = K.et + 1;
        K.et = t;
        K.ei++;
    }
    return K.et | (u32)K.eh << 31;
}

/* graph: rows above the middle, -5..5, for a local minute */
int k_td_row(u32 t)
{
    int v = td_mm(t) - K.z0 * 10, b = K.big / 5 + 1;
    v = (v * 2 + (v < 0 ? -b : b)) / (2 * b);
    return v > 5 ? 5 : v < -5 ? -5 : v;
}

void k_td_name(void)
{
    if (k_td_db() && td_prep(now2k() - zu_off())) ae_puts(RNAME(2, K.hp));
    else ae_puts(tideStr);
}

/* ---------------------------------------------------------------- Compass > Steps to go */

int k_changed(void (*fn)(void), int k);
void k_go_row(void);

#define GO_MAX 1089
#define CG_ON M8(A_CG_ON)
#define CG_DONE M8(A_CG_DONE)
#define CG_SUM (*(volatile u32 *)A_CG_SUM)
#define CG_PREV (*(volatile u32 *)A_CG_PREV)

static void go_zero(void) { CG_SUM = 0; CG_DONE = 0; }

static u32 go_left(void)                                        /* cm */
{
    u32 l = M8(A_STL), n = CG_SUM, d;
    if (!l) l = 75;
    d = K.go < 100 ? K.go * (ft() ? 91440 : 100000) / 100 : (K.go - 90) * (ft() ? 16093 : 10000);
    if (n > 40000000) return 0;
    n *= l;
    return n >= d ? 0 : d - n;
}

static void go_put(u32 cm)                                      /* rounded up */
{
    u32 one = ft() ? 16093 : 10000, v;                          /* 0.1 mi / km */
    if (cm < 10 * one) {
        v = ft() ? (cm * 100 + 9143) / 9144 : (cm + 99) / 100;
        pnum(v, 1);
        ae_puts(ft() ? spYdStr : spMStr);
        return;
    }
    v = (cm + one - 1) / one;
    pdec(v, 1);
    ae_puts(ft() ? spMiStr : spKmStr);
}

void k_go_row(void)
{
    u32 v = go_left();
    ae_puts(cgGoStr);
    if (v) go_put(v);
    else ae_puts(cgHereStr);
}

static int bearing(void)                                        /* the azimuth lock is on */
{
    return M8(A_CS_BRGV) == 1 || M8(A_CS_FLG + 1) || M8(A_CS_FLG + 2) || M8(A_CS_FLG + 3);
}

/* What the bottom of the locked azimuth shows, DOWN goes round: the azimuth, Steps to go, altitude, pressure, temperature,
 * steps. The lock stays on and the arrows keep pointing to it. */
enum { B_GO = 1, B_ALT, B_PRES, B_TEMP, B_STEP, B_N };

void k_brg_r(void)
{
    switch (K.bgo) {
    case B_GO: k_go_row(); break;
    case B_ALT: li_alt(); break;
    case B_PRES: li_pres(); break;
    case B_TEMP: li_temp(); break;
    case B_STEP: li_steps();
    }
}

static void bgo(int v)
{
    if ((v == B_ALT) != (K.bgo == B_ALT)) {                     /* the altitude is measured only while a row shows it */
        M8(A_CS_ALT) = v == B_ALT;
        F(v == B_ALT ? A_ALT_LIVE_ON : A_ALT_LIVE_OFF)();
    }
    K.bgo = v;
    F(A_PANEL_SET)(brgSel, 1);
}

/* 1 s. Counts only while COMP is open; with a locked azimuth it goes on from there when COMP is opened again */
void k_go_tick(void)
{
    int comp = M8(A_MODE_INDEX) == 3, want;
    u32 s, p;
    if (bearing()) K.lk = 6;                                    /* the flags are all clear while the compass wakes up */
    else if (K.lk && comp) K.lk--;
    if (!K.lk != !K.wasl) {
        K.wasl = K.lk;
        go_zero();
        if (!K.lk) K.bgo = 0;
    }
    if (K.bgo && comp && k_changed(k_brg_r, 2)) F(A_NOTIFY)(A_FLD_EDIT);
    want = K.go && comp;
    if (!want) {
        CG_ON = 0;
        st_power();
        return;
    }
    if (!CG_ON) {
        CG_ON = 1;
        st_power();
        CG_PREV = steps_now();
        if (!K.lk) go_zero();
    } else {
        st_power();
        s = steps_now();
        p = CG_PREV;
        CG_PREV = s;
        if (s == p) return;
        CG_SUM += s >= p ? s - p : s < 10 ? s : 0;              /* midnight: the counter began again */
        if (!CG_DONE && !go_left()) {
            CG_DONE = 1;
            F(A_BEEP)(cgPat, 1, 0);
        }
    }
    if (comp && !K.bgo) F(A_NOTIFY)(A_FLD_EDIT);
}

int k_brg_up(int a, int b)                                      /* UP on the locked azimuth: unlock */
{
    lr_hold_end();
    if (K.bgo) bgo(0);
    K.lk = K.wasl = 0;
    go_zero();
    return F(A_BRG_UP)(a, b);
}

void k_brg_wake(int start, int end)                             /* a key woke the compass: with a locked azimuth go back to it */
{
    if (M8(A_CS_FLG + 1)) M8(A_CS_WAKE) = M8(A_CS_FLG + 3) = 0; /* the key alone would drop the lock */
    F(A_CS_CALASK)(start, end);
}

int k_brg_restart(void)                                         /* hold UP: lock where the watch points now, count from here */
{
    lr_hold_end();
    F(A_BRG_LOCK_NOW)();
    if (M16(A_HEADING) != 0xFFFF) F(A_BRG_UPDATE)(A_HEADING);
    go_zero();
    F(A_NOTIFY)(A_FLD_EDIT);
    beep_ok();
    return 1;
}

int k_brg_down(int a, int b)
{
    int v = K.bgo + 1;
    if (v == B_GO && !K.go) v++;
    if (v == B_STEP && !M8(A_STEPS_ON)) v++;
    if (v >= B_N) {
        v = 0;
        if (!F(A_COMP_HIDDEN)(0) || !F(A_COMP_HIDDEN)(1)) {     /* a countdown or the stopwatch runs: the stock rows, then back here */
            if (K.bgo) bgo(0);
            return F(A_BRG_DOWN)(a, b);
        }
    }
    bgo(v);
    return 1;
}

int k_go_hide(int r)                                            /* COMP rows: 1 = leave Steps to go out */
{
    return r == 6 && (!K.go || bearing());
}

int k_go_enter(void)
{
    M8(A_NE_ID) = 3;
    K.ged = K.go;
    ne_put(K.ged != 0);
    F(A_BLINK_START)(A_FLD_EDIT);
    return 1;
}

int k_go_step(int dir)
{
    int v = K.ged, d = hold_mul(1);
    if (dir > 0) v = v >= GO_MAX ? 0 : v + d > GO_MAX ? GO_MAX : v + d;
    else v = !v ? GO_MAX : v > d ? v - d : v > 1 ? 1 : 0;
    K.ged = v;
    ne_put(v != 0);
    F(A_BLINK_HOLD)();
    return 1;
}

int k_go_ok(void)
{
    if (K.ged != K.go) {
        K.go = K.ged;
        go_zero();
        beep_ok();
        if (!K.go) {
            if (M8(A_COMP_ROW) == 6) M8(A_COMP_ROW) = 2;
            if (M8(A_COMP_ROW_S) == 5) M8(A_COMP_ROW_S) = 0;
        }
    }
    F(A_GO_BACK)();
    return 1;
}

void k_go_num(void)
{
    if (K.ged < 100) pnum(K.ged * 10, 1);
    else pdec(K.ged - 90, 1);
}
void k_go_unit(void) { if (K.ged) ae_puts((K.ged < 100 ? ft() ? spYdStr : spMStr : ft() ? spMiStr : spKmStr) + 1); }

/* ---------------------------------------------------------------- watch face: redraw only what changed */

/* hash of the text fn prints */
static u32 text_of(void (*fn)(void))
{
    u8 **wp = (u8 **)A_TXT_PTR, *old = *wp, *b = (u8 *)A_TXT_BUF, *p;
    u32 h = 1;
    *wp = b;
    fn();
    for (p = b; p < *wp; p++) h = h * 31 + *p;
    *wp = old;
    return h;
}

int k_changed(void (*fn)(void), int k)                          /* k = 0 bottom row, 1 top line */
{
    u32 *q = &K.hv + k, h = text_of(fn) + (u32)fn;
    if (*q == h) return 0;
    *q = h;
    return 1;
}

/* ---------------------------------------------------------------- start, 1 s */

void k_boot(void)
{
    int i;
    F(A_PERS_LOAD)(persK);
    if (K.city >= N_CITY) K.city = NONE;
    if (K.dtc >= N_CITY && K.dtc < D_NONE) K.dtc = D_NONE;
    if (K.harb >= N_HARB) K.harb = NONE;
    for (i = 0; i < 7; i++)
        if ((&K.srcs)[i] > 1) (&K.srcs)[i] = 0;
    F(A_PERS_LOAD)(persX);
    if (K.cyc > 9) {                                            /* never saved */
        K.cyc = 2;
        K.mask = 0;
        K.hz = NONE;
    }
    if (K.mask << (32 - LROW_N) == ~0u << (32 - LROW_N)) K.mask = 0;
    if (K.hz >= N_CITY && K.hz != D_HOME) K.hz = NONE;
    K.cidx = K.hidx = NONE;
    k_home();
    k_dt();
}

void k_tick(void)
{
    const u32 *l = (const u32 *)A_SUN_LOC;
    u32 key = l[0] ^ l[1] * 31 ^ (K.city << 3 | K.srcs | K.srcm << 1 | K.srci << 2) * 0x10001 ^ 0x80000000;
    int min = M8(A_TIME + 6) == 20;                             /* once a minute: summer time of the city */
    k_go_tick();
    if (min || key != K.lkey) {
        K.lkey = key;
        k_loc();
    }
    if (min) {
        k_decl();
        if (K.dtc == D_HOME) k_dt();
    }
}

void k_opts(void)                                               /* an option was saved */
{
    lrow_fix();                                                 /* Name days off: its bottom row is gone */
    k_loc();
    K.dkey = 0;
    k_decl();
}

/* ---------------------------------------------------------------- faster drawing of texts and icons */

/* Replaces the stock BLIT, which took half of the time of every text: columns of w bits go to the display RAM at x, y.
 * op 0 set, 1 clear, 2 invert, 3 copy, 4 copy inverted; src 0 = all ones. Same result, bytes in the same order. */
__attribute__((optimize("O2"))) void k_blit(u32 x, u32 y, const u8 *src, u32 rows, u32 w, u32 op)
{
    u32 sh = y & 7, mask, data, nb, c, s, t, m;
    volatile u8 *p, *q;
    rows &= 255, w &= 255, op &= 255;
    if (!w || op > 4) return;
    if (sh + w > 32) {
        F(A_BLIT)(x, y, src, rows, w, op);
        return;
    }
    mask = (w == 32 ? 0xFFFFFFFFu : (1u << w) - 1) << sh;
    nb = (w + 7) >> 3;
    p = (volatile u8 *)0x20200000 + ((y & 255) >> 3) + (x & 255) * 4;
    data = mask;
    for (; rows; rows--, p += 4) {
        if (src) {
            data = src[0];
            if (nb > 1) data |= src[1] << 8;
            if (nb > 2) data |= src[2] << 16;
            if (nb > 3) data |= (u32)src[3] << 24;
            data = data << sh & mask;
            src += nb;
        }
        c = s = t = 0;
        switch (op) {
        case 0: s = data; break;
        case 1: c = data; break;
        case 2: t = data; break;
        case 3: c = mask, s = data; break;
        default: c = mask, s = mask & ~data;
        }
        for (q = p, m = mask; m; q++, m >>= 8, c >>= 8, s >>= 8, t >>= 8)
            if (m & 255) *q = ((*q & ~c) | s) ^ t;
    }
}
