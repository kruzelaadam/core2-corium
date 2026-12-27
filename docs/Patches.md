# Corium Patches – Dokumentace a návod k portování

> An English introduction to the build, the image format and porting is in [BUILDING.md](BUILDING.md). What is known about the watch and the original firmware is in [FIRMWARE.md](FIRMWARE.md).

Tento dokument popisuje kompletní architekturu a fungování všech firmware patchů projektu **Corium** pro hodinky **Suunto Core 2** (MCU Epson S1C31W74, ARM Cortex-M0+, Thumb).

Hlavním cílem je, aby při vydání nového oficiálního firmwaru (který bude typicky z ~98 % shodný) bylo možné všechny úpravy rychle, bezpečně a z velké části automaticky přenést na novou verzi. **Všechny budoucí úpravy firmwaru je nutné zapisovat do tohoto dokumentu** podle pravidel v poslední sekci.

---

## 1. Přehled souborů patchovacího systému

| Soubor | Účel |
|---|---|
| `patches/port_<ver>.py` | Kompletní mapa adres a ID pro konkrétní verzi oficiálního FW (aktuálně `patches/port_1_14_2.py`). Jediné místo, kde jsou adresy firmwaru. |
| `patches/corium.s` | Zdrojový kód celého *code cave* v Cortex-M0+ Thumb assembleru. Neobsahuje žádné napevno zadrátované adresy – všechny načítá z `patches/gen/port.inc` a vykopírovaných tabulek `patches/gen/*.bin`. |
| `patches/corium_b.s` | Druhá část *code cave* (od 1.2.2), vkládaná na konec `corium.s` přes `.include`. Obsahuje novější funkce (spodní lišta, baterie, Apps, budíky, Hourly beep, Alt. alarm, TCXO RTC, lap, Epoch time, Tide wave). Platí stejná pravidla jako pro `corium.s`. |
| `patches/corium_c.s` | Funkce 1.4.2: velký graf tlaku, opakovaný odpočet, oblasti DST, Alarm tone, Batt counter. |
| `patches/corium_d.s` | Funkce 1.6.1: Volume, zámek kláves ve všech módech, Auto exit, Dual time podle města, Sunrise al., Tally, Boiling pt., Level, Morse. |
| `patches/corium_e.s` | `Alti-baro → Memory`: záznam logu, Logbook, historie, řádek `Log` na ciferníku, karty EEPROM a RAM. |
| `patches/corium_f.s` | Funkce 1.7.2: Compass Memory, Tilt 3D, řádky DIVE, Press O2, Sun compass, PIN memory. |
| `patches/corium_g.s` | Funkce 1.7.2, druhá část: Storm sens., Hold time, Position fix, `Delete?`, obrazovka Storm alarm, uspání appek. |
| `patches/corium_h.s` | Funkce 1.7.3: délka kroku, nabídka Batt counter, Var. line, Top line, Swatch time, Binary time, Metronome, Converter, Days until. |
| `patches/corium_i.s` | Funkce 1.7.3 a 2.0.2: Stealth, Pool count, G-meter, Variometer, Sidereal, Sun & moon, Steps to go, siréna `Alarm`. |
| `patches/corium_j.s` | Složky v `Settings` a `Apps`. |
| `patches/corium_k.c`, `corium_k.s` | Od 2.0.1: město, deklinace, svátky, příliv, čeština, zámek azimutu se `Steps to go`. Výpočty v C (`gcc -Os`, `libgcc`), obrazovky a tabulky v assembleru. Adresy jdou do C přes `gen/kport.h`. |
| `patches/kdata.py`, `patches/data/*.txt` | Čitelné databáze a jejich převod do `gen/kdata.c`, `gen/corium_cz.s` a českého fontu. Zdroj a licence dat jsou v prvním řádku souboru. |
| `patches/gen/` | Generované soubory buildu: `port.inc` (všechny adresy jako `.equ`), `version.inc`, vykopírované tovární tabulky `*.bin` (viz 2.4) a `corium.o/.elf/.bin`. Needitovat ručně, do gitu nepatří. |
| `patches/build_corium.py` | Build skript: vezme čistý originální `Application_*.bin` + port mapu, vykopíruje rozšiřované tabulky, přeloží `corium.s`, zapíše všechna patch sites (s kontrolou původní hodnoty!) a zapečetí výsledný `.bin`. |
| `patches/find_anchors.py` | Portovací nástroj: porovná referenční FW (např. 1.14.2) s novým oficiálním FW a vygeneruje návrh nového `patches/port_<ver>.py`. |
| `scripts/rebuild_application_zip.py` | Zabalí zapečetěný `Application-*.bin` do OTA `.zip` balíčku pro hodinky. |
| `patches/check_handlers.py` | Kontrola obsluh tlačítek v hotovém obrazu (krok 4g), potřebuje balíček `capstone`. |
| `scripts/validate_package.py` | Ověří OTA `.zip` proti všem pravidlům bootloaderu (délka, magic, `+0x24`, `+0x34`, CRC32 reziduum, pořadí položek). |
| emulátor ([core2-emulator](https://github.com/kruzelaadam/core2-emulator), `web/`, `platform/`) | Renode model hodinek s PHP konzolí (`php -S 127.0.0.1:8765 -t web`, API `web/api.php`: `peek`, `poke`, `buttons`, `control runfor`, `snapshot` s LCD RAM, `monitor`). Používá se pro všechny testy v sekci 4. |

---

## 2. Architektura obrazu, code cave a sdílené zdroje

### 2.1 Formát obrazu Application a pravidla bootloaderu
- **Load adresa:** `0x12000` (virtuální adresa = offset v souboru + `0x12000`).
- **Hlavička obrazu:**
  - `+0x1C` a `+0x28`: Epson magic `0xDA11C10C`
  - `+0x20`: load adresa `0x12000`
  - `+0x24`: ukazatel na konec těla (`0x12000 + len(file) - 4`) – aktualizuje `build_corium.py`
  - `+0x34`: `FW_VERSION_WORD` (pro 1.14.2 je `0x010E0002`) – **nesmí se měnit**
- **Pečetění (sealing):** poslední 4 bajty souboru jsou LE `CRC32` všech předchozích bajtů. `CRC32` celého zapečetěného souboru musí dát reziduum `558161692` (`0x2144DF1C`).
- **Délka obrazu:** výsledný `.bin` musí mít jinou délku než originál, jinak hodinky při OTA neprovedou čtení.
- **Code cave:** připojuje se na 4B zarovnaný konec originálního těla (v 1.14.2 výchozí `0x5590C`, případně lze vynutit `--cave-at`). Mezera před cave se vyplňuje bajtem `0xA5` (nikdy `0x00` ani `0xFF`, aby nedošlo k záměně s vymazanou flash).

### 2.2 Alokace volné RAM (`RAM["FREE_RAM"]`)
V 1.14.2 končí `.bss` na `0x20003AC4`, crash record zabírá prostor do `0x20003ADF` a nad ním leží spodek `CSTACK`. Patche používají 423 bajtů od `FREE_RAM = 0x20003AE0` (spodek zásobníku, hluboko pod jeho běžným využitím; změřená špička zásobníku v emulátoru `0x200047A8`, tj. ~2,8 KB rezervy):

| Offset | Symbol v `corium.s` | Typ | Význam |
|---|---|---|---|
| `FREE_RAM + 0` | `CAL` | `s8` | Uložená kalibrace RTC v jednotkách 50 ms/den (`-40..+40` = `-2.00..+2.00 s/den`) |
| `FREE_RAM + 1` | `EDIT` | `s8` | Dočasná hodnota kalibrace při editaci v menu |
| `FREE_RAM + 2` | `LASTDAY` | `u8` | Den v měsíci, kdy naposledy proběhla denní korekce (`0xFF` po startu) |
| `FREE_RAM + 3` | `BEDIT` | `u8` | Dočasná hodnota jasu při editaci v menu (`0..100`) |
| `FREE_RAM + 4` | `ACC` | `s16` | Akumulátor zlomků sekundy pro kalibraci RTC v ms (`-999..+999`) |
| `FREE_RAM + 6` | `CT_SAVED` | `u8` | Uložený uživatelský kontrast `0..15` (`0xFF` = tovární výchozí) |
| `FREE_RAM + 7` | `CT_READY` | `u8` | Příznak `0x5A` po proběhnutí `boot_contrast` |
| `FREE_RAM + 8` | `CT_EDIT` | `u8` | Dočasná hodnota kontrastu `0..15` při editaci v menu |
| `FREE_RAM + 9` | `LDUR` | `u8` | Uložená doba podsvícení v sekundách (`1, 2, 3, 5, 10`; výchozí `5`) |
| `FREE_RAM + 10` | `LD_EDIT` | `u8` | Index `0..4` do `ldTab` při editaci doby podsvícení |
| `FREE_RAM + 11` | `DOWN_HOLD` | `u8` | `1` při držení tlačítka `DOWN` na hlavní obrazovce (zkratka `Light color`), `2` = ochrana proti auto-repeat, `3` = držení `DOWN + BACK` (zkratka `Update`) |
| `FREE_RAM + 12` | `RING_MODE` | `u8` | Režim sekundových ručiček po obvodu (`0=Default, 1=Off, 2=Always, 3=3s, 4=5s, 5=10s`) |
| `FREE_RAM + 13` | `RING_SEC` | `u8` | Odpočet sekund pro režimy `3 s / 5 s / 10 s` |
| `FREE_RAM + 14` | `SR_EDIT` | `u8` | Index `0..5` při editaci `Seconds ring` |
| `FREE_RAM + 15` | `BR_LIT` | `u8` | Kopie `LIGHT_CNT` při vstupu do `Brightness` (`0` = podsvícení bylo zhasnuté) |
| `FREE_RAM + 16` | `GE_ID` | `u8` | Aktivní obecný editor (`0` Storm alarm, `1` App light, `2` Compass Sleep, `3` Snooze, `4` Alarm light, `5` Fade, `6` Reference, `7` Step target, `8` DST; dál podle pořadí v `geDesc`, mj. `19` QNH / Real, `20` Alarm tone) |
| `FREE_RAM + 17` | `GE_EDIT` | `u8` | Index volby při editaci v obecném editoru |
| `FREE_RAM + 18` | `ALERTS` | `u8` | `Alerts → Storm alarm`: `0` = zvuk zapnutý, `1` = vypnutý |
| `FREE_RAM + 19` | `APPL` | `u8` | `App light`: index do `secTab7` (výchozí `2` = `60 s`) |
| `FREE_RAM + 20` | `CSLP` | `u8` | `Compass → Sleep`: index do `secTab7` (výchozí `4` = `180 s`, tovární) |
| `FREE_RAM + 21` | `LHALF` | `u8` | `1` = odpočet podsvícení běží poloviční rychlostí (timeout > 255 s) |
| `FREE_RAM + 22` | `LPHASE` | `u8` | Fáze polovičního odpočtu |
| `FREE_RAM + 23` | `SR_KIND` | `u8` | `Seconds ring` editor: `0` = slovo, `1` = číslo (hodnota select panelu) |
| `FREE_RAM + 24` | `SR_SELI` | `u8` | `Seconds ring` editor: aktuální index select panelu |
| `FREE_RAM + 25` | `AE_STEP` | `u8` | Editor budíku: krok `0` zapnutí, `1` hodina, `2` minuta, `3` opakování, `4..10` dny `Custom` (Po..Ne) |
| `FREE_RAM + 26..27` | `AL_CUR` | `u8[2]` | Kurzor menu `Alarm` (tovární menu ukládá kurzor + posun) |
| `FREE_RAM + 28` | `AL_SLOT` | `u8` | Upravovaný budík `0..2` |
| `FREE_RAM + 29` | `AE_KIND` | `u8` | Obrazovka editoru budíku (hodnota select panelu): `0` čas, `1` opakování, `2` den |
| `FREE_RAM + 30` | `AE_SELI` | `u8` | Editor budíku: aktuální index select panelu |
| `FREE_RAM + 31` | `AE_ON` | `u8` | Editor budíku: upravované zapnutí |
| `FREE_RAM + 32` | `AE_MASK` | `u8` | Editor budíku: upravovaná maska dnů `Custom` (bit `0` = Po … bit `6` = Ne) |
| `FREE_RAM + 33` | `AL_FIRE` | `u8` | Budík, který naposledy zazvonil (`0xFF` = žádný), pro vypnutí `Once` |
| `FREE_RAM + 34` | `SNZ` | `u8` | Snooze: `0` Off, `1` 3 min, `2` 5 min (výchozí, tovární), `3` 10 min, `4` 15 min, `5` 30 min, `6` 45 min |
| `FREE_RAM + 35` | `ALLT` | `u8` | `Alarm light`: `0` On (tovární, při zvonění se rozsvítí), `1` Off |
| `FREE_RAM + 36..50` | `AL_SLOTS` | `u8[15]` | 3 × `{zapnuto, hodina, minuta, opakování, maska dnů}` |
| `FREE_RAM + 51` | `FADE` | `u8` | `Display → Fade`: `0` On, `1` Off (výchozí, tovární chování) |
| `FREE_RAM + 52` | `FCUR` | `u8` | Fade: střída `0..20`, kterou právě kreslí přerušení PWM |
| `FREE_RAM + 53` | `FOFF` | `u8` | Fade: `1` = probíhá doběh, přerušení při `0` dokončí tovární zhasnutí |
| `FREE_RAM + 54` | `FCNT` | `u8` | Fade: počet period PWM od posledního kroku |
| `FREE_RAM + 55` | `ZON` | `u8` | `Zulu time` zapnutý (ukládá se spolu se `ZOFF`) |
| `FREE_RAM + 56..57` | `ZOFF` | `u16` | Od 1.6.1 nepoužité (dřív posun Zulu), zůstává jen kvůli délce uloženého záznamu |
| `FREE_RAM + 58` | `AB_SELI` | `u8` | Index select panelu podtržení `ALTI / BARO / DIVE` na ciferníku |
| `FREE_RAM + 59` | `ALREF` | `u8` | `Alerts → Reference` (připomínka `set reference?`): `0` On, `1` Off |
| `FREE_RAM + 60..61` | `DEV_CUR` | `u8[2]` | Kurzor menu `Developer` |
| `FREE_RAM + 62` | `ALSTEP` | `u8` | `Alerts → Step target` (dosažení cíle kroků): `0` On, `1` Off |
| `FREE_RAM + 63..64` | `ALM_CUR` | `u8[2]` | Kurzor menu `Alerts` |
| `FREE_RAM + 65` | `DSTV` | `u8` | `Time-date → DST`: `0` On, `1` Off (výchozí) |
| `FREE_RAM + 66` | `DST_ST` | `u8` | Čas, ve kterém hodinky jsou: `0` zimní, `1` letní, `0xFF` neznámý (převezme se bez posunu) |
| `FREE_RAM + 67` | `DST_LD` | `u8` | Den v měsíci při poslední kontrole (`0` = žádná) |
| `FREE_RAM + 68..69` | `DST_LHM` | `u16` | `hodina × 60 + minuta` při poslední kontrole |
| `FREE_RAM + 70` | `NORTH` | `u8` | `Compass → North`: `0` True (deklinace se započítá, tovární), `1` Magnetic |
| `FREE_RAM + 71` | `ALOCK` | `u8` | `General → Auto-lock`: index do `alkTab` (`0` Off, `5 / 10 / 15 / 30 / 60 s`) |
| `FREE_RAM + 72` | `ALK_CNT` | `u8` | Odpočet auto-locku v sekundách (`0` = při příštím tiku načíst znovu) |
| `FREE_RAM + 73` | `GE_KIND` | `u8` | Obecný editor druhu `2`: hodnota select panelu (`0` slovo `Off`, `1` číslo) |
| `FREE_RAM + 74` | `GE_SELI` | `u8` | Obecný editor druhu `2`: index aktuální položky select panelu |
| `FREE_RAM + 75` | `FL_ON` | `u8` | Svítilna zapnutá |
| `FREE_RAM + 76` | `FL_GUARD` | `u8` | `1` = `BACK` je ještě držený z podržení na ciferníku, jeho puštění svítilnu nezavře |
| `FREE_RAM + 77` | `FL_A61` | `u8` | Volné (dříve uložená barva po dobu svítilny) |
| `FREE_RAM + 78..79` | `FL_SEC` | `u16` | Zbývající sekundy svítilny (`300` po zapnutí) |
| `FREE_RAM + 80..81` | `APPS_CUR` | `u8[2]` | Kurzor menu `Apps` |
| `FREE_RAM + 82` | `ABS_ON` | `u8` | Otevřené view `Abs. pres.` (každou sekundu se překreslí) |
| `FREE_RAM + 83` | `FL_SP` | `u8` | Hloubka zásobníku view (`VIEW_SP`) při otevření svítilny |
| `FREE_RAM + 84` | `DRAIN` | `u8` | `General → Drain ind.`: `0` On (baterie bliká s podsvícením / kompasem), `1` Off |
| `FREE_RAM + 85` | `CRIT_LAST` | `u8` | Naposledy vykreslený kritický stav baterie |
| `FREE_RAM + 86` | `TMP_CNT` | `u8` | Sekundy do dalšího měření teploty pro spodní lištu |
| `FREE_RAM + 87` | `SD_ST` | `u8` | `Storm dist.`: `0` připraveno, `1` měří, `2` výsledek |
| `FREE_RAM + 88..89` | `SD_T` | `u16` | `Storm dist.`: počet tiků časovače (1 tik = 100 ms) |
| `FREE_RAM + 90` | `MF_OWN` | `u8` | `Mag. field` sám spustil senzor kompasu (při odchodu ho zastaví) |
| `FREE_RAM + 91` | `REF_SLOT` | `u8` | `Save ref`: používaný slot `0..2` |
| `FREE_RAM + 92..93` | `REF_EDIT` | `s16` | `Save ref`: hodnota v editoru (m) |
| `FREE_RAM + 94..99` | `REFS` | `s16[3]` | `Save ref`: sloty `Custom 1..3` (m, `0x8000` = prázdný) |
| `FREE_RAM + 100..101` | `SREF_CUR` | `u8[2]` | Kurzor menu `Save ref` |
| `FREE_RAM + 102..103` | `SLOT_CUR` | `u8[2]` | Kurzor menu `Custom N` |
| `FREE_RAM + 104..119` | `TNODE` | 16 B | Uzel softwarového časovače `Storm dist.` `{name, u16 due, cb, next}` |
| `FREE_RAM + 120` | `BIND` | `u8` | `General → Batt. ind.`: `0` Always, `1` Only low |
| `FREE_RAM + 121` | `IND` | `u8` | `Alti-baro → Indicator`: `0` Inline, `1` Off, `2` Trend |
| `FREE_RAM + 122` | `WF_V` | `u8` | Hodnota select panelu rámečku ciferníku (`0..2` profil, `3` tovární rámeček) |
| `FREE_RAM + 123` | `MF_V` | `u8` | Hodnota select panelů rámečků módů (`0` podtržené `Tools`, `1` tovární) |
| `FREE_RAM + 124` | `TR_V` | `u8` | Hodnota select panelu indikátoru trendu na ciferníku (`2` = skrytý) |
| `FREE_RAM + 125` | `MF_SELI` | `u8` | Index select panelů rámečků módů |
| `FREE_RAM + 126` | `TR_SELI` | `u8` | Index select panelu trendu |
| `FREE_RAM + 127` | `MF_ON` | `u8` | Otevřené view `Mag. field` (každou sekundu se překreslí) |
| `FREE_RAM + 128` | `FL_LIT` | `u8` | `LIGHT_CNT` při otevření svítilny (`≠ 0` = podsvícení svítilo, po zavření svítí dál) |
| `FREE_RAM + 129` | `NAP_ON` | `u8` | `Nap alarm`: `0` vypnutý, `1` nastavený, `2` zazvonil (zvoní / snooze, vynuluje se, až `SNZ_IDLE = 1`) |
| `FREE_RAM + 130..132` | `NAP_H`, `NAP_M`, `NAP_S` | `u8` | Čas zazvonění `Nap alarm` |
| `FREE_RAM + 133` | `NAP_IDX` | `u8` | Délka `Nap alarm` `0..7` (`15, 30, 45, 60, 90, 120, 150, 180 min`), uložená v EEPROM |
| `FREE_RAM + 134` | `NAP_STEP` | `u8` | Krok editoru `Nap alarm` (`0` On/Off, `1` délka) |
| `FREE_RAM + 135` | `NAP_TON` | `u8` | Dočasné On/Off v editoru |
| `FREE_RAM + 136` | `NAP_TIDX` | `u8` | Dočasná délka v editoru |
| `FREE_RAM + 138` | — | `u8` | nepoužito |
| `FREE_RAM + 139` | `HB_LAST` | `u8` | Hodina posledního pípnutí (`0xFF` = čeká na další celou hodinu) |
| `FREE_RAM + 140` | `SNZC` | `u8` | `Time-date → Snooze rep.`: index `0..11` = `1..12` opakování |
| `FREE_RAM + 141` | `TOFF` | `u8` | `Alti-baro → Temp offset`: index `0..20` = `-10..+10 °C` (`10` = 0) |
| `FREE_RAM + 142..145` | `AA_ON`, `AA_SIDE`, `AA_ALT` | `u8, u8, s16` | `Alt. alarm`: zapnutý, strana při zapnutí (`1` = na / nad cílem), cílová výška v m (`0x8000` = nenastaveno); ukládá se celé |
| `FREE_RAM + 146..150` | `AA_STEP`, `AA_TON`, `AA_EDIT`, `AA_SELI` | | Editor `Alt. alarm` (krok, dočasné On/Off, dočasná výška `s16`, index select panelu) |
| `FREE_RAM + 151..153` | `HB`, `HB_S`, `HB_E` | `u8` ×3 | `Tones → Hourly beep`: `0` Off, `1` Always, `2` Custom; první a poslední hodina `Custom` (`0..23`, přes půlnoc když `S > E`), výchozí `Off, 7, 22` |
| `FREE_RAM + 154..157` | `HB_STEP`, `HB_TM`, `HB_TS`, `HB_TE` | `u8` ×4 | Editor `Hourly beep` (krok, dočasné hodnoty) |
| `FREE_RAM + 158` | `RTWS` | `u8` | `Display → Raise sens.`: `0` High (tovární), `1` Middle, `2` Low |
| `FREE_RAM + 159` | `RTW_GO` | `u8` | `0x5A` jen během `rtw_sens_apply` (hook parametrů IMU jinak nic nemění) |
| `FREE_RAM + 160` | `ABSENS` | `u8` | `Alti-baro → Sensitivity`: `0` Default (5 m), `1` 8 m, `2` 10 m, `3` 15 m, `4` 20 m |
| `FREE_RAM + 161..162` | `TCX`, `TCX_P` | `u8` ×2 | `Time-date → TCXO RTC`: `0` Off, `1` On, `2` Custom; preset krystalu `0..4` |
| `FREE_RAM + 163` | `TCX_STEP` | `u8` | Editor `TCXO RTC`: `0` režim, `1` krystal |
| `FREE_RAM + 164` | `TC_US` | `s32` | Teplotní korekce v µs, která ještě nebyla použita (`+` = hodiny se zpožďují), strop 100 s |
| `FREE_RAM + 168` | `TC_RAW` | `s16` | Poslední surová teplota (0,1 °C, bez `Temp offset`) |
| `FREE_RAM + 170..171` | `TCX_TM`, `TCX_TP` | `u8` ×2 | Editor `TCXO RTC` (dočasné hodnoty) |
| `FREE_RAM + 172` | `TC_AGE` | `u8` | Počet 10min kroků od posledního vzorku teploty (`0xFF` = žádný, `≥ 6` = starší než 1 h → krok se přeskočí) |
| `FREE_RAM + 173` | `TC_PEND` | `u8` | `1` = je potřeba nový vzorek teploty |
| `FREE_RAM + 174` | `TC_SLOT` | `u8` | Poslední 10min slot (`hodina × 6 + minuta / 10`, `0xFF` = žádný) |
| `FREE_RAM + 175..178` | `SW_LN`, `SW_LS`, `SW_SELI`, `SW_KIND` | `u8` ×4 | Lapy / splity stopek: počet, zobrazený záznam, select panel spodního řádku (`0` čas, `1` lap / split) |
| `FREE_RAM + 179` | `SW_MODE` | `u8` | Spodní řádek stopek: `0` Time, `1` Lap, `2` Split (od 1.4.2, volí se `DOWN` před startem) |
| `FREE_RAM + 184..303` | `SW_LAPS` | `u32` ×30 | Čas stopek při každé značce (0,1 s, kumulativně; lap = rozdíl sousedních) |
| `FREE_RAM + 304` | `TD_REF` | `u32` | `Tide wave`: známý příliv v minutách od 2000-01-01 (místní čas, `0` = nenastaveno) |
| `FREE_RAM + 308..313` | `TD_E`, `TD_STEP`, `TD_ED` | `u8` ×6 | Zobrazená událost, krok editoru, editované den/měsíc/hodina/minuta |
| `FREE_RAM + 316..421` | `TD_PTS` | `u8` ×106 | Body grafu `(x, y)` pro `RING_ARC` (45 sloupců křivky + 8 bodů tečky) |
| `FREE_RAM + 422` | `TD_POS` | `u8` | Pozice, kterou do dat panelu typu 8 zapisuje tovární renderer (musí být v RAM) |
| `FREE_RAM + 424` | `CD_RPT` | `u8` | `Countdown` Repeat: `0` Off, `1` On (1.4.2) |
| `FREE_RAM + 425` | `CD_MISS` | `u8` | Nepotvrzená opakování odpočtu (strop podle `Snooze rep.`) |
| `FREE_RAM + 426` | `RA_MIN` | `u8` | `Seconds ring → Analog`: minuta, pro kterou jsou ručičky nakreslené (`0xFF` = překreslit) |
| `FREE_RAM + 427` | `DSTZ` | `u8` | `DST`: `0` Off, `1` EU, `2` USA, `3` Australia (`0xFF` = převést starou `DSTV`) |
| `FREE_RAM + 428..434` | `BC_DATE`, `BC_ED`, `BC_STEP` | `u8` ×7 | `Batt counter`: datum výměny (den, měsíc, rok − 2000; měsíc `0` = nenastaveno), editované datum, krok editoru |
| `FREE_RAM + 435..437` | `PMODE`, `PM_ST`, `PM_RET` | `u8` ×3 | `Reference → Pressure`: poslední volba `0` QNH / `1` Real, stav `pmView`, návrat z editoru tlaku (`1` zrušeno, `2` potvrzeno) |
| `FREE_RAM + 438..535` | `BG_LOG` | `u16` ×49 | Vlastní záznam tlaku pro velký graf módu Baro (0,1 hPa) |
| `FREE_RAM + 536..537` | `ATONE`, `AT_TON` | `u8` ×2 | `Tones → Alarm tone` (`0` Default .. `5`), ukázka: `1` naplánovaná, `2` hraje |
| `FREE_RAM + 540..555` | `AT_NODE` | `u32` ×4 | Uzel soft timeru ukázky melodie |
| `FREE_RAM + 556` | – | `u8` | Volné (do 2.0.2 `ALR_ON`) |
| `FREE_RAM + 557` | `SPC_V` | `u8` | Hodnota pole `spcPanel` (renderer typu 8 ji zapisuje) |
| `FREE_RAM + 558` | `IND_CUR` | `u8[2]` | Kurzor a posun menu `General → Indicators` |
| `FREE_RAM + 137` | `TIND` | `u8` | `General → Timer ind.`: `0` On (zvonek bliká při stopkách / odpočtu), `1` Off |
| `NX_RAM` = `0x2001D900` | — | 832 B | Blok funkcí 1.7.2 a 1.7.3 (`corium_f.s` do `+127`, `corium_g.s` `+128..167`, `corium_h.s` `+176..363`, `corium_i.s` `+512..803`, `corium_j.s` `+368..401`, mapy v hlavičkách souborů), `boot_f` ho při každém startu nuluje |
| `NX_RAM + 368..401` | `J_CUR` | `u8[2]` ×17 | Kurzory složek `corium_j.s` |
| `0x2001DC40..0x2001DC67` | `VIEW_STACK` | `view*` ×10 | Zásobník obrazovek přesunutý z `0x20003260` (továrně 7 míst). Leží mimo `NX_RAM`, protože první obrazovka se ukládá dřív, než ho `boot_f` nuluje |
| `0x2001DC80..0x2001DD7F` | `KR` | 256 B | Blok 2.0.1, nuluje ho `early_init`. `0..207` struktura `K_` v `corium_k.c`; `240..243` potvrzení Bluetooth ve `Stealth`; `244..252` šipky prázdných pamětí a `Days until`; `253..255` položky `Top line` (`TLI`) |

> **Pozor při portování:** `FREE_RAM` je jediná adresa, kterou `find_anchors.py` záměrně nechává jako `MANUAL`. Na novém firmwaru je nutné ověřit konec `.bss` a crash recordu, aby nedošlo ke kolizi s proměnnými firmwaru.

### 2.3 Alokace volné EEPROM
Tovární perzistentní nastavení (`PERS_LOAD` / `PERS_SAVE`) v 1.14.2 končí na `0x1A1`. Každý 1bajtový záznam zabírá 2 bajty v EEPROM (1 B data + 1 B checksum):

| EEPROM adresa | Symbol v `port_*.py` | Význam | Výchozí hodnota |
|---|---|---|---|
| `0x1E0..0x1E1` | `IDS["EE_CAL"]` | Kalibrace RTC (`CAL`, `s8`) | `0` (`0.00 s/den`) |
| `0x1E2..0x1E3` | `IDS["EE_LIGHT"]` | Jas podsvícení (`LIGHT_LEVEL`, `u8`) | `100` (`100 %`) |
| `0x1E4..0x1E5` | `IDS["EE_CONTRAST"]` | Kontrast LCD (`CT_SAVED`, `u8`, `0..15`) | `0xFF` (tovární výchozí `8` = `53 %`) |
| `0x1E6..0x1E7` | `IDS["EE_LIGHT_DUR"]` | Doba podsvícení (`LDUR`, `u8`, sekundy) | `5` (`5 s`) |
| `0x1E8..0x1E9` | `IDS["EE_SECRING"]` | Sekundové ručičky (`RING_MODE`, `u8`, `0..5`) | `0` (`Default`) |
| `0x1EA..0x1EB` | `IDS["EE_ALERTS"]` | `Alerts → Storm alarm` (`ALERTS`, `u8`, `0..1`; do 1.1.0 vypínal všechny tři zvuky) | `0` (`On`) |
| `0x1EC..0x1ED` | `IDS["EE_APPL"]` | `App light` (`APPL`, `u8`, index `0..6`) | `2` (`60 s`) |
| `0x1EE..0x1EF` | `IDS["EE_CSLEEP"]` | `Compass → Sleep` (`CSLP`, `u8`, index `0..6`) | `4` (`180 s`) |
| `0x200..0x201` | `IDS["EE_SNOOZE"]` | Snooze (`SNZ`, `u8`, index `0..6`) | `2` (`5 min`) |
| `0x202..0x203` | `IDS["EE_ALLIGHT"]` | Alarm light (`ALLT`, `u8`, `0..1`) | `0` (`On`) |
| `0x204..0x205` | `IDS["EE_FADE"]` | Fade (`FADE`, `u8`, `0..1`) | `1` (`Off`) |
| `0x206..0x209` | `IDS["EE_ZULU"]` | Zulu time (`ZON` + 2 nepoužité B + 1 B checksum) | vypnuto |
| `0x20A..0x20B` | `IDS["EE_ALREF"]` | `Alerts → Reference` (`ALREF`, `u8`, `0..1`) | `0` (`On`) |
| `0x20C..0x20D` | `IDS["EE_ALSTEP"]` | `Alerts → Step target` (`ALSTEP`, `u8`, `0..1`) | `0` (`On`) |
| `0x20E..0x20F` | `IDS["EE_DST"]` | `DST` (`DSTV`, `u8`, `0..1`); stav `DST_ST` se neukládá, po startu se převezme z aktuálního data | `1` (`Off`) |
| `0x210..0x211` | `IDS["EE_NORTH"]` | `Compass → North` (`NORTH`, `u8`, `0..1`) | `0` (`True`) |
| `0x212..0x213` | `IDS["EE_ALOCK"]` | `General → Auto-lock` (`ALOCK`, `u8`, index `0..5`) | `0` (`Off`) |
| `0x214..0x215` | `IDS["EE_DRAIN"]` | `General → Drain ind.` (`DRAIN`, `u8`, `0..1`) | `0` (`On`) |
| `0x216..0x217` | `IDS["EE_BIND"]` | `General → Batt. ind.` (`BIND`, `u8`, `0..1`) | `0` (`Always`) |
| `0x218..0x219` | `IDS["EE_IND"]` | `Alti-baro → Indicator` (`IND`, `u8`, `0..2`) | `0` (`Inline`) |
| `0x21A..0x220` | `IDS["EE_REFS"]` | `Save ref` sloty (`REFS`, 6 B + 1 B checksum) | 3 × `0x8000` (prázdné) |
| `0x232..0x235` | `IDS["EE_HB"]` | `Hourly beep` (`HB`, `HB_S`, `HB_E` + checksum) | `Off`, `7`, `22` |
| `0x236..0x237` | `IDS["EE_RTWS"]` | `Raise sens.` (`RTWS`) | `0` (`High`) |
| `0x238..0x239` | `IDS["EE_ABSENS"]` | `Alti-baro → Sensitivity` (`ABSENS`) | `0` (`Default`) |
| `0x23A..0x23C` | `IDS["EE_TCXO"]` | `TCXO RTC` (`TCX`, `TCX_P` + checksum) | `Off`, `FC-135` |
| `0x23D..0x241` | `IDS["EE_TIDE"]` | `Tide wave` (`TD_REF` 4 B + checksum) | `0` (nenastaveno) |
| `0x242..0x243` | `IDS["EE_CDRPT"]` | `Countdown` Repeat (`CD_RPT`) | `0` (`Off`) |
| `0x244..0x245` | `IDS["EE_DSTZ"]` | `DST` oblast (`DSTZ`, `0..3`); `0xFF` při prvním startu převede `EE_DST` (On → EU) | `0xFF` |
| `0x246..0x249` | `IDS["EE_BATTC"]` | `Batt counter` (`BC_DATE` 3 B + checksum) | nenastaveno |
| `0x24A..0x24B` | `IDS["EE_PMODE"]` | `Reference → Pressure` QNH / Real (`PMODE`) | `0` (`QNH`) |
| `0x24C..0x24D` | `IDS["EE_ATONE"]` | `Tones → Alarm tone` (`ATONE`, `0..5`) | `0` (`Default`) |
| `0x24E..0x24F` | `IDS["EE_VOL"]` | `Tones → Volume` (`VOL`, `0..9`) | `9` (`10`) |
| `0x250..0x254` | `IDS["EE_TALLY"]` | dříve `Apps → Tally`, od 1.7.2 se nepoužívá | – |
| `0x256..0x258` | `IDS["EE_SRA"]` | `Sunrise al.` (`SRA_ON`, `SRA_OFF` + checksum) | vypnuto, `0 min` |
| `0x25A..0x25C` | `IDS["EE_TZ"]` | `Default TZ` + město `Dual time` (`DEF_TZ`, `DT_CITY` + checksum) | `UTC+1`, `Custom` |
| `0x25E..0x25F` | `IDS["EE_RECIV"]` | `Memory → Rec interval` (`REC_IV`, `0..4`) | `2` (`10 s`) |
| `0x260..0x261` | `IDS["EE_AEXIT"]` | `General → Auto exit` (`AX_IDX`, `0..3`) | `2` (`30 s`) |
| `0x262..0x264` | `IDS["EE_DTOFF"]` | Ruční posun `Dual time` (`Custom`, 2 B + checksum) | `0` |
| `0x268..0x26E` | `IDS["EE_AZ"]` | `Compass → Memory` (3 × `u16` + checksum) | 3 × `0x8000` |
| `0x270..0x271` | `IDS["EE_TILT"]` | `Tilt 3D` (`TL_ON`) | `0` (`Off`) |
| `0x272..0x276` | `IDS["EE_TILTZ"]` | Posun osy Z magnetometru (4 B + checksum) | neznámý |
| `0x280..0x2B2` | `IDS["EE_PIN"]` | `PIN memory` (10 × 5 B + checksum) | prázdné |
| `0x2B4..0x2B5` | `IDS["EE_STORMS"]` | `Alti-baro → Storm sens.` (`STM_IX`, `u8`, `0..4` = 2–6 hPa) | `2` (4 hPa, tovární) |
| `0x2B6..0x2B7` | `IDS["EE_HOLD"]` | `General → Hold time` (`HOLD_IX`, `u8`, `0..3` = 1,0 / 1,5 / 2,0 / 2,5 s) | `1` (1,5 s, tovární) |
| `0x2B8..0x2BC` | `IDS["EE_TIDEH"]` | `Tide wave`: výška vody při známém přílivu a následném odlivu (`TD_HI`, `s16[2]`, cm) | `0, 0` (nenastaveno) |
| `0x2BE..0x2BF` | `IDS["EE_STEPL"]` | `Step counter → Step length` (`STL`, `u8` cm, `0` = Off, `30..150`) | `75` |
| `0x2C0..0x2C3` | `IDS["EE_BATCF"]` | `Batt counter` (`BCF`): `Al. thresh.` (měsíce, `0` = Off), `Maximum`, naposledy potvrzený měsíc | `12`, `16`, `0` |
| `0x2C4..0x2C7` | `IDS["EE_VARL"]` | `Display → Var. line` (`VLI`, 3 položky `LI_*`) | vše `0` (Off) |
| `0x2C8..0x2C9` | `IDS["EE_TOPL"]` | `Display → Top line` (`TLI`, položka `LI_*`) | `1` (Date) |
| `0x2CA..0x2CE` | `IDS["EE_DAYS"]` | `Apps → Days until` (`DUV`: zapnuto, den, měsíc, rok − 2000) | vypnuto |
| `0x2D0..0x2D1` | `IDS["EE_GO"]` | Od 2.0.1 nepoužité (vzdálenost `Steps to go` je jen v RAM) | `0` |
| `0x2D2..0x2D3` | `IDS["EE_POOL"]` | `Apps → Pool counter`, délka bazénu (`PL_LEN`, m / yd, 10–200) | `25` |
| `0x2D6..0x2E3` | `IDS["EE_K"]` | Blok `KR` 0..12 (13 B + checksum): město, město `Dual time`, přístav, zdroje polohy (východ, Měsíc, hvězdný čas), zdroj deklinace, `Name days`, jazyk, zdroj `Tide wave` | bez města, vše ručně, angličtina |
| `0x2E4..0x2E6` | `IDS["EE_TOPX"]` | `Top line`, 2. a 3. položka cyklu (2 B + checksum) | `0` (Off) |
| `0x2E8..0x2EF` | `EE_X` (`corium_k.s`) | Blok `KR` 220..226 (7 B + checksum): maska skrytých spodních řádků (`u32`), město hlavních hodin (`u16`), `Cycle speed` | vše zobrazeno, `Custom`, 3 s |
| `0x228..0x229` | `IDS["EE_SNZC"]` | `Snooze rep.` (`SNZC`, `0..11`) | `11` (`12x`, tovární) |
| `0x22A..0x22B` | `IDS["EE_TOFF"]` | `Temp offset` (`TOFF`, `0..20`) | `10` (`0 °C`) |
| `0x22C..0x230` | `IDS["EE_AALT"]` | `Alt. alarm` (`AA_ON`, `AA_SIDE`, `AA_ALT`, 4 B + 1 B checksum) | vypnuto, `0x8000` |
| `0x224..0x225` | `IDS["EE_TIND"]` | `General → Timer ind.` (`TIND`, `u8`, `0..1`) | `0` (`On`) |
| `0x222..0x223` | `IDS["EE_NAP"]` | `Nap alarm` délka (`NAP_IDX`, `u8`, `0..7`) | `1` (`30 min`) |
| `0x1F0..0x1FF` | `IDS["EE_ALARMS"]` | 3 budíky (`AL_SLOTS`, 15 B + 1 B checksum) | vypnuto, `08:00`, `Once`; při prvním startu převezme `Alarm 1` tovární budík |

### 2.4 Sdílené rozšířené tabulky v code cave
`build_corium.py` při buildu vykopíruje z originálního obrazu 5 tabulek do `patches/gen/*.bin` a `corium.s` je přes `.incbin` rozšíří v code cave:
1. **`strtab`** (`gen/strtab.bin`) – tabulka ukazatelů na UI řetězce (`STR_N` položek, v 1.14.2 = 325):
   - Index `IDS["STR_SOFTWARE"]` (`179`) přepsán na ukazatel `corium` (`"Corium 1.0.4"`).
   - Index `STR_N + 0` (`325`, `STR_BRIGHTNESS`) přidán pro `"Brightness"`.
   - Index `STR_N + 1` (`326`, `STR_CONTRAST`) přidán pro `"Contrast"`.
   - Index `STR_N + 2` (`327`, `STR_DURATION`) přidán pro `"Duration"`.
   - Index `STR_N + 3` (`328`, `STR_SECRING`) přidán pro `"Seconds ring"`.
   - Indexy `STR_N + 7..10` (`332..335`) pro `"Alarm 1"`, `"Alarm 2"`, `"Alarm 3"`, `"Weekend"`, `STR_N + 11` (`336`) pro `"Snooze"`.
   - Indexy `STR_N + 12..15` (`337..340`) pro `"Alarm light"`, `"Fade"`, `"Zulu time"`, `"Developer"`. Položka `Debug` v menu `Developer` používá tovární řetězec `221`.
   - Index `STR_N + 16` (`341`) pro `"DST"`. Menu `Alerts` používá tovární řetězce `IDS["STR_STORM"]` (`33` `"Storm alarm"`), `IDS["STR_REFERENCE"]` (`34` `"Reference"`) a `IDS["STR_STEPTARGET"]` (`160` `"Step target"`).
   - Indexy `STR_N + 17..22` (`342..347`) pro `"Abs. pres."`, `"North"`, `"Auto-lock"`, `"Apps"`, `"Empty"`, `"Flashlight"`.
   - Indexy `STR_N + 23..36` (`348..361`) pro `"%0:%1%2 D"` (dual time), `"Drain ind."`, `"Batt. ind."`, `"Indicator"`, `"Save ref"`, `"Custom 1"`, `"Custom 2"`, `"Custom 3"`, `"Set"`, `"Save"`, `"Edit"`, `"Storm dist."`, `"Mag. field"`, `"Battery"`. `"Empty"` (`346`) se od 1.2.2 nepoužívá.
   - Indexy `STR_N + 37..48` (`362..373`) pro `"Nap alarm"`, `"Timer ind."`, `"Hourly beep"`, `"Snooze rep."`, `"Temp offset"`, `"Alt. alarm"`, `"Raise sens."`, `"Sensitivity"`, `"Calibr. RTC"` (od 1.2.4 nadpis i položka kalibrace RTC), `"TCXO RTC"`, `"Epoch time"`, `"Tide wave"`.
   - Indexy `STR_N + 49..50` (`374..375`) pro `"Batt counter"`, `"Alarm tone"` (1.4.2). `Air pressure` (`87`) a `Countdown` (`53`) jsou tovární.
   - Indexy `STR_N + 4..6` (`329..331`) pro `"Alerts"`, `"App light"`, `"Sleep"`. `build_corium.py` zvětší mez `STR_BOUND` o počet položek mezi `strtab` a `strtabEnd` (dříve pevně `+4`).
2. **`types`** (`gen/types.bin`) – tabulka rendererů typů argumentů formátovače (`TYPES_N` položek, v 1.14.2 = 16):
   - `TYPES_N + 0` (`T_YY`) → `yy_render` (rok `.YY` za datem)
   - `TYPES_N + 1` (`T_CAL`) → `cal_render` (formátování hodnoty kalibrace)
   - `TYPES_N + 2` (`T_STR`) → `str_render` (výpis libovolného C-stringu)
   - `TYPES_N + 3` (`T_BATT`) → `batt_render` (`"Batt: xx%"`)
   - `TYPES_N + 4` (`T_BR`) → `br_render` (číselná hodnota jasu)
   - `TYPES_N + 5` (`T_CT`) → `ct_render` (procenta kontrastu z `ctPctTab`)
   - `TYPES_N + 6` (`T_LD`) → `ld_render` (doba podsvícení v sekundách z `ldTab`)
   - `TYPES_N + 7` (`T_SR`) → `sr_render` (textová volba `Seconds ring`)
   - `TYPES_N + 8` (`T_GE`) → `ge_render` (hodnota obecného editoru: slovo `On/Off` nebo sekundy ze `secTab7`)
   - `TYPES_N + 9` (`T_AE`) → `ae_render` (editor budíku: nadpis, `On/Off`, `On/Off` dne, přehled dnů)
   - `TYPES_N + 10` (`T_ZU`) → `zu_render` (čas Zulu `HH:MM Z`)
   - `TYPES_N + 11` (`T_FL`) → `fl_render` (zbývající čas svítilny `M:SS`)
   - `TYPES_N + 12` (`T_ABS`) → `abs_render` (absolutní tlak `1013.2`)
   - `TYPES_N + 13` (`T_FN`) → `fn_render` (obecný typ: slovo argumentu je adresa rendereru, který text vypíše sám; používají ho nová view z `corium_b.s`)
   - Nový počet typů uložen v `typeCount` (`TYPES_N + 14`).
3. **`td_items`** (`gen/td_items.bin`) – menu `Settings → General → Time-date` v pořadí: tovární `Time`, `Dual time`, `Zulu time`, tovární `Date`, `Calibr. RTC`, `TCXO RTC`, `Seconds ring`, `Snooze`, `Snooze rep.`, `Alarm light`, `DST` (`td_count = TD_N + 8`).
4. **`disp_items`** (`gen/disp_items.bin`) – menu `Settings → Display`: tovární `Light button`, `Raise to wake`, `Raise sens.`, tovární `Light color`, `Brightness`, `Duration`, `App light`, `Contrast`, `Fade` (`disp_count = DISP_N + 6`).
5. **`lowerList`** (`gen/lower_list.bin`) – pohledy spodní lišty hlavní obrazovky + `battView` + `dateOnlyView` + `zuView` (Zulu, index `ZU_IDX = LOWER_N + 2`) + `tempView` (`TEMP_IDX = ZU_IDX + 1`) + `bgView` (graf tlaku, `LROW_N = TEMP_IDX + 2`; `corium.s` indexy kontroluje direktivou `.error`). Konec seznamu označuje symbol `lowerListEnd`; `build_corium.py` z něj spočítá, o kolik zvětšit počet (`LOWER_N + 2` v 1.1.0).
6. **`tones_items`** (`gen/tones_items.bin`) – položky `Settings → Tones` + `Alerts` (podmenu `almView`) + `Hourly beep` + `Alarm tone` (`tones_count = TONES_N + 3`, kurzor z `TONES_VIEW - 8`).
7. **`cmp_items`** (`gen/cmp_items.bin`) – položky `Settings → Compass` + `Sleep` + `North` + `Mag. field` (počet a kurzor z `CMP_VIEW - 8`).
8. **`altTab`** (`gen/alt_tab.bin`) – tabulka výšky z tlaku: 16 továrních úseků + úseky dopočítané z mezinárodní standardní atmosféry (viz 3.22).
9. **`menu_children.bin`** a **`al_freq_sty.bin`** – menu `Alarm` kopíruje 4 potomky menu `Tones` (rám, klávesy, šipky) a handler menu (`HND_MENU`); seznam opakování přebírá stylová slova továrního panelu `appAlarmFrequencyValuePanel` (viz 3.24).
10. **`gen_items`** / **`gena_items`** (`gen/gen_items.bin`, `gen/gena_items.bin`) – obě varianty menu `Settings → General` (bez / s `Update`) + `Auto-lock` + `Batt. ind.` + `Drain ind.` + … + `Batt counter` (1.4.2) + `Developer` (počet a kurzor z `GEN_VIEW - 8` / `GENA_VIEW - 8`).
11. **`test_items.bin`** – 12 položek továrního testovacího menu `appTestMenuView` (jeho počet leží v RAM, build proto počítá záznamy `HND_OPEN`), menu `Developer` je převezme a přidá `Debug` (viz 3.29).
12. **`ab_items`** (`gen/ab_items.bin`) – položky `Settings → Alti-baro` (`Reference`, `Storm alarm`) + `Abs. pres.` + `Indicator` + `Save ref` + `Alt. alarm` + `Temp offset` + `Sensitivity` (`ab_count = AB_N + 6`, kurzor z `AB_VIEW - 8`).
13. **`tools_items`** (`gen/tools_head.bin`, `gen/tools_tail.bin`) – menu `Tools`: první 3 tovární položky (`Tool`, `Countdown`, `Stopwatch`), `Alarm` (3 budíky), `Flashlight`, `Apps` a tovární `Settings` (počet `TOOLS_N + 2`, kurzor z `TOOLS_VIEW - 8`).
14. **`menu_keys.bin`** – tabulka kláves továrního menu (`0x41`, `0x49`, `0x51`, `0x59`, `0x5C`); od 1.2.2 ji menu `Apps` nepotřebuje (je to běžné menu).
15. **`ana_children.bin`** / **`ana_keys.bin`** – potomci a klávesy poslední obrazovky `About` (`appAboutAnatelView`); rozšířené o šipku dolů a `{abt_open, 0x49}` (viz 3.44).
16. **`rtw_tail.bin`** – zbytek továrního popisovače volby `Raise to wake` (8 B za seznamem slov), na který navazuje rozšířený seznam `Off / Custom / On` (viz 3.16).
17. **`sw_keys.bin`** – tovární klávesy `appStopWatchView` bez `0x04` (odchod) a `0x59` (`BACK`); `swKeys` před ně dá `sw_exit`, `sw_back`, `sw_lap` (`0x51`) a `sw_dn` (`0x49`) (viz 3.65).
18. **`appsItems`** (bez tovární tabulky) – menu `Tools → Apps`: `Storm dist.`, `Tide wave`, `Epoch time` (`appsCount = 3`).

---

## 3. Detailní popis všech patchů

### 3.1 Přejmenování `Tool` na `Tools`
- **Účel:** Změna textu položky/režimu `"Tool"` na `"Tools"`.
- **Jak funguje:** Originální řetězec `"Tool\0"` leží na 4B zarovnaném slotu s alespoň jedním nulovým bajtem navíc (`b"Tool\0\0"`). Patch přepíše 1 bajt přímo v originálním obrazu na adrese `SITE["TOOL_STR"] + 4` na `'s'` (`0x73`).
- **Dotčená místa (`port_1_14_2.py`):**
  - `SITE["TOOL_STR"]` = `0x54F94` (ověřuje `b"Tool\0\0"`).
- **Jak najít v novém FW:** Vyhledat `"Tool\0\0"` odkazované z tabulky stringů (řeší automaticky `find_anchors.py`).

---

### 3.2 Verzování místo `Software` stringu v nastavení (About)
- **Účel:** Na obrazovce `About` nahradit popisek `"Software"` názvem a verzí sestavení (např. `"Corium 1.0.4"`), nastavitelným parametrem `--version-text` při buildu.
- **Jak funguje:**
  - Tabulka ukazatelů na řetězce se vykopíruje do `strtab` v code cave a rozšíří o nové stringy (`"Brightness"`).
  - Položka na indexu `IDS["STR_SOFTWARE"]` (179) v `strtab` se přepíše na adresu `corium` (`gen/version.inc`).
  - Ve funkci `getString` se přepíše literál `SITE["STR_LIT"]` na adresu nové `strtab` a instrukce kontroly meze `SITE["STR_BOUND"]` (`adds r2, #imm`, kde max = `255 + imm`) se zvýší o `+1`.
- **Dotčená místa (`port_1_14_2.py`):**
  - `IDS["STR_SOFTWARE"]` = `179`
  - `SITE["STR_LIT"]` = `0x280A0`
  - `SITE["STR_BOUND"]` = `0x28006`
- **Jak najít v novém FW:** Najít funkci `getString` (maskovanou signaturou nebo přímým nalezením tabulky ukazatelů obsahující `"Software"`, `"Calibration"`, `"%0"` a jejím jediným literálem v kódu).

---

### 3.3 Rok na hlavní obrazovce (`.YY` v datu)
- **Účel:** Přidat k datu v horní liště hlavní obrazovky dvoumístný rok (např. `THU 17.12.26` nebo `THU 12.17.26` podle zvoleného formátu `D.M` / `M.D`).
- **Jak funguje:**
  - Přidán nový typ argumentu formátovače `T_YY` (`yy_render` v `corium.s`):
    1. Zavolá původní `TYPE0_RENDER` (typ 0 z originální tabulky typů) pro obalený originální argument (měsíc nebo den).
    2. Vypíše tečku `'.'` přes `PUT_CHAR`.
    3. Přečte `u16` rok z `RAM["TIME"]` (první 2 bajty časové struktury), spočítá `rok % 100` přes `DIVMOD` a vypíše 2 číslice přes `PRINT_NUM(r1, 2, 0xFF)`.
  - V code cave jsou dva obalující deskriptory: `argMonthYY = {T_YY, ARG_MONTH}` a `argDayYY = {T_YY, ARG_DAY}`.
  - V obou šablonách horního panelu data (`PNL_DATE_TOP` = `appClockUpperDatePanel`) se přepíše 3. argument (`arg[2]`):
    - `SITE["DATE_DM_ARG2"]`: `ARG_MONTH` → `argMonthYY`
    - `SITE["DATE_MD_ARG2"]`: `ARG_DAY` → `argDayYY`
  - Formátovač se přesměruje na rozšířenou tabulku `types` přepisem `SITE["TYPES_LIT"]` a `SITE["TYPECNT_LIT"]`.
- **Dotčená místa (`port_1_14_2.py`):**
  - `FUNC`: `PUT_CHAR`, `PRINT_NUM`, `DIVMOD`
  - `DATA`: `PNL_DATE_TOP`, `ARG_MONTH`, `ARG_DAY`
  - `RAM`: `TIME`
  - `SITE`: `TYPES_LIT`, `TYPECNT_LIT`, `DATE_DM_ARG2`, `DATE_MD_ARG2`
- **Jak najít v novém FW:** `appClockUpperDatePanel` má přímo seznam dvou šablon data (D.M a M.D), z nichž `find_anchors.py` deterministicky přečte `ARG_DAY`, `ARG_MONTH`, `DATE_DM_ARG2` a `DATE_MD_ARG2`.

---

### 3.4 Kalibrace RTC (`Settings → General → Time-date → Calibration`, od 1.2.4 `Calibr. RTC`)
- **Účel:** Uživatelská korekce chodu hodin v rozsahu `-2.00` až `+2.00 s/den` v krocích po `0.05 s/den` (`+` posouvá hodiny dopředu pro pomalé hodinky, `-` dozadu pro rychlé), trvale uložená v EEPROM.
- **Jak funguje:**
  - **Položka menu:** `SITE["TD_VIEW"]` (`appTimeDateSettingsMenuView`) má na `-12` ukazatel na pole položek a na `-8` ukazatel na `{count, cursorVar}`. Oboje se přesměruje na `td_items` (kopie originálních 3 položek + 4. položka `{HND_OPEN, STR_CALIBRATION (189), calView}`) a `td_count` (`TD_N + 1`). Používá se existující řetězec `"Calibration"` (ID 189).
  - **Editor (`calView`):**
    - Kompozice: `PNL_FRAME`, `calPanel`, `calKeysRef`, šipky `PNL_ARROW_L/U/R/D`.
    - `calPanel`: horní nadpis `"Calibration"` (`STY_LABEL_TOP`), střední hodnota `calValue` (`STY_TPL_BIG_MID`, `T_CAL` → `cal_render`), spodní řádek `calUnit` (`STY_TPL_BOTTOM`, `T_FN` → `cal_ppm_r`, pole `FIELD`): `"s/d -12 ppm"`, tedy jednotka `s/den` a přepočet na odchylku krystalu RTC v ppm (`EDIT × 50 ms / 86400 s × 10⁶ = EDIT × 125 / 216`, zaokrouhleno, znaménko jako u sekund; `1.00 s/den ≈ 11,6 ppm`, rozsah `±2.00 s` = `±23 ppm`). Do 1.2.2 dole `"sec per day"`. Velký font obsahuje jen číslice, `.`, `+`, `-` (zkoušené `" s"` se vykreslí jako nesmysl), proto je jednotka v dolním řádku.
    - Editace: `cal_enter` zkopíruje `CAL → EDIT`, spustí překreslení a blikání na znovupoužitém poli `FLD_EDIT` (46). `cal_up` / `cal_down` (včetně auto-repeat kódů `0x45`/`0x4D`) mění `EDIT` v rozsahu `-40..+40`. `cal_ok` (`0x51`) při změně uloží `EDIT → CAL`, vynuluje `ACC`, zavolá `PERS_SAVE(&calRec)`, pípne (`BEEP`) a zavolá `GO_BACK`. `cal_back` (`0x59`) změnu zahodí.
  - **Načtení po startu (`load_hook`):** Hook `SITE["BL_LOAD"]` v inicializaci nastavení (původně `bl PERS_LOAD`) volá `load_hook`, který zavolá původní `PERS_LOAD`, načte `calRec` (EEPROM `EE_CAL = 0x1E0`), zkontroluje rozsah `±40`, vynuluje `ACC`, nastaví `LASTDAY = 0xFF` a zavolá `boot_light`.
  - **Denní korekce (`tick_hook`):** Hook `SITE["BL_TICK"]` v 1s RTC přerušení (původně `bl SEC_TICK`) volá `tick_hook`:
    1. Zavolá původní `SEC_TICK`.
    2. Pod `cpsid i` ověří `CAL != 0` a `|CAL| <= 40`.
    3. Čeká na přesný čas `03:00:30` (`TIME+4 == 3`, `TIME+5 == 0`, `RAWSEC == 30`) a že `TIME+3 != LASTDAY` (ochrana proti vícenásobnému spuštění v jednom dni).
    4. Zapíše `LASTDAY = TIME+3`, zkontroluje `|ACC| < 1000`, přičte `CAL * 50 ms` do `ACC`.
    5. Za každých `+1000 ms` přičte `+1` k `RAWSEC` (přeskočí sekundu), za každých `-1000 ms` odečte `-1` od `RAWSEC` (zopakuje sekundu). Zbytek pod `1000 ms` zůstává v `ACC` do dalšího dne.
- **Dotčená místa (`port_1_14_2.py`):**
  - `FUNC`: `NOTIFY`, `BLINK_START`, `BLINK_STOP`, `BLINK_HOLD`, `GO_BACK`, `GO_TOP`, `BEEP`, `PERS_LOAD`, `PERS_SAVE`, `SEC_TICK`
  - `DATA`: `HND_PANEL`, `HND_KEYS`, `HND_OPEN`, `BEEP_PAT`, `PNL_FRAME`, `PNL_ARROW_*`, `STY_LABEL_TOP`, `STY_TPL_BIG_MID`, `STY_TPL_BOTTOM`
  - `RAM`: `TIME`, `RAWSEC`, `FREE_RAM`
  - `IDS`: `STR_CALIBRATION`, `STR_TPL_ARG0`, `FLD_EDIT`, `FLD_MINUTE`, `EE_CAL`
  - `SITE`: `TD_VIEW`, `BL_LOAD`, `BL_TICK`

---

### 3.5 Baterie v procentech na spodní liště (`Batt: xx%`)
- **Účel:** Přidat do cyklu spodní lišty hlavní obrazovky (tlačítko `DOWN`) nový pohled zobrazující stav baterie v procentech (`Batt: xx%`) čistě z existujícího měření napětí ve firmwaru bez přidání vlastního měření.
- **Jak funguje:**
  - **Rozšíření cyklu spodní lišty:** Původní spodní lišta má 7 pohledů (seconds, dual time, sunrise/sunset, steps, moon, timer, stopwatch). `build_corium.py` vykopíruje tabulku ukazatelů do `lowerList` a připojí 8. záznam `battView`. Přepíší se všechny reference na seznam a počet položek:
    - `SITE["LOWER_PANEL"]` (`+0` seznam → `lowerList`, `+4` počet → `LOWER_N + přidané`)
    - `SITE["LOWER_LITS"]` (2 literály v kódu → `lowerList`)
    - `SITE["LOWER_N_IMMS"]` (3 instrukce s bezprostřední hodnotou `7` → `7 + přidané`; od 1.1.0 `9`, viz 3.17)
  - **Pohled (`battView`):** Dvě děti – horní `PNL_DATE_TOP` (stejně jako obrazovka sekund) a spodní `battPanel` navázaný na `FLD_MINUTE` (překreslení každou minutu a při přepnutí), styl `STY_TPL_BOTTOM`, typ `T_BATT` → `batt_render`.
  - **Výpočet procent (`batt_render` + `battTab`):** Firmware průběžně měří baterii přes HW komparátor SVD a ukládá výsledek v milivoltech (`u16`) do `RAM["BATT_MV"]` (krok 100 mV v pracovním rozsahu). `batt_render` přečte `RAM["BATT_MV"]` a projde sestupnou tabulku `battTab`:

| Napětí (`RAM["BATT_MV"]`) | Zobrazeno | Kontext ve firmwaru |
|---|---|---|
| `>= 3100 mV` | `100%` | Nová / plná baterie |
| `>= 3000 mV` | `90%` | Typický pracovní plateau CR2032 |
| `>= 2900 mV` | `70%` | |
| `>= 2800 mV` | `50%` | Práh zrušení low-battery varování FW |
| `>= 2700 mV` | `25%` | Práh zobrazení low-battery varování FW |
| `>= 2600 mV` | `10%` | |
| `>= 2500 mV` | `5%` | |
| `< 2500 mV` | `0%` | `2400 mV` je kritický práh FW |

- **Dotčená místa (`port_1_14_2.py`):**
  - `DATA`: `PNL_DATE_TOP`, `STY_TPL_BOTTOM`
  - `RAM`: `BATT_MV` (`0x20003830`)
  - `SITE`: `LOWER_PANEL`, `LOWER_LITS`, `LOWER_N_IMMS`

---

### 3.6 Změna jasu podsvícení v nastavení (`Settings → Display → Brightness`)
- **Účel:** Zpřístupnit regulaci jasu LED podsvícení `0–100 %` (krok `5 %`) s živým náhledem a uložením do EEPROM.
- **Jak funguje:**
  - **Využití existujícího PWM ve firmwaru:** Oficiální firmware už obsahuje SW/HW PWM stmívání podsvícení (přes timer T16, 20 kroků duty cycle: `0` = vypnuto, `1..19` = PWM, `20` = plný svit) a proměnnou `RAM["LIGHT_LEVEL"]` (pole `FLD_LIGHT = 0xA6`, skrytý `appLightLevelSettingView`), jen nebylo v menu a neukládalo se.
  - **Položka menu:** `SITE["DISP_VIEW"]` (`appDisplaySettingView`) se na `-12` / `-8` přesměruje na `disp_items` (kopie originálních položek + `{HND_OPEN, STR_BRIGHTNESS, brView}`) a `disp_count` (`DISP_N + 1`). Nový string `"Brightness"` leží v relokované `strtab` na indexu `STR_N`.
  - **Editor (`brView`):**
    - Horní nadpis `"Brightness"` (`STY_LABEL_TOP`), střední číslo `0..100` přes `T_BR` (`br_render`, `STY_TPL_BIG_MID`), dolní `"%"` přes `T_STR` (`STY_TPL_BOTTOM`, velký font nemá znak `%`).
    - `br_enter`: zkopíruje `LEVEL → BEDIT`, zapne podsvícení (`LIGHT_ON`) a spustí blikání na `FLD_LIGHT`.
    - `br_up` / `br_down`: mění `BEDIT` po `5` v rozsahu `0..100` a ihned volá `LIGHT_APPLY(level)` pro živý náhled jasu.
    - `br_ok`: při změně uloží `BEDIT → LEVEL`, zapíše `brRec` do EEPROM (`EE_LIGHT = 0x1E2`), pípne a vrátí se.
    - `br_exit`: zastaví blikání, znovu aplikuje uloženou hodnotu `LEVEL` (zruší neuložený náhled při `BACK`). Pokud podsvícení svítilo už při vstupu (`br_enter` si uloží `LIGHT_CNT` do `BR_LIT`), nechá ho svítit a spustí normální odpočet (`LIGHT_ON_TMR`); jinak LED vypne (`LIGHT_OFF`). Platí pro `BACK` i pro uložení přes `NEXT` (Corium 1.1.0).
  - **Načtení po startu (`boot_light`):** Volá se z `load_hook`, načte `brRec` z EEPROM (výchozí hodnota `100` z `brDefault` při prázdné/neplatné EEPROM), omezí na `<= 100` a zavolá `LIGHT_APPLY`.
- **Dotčená místa (`port_1_14_2.py`):**
  - `FUNC`: `LIGHT_APPLY`, `LIGHT_ON`, `LIGHT_OFF`
  - `RAM`: `LIGHT_LEVEL` (`0x200003D7`)
  - `IDS`: `FLD_LIGHT` (`0xA6`), `EE_LIGHT` (`0x1E2`)
  - `SITE`: `DISP_VIEW`, `STR_LIT`, `STR_BOUND`

---

### 3.7 Rychlý vstup do `Tools` tlačítkem `UP` na hlavní obrazovce (Corium 1.0.1+)
*(Součást `corium.s` a `build_corium.py` z dřívějších buildů – zdokumentováno pro úplnost při portování.)*
- **Účel:** Krátký stisk `UP` (`0x41`) na hlavní obrazovce `TIME` rovnou přepne do `Tools` (mód 5) a `NEXT` (`0x51`) nebo `BACK` na horní úrovni `Tools` vrátí zpět na `TIME` (mód 0).
- **Jak funguje:**
  - V tabulce dětí `appModeView` se přepíšou dva handlery:
    - `SITE["REC1"]` (`MODE_FWD` → `cave`): zachytí `key == 0x41` při `MODE_INDEX == 0`, odejde z `TIME`, nastaví `MODE_INDEX = 5`, `PREV_MODE = 0` a vstoupí do `Tools`.
    - **Výjimka – běžící / pozastavené stopky nebo odpočet:** když ciferník u tlačítka `UP` ukazuje ikonu (`UP_ICON` = proměnná select panelu `appClockUpperRightIconSelectPanel`, `0x2000394E`: `0` nic, `1/2` odpočet play/pause, `3/4` stopky play/pause), `cave` událost `0x41` nezachytí a předá ji továrnímu `MODE_FWD`. `UP` pak funguje jako v originále (pauza / pokračování) a do `Tools` neskočí. Po vynulování stopek / odpočtu (krátký `BACK` v zastaveném stavu) ikona zmizí a `UP` opět skáče do `Tools`.
    - `SITE["REC0"]` (`MODE_NEXT` → `next_rec`): při `key == 0x51` v `Tools` s `PREV_MODE == 0` a `TOOL_SUB() == 0` dočasně nastaví `PREV_MODE = 4`, aby tovární `(prev + 1) % 5` přešlo na `0` (`TIME`). Pokud `modeNext` zůstal v `Tools`, vrátí `PREV_MODE = 0`.
- **Dotčená místa (`port_1_14_2.py`):**
  - `FUNC`: `MODE_FWD`, `MODE_NEXT`, `TOOL_SUB`
  - `RAM`: `MODE_INDEX`, `PREV_MODE`, `UP_ICON` (`0x2000394E`; v kódu na něj neukazuje žádný literál, `find_anchors.py` ho čte z pole `var` (+16) panelu `appClockUpperRightIconSelectPanel`)
  - `SITE`: `REC0`, `REC1`
- **Ověřeno v emulátoru:** stopky i odpočet – na ciferníku `UP` přepíná pauza/pokračování (`UP_ICON` `4↔3`, resp. `2↔1`), mód zůstává `TIME`; po vynulování `UP_ICON = 0` a `UP` skočí do `Tools`.

---

### 3.8 Nastavení kontrastu displeje (`Settings → Display → Contrast`)
- **Účel:** Zpřístupnit regulaci hardwarového kontrastu LCD displeje (`LCD32BPWR.LC[3:0]`, 16 kroků `0..15`) se stejným UX jako u `Brightness` (procenta `0–100 %`, živý náhled, uložení do EEPROM).
- **Jak funguje:**
  - **Hardware a výchozí hodnota:** Řadič LCD32B na Epson S1C31W74 má 4bitové pole kontrastu `LC[3:0]` v registru `0x40000808` (bity `[11:8]`), které zapisuje tovární funkce `CONTRAST_SET` (`0x27C0C`). Tovární `CONTRAST_LOAD` (`0x2A60A`) načítá tovární NV bajt `0x58` do `RAM["CONTRAST"]` (`0x2000398D`), a pokud je `0` nebo `>= 16`, nastaví výchozí hodnotu **`8`** (střed 4bitového rozsahu `0..15`).
  - **Položka menu:** V `disp_items` přidána 6. (poslední) položka `{HND_OPEN, STR_CONTRAST (326), ctView}` (`disp_count = DISP_N + 3`), string `"Contrast"` na konci `strtab`.
  - **Editor (`ctView`):** Horní nadpis `"Contrast"` (`STY_LABEL_TOP`), velké číslo `0..100` přes `T_CT` (`ct_render` převádí 16 HW kroků `0..15` přes tabulku `ctPctTab`: `0, 7, 13, 20, 27, 33, 40, 47, 53, 60, 67, 73, 80, 87, 93, 100`, takže výchozí HW `8` zobrazuje **`53 %`**), dole `"%"` (`pctStr`, `STY_TPL_BOTTOM`). `UP`/`DOWN` mění kontrast o 1 HW krok a ihned zapisují do `LCD32BPWR` přes `CONTRAST_SET` (živý náhled). `MIDDLE` (`ct_ok`) uloží do `RAM["CONTRAST"]`, `CT_SAVED` a EEPROM `EE_CONTRAST` (`0x1E4`), `ct_exit` vrátí uloženou hodnotu.
  - **Persistence přes restart i probuzení ze spánku:** `boot_contrast` (volaný z `load_hook`) načte `ctRec` (výchozí `0xFF` = zachovat tovární/kalibrovaný kontrast), nastaví `CT_READY = 0x5A` a při `CT_SAVED <= 15` hodnotu aplikuje. Hook `SITE["BL_CONTRAST"]` (nahrazuje `bl CONTRAST_APPLY` na konci `CONTRAST_LOAD`) navíc zajistí, že ani po probuzení ze spánku (`0x253F6`) nedojde k přepsání uživatelského kontrastu zpět na tovární.
- **Dotčená místa (`port_1_14_2.py`):**
  - `FUNC`: `CONTRAST_SET`, `CONTRAST_APPLY`
  - `RAM`: `CONTRAST` (`0x2000398D`)
  - `IDS`: `FLD_CONTRAST` (`0x83`), `EE_CONTRAST` (`0x1E4`)
  - `SITE`: `DISP_VIEW`, `STR_LIT`, `STR_BOUND`, `BL_CONTRAST`

---

### 3.9 Doba podsvícení displeje (`Settings → Display → Duration`) a 60s režim
- **Účel:** Nastavení krátké doby podsvícení pro hlavní obrazovku a zamčené klávesy (`1, 2, 3, 5, 10` s; tovární výchozí `5 s`) a jednotný **60s** režim delšího podsvícení všude jinde (Tools, Kompas, Alti, Baro, Dive, Settings menu).
- **Jak funguje:**
  - **Hook `BL_LIGHT_DUR` (`0x269DE`):** nahrazuje `bl LIGHT_RELOAD` uvnitř `LIGHT_SET_TIMEOUT` (`0x269D8`) funkcí `light_dur_hook`:
    - Pokud jsou klávesy zamčené (`RAM["KEYLOCK"] != 0`) **nebo** jsme na hlavní obrazovce (`RAM["VIEW_SP"] == 0` a `RAM["MODE_INDEX"] == 0`), nastaví `RAM["LIGHT_TIMEOUT"] = LDUR` (`1, 2, 3, 5, 10 s`).
    - Všude jinde (jakékoliv menu, Tools, Kompas, Alti, Baro, Dive) nastaví **`60 s`** (místo původních `120 s` / `5 s`).
  - **Položka menu a editor (`ldView`):** V `disp_items` přidána 5. položka hned pod `Brightness`: `{HND_OPEN, STR_DURATION (327), ldView}` (`disp_count = DISP_N + 3`, `STR_BOUND + 3`). Editor ukazuje `"Duration"` nahoře, velkými číslicemi hodnotu z `ldTab` (`1, 2, 3, 5, 10`) přes `T_LD` (`ld_render`) a dole `"sec"`. `MIDDLE` (`ld_ok`) uloží do `LDUR`, aktualizuje `RAM["LIGHT_TIMEOUT"]` a zapíše `ldRec` do EEPROM `EE_LIGHT_DUR` (`0x1E6`). Po restartu načítá `boot_light_dur` z `load_hook`.
- **Dotčená místa (`port_1_14_2.py`):**
  - `FUNC`: `LIGHT_RELOAD` (`0x269C6`)
  - `RAM`: `LIGHT_TIMEOUT` (`0x2000040B`), `KEYLOCK` (`0x20003A31`), `VIEW_SP` (`0x2000040D`)
  - `IDS`: `EE_LIGHT_DUR` (`0x1E6`)
  - `SITE`: `DISP_VIEW`, `STR_LIT`, `STR_BOUND`, `BL_LIGHT_DUR` (`0x269DE`)

---

### 3.10 Vypínání podsvícení tlačítkem Light (toggle jen na krátký stisk, včetně Tools)
- **Účel:** Krátký stisk tlačítka `Light` podsvícení zapne (když nesvítí) nebo okamžitě vypne (když už svítí) kdekoliv v systému včetně menu `Tools` a `60 s` režimů. Dlouhý stisk `Light` (zamykání/odemykání kláves `0x64`) podsvícení nerozsvěcí.
- **Jak funguje:**
  - `SITE["ROOT_LIGHT_KEY"]` (`0x459AC`, `appRootView` child 0) se přepíše z `0x60` (stisk) na **`0x61`** (**krátké uvolnění**), takže držení tlačítka pro zamknutí/odemknutí (`0x64`) už nespouští podsvícení.
  - `SITE["TOOL_LIGHT_KEY"]` (`0x42648`, duplicitní záznam v `appToolMenuView`) se přepíše z `0x60` na `0xFF`, aby se `LIGHT_TRIGGER` v `Tools` nespouštěl dvakrát po sobě (zapnutí + okamžité vypnutí).
  - Hook `SITE["BL_LIGHT_BTN"]` (`0x2A666` v `LIGHT_TRIGGER`) přesměruje volání `LIGHT_ON_TMR` na `light_btn_hook`: pokud `RAM["LIGHT_CNT"] != 0`, vynuluje odpočet, zastaví 1s časovač přes `TIMER_STOP(LIGHT_TICK_CB)` a zavolá `LIGHT_OFF`; jinak zavolá `LIGHT_ON_TMR`.
- **Dotčená místa (`port_1_14_2.py`):**
  - `FUNC`: `LIGHT_ON_TMR` (`0x269E4`), `TIMER_STOP` (`0x21C30`), `LIGHT_OFF` (`0x2C8CC`)
  - `DATA`: `LIGHT_TICK_CB` (`0x269AB`)
  - `RAM`: `LIGHT_CNT` (`0x20003A71`)
  - `SITE`: `BL_LIGHT_BTN` (`0x2A666`), `ROOT_LIGHT_KEY` (`0x459AC`), `TOOL_LIGHT_KEY` (`0x42648`)

---

### 3.11 Dlouhý stisk `DOWN` na hlavní obrazovce → `Light color` (s animací kolem korunky)
- **Účel:** Podržením tlačítka `DOWN` na hlavní obrazovce `TIME` se spustí stejná kruhová animace kolem lunety/korunky jako při držení tlačítka `MIDDLE` a po dokončení dlouhého stisku hodinky rovnou otevřou nastavení barvy podsvícení (`Light color`). Krátké stisky `DOWN` (`0x49`) dál normálně cyklí spodní řádek.
- **Jak funguje:**
  - V handleru `cave:` (`SITE["REC1"]` na `appModeView`) při `MODE_INDEX == 0` (`TIME`):
    - **`0x48` (`DOWN` press-down):** nastaví `DOWN_HOLD = 1` a zavolá `CROWN_START` (`0x2CB94`), čímž spustí nativní kruhovou animaci kolem lunety.
    - **`0x49` (`DOWN` krátké uvolnění) / `0x04` (odchod):** vynuluje `DOWN_HOLD`, zastaví animaci přes `CROWN_STOP` (`0x2CBC4`) a předá událost dál do `MODE_FWD` (cyklení spodní lišty funguje beze změny).
    - **`0x4C` (`DOWN` long-press):** nastaví `DOWN_HOLD = 2`, zastaví animaci přes `CROWN_STOP` a otevře obalový pohled `lcShortView` (klon `appLightColorSettingView` s wrapperem `lc_wrap` kolem `OPT_EDIT` `0x26B34`). `lc_wrap` ignoruje `0x4D` (auto-repeat `DOWN`) dokud uživatel tlačítko nepustí a nezačne mačkat znovu, takže se barvy po otevření samy necyklí. `MIDDLE` / `BACK` vrátí zpět na hlavní obrazovku.
  - **Hooky `BL_CROWN_CHK1` (`0x2CB56`) a `BL_CROWN_CHK2` (`0x2CB96`):** nahrazují kontrolu drženého tlačítka `CROWN_CHK` (`0x2CAF4`) v `crown_chk_hook`. Pokud `DOWN_HOLD == 1`, vyžaduje držení `DOWN` (`bit 2 = 4`), jinak původní `NEXT` (`bit 1 = 2`).
- **Dotčená místa (`port_1_14_2.py`):**
  - `FUNC`: `OPEN_VIEW` (`0x26462`), `CROWN_START` (`0x2CB94`), `CROWN_STOP` (`0x2CBC4`), `CROWN_CHK` (`0x2CAF4`), `BTN_RAW1` (`0x2D374`), `BTN_RAW2` (`0x2D3BE`), `OPT_EDIT` (`0x26B34`)
  - `DATA`: `VIEW_LIGHT_COLOR` (`0x517B8`), `DATA_LIGHT_COLOR` (`0x542FC`)
  - `SITE`: `REC1`, `BL_CROWN_CHK1` (`0x2CB56`), `BL_CROWN_CHK2` (`0x2CB96`)

---

### 3.12 Sekundové ručičky po obvodu ciferníku (`Settings → General → Time-date → Seconds ring`)
- **Účel:** Nastavení chování sekundového prstence po obvodu hlavní obrazovky s 6 volbami: **`Default`** (tovární ~2 min), **`Off`** (nikdy se nezobrazí), **`Always`** (stále zapnutý), **`3 s`**, **`5 s`**, **`10 s`**.
- **Spotřeba v režimu `Always`:** `RING_START_1S` pouze registruje `NOTIFY(0x17)` na existující 1s RTC přerušení (`0x21C24`). Nepoužívá žádnou vysokorychlostní periferii ani hodiny – mezi 1s RTC přerušeními CPU normálně spí v low-power `WFI` (stejně jako při zobrazení digitálních sekund ve spodním řádku).
- **Jak funguje:**
  - **Položka menu:** V `td_items` přidána 5. položka `{HND_OPEN, STR_SECRING (328), srView}` (`td_count = TD_N + 2`). Editor `srView` má stejný vzhled jako `Duration`: nahoře `"Seconds ring"`, uprostřed hodnota, dole jednotka. Panel `srPanel` = `srTitle, srSel, srUnit`. Střední pásmo kreslí **select panel** `srSel` = `{3, name, {srValue,0, srNum,1}, 2, SR_SELI, SR_KIND}` (formát továrního select panelu je `{3, name, seznam {panel, hodnota}, počet, proměnná indexu, proměnná hodnoty}`), takže se vykreslí vždy jen jeden z panelů: `srValue` (`STY_TPL_MID`, text `Default / Off / Always`) nebo `srNum` (`STY_TPL_BIG_MID`, velké číslice `3 / 5 / 10`). `sr_kind` po každé změně nastaví `SR_KIND` a zavolá `PANEL_SET(srSel, 1)` (`0x30D80`; druhý argument je příznak „vyber podle hodnoty a překresli“, ne hodnota). Dřívější verze kreslila oba panely do stejného pásma a na reálných hodinkách prázdný textový panel číslice smazal (číslice se při listování nezobrazovaly). `srUnit` (`FLD_MINUTE`, `STY_TPL_BOTTOM`) kreslí `"sec"` jen u číselných voleb; `sr_up`/`sr_down` volají navíc `NOTIFY(FLD_MINUTE)`. Ukládá do EEPROM `EE_SECRING` (`0x1E8`).
  - **Hooky `BL_RING_START1..3` (`0x2C466`, `0x2C496`, `0x2C4C4`):** nahrazují `bl RING_START_1S` funkcí `ring_start_hook` – v režimu `Off` nastaví `RING_HIDDEN = 1` a 1s časovač nespustí; v režimech `3 s / 5 s / 10 s` přednabije `RING_SEC`.
  - **Hook `BL_RING_TICK` (`0x2C3FE`):** nahrazuje `bl NOTIFY(0x17)` uvnitř 1s callbacku funkcí `ring_tick_hook` – v `Always` drží tovární minutový čítač `RING_MIN_CNT` na `2` (nikdy nevyprší); v `3 s / 5 s / 10 s` odpočítává `RING_SEC` a při `0` zastaví 1s časovač, nastaví `RING_HIDDEN = 1` a zavolá `NOTIFY(0x16)`.
- **Dotčená místa (`port_1_14_2.py`):**
  - `FUNC`: `RING_START_1S` (`0x2C406`), `RING_STOP_1S` (`0x2C41C`), `PANEL_SET` (`0x30D80`)
  - `DATA`: `STY_TPL_MID` (`0x53B94`), `STY_TPL_BIG_MID`, `STY_TPL_BOTTOM`
  - `RAM`: `RING_MIN_CNT` (`0x200039D4`), `RING_HIDDEN` (`0x200039D6`)
  - `IDS`: `EE_SECRING` (`0x1E8`)
  - `SITE`: `TD_VIEW`, `STR_LIT`, `STR_BOUND`, `BL_RING_TICK` (`0x2C3FE`), `BL_RING_START1..3` (`0x2C466`, `0x2C496`, `0x2C4C4`)

---

### 3.13 Podržení `DOWN + BACK` na hlavní obrazovce → `Update` (OTA)
- **Účel:** Podržením obou spodních tlačítek (`DOWN` a `BACK`) na hlavní obrazovce `TIME` se spustí stejná kruhová animace kolem lunety jako při držení `MIDDLE` a po dokončení kruhu se rovnou otevře `Update` (`appBtOtaConnectView`, obrazovka „Connect App“), tedy jediná cesta pro OTA flashování. Funguje i při vypnutém Bluetooth / `Sync App`.
- **Proč je to potřeba (tovární chování, ne chyba patchů):** Firmware má dvě menu `General`. Funkce `0x2CB3E` volá `IS_APP_ON` (`0x1DAFC`: `0x2000391F != 0` nebo `0x2000391B == 2`, tj. zapnuté Bluetooth / `Sync App`) a podle toho otevře buď `appGeneralSettingsMenuWithAppView` (položky `0x42AA8`: `About`, **`Update`**, `Time-date`, …, `Sync App`, `Reset settings`), nebo `appGeneralSettingsMenuView` (položky `0x42F60`: **bez `Update`**). Po odpovědi `No` na `Sync App` v průvodci prvního spuštění je proto `Update` v menu skryté i v originálním firmwaru. Corium tato místa nemění (ověřeno bajt po bajtu proti 1.14.2: `0x1DAFC`, `0x2CB3E`, literály `0x2CD04/0x2CD08`, obě tabulky položek, oba view i `appBtOtaConnectView`); po zapnutí Bluetooth se `Update` v `General` zobrazí. Samotné view `Update` si při vstupu (`key 0x05` → `0x26D66`) Bluetooth zapne (`0x223E6(1)`) a při odchodu `BACK` (`0x59` / `0x5C`) ho zase vypne, takže ho lze bezpečně otevřít i přímo.
- **Jak funguje:**
  - **Klávesové události při kombinaci:** když je držené druhé tlačítko, skener tlačítek pošle jen `press` (`0x48` / `0x58`), `hold start` (`+2`) a několik `hold` událostí (`+3`) posledního stisknutého tlačítka, ale **nikdy dlouhý stisk (`+4`)**. Dokončení proto neřídí klávesová událost, ale postup kruhové animace.
  - V handleru `cave:` (`SITE["REC1"]`, jen při `MODE_INDEX == 0`):
    - **`0x48` (`DOWN` press):** přečte skutečně držená tlačítka (`held_mask` = `BTN_RAW1`/`BTN_RAW2`). Pokud je už držený i `BACK` (maska `4 + 16 = 20`), nastaví `DOWN_HOLD = 3`, jinak `1` (původní zkratka `Light color`). Vynuluje `CROWN_PROG` a spustí animaci `CROWN_START`.
    - **`0x58` (`BACK` press):** pokud `DOWN_HOLD == 1` a drží se přesně `DOWN + BACK`, přepne na `DOWN_HOLD = 3` a vynuluje `CROWN_PROG` (kruh se kreslí od začátku, je potřeba plné podržení obou tlačítek). Událost se předá dál beze změny.
    - **`0x49` / `0x04`:** zastaví animaci i ve stavu `3` (dříve jen `1`).
    - **Od zkratky svítilny (3.37):** samotný `BACK` už při stisku spouští animaci (`DOWN_HOLD = 4`). Když se pak přidá `DOWN` (maska `20`), `0x48` jen přepne stav na `3` a vynuluje `CROWN_PROG` (animace už běží, `CROWN_START` se nevolá podruhé). `crown_chk_hook` ve stavu `4` přijme masku `BACK` i `DOWN + BACK`, takže tik animaci mezi stiskem `DOWN` a jeho zpracováním nezastaví.
  - **`crown_chk_hook`** (hooky `BL_CROWN_CHK1/2`, volaný z každého tiku animace `0x2CB54`, který běží v thread módu z dispečera softwarových časovačů, ne v přerušení): při `DOWN_HOLD == 3` vyžaduje masku přesně `DOWN + BACK`. Při puštění kteréhokoli tlačítka vrátí `0` (tik animaci zastaví, nic se neotevře). Jakmile `CROWN_PROG >= 110` (plný kruh, stejný okamžik, kdy tovární dlouhý stisk `NEXT` / `DOWN` posílá `+4`), nastaví `DOWN_HOLD = 0`, zavolá `OPEN_VIEW(VIEW_OTA)` a vrátí `0`, aby tik animaci ukončil.
- **Kde to nic nemění:** v menu, v `Tools`, v `ALTI/BARO/COMP/DIVE` a při zamčených klávesách (`appModeView` dostává události jen na ciferníku, `cave:` navíc kontroluje `MODE_INDEX == 0`). Krátký `DOWN` dál cyklí spodní řádek, samotný dlouhý `DOWN` dál otevírá `Light color`, držení `NEXT` dál otevírá `Settings`.
- **Ověřeno v emulátoru:** `DOWN` → `+BACK` i `BACK` → `+DOWN` otevře `Update` po ~1,5 s; dřívější puštění (0,8 s) nic neotevře; po otevření nezavře `Update` ani puštění `DOWN` jako prvního, ani `BACK` jako prvního; `BACK` odejde zpět na ciferník a Bluetooth se vrátí do vypnutého stavu; v `Settings`, `Tools`, `ALTI` a při zamčených klávesách se nic neotevře.
- **Dotčená místa (`port_1_14_2.py`):**
  - `FUNC`: `OPEN_VIEW`, `CROWN_START`, `BTN_RAW1`, `BTN_RAW2` (sdílené s 3.11)
  - `DATA`: `VIEW_OTA` (`0x51C2C`, `appBtOtaConnectView`, hledá se podle jména)
  - `RAM`: `CROWN_PROG` (`0x200039DC`, postup animace, +11 za tik)
  - `SITE`: `REC1`, `BL_CROWN_CHK1` (`0x2CB56`), `BL_CROWN_CHK2` (`0x2CB96`) (sdílené s 3.11)
- **Kontrola při portování:** ověřit, že `IS_APP_ON`/výběr `General` menu zůstal stejný a že `appBtOtaConnectView` při vstupu sám zapíná Bluetooth (jinak by přímé otevření nefungovalo při vypnutém `Sync App`). Hodnotu `COMBO_DONE = 110` ověřit změřením `CROWN_PROG` v okamžiku továrního dlouhého stisku.

---

### 3.14 Cyklické listování v nových editorech
- **Účel:** Ve všech editorech přidaných Coriem jde hodnota přes konec dokola, stejně jako ve většině továrních editorů: `UP` na maximu skočí na minimum a `DOWN` na minimu skočí na maximum (platí i pro auto-repeat při držení).
- **Rozsahy:**
  - `Calibration` (`cal_up`/`cal_down`): `+2.00 ↔ -2.00` s/den (`EDIT` `+40 ↔ -40`)
  - `Brightness` (`br_up`/`br_down`): `100 % ↔ 0 %` (krok 5)
  - `Contrast` (`ct_up`/`ct_down`): `100 % ↔ 0 %` (`CT_EDIT` `15 ↔ 0`)
  - `Duration` (`ld_up`/`ld_down`): `10 s ↔ 1 s` (`LD_EDIT` `4 ↔ 0`)
  - `Seconds ring` (`sr_up`/`sr_down`): `10 s ↔ Default` (`SR_EDIT` `5 ↔ 0`)
- **Jak funguje:** jen úprava aritmetiky v handlerech `*_up` / `*_down` v `corium.s`, žádné nové kotvy ve firmwaru. Živý náhled (`Brightness`, `Contrast`) dostane po přetečení rovnou novou hodnotu.
- **Ověřeno v emulátoru:** všech 5 editorů v obou směrech.

---

### 3.15 Sekundy na spodní liště svítí trvale
- **Účel:** Tovární pohled sekund na spodní liště (`appClockSecondsView`, index 0 v `lowerList`) po ~2 minutách bez stisku tlačítka sekundy zhasne a nechá jen datum. Corium je nechá svítit pořád.
- **Jak funguje:**
  - Pohled při vstupu nastaví minutový čítač (`0x20003941`) na `2`, spustí 1s RTC časovač překreslení a zaregistruje minutový callback. Callback (`0x4166C`) při čítači `0` zastaví 1s časovač, nastaví příznak vypršení a přepne spodní pásmo na prázdný panel; jinak čítač sníží.
  - `SITE["SECV_EXPIRE"]` (`0x41674`, `bne` na větev „čítač > 0“) se přepíše na nepodmíněný skok `b` přímo na `movs r0,#1; pop` za snížením čítače (`0xD10A` → `0xE00C`). Callback tedy nikdy nevyprší ani nemění čítač, 1s časovač běží dál. `build_corium.py` cíl skoku dopočítá z původní instrukce a ověří okolní kód.
- **Spotřeba (proč to nezatíží CPU):** Jádro se po každé práci uspí v hlavní smyčce (`0x446DC` → `0x24914`): pokud čítač požadavků na rychlé hodiny (`0x20003AB4`) je `0`, přepne `SYSCLK` na `OSC1` (32 768 Hz), vypne `IOSC` a provede `WFI`. Rychlé hodiny (`IOSC`) si žádají jen EEPROM/I2C, UART/BLE, PWM podsvícení a přerušení portu tlačítek (`0x27B2A`, `0x1E7AC`, `0x20E34` callers). 1s překreslení sekund (RTC přerušení → 1s seznam → LCD) žádnou z těchto cest nevolá, takže probíhá na 32 kHz stejně jako tovární první 2 minuty nebo `Seconds ring = Always`. V emulátoru nejde přepnutí na `OSC1` změřit (požadavek na rychlé hodiny tam drží emulovaný UART/BLE), ověřeno je to statickou analýzou.
- **Ověřeno v emulátoru:** čítač nastaven na `0`, přechod minuty `12:00 → 12:01`, příznak vypršení zůstal `0` a sekundy se dál překreslují.
- **Dotčená místa (`port_1_14_2.py`):** `SITE`: `SECV_EXPIRE`

---

### 3.16 `Raise to wake`: volba `On` (vždy aktivní)
- **Účel:** Tovární `Settings → Display → Raise to wake` má jen `Off` a `Custom` (aktivní jen v časovém okně start–konec). Corium přidává `On` = aktivní vždy.
- **Jak funguje:**
  - **Hodnota:** `RAM["RTW_EN"]` (`0x200038ED`) je tovární `0 = Off`, `1 = Custom`; Corium používá `2 = On`. Ukládá se továrním perzistentním záznamem bez validátoru (`{1, RTW_EN, 0, EE 0x195}`), takže `2` přežije restart. Po načtení tovární kód při nenulové hodnotě zapne gesto v IMU (`RTW_APPLY` testuje `!= 0`).
  - **Seznam voleb:** `appRaiseToWakeOptionPanel` (`SITE["RTW_OPT_PANEL"]`, pole `FLD_RTW = 0x8C`) má data `{0x207, seznam}` = řetězcový seznam se 2 položkami (`u16` ID `Off`, `Custom`). Data se přesměrují na `rtwData` = `{0x307, rtwList}` + zbytek původního deskriptoru (`gen/rtw_tail.bin`); `rtwList` = `Off, Custom, On` (existující řetězce `STR_OFF`, `STR_CUSTOM`, `STR_ON`).
  - **Klávesy:** V tabulce kláves `appRaiseToWakeMenuView` (`SITE["RTW_KEYS"]`, 9× `{fn, code}`) se přepíšou handlery: `0x40/0x45` → `rtw_up`, `0x48/0x4D` → `rtw_down` (cyklicky `0..2`, `NOTIFY(FLD_RTW)` + `BLINK_HOLD`), `0x51` → `rtw_next`.
  - **`rtw_next`:** u `Custom` skočí do továrního handleru `RTW_NEXT` (otevře nastavení začátku a konce okna). U `Off` / `On` při změně proti hodnotě ze vstupu (`RTW_OLD`) pípne, uloží (`RTW_SAVE`) a aplikuje IMU (`RTW_APPLY`); pak nastaví `RTW_DONE = 1` (exit handler pak hodnotu neobnoví) a vrátí se. `BACK` dál ruší úpravu tovární cestou.
  - **Aktivita:** tovární obsluha události zvednutí volá `RTW_ACTIVE` (`0x2B684`, vrací `1` jen uvnitř okna). `SITE["BL_RTW_ACTIVE"]` přesměruje to `bl` na `rtw_active_hook`: při `RTW_EN == 2` vrátí `1`, jinak skočí do původní funkce.
  - Pozn.: synchronizace s aplikací přenáší `RTW_EN` jako bajt; aplikace hodnotu `2` nezná.
- **Ověřeno v emulátoru:** `Off → Custom → On → Off` i opačně, uložení `On` a znovuotevření ukazuje `On`, `Custom` + `NEXT` otevře `Start time`, `BACK` vrátí původní hodnotu.
- **Dotčená místa (`port_1_14_2.py`):**
  - `FUNC`: `RTW_ACTIVE`, `RTW_NEXT`, `RTW_APPLY`, `RTW_SAVE`
  - `RAM`: `RTW_EN`, `RTW_OLD`, `RTW_DONE`
  - `IDS`: `FLD_RTW`, `STR_ON`, `STR_OFF`, `STR_CUSTOM`
  - `SITE`: `RTW_OPT_PANEL`, `RTW_KEYS`, `BL_RTW_ACTIVE`

---

### 3.17 Spodní lišta: jen datum nahoře, dole nic
- **Účel:** Nová varianta spodní lišty (cyklus `DOWN`): nahoře datum, spodní řádek prázdný.
- **Jak funguje:** `dateOnlyView` = `{name, children, 2}` s dětmi `PNL_DATE_TOP` a `PNL_SEC_EMPTY` (tovární `appClockSecEmptyPanel`, prázdné spodní pásmo, stejné jako u vypršených sekund). Je zařazen do `lowerList` za `battView` (index 8); počty v `LOWER_PANEL+4` a `LOWER_N_IMMS` se zvětší o 2 (viz 3.5). Predikát skrývání (`0x2D6F2`) skrývá jen indexy 1 a 3, nové indexy se zobrazují vždy.
- **Ověřeno v emulátoru:** cyklus `0 → … → 7 (baterie) → 8 (jen datum) → 0`, spodní pásmo se při přepnutí vyčistí.
- **Dotčená místa (`port_1_14_2.py`):** `DATA`: `PNL_DATE_TOP`, `PNL_SEC_EMPTY`; `SITE`: `LOWER_PANEL`, `LOWER_LITS`, `LOWER_N_IMMS`

---

### 3.18 Obecný editor voleb (`Alerts`, `App light`, `Sleep`)
- **Účel:** Jedna sada handlerů pro tři nové editory, aby každý další editor stál jen jeden řádek deskriptoru.
- **Jak funguje:** `geDesc` = 11 × `{proměnná, persRec, max index, tabulka, druh}` (druh `0` = tabulka C-stringů, `1` = `u16` sekundy, `2` = index `0` slovo `Off`, ostatní `u16` sekundy). Vstupní handler každého view (`ge_enter_al / _ap / _cs / …`) uloží `GE_ID`; `ge_up` / `ge_down` cyklí `GE_EDIT` `0..max`, `ge_ok` při změně uloží (`PERS_SAVE`), pípne a vrátí se, `BACK` ruší. `ge_render` (`T_GE`) vykreslí slovo nebo číslo. View se generují makrem `GE_VIEW` (rám, šipky, 9 kláves jako `Duration`). `boot_ge` (z `load_hook`) načte všech 11 hodnot z EEPROM a nesmyslné nahradí výchozími (a vynuluje `GE_KIND`, `GE_SELI`, `FL_ON`, `ABS_ON`, `ALK_CNT`). Sekundové volby: `secTab7 = 10, 30, 60, 120, 180, 240, 360`.
  - **Druh `2`** (`Auto-lock`): střední pásmo kreslí select panel `geSel2 = {3, name, {geWord,0, geNum,1}, 2, GE_SELI, GE_KIND}` jako u `Seconds ring`, takže `Off` je textem (`STY_TPL_MID`) a čísla velkými číslicemi (`STY_TPL_BIG_MID`). `ge_kind_sync` (z `ge_enter` a `ge_show`) nastaví `GE_KIND` podle indexu a zavolá `PANEL_SET(geSel2, 1)`. Spodní `geUnit2` (`T_GE` argument `2`) kreslí `"sec"` jen u čísel, `ge_show` proto volá i `NOTIFY(FLD_MINUTE)`.
  - **Pozor:** `PRINT_NUM(value, minDigits, max)` vypíše místo čísla pomlčky, když je hodnota větší než `max`. Renderery proto posílají `max = 0xFF`, jen `abs_render` `0xFFFF`.
- **Dotčená místa:** jen code cave (`IDS`: `EE_ALERTS`, `EE_APPL`, `EE_CSLEEP`).

---

### 3.19 `Settings → Tones → Alerts` (menu: `Storm alarm` / `Reference` / `Step target`, každý On / Off)
- **Účel:** Vypínat zvuky upozornění jednotlivě: storm alarm, připomínka reference barometru (`set reference?`), dosažení cíle kroků. **Budík a konec odpočtu (`Countdown`) hrají vždy.**
- **Od verze 1.2.0:** `Alerts` je podmenu `almView` (záznam `{almItems, almCount{3, ALM_CUR}, almTitle}` na `view − 12`, potomci z `menu_children.bin`). Položky `{HND_OPEN, STR_STORM, alView}`, `{HND_OPEN, STR_REFERENCE, rfView}`, `{HND_OPEN, STR_STEPTARGET, stView}` otevírají obecné editory `On / Off` (`GE_ID` `0`, `6`, `7`). `alert_play_hook` podle indexu alertu čte `ALERTS` (1 storm), `ALREF` (2 reference) nebo `ALSTEP` (3 kroky); index `0` (budík) se nikdy neztlumí. Starší hodnota `ALERTS = 1` z 1.1.0 nově vypne jen storm alarm.
- **Ověřeno v emulátoru (1.2.0):** menu `Storm alarm / Reference / Step target`, editor `Step target` `On → Off` uložil `ALSTEP = 1`, ostatní beze změny. Kód hooku zkontrolován disassemblerem.
- **Jak funguje:** Upozornění jdou přes správce alertů `ALERT_START` (`0x34A7E` → `0x349B6`), tabulka `0x442DC` (16 B na alert: `+8` vzor, `+12` opakování). Indexy: `0` budík (`"002244"` ×255, volá `0x2D2EC`), `1` storm alarm (`0x2A168`), `2` připomínka reference (`0x30936`), `3` cíl kroků (`0x36102`). `SITE["BL_ALERT_PLAY"]` (`0x349EE`, `bl SND_PLAY` s `r5` = index) míří na `alert_play_hook`: při `ALERTS = 1` a indexu `1..3` přehrávač nezavolá, jinak skočí do `SND_PLAY` (`0x2B5B8`). Obrazovka upozornění (např. `appStormAlarmView`) se zobrazí dál, jen bez zvuku. Konec odpočtu je přímé `BEEP` druhu 2 (`0x305FA`, `"331166"` ×4) mimo správce alertů, proto se ho volba netýká. Ostatní přímé zvuky druhu 2 (`0x31A0E`, `0x31A3A`, `0x470F4`, `0x47102`, `0x4E896`) zůstávají beze změny.
- **Menu:** `tones_items` = tovární položky + `{HND_OPEN, STR_ALERTS, almView}`, `TONES_VIEW - 12/-8` přesměrováno.
- **Ověřeno v emulátoru:** menu `Button tones / Tone guides / Alerts`, přepnutí `On → Off`, uložení a načtení po restartu. Samotné přehrání alertu v emulátoru vyvolat nejde (ověřeno staticky).
- **Dotčená místa (`port_1_14_2.py`):** `FUNC`: `SND_PLAY`; `SITE`: `TONES_VIEW`, `BL_ALERT_PLAY`; `IDS`: `EE_ALERTS`, `EE_ALREF`, `EE_ALSTEP`, `STR_STORM`, `STR_REFERENCE`, `STR_STEPTARGET`

---

### 3.20 `Settings → Display → App light` a podsvícení delší než 255 s
- **Účel:** Doba podsvícení mimo ciferník (menu, `ALTI`, `BARO`, `DIVE`, `Tools`): `10, 30, 60, 120, 180, 240, 360 s` (výchozí `60 s`). V kompasu platí vždy doba z `Compass → Sleep` (3.21). Na ciferníku a při zamčených klávesách dál platí `Duration`.
- **Jak funguje:** `light_dur_hook` (`BL_LIGHT_DUR`) při každém nastavení timeoutu vybere zdroj: zamčeno nebo ciferník (`VIEW_SP == 0` a `MODE_INDEX == 0`) → `LDUR`; `VIEW_SP != 0` → `APPL`; `MODE_INDEX == 3` → `CSLP`; jinak `APPL`. Čítač `LIGHT_CNT` je `u8`, proto se hodnota nad 255 s uloží poloviční a nastaví se `LHALF = 1`. Literál registrace 1s časovače podsvícení (`SITE["LIGHT_TICK_LIT"]` `0x26A1C` v `LIGHT_ON_TMR`) ukazuje místo `LIGHT_TICK_CB` na `light_tick`, který při `LHALF` každý druhý tik vynechá (vrací `1` = časovač běží dál) a jinak skočí do továrního callbacku. `light_btn_hook` zastavuje časovač `light_tick`.
- **Klávesy prodlužují podsvícení i v menu (oprava 1.2.2):** filtr kláves (`0x35550+`) po každé klávese volá `LIGHT_RELOAD` (`LIGHT_CNT = LIGHT_TIMEOUT`, jen když svítí), ale jen když `LIGHT_IS_LONG` (`0x2A69C`, požadovaný režim `0x200003EC == 120`, tedy menu) vrací `0`. V menu tak tovární firmware svítí pevně 120 s od rozsvícení bez ohledu na klávesy; s kratším `App light` podsvícení zhaslo uprostřed procházení. `SITE["BL_KEY_LIGHT"]` (`0x3560C`, `bl LIGHT_IS_LONG`) → `movs r0,#0; nop`, takže klávesa odpočet obnoví všude.
- **Ověřeno v emulátoru:** `App light = 10 s`, klávesa každé 3 s po dobu 24 s → podsvícení svítí (`LIGHT_CNT` se vrací na `10`), po 10 s bez klávesy zhasne. `App light = 360 s` → `LIGHT_TIMEOUT 180`, `LHALF 1`, odpočet o 2 za ~4 s; ciferník `5 s`; `ALTI/BARO/DIVE` `360 s`; kompas `180 s` plnou rychlostí.
- **Dotčená místa (`port_1_14_2.py`):** `FUNC`: `LIGHT_IS_LONG`; `DATA`: `LIGHT_TICK_CB`; `SITE`: `LIGHT_TICK_LIT`, `BL_LIGHT_DUR`, `BL_KEY_LIGHT`, `DISP_VIEW`; `IDS`: `EE_APPL`

---

### 3.21 `Settings → Compass → Sleep`
- **Účel:** Doba nečinnosti, po které se kompas uspí: `10, 30, 60, 120, 180, 240, 360 s`. Tovární hodnota je **180 s (3 min)**, ne 2 min.
- **Jak funguje:** 2Hz callback kompasu (`0x28114`) zvyšuje `CS_CTR` (`0x20003658`) a při `360` tiků kompas zastaví (stav `3`). Obě konstanty `movs rX,#180; lsls rX,#1` (`SITE["CS_LIM1"]` `0x28132` pro `r1`, `SITE["CS_LIM2"]` `0x28146` pro `r2`) jsou nahrazeny `bl cs_lim_r1 / cs_lim_r2` (vrátí `2 × sekundy` v daném registru, ostatní registry zachová). Predikát `COMPASS_ACTIVE` (`0x282B8`, `ctr < 361`) má tělo přepsané na `ldr r3,[pc,#0]; bx r3; .word cs_active|1`. Krátký limit 10 tiků pro stav `1` (`0x2812E`) zůstává.
- **Ověřeno v emulátoru:** `Sleep = 60 s` → kompas se uspal přesně při 120 ticích (čítač nastaven na 100, uspání po 20 dalších ticích).
- **Dotčená místa (`port_1_14_2.py`):** `FUNC`: `COMPASS_ACTIVE`; `RAM`: `CS_RUN`, `CS_CTR`; `SITE`: `CMP_VIEW`, `CS_LIM1`, `CS_LIM2`; `IDS`: `EE_CSLEEP`

---

### 3.22 Rozsah výškoměru, hloubkoměru a teploměru
- **Výškoměr – odemčeno:**
  - Výška z tlaku (`0x2F394`): `P = ref − x` (0,1 hPa), úsek `(P − 2500) / 500`, `alt = base − (slope·P + 50) / 100` z tabulky 16 × `{u8 slope, u8, u16 base}` (`0x445DC`). Platný rozsah byl `250,0..1079,9 hPa` (literál `8300`), tj. **nejníž −540 m**. Navíc formáty čísla na displeji ořezávaly pod **−500 m** na pomlčky: 4 formáty v metrech (`s16 min −500 / max 10363`, `SITE["ALT_DISP_MIN"]`) a 4 ve stopách (`s32 min −1640 / max 33988`, `SITE["ALT_DISP_MIN_FT"]`, formátovač `0x41D24`; metrový `0x42348`).
  - Corium: tabulka rozšířena na 36 úseků do `2050 hPa` (`gen/alt_tab.bin`, úseky 16..35 dopočítané ze standardní atmosféry `44330,8·(1 − (p/1013,25)^0,190263)`, chyba < 5 m, `u16 base` se zalamuje stejně jako u výpočtu v `s16`), literál `ALT_RANGE_LIT` `8300 → 18000`, omezení úseku `cmp #16 → #36` a `movs #15 → #35` (`ALT_IDX_CMP/MAX`), ukazatel tabulky `ALT_TAB_LIT`. Spodní mez zobrazení `−9999 m` / `−32767 ft`.
  - **Proč jen do 2050 hPa:** firmware čte tlak z LPS27HHW jako 24bitové číslo se znaménkem v `hPa × 4096`, takže víc než ~2048 hPa slovo neunese (emulátor nad touto hodnotou vrací 0). To je hardwarový formát, ne softwarový limit. Horní mez (10 363 m, ~250 hPa) už odpovídá dolní mezi senzoru (260 hPa).
  - **Ověřeno v emulátoru (barometr nastavován za běhu):** `1076 hPa` → dříve pomlčky, nyní `−509 m`; `1250 hPa` → `−5610 ft`; `2045 hPa` → `−5099 m` i ve stopách. Inverzní převod (`0x2F3EC`, nastavení reference) dál používá tovární úseky 0..15 a rozsah editoru `−500..9000 m`.
- **Hloubkoměr – odemčena maximální hloubka:** Hloubka `0x20003870` = rozdíl tlaku / 100 (0,1 m). Maximum (`0x29C40`) se při hloubce `≥ 12,1 m` zneplatnilo (`0xFFFF`); `SITE["DEPTH_MAX_BLT"]` `blt → b` (`0xDB02 → 0xE002`). Při hladině 1013 hPa senzor (2048 hPa) dosáhne ~10,5 m, ale na horském jezeře (~700 hPa) ~13 m, kde tovární limit platil. Ověřeno: `700 → 2000 hPa` = hloubka `13,0 m` (42 ft) na displeji bez omezení.
- **Teploměr – bez omezení:** getter `0x2F898` (`s16 0x2000389C`, převod °C/°F `0x2F872`), formát displeje `−999..999` (celé stupně), rozsah senzoru `−40..85 °C` se vejde celý.
- **Dotčená místa (`port_1_14_2.py`):** `SITE`: `ALT_RANGE_LIT`, `ALT_TAB_LIT`, `ALT_IDX_CMP`, `ALT_IDX_MAX`, `ALT_DISP_MIN`, `ALT_DISP_MIN_FT`, `DEPTH_MAX_BLT`

---

### 3.23 Spodní lišta po stopkách / odpočtu vrátí poslední volbu
- **Účel:** Po spuštění stopek (nebo odpočtu) se spodní lišta přepne na jejich pohled. Po zastavení a vynulování tovární firmware vracel vždy sekundy, ne poslední zvolenou variantu.
- **Příčina:** `LROW_OBJ` (`0x20002F88`): `+4` index pohledu odpočtu, `+5` stopek, `+6` záložní index, na který se lišta vrátí (`0x32A16`). Inicializace `0x2D712` volaná při **každém** vstupu do režimu `TIME` (`0x2D766`) nastaví `+6 = 0` (sekundy).
- **Jak funguje:** `SITE["LROW_FB_RESET"]` (`0x2D722`, `strb r1,[r0,#6]`) → `nop`. `lrow_sync` (volaný z `tick_hook` každou sekundu) zkopíruje aktuální index lišty do `+6`, pokud to není pohled odpočtu ani stopek.
- **Ověřeno v emulátoru:** zvolen měsíc (index 4), start stopek → ciferník ukazuje stopky (6), stop + vynulování (držení `DOWN`) → ciferník ukazuje opět měsíc (4).
- **Dotčená místa (`port_1_14_2.py`):** `RAM`: `LROW_OBJ`; `SITE`: `LROW_FB_RESET`

### 3.24 Tři budíky (`Tools → Alarm → Alarm 1 / 2 / 3`), opakování `Weekend` a `Custom`
- **Účel:** Místo jednoho budíku tři nezávislé. Každý má vlastní zapnutí, čas a opakování `Once / Everyday / Weekdays / Weekend / Custom`. `Weekend` budí v sobotu a neděli, `Custom` ve vybrané dny.
- **Ovládání:** `Tools → Alarm` otevře menu `Alarm 1 / Alarm 2 / Alarm 3`. Editor budíku:
  1. Nahoře `Alarm N`, uprostřed čas, dole bliká `On/Off`. `UP/DOWN` přepíná. `NEXT` při `Off` uloží a vrátí se, při `On` pokračuje.
  2. Bliká hodina, pak minuta (`UP/DOWN` s přetečením, 12h/24h podle nastavení hodin).
  3. `Repeat`: `Once / Everyday / Weekdays / Weekend / Custom` (cyklicky). `NEXT` uloží, u `Custom` pokračuje na dny.
  4. `Custom`: 7 obrazovek `Monday … Sunday`. Uprostřed bliká `On/Off` dne, dole přehled týdne (`MTWTF--`, písmeno = den zapnutý). `UP/DOWN` přepíná den, `NEXT` jde na další den, po neděli uloží. Bez vybraných dnů začne `Po–Pá`. Uložený `Custom` bez jediného dne se vypne.
  - `BACK` vrací o krok zpět, na první obrazovce odejde bez uložení. Dlouhý `BACK` vyskočí z nastavení.
- **Data:** `AL_SLOTS` (15 B v RAM, EEPROM `EE_ALARMS` `0x1F0`). Tovární proměnné budíku mají nový význam:
  - `AL_ON` (`0x20003A56`) = zapnutý aspoň jeden budík. Řídí ikonu zvonku a přihlášení továrního minutového pozorovatele.
  - `AL_HM` (`0x2000389E`) a `AL_FREQ` (`0x200038C3`) slouží editoru jako dočasné hodnoty. Při zvonění obsahují čas zvonícího budíku (zobrazuje ho obrazovka `Snooze?`).
- **Jak funguje:**
  - **Od 2.0.3 jsou `al_minute` a `al_dismiss` v C, viz 3.151.** Místa patchů zůstala stejná.
  - **Hlídání:** Tělo továrního minutového pozorovatele `FUNC["AL_MIN_OBS"]` (`0x279AA`) je nahrazeno skokem (`ldr r3,[pc,#4]; bx r3; nop; .word`) na `al_minute`. Ten projde 3 budíky. Když budík je zapnutý, sedí hodina a minuta a den `WEEKDAY` (`0x20003A4D`, `0` = Po) je v masce (`Once/Everyday` `0x7F`, `Weekdays` `0x1F`, `Weekend` `0x60`, `Custom` vlastní), nastaví `AL_FIRE` a `AL_HM` a spustí zvonění stejně jako tovární `AL_CHECK` (`AL_RING_BUSY` → `AL_RING_END`, `AL_RING_START`). Snooze (5 min × 12) zůstává tovární.
  - **Zrušení:** V handleru zrušení (`0x2D2A0`) je podmínka `opakování == Once` (`SITE["AL_DISMISS_BNE"]`, `bne`) nahrazena `nop` a `bl AL_OFF` (`SITE["BL_AL_OFF"]`) míří na `al_dismiss`. Ten vypne jen zvonící budík, a to jen pokud je `Once`, uloží ho a přepočítá `AL_ON`.
  - **`al_sync`:** Pokud se „aspoň jeden zapnutý“ liší od `AL_ON`, zavolá tovární přepínač `AL_TOGGLE` (`0x32090`), který přihlásí nebo odhlásí minutového pozorovatele. Pak `NOTIFY` polí `0x0C/0x0D` (zvonek).
  - **Start:** `boot_alarm` (z `load_hook`, až po načtení továrního budíku) načte blok a zkontroluje rozsahy. Při neplatném bloku nastaví výchozí hodnoty a `Alarm 1` převezme tovární budík (zapnutí a čas). Pak `al_sync`.
  - **UI:** Položka `Tools → Alarm` (`SITE["TOOLS_ALARM"] + 8`) ukazuje místo `appClockAlarmSettingView` na `alMenuView`. Ten má menu záznam `{items, count {3, AL_CUR}, title {HND_OPEN, STR_ALARM, 0}}` a potomky zkopírované z menu `Tones`. Tři view editoru (`AE_VIEW 1..3`) se liší jen vstupním handlerem (`ae_enter1..3` nastaví `AL_SLOT`).
  - **Select panel `aeSel`:** `{3, name, {aeTimeBox,0, aeModeBox,1, aeDayBox,2}, 3, AE_SELI, AE_KIND}` přepíná celé obrazovky:
    - `aeTimeBox`: nadpis, tovární `PNL_AL_TIME` (24h/AM/PM select, hodnota `AL_AMPM_SEL` z `AL_AMPM`), `On/Off` dole.
    - `aeModeBox`: nadpis, tovární formát seznamu opakování (pole `0x10`, 5 položek, styl z `al_freq_sty.bin`), prázdný spodek `PNL_SEC_EMPTY`.
    - `aeDayBox`: název dne, `On/Off` dne uprostřed, přehled týdne dole.
  - Bliká pole kroku: `FIELD` (`On/Off`), `0x0E` hodina, `0x0F` minuta, `0x10` opakování.
- **Ověřeno v emulátoru:**
  - Menu i všechny obrazovky editoru se vykreslují, uložení a `BACK` bez uložení fungují.
  - Ze tří budíků na stejnou minutu zazvonil jen `Once`. `Custom` bez dnešního dne a `Weekend` ve čtvrtek nezazvonily.
  - `BACK` na `Snooze?` vypnul `Once`, `Everyday` zůstal zapnutý.
  - Po vypnutí všech budíků `AL_ON = 0`. Budíky přežijí restart.
- **Omezení:** `General → Reset` vypne tovární příznak budíku (`AL_ON`), budíky v `AL_SLOTS` ale zůstanou. Znovu se aktivují po dalším startu nebo uložení libovolného budíku.
- **Dotčená místa (`port_1_14_2.py`):**
  - `FUNC`: `AL_MIN_OBS`, `AL_CHECK`, `AL_RING_BUSY`, `AL_RING_END`, `AL_RING_START`, `AL_OFF`, `AL_TOGGLE`, `AL_AMPM`
  - `RAM`: `AL_ON`, `AL_HM`, `AL_FREQ`, `AL_AMPM_SEL`, `WEEKDAY`
  - `DATA`: `PNL_AL_TIME`, `STY_TPL_TOP`
  - `IDS`: `EE_ALARMS`, `FLD_AL_*`, `STR_ALARM`, `STR_REPEAT`, `STR_ONCE`, `STR_EVERYDAY`, `STR_WEEKDAYS`
  - `SITE`: `TOOLS_ALARM`, `AL_FREQ_PANEL`, `AL_DISMISS_BNE`, `BL_AL_OFF`

### 3.25 `Settings → General → Time-date → Snooze` (Off / 3 / 5 / 10 / 15 / 30 / 45 min)
- **Účel:** Nastavitelná délka odložení budíku. Při `Off` se po zazvonění místo `Snooze?` zobrazí `Turn off?` a budík se po potvrzení vypne bez opakování.
- **Tovární chování:** Spuštění zvonění `AL_RING_START` (`0x27A52`) nastaví `SNZ_CNT` (`0x20003A67`) = `5` a `0x20003A68` = `12`. Minutový odpočet `0x27A00` po vypršení zazvoní znovu (`AL_SHOW` `0x2D2EC`) a nabije opět `5`. Budík tedy zvoní každých 5 minut (nejvýš 12×), dokud ho uživatel nezruší. Na obrazovce `Snooze?` ruší `BACK` (`AL_DISMISS_KEY` `0x320EE`), `DOWN` a vypršení obrazovky (klávesa `7`) ji jen zavřou.
- **Jak funguje:**
  - Editor je čtvrtý popisovač obecného editoru (3.18): `{SNZ, snRec, 6, snWords, 0}`, texty `Off / 3 min / 5 min / 10 min / 15 min / 30 min / 45 min`, EEPROM `EE_SNOOZE` (`0x200`). Položka `Snooze` je za `Seconds ring` v `td_items`.
  - `SITE["SNZ_ARM"]` (`0x27A66`, `movs r0,#5; ldr r1,=SNZ_CNT`) → `bl snz_arm` (vrátí minuty v `r0` a adresu čítače v `r1`, následující `strb` zůstává).
  - `SITE["BL_SNZ_RING"]` (`0x27A2C`, `bl AL_SHOW`) → `snz_ring` (zazvoní a vrátí minuty) a `SITE["SNZ_RELOAD"]` (`0x27A30`, `movs r0,#5`) → `nop`.
  - `SITE["BL_SNZ_OPEN"]` (`0x3210A`, `bl OPEN_VIEW` s `appClockSnoozeView`) → `snz_open`: při `Off` otevře `offView` (`appAlarmTurnOffView`). Od 1.2.2 je nahoře `Alarm N` (`T_FN` → `al_title`, číslo budíku z `AL_FIRE`), uprostřed aktuální čas (`PNL_CLOCK_SEL`), dole `Turn off?`, šipky `BACK` a `DOWN`, rám `PNL_SNZ_FRAME`. (Do 1.2.0 nahoře `Turn off?` a dole `Off`.)
  - Na `Turn off?` budík vypne `DOWN`, `BACK`, `NEXT` i vypršení obrazovky. Všechny volají tovární zrušení `AL_DISMISS_KEY`: zastaví zvonění, odhlásí odpočet a `Once` vypne (3.24). Při `Off` se tedy budík nikdy nezopakuje.
  - **Zamčená tlačítka (oprava 1.2.2):** filtr zámku kláves (`0x35550+`) pouští klávesy jen do `appClockSnoozeView` (literál porovnávaný na `SITE["LOCK_VIEW_CMP"]` `0x35578`). V 1.2.0 proto při zamčených klávesách (`Auto-lock` nebo ruční zámek) nešlo `Turn off?` zavřít a obrazovka zmizela až po vypršení (~120 s). `ldr r1,=VIEW; cmp r0,r1` je přepsané na `bl lock_view_cmp`, který nastaví příznaky `Z` pro `offView` i `VIEW_SNOOZE`. Ověřeno: při zámku `NEXT` budík vypne.
- **Ověřeno v emulátoru:**
  - Editor ukazuje `5 min`, přepnutí na `Off` se uloží.
  - `Off`: místo `Snooze?` se ukázalo `Turn off?`, `DOWN` budík vypnul a dalších 6 minut se nezopakoval.
  - `3 min`: zazvonil ve 12:13, `DOWN` ho odložil a znovu zazvonil ve 12:16.
- **Dotčená místa (`port_1_14_2.py`):**
  - `FUNC`: `AL_SHOW`, `AL_DISMISS_KEY`
  - `RAM`: `SNZ_CNT`
  - `DATA`: `PNL_CLOCK_SEL`, `PNL_SNZ_FRAME`
  - `IDS`: `EE_SNOOZE`
  - `SITE`: `SNZ_ARM`, `BL_SNZ_RING`, `SNZ_RELOAD`, `BL_SNZ_OPEN`

### 3.26 `Settings → General → Time-date → Alarm light` (On / Off)
- **Účel:** Volba, jestli se při zvonění budíku rozsvítí podsvícení.
- **Tovární chování:** `AL_SHOW` (`0x2D2EC`), které obsluhuje zvonění i opakování po snooze, vždy nejdřív zavolá `LIGHT_ON` (`0x2D2EE`).
- **Jak funguje:** Pátý popisovač obecného editoru (3.18) `{ALLT, ltRec, 1, alWords, 0}` (`On / Off`, EEPROM `EE_ALLIGHT` `0x202`, výchozí `On`). `SITE["BL_AL_LIGHT"]` (`bl LIGHT_ON`) → `al_light`: při `On` skočí na `LIGHT_ON`, při `Off` nic neudělá. Zvuk budíku zůstává beze změny.
- **Ověřeno v emulátoru:** `Off` → budík zazvonil, obrazovka `Snooze?` se otevřela a podsvícení zůstalo zhasnuté (`LREQ 0`). `On` (s `Fade`) → podsvícení naběhlo plynule.
- **Dotčená místa (`port_1_14_2.py`):** `FUNC`: `LIGHT_ON`; `IDS`: `EE_ALLIGHT`; `SITE`: `BL_AL_LIGHT`

### 3.27 `Settings → Display → Fade` (On / Off)
- **Účel:** Plynulý náběh a doběh podsvícení (asi 0,9 s) místo okamžitého rozsvícení a zhasnutí.
- **Tovární chování:** `LIGHT_UPD` (`0x2C70C`) podle `LREQ` (`0x20003A60`), `LEN` (`0x20000406`) a střídy `LDUTY` (`0x20000407`, `0..20` z `LIGHT_LEVEL`) LED zhasne, při `20` ji rozsvítí natvrdo pinem (`LED_PORT` `0x40000200`, bit `10`), jinak spustí softwarové PWM. Přerušení `T16` (`IRQ 13`, vektor `0x12074` = `PWM_ISR` `0x2C624`) počítá fázi `PWM_PHASE` `0..19` a LED svítí, dokud je fáze menší než `LDUTY`. Časovač má předvolbu `2500` z `IOSC`, které aplikace nastavuje na 2 MHz (`CLGIOSC.IOSCFQ = 1`), takže PWM běží na 40 Hz.
- **Jak funguje:**
  - Šestý popisovač obecného editoru `{FADE, fdRec, 1, alWords, 0}` (`On / Off`, EEPROM `EE_FADE` `0x204`, výchozí `Off`).
  - Všechna 3 volání `LIGHT_UPD` (`LIGHT_ON`, `LIGHT_OFF`, `LIGHT_APPLY`, `SITE["BL_LIGHT_UPD"]`) vedou na `light_upd`. Při `Fade Off` skočí rovnou na tovární `LIGHT_UPD`.
  - **Rozsvícení:** `FOFF = 0`. Když PWM neběží, `FCUR = 0` a zavolá tovární `LIGHT_UPD` s dočasnou střídou `10`, aby spustil PWM i při jasu `100 %` (jinak by zvolil pin). Pak vrátí `LDUTY`.
  - **Plný jas (2.0.3):** Po náběhu na `20` při `LDUTY = 20` zavolá `fade_done` (1 s tik `c_tick`) tovární `LIGHT_UPD`, které zastaví PWM a nechá pin zapnutý. Procesor pak spí jako v originálu (dřív asi 290 tis. instrukcí/s po celou dobu svícení). Další `light_upd` při `LDUTY = 20` volá rovnou tovární kód, při nižší střídě naběhne PWM od `20`.
  - **Zhasnutí:** Když světlo svítí (`LLIT`) a `FCUR > 0`, zavolá `PWM_START` (`0x2C6B6`, za běhu PWM nedělá nic) a nastaví `FOFF = 1`. Jinak zavolá tovární vypnutí.
  - Vektor `SITE["PWM_VEC"]` ukazuje na `fade_isr`, kopii továrního přerušení. LED porovnává s `FCUR` místo `LDUTY` (při `Fade Off` s `LDUTY`). Jednou za periodu PWM počítá `FCNT` a po `fadeDivTab[IOSCFQ]` periodách (≈ 50 ms, při 2 MHz 2 periody) posune `FCUR` o 1 k cíli (`LDUTY`, při `FOFF` k `0`). Po doběhu na `0` zavolá tovární `LIGHT_UPD`, které PWM i přerušení zastaví. Pokud se mezitím světlo znovu zapnulo, nic nevypne.
- **Ověřeno v emulátoru:** jas `90 %` (`LDUTY 18`): náběh `0 → 18` za 0,9 s, po vypršení doběh `18 → 0` za 0,9 s, pak `PWM_RUN 0`, `LLIT 0`. `Fade Off`: tovární okamžité rozsvícení i zhasnutí.
- **Dotčená místa (`port_1_14_2.py`):**
  - `FUNC`: `LIGHT_UPD`, `PWM_ISR`, `T16_CLR`
  - `RAM`: `LREQ`, `LEN`, `LDUTY`, `PWM_RUN`, `PWM_PHASE`, `LLIT`
  - `DATA`: `T16_PWM`, `LED_PORT`, `CLG_IOSC` (registry čipu)
  - `IDS`: `EE_FADE`, `LED_BIT`
  - `SITE`: `BL_LIGHT_UPD`, `PWM_VEC`

### 3.28 `Settings → General → Time-date → Zulu time` a spodní lišta `13:00 Z`
> **Od 1.6.1** je `Zulu time` jen `On/Off` a UTC se počítá z výchozí zóny; editor, `zu_commit` a `ZOFF` popsané níže už neexistují, viz 3.90.
- **Účel:** Druhý přídavný čas (Zulu, UTC) nezávislý na `Dual time`, zobrazitelný ve spodní liště hlavní obrazovky jako `13:00 Z`.
- **Jak funguje:**
  - **Data:** `ZON` + `ZOFF` (posun v minutách `0..1439`, Zulu = místní čas + `ZOFF`), EEPROM `EE_ZULU` (`0x206`, `zuRec` 3 B). `boot_zulu` (z `load_hook`) je načte a nesmyslné hodnoty vynuluje.
  - **Editor:** Editor budíku (3.24) se slotem `ZSLOT = 3` (`aeZView`, `ae_enterZ`). `ae_enter` při slotu 3 načte přes `zu_load` aktuální čas Zulu do `AL_HM` a `ZON` do `AE_ON`. Kroky jsou `On/Off`, hodina a minuta. Krok opakování se přeskočí: `ae_next` po minutě rovnou ukládá a `Off` ukládá hned. `ae_redraw` pro Zulu zvolí obrazovku `AE_KIND = 3` (`aeZuBox`), která místo select panelu `PNL_AL_TIME` kreslí přímo tovární 24h panel `PNL_AL_24H` (`appClockAlm24hPanel`). Tovární setter hodiny budíku (`0x22D22`) si totiž při každém vykreslení sám přepočítává `AL_AMPM_SEL` podle formátu 12/24 h. Nadpis je `"Zulu time"`.
  - **Uložení (`zu_commit`):** `ZON = AE_ON`. Při zapnutí `ZOFF = (upravený čas − místní čas) mod 1440`. Při vypnutí, pokud je Zulu právě ve spodní liště (`LROW_IDX` `0x2000394F` = `ZU_IDX`), lišta se přepne na sekundy. Pak `PERS_SAVE`, pípnutí a návrat.
  - **Spodní lišta:** `zuView` = datum nahoře (`PNL_DATE_TOP`) + `zuPanel` (`FLD_MINUTE`, `STY_TPL_BOTTOM`, `T_ZU` → `zu_render` vypíše `HH:MM Z` vždy ve 24h). Je za `battView` a `dateOnlyView` (`ZU_IDX = LOWER_N + 2`). `SITE["BL_LROW_HIDE"]` (`bl LROW_HIDE` v hledání další viditelné položky `0x2D878`) → `zu_hide`: Zulu je skrytý, když `ZON = 0`, ostatní indexy rozhoduje tovární `LROW_HIDE` (`0x2D6F2`: dual time, kroky).
- **Ověřeno v emulátoru:** místní čas 12:00, v editoru nastaveno `11:00` → `ZOFF = 1380`, ve spodní liště `11:00Z` (index 9, cyklus přeskočil vypnuté pohledy). Vypnutí → lišta na sekundy, cyklus `0, 2, 4, 7, 8` bez Zulu. Po doplnění mezery lišta ukazuje `11:04 Z`.
- **Dual time `13:00 D` (1.2.2):** tovární `Dual time` ve spodní liště ukazoval jen `13:00`. Objekt textu jeho panelu (šablona `"%0:%1%2"`, hledaná buildem) se přesměruje na `dtObj` = `{STR_DTFMT "%0:%1%2 D", DT_ARGS, 3}` se stejnými argumenty, takže je odlišitelný od `13:00 Z`.
- **Dotčená místa (`port_1_14_2.py`):** `FUNC`: `LROW_HIDE`; `RAM`: `LROW_IDX`; `DATA`: `PNL_AL_24H`, `PNL_DT`; `IDS`: `EE_ZULU`; `SITE`: `BL_LROW_HIDE`

### 3.29 `Settings → General → Developer` (tovární testovací režim)
- **Účel:** Spuštění skrytého testovacího režimu přímo z hodinek (výstupy senzorů a další testy).
- **Tovární chování:** `appTestMenuView` (12 položek: `version`, `contrast`, `pressure`, `Display`, `buzzer`, `backlight`, `Light Level`, `eeprom`, `acccliab`, `Compass`, `AGING`, `OTA`) se otevírá jen při startu v továrním testovacím režimu (`0x40D1A`, důvod resetu 10/11). Navíc nastaví příznak `0x20003917` a jeho `BACK` funguje jen v tomto režimu. `appDebugMainView` (profil barometru, BLE) se otevírá skrytou klávesou `0x4F` na poslední obrazovce `About`.
- **Jak funguje:** Na konec obou menu `General` (`GEN_VIEW`, `GENA_VIEW`) přibyla položka `Developer` → `devMenuView`. Je to vlastní menu (záznam `{devItems, devCount, devTitle}` na `view − 12`, potomci z `menu_children.bin`, takže `BACK` funguje normálně). Položky jsou kopie továrních testů (`test_items.bin`) + `{HND_OPEN, 221 "Debug", VIEW_DEBUG}`. Příznak testovacího režimu se nenastavuje, hodinky běží dál normálně.
- **Pozor:** `eeprom` zapíše testovací bajt na adresu EEPROM `0x100` (nakonec `0x00`), což může jedno tovární nastavení vrátit na výchozí hodnotu. `OTA` přepne hodinky do režimu aktualizace. `AGING` spustí dlouhý zátěžový test.
- **Ověřeno v emulátoru:** `pressure` ukázal tlak a teplotu, `Debug` ukázal `Altimeter` (profil 0). `BACK` vrací do menu `Developer`.
- **Dotčená místa (`port_1_14_2.py`):** `DATA`: `VIEW_DEBUG`; `SITE`: `GEN_VIEW`, `GENA_VIEW`, `TEST_VIEW`

### 3.30 Podtržení `ALTI / BARO / DIVE` na hlavní obrazovce (stav barometru)
- **Účel:** Na ciferníku ukázat, jestli barometr právě měří trend tlaku (`BARO`), nebo ho hodinky kvůli změně výšky pozastavily (`ALTI`). Ve vodě se podtrhne `DIVE`.
- **Tovární chování:** Profil `AB_STATE` (`0x200038C5`, pole `0x45`) vyhodnocuje periodická funkce `0x2A2FA` přes `0x28AC0`. Změna tlaku nad práh (výška se mění) vrátí `0` (`Altimeter`). Delší stabilní tlak vrátí `1` (`Barometer`: měří se trend, jen v tomto stavu funguje alarm bouřky `0x2A168`). Po změně zavolá `NOTIFY(0x45)` (`0x2A2F0`). Detekce vody (`0x2ABF0`, skok tlaku ≥ 300 po 3 měřeních) nastaví `2` (`Depthmeter`) přes `AB_SET` (`0x2BC7C`) bez notify. Při listování módy má každý mód vlastní rámeček s podtržením. Ciferník (`appClockView`, potomek 6) kreslí `appTimeModeFramePanel` bez podtržení.
- **Jak funguje:** Potomek 6 ciferníku (`SITE["CLOCK_FRAME"]`) ukazuje na select panel `abSel` = `{3, name, {PNL_ALTI_FRAME,0, PNL_BARO_FRAME,1, PNL_DIVE_FRAME,2}, 3, AB_SELI, AB_STATE}`. Kreslí tedy tovární rámeček módu podle profilu (řádek `y = 23`: ALTI `x 1–8`, BARO `x 11–19`, DIVE `x 35–42`). Při změně profilu `SITE["BL_AB_NOTIFY"]` → `ab_notify` (tovární `NOTIFY` + překreslení) a `SITE["BL_AB_WATER"]` (2× `bl AB_SET`) → `ab_water` zavolají `PANEL_SET(abSel, 1)`, ale jen když je zobrazený ciferník (`VIEW_SP = 0`, `MODE_INDEX = 0`). Ostatní módy kreslí své tovární rámečky beze změny.
- **Od 1.2.2** select panel nečte přímo `AB_STATE`, ale `WF_V` (počítá ho `ind_sync` podle `Alti-baro → Indicator`, viz 3.47) a má čtvrtou položku `PNL_TIME_FRAME, 3` (tovární rámeček pro `Indicator = Off` a `Trend`).
- **Ověřeno v emulátoru:** po startu profil `0` → podtržené `ALTI`. Ruční `AB_STATE = 1` → `BARO`, ostatní módy beze změny. Když firmware vrátil profil na `0`, `ab_notify` hned překreslil na `ALTI`. Přechod do vody nejde v emulátoru vyvolat (konstantní tlak), ověřeno staticky.
- **Dotčená místa (`port_1_14_2.py`):**
  - `FUNC`: `AB_SET`, `NOTIFY`, `PANEL_SET`
  - `RAM`: `AB_STATE`, `VIEW_SP`, `MODE_INDEX`
  - `DATA`: `PNL_ALTI_FRAME`, `PNL_BARO_FRAME`, `PNL_DIVE_FRAME`, `PNL_TIME_FRAME`
  - `SITE`: `CLOCK_FRAME`, `BL_AB_NOTIFY`, `BL_AB_WATER`

### 3.31 `Settings → General → Time-date → DST` (automatický letní / zimní čas)
> Od 1.4.2 volba Off / EU / USA / Australia (3.71).

- **Od 2.0.2 nahrazeno, viz 3.146.** Níže je původní řešení.
- **Účel:** Automaticky přepínat letní a zimní čas podle pravidla EU (Česko): poslední neděle v březnu `02:00 → 03:00`, poslední neděle v říjnu `03:00 → 02:00`. Tovární firmware to neumí.
- **Tovární chování:** Čas je čistě softwarový. RTC přerušení zvyšuje jen `RAWSEC` (`0x20003A87`). Hlavní smyčka (`0x27934`, každou sekundu) při přetečení sekund posune `TIME` (`0x2000016C`: rok `u16`, měsíc, den, hodina, minuta, sekunda) přes `0x2510C` a zavolá `TIME_DISPATCH(flags)` (`0x22BFC`: bit `0x10` minutové callbacky, `0x40` denní). Ciferník kreslí hodinu z pole `6` (12h panely) a čas z pole `7` (24h panel). Zápis hodiny do `TIME + 4` vydrží (ověřeno).
- **Jak funguje:** `SITE["BL_TIME_DISPATCH"]` (`0x2797E`, `bl TIME_DISPATCH`) míří na `dst_main`, který po každém posunu času zavolá `dst_tick` (a `icons_tick`, viz 3.32) a pak tovární `TIME_DISPATCH`. Běží tedy v hlavní smyčce hned po změně času, ne v přerušení.
  - `dst_want` spočítá požadovaný stav z `TIME` a `WEEKDAY` (`0` = Po): měsíce `4–9` letní, `11–2` zimní. V březnu a říjnu dopočítá poslední neděli `s = den + (6 − weekday)` posunutou o týdny do `25..31`. Březen: `den > s` nebo (`den = s` a hodina `≥ 2`) letní. Říjen: `den < s` nebo (`den = s` a hodina `< 2`) letní, hodina `≥ 3` zimní, hodina `2` (opakovaná) ponechá stav.
  - `dst_tick`: Při `DST = Off` nastaví `DST_ST = 0xFF`. Když se požadovaný stav liší od `DST_ST`, posune hodinu o `±1` jen při normálním chodu času: stejný den jako při poslední kontrole a `0..180` min později, hodina `1..22`. Jinak (start, zapnutí volby, ruční změna data/času, synchronizace) stav jen převezme bez posunu. Po posunu zavolá `NOTIFY(6)` a `NOTIFY(7)`, aby se ciferník hned překreslil.
  - `boot_dst` (z `load_hook`) nastaví `DST_ST = 0xFF`, takže po restartu se stav převezme z aktuálního data. Volba se ukládá do `EE_DST`, výchozí `Off`.
- **Menu:** `td_items` + `{HND_OPEN, STR_DST, dsView}`, obecný editor `GE_ID 8`.
- **Ověřeno v emulátoru:** 28. 3. 2027 `01:59:59 → 03:00:00` (ciferník `3:00`, `DST_ST = 1`). 31. 10. 2027 `02:59:59 → 02:00:00` (ciferník `2:00`, `DST_ST = 0`), druhý průchod `02:59 → 03:00` už neposunul. Skok data z prosince na červenec stav jen převzal.
- **Dotčená místa (`port_1_14_2.py`):**
  - `FUNC`: `TIME_DISPATCH`, `NOTIFY`
  - `RAM`: `WEEKDAY`
  - `IDS`: `EE_DST`, `FLD_HOUR`, `FLD_MINUTE`
  - `SITE`: `BL_TIME_DISPATCH`

### 3.32 Blikání ikon baterie a budíku
- **Účel:** Při rozsvíceném podsvícení nebo měřícím kompasu bliká celá ikona baterie (indikace odběru) na všech obrazovkách: ciferník, módy, `Tools` i menu. Když na pozadí běží stopky nebo odpočet, bliká ikona budíku (i při vypnutém budíku).
- **Tovární chování:** Blikání editorů je množina polí (`BLINK_START` / `BLINK_STOP` / `BLINK_IS` `0x2662A`) se společným časovačem a fází `0x20003A65`. Dynamický panel (`0x42734`) při fázi `0` pole v množině smaže, jinak ho nakreslí. Ikona baterie jsou 3 panely ciferníku na polích `0x81` (`appBatteryBoardPanel`, `appBatteryLowPanel`) a `0x82` (`appBatteryVoltagePanel`). Zvonek `appClockAlarmBellPanel` je pole `0x0D` s getterem z tabulky polí `FIELD_TAB` (`0x393BC`, 12 B na pole `{1, getter, arg}`): `GET_U8(AL_ON)`.
- **Jak funguje (1.2.2):** `icons_tick` (každou sekundu z `dst_main` a při změně podsvícení) nejdřív zavolá `ind_sync` (3.47) a `batt_crit_upd` (3.40). Baterie bliká (pole `FLD_BATT` `0x81`, `FLD_BATT_V` `0x82`, `FLD_CRIT` `0x9C`), když `DRAIN = 0` (`General → Drain ind. On`), ikona je viditelná (`batt_vis`, 3.41) a svítí podsvícení (`LLIT` bit 0) nebo kompas aktivně měří (`cs_active`). Zvonek (`0x0D`) bliká podle `bell_cond` (1.2.3): běží stopky (`SW_STATE` `0x20003A53` bit 7) nebo odpočet (`CD_RUN` `0x20003A16 ≠ 0`) a horní view (`VIEW_STACK[VIEW_SP]`, `0x20003260`) není `appStopWatchView`, `appTimerView` ani `appTimerSettingView` (`DATA`: `VIEW_SW`, `VIEW_TIMER`, `VIEW_TIMER_SET`). Bliká tedy na ciferníku, ve všech módech, v `Tools` i v menu, jen uvnitř stopek / odpočtu ne. Do 1.2.2 se řídil `UP_ICON` (ikona na `UP` ciferníku), který odráží jen spodní lištu: když na liště nebyly stopky / odpočet, nebo v `Tools` a menu, zvonek neblikal, i když běžely na pozadí. Getter pole `0x0D` v `FIELD_TAB` je `bell_get`: vrací `AL_ON`, při vypnutém budíku `bell_cond`. Po zastavení se ikony vrátí do normálního stavu (`BLINK_STOP` pole překreslí).
- **Menu a `Tools`:** tam ikonu baterie nekreslí panely view, ale tovární funkce stavových ikon (`0x2C1EC`). Ta zvonek kreslí `PANEL_SET(panel, 2)` (blikání), když je jeho pole v množině blikání, baterii ale vždy `PANEL_SET(panel, 1)`. `SITE["BL_STATUS_BATT"]` (3× `bl PANEL_SET` na `0x2C222 / 0x2C22A / 0x2C232`) → `batt_status_draw`: režim `2`, když `BLINK_IS(FLD_BATT)`, jinak `1`.
- **Do 1.2.0:** zvonek blikal i při běžícím kompasu a uvnitř otevřeného odpočtu.
- **Snooze (oprava po 1.2.0):** tovární snooze nechá zvonek blikat sám (`0x27A41` → `BLINK_START(0x0D)`, zrušení `0x27A7A` → `BLINK_STOP(0x0D)`). `icons_tick` ho v 1.2.0 každou sekundu zastavil. Teď, dokud `SNZ_IDLE` (`0x20000408`) je `0` (zvonění / snooze), pole `0x0D` nechá být a `bell_get` vrací `1`. Ověřeno v emulátoru: budík zazvoní, `DOWN` → snooze, zvonek na ciferníku bliká; podržení `BACK` snooze zruší (svítilna se při snooze neotevře).
- **`General → Timer ind.` (1.2.3):** obecný editor `GE_ID 14` (`On / Off`, `tiRec`, `EE_TIND`), view `appTimerIndSettingView`, položka v `gen_items` i `gena_items` za `Drain ind.` (počty `+5`), string `STR_N+38` `"Timer ind."`. `bell_cond` při `TIND ≠ 0` vrací `0` (zvonek kvůli stopkám / odpočtu nebliká, zapnutý budík a snooze dál tovární). Ověřeno: `Off` → při běžících stopkách na ciferníku i v `Settings` zvonek nebliká, `On` → bliká; hodnota se uloží.
- **Ověřeno v emulátoru (1.2.3, zvonek):** spuštěné stopky: uvnitř stopek nebliká; ciferník (lišta na stopkách i jiná), `Settings`, `Tools` (seznam, lišta bez stopek) bliká. Spuštěný odpočet: uvnitř `appTimerSettingView` nebliká; seznam `Tools`, ciferník, módy `1` a `2`, `Settings`, `General` bliká.
- **Ověřeno v emulátoru (1.2.2):** podsvícení v `Settings`, podmenu `General` i v `Tools` → baterie bliká, `Drain ind. Off` → nebliká, po zhasnutí blikání skončí a ikona zůstane. Spuštěné stopky: uvnitř stopek zvonek nebliká, na ciferníku bliká, po zastavení přestane. Kompas spuštěný v módu `COMP` → baterie bliká, `Drain ind. Off` → svítí trvale, po odchodu na ciferník (kompas se zastaví) nebliká. Editor `DST` při běžícím odpočtu bliká normálně.
- **Dotčená místa (`port_1_14_2.py`):**
  - `FUNC`: `BLINK_START`, `BLINK_STOP`, `BLINK_IS`, `GET_U8`
  - `DATA`: `FIELD_TAB` (`find_anchors.py` ho najde podle dvojice `{1, GET_U8, AL_ON}` polí `0x0C/0x0D`)
  - `RAM`: `LLIT`, `CS_RUN`, `UP_ICON`, `VIEW_SP`, `AL_ON`, `SNZ_IDLE`
  - `IDS`: `FLD_BATT`, `FLD_BATT_V`, `FLD_AL_BELL`, `FLD_CRIT`, `EE_DRAIN`
  - `SITE`: `BL_STATUS_BATT`

### 3.33 `Settings → Alti-baro → Abs. pres.` (absolutní tlak)
- **Účel:** Ukázat tlak přímo ze senzoru (staniční tlak), bez přepočtu na hladinu moře.
- **Tovární data:** `ABSP` (`0x200003BC`, `u16` v `0,1 hPa`, pole `0x37`) se plní i na ciferníku při vzorkování barometru na pozadí.
- **Jak funguje:** `ab_items` = tovární položky (`Reference`, `Storm alarm`) + `{HND_OPEN, STR_ABSP, abpView}`. `abpView`: nahoře `"Abs. pres."`, uprostřed velkými číslicemi `T_ABS` (`abs_render`: `hodnota / 10` `.` `hodnota % 10`), dole `"hPa"`. `abp_enter` nastaví `ABS_ON`, `dst_main` pak každou sekundu volá `NOTIFY(FIELD)`, takže se zobrazí každý nový vzorek. `abp_exit` `ABS_ON` vynuluje. `NEXT` i `BACK` se vrací, dlouhý `BACK` opustí nastavení. Jednotka je vždy `hPa` (volba jednotek tlaku se nepoužije).
- **Ověřeno v emulátoru:** `1013.2 hPa` (`ABSP = 10132`), po změně `ABSP` se hodnota do sekundy překreslí.
- **Dotčená místa:** `RAM`: `ABSP`; `SITE`: `AB_VIEW` (`0x52DCC`, `appAltiBaroSettingsMenuView`, podle jména).

### 3.34 `Settings → Compass → North` (True / Magnetic)
- **Účel:** Volba, zda kompas ukazuje zeměpisný sever (`True`, s deklinací) nebo magnetický (`Magnetic`, deklinace se ignoruje).
- **Tovární chování:** Deklinace je ve struktuře nastavení `0x2000335C`: směr `s8` na `+0x0F` (`-1` W, `0` vypnuto, `+1` E, pole `0x61`) a hodnota `u16` v `0,1°` na `+0x10`. Výpočet kurzu ji přičítá jen na jednom místě (`0x335BA`): `movs r0,#15; ldrsb r0,[r6,r0]; ldrh r1,[r6,#16]; muls; adds …` a výsledek `mod 3600` ukládá do `0x200003BE`. Tovární kompas tedy s nastavenou deklinací ukazuje zeměpisný sever, bez ní magnetický.
- **Jak funguje:** `SITE["DECL_SIGN"]` (4 bajty `0f 20 30 56`) → `bl decl_sign`: při `NORTH = 0` vrátí původní směr deklinace, při `NORTH = 1` vrátí `0` (deklinace se nepřičte). Používá jen `r0` a `r3`, `r6` zůstává. Volba je obecný editor `GE_ID 9` (`True` / `Magnetic`, výchozí `True` = tovární chování), EEPROM `EE_NORTH`, položka za `Sleep` v `cmp_items`.
- **Ověřeno:** disassemblerem (`bl` na `decl_sign`, zbytek výpočtu beze změny) a editor v emulátoru (uloží `NORTH = 1`). Kompas v emulátoru nedává kurz (`0xFFFF`), samotný efekt na kurz je proto ověřený jen analýzou. `True` a `Magnetic` se liší jen při zapnuté deklinaci.
- **Dotčená místa:** `SITE`: `DECL_SIGN` (`find_anchors.py`: jednoinstrukční místo s opcode `0x200F`); `IDS`: `EE_NORTH`.

### 3.35 `Settings → General → Auto-lock` (Off / 5 / 10 / 15 / 30 / 60 s)
- **Účel:** Po nastavené době bez stisku na hlavní obrazovce se zamknou tlačítka (stejný zámek jako tovární podržení `Light`).
- **Tovární chování:** Zámek je `KEYLOCK` (`0x20003A31`). Podržení `Light` na ciferníku (`0x64` → `0x4A060`) ho přepne a zavolá `NOTIFY(4)` (ikona zámku). Při zámku se klávesy do `appModeView` vůbec nedostanou.
- **Jak funguje:** `alock_tick` (každou sekundu z `dst_main`): jen při `ALOCK ≠ Off`, `VIEW_SP = 0`, `MODE_INDEX = 0` a `KEYLOCK = 0`, jinak `ALK_CNT = 0`. Při `ALK_CNT = 0` načte dobu z `alkTab` (`0, 5, 10, 15, 30, 60`), jinak odečítá a při `0` nastaví `KEYLOCK = 1` a zavolá `NOTIFY(4)`. Každá klávesa (`≥ 0x40`) na ciferníku v `cave:` nastaví `ALK_CNT = 0`, takže odpočet začne znovu. Po odemčení (`Light` podržet) běží odpočet od začátku.
- **Menu:** obecný editor `GE_ID 10` druhu `2` (3.18), `Off` textem, čísla velkými číslicemi s `"sec"`, výchozí `Off`, EEPROM `EE_ALOCK`. Položka je v obou variantách `General` (s `Update` i bez) před `Developer`.
- **Ověřeno v emulátoru:** `5 sec` → zámek po 5 s nečinnosti, `UP` při zámku nic neudělá, podržení `Light` odemkne a odpočet běží znovu, `DOWN` odpočet vynuluje.
- **Dotčená místa:** `RAM`: `KEYLOCK`, `VIEW_SP`, `MODE_INDEX`; `IDS`: `EE_ALOCK`; `SITE`: `GEN_VIEW`, `GENA_VIEW`.

### 3.36 `Tools → Apps` a podržení `UP` na ciferníku
- **Účel:** Menu pro malé aplikace. Do 1.2.0 jen položka `Empty`, od 1.2.2 `Storm dist.` (3.45) a `appsView` je běžné menu (`menu_children.bin`, tovární klávesy, `apps_open` odstraněn).
- **Jak funguje:**
  - `tools_items` (2.4) přidá `Apps` před `Settings`. `appsView` je menu jako `Alerts` (záznam na `view - 12`, potomci z `menu_children.bin`), jen tabulka kláves je vlastní: z `menu_keys.bin` převezme `UP`, `DOWN`, `BACK`, dlouhý `BACK` a `NEXT` (`0x51`) míří na `apps_open`, který zatím nic neotevře (položka `Empty` nemá view; tovární `MENU_OPEN` by otevřel view `0`).
  - **Pád po krátkém `UP` (oprava 1.2.2):** `0x41` volá `hold_stop5`, který při běžící animaci (`DOWN_HOLD = 5`) zavolá `crownStop` a ten přepíše `r0`. Následné `modeFwd(r0, 4)` pak dostalo adresu `crownStop + 1` a nezarovnané čtení `[r0 + 8]` na Cortex-M0+ skončilo HardFaultem (crash obrazovka `PC 0x2C2CE`, `LR` v `cave:`). Před voláním se teď obnoví `r0 = r4`. Emulátor (Renode) nezarovnané přístupy nehlídá, proto to v testech neprošlo.
  - **Podržení `UP` na ciferníku:** `cave:` při `0x40` (stisk `UP`), `UP_ICON = 0` (není ikona stopek / odpočtu), `DOWN_HOLD = 0` a masce přesně `UP` (`1`) nastaví `DOWN_HOLD = 5` a spustí animaci kolem lunety. `crown_chk_hook` ve stavu `5` vyžaduje jen `UP`. `0x44` (dlouhý `UP`) ve stavu `5` animaci zastaví a otevře `appsView`. Krátký `UP` (`0x41`) animaci zastaví a jde do `Tools` jako dřív. Se zobrazenou ikonou stopek / odpočtu má `UP` dál tovární funkci (start / pauza).
- **Ověřeno v emulátoru:** `Tools` ukazuje `Countdown, Stopwatch, Alarm, Flashlight, Apps, Settings` a všechny položky otevírají správná view. Podržení `UP` → animace → `Apps` (`Empty`), `NEXT` nic neotevře, `BACK` zpět na ciferník. Krátký `UP` dál otevře `Tools`.
- **Dotčená místa:** `SITE`: `TOOLS_VIEW` (`0x53A8C`, `appToolMenuView`, podle jména; build ověří 5 továrních položek a že čtvrtá je `TOOLS_ALARM`).

### 3.37 `Tools → Flashlight` a podržení `BACK` na ciferníku
- **Účel:** Svítilna: zelené podsvícení na plný výkon na 5 minut. Nahoře `"Flashlight"`, uprostřed odpočet `M:SS`, po vypršení se sama vypne.
- **Tovární data:** Barvu podle které `LIGHT_UPD` (`0x2C70C`) nastaví `P0` bit `9` drží `LCOLOR` (`0x20003A61`, `1` červená, `0` zelená). Hlavní LED je `P0` bit `10`, `LIGHT_APPLY(100)` nastaví plnou střídu (`LDUTY = 20`, pin trvale sepnutý).
- **Jak funguje:**
  - `fl_enter` (`0x01`): při prvním vstupu nastaví `FL_SEC = 300`, `FL_SP = VIEW_SP`, `FL_ON = 1`. `fl_light` nastaví `LCOLOR = 0`, zastaví časovač podsvícení (`TIMER_STOP(light_tick)`, `LIGHT_CNT = 0`), `LIGHT_APPLY(100)`, `LIGHT_ON` a `COLOR_APPLY(0)` (samotné `LCOLOR` se čte jen při rozsvícení, už svítící nebo dohasínající červená LED by zůstala). Svítilna je vždy zelená, i ve Stealth.
  - `fl_tick` (každou sekundu z `dst_main`): odečte `FL_SEC` a překreslí odpočet. Pokud mezitím někdo světlo zhasl nebo spustil jeho odpočet (např. tlačítko `Light`), zavolá znovu `fl_light`. Při `0`: je-li svítilna navrchu (`VIEW_SP = FL_SP`), `GO_BACK`, jinak (např. zvoní budík) jen `fl_off`.
  - `fl_exit` (`0x04`) → `fl_off`: vrátí barvu z `LCOLOR_SET` přes `st_col` (po zhasnutí, aby dohasínala zeleně), `LIGHT_APPLY(LIGHT_LEVEL)`, `FL_ON = 0`. Pokud podsvícení svítilo už před otevřením (`FL_LIT`, uložené v `fl_enter` z `LIGHT_CNT`), zavolá `LIGHT_ON_TMR` a `LIGHT_SET_TIMEOUT` (timeout podle aktuální obrazovky, `light_dur_hook`), takže svítí dál s normálním odpočtem. Jinak `LIGHT_OFF`. (Do první verze 1.2.2 vždy `LIGHT_OFF`.)
  - **Podržení `BACK` na ciferníku:** `0x58` při `DOWN_HOLD = 0`, masce přesně `BACK` (`16`) a `SNZ_IDLE ≠ 0` (neběží snooze, jinak dlouhý `BACK` dál tovární zruší snooze) nastaví `DOWN_HOLD = 4` a spustí animaci. `0x5C` (dlouhý `BACK`) ve stavu `4` animaci zastaví, nastaví `FL_GUARD = 1`, otevře `flView` a událost dál nepředá. `0x59` (krátký `BACK`) animaci zastaví. Přidání `DOWN` přepne na `Update` (3.13).
  - `FL_GUARD`: puštění `BACK` po dlouhém stisku svítilnu nezavře (`fl_back` ho spolkne), další stisk `BACK` (`0x58`, `fl_press`) ochranu zruší a jeho puštění svítilnu zavře. `NEXT` ji zavře vždy.
  - Velké číslice (`STY_TPL_BIG_MID`) dvojtečku umí (`4:58`).
- **Ověřeno v emulátoru:** z `Tools` i podržením `BACK`: `LDUTY = 20`, `LCOLOR = 0`, odpočet běží. Po `BACK` i po vypršení (`FL_SEC = 3`) se vrátí původní barva (`LCOLOR = 1`) a jas (`LDUTY = 18`) a světlo zhasne. Tlačítko `Light` při svítilně světlo nezhasne. `DOWN + BACK` v obou pořadích dál otevře `Update`, krátký `BACK` na ciferníku nic nemění, při snooze podržení `BACK` snooze zruší.
- **Dotčená místa:** `RAM`: `LCOLOR`, `SNZ_IDLE`, `LREQ`, `LIGHT_CNT`, `VIEW_SP`; `FUNC`: `LIGHT_APPLY`, `LIGHT_ON`, `LIGHT_OFF`, `TIMER_STOP`, `OPEN_VIEW`, `GO_BACK`, `CROWN_START`, `CROWN_STOP`.

### 3.38 `Settings → General → Drain ind.` (On / Off)
- **Účel:** Vypnout blikání ikony baterie při podsvícení a měřícím kompasu (3.32).
- **Jak funguje:** obecný editor `GE_ID 11` (`On` / `Off`, `alWords`), záznam `drRec` (`DRAIN`, EEPROM `EE_DRAIN`), view `appDrainIndSettingView`. `icons_tick` při `DRAIN ≠ 0` blikání baterie nespustí. `ge_ok` po uložení volá `opts_changed`, takže se ikony překreslí hned.
- **Ověřeno v emulátoru:** kompas měří → baterie bliká; `DRAIN = 1` → svítí trvale; zpět `0` → bliká.

### 3.39 Spodní lišta: teplota (`25.0°C`)
- **Účel:** Další volba spodní lišty: nahoře datum, dole teplota.
- **Jak funguje:** `tempView` = `{PNL_DATE_TOP, PNL_TEMP}` (tovární panel teploty `0x4F0FC` z módu `ALTI`, jednotky podle nastavení), index `TEMP_IDX = ZU_IDX + 1` v `lowerList`. Na ciferníku firmware teplotu sám neměří, proto `temp_tick` (z `dst_main`) při zobrazené teplotě jednou za minutu (`TMP_CNT`) vrátí stav měření `TEMP_ST` (`0x20003A54`) z `2` na `0` a zavolá `TEMP_MEAS` (`0x2F8D6`).
- **Ověřeno v emulátoru:** `77°F` (emulátor má imperiální jednotky, `25,0 °C`).
- **Dotčená místa:** `FUNC`: `TEMP_MEAS`; `RAM`: `TEMP_ST`; `DATA`: `PNL_TEMP`.

### 3.40 Kritický stav baterie: ikona bez dílků
- **Účel:** Rozlišit `low` (jeden dílek) a kritický stav (prázdná ikona, jen obrys).
- **Tovární chování:** ikona má 3 piny: `SEG 12` obrys (`appBatteryBoardPanel`, pole `0x81`, getter vrací konstantu `1`), `SEG 11` horní dílky (`appBatteryVoltagePanel`, pole `0x82` = `!BATT_LOW`) a `SEG 10` poslední dílek (`appBatteryLowPanel` `0x4F12C`, pole `0x81`). `BATT_LOW` (`0x20003911`) nastaví SVD pod `2700 mV`.
- **Jak funguje:**
  - Getter pole `0x81` → `batt_get_board`, `0x82` → `batt_get_seg` (oba respektují `Batt. ind.`, 3.41).
  - Nepoužité pole `0x9C` (žádný panel, nikdy se nenotifikuje) je `FLD_CRIT`: záznam `FIELD_TAB` = `{1, batt_get_low, BATT_LOW}`. `critPanel` = `{0, BLOW_NAME, FLD_CRIT, BLOW_DATA}` nahradí tovární panel posledního dílku ve všech potomcích (`SITE["BATT_LOW_REFS"]`: ciferník a 4 rámečky módů) i v literálu tovární překreslovací funkce stavu (`SITE["BATT_LOW_LIT"]` `0x2C2B4`). `batt_get_low` vrací `0` při kritickém stavu (`batt_crit`: `BATT_LOW` a napětí `≤ CRIT_MV = 2500 mV`).
  - `batt_crit_upd` (z `icons_tick`) při změně stavu (`CRIT_LAST`) zavolá `NOTIFY(FLD_CRIT)`.
- **Ověřeno v emulátoru:** OK → piny `10, 11, 12`; `low` (`2600 mV`) → `10, 12`; `2500 mV` → jen `12`.
- **Dotčená místa:** `RAM`: `BATT_LOW`; `DATA`: `PNL_BATT_LOW`, `FIELD_TAB`; `IDS`: `FLD_CRIT`; `SITE`: `BATT_LOW_REFS`, `BATT_LOW_LIT`.

### 3.41 `Settings → General → Batt. ind.` (Always / Only low)
- **Účel:** Při `Only low` se ikona baterie nikde nezobrazuje, dokud není baterie slabá (pak jeden dílek, v kritickém stavu žádný).
- **Jak funguje:** obecný editor `GE_ID 12` (`Always` / `Only low`, `biWords`), `biRec` (`BIND`, `EE_BIND`), view `appBattIndSettingView`. `batt_vis` = `BIND = 0` nebo `BATT_LOW`. Gettery `batt_get_board` / `batt_get_seg` / `batt_get_low` při `!batt_vis` vrací `0`. `opts_changed` po uložení notifikuje všechna tři pole.
- **Ověřeno v emulátoru:** `Only low` + OK → všechny piny zhasnuté; `Only low` + `low` → `10, 12`; `Only low` + kritický → `12`.

### 3.42 Spodní lišta: graf tlaku
- **Účel:** Minigraf barometru ve spodní liště (nahoře datum).
- **Jak funguje:** `bgView` = `{PNL_DATE_TOP, PNL_BGRAPH}` (tovární panel grafu `0x4F06C` z módu `BARO`), index `TEMP_IDX + 1`, poslední položka (`LROW_N`).
- **Dotčená místa:** `DATA`: `PNL_BGRAPH`.

### 3.43 Spodní lišta: pořadí a `BACK` zpět
- **Účel:** `DOWN` cyklí spodní lištu dopředu, `BACK` (krátký stisk na odemčeném ciferníku) dozadu. `Dual time` a `Zulu` jsou hned za sebou.
- **Pořadí (`lrowOrd`):** `0` sekundy, `1` dual time, `ZU_IDX` Zulu, `2..LOWER_N-1` (východ / západ slunce, kroky, měsíc, odpočet, stopky), `LOWER_N` baterie, `LOWER_N+1` datum, `TEMP_IDX` teplota, `TEMP_IDX+1` graf.
- **Jak funguje:**
  - `SITE["BL_LROW_NEXT"]` (2× `bl LROW_NEXT` `0x2D878` v továrním posunu lišty) → `lrow_next`: najde aktuální index v `lrowOrd` a vrátí další viditelný (`lrow_step`). Viditelnost `lrow_vis(k)` = tovární `LROW_NEXT(k − 1) == k` (tovární hledání přeskakuje skryté: dual time bez nastavení, kroky, Zulu přes `zu_hide`).
  - `BACK` (`0x59`) v `cave:` ve stavu `DOWN_HOLD = 4` (začaté podržení pro svítilnu): vynuluje `DOWN_HOLD`, zastaví animaci (`CROWN_STOP`), zavolá `lrow_back` a událost předá dál továrnímu handleru. `lrow_back` nic neudělá, když je lišta zakázaná (`LROW_EN`) nebo když by tovární `BACK` mazal doběhnutý odpočet / stopky (`LROW_OBJ[4] / [26] == 1` a `[5] / [27] == 1`). Jinak najde předchozí viditelný index, nastaví `LROW_IDX` na index před ním, zavolá tovární přípravu `LROW_PRE` (`0x2D940`), index vrátí a překreslí panel (`modeFwd(LOWER_PNL, 4)`, zápis indexu, `modeFwd(LOWER_PNL, 1)`).
  - Podržení `BACK` (svítilna) a `DOWN + BACK` (`Update`) fungují dál: obě se rozhodnou před puštěním `BACK`.
- **Ověřeno v emulátoru:** `DOWN`: `1, 9, 2, 4, 7, 8, 10, 11, 0`; `BACK` přesně opačně; `Dual time` ↔ `Zulu` vedle sebe. Podržení `BACK` → svítilna, `DOWN → +BACK` i `BACK → +DOWN` → `Update`.
- **Dotčená místa:** `FUNC`: `LROW_NEXT`, `LROW_PRE`; `SITE`: `BL_LROW_NEXT`, `LOWER_PANEL`.

### 3.44 `About → Battery` (% a mV)
- **Účel:** Na konci seznamu obrazovek `About` (za `Anatel`) ukázat stav baterie v procentech a napětí v mV.
- **Jak funguje:** `VIEW_ANATEL` (`0x53FA8`) dostane rozšířené potomky `anaChildren` (kopie + šipka dolů, počet `0x1E08`) a klávesy `anaKeys` (kopie + `{abt_open, 0x49}`, počet `5`). `abt_open` otevře `abtView`: nahoře `"Battery"`, `T_FN` → `abt_pct_r` (`batt_pct`, stejná tabulka jako `Batt: xx%`) a `abt_mv_r` (napětí), šipky, klávesy `BACK` / dlouhý `BACK` z tovární tabulky a `UP` (`abt_up`: `REPLACE_VIEW` zpět na `Anatel`).
- **Ověřeno v emulátoru:** `Anatel → DOWN → Battery` (`100 %`, `4000 mV`), `UP` → `Anatel`.
- **Dotčená místa:** `FUNC`: `REPLACE_VIEW`; `DATA`: `VIEW_ANATEL`.

### 3.45 `Tools → Apps → Storm dist.` (vzdálenost bouřky)
- **Účel:** Změřit čas mezi bleskem a hromem a spočítat vzdálenost.
- **Jak funguje:** `sdView`: `NEXT` (`sd_next`) při stavu `0` spustí měření (`SD_ST = 1`, `SD_T = 0`, uzel `TNODE = {nmSdTimer, 0, sd_tmr_cb, 0}`, `TMR_START(TNODE, 1)`), ve stavu `1` ho zastaví (`SD_ST = 2`), ve stavu `2` začne znovu. `sd_tmr_cb` přičte tik a vrátí periodu `1` (1 tik softwarového časovače = 100 ms, změřeno v emulátoru: 40 tiků za 4 s). Při měření se ukazují sekundy `x.x` (`sec`), po zastavení vzdálenost `ms × 343 / 1000` m jako `x.xx` `km`. Odchod (`0x04`, `sd_exit`) časovač zastaví (`TMR_STOP`).
- **Ověřeno v emulátoru:** 3 s + reakce → `1.20 km`.
- **Dotčená místa:** `FUNC`: `TMR_START`, `TMR_STOP`.

### 3.46 `Settings → Compass → Mag. field`
- **Účel:** Ukázat velikost magnetického pole naměřenou senzorem (kontrola rušení a kalibrace). Jednotka `µT` (na displeji `uT`), zemské pole má zhruba `25–65 µT` (`0,025–0,065 mT`), proto ne `mT`.
- **Jak funguje (1.2.3):** `mf_enter` nastaví `MF_ON` a zavolá `mf_wake`: vynuluje `CS_CTR`, a pokud senzor neběží, přepne stav kompasu `CS_STATE` (`0x20003955`) z `3` (uspaný; tovární `CS_START` stavy `1/2/3` nemění, se stavem `3` by už nikdy neusnul) na `2`, zavolá `CS_START` a nastaví `MF_OWN`. Senzor pak usne po době `Compass → Sleep` (tovární 2Hz tik: `CS_STOP` + stav `3`). `dst_main` při `MF_ON` každou sekundu jen notifikuje pole. `mf_val_r`: `|B| = isqrt(x² + y² + z²)` z `MAG_XYZ` (`0x200035A4`, jednotky `0,1 µT`), vypsáno `x.x`. Spodní řádek `mf_unit_r`: `"uT"`, při uspaném senzoru (`CS_RUN = 0`) `"Compass off"`. `UP` / `DOWN` (`0x41` / `0x49`, `mf_resume`) senzor znovu probudí (`mf_wake`). `mf_exit` senzor vždy zastaví (běží-li) a uspaný stav `3` vrátí na `2`, aby kompas nezůstal „spící“. Oprava 1.2.3: vstupní klávesa `0x01` přichází do view víckrát, druhé volání `mf_enter` (senzor už běží) vynulovalo `MF_OWN`, takže `mf_exit` senzor nevypnul a ten běžel po odchodu dál až do `Compass → Sleep`. Ověřeno: `BACK` do menu `Compass` → `CS_RUN 0` hned, dlouhý `BACK` na ciferník taky. Do 1.2.2 view nuloval `CS_CTR` každou sekundu (senzor nikdy neusnul).
- **Fyzika:** `|B|` je velikost vektoru, při otáčení hodinkami se nemění (mění se jen směr, tedy `x`, `y`, `z`). Hodnota se pohne jen u magnetu, oceli, elektroniky nebo jinde na Zemi. Statická hodnota při otáčení tedy není chyba.
- **Menu se samo zavře:** tovární menu se po ~20 s bez klávesy vrátí na ciferník (`mf_exit`), uživatel to tak chce nechat.
- **Ověřeno v emulátoru:** `Sleep 10 s`: senzor běží (`CS_CTR` roste o 2/s), po 10 s `CS_RUN 0`, stav `3`, dole `Compass off`; `UP` → běží, stav `2`, za dalších ~10 s znovu usne; `DOWN` probudí; `BACK` → senzor vypnutý, stav `2`. Emulátor magnetometr nesimuluje → `0.0 uT`.
- **Dotčená místa:** `FUNC`: `CS_START`, `CS_STOP`; `RAM`: `MAG_XYZ`, `CS_CTR`, `CS_STATE`, `CS_RUN`.

### 3.47 `Settings → Alti-baro → Indicator` (Inline / Off / Trend) a podtržení `Tools`
> Od 1.4.2 navíc `Hidden` (3.73).

- **Účel:**
  - `Inline` (výchozí): ciferník podtrhne `ALTI / BARO / DIVE` podle profilu (3.30) a obrazovky `ALTI`, `BARO`, `COMP`, `DIVE` mají vždy podtržené `Tools` (poslední pozice), takže je jasné, že nejde o ciferník.
  - `Off`: tovární chování (rámečky módů i ciferníku beze změny).
  - `Trend`: podtržení jako v originále (bez `Inline`), ale indikátor trendu tlaku na ciferníku a v módu `ALTI` svítí jen při profilu `Barometer` (v módu `BARO` beze změny).
- **Jak funguje:**
  - Obecný editor `GE_ID 13` (`inWords`: `Inline`, `Off`, `Trend`), `inRec` (`IND`, `EE_IND`), view `appIndicatorSettingView`.
  - `ind_sync` (z `icons_tick`, `ab_notify`, `ab_water`, `boot_b`, `opts_changed`): `WF_V = IND ≠ 0 ? 3 : AB_STATE`, `MF_V = IND ≠ 0 ? 1 : 2`, `TR_V = (IND == 2 && AB_STATE ≠ 1) ? 2 : AB_STATE`. Při změně na ciferníku překreslí `abSel` a `trSel`, v módu `ALTI` jen `trSel`.
  - Rámečky módů (`SITE["MODE_FRAMES"]`, potomek rámečku ve view `ALTI`, `BARO`, `COMP`, `DIVE`) → select panely `mfAlti / mfBaro / mfComp / mfDive` na `MF_V`: `0` → `PNL_SNZ_FRAME` (rám `Tools`, druh `1`; tovární rám `Tools` druhu `6` se uvnitř módů nekreslí, od 1.2.3 nepoužito), `1` → tovární rámeček módu (`Off`, `Trend`), `2` → skupina `mfAltiB…` (druh `2`) = tovární rámeček módu + `PNL_SNZ_FRAME` (`Inline`: podtržená položka módu i `Tools`). Do 1.2.3 měl `Inline` v módech jen podtržení `Tools`.
  - Indikátor trendu ciferníku (`SITE["CLOCK_TREND"]`, potomek 4 `appClockView`) a módu `ALTI` (`SITE["ALTI_TREND"]`, potomek 3 `appAltimeterView`) → `trSel` = `{3, TREND_NAME, TREND_LIST, 3, TR_SELI, TR_V}` (tovární seznam select panelu trendu, hodnota `2` nic nekreslí).
- **Ověřeno v emulátoru (porovnání displeje proti `Off`):** `Inline`: na ciferníku navíc jen podtržení profilu (řádek 23), v `ALTI / BARO / COMP` tovární podtržení módu a navíc podtržení `Tools` (1.2.3), indikátor trendu jako v originále. `Off`: tovární. `Trend`: podtržení všude tovární; indikátor trendu (řádek 1, sloupce 14–21) na ciferníku a v `ALTI` při profilu `Altimeter` zmizí a při `Barometer` svítí, v `BARO` a `COMP` beze změny.
- **Dotčená místa:** `DATA`: `PNL_COMP_FRAME`, `PNL_BARO_TREND`, `PNL_SNZ_FRAME`; `SITE`: `MODE_FRAMES`, `CLOCK_TREND`, `ALTI_TREND`; `IDS`: `EE_IND`.

### 3.48 `Settings → Alti-baro → Reference → Save ref` (`Custom 1..3` → `Set / Save / Edit`)
- **Účel:** Tři uložené referenční výšky (např. doma, chata), které jde jedním kliknutím nastavit jako referenci výškoměru.
- **Jak funguje:**
  - `srefView` (menu `Custom 1/2/3`) → `slot0..2View` (menu `Set`, `Save`, `Edit` se společnými položkami, vlastní `NEXT` → `slot_next0..2`; položka = `SLOT_CUR[0] + SLOT_CUR[1]`).
  - `Set`: pokud slot není prázdný (`0x8000`), `ref_apply`: `ALT_GET`, `SLP_GET`, `ALT_SET(výška)`, `SLP_GET`, `REF_ADJ(dAlt, dSlp)` (stejná cesta jako tovární ruční reference), pípnutí, zpět.
  - `Save`: uloží aktuální výšku (`ALT_GET`, oříznutí `-500..9000 m`) do slotu, `PERS_SAVE(refsRec)`, pípnutí, zpět.
  - `Edit`: `refEdView` (nahoře `Custom N`, velkými číslicemi metry, dole `m`): `UP` / `DOWN` ±1, podržení (`0x43` / `0x4B`, opakování) ±10, `NEXT` uloží, `BACK` zruší.
  - `refsRec` = `{6, REFS, 3 × 0x8000, EE_REFS}`, načte `boot_b`. Hodnoty jsou vždy v metrech (i při imperiálních jednotkách).
- **Ověřeno v emulátoru:** `Save` uložil `0 m`, `Edit` `4 m`, `Set` nastavil výšku (`13 ft = 4 m`). Podržení `UP` 3 s → `231`, `DOWN` 2 s → `100`; `BACK` neuloží.
- **Dotčená místa:** `FUNC`: `ALT_GET`, `ALT_SET`, `SLP_GET`, `REF_ADJ`; `IDS`: `EE_REFS`.

### 3.49 Zjištění: tovární firmware při slabé baterii nepípá
- Firmware při nastavení `BATT_LOW` jen překreslí ikonu (pole `0x81` / `0x82`), žádný tón ani alert. Volba v `Alerts` proto není potřeba.

### 3.50 Animace kolečka při zamykání / odemykání (podržení `Light`)
- **Účel:** Podržení `Light` (zámek tlačítek) ukazuje stejné kolečko kolem displeje jako ostatní dlouhé stisky.
- **Tovární chování:** Dlouhý stisk `Light` (`0x64`) zpracuje tabulka kláves `{fn, 0x64}`, `fn` (`0x4A060`) přepne bit 0 `KEYLOCK` a notifikuje pole `4`. Tabulka `{0x47680, 4}` (odkaz `0x5456C`) má ještě `0x5C`, `0x74`, `0x01`. Dispečer kláves (`0x2CA7E`) volá všechny shodné položky, návratová hodnota se ignoruje. Funguje jen na ciferníku (zamčeném i odemčeném), v menu se zámek nepřepíná. Surový bit tlačítka `Light` je `8` (filtr `0x35558`).
- **Jak funguje:** `SITE["LOCK_KEYS_REF"]` (`0x5456C`) → `{lockKeys, 7}`. Build zkopíruje 4 tovární položky do `lockKeys` a za ně jsou `{lk_press, 0x60}`, `{lk_stop, 0x61}`, `{lk_stop, 0x64}`. `lk_press`: při `DOWN_HOLD = 0` a držení jen `Light` (`held_mask = 8`) nastaví `DOWN_HOLD = 6`, `CPROG = 0` a `CROWN_START`. `lk_stop` ve stavu `6` kolečko zastaví (krátké puštění nebo dlouhý stisk; zámek přepne tovární `0x64`). `crown_chk_hook` ve stavu `6` vyžaduje držení jen `Light`.
- **find_anchors:** položka `{fn, 0x64}`, kde `fn` začíná `push; ldr r0,=KEYLOCK; ldrb; adds #1; lsls #31; lsrs #31; strb; movs r0,#4`, a jediný odkaz `{tabulka, 4}`.
- **Ověřeno v emulátoru:** ciferník: podržení `Light` → `DOWN_HOLD 6`, kolečko roste, po ~1,5 s zámek a kolečko zmizí; znovu → odemčeno, stejná animace; krátký stisk kolečko zastaví bez zámku. V `Settings` se nic nespustí (stejně jako tovární zámek).
- **Dotčená místa:** `SITE`: `LOCK_KEYS_REF`; `RAM`: `KEYLOCK`, `CROWN_PROG`; `FUNC`: `CROWN_START`, `CROWN_STOP`.

### 3.51 Podsvícení při tónech (priorita přerušení PWM)
- **Problém:** Při tónu kláves nebo budíku podsvícení problikávalo na vyšší jas a nedrželo nastavenou nižší úroveň.
- **Příčina:** Jas je softwarové PWM v přerušení `T16` (IRQ 13, `0x2C624`): čítač `0..19`, LED svítí, dokud je čítač menší než `LDUTY`. Spuštění zvuku (`SND_PLAY` `0x2B5B8` → `0x24CF0`) zapne rychlé přerušení RTC (IRQ 4, `0x29154`), které v obsluze krokuje sekvencer tónů. Všechna IRQ kromě IRQ 5 mají prioritu `3`, takže PWM čekalo, až sekvencer doběhne, a LED zůstala v posledním stavu déle → náhodně vyšší / nižší jas v rytmu tónu.
- **Oprava:** Inicializace NVIC (`0x2B1B8`) volá `0x2B158(irq, prio)`. `SITE["IRQ_PWM_PRIO"]` (`0x2B1EA`, `movs r1,#3` před `movs r0,#13`) → `movs r1,#1`: PWM přeruší i obsluhu zvuku. Obsluha PWM je krátká a port mění pod `cpsid i`, takže vyšší priorita nic jiného neblokuje.
- **Ověření:** emulátor časování přerušení věrně nesimuluje, ověřit jen na hodinkách.
- **Dotčená místa:** `SITE`: `IRQ_PWM_PRIO` (find_anchors: opcode `0x2103` a následující `0x200D`).

### 3.52 `Tools → Alarm → Nap alarm` (zdřímnutí)
- **Od 2.0.3 počítá zbývající sekundy, viz 3.151.** `nap_tick`, `NAP_H/M` a popis konce zvonění níže jsou původní řešení.
- **Účel:** Jednorázový budík za `15, 30, 45, 60, 90, 120, 150` nebo `180 min` od spuštění. Zvoní jako ostatní budíky (stejné `Snooze`, `Alarm light`), na obrazovce `Turn off?` je nahoře `Nap alarm`.
- **Ovládání:** 4. položka menu `Alarm` (`alMenuItems`, počet `4`, string `STR_N+37` `"Nap alarm"`). Editor `napView` (`appNapAlarmView`): nahoře `Nap alarm`, uprostřed blikající `On / Off` (`UP/DOWN`), dole `at HH:MM`, když už běží. `NEXT` při `Off` zruší nastavený nap a vrátí se, při `On` přejde na délku: uprostřed `30 min` (`UP/DOWN` cyklicky), dole `at HH:MM` = kdy zazvoní. `NEXT` spustí (čas = teď + délka, na sekundu), uloží délku, pípne a vrátí se. `BACK` krok zpět / odchod bez změny. Čas dole je vždy 24h.
- **Jak funguje:** `nap_tick` (každou sekundu z `dst_main`): při `NAP_ON = 1` a shodě hodiny a minuty s `NAP_H/M` a sekundě `≥ NAP_S` nastaví `NAP_ON = 2`, `AL_FIRE = 4` (`NAP_FIRE`), `AL_HM` = čas zazvonění a spustí zvonění jako `al_minute` (`AL_RING_BUSY` → `AL_RING_END`, `AL_RING_START`). Při `NAP_ON = 2` čeká na `SNZ_IDLE ≠ 0` (zvonění i snooze skončily: zrušení, `Turn off?`, konec opakování) a pak `NAP_ON = 0` + `al_sync`. `al_sync` počítá `NAP_ON` mezi zapnuté budíky (ikona zvonku). `al_dismiss` hodnoty `AL_FIRE ≥ 3` ignoruje. `al_title` při `AL_FIRE = 4` vypíše `Nap alarm`. `boot_b` po startu nastaví `NAP_ON = 0` (nap restart nepřežije) a načte `napRec` (`EE_NAP`, výchozí `30 min`).
- **Ověřeno v emulátoru:** menu ukazuje `Nap alarm`, editor `Off → On → 30 min (at 11:30) → DOWN 15 min (at 11:15)`, `NEXT` → `NAP_ON 1`, cíl `11:15:32`, `AL_ON 1`; znovu otevřený editor ukáže `On` a `at 11:15`. S posunutým cílem: zazvonil (`appClockSnoozeView`), `BACK` → `NAP_ON 0`, `AL_ON 0`. Se `Snooze Off`: `appAlarmTurnOffView` s nadpisem `Nap alarm`, `NEXT` vypnul. Délka přežila restart, `DOWN` z `15` přetočí na `180` (cíl `14:00`).
- **Dotčená místa:** `IDS`: `EE_NAP`; `FUNC`: `AL_RING_BUSY`, `AL_RING_END`, `AL_RING_START`; `RAM`: `TIME`, `AL_HM`, `SNZ_IDLE`.

### 3.53 `Settings → Tones → Hourly beep` (Off / Always / Custom)
- **Účel:** Krátké pípnutí každou celou hodinu, volitelně jen přes den.
- **Ovládání:** vlastní view `hbView` (položka v `tones_items` za `Alerts`): nahoře `Hourly beep`, uprostřed `Off / Always / Custom` (`UP/DOWN`), dole u `Custom` rozsah `7-22 h`. `NEXT` u `Off`/`Always` uloží; u `Custom` pokračuje `Start time` → `End time` (hodina `07:00`, `UP/DOWN` po hodině, dokola `0..23`), pak uloží (`hbRec`, `EE_HB` `0x232`), pípne a vrátí se. `BACK` krok zpět / odchod beze změny.
- **Jak funguje:** `hb_tick` (každou sekundu z `dst_main`): mimo minutu `0` nastaví `HB_LAST = 0xFF`; v minutě `0` jednou za hodinu (`HB_LAST`) zkontroluje režim (`Always`, nebo `Custom` s hodinou v `HB_S..HB_E` včetně, při `HB_S > HB_E` přes půlnoc) a `SNZ_IDLE ≠ 0` (nepípá přes zvonící budík) a zavolá `BEEP(hbPat "  6 6", 2, 1)`. Druh `2` hraje i při vypnutých tónech tlačítek (tovární `BEEP` `0x256FA`: druh `0` jen s tóny, `1` podle `0x200003FF`, `2` vždy). `Off` nepípá nikdy.
- **Ověřeno v emulátoru (hook na `SND_PLAY`):** editor `Off → Always → Custom`, start `07 → 05`, konec `22 → 00` → `HB = 2, 5, 0`; pípá v `5:00`, `12:00`, `23:00`, `0:00`, v `4:00` a `1:00` ne; znovuotevření ukáže `Custom` / `5-0 h`; `Off` → nic. (Čas se v emulátoru posouvá zápisem `TIME+4..6` a `RAWSEC`.)

### 3.54 `Settings → General → Time-date → Snooze rep.` (1x … 12x)
- **Účel:** Kolikrát se odložený budík znovu ozve (továrně 12×).
- **Jak funguje:** `GE_ID 15` (`scWords` `1x..12x`, `scRec`, `EE_SNZC`, výchozí `12x`), položka v `td_items` za `Snooze`. `SITE["SNZ_REP_ARM"]` (`0x27A6C`, `movs r0,#12; ldr r1,=SNZ_REP` v `AL_RING_START`) → `bl snzc_arm` (vrátí `SNZC + 1` a `&SNZ_REP` `0x20003A68`, `strb` zůstává). Tovární odpočet snooze `SNZ_REP` snižuje, na `0` zazvoní naposledy a skončí.
- **Ověřeno:** `3x` → po zazvonění `SNZ_REP = 3`. Editor `12x → UP → 1x`.

### 3.55 `Settings → Alti-baro → Temp offset` (-10 … +10 °C)
- **Účel:** Korekce teploty, kterou na ruce zvyšuje teplo těla.
- **Jak funguje:** `GE_ID 16` (`toWords` `-10°C … +10°C`, znak stupně je `0x81`, `toRec`, `EE_TOFF`, výchozí `0°C`), položka v `ab_items`. `SITE["TEMP_STORE"]` (`0x2F776`, `ldrh r0,[r0]; ldr r1,=TEMP_VAL` v callbacku měření) → `bl temp_off`: přečte vzorek (`s16`, `0,1 °C`), přičte `(TOFF − 10) × 10` a vrátí `r1 = &TEMP_VAL` (`0x2000389C`). Korekce se tak projeví všude (ALTI, spodní lišta, °F přepočet až z opravené hodnoty).
- **Ověřeno:** `0 °C` → `250`, `+5 °C` → `300`, `-5 °C` → `200` (`TEMP_VAL` v módu `ALTI`); editor `0°C → DOWN DOWN → -2°C`.

### 3.56 `Settings → Alti-baro → Alt. alarm`
- **Účel:** Jednorázové pípnutí při dosažení nastavené výšky (stoupání i klesání). Jde úplně vypnout.
- **Ovládání:** `aaView` (select panel `aaSel` na `AA_STEP`): krok `0` nahoře `Alt. alarm`, uprostřed `On / Off` (`UP/DOWN`), dole `at 186 m`, když je zapnutý. `NEXT` při `Off` vypne a uloží; při `On` přejde na výšku (velké číslice, `m`, `UP/DOWN` ±1, podržení ±10, rozsah `-500..9000`, výchozí aktuální výška). `NEXT` zapne: uloží cíl a stranu (`AA_SIDE` = aktuální výška ≥ cíl), pípne, zpět. `BACK` krok zpět / odchod.
- **Jak funguje:** `aa_tick` (každou sekundu): při `AA_ON = 1` porovná `ALT_GET` s cílem; když se strana změní, `AA_ON = 0` (uloží), otevře `aaAlView` (`appAltAlarmAlertView`: nahoře `Alt. alarm`, uprostřed velká cílová výška, dole `Turn off?`, rámeček a šipky jako budík bez snooze) a `BEEP(aaPat "656565   ", 2, 30)`. Podsvícení podle `Time-date → Alarm light` (`ALLT`): `On` → svítí po celou dobu alarmu jako u budíku (`al_light`), po zavření doběhne normální timeout; `Off` → nesvítí. Libovolné tlačítko (`UP/DOWN/NEXT/BACK/Light`) alarm zavře (`SND_STOP`, `goBack`); `lock_view_cmp` view pustí i při zamčených tlačítkách. Hodnoty jsou vždy v metrech. Výška se mění jen v profilu `Altimeter` (v `Barometer` firmware výšku drží).
- **Zastavení zvuku (2.0.3):** tovární `SND_STOP` (`0x2B59A`) jen ztlumí bzučák, jeho 100ms tik hraje melodii dál. S vypnutými tóny kláves tak alarm po zavření zněl dál. `snd_stop` proto volá i `SND_RESET` (`0x2B600`, prázdná melodie). Používá ho `Alt. alarm`, opakovaný odpočet, ukázka tónu budíku a `Stealth`.
- **Ověřeno:** editor `Off → On → 186 m`, znovuotevření `On / at 186 m`; bez překročení ticho, po překročení (`AA_ALT` přepsán pod aktuální výšku) obrazovka `Alt. alarm` / `-1000` / `Turn off?`, `aaPat` (opakování 30) a `AA_ON 0`, `DOWN` zavře zpět na ciferník; `Alarm light On` → svítí celou dobu, po zavření zhasne, `Off` → nesvítí; `Off` v editoru → `AA_ON 0`, žádný zvuk.
- **Dotčená místa:** `FUNC`: `ALT_GET`, `BEEP`, `SND_STOP`, `LIGHT_ON_TMR`; `RAM`: `ALLT`; `IDS`: `EE_AALT`.

### 3.57 Animace kolečka se dotočí celá (1.2.4)
- **Problém:** tovární časovač kolečka (`CROWN_START`, 100 ms) přičítá `CROWN_PROG` po `11`, plné kolečko je `120` (renderer typu `0xB` `appSettingsMenuIndPanel`, `{.., 0x781A}` = max `0x78`). Dlouhý stisk přijde ~100 ms po 10. ticku, tedy při `110` (≈ 86 % pixelů prstence).
- **Oprava:** `SITE["CROWN_STEP"]` (`0x2CB80`, `adds r1,#11` → `#12`). 10. tick ukáže plných `120` a funkce se spustí o ~100 ms později. Platí pro všechna podržení (`NEXT` Settings, `DOWN` Light color, `BACK` svítilna, `UP` Apps, `Light` zámek). `COMBO_DONE` (`DOWN+BACK` → `Update`) `110 → 120`.
- **Ověřeno:** u všech pěti podržení `CROWN_PROG` `0x6C → 0x78` a ~100 ms poté nový view (zámek přepnut).

### 3.58 `Dual time` bez sekund a vedle `Zulu time` (1.2.4)
- **Sekundy:** `appDualTimeSettingView` má krokový editor (`OPT_EDIT`) se třemi záznamy hodina / minuta / sekunda; záznam sekund edituje sekundy hlavních hodin (`0x10B`, stejné jako `Time`). Build přepíše počet kroků `3 → 2` (`DATA["VIEW_DT_SET"]`, data editoru `+4`). Po minutě `NEXT` uloží a vrátí se.
- **Pořadí `Time-date`:** `Time, Dual time, Zulu time, Date, Calibr. RTC, Seconds ring, Snooze, Snooze rep., Alarm light, DST` (`td_items` dělí `gen/td_items.bin` na `0..24` a `24..36`).
- **`Calibration` → `Calibr. RTC`:** nový řetězec `STR_N+45` v položce menu i nadpisu editoru (tovární `189 "Calibration"` zůstává kompasu).

### 3.59 Kompas: vypnutí mimo kompas a 180 s při kalibraci (1.2.4)
- **Kalibrace:** během kalibrace (`RAM["CS_CAL"]` `0x20003959 ≠ 0`, nastavuje `0x28314`) tovární 2Hz tik po limitu nevypíná senzor, jen notifikuje `0x5C`, a kalibrační obrazovka skončí. Při `Sleep 10 s` se tak kompas nestihl zkalibrovat. `cs_lim_secs` vrací při kalibraci `180 s`, jinak `Compass → Sleep`; používají ho `cs_lim_r1`, `cs_lim_r2` i `cs_active`. Po kalibraci se vrací nastavená hodnota. `csleep_secs` (podsvícení v módu COMP) zůstává.
- **Pojistka `cs_guard` (každou sekundu z `dst_main`):** když senzor běží (`CS_RUN`) a není kalibrace, `Mag. field` ani mód `COMP` (`MODE_INDEX = 3`, i pod vyskakovacím oknem), zavolá `CS_STOP` a notifikuje `0x5C`. Tovární odchod z COMP vypnutí přeskočí při `0x20003965 ≠ 0` nebo stavu `1` (`0x2E664`), `Compass → Calibration` nechá senzor běžet v menu kompasu.
- **Ověřeno:** `Sleep 10 s` + kalibrace 20 s → pořád `cal 01`, `RUN 01`; `BACK` do menu → do 1,5 s `RUN 00`. COMP → NEXT / BACK / Settings → `RUN 00`.
- **Uspání jako tovární limit (1.4.2):** mimo COMP (bez kalibrace a `Mag. field`) `cs_guard` senzor vypne, a je-li kompas vzhůru (`CS_STATE` 1 / 2), nastaví stav `3` a `CS_UI` (`0x200003E8`) `4` jako tovární spánek po limitu (`0x2816C`) a notifikuje `0x5C`. Do 1.4.1 zůstal stav `2` a vstup do COMP šel tovární cestou „kompas vzhůru, senzor neběží“ (`0x2E4E4`: stav `3` + událost `0x547CC`), na hodinkách krátce prázdná obrazovka. Teď COMP rovnou ukáže spací obrazovku `Start / Compass`, `UP` kompas spustí. V emulátoru (bez magnetometru, `0x20000405 = 2` jako zkalibrovaný) ověřeno: po odchodu stav `3`, návrat do COMP bez resetovací cesty, `UP` → `CS_RUN 1`.
- **Dotčená místa:** `RAM`: `CS_CAL`, `MODE_INDEX`, `CS_STATE`, `CS_UI`; `FUNC`: `CS_STOP`.

### 3.60 `Seconds ring → Analog` (1.2.4)
- **Účel:** analogový ciferník po obvodu: hodinová ručička 2 čárky (4 pozice), minutová 1 čárka (2 pozice), stále zapnutý.
- **Prstenec:** `RING_ARC` (`0x2C548`, `ring, start, délka, op`) kreslí po `120` pozicích (`0x55384` = `{120, tabulka x,y}`), op `0` set, `1` clear, `2` xor. Tovární sekundový panel (`appTimeSecondCirclePanel`, data `0x5041C` = `{8, ring, 0x77 / 2, &pos}`) kreslí xorem 2 pozice od `2 × s`.
- **Jak funguje:** volba `6 = Analog` (`SR_MAX`), v editoru slovo `Analog`. `ring_tick_hook` drží prstenec jako `Always`. `SITE["RING_DRAW"]` (`0x43864`, `ldr r0,[r0,#4]; bl RING_ARC` v rendereru typu 8) → `movs r4,r0; bl ring_draw_hook`: pro data sekundového panelu v režimu Analog smaže celý prstenec a nastaví minutu (`2 × min`, 2 pozice) a hodinu (`(h mod 12) × 10 + min / 6`, 4 pozice od `−1`). Jiné panely typu 8 kreslí tovární cestou.
- **Ověřeno:** `10:10` → pozice `20–21` (min) a `100–103` (hod), `12:00` `119, 0–2`, `3:30` `34–37` a `60–61`, `23:59` překryv nahoře. Podržení `DOWN` (spinner) a puštění → prstenec čistý.

### 3.61 `Display → Raise sens.` (High / Middle / Low) (1.2.4)
- **Zjištění:** zvednutí ruky detekuje akcelerometr Bosch BMI2xx sám (funkce „wrist wear wake-up“, `INT_STATUS_0` bit 3, ovladač `0x39D34`). Parametry zapisuje firmware jednou při startu v `IMU_WWU_CFG` (`0x3A568`) do stránek funkcí 6–7 (`0x2F` page, `0x30` data). Buffer 16 × `u16`: `w1 = min_angle_focus = 1207`, `w2 = min_angle_nonfocus = 1752` (`2048 × cos` úhlu natočení za 1 s, tj. 54° a 31°), dál náklony `147/147/28/250`, `min_dur_moved 2`, `min_dur_quite 1`. Menší kosinus = je třeba víc natočit zápěstí.
- **Volby:** `High` = tovární, `Middle` `1100 / 1600` (~57° / 39°), `Low` `1024 / 1448` (60° / 45°, minima rozsahů Bosch).
- **Jak funguje:** `SITE["RTW_PARAM"]` (`0x3A6A6`, `add r0,sp,#16; b.n`) → `bl rtw_param_hook`. Hook mění `w1`/`w2` jen při `RTW_GO = 0x5A`, protože IMU init běží před načtením nastavení. `rtw_sens_apply` (po uložení v `ge_ok` a z `boot_rtws` po načtení nastavení, je-li ≠ High) při `IMU_READY` zavolá `IMU_WWU_CFG(IMU_DEV)` a obnoví advanced power save podle `IMU_CFG+10` jako konec továrního initu. Obecný editor `GE_ID 17`, položka hned pod `Raise to wake`.
- **Ověřeno v emulátoru (buffer před zápisem do čipu):** Middle `1100/1600`, Low `1024/1448`, High `1207/1752`; po restartu nejdřív tovární, pak zvolené. Emulátor akcelerometr nemá, skutečný účinek na gesto ověřit jen na hodinkách.
- **Dotčená místa:** `FUNC`: `IMU_WWU_CFG`, `IMU_APS`; `RAM`: `IMU_DEV`, `IMU_READY`, `IMU_CFG`; `SITE`: `RTW_PARAM`; `IDS`: `EE_RTWS`.

### 3.62 `Alti-baro → Sensitivity` (Default / 8 / 10 / 15 / 20 m) (1.2.4)
- **Tovární logika (`0x28AC0`, volá ji kontrola profilu `0x2A2FA`):** každých 80 s se uloží výška do dvouprvkové historie (`0x20003750`). Když se aktuální výška liší od té staré 80–160 s o `≥ 5 m` (`cmp r0,#5` po `ABS16`), profil přejde na výšku (trend a storm alarm stojí). Zpět na barometr až po `721 s` klidu (`0x2D1`).
- **Jak funguje:** `SITE["AB_MOVE_ABS"]` (`0x28AE4`, `bl ABS16`) → `bl ab_sens_abs`: vrátí `|Δ| + 5 − práh`, takže tovární `cmp r0,#5` porovnává s prahem z `asThr` (`5, 8, 10, 15, 20` m). Obecný editor `GE_ID 18`, slova `Default, 8 m, 10 m, 15 m, 20 m`, položka na konci `Alti-baro`.
- **Proč max. 20 m:** okno je 80–160 s. Chůze do kopce 300–500 m/h dá 7–20 m za okno, s vyšším prahem by se stoupání nepoznalo, barometr by ho bral jako změnu tlaku (falešný storm alarm) a výška by stála. Počasí ani silná fronta (6 hPa/h ≈ 2 m za okno) práh 5 m nepřekročí.
- **Ověřeno:** editor `Default → 10 m`; při `20 m` a rozdílu `7 m` vrací `−8` (klid), při Default by bylo `7 ≥ 5` (pohyb).
- **Dotčená místa:** `FUNC`: `ABS16`; `SITE`: `AB_MOVE_ABS`; `IDS`: `EE_ABSENS`.

### 3.63 `Time-date → TCXO RTC` (teplotní kompenzace RTC) (1.2.4)
- **Účel:** Ladičkový krystal 32 768 Hz se mimo bod obratu zpožďuje parabolicky: `Δf = −b·(T − T0)² ppm`. Korekce `Calibr. RTC` je pevná, `TCXO RTC` k ní podle naměřené teploty přidává teplotní část.
- **Ovládání:** vlastní view `tcxView` (položka v `td_items` hned za `Calibr. RTC`, `td_count = TD_N + 8`).
  - Krok 1: nahoře `TCXO RTC`, uprostřed `Off / On / Custom`. Dole u `On`/`Custom` živě aktuální odchylka a denní korekce, např. `-3.4ppm 0.3s`. Od 10 se píše bez desetinného místa (`-54ppm 4.7s`, `-122ppm 11s`), vejde se do 50 px. Bez čerstvé teploty `-- ppm`.
  - `Custom` → `NEXT` → krok 2: nahoře `Crystal`, uprostřed preset, dole jeho křivka (`-0.040 25°C`).
  - `NEXT` uloží (`tcxRec`, `EE_TCXO` `0x23A`), pípne a vrátí se. `BACK` vrací o krok, popř. odejde beze změny.
- **Křivky (`tcxTab`, `b` v 0,001 ppm/°C², `T0` v 0,1 °C):**

  | Volba | `b` | `T0` |
  |---|---|---|
  | `On` | 0,034 | 25 °C |
  | `FC-135` | 0,040 | 25 °C |
  | `CM7V` | 0,035 | 25 °C |
  | `Cold` | 0,034 | 20 °C |
  | `Warm` | 0,034 | 30 °C |
  | `Flat` | 0,030 | 25 °C |
- **Teplota:** `temp_off` (hook vzorku teploty `TEMP_STORE`) uloží surovou hodnotu před přičtením `Temp offset` do `TC_RAW` a vynuluje `TC_AGE`. Tak se zachytí každý vzorek: ze spodního řádku, z `ALTI` a `BARO` (měří samy) i z vlastního požadavku.
- **`tcx_tick` (1 s z `dst_main`):** při změně 10min slotu:
  - pokud je vzorek mladší než 1 h, přičte k `TC_US` hodnotu `b·d²·6/1000 µs` (`d = |TC_RAW − T0|`, omezeno na 60 °C). Čtení, zápis i strop jsou pod `cpsid`, protože `TC_US` čte i přerušení RTC.
  - zvýší `TC_AGE` a nastaví `TC_PEND`.
  - Požadavek se vyřídí voláním `TEMP_MEAS` (stav `TEMP_ST` jako u spodního řádku), ale ne v `ALTI` / `BARO` / `DIVE` (senzor tlaku tam měří sám) a ne během běžícího měření (`TEMP_ST = 1`).
  - Při `Off` se `TC_US` vynuluje.
  - Je-li nahoře `tcxView`, každou sekundu překreslí spodní řádek.
- **Denní korekce (`tick_hook`, RTC ISR, pod `cpsid`):** běží, když je nastaveno `Calibr. RTC ≠ 0` nebo `TCXO RTC ≠ Off`. Ve `03:00:30` jednou denně se k `ACC` přičte `CAL × 50 ms` a `tc_take`, tedy celé ms z `TC_US`; zbytek µs zůstane. Pojistky:
  - záporné `TC_US` se zahodí jako poškozené;
  - víc než 30 s za den se zahodí (reálné maximum je ~12,4 s);
  - neplatné `CAL` se bere jako `0`.

  `ACC` pak jako dřív posune `RAWSEC` o ±1 za každých celých 1000 ms.
- **Rozsahy (bez přetečení):**
  - `b·d² ≤ 40·600² = 14,4·10⁶`, `×6 = 86,4·10⁶ < 2³¹`, za 10 min max. 86,4 ms.
  - `TC_US` má strop 100 s.
  - Displej počítá `(b·d²/1000)·864 ≤ 12,4·10⁶`.
- **Ověřeno v emulátoru:**
  - editor `Off → On → Custom → Crystal` (FC-135…Flat, dole křivka), `BACK` o krok, uložení;
  - řádky `-0.1ppm 0.0s`, `-3.4ppm 0.3s`, `-21ppm 1.8s`, `-54ppm 4.7s`, `-122ppm 11s` a `-- ppm` při starém vzorku;
  - krok v 03:00 při 5 °C (`On`) přičetl přesně `8160 µs`;
  - ve 03:00:30:
    - `CAL 2` + 1500 ms → `ACC 600`, +1 s;
    - `CAL 0` + 2 345 678 µs → `ACC 345`, +2 s, zbytek 678 µs;
    - `CAL −10` + 200 ms → `ACC −300`;
    - záporné / 40s `TC_US` → zahozeno;
  - `ALTI` / `BARO` dávají vzorky teploty samy;
  - nejhlubší zásobník po bootu a cvičení UI je `0x200047B0`, tedy ~3,1 KB nad `FREE_RAM + 175`.
- **Dotčená místa:** `IDS`: `EE_TCXO`; žádná nová místa ve FW (rozšířeny `tick_hook`, `temp_off`, `dst_main`, `td_items`).

### 3.64 `Apps → Epoch time` (1.2.4)
> Od 1.4.2 je čas rozdělen na `HH:MM` a malé sekundy (3.67).

- **Ovládání:** třetí položka `Apps` (`appsItems`: `Storm dist.`, `Tide wave`, `Epoch time`; `appsCount = 3`), view `epView` (`appEpochTimeView`). Nahoře `Epoch time`, uprostřed místní čas `13:45:07` velkými číslicemi, dole Unix čas `1797770707`. Každou sekundu překresluje `ep_tick` z `dst_main`, pokud je `epView` nahoře. `BACK` zpět.
- **Výpočet (`ep_calc`):** dny od 1970 = `365·(y − 1970) + (y − 1969)/4 + epMonTab[m] + (přestupný rok a březen a dál) + d − 1`, `× 86400 + h·3600 + min·60 + s`. Pak se přičte Zulu posun `ZOFF` (Zulu = místní + `ZOFF`; `≥ 720` min znamená záporný posun). Bez nastaveného `Zulu time` (`ZOFF = 0`) se místní čas bere jako UTC. Rok mimo `1970..2099` → `----------`. Dny počítá sdílená `days70` (rok, měsíc, den → dny od 1970). Výsledek je `u32` (do roku 2106), tiskne se jako `I/100000` + `5` číslic (`PRINT_NUM` má strop).
- **Ověřeno v emulátoru:** shoda s `calendar.timegm` pro `2026-12-20 13:45:07` při `ZOFF 1380` (CET), `2024-02-29 23:59:50`, `2027-03-01 00:00:05` při `ZOFF 120`, `1999-12-31` a pro rok 1969 pomlčky. 10 číslic se do spodního řádku vejde.

### 3.65 Stopky: lap (1.2.4)
> Od 1.4.2 nahrazeno sekcí 3.68 (Time / Lap / Split, `BACK` záznamy nemaže).

- **Ovládání:** v `appStopWatchView`:
  - `NEXT` za běhu uloží kolo (stopky běží dál), při zastavených stopkách nedělá nic;
  - `DOWN` cyklí uložená kola `1: → 2: → … → 1:`;
  - na spodním řádku je až do prvního lapu tovární čas dne (`appTimeShortcutPanel`), pak délka kola `2: 0:12.3` (`M:SS.d`; od 10 min `12:03.4`, od hodiny `1:02:03`), po novém lapu ten nejnovější.
  - `BACK` (reset i odchod) a opuštění view (klávesa `0x04`) kola smažou.
  - Max. 30 kol, další se ignorují.
- **Jak funguje:** `build_corium.py` najde v potomcích `VIEW_SW`:
  - spodní panel (`appStopWatchLowerPanel` → šipky + čas). Jeho ukazatel přesměruje na `swLower` = šipky + select panel `swSel` `{čas, 0; swLapP, 1}` řízený `SW_KIND`.
  - tabulku kláves (`HND_KEYS`). Ukazatel míří na `swKeysRef`: `sw_exit` (`0x04`) a `sw_back` (`0x59`) nejdřív smažou kola a pak zavolají tovární handlery (`SW_K_EXIT`, `SW_K_BACK`). `sw_lap` (`0x51`) a `sw_dn` (`0x49`) jsou nové. Zbytek tovární tabulky je zkopírovaný (`gen/sw_keys.bin`).
  - Build ověří, že tovární tabulka `NEXT` ani `DOWN` nemá.
- **Čas stopek:** `RAM["SW_TIME"]` (`0x20003744`) = hodiny, minuty, sekundy, desetiny. `sw_now` ho čte pod `cpsid` a převede na 0,1 s. Kolo = rozdíl proti `SW_LAST`. Je-li čas menší (reset mezitím), počítá se od nuly.
- **Ověřeno v emulátoru:**
  - lap při zastavení ignorován; dvě kola a cyklení `DOWN`; formáty pod a nad hodinou;
  - `BACK` po pauze = reset a smazání, spodní řádek zpět na čas;
  - `BACK` za běhu = odchod a smazání; po návratu čas dne.
- **Dotčená místa:** `RAM`: `SW_TIME`; data `appStopWatchView` (ukazatel spodního panelu a tabulky kláves, hledané buildem).

### 3.66 `Apps → Tide wave` (příliv / odliv) (1.2.4)
- **Ovládání:** druhá položka `Apps`, view `tdView` (`appTideWaveView`).
  - Nahoře `Tide wave`, při listování na událost v jiný den datum `Mon 21.12.`.
  - Uprostřed graf jedné periody vlny se 3×3 tečkou uprostřed: u první události je střed „teď“, při listování je střed na zvoleném přílivu nebo odlivu.
  - Dole `High 22:25` / `Low 16:12`.
  - `DOWN` další událost (až 60 dopředu, ~31 dní), `UP` zpět.
  - `NEXT` otevře editor `High tide` (`tdEdView`): den → měsíc → hodina → minuta (`UP/DOWN`, dokola). Poslední `NEXT` uloží (`tdRec`, `EE_TIDE`), pípne a vrátí se. Rok se vezme letošní, a pokud by datum bylo v budoucnu, loňský. Bez reference je dole `NEXT: set` a graf je rovná čára.
- **Model:** poloviční denní slapový cyklus M2 s periodou `745,24 min` (`TD_P = 74524` v 0,01 min) od zadaného přílivu.
  - `td_r` = fáze teď; `td_event(e)` = čas a typ `e`-té další události (`první + e × P/2`).
  - Výška křivky (`td_amp`) podle stáří Měsíce (synodický měsíc `42524 min`, nov 2000-01-06 18:14 + 1,5 dne zpoždění): `2` řádky při hluchém dutí až `6` při skočném (`cos(4π·fáze)`).
  - Přesnost je zhruba ±30–60 min. Model nezná místní nepravidelnosti ani denní nerovnost.
- **Kreslení:** panel typu `8` (prstenec) s vlastním objektem `tdRing` = `{53 bodů, TD_PTS}`. Tovární renderer volá `RING_ARC` přes `ring_draw_hook`, který pro `tdGData` volá `td_draw`:
  1. smaže staré body (`op 1`);
  2. spočítá nové: 45 sloupců `x = 3..47`, `y = 16 − cos·výška`, kosinus ze 64prvkové tabulky `tdCos`;
  3. přidá 8 bodů kolem středu;
  4. nakreslí nové body (`op 0`).

  XOR továrního rendereru se tak nepoužije a nic nezůstane viset. `boot_tide` naplní `TD_PTS` platnými body. Každou celou minutu překreslí `td_tick` (volá ho `ep_tick`), je-li view nahoře.
- **Ověřeno v emulátoru:**
  - reference 20.12.2026 10:00 → `TD_REF 14184600` (shoda s Pythonem);
  - ve 13:05 `Low 16:12` (tečka na klesající části);
  - `DOWN` → `High 22:25` (tečka na vrcholu), `DOWN` → `Mon 21.12.` / `Low 04:37`, `UP` zpět;
  - bez reference `NEXT: set`;
  - zásobník po všech nových funkcích nejníž `0x200047A8`.
- **Dotčená místa:** `IDS`: `EE_TIDE`; rozšířen `ring_draw_hook` (bez nového místa ve FW).
- **Oprava (1.2.4, opravené vydání 21.12.):** tovární renderer typu `8` při každé aktualizaci pole zapisuje hodnotu pole na adresu `data + 12` (`0x43882 strb r5,[r0]`). V 1.2.4 tam byl ukazatel na konstantu ve flash (`tdZero`), takže hodinky po otevření `Tide wave` spadly na HardFault (PC `0x43882`, `0x5E554`). V emulátoru je flash zapisovatelná, proto se to tam neprojevilo. Teď je to bajt v RAM `TD_POS` (`FREE_RAM + 422`), který `boot_tide` a `td_enter` nulují. Test `t_flash.py` po projití všech nových funkcí porovná flash emulátoru s binárkou a hlásí 0 zapsaných bajtů.

### 3.67 `Apps → Epoch time`: čas se vejde (1.4.2)
- **Chyba:** `13:45:07` velkými číslicemi přetékal šířku 51 px (např. `00:01:00`).
- **Oprava:** uprostřed velké `HH:MM` (`ep_time_r`, styl `epStyBig` 37×14 px) a vpravo dole malé sekundy (`ep_sec_r`, `epStySec` x 38, y 7). Panel `epPanel` má 4 položky.
- **Ověřeno v emulátoru:** `13:00` + `26` se vejde, Unix čas dole beze změny.

### 3.68 Stopky: Time / Lap / Split, hodnoty přežijí odchod (1.4.2)
- **Ovládání:**
  - před startem (vynulované stopky) `DOWN` cyklí funkci spodního řádku `Time → Lap → Split` (`SW_MODE`); bez záznamů ukazuje slovo `Lap` / `Split`;
  - stopky spuštěné v `Lap` / `Split`: `NEXT` uloží značku (max. 30), `DOWN` listuje záznamy; `L2 0:12.3` = délka kola, `S2 0:24.6` = mezičas od startu;
  - v režimu `Time` je dole čas dne a `NEXT` nic nedělá;
  - `BACK` vždy jen odejde, stopky běží dál a záznamy zůstanou; po návratu se znovu zobrazí;
  - podržení `UP` (`0x44`): běží → zastaví; zastavené s časem → vynuluje (a smaže záznamy). Během držení se točí kolečko (`sw_up_press 0x40` → `up_spin`, stav `DOWN_HOLD = 5`; `swLowList` má panel `PNL_RING_IND`). Tovární kolečko kreslí přes XOR, takže pixel, který mezitím překreslil jiný panel (pravý okraj `x 50` po resetu z pauzy), zůstal svítit; za kolečkem je proto `spcPanel` (typ 8 na poli `0x77`, data doplní build geometrií kolečka) a `ring_draw_hook` jím při `CPROG = 0` smaže celý obvod.
- **Jak funguje:** tabulka kláves `swKeys` = `sw_enter 0x01`, tovární exit, `sw_back 0x59`, `sw_lap 0x51`, `sw_dn 0x49`, `sw_up_long 0x44` + zbytek továrních kláves (`gen/sw_keys.bin` bez `0x01`, `0x04`, `0x59`). `sw_up_long` volá tovární `UP` (`SW_K_UP`, stop) nebo tovární `BACK` (`SW_K_BACK`, reset). `SW_LAPS` drží kumulativní časy, `sw_sync` maže záznamy, když `SW_STATE` bit 6 (vynulováno). `SW_MODE`/`SW_KIND` nuluje boot. Na ciferníku se lap / split neukazuje (spodní řádek stopek jen při běhu, tovární chování).
- **Ověřeno v emulátoru:** cyklení před startem, `NEXT` při zastavení ignorováno, lapy za běhu, odchod za běhu i v pauze a návrat se záznamy, podržení `UP` z pauzy i za běhu.
- **Dotčená místa:** stejná jako 3.65; build navíc ověří, že tovární tabulka nemá `0x44`, `0x49`, `0x51`.

### 3.69 `Tools → Countdown → Repeat` (opakovaný odpočet) (1.4.2)
- **Ovládání:** v nastavení odpočtu podržení `UP` přepne Repeat (nadpis `Countdown` ↔ `Repeat`, pípnutí, `EE_CDRPT`). S Repeat odpočet v nule nezastaví, znovu nabije nastavený čas a běží dál. Zazvoní továrně a otevře `cdRpView` = obrazovka jako `Snooze?`: nahoře `Repeat?`, uprostřed zbývající čas, dole `No` / `Yes`. `Yes` (`DOWN`) = pokračuje, `No` (`BACK`) = odpočet zastaví. Bez odpovědi se opakuje nejvýš `Snooze rep.` + 1 krát (strop 12), pak se zastaví sám. Při držení `UP` se točí kolečko (jako jinde při dlouhém stisku). `cdRpView` je v `lock_view_cmp`, takže `Yes` / `No` fungují i se zamčenými klávesami.
- **Jak funguje:** `cd_zero` nahrazuje tři volání v nule (`BL_CD_TSTOP`, `BL_CD_STOP`, `BL_CD_RELOAD`; do 2.0.2 tři samostatné háčky, viz 3.151); s Repeat přeskočí stop, překopírují `CD_SET` do `CD_REM` a otevřou `cdRpView`. Horní kontejner nastavení dostal vlastní seznam `cdUpList` (nadpis `T_FN`), klávesy `cdKeys` = `cd_up_press 0x40` (spustí kolečko, jen mimo úpravu času), `up_spin_stop 0x04`, `cd_up_long 0x44`, `cd_up 0x41` + tovární bez `0x41` (`gen/cd_keys.bin`); `cdUpList` obsahuje i panel kolečka `PNL_RING_IND`. `c_tick` každou sekundu překresluje čas v `cdRpView`.
- **Ověřeno v emulátoru:** přepnutí, popup s `00:59` a nadpisem `Repeat?`, `Yes` běží dál, `No` zastaví (stav `04`), funguje i z ciferníku a se zamčenými klávesami; kolečko roste při držení `UP`.
- **Dotčená místa:** `FUNC`: `CD_STOP`, `CD_RELOAD`, `CD_TICK`; `DATA`: `PNL_SNZ_YESNO`, `PNL_CD_UPPER`, `PNL_CD_TITLE`; `RAM`: `CD_SET`, `CD_REM`, `CD_EDIT`; `SITE`: `BL_CD_*`, `CD_KEYS_REF`; `IDS`: `STR_COUNTDOWN`, `EE_CDRPT`.

### 3.70 Mód Baro: velký graf nahoře, tlak dole (1.4.2)
- **Zobrazení:** uprostřed místo tlaku graf 49 sloupců × 14 px, 0,5 hPa na pixel (tovární minigraf 1 hPa na pixel × 7 px, tedy 2× jemnější). Okno se centruje na průměr a poslední vzorek je vždy uvnitř. Spodní řádek: první položka je místo grafu tlak na hladině moře `1013.2 hPa` / `29.92 inHg` a cyklí dál s výškou, teplotou, odpočtem a stopkami. Minigraf zůstává na ciferníku (`bgView`).
- **Jak funguje:** graf = dva textové panely (`bgUpP`, `bgLoP`) ve fontu `5` (sloupcové glyfy `'0'` prázdný .. `'7'` 7 px); dolní řádek ukazuje úroveň `0..7`, horní zbytek `8..14`. Data: vlastní `BG_LOG` (49 × `u16` 0,1 hPa) posouvá `bg_shift_hook` spolu s továrním záznamem (`BL_BG_SHIFT`), `bg_adj_hook` ho posune při změně reference (`BL_BG_ADJ`). Vzorek, který nesedí s továrním bajtem (±1,5 hPa, např. po startu), se nahradí továrním. Build přepíše dítě 12 `appBarometerView` (`BARO_MID_CHILD`) na `bgMidPanel` a první položku seznamu spodního řádku (`BARO_LOWER_LIST`) na `bpLowView`.
- **Ověřeno v emulátoru:** rovný průběh, klesající s vlnkou, schody po 1 hPa; spodní řádek `1013.2 hPa`, `29.92 inHg` a cyklení.
- **Dotčená místa:** `FUNC`: `BG_SHIFT`, `BG_ADJ`; `DATA`: `PNL_BARO_MID`, `LV_BGRAPH`; `RAM`: `BG_STOCK`, `PUNIT`; `SITE`: `BL_BG_SHIFT`, `BL_BG_ADJ`, `BARO_MID_CHILD`, `BARO_LOWER_LIST`.

### 3.71 `Time-date → DST`: Off / EU / USA / Australia (1.4.2)
- **Pravidla (`dstRules`, místní čas):** EU poslední neděle března 02:00 → poslední neděle října 03:00; USA druhá neděle března 02:00 → první neděle listopadu 02:00; Australia (jih) první neděle října 02:00 → první neděle dubna 03:00 (léto přes Nový rok). `dst_sun` najde neděli, `dst_want` vrací požadovaný stav. Editor je obecný (`dzRec`, `dzWords`, `EE_DSTZ`). Při prvním startu `boot_c` převede starou volbu (`DSTV` On → EU, Off → Off).
- **Ověřeno v emulátoru:** přechody EU, USA i Austrálie oběma směry, převzetí stavu bez posunu (AU leden = léto, AU červenec = zima, US červenec = léto, US 13. 3. 2027 = zima, EU prosinec = zima), Off → `0xFF`, převod z EEPROM, editor `Off / EU / USA / Australia`.
- **Dotčená místa:** `IDS`: `EE_DSTZ`.

### 3.72 `Seconds ring → Analog`: jednou za minutu (1.4.2)
- **Změna:** ručičky se kreslí jen při změně minuty (`RA_MIN`): minutová 1 segment na pozici `2 × min`, hodinová 2 segmenty od `(h mod 12) × 10 + min / 6`. `ring_tick_hook` v Analog drží tovární minutový čítač a sekundový notify přeskočí, dokud se minuta nezmění.
- **Ověřeno v emulátoru:** 23:59 → segmenty 118 a 119, 0; 00:00 → 0, 1; mezi sekundami beze změny.

### 3.73 `Alti-baro → Indicator → Hidden` (1.4.2)
- **Změna:** čtvrtá volba vypne trend na ciferníku i podtržení (rámečky jako Off, `TR_V = 2`).
- **Ověřeno v emulátoru:** ikona trendu zmizí, Off ji ukazuje.

### 3.74 `Tones → Alarm tone` (1.4.2)
- **Ovládání:** nová položka `Tones`: `Default` (tovární `002244`), `Rising`, `Chirp`, `Double`, `Melody`, `Siren`. `UP/DOWN` mění a melodii jednou přehraje (200 ms po stisku přes soft timer, aby ji nepřebil zvuk tlačítka; `SND_PLAY` s počtem opakování 0), `NEXT` uloží, `BACK` ruší. Odchod z editoru ukázku zastaví (`at_exit`, `at_ok`); pojistka v `c_tick`: když ukázka hraje (`AT_TON = 2`) a `atView` už není nahoře, zastaví přehrávač, pokud v něm je naše melodie (`SND_PAT`), takže skutečný alarm nikdy neutne. Platí pro budíky i `Nap alarm` (oba jdou přes alert `0`).
- **Jak funguje:** `alert_play_hook` pro alert `0` zavolá `at_pat` a nahradí vzor (počet opakování zůstává tovární). Budík se nikdy neztlumí.
- **Ověřeno v emulátoru:** ukázka `Siren` / `Double`, uložení `Melody`, `Nap alarm` zvoní `0247 742 …`.
- **Dotčená místa:** `DATA`: `AT_STOCK`; `RAM`: `SND_PAT`; `IDS`: `EE_ATONE`.

### 3.75 `General → Batt counter` (1.4.2)
- **Ovládání:** položka `General` (obě varianty menu). Nahoře `Batt counter`, uprostřed počet měsíců od výměny baterie, dole `months (16)` (baterie vydrží zhruba 16 měsíců). Bez data `--` a `NEXT: set`. `NEXT` otevře úpravu data výměny `den → měsíc → rok` (`UP/DOWN` dokola, nahoře `Changed`, dole `Day` / `Month` / `Year`); poslední `NEXT` uloží a pípne, `BACK` krok zpět.
- **Výpočet:** `(rok − rok0) × 12 + (měsíc − měsíc0)`, o 1 méně, pokud den v měsíci ještě nenastal; nikdy pod 0. Den se při uložení omezí délkou měsíce.
- **Ověřeno v emulátoru:** 17. 9. 2025 → 21. 12. 2026 = `15`.
- **Dotčená místa:** `IDS`: `EE_BATTC`.

### 3.76 `Alti-baro → Reference → Pressure` (dříve `Sea level`), QNH / Real (1.4.2)
- **Ovládání:** položka `Sea level` se jmenuje `Pressure`. Zadá se tlak v továrním editoru (např. `1020 hPa`) a po potvrzení se vybere `QNH` (výchozí) nebo `Real`:
  - `QNH` = zadaný tlak je už přepočtený na hladinu moře a použije se jako reference výškoměru přímo (tovární chování);
  - `Real` = zadaný tlak je skutečný tlak čidla v místě; hodinky ho přepočtou na hladinu moře poměrem současné reference: `SLP = zadaný × SLP_old / ABSP` (zaokrouhleno, omezeno 880..1080 hPa).
  - `BACK` / podržení `BACK` ve volbě vrátí původní referenci. Zrušení editoru vrátí do menu beze změny. Výška se dopočte z nové reference stejně jako dřív (včetně posunu záznamů přes `REF_ADJ`).
- **Jak funguje:** položka menu `Reference` (`REF_SL_ITEM`) otevírá `pmView` a nese nový řetězec `STR_PRESSURE` (`strPrIdx`). Enter `pmView` otevře tovární editor (`VIEW_SL_ED`); jeho exit (`pm_ed_exit` místo `SL_ED_EXIT` v klávesách, `SL_ED_KEYS_CHILD`) zapíše `PM_RET` podle `ED_CONFIRMED` a zavolá tovární exit (ten už zadaný tlak použil jako QNH). Enter po návratu ukáže obecný editor `GE 19` (`QNH` / `Real`). `pm_ok` pro `Real` spočte novou hladinu moře z `SL_EDV` a `SL_OLD` a nastaví ji přes `pm_set_slp` (`SLP_SET` + `REF_ADJ`); `pm_back` / `pm_top` vrátí `SL_OLD`. Klávesy jsou posledním dítětem `pmView`. Když se `pmView` opustí jinak, `c_tick` stav smaže.
- **Ověřeno v emulátoru:** menu ukazuje `Pressure`; `Real 1000` v 500 m: reference 1071,7 → 1057,7 hPa; `QNH 1000` → 1000,0 hPa; `BACK` vrátí původní hodnotu.
- **Dotčená místa:** `FUNC`: `SL_ED_ENTER`, `SL_ED_EXIT`, `SLP_SET`, `ED_CONFIRMED`, `REF_ADJ`; `DATA`: `VIEW_SL_ED`, `SL_ED_KEYS`; `RAM`: `SL_OLD`, `SL_EDV`, `ABSP`; `SITE`: `REF_SL_ITEM`, `SL_ED_KEYS_CHILD`; `IDS`: `STR_SEALEVEL`, `STR_AIRP`, `EE_PMODE`.

### 3.77 Kolečko dlouhého stisku až po chvíli: sekundová ručička nebliká (1.4.2)
- **Chyba:** každý stisk `Light` (zamykání držením, 1.2.3) spustil kolečko a tovární přepínač oblasti kruhu (`selector 0x76`) hned přepnul kruh na `appMenuIndView`. Sekundová ručička tak zmizela až do puštění tlačítka; viditelné bliknutí, hlavně když stisk padl těsně před změnu sekundy (překreslení). Totéž u krátkého `DOWN`, `BACK`, `UP`.
- **Oprava:** funkce selektoru `0x76` (`SEL_SPIN_FN`, tovární `ldrb r0,[r0]`) je `sel_spin`: kolečko se ukáže, až když `CPROG >= 24` (2 kroky, asi 200 ms). Tick kolečka (`BL_CROWN_NTF`) po `notify 0x77` volá i `notify 0x76`, aby se přepínač přehodnotil. Krátký stisk kruh nechá být; dlouhý ukáže kolečko jako dřív (dočerpá se do plna před akcí).
- **Seconds ring Analog:** `ring_start_hook` po restartu kruhu nastaví `RA_MIN = 0xFF` a hned pošle `notify 0x17`, takže ručičky se po návratu kruhu nakreslí okamžitě (dřív čekaly na další minutu).
- **Ověřeno v emulátoru:** `Always` i `Analog`: stisk `Light` bez výpadku segmentů; držení `Light` ukáže kolečko po ~2 krocích a zamkne.
- **Dotčená místa:** `RAM`: `CROWN_PROG`; `SITE`: `SEL_SPIN_FN`, `BL_CROWN_NTF`.

### 3.78 Spodní řádek: další budík `ALARM 15:00` (1.4.2)
- **Zobrazení:** `ALARM 07:30` = čas budíku, který zazvoní jako další (3 budíky s dny opakování + `Nap alarm`). Když žádný budík není zapnutý, položka se při cyklení přeskočí (`zu_hide` pro `ALM_IDX`); kdyby byla zrovna vidět, ukáže `ALARM Off`. Překresluje se každou minutu.
- **Jak funguje:** `al_next` projde `AL_SLOTS` (zapnuté, maska dní přes `al_daymask`, `WEEKDAY`), pro dnešek bere jen budíky po aktuální minutě, jinak nejbližší den 1..7; `Nap` (`NAP_ON = 1`) přes `NAP_H:NAP_M`. Vrací `hh × 60 + mm` nebo `-1`.
- **Ověřeno v emulátoru:** po 13:00 v pondělí `07:30 Everyday` a `23:59 Weekdays` → `ALARM 23:59`; bez budíků se položka neukáže.

### 3.79 Spodní řádek: tlak a výška (1.4.2)
- **Tlak:** `prsView` = horní datum + `bpPanel` (tlak na hladině moře `1013.2 hPa` / `29.92 inHg`, stejný jako ve spodním řádku módu Baro, pole `0x38`).
- **Výška:** `altView` ukazuje aktuální výšku `1234 m` / `4049 ft` (jednotka `ALT_UNIT`, `----` bez platné hodnoty). Od 2.0.3 `alt_tick` (z `c_tick`) změří tlak hned po zobrazení řádku dvakrát po sekundě (hodnota se vyhlazuje, první měření by po velké změně ukázalo jen část) a pak každých 10 s (`PRES_REQ`, `ALR_CNT`), bez ohledu na stisky. Rychlé měření `ALTI_ON` má jen mód ALTI a appky. `row_cb` po změření řádek překreslí (`FIELD`).
- **Pořadí spodního řádku (`lrowOrd`):** sekundy, Dual time, Zulu, východ / západ, kroky, fáze měsíce, **další budík**, odpočet, stopky, baterie, datum, teplota, graf, **tlak**, **výška**.
- **Ověřeno v emulátoru:** cyklení ve správném pořadí, `29.92 inHg`, `0 ft`, rychlé měření zapnuto jen na řádku výšky, přechod do ALTI / BARO a zpět.
- **Dotčená místa:** `FUNC`: `ALTI_ON`, `ALTI_OFF`, `ALT_GET`; `RAM`: `ALT_UNIT`, `LROW_IDX`; `LOWER_*` (seznam spodního řádku).

### 3.80 Odpočet: pauza přežije odchod, dlouhé UP vynuluje (1.4.2)
- **Tovární chování:** `BACK` na pauznutém odpočtu (`CD_PAUSE` `0x20003A23 = 1`) odpočet vynuluje na nastavený čas a teprve druhý `BACK` odejde.
- **Teď:** klávesa `0x59` jde přes `cd_back`: pauznutý odpočet (a needituje se) jen odejde jako tovární odchod (`CD_LEAVE` `0x20003A1F = 1`, `GO_BACK`), zbylý čas i pauza zůstanou (tovární odchod `0x04` obnoví čas jen ve stavu reset). Jinak tovární `BACK` (`CD_K_BACK`). Tovární záznam `0x59` se z tabulky vyřadí (tabulka volá všechny shodné klávesy). Dlouhé `UP` (`cd_up_long`) na pauznutém odpočtu zavolá tovární `BACK` (reset na nastavený čas) a pípne, kolečko dlouhého stisku běží jako dřív. Na vynulovaném odpočtu dlouhé `UP` dál přepíná `Repeat`.
- **Ověřeno v emulátoru:** start, pauza `0:38`, `BACK` → ciferník, po 40 s a návratu pořád `0:38` pauza; dlouhé `UP` → `1:00`, kolečko roste; další dlouhé `UP` → `Repeat` přepnut.
- **Dotčená místa:** `RAM`: `CD_PAUSE`, `CD_LEAVE`, `CD_EDIT`; klávesy `CD_KEYS_REF` (počet + 5).

### 3.81 `General → Indicators`, `Alt. alarm` pod `Storm alarm`, Tide wave bez zbytků grafu (1.4.2)
- **Indicators:** nové podmenu `indView` (`appIndicatorsMenuView`, kurzor `IND_CUR`, řetězec `STR_N+52 "Indicators"`) s `Batt. ind.`, `Drain ind.`, `Timer ind.`; v `General` (obě varianty) hned pod `Auto-lock`, počet `GEN_N+4` / `GENA_N+4`.
- **Alti-baro:** `Alt. alarm` hned za továrními položkami (`Reference`, `Storm alarm`), pak `Abs. pres.`, `Indicator`, `Save ref`, `Temp offset`, `Sensitivity`.
- **Tide wave:** graf se kreslí body `RING_ARC` přes `tdRing` a při odchodu zůstaly v bufferu displeje pod menu až do návratu na ciferník. `td_exit` (klávesa `0x04`) body smaže (`RING_ARC(tdRing, 0, TD_NP, 1)`).
- **Ověřeno v emulátoru:** pořadí obou menu, otevření `Timer ind.` přes `Indicators`, `BACK` z grafu přílivu do `Apps` bez zbytků.

### 3.82 `Settings → Tones → Volume` (1.6.1)
- `VOL` 0..9 (1..10) mění střídu PWM všech tónů, `corium_d.s`. Budíky a odpočet zůstávají slyšet i při 1.

### 3.83 `Bluetooth?` před `Sync` a `Update` (1.6.1)
- Potvrzení `No / Yes` (`BT_TGT` = cílový view), i pro zkratku `DOWN + BACK`. `corium_d.s`.

### 3.84 Zamykání kláves ve všech módech (1.6.1)
- **Podmínka (`gl_allowed`):** zamknout jde na ciferníku a v módech (`VIEW_SP = 0`) a ve view, které si nevyžádalo automatický návrat (`AX_REQ = 0`). `Flashlight` (`FL_ON`) ne, zavírá se sám. Odemknout jde vždy.
- **Kolečko:** COMPASS a další obrazovky nemají tovární kruh, proto se kreslí vlastní XOR kruh (`gl_start`, `GL_HOLD`, `GL_LEN`). Pole `0x77` po tu dobu vrací 0 (`ring_val`).
- **Zámeček:** kde ho tovární obrazovka nemá (hlavně BARO), kreslí ho `lk_icon_tick` z `c_tick` (`LKI_ON`).

### 3.85 `Settings → General → Auto exit` (1.6.1)
- Tovární čtení timeoutu view (`VIEW_TMO`, bajt 9 struktury view, 4 volání `BL_VIEW_TMO`) vede na `auto_exit_hook`. Ten uloží požadavek do `AX_REQ` a hodnotu 30 s nahradí volbou z `axTab` (`Off`, 10, 30, 60 s).
- Výjimky (`axExcl` + `gen/ax_excl.bin`): dotazy budíku, výškového alarmu a odpočtu a Bluetooth drží 30 s.
- `Flashlight`, `Alti-baro → Abs. pres.`, `Log recorder` a appky mají timeout 0 a samy se nevrací. `Mag. field` ano, magnetometr odebírá proud. Nová appka má mít ve struktuře view počet dětí bez `0x1e00`.

### 3.86 `Time-date → Default TZ` a `Dual time` podle města (1.6.1)
- `DEF_TZ` po 15 minutách (`-48..56`), města v `dtCities` (posun, oblast letního času). `dt_delta` počítá rozdíl včetně letního času obou míst, `dt_dst_tick` ho hlídá jednou za minutu.

### 3.87 `Tools → Alarm → Sunrise al.` (1.6.1)
- Budík podle východu slunce, posun −60 až +60 minut po 15 (`SRA_ON`, `SRA_OFF`).

### 3.88 Appky `Tally`, `Boiling pt.`, `Level`, `Morse` (1.6.1)
- `corium_d.s`. `Level` si akcelerometr registruje jako vlastní klient, takže funguje i bez krokoměru. `Morse` dekódování: držení `UP` 0,3 s = čárka.

### 3.89 `Alti-baro → Memory` (1.6.1)
- `corium_e.s`: `Alti-baro` (480 vzorků po 30 minutách), `Log recorder`, `Logbook` (10 logů po 2048 bodech), `Rec interval`. Data leží v horní SRAM `0x20005FE0..0x20012000`, takže přežijí teplý restart, ne výměnu baterie ani flash. Neplatná výška (`-32768`) a tlak pod 300 hPa se nezapisují.

### 3.90 `Zulu time` jen `On / Off`, `Epoch` ve správném UTC (1.6.1)
- **Výpočet:** `zu_off` = (`DEF_TZ` + 1 h, když `DSTZ ≠ Off` a `DST_ST = 1`) v minutách; Zulu = místní čas − `zu_off` modulo 1440. Při `DST = Off` se hodiny berou jako standardní čas.
- **Volba:** `zuSetView` je obecný editor `GE_VIEW` (`geDesc` index 22, `zuWords`). Vypnutí na řádku Zulu přepne spodní řádek na sekundy (`zu_changed`).
- **Epoch:** používá `zu_off` i s vypnutým Zulu. Tisk je po částech 4 + 3 + 3 číslice, protože `PRINT_NUM` je 16bitový (dřív číslo o 65536 nižší, když posledních pět číslic přesáhlo 65535).
- **Ověřeno v emulátoru:** `12:34` UTC+1 → `11:34 Z`, `0:05` UTC+1 → `23:05 Z`, `22:00` UTC−5 → `03:00 Z`, `3:00` UTC+5:30 → `21:30 Z`, letní čas `13:00` UTC+1 → `11:00 Z`.

### 3.91 Spodní řádek: ikona zvonečku a vyplněné baterie (1.6.1)
- Budík a baterie mají místo textu ikonu z bodů (`almBellData`, `battIcData`, 45 bodů) a užší textové pole `icoSty`, které ikonu nepřemaže. Body se kreslí XOR, žádný se nesmí opakovat.

### 3.92 Podsvícení nebliká do rytmu tónů (1.6.1)
- Přerušení PWM podsvícení má prioritu 0 (`IRQ_PWM_PRIO`) a při běžícím PWM se nekalibruje ani nevypíná IOSC (`BL_IOSC_CAL`, `BL_IOSC_OFF`, `fast_off_hook`). V emulátoru ověřena jen nastavená priorita, blikání samotné lze potvrdit jen na hodinkách.
- **Délka pípnutí (2.0.3):** tovární `bl IOSC_CAL` před každým tónem zdrží přerušení, z toho dřív plynula chyba: s běžícím PWM se vynechal, takže pípnutí `LIGHT` trvalo v emulátoru 80, 100 nebo 120 ms podle toho, jestli se světlo rozsvěcelo, svítilo nebo zhasínalo (originál vždy 100 ms). `tone_cal_hook` teď pro každý tón vrací `IOSC_HZ` změřené při startu (`0x2B480`), kmitočet IOSC se nastavuje jen jednou v `SystemInit`. Měření po posledním tónu (za `BZ_STOP`) je nespolehlivé, protože `BZ_STOP` oscilátor vypíná. Ověřeno 54 stisků: všechna pípnutí 100 ms.

### 3.93 Kolečko dlouhého stisku vždy od 3 hodin (1.7.2)
- Tovární kruh i vlastní kruh zámku (`gl_start`) začínají na pozici 30 ze 120 (vpravo uprostřed), ve všech módech stejně.

### 3.94 `Level`: osy X, Y, Z (1.7.2)
- `NEXT` přepíná X → Y → Z. Osa Z kreslí čáru horizontu podle náklonu hodinek držených svisle. `corium_d.s`.

### 3.95 `About`: karty EEPROM a RAM (1.7.2)
- `DOWN` z karty baterie. EEPROM (64 KB) se čte po stránkách 128 B a počítají se stránky s daty, RAM ukazuje obsazenou část 128 KB. `corium_e.s`.

### 3.96 `Alti-baro → Memory` podle Suunto Core 1 (1.7.2)
- **Záznam:** žádná zvláštní obrazovka, řádek `Log` je dole v `ALTI` / `BARO` (při otevřeném logu i rozdíl výšky, stoupání, klesání) a v `DIVE`. `UP` spustí a zastaví, držení `DOWN` kolo, držení `UP` po zastavení uzavře log.
- **`Memory`:** `Alti-baro` (10 dní po 30 minutách), `Logbook` (seznam → `View` / `Lock` → souhrny → posuvný graf), `Rec interval` (1, 5, 10, 30, 60 s se zbývajícím časem).
- **RAM:** `0x20005FD0..0x2001D900`: 10 logů po 4096 vzorcích, 64 kolech a 16 navázáních, historie 480 vzorků. Přežije teplý restart (`log_check` zahodí nesmyslné hlavičky), ne výměnu baterie ani flash. Zamknout jde nejvýš 9 logů.
- Předloha je oficiální návod a tovární řetězce, snímky obrazovek originálního logbooku se nenašly.

### 3.97 Trvalé uložení `Dual time` (1.7.2)
- Ruční posun `Custom` se ukládá do `EE 0x262` (2 B + checksum), město dál v `0x25A`. Po restartu se předvybere uložený kontinent a město.

### 3.98 `Sunrise al.` počítá východ při vstupu (1.7.2)
- Editor zavolá tovární výpočet východu a západu sám, nečeká na spodní řádek ciferníku. Stejný postup používá `Sun compass`.

### 3.99 Kompas neusíná při kalibraci (1.7.2)
- Odpočet `Sleep` během kalibrace stojí, délka podsvícení se řídí spánkem kompasu.

### 3.100 `General` bez `Sync App` (1.7.2)
- Položka je jen vyřazená z obou variant menu, view a funkce zůstaly. `Update` beze změny (před ním dotaz `Bluetooth?`).

### 3.101 `Compass → Memory` (1.7.2)
- `Custom 1–3`, každý `Set / Save / Edit / Delete` (`cm_next0..2`, `azEdView`, `corium_f.s`). `Set` zapne `bearing lock` s uloženým azimutem a kompas podle potřeby probudí. Uložení `EE_AZ`, prázdný slot `0x8000`.
- Pořadí menu: `Memory`, `Calibration`, `Declination`, `Sleep`, `North`, `Mag. field`, `Tilt 3D`.
- Stejné `Delete` má `Alti-baro → Save ref`.
- **Pozor:** vybraná položka je `uxtb(kurzor + posun)`, posun bývá `0xFF`. Bez `uxtb` se spustí jiná akce.

### 3.102 `Compass → Tilt 3D` (1.7.2)
- **Od 2.0.3 se učí i z malých náklonů a hlídá tovární automatickou kalibraci, viz 3.152.**
- Tovární směr je plochý `atan2` z os X, Y (`HEAD_CALC`). `tilt_hook` při zapnuté volbě promítne magnetometr do vodorovné roviny podle akcelerometru.
- Tovární kalibrace nezná posun osy Z, `tl_fit` ho průběžně dopočítává při naklánění. Než ho zná, je směr plochý. Uložení v `EE_TILTZ` při zastavení kompasu.
- Akcelerometr běží jen s kompasem (`tilt_tick`). Když 12 hodin míří skoro kolmo, drží se poslední směr.
- **Ověřeno v emulátoru** podstrčenými vzorky: chyba do 6° při náklonu 20–60°. Znaménka os je nutné potvrdit na hodinkách.

### 3.103 `DIVE`: doba ponoru a největší hloubka (1.7.2)
- Řádky `dvTimeV` a `dvMaxV` v cyklu spodního řádku. Čas běží od 0,6 m, zastaví se pod 0,4 m a sčítá se. Odchod z módu obojí vynuluje.

### 3.104 Appky `Press O2`, `Sun compass`, `PIN memory` (1.7.2)
- **`Press O2`:** tlak kyslíku v % hodnoty u hladiny, tabulka standardní atmosféry po 500 m.
- **`Sun compass`:** azimut slunce z polohy, data a času (`su_calc`), na kruhu sever a E/S/W pro natočení 12 hodin ke slunci. Mimo den `Sun is down`.
- **`PIN memory`:** 10 kódů po 8 číslicích, `EE_PIN`. Uloženy nešifrovaně. Zobrazený PIN má dole volbu `Edit` / `Delete` (`UP`/`DOWN`, `NEXT` potvrdí). Editor PINu se nezavírá sám, rozepsané číslice zůstanou.

### 3.105 `Alti-baro → Storm sens.` (1.7.2)
- Tovární Storm alarm (`0x2A168`, jen profil `Barometer`, jednou za 30 min) porovnává pokles za 3 h se 4,0 hPa. `storm_cmp` (`SITE["STORM_CMP"]`) bere práh `STM_IX + 2` hPa z nastavení. Nic jiného se v Storm alarmu nemění, výchozí hodnota je tovární.

### 3.106 `General → Hold time` (1.7.2)
- Skener kláves běží po 100 ms. `KEYSCAN_LEFT` odpočítává do dlouhého stisku (továrně 15), `KEYSCAN_CNT` počítá délku držení a řídí zrychlování opakování.
- `hold_init1/2` berou délku z `hdTab` (10/15/20/25), `hold_gate` posílá události držení po celou dobu do dlouhého stisku, `hold_left` po něm nastaví `KEYSCAN_CNT = 15`, aby se opakování zrychlovalo stejně jako továrně.
- Kroužek: `crown_step` přičítá `hdStep` (24/12/8/6), plný je vždy při dlouhém stisku. Objeví se po dvou krocích (`hold_show`).

### 3.107 `Compass → Tilt 3D → Reset` (1.7.2)
- Třetí volba editoru. `t3_changed` (z `ge_ok`) zapomene naučený offset osy z, zapne `Tilt 3D` a učí se znovu.

### 3.108 Appka `Position fix` (1.7.2)
- Vlastní poloha ze dvou azimutů. Kroky: `Aim at A`, `Aim at B` (živý kompas, `UP`/`DOWN` ruční hodnota), `Map A to B` (směr z mapy), `Dist. A-B` (0,1–99,9 km nebo mil). Výsledek `From A` / `From B` = vzdálenost a směr **od bodu k tobě**.
- `PA = d·sin(c−b)/sin(b−a)`, `PB = d·sin(c−a)/sin(b−a)`. Rozdíl azimutů pod 10° → `Bad angle`, průsečík za zády → `No fix`.
- Kompas běží jen v krocích A a B a usíná podle `Compass → Sleep`.

### 3.109 Log se nezastaví, kola mají strop (1.7.2)
- Po 4096 vzorcích se nechá každý druhý a dál se ukládá v dvojnásobném intervalu (`LH_SH` v hlavičce, interval = `Rec interval << LH_SH`). Stoupání, klesání, minimum a maximum se dál počítají z každého měření.
- `Rec interval` dole ukazuje, jak dlouho log drží zvolený interval (`First 11 h`).
- 65. kolo se neuloží: řádek ukáže `Max 64 laps` a nepípne.

### 3.110 Úsporné měření logu, oddělené od hodinek (1.7.2)
- Log si řekne o jedno měření tlaku vteřinu před uložením vzorku (`lr_meas`). V profilu `Barometer` a ve vodě neměří vůbec, protože výška se tam nemění. Při zobrazeném `ALTI` / `BARO` použije jejich hodnotu.
- **Tovární logika o měření logu neví:** `LR_OWN = 1` označuje měření, o které požádal jen log. `prof_gate` (`SITE["PROF_IN"]`) ho skryje před přepínáním `Altimeter` / `Barometer`. Jakýkoli jiný požadavek příznak shodí (`pres_req_hook`, `SITE["PRES_REQ_IN"]`).
- Po měření logu se nastaví `PRES_AGE = 60`, takže Storm alarm i přepínání si vždy změří vlastní hodnotu.
- `alt_iso` / `slp_iso` čtou výšku a tlak a vrátí `ALT_CALC` do původního stavu. `ALT_GET` totiž přepisuje vyhlazený tlak, ze kterého se rozhoduje o přepnutí. Používá je log, historie Alti-baro a `Alt. alarm`.

### 3.111 Potvrzení mazání, mazání logů (1.7.2)
- `cfView` (`Delete?`): `NEXT` smaže, `BACK` zruší. Společné pro `Save ref`, azimuty v `Compass → Memory` a logy.
- `Logbook`: třetí volba `Delete`. U zamčeného logu ukáže dole `Locked`, u nahrávaného `Recording`, a nesmaže ho. Smazání zastaveného, ještě nevynulovaného logu uvolní i záznam.

### 3.112 Sjednocené ovládání (1.7.2)
- `Tally` se nuluje podržením `UP` jako stopky a log (`UP` přičítá při puštění). Počet je od 1.7.2 jen v RAM (šetří EEPROM), po restartu je `0`.
- Podržení `UP`/`DOWN` u azimutu, `Save ref` a `Alt. alarm` jde po 1.

---

### 3.113 Opravy podle auditu (1.7.2)
- **Jednotky:** `Save ref` a `Alt. alarm` tisknou přes `mem_alt` / `alt_u_r` ve zvolené jednotce výšky. Ukládá se v metrech, krok je 1 m (ve stopách 0, 3, 7, 10 ft) jako v továrním editoru reference.
- **Rychlejší držení:** `hold_mul` (corium_g.s) vrátí po 20 opakováních krok ×10 (`HM_N`, nuluje se, když `KEYSCAN_LONG = 0`). Používá `ref_step`, `aa_ud` a vzdálenost v `Position fix`. Azimut a kurzy zůstávají po 1.
- **Logbook:** dole jen `1/3`, bez počtu volných míst.
- **Tilt 3D Reset:** `T3_PREV` drží poslední `On / Off`, `t3_changed` ho po `Reset` vrátí.
- **Potvrzení:** `Repeat?` a `Bluetooth?` = `NEXT` ano, `BACK` ne (`DOWN` nic). Tovární `Snooze?` beze změny.
- **Seznam PINů** jde dokola, `Memory → Alti-baro` má `UP` = novější.
- **Uspání appek:** `IDLE` (u16, sekundy od posledního stisku) nuluje `hold_init1` při každém stisku. `app_tick` (první v `c_tick`) po 300 s vypne měření `Press O2`, `Boiling pt.` (`ALTI_OFF`) a `Level` (`lv_power`, časovač) a dole ukáže `Sleep`; libovolný stisk je do vteřiny zapne.
- **Řádek výšky na ciferníku:** měří jednorázově přes `PRES_REQ`, viz 3.79.
- **Šířka textů:** výšky od 10 000 (5 číslic) se tisknou bez mezery před jednotkou (`U_WIDE`, nastaví `mem_ucv`), `pnum32` tiskne i nad 65 535 (tovární `PRINT_NUM` je 16bitový). Výška kola v Logbooku od 10 000 je bez `+` (`lbStyBig` 38 px, sekundy od x 39).
- **Alt. alarm po restartu:** `AA_SIDE = 2` (neznámá strana), `aa_tick` ji poprvé jen nastaví, takže ztráta reference nespustí falešný alarm.
- `alt_tick` nevypne měření appce otevřené do vteřiny z ciferníku s řádkem výšky.

### 3.114 Ikona u řádků logu, `Save ref` v `Reference`, BARO bez minigrafu (1.7.2)
- **Ikona vedle `UP`:** řádky `Log`, rozdíl, stoupání a klesání (ALTI, BARO, DIVE) mají select panel `lrIcon` na `LR_ST`: `▶` spustit / pokračovat, při nahrávání `❚❚`. Stejné znaky jako u továrního odpočtu, na poli `FLD_MINUTE`: překreslení času horní pruh smaže, ikona se proto kreslí s ním (jako `Alt. Dif`). `lr_start_stop` ji přepne přes `PANEL_SET` a pak překreslí pole `FLD_MINUTE`. Index `LR_ICI` (`NX_RAM + 164`).
- **BARO:** `baroRows` začíná `bpLowView` (tlak). Tabulka z `gen/baro_rows.bin` je z originálu, takže tam oprava z 3.70 chyběla a vrátil se minigraf. Na ciferníku minigraf zůstává.
- **`Save ref`** je třetí položka `Alti-baro → Reference` (`ref_items`, `SITE["REF_VIEW"]`), z `Alti-baro` zmizel.
- **Zásobník view má 7 míst** a jedno musí zůstat pro budík: `Edit` i `Delete?` proto slot nahradí (`REPLACE_VIEW`) a vrací se do seznamu `Custom 1–3`.
- **`About`** se samo nevrací na ciferník (`SITE["ABOUT_VIEWS"]` a vlastní `Battery`, `EEPROM`, `RAM`: časový limit `0`), výpočet EEPROM tak vždy doběhne.

### 3.115 Kompas ve svislé poloze, jednotky, formát času, `Reset settings` (1.7.2)
- **Kompas ve svislé poloze** (`tilt_hook`, `Tilt 3D → On` a naučený offset osy z): když je 12. hodina zvednutá nad 50° (`uy ≥ 12551`), ukazuje azimut směru pohledu skrz hodinky (`-z`): `ATAN2(-Ez, -Nz)`, kde `Nz = ux·Ey - uy·Ex`. Zpět na směr 12. hodiny přejde pod 40° (`uy < 10531`). Oba směry mají při 12. hodině nahoře stejný azimut, takže přechod neskočí. Stav je v `CV_ON` (`NX_RAM + 166`). S 12. hodinou svisle dolů se dál drží poslední azimut.
- **Další budík ve spodním řádku** (`al_next`): bez spuštěného `Nap alarm` se přeskakoval i `Sunrise al.`. Řádek je select panel `almSel` podle `TIME_FMT`: 24 h drží střed pod časem, 12 h má širší pole x 14..49. Index `ALM_SELI` (`NX_RAM + 165`).
- **`Time format`:** `clk_hm` píše `15:00` nebo `3:00pm`. Používá ho řádek dalšího budíku, `Nap alarm`, `Sunrise al.`, `Hourly beep` a `Tide wave`. Editor přílivu má `am/pm` ve spodním řádku. `Epoch time` a `Zulu time` zůstávají 24 h (UTC).
- **`Units`:** `Storm dist.` km / mi (podle `Altitude`), `Abs. pres.` a `Storm sens.` hPa / inHg, `Sensitivity` m / ft, `Temp offset` °C / °F. Editory `ge_*` berou slova z tabulky `geAlt` (`slova, proměnná jednotky, slova pro hodnotu 1`). Uložený index ani výpočty se nemění.
- **`Reset settings`:** `rst_hook` (`SITE["BL_RESET_YES"]`) přepíše EEPROM `0x1E0..0x2FF` hodnotou `0xFF` (kontrolní součet pak u žádné délky nesedí) a zruší `MEM_MAGIC`. Hodinky se asi za 5 s restartují a načtou výchozí hodnoty, prázdné logy i historii.
- **Zvonek bliká i při nahrávání logu** (`bell_cond`, `LR_ST == 1`), vypíná ho `Timer ind.`.
- **Šipky:** `Tide wave` UP/DOWN/NEXT, `Storm dist.` NEXT, `Bluetooth?` NEXT a BACK. `Memory → Alti-baro` nemá NEXT.
- **Názvy** jako v originálu (velké jen první písmeno): `Nap alarm`, `Epoch time`, `Sun compass`, `PIN memory`.

### 3.116 Datum přílivu, °F, šipky a `Mag. field` (1.7.2)
- **`Tide wave`:** datum v titulku i editoru píše `td_dm` podle `Date format` (`22.12.` / `12.22`). Editor se pak ptá nejdřív na měsíc (`tde_fld` převádí krok na pořadí v `TD_ED`).
- **°F podle `Temperature`:** `Boiling pt.` (`C × 9 / 5 + 32`) a teplota krystalu v `TCXO RTC → Custom`.
- **Šipky:** `Level` má NEXT, `Mag. field` UP a DOWN. Uspaný `Mag. field` píše `UP: wake` místo `Compass off`.
- **`Bluetooth?` a `Repeat?`:** `Yes` potvrdí `NEXT` i `DOWN` (`0x49`), popisek leží u `DOWN`.
- **Oprava spánku `Mag. field`:** `cs_calib` považoval stav `CS_STATE = 2` za kalibraci (limit 10 min). `mf_wake` tento stav nastavuje, takže po prvním probuzení senzor neusnul podle `Compass → Sleep`. Při `MF_ON` se už kalibrace nehlásí.

### 3.117 Rok a ikona u `UP`, `BACK` ve spodním řádku, obrazovka `Storm alarm` (1.7.2)
- **Rok v datu:** řádek odpočtu a stopek kreslí vpravo nahoře ikonu (`appClockUpperRightIconSelectPanel`) přes konec data. `yy_render` proto rok vynechá, dokud je `UP_ICON_SEL` (`0x20003948`) nenulové. Tovární prázdný panel (`SITE["UP_ICON_LIST"]`, položka 0) maže místo ikony až po datu, `upClrP` proto po sobě nechá datum překreslit (`NOTIFY(FLD_DATE)`).
- **`BACK` na řádek odpočtu / stopek:** `lrow_back` volal jen `LROW_PRE`, ne tovární `LROW_POST` (`0x2D990`, u `DOWN` ho volá tabulka kláves). Řádek zůstal prázdný, `UP` otevřel `Tools` místo pauzy a při odchodu ikona zůstala na jiných řádcích. Teď ho volá po přepnutí.
- **`Storm alarm`:** `stm_open` (`SITE["BL_STORM_OPEN"]`) otevře `stmAlView` bez časového limitu: `Storm alarm`, čas, `Turn off?`. Zavře ho `DOWN`, `NEXT` nebo `BACK`, i se zamčenými tlačítky (`lock_view_cmp`). Kontrola běží každých 30 minut, proto se druhá obrazovka neotevře, dokud první čeká. Od hloubky `VIEW_SP ≥ 4` se otevře tovární obrazovka (25 s), aby se nad ni vešel budík. Zvuk, práh i vyhodnocení jsou beze změny.
- **Krátké ťuknutí na `BACK`:** při zpracování `0x58` už bylo tlačítko puštěné (`held_mask = 0`), stav `4` se nenastavil a `0x59` řádek nepřepnul. Teď se stav nastaví i tak, jen bez kruhu.
- **Alarm přes aplikaci:** obrazovka navrchu pošle `0x04` a po zavření `0x01`, vlastní otevření a zavření hlásí `0x05` / `0x06`. `Storm dist.`, `Morse` a `Level` proto nulují stav až na `0x05` (`Storm dist.` zastaví časovač na `0x06`): měření běží dál, text i osa zůstanou.
- **Podsvícení a stisk v poslední vteřině:** tovární tik po doběhu `LIGHT_CNT` na `0` čekal ještě jeden tik, než LED zhasl, a `LIGHT_RELOAD` odpočet `0` neobnovuje. Stisk v té vteřině (u `App light` nad 255 s ve dvou) světlo neprodloužil. `light_tick` teď zhasne rovnou při přechodu `1 → 0` (přes tovární `LIGHT_OFF`, takže `Fade` beze změny) a `light_dur_hook` ukládá `LIGHT_TIMEOUT` o 1 vyšší, aby doba svícení zůstala stejná (`Duration 5 s` → `6`, `App light 360 s` → `181`). `ld_ok` už `LIGHT_TIMEOUT` nepřepisuje, ciferník si ho nastaví sám.

### 3.118 Řádek `Log` na ciferníku (1.7.2)
- **Účel:** otevřený log se na ciferníku chová jako stopky a odpočet: vlastní spodní řádek `Log 00:12'30`, u `UP` ikona pauzy / pokračování, při pauze šipka u `BACK`.
- **Ovládání:** `UP` pauza a pokračování (`lr_start_stop`). `DOWN` a `BACK` za běhu listují řádky. `BACK` při pauze log uzavře (`lr_reset`, zůstane v `Logbook`), řádek zmizí a vrátí se ten, který byl zobrazený předtím (`LROW_OBJ + 6`, `lrow_sync` index `LOG_IDX` neukládá).
- **Kdy se ukáže:** `lrow_init` (`SITE["BL_LROW_INIT"]` `0x2D76E`) při každém zobrazení ciferníku: nahrávající log má přednost před vším, pozastavený až po běžícím odpočtu a stopkách. Bez logu je řádek skrytý (`zu_hide`).
- **Ikona u `UP`:** tovární výběr `appClockUpperRightIconSelectPanel` (`SITE["UP_ICON_PNL"]` `0x4B0C4`) má vlastní seznam `upIconL` se 7 položkami: `0` prázdná (`upClrP`), `1..4` tovární, `5` log pozastaven, `6` log běží (tovární panely ikon). `lrow_icon_hook` (`SITE["LROW_ICON_CLR"]` `0x32BA8`) dosadí hodnotu tam, kde tovární kód ikonu nuluje. Hodnoty `1..4` nejde použít, protože běžící odpočet je na cizím řádku maže. Rok v datu se skrývá sám (`UP_ICON_SEL ≠ 0`).
- **Velikost obrazu:** konec `0x6819C`. Bootloader aplikaci povoluje `0x12000..0x80000` (tabulka `0x8B90`, mazání po 256 B), mezi tovární a novou velikostí nemá žádnou konstantu. Tovární data na konci flash začínají až na `0x7DC00`.

## 4. Postup portování na nový oficiální firmware

Předpoklady:
- rozbalený nový oficiální OTA balíček (`Explorer-fw_X.Y.Z-*.zip`) s `Application_vX.Y.Z.bin`, `Bootloader1/2` a Bluetooth částí;
- toolchain `arm-none-eabi-*` (v `PATH` nebo `ARM_TOOLCHAIN`, výchozí `C:/Program Files (x86)/Arm GNU Toolchain arm-none-eabi/14.2 rel1/bin`);
- referenční čistý `Application_v1.14.2.bin` a `port_1_14_2.py`.

Odhad: pokud Suunto jen přeloží stejný kód s drobnými změnami, jsou kroky 1–3 otázka hodiny. Většinu času zabere test v kroku 4.

**Stav ověření nástrojů:** `find_anchors.py` byl dosud ověřen jen proti samotnému 1.14.2 (`--verify-port 1_14_2`: vše nalezeno kromě ručního `FREE_RAM` a známé odchylky `BEEP_PAT`). Na jiné verzi firmwaru zatím nikdy neběžel.

### Krok 1: Automatické nalezení kotev (`find_anchors.py`)
```powershell
python patches/find_anchors.py `
  --ref  "cesta\k\Application_v1.14.2.bin" `
  --ref-port 1_14_2 `
  --target "cesta\k\Application_vX.Y.Z.bin" `
  --out patches/port_X_Y_Z.py
```
Skript hledá ve čtyřech vrstvách:
1. **Pojmenované UI objekty** – view, panely, menu a jejich data podle jmen řetězců (`appModeView`, `appStopWatchView`, `appDualTimeSettingView`, `appTimeSecondCirclePanel`, `appClockUpperRightIconSelectPanel`, …). Nezávisí na změnách kódu.
2. **Maskované Thumb signatury funkcí** – ignorují cíle `BL` a offsety PC-relativních `LDR`/`ADR`.
3. **Jednoinstrukční místa** (`SITE`) – opcode + kontrola okolí. Příklady:
   - `CROWN_STEP` `0x310B`;
   - `RTW_PARAM` `0xA804` + `0xE003`;
   - `RING_DRAW` `0x6840` + `bl RING_ARC`;
   - `AB_MOVE_ABS` `bl ABS16` + `cmp r0,#5`;
   - `DECL_SIGN`.
4. **Přenos literálů** – nové adresy RAM a dat se čtou z literal poolů nalezených funkcí na stejném instrukčním offsetu (např. `TEMP_ST`, `CS_CAL`, `IMU_READY`, `SW_TIME`).

Kontrolní běh na referenci (musí vypsat jen `FREE_RAM MANUAL` a `BEEP_PAT`):
```powershell
python patches/find_anchors.py --ref <1.14.2.bin> --target <1.14.2.bin> --verify-port 1_14_2
```

### Krok 2: Kontrola a ruční doplnění
V `patches/port_X_Y_Z.py` projděte vše označené `None  # TODO` nebo `MANUAL`:
- **`RAM["FREE_RAM"]`:**
  - ve startovacím kódu (smyčka nulování `.bss`) a v crash-handleru najděte konec `.bss` a crash recordu;
  - `FREE_RAM` musí ležet nad nimi a pod spodkem `CSTACK` (počáteční `SP` je první slovo obrazu, v 1.14.2 `0x20004AE0`);
  - patche dnes potřebují **423 B** (`FREE_RAM + 0..422`, sekce 2.2);
  - po buildu změřte zásobník (krok 4c), rezerva má zůstat aspoň 1 KB.
- **EEPROM (`IDS["EE_*"]`):** Corium používá `0x1E0..0x2E6` (sekce 2.3). Ověřte, že tovární perzistentní nastavení (`PERS_LOAD`/`PERS_SAVE`, v 1.14.2 do `0x1A1`) do tohoto rozsahu nezasahují. Jinak posuňte celý blok výš.
- **Nenalezené položky:** dohledejte je podle reference z pojmenovaných objektů a popisu „Dotčená místa“ v sekci 3. Pak přidejte pravidlo do `find_anchors.py` (sekce 5).
- **Odchylka `BEEP_PAT`:** literál `'  1 1'` je v obrazu dvakrát. Ověřte ručně, že vybraný výskyt odpovídá vzoru tlačítkového pípnutí.

### Krok 3: Sestavení obrazu (`build_corium.py`)
```powershell
python patches/build_corium.py `
  --app "cesta\k\Application_vX.Y.Z.bin" `
  --port X_Y_Z `
  --version-text "Corium 1.2.5" `
  --out "Application_vX.Y.Z-corium125.bin"
```
- `--version-text` je text v `About` (výchozí hodnota je stará, **vždy ho zadávejte**).
- Build před každým zápisem kontroluje původní bajty. Nesedí-li cokoli, skončí `AssertionError` s názvem místa a nic nezapíše. Kontroluje:
  - patch sites a cíle `BL` hooků;
  - `FW_VERSION_WORD`;
  - strukturu továrních view: potomky a klávesy `appStopWatchView`, krokový editor `Dual time`, popisovač `Raise to wake`, menu, spodní lištu a další.
- Výstup vypíše adresu konce cave (`end 0x…`) a md5.

### Krok 4: Testy v emulátoru
Spusťte konzoli `php -S 127.0.0.1:8765 -t web`, nahrajte `BL1`, `BL2` a nový obraz (`api.php action=upload boot=app run=1`). Zdravý stav: `HALTED=0`, PC se mění a v klidu se drží v idle smyčce.

**a) Funkční smoke test** (obrazovku čte `snapshot` → LCD RAM, maticová část má 51 × 32 px):
1. Ciferník:
   - datum s `.YY`;
   - `DOWN` cyklí spodní lištu (`Batt`, datum, Zulu, teplota, graf tlaku);
   - `UP` → `Tools`, podržení `UP` → `Apps`, podržení `BACK` → svítilna, podržení `DOWN` → `Light color`;
   - každé podržení dotočí celé kolečko.
2. `About` ukazuje `--version-text`, `DOWN` z poslední obrazovky → `Battery`.
3. `Time-date`:
   - **Pořadí položek:** Time, Dual time, Zulu, Date, Calibr. RTC, TCXO RTC, Seconds ring, Snooze, Snooze rep., Alarm light, DST.
   - **Calibr. RTC a TCXO RTC:** ve `03:00:30` posunou `RAWSEC`. Čas posuňte pokem `TIME+4..6` a `RAWSEC` na `03:00:27`; RTC emulátoru běží pomaleji než `runfor`.
4. **Display:** Brightness, Contrast, Duration, App light, Fade, Raise sens. (zápis stránek IMU zachytit hookem na `IMU_WWU_CFG`).
5. Budíky, Nap alarm, Snooze, Hourly beep, Alt. alarm (zvuky hookem na `SND_PLAY`).
6. **Stopky:** `NEXT` = lap, `DOWN` cyklí, `BACK` maže.
7. **Apps:**
   - Storm dist.;
   - Tide wave: zadat příliv, ověřit časy proti výpočtu s periodou 745,24 min;
   - Epoch time proti `calendar.timegm`.
8. **Kompas:** spuštění `UP`, uspání po `Sleep`, 180 s při kalibraci, vypnutí při odchodu z režimu.

**b) Kontrola zápisů do flash (povinná):** emulátor má flash zapisovatelnou, takže chybný zápis do konstanty v obrazu v něm **nespadne**, ale na hodinkách skončí HardFaultem. Tak spadl Tide wave v prvním vydání 1.2.4. Postup:
- po testu a) přečtěte přes `peek` celý rozsah `0x12000 .. 0x12000 + len(bin)`;
- porovnejte ho s `.bin`;
- výsledek musí být **0 rozdílných bajtů**.

**c) Hloubka zásobníku:** po bootu i po testu a) přečtěte RAM od `FREE_RAM + 560` do počátečního `SP`. Nejnižší nenulový bajt je špička zásobníku; v 1.14.2 (Corium 1.4.2) je to `0x200047B0`, tedy ~2,7 KB rezervy. Rezerva nesmí klesnout pod ~1 KB.

**d) Kontrola chování, které se může změnit beze změny kódu.** Tyto předpoklady signatury neodhalí, ověřte je cíleně:
- formát `SW_TIME` (h, m, s, desetiny);
- stavy `TEMP_ST` (0 / 1 / 2) a to, že `TEMP_STORE` dostává surovou teplotu;
- rozložení stránek funkcí IMU (`w1` / `w2` = cos·2048 v 16 × `u16`);
- 120 pozic prstence (`RING_ARC`, `0x55384`);
- renderer typu `8` zapisuje hodnotu pole na `data + 12`;
- kódy kláves (`0x01` vstup, `0x04` odchod, `0x40/0x45` UP, `0x48/0x4D` DOWN, `0x51` NEXT, `0x59` BACK, `0x5C` timeout).

### Krok 5: Zabalení a validace OTA `.zip`
```powershell
python scripts/rebuild_application_zip.py `
  --base "cesta\k\oficialni_Explorer-fw.zip" `
  --app "Application_vX.Y.Z-corium125.bin" `
  --offer-version "X.Y.(Z+1)" `
  --no-seal `
  --out "Explorer-fw_X.Y.(Z+1)-corium125.zip"

python scripts/validate_package.py `
  "Explorer-fw_X.Y.(Z+1)-corium125.zip" `
  --base "cesta\k\oficialni_Explorer-fw.zip"
```
Výstup validátoru musí být `ok`. `+0x34` musí zůstat tovární a délka musí být jiná než u originálu: vyplní ji cave, výplň je `0xA5`, nikdy `0xFF`/`0x00`. CRC reziduum celého souboru musí být `558161692`.

### Krok 6: Test na hodinkách
Flashovat aplikací Suunto Core 2 Flasher II z [core2-ota-flasher](https://github.com/kruzelaadam/core2-ota-flasher), postup je v [INSTALL.md](INSTALL.md). `BL1`, `BL2` a Bluetooth musí zůstat bajtově shodné s oficiálním balíčkem. Na hodinkách projděte aspoň:
- otevření každé nové obrazovky (pády typu HardFault se zobrazí jako `PC… / LR…`);
- `Raise sens.`, který v emulátoru otestovat nejde;
- čitelnost spodních řádků.

### 3.119 Tóny u všech voleb, `Tide wave` s výškami (1.7.2)
- **Tone guides:** společné potvrzení voleb `ge_ok` po uložení přeskakovalo i `BEEP` (skok určený jen pro `rtw_sens_apply`), takže pípal jen `Raise sens.`. Teď pípne každá změněná volba. `at_exit` zastavuje přehrávač jen při ukázce (`AT_TON ≠ 0`), aby neuťal potvrzení u `Alarm tone`.
- **Graf:** výška křivky je `2..5` řádků (dřív až 6). I s tečkou končí na řádku 22, řádek 23 patří lince módů.
- **Ovládání:** krátký `NEXT` přepíná graf a výšky (`TD_PG`, `NX_RAM + 167`, zůstává do restartu), podržení `NEXT` (`0x54`, s kolečkem) otevře editor. Ten má navíc kroky `High tide` a `Low tide`: výška vody po 0,1 m / 0,1 ft (jednotka jako `Altitude`), držení zrychlí, rozsah −10 až 20 m, `Low` nejvýš jako `High`.
- **Stránka výšek:** nahoře `Now 2.8m` (při události v jiný den datum), uprostřed výška zvolené události, dole `High 19:05`. Bez výšek `-.-` a `Hold NEXT`.
- **Výpočet** (`td_level`, cm): `(High + Low)/2 + (High − Low)/2 · rng(t)/rng(ref) · cos(fáze)`, `rng` = 317 (hluché dutí) až 825 (skočné) podle Měsíce. Kosinus pro „teď“ se mezi položkami tabulky interpoluje.
- **Uložení:** `tdhRec` (`EE_TIDEH`, `0x2B8..0x2BC`, `s16[2]` v cm), zápis jen při změně. Shodné hodnoty znamenají nenastaveno.
- **Ověřeno v emulátoru:** tón po změně u všech vlastních voleb v `Settings` (sledováním `SND_PAT`), výšky proti výpočtu v Pythonu (m i ft, záporné), rozsah řádků grafu přes 34 událostí, 0 zápisů do flash, zásobník nejníž `0x200047B0`.

### 3.120 Kroky v logu, délka kroku a vzdálenost (1.7.3)
- **Účel:** `Settings → General → Step counter → Step length` (30–150 cm, krok 1, držení 10, pod 30 je `Off`; pro stopy ukazuje i palce). S délkou kroku se u kroků střídá po 2 s počet a vzdálenost (km / mi podle jednotky výšky).
- **Log:** `lg_steps` přičítá každou sekundu rozdíl čítače `0x200035DC` do hlavičky záznamu (`LH_STEPS` `+56` `u32`, `LH_STL` `+55` délka kroku v době logu). Přechod přes půlnoc (čítač jde na 0) a pauza se nepočítají dvakrát. Log hloubky kroky nepočítá.
- **Vypnutý krokoměr:** kroky se měří jen při běžícím logu výšky nebo v otevřeném `COMP` s nastaveným `Steps to go`. `st_power` (každou sekundu) zapne odběr kroků `STEP_CL(1)`, po zastavení logu nebo odchodu ho vypne. Se zapnutým krokoměrem do něj nesahá.
- Délka kroku je jedna pro všechno: řádek kroků, log i `Steps to go`.
- **Zobrazení:** v `ALTI` a `BARO` je při otevřeném logu devátý řádek (`lrStpV`), v `Logbook` stránka `Steps` za `Ascent`.
- **Dotčená místa:** `SITE["STEP_VIEW"]`, `SITE["STEP_VIEW_LITS"]`, třetí položka `lowerList`, `ALTI_ROWS` / `BARO_ROWS` + 5 řádků.

### 3.121 `Batt counter`: nabídka a upozornění (1.7.3)
- `NEXT` otevře nabídku `Changed` (datum výměny), `Al. thresh.` (1–60 měsíců nebo `Off`) a `Maximum` (1–60).
- `ba_tick` (1 s, jen na ciferníku a mimo zvonění): od nastaveného měsíce otevře `baView` `Replace battery soon` / `now` se zbývajícími měsíci do maxima. Zavře ji jen `BACK` (svítí šipka) i při zamčených klávesách. Potvrzený měsíc se uloží, další upozornění přijde až po dalším měsíci. Nové datum výměny potvrzení vynuluje.

### 3.122 `Apps → Swatch time`, `Binary time` (1.7.3)
- `Swatch time`: `@000..@999` z UTC + 1 h (BMT), setiny ve spodním řádku. Letní čas a `Default TZ` se odečtou stejně jako u `Zulu`.
- `Binary time`: tři řádky H / M / S, šest sloupců 32, 16, 8, 4, 2, 1.

### 3.123 `Apps → Metronome` (1.7.3)
- `UP` / `DOWN` tempo, `NEXT` start / stop, odchod metronom vypne. Tempo zůstává v RAM.
- Takt počítá přerušení RTC po 1/100 s (`rtc_isr` před `RTC_ISR`, vektor `SITE["RTC_VEC"]`): každý tik přičte bpm, po 6000 pípne 30 ms na 4096 Hz. Dlouhodobě nemá odchylku, jeden úder se liší nejvýš o 10 ms. Čítač RTC udržuje v chodu uzel soft timeru.
- `BZ_TONE` + `BZ_START` / `BZ_STOP` mají stejné pořadí jako tovární přehrávač (`0x2B538`); rychlé hodiny si `BZ_START` drží sám. `SND_BUSY` má přednost: tón budíku nebo klávesy metronom nepřeruší.

### 3.124 `Apps → Days until` (1.7.3)
- `Off` / `On` a datum. Se zapnutou funkcí je ve spodním řádku `Days: 200d` (`DAY_IDX`), jinak se při cyklení přeskočí. V den události `0d`, potom záporné číslo.

### 3.125 `Apps → Converter` (1.7.3)
- `NEXT` veličina → z → na → číslice, `UP` / `DOWN` mění, `BACK` o krok zpět. 12 veličin, jednotky a koeficienty jsou v `UNITS` v `build_corium.py` (vznikne `gen/units.inc`).
- Koeficient je šest číslic a exponent, násobí se po tisících bez ztráty (`cv_print`). Výsledek se vejde do 9 znaků, menší než dvě platné číslice nebo příliš velký přejde na `6.2e-4`.

### 3.126 `Display → Var. line` (1.7.3)
- Tři položky (`Line 1/3..3/3`, `Off` seznam ukončí), dole hned ukázka hodnoty. Na ciferníku je to samostatný řádek `VAR_IDX`: po přepnutí 2 s `Cycle`, potom každé 2 s další položka. Položky bez hodnoty (vypnutý budík, vypnutý `Days until`) se přeskočí, bez položek řádek při cyklení není.

### 3.127 `Display → Top line` (1.7.3)
- Výchozí `Date`. Jiná volba nahradí datum v `PNL_DATE_TOP`; dvouřádkové spodní řádky mají dál přednost. Datum se tím přesune do nabídky spodního řádku (`DAT_IDX`) a řádek se stejným obsahem jako horní se přeskakuje (`zu_hide`). `lrow_fix` po změně nastavení opustí řádek, který zmizel.
- Teplota a tlak v horním i proměnném řádku čtou hodnotu, kterou hodinky už mají; interval měření a `Storm alarm` se nemění.

### 3.128 `Stealth` (1.7.3)
- **Účel:** ztlumí úplně všechno včetně budíku, odpočtu, `Storm alarm` a metronomu. Nastavení zvuků se nemění, po vypnutí platí jako předtím. Drží v RAM, po restartu je vypnutý.
- **Ovládání:** podržení `UP` + `LIGHT` na ciferníku (`DOWN_HOLD = 7`, stejné kolečko) nebo `Settings → General → Stealth`. Změnu je nutné potvrdit (3.143). Zamčené klávesy zkratku nepustí.
- **Jak funguje:** `st_bz` nahrazuje `bl BZ_START` v přehrávači (`SITE["BL_SND_BZ"]`), takže pípání proběhne bez bzučáku a zvonění, vibrace displeje i odkládání běží dál. Metronom kontroluje `ST_ON` v `rtc_isr`.
- **Indikace:** tečka uprostřed ikony trendu tlaku (bod `{20,1}`) bliká po sekundě (`st_tick`).
- **Zhasnutí tečky (2.0.3):** se skrytým trendem (`TR_V = 2`) nic bod `{20,1}` nepřekreslí, takže po vypnutí zůstal svítit. `st_done` ho proto smaže před otázkou, `ST_DOT` platí i na jiných obrazovkách a `st_cf_ok` volá `st_tick` až po návratu.

### 3.129 `Compass → Steps to go` (1.7.3)
- **Nastavení:** `Off`, 10–2500 m / yd po 10. V `COMP` přibude spodní řádek `Go 420 m`, a to i s uspaným kompasem (`cgList`, `csList`, filtry `cg_hide`, `cs_hide`). U cíle zazní tón a řádek ukazuje `Go done`.
- **Počítání:** od otevření `COMP` do odchodu (`cg_tick`). Vzdálenost = kroky × `Step length`, bez nastavené délky 75 cm.

### 3.130 `Apps → Pool counter` (1.7.3)
- **Obrazovky:** nastavení délky (10–200 m / yd), `NEXT` start a stop, `UP` / `DOWN` opraví počet o ±1. Dole se střídá vzdálenost, čas, odpočinek a začátek–konec. Skončené plavání zůstává do restartu.
- **Jen v aplikaci:** `pool_cb` (0,5 s) ukončí měření, jakmile `poolView` není v zásobníku obrazovek. `Auto exit` se na aplikaci nevztahuje.
- **Počítání** (`pool_step`): obrátka = skok klouzavého průměru pole a součinu pole × zrychlení proti průměru v téže délce. Práh se učí mezi 12 a 25 µT. Odpočinek = 8 s bez pohybu.
- **Spotřeba:** kompas po dobu měření běží na 6,25 Hz místo továrních 25 Hz (`MAG_CFG`, `mag_rate`), po konci se vrátí tovární hodnota. Pohybové čidlo běží v režimu krokoměru.
- **Omezení:** prahy jsou ověřené jen simulací (`upool.py`: 5 chyb z 2304 délek), ne skutečným plaváním.

### 3.131 `Apps → G-meter`, `Variometer` (1.7.3)
- `G-meter`: přetížení po 0,1 s, dole minimum–maximum, `UP` / `DOWN` je vynuluje. Rozsah čidla je ±8 g.
- `Variometer`: vlastní měření tlaku dvakrát za sekundu (`LR_OWN`, `Storm alarm` ani přepínání profilů ho nevidí), sklon přímky přes 8 hodnot, m/s nebo ft/min. `NEXT` zapíná pípání při stoupání.
- Obě aplikace zastaví časovač i čidlo při každém odchodu (`0x04`), i když je překryje jiná obrazovka.

### 3.132 `Apps → Sidereal`, `Sun & moon` (1.7.3)
- `Sidereal`: místní hvězdný čas, `NEXT` Polárka (hodinový úhel, střídavě výška a azimut, značka na kruhu).
- `Sun & moon`: dosavadní `Sun Compass` + `NEXT` Měsíc, obojí s výškou nad obzorem. Měsíc počítá zkrácená řada (`MOON_LON`, `MOON_LAT` v `build_corium.py`).
- Potřebuje polohu z východu slunce a správné `Default TZ`. Proti knihovně `ephem` (1500 náhodných dat a míst): azimut Měsíce do 0,60°, výška do 0,23°, hvězdný čas do 2 s, Polárka do 0,06°.

### 3.133 Ověření 1.7.3 v emulátoru
- Převodník: 8240 převodů proti výpočtu v Pythonu (`cv_result` v Unicornu). Metronom: počet úderů a stav bzučáku. Kroky v logu včetně půlnoci. Uložení do EEPROM, restart a `Reset settings`, přechody mezi řádky.
- `Stealth`: budík, metronom i tóny kláves bez jediného spuštění bzučáku; zapnutí zkratkou i z nabídky, odmítnutí při zamčených klávesách.
- Vypnuté `Tone guides` ztiší všechny nové appky a nastavení.
- Čidla a jejich frekvence se po odchodu z `Pool count`, `G-meter` a `Variometer` vrátí do továrního stavu (`BACK`, podržený `BACK`, budík přes aplikaci).
- Krajní hodnoty: 9999 délek, přes 20 hodin měření, ±99,9 m/s, šířka ±89,9°, délka ±179,99°.
- Náhodné stisky ve třech kolech bez restartu a bez chyby v zásobníku obrazovek, 0 zápisů do flash, zásobník nejníž `0x20004788`.

### 3.134 Složky v `Settings` a `Apps`
- **Účel:** kratší nabídky. Složky jsou v `corium_j.s` (makro `FOLDER`), seznamy hlavních nabídek v `corium.s` (`gen_items`, `td_items`, `disp_items`, `ab_items`, `cmp_items`, `appsItems`).

| Nabídka | Obsah |
|---|---|
| `Apps` | `Clocks` (Epoch time, Swatch time, Binary time, Sidereal, Days until, Name day), `Outdoor` (Sun & moon, Position fix, Tide wave, Storm dist.), `Sensors` (Level, G-meter, Variometer, Press O2, Boiling pt.), `Counters` (Pool count, Tally, Metronome), `Utility` (Converter, PIN memory, Morse, Alarm) |
| `General` | About, Update, Time-date, Sunrise, Language, Units, Step, `Buttons` (Auto-lock, Hold time, Auto exit), `Battery` (Batt counter, Indicators), Stealth, `System` (Reset settings, Developer) |
| `Time-date` | Time, Date, `Zones` (Dual time, Zulu time), `Alarm opt.` (Snooze, Snooze rep., Alarm light), `Accuracy` (Calibr. RTC, TCXO RTC), Seconds ring |
| `Display` | `Light` (Light button, Light color, Brightness, Duration, App light, Fade), `Raise wake` (Raise to wake, Raise sens.), `Watch face` (Top line, Var. line, Cycle speed, Bottom rows, Name days), Contrast |
| `Alti-baro` | Memory, Reference, `Alarms` (Storm alarm, Storm sens., Alt. alarm), `Sensor` (Abs. pres., Temp offset, Sensitivity), Indicator |
| `Compass` | Memory, Steps to go, Calibration, `Heading` (Declination, North, Tilt 3D), Mag. field, Sleep |

- **Tovární položky** se kopírují z továrních seznamů podle pořadí. `FACTORY_ITEMS` v `build_corium.py` ověří jejich názvy, na novém firmwaru se build při změně pořadí zastaví.
- **Zásobník obrazovek:** složka přidá úroveň a továrních 7 míst by nestačilo (plný zásobník novou obrazovku tiše neotevře, tedy ani budík). Build proto přesměruje 3 odkazy na zásobník (`SITE["VS_LITS"]`) a limit v `SITE["VS_MAX_LITS"]` zvýší ze 7 na 10. `stm_open` počítá s `VIEW_MAX`.
- **Ověřeno:** průchod všemi položkami klávesami tam a zpět, budík nad 7. úrovní (`Zones → Dual time → výběr města`).

### 3.135 Oprava dvou pádů na skutečných hodinkách (první dvě sestavení 1.7.3, 1.7.2)
Obě chyby emulátor ukázal až s novými testy (krok 4d a 4e v sekci 5).
- **Pád na ciferníku s datem nahoře, `PC 0x44168`, `R0 = 0xA`:** textový argument typu 9 (den v týdnu) čte 4 slova `{9, index, tabulka u16, počet}`, vlastní `wdArg` měl jen dvě. Tabulka tak byla cizí slovo na liché adrese a `ldrh` na Cortex-M0+ skončilo HardFaultem. `corium_h.s` teď používá celý tovární objekt (`WD_ARG`, build ho najde podle obsahu a ověří).
- **Pád po flashi, `PC 0x30D86`, `LR 0x4244D`, `R0 = 0x72696170`:** RAM Coria (`FREE_RAM`, `NX_RAM`) neleží v `.bss`, takže v ní po bootloaderu nebo po pádu zůstává obsah. `boot_*` ji nulovaly až v posledním kroku načítání nastavení, ale ciferník se otevírá a při průvodci i skrývá dřív: select panel `trSel` (`TR_SELI`) pak četl položku mimo tabulku. Pád sám RAM nezmění, takže se opakoval při každém startu. `early_init` (`corium_f.s`) nahrazuje v reset kódu volání `SystemInit` (literál na `reset + 8`), zavolá ho a hned vynuluje `FREE_RAM` (672 B), `NX_RAM` a zásobník obrazovek. Logy a 10denní historie (`MEM_MAGIC`) se nemažou, mají vlastní kontrolu.
- **Obrazovka pádu přežije i flash jiného firmwaru:** záznam leží v RAM (`0x20003AC4`) a smaže se až podržením všech pěti tlačítek (30 s) nebo restartem s vypnutím napájení. Originální firmware proto po flashi ukázal starý pád z Coria.
- **Cesta do OTA, když hodinky padají:** podržet všechna tlačítka asi 15 s. Funguje v každé verzi, je to tovární kód.

### 3.136 Databáze měst (2.0.1)
- **Účel:** jedna volba v `Settings → General → Location → City` nastaví východ, Měsíc, hvězdný čas a `Home city` v `Dual time`. Každé z nich lze přepnout na vlastní polohu.
- **Jak funguje:** `data/cities.txt` (asi 1200 měst, GeoNames, CC BY 4.0) je v obrazu zabalená po světadílech a zemích, výběr dělá `appLocationPickerView` (světadíl → země → město). `k_loc` vrací polohu pro každého odběratele, letní čas počítá `k_dst` podle regionu. Uložený je jen index města.
- **Ověřeno:** letní čas 7 regionů proti `tzdata` 2026–2028 bez chyby; Praha 8. 6. východ 4:55, západ 21:07.

### 3.137 Automatická deklinace (2.0.1)
- **Účel:** `Compass → Heading → Declination`: `Manual` (tovární editor) nebo `Database`, zobrazí hodnotu a `to 2029`.
- **Jak funguje:** `k_wmm` počítá World Magnetic Model 2025 z města, nadmořské výšky a data v celých číslech, výsledek drží `dval`. Přepočítá se jen při změně měsíce nebo města (`dkey`). **Pozor:** má 730 tisíc instrukcí a hodinky v klidu běží na 32 kHz, trval by asi 30 s a watchdog (8 s) by je restartoval. Proto si `k_decl` půjčí rychlé hodiny (`CLK_REQ` / `CLK_REL`) a `k_wmm` watchdog obnovuje (`WDT_KICK`).
- **Ověřeno:** 100 oficiálních testovacích hodnot, největší odchylka 0,05°.

### 3.138 České svátky a jmeniny (2.0.1)
- **Účel:** položka `Name day` pro `Top line` i `Var. line` v každém jazyce, zapíná `Display → Watch face → Name days`. Na ciferníku má i vlastní spodní řádek `NAM_IDX` (`appNameDayLowerView`), přeskočí se při vypnutých `Name days`, bez jména a když ho už ukazuje horní řádek.
- **Ověřeno:** všechny dny let 2026, 2028 a 2035 včetně Velikonoc.

### 3.139 Databáze přílivů (2.0.1)
- **Účel:** `Tide wave` umí 200 přístavů. Podržený `NEXT` vybere `Manual` nebo přístav.
- **Jak funguje:** 15 složek z TICON-4 (CC BY 4.0). Fáze `ph` a amplitudy `am` platí pro minutu `t0`, vrcholy hledá `k_td_event` od poslední otočky.
- **Ověřeno:** největší odchylka od plného výpočtu 4,8 cm (Bristol), vrcholy se střídají.

### 3.140 Čeština (2.0.1)
- **Jak funguje:** `hk_str` a `ae_puts` hledají anglický text v tabulce `gen/corium_cz.s` (`cz_map`), písmena s diakritikou jsou v `kFont`. Překlady jsou v `data/czech.txt`. `kdata.py` vypíše příliš široké texty, texty bez překladu jsou v `gen/cz_missing.txt`.

- Tovární firmware má vlastní proměnnou jazyka, která překládá jen slovo pro kalibraci (`Calibración` a podobně). `SITE["STOCK_LANG"]` (`movs r5, #0`) ji drží na angličtině, o češtinu se stará jen Corium.

### 3.141 Zámek azimutu a `Steps to go` (2.0.1)
- **Účel:** na zamčeném azimutu `DOWN` prochází azimut, `Steps to go`, výšku, tlak, teplotu a kroky, zámek zůstává. Podržený `UP` zamkne aktuální směr a začne počítat znovu, `UP` odemkne.
- **Jak funguje:** kopie obrazovky azimutu (`brgCont`, `brgSel`). Kroky počítá `k_go_tick` jen při otevřeném COMP. Tovární firmware při návratu a po uspání zámek zahodil (kód klávesy `3` v `CS_WAKE`), `k_brg_wake` na `0x2E054` ho proto před `CS_CALASK` vynuluje a tovární cesta zámek sama obnoví. Vzdálenost a zámek jsou jen v RAM.
- **Rozsah:** 10–990 m po 10 m, dál 1,0–99,9 km po 100 m (nebo yd a mi).

### 3.142 `Top line → Cycle` (2.0.1)
- **Jak funguje:** obě položky počítá `cyc_item` z hodin: `k_turn mod n` (délka střídání je `Cycle speed`). Horní i spodní řádek se tak přepnou ve stejném tiku. Texty se překreslí jen při změně otisku (`hv`, `ht`, `hs`).

### 3.143 `Stealth` (2.0.1)
- Zkratka `UP + LIGHT` i volba v menu se ptají na potvrzení při zapnutí i vypnutí (`stCfView`, od 2.0.3): nadpis `st_cf_t` ukáže `Stealth on?` nebo `Stealth off?`, spodní řádek `st_cf_r` střídá `No sounds` / `No alarms`, při vypínání `Sounds on`. `DOWN` nebo `NEXT` potvrdí (`st_cf_ok`), `BACK` nic nemění. Podsvícení je červené (`st_col` na `BL_COLOR`), uložená barva `LCOLOR_SET` se nemění a po vypnutí se vrátí. `st_light` nepustí rozsvícení od budíků a událostí. `appBtConfirmView` ukáže `BT is off`.
- **Ověřeno:** budík ve `Stealth` bez bzučáku i světla, po vypnutí shodné nastavení.

### 3.146 Hlavní hodiny podle města a letní čas (2.0.2)
- **Účel:** `Settings → General → Location → Time` nahrazuje `Default TZ` a `DST`: `Custom` (UTC, pak pravidlo letního času), `By city` (pásmo města z `City`) nebo světadíl → země → město (`pkZView`, druh 3 v `k_pk_*`). Volba posune hlavní hodiny o rozdíl pásem (`zone_apply`).
- **Stav:** `hz` je město hodin (`0xFFFE` podle `City`, `0xFFFF` Custom), `k_home` z něj plní `DEF_TZ` a `hreg` (7 oblastí letního času z `dstR`). `zu_off` = `DEF_TZ` + letní hodina (`DST_ST`) + `mis`.
- **Letní čas:** `k_dst_tick` nahrazuje `dst_tick` ze 3.31. Stav počítá jednou za minutu z UTC (`dst_at`), takže se opakovaná hodina nikdy nesplete. Hodinu posune jen při běžném chodu, po ruční změně času stav jen převezme.
- **Synchronizace:** mobil posílá UTC v sekundách, pásmo v minutách a příznak letního času (`TIME_SYNC`, volání `BL_TIME_SYNC`). `sync_hook` nechá hodiny nastavit a `k_sync` podle skutečného posunu upraví jen `DST_ST` a `mis`. Hodina, která už v čase je, se nepřičte znovu. `mis` je rozdíl, když je mobil v jiném pásmu než volba `Time`: `Zulu`, `Dual time` a slunce sedí i tak a změna času domova hodinami nehne.
- **Východ a západ** jsou v čase hodinek (`k_loc` dává výpočtu pásmo `zu_off / 15`), sedí tedy i `Sun compass` a `Sunrise al.` s městem v jiném pásmu. `hk_sun_hm` vrátí čas přes půlnoc do 0–24 h (tovární kód psal `26:07`). Změna města smaže časy slunce z mobilu (`SUN_PHONE_CLR`).
- **Ověřeno:** přeložený kód proti `tzdata`: 10 pásem, všechny změny 2026–2028 bez mobilu, s náhodnou synchronizací a se synchronizací kolem změny (48 360 kontrol), cesta Praha → Phnom Penh → New York a zpět v obou pořadích (5 040 kontrol), bez chyby.

### 3.147 `Cycle speed`, `Bottom rows`, `Apps → Clocks → Name day` (2.0.2)
- **`Cycle speed`:** 1–10 s, `k_turn` počítá číslo střídání z hodin. Řídí `Top line`, `Var. line` i střídání kroků a vzdálenosti.
- **`Bottom rows`:** nahoře pořadí `1/20`, uprostřed řádek (`rowNames`, pořadí `lrowOrd`), dole `On` / `Off`, `NEXT` přepíná. Bit v `K.mask` čte `zu_hide`, položky `Var. line` a `Top line` se nemění. Poslední zapnutý řádek vypnout nejde. Zapíše se jednou při odchodu z obrazovky.
- **`Name day`:** `UP` / `DOWN` jiný den, `NEXT` dnešek. Funguje i při vypnutých `Name days`.

### 3.148 Místo ve flash (2.0.2)
- Build se zastaví, když obraz přesáhne tovární data na `0x7DC00`. 2.0.3 končí na `0x7DBEA`, volných je 22 B. Názvy panelů (`nm…` mimo views) jsou prázdné, slouží jen ladění.
- `str_render` a `sr_render` tiskly text přímo. Jdou teď přes `ae_puts`, jinak by zůstal anglicky (`Always` v `Seconds ring`, `sec`, `Turn off?`).

### 3.149 Ikona zvonku podle dne zvonění (2.0.2)
- **Účel:** Zvonek svítí, jen když některý budík zazvoní ještě dnes nebo zítra (kalendářní dny). Dřív svítil při jakémkoli zapnutém budíku.
- **Jak funguje:** `al_next` vrací v `r1` i čas nejbližšího zvonění v minutách od poslední půlnoci, `bell_get` ho porovná s `2880`. Počítá i `Nap alarm` a `Sunrise al.` (ten zvoní denně, takže s ním zvonek svítí pořád). Při zvonění a odložení svítí vždy, blikání kvůli stopkám, odpočtu a logu je beze změny. `al_minute` ikonu každou minutu obnoví.
- **Ověřeno:** 1 500 náhodných kombinací proti modelu, v emulátoru pixel ikony: budík v pondělí 7:00 → sobota ne, neděle ano, pondělí 6:00 ano, 12:00 ne.

### 3.150 `Apps → Utility → Alarm` (2.0.2)
- **Účel:** Siréna, která upozorní lidi v okolí.
- **Ovládání:** `acView` se ptá `Start?`, spustí jen `DOWN` (`Yes`). `NEXT` tu schválně nic nedělá, aby ji nespustil dvojí stisk v menu. `afView` běží, dokud ji `BACK` nezavře, bez časového limitu.
- **Jak funguje:** `af_cb` (soft timer, 0,1 s, `I_NODE`) hraje nepřetržitě náhodné tóny 2,5–4,5 kHz (`BZ_TONE`). `BZ_START` volá jen při `BZ_ON = 0`: u běžícího bzučáku by vypnul jeho napájecí piny (P54–P56) a nastalo by ticho, takhle první vydání po jednom tónu ztichlo a bliká podsvícením 2,5× za sekundu. `af_enter` si uloží `VOL` a `FADE` do RAM sdílené s variometrem a nastaví hlasitost `10`, `Fade Off`, jas `100` a červenou. `af_exit` vše vrátí (světlo přes `fl_off`), do EEPROM se nic nezapisuje. Zní a svítí i ve `Stealth`.
- **Budík přes sirénu:** otevřená obrazovka budíku sirénu pozastaví, po zavření pokračuje. `al_light` nastaví `AF_RING`, `af_exit` pak budíku znovu rozsvítí.
- **Ověřeno v emulátoru:** `BACK`, dlouhý `BACK`, budík navrchu, odložený budík na pozadí, `Stealth`, `LIGHT` za běhu: po odchodu ticho a tma, `Fade`, hlasitost, jas i barva shodné s hodnotami před spuštěním. Skutečná hlasitost ověřena není.

### 3.151 Souběh budíků a změna času (2.0.3)
- **Důvod:** v 2.0.2 zazvonil při shodné minutě jen první budík, `Once` se u zbylých nevypnul, budík v minutách 2:00–2:59 při jarní změně nezazvonil, na podzim zvonil dvakrát a `Nap alarm` se přes změnu času posunul o hodinu.
- **Jak funguje:** logika je v `corium_k.c`, část alarms. `K.alp` je maska budíků, které zvoní nebo jsou odložené. `al_minute` do ní přidá všechny, které v dané minutě patří zazvonit, `al_dismiss` je uzavře najednou a vypne jen ty s `Once`.
- **Změna času:** `al_dst` pozná změnu z `dst_at` bez uloženého stavu. Na jaře zazvoní budíky z přeskočené hodiny ve 3:00, na podzim se v opakované hodině nezvoní podruhé. Budík `Once` nastavený až v opakované hodině zazvoní.
- **`Nap alarm`:** `NAP_REM` jsou zbývající sekundy (`k_nap_tick`), takže na čase hodin nezávisí. Zobrazený čas `at HH:MM` počítá `k_nap_min`.
- **`Sunrise al.`** má vlastní hodnotu `AL_FIRE = 5` a nadpis (dřív zvonil pod nadpisem `Nap alarm`).
- **Odpočet a budík zároveň:** tovární konec odpočtu pustí `BEEP` přes hrající budík, který pak zůstal na obrazovce potichu. `cd_zero` (`BL_CD_TSTOP`) nahrazuje tři háčky konce odpočtu a při zvonícím budíku (`al_up`) pípání i dotaz `Repeat?` přeskočí.
- **Druhý budík během zvonění:** tovární kód otevřel obrazovku budíku podruhé a po potvrzení zůstala jedna tichá navíc. `snz_open` při zvonící obrazovce jen překreslí čas a název.
- **`Alt. alarm` a budík zároveň:** `aa_tick` čeká, dokud běží správce upozornění (`ALERT_RUN`), jeho poslední sekundový krok totiž smaže jakýkoli zvuk. Dřív budík umlčel, nebo těsně po jeho potvrzení zůstal sám potichu.
- **Ověřeno proti nezávislému modelu** (`zoneinfo`): 2,2 milionu minut v pásmech Praha, New York, Dublin a Sydney s náhodnými budíky kolem změn času, 8 057 zvonění bez rozdílu. Nerozlišitelný zůstává jen restart přímo v opakované hodině.
- **Ověřeno v emulátoru** s náhodným obsahem RAM a hlídáním zarovnání: víc budíků ve stejné minutě, další budík během odložení, `Nap` a budík v obou pořadích, jaro a podzim v Evropě i USA, posun hodin o 8 h, půlnoc, mobil v jiném pásmu.

### 3.152 `Tilt 3D`: učení a tovární automatická kalibrace (2.0.3)
- **Učení:** `tl_fit` má dvě úrovně (`TL_ZOK` 0 neznámý, 1 přesný, 2 hrubý posun osy z). Hrubý stačí odhadnout z náklonu kolem 20° (`TL_WMIN`), přesný ho nahradí, jakmile je dat dost (`TL_WFINE`).
- **Automatická kalibrace:** tovární kód při běhu kompasu doladí posun X a Y z náhodných pohybů a náklon při chůzi ho kazil. `tilt_acal` (`SITE["MAG_ACAL"]`, `0x33618`) krok zahodí, když je `Tilt 3D` zapnutý a hodinky jsou nakloněné přes 5° nebo v pohybu. S vypnutým `Tilt 3D` je chování tovární.
- **Ověřeno** simulací s přeloženým kódem: náklon při chůzi 15° (směrodatná odchylka) dá střední chybu 3° místo 49°, 8° dá 3° místo 21°, 3° dá 6° místo 9°. Osy akcelerometru je nutné potvrdit na hodinkách.

### 3.153 Úklid a sjednocení (2.0.3)
- Hodnoty v editorech jsou ve stejné výšce jako v továrních (`nxStyMid`, dřív o 3 body výš).
- Řádek `Steps to go` u uspaného kompasu: tovární přepínač `0x2E178` filtr řádků nečte, řádek se proto ukazoval i při vypnuté volbě. `cs_rows_hook` teď nastaví počet řádků podle `K_GO`.
- Stejné texty jsou v obraze jednou (`.equ` v `corium_k.s`). Text, který má jiný český překlad než jeho dvojník, musí mít vlastní kopii (`afStr`).
- Texty: `NEXT: set`, česky `Alarmy`, `Krokoměr`, `Cíl splněn`, `Ub. srpek`.

### 3.154 Měření spotřeby v klidu (2.0.3)
- **Past:** emulované Bluetooth drží požadavek na rychlé hodiny (`0x20003AB4`), firmware proto nikdy nezastaví milisekundový tik a 93 % naměřených instrukcí (`238 000/s`) jsou jen probuzení. Před měřením je nutné zapsat `0x20003AB4 = 0`, firmware pak sám přejde na `OSC1`.
- **Ciferník se sekundami:** tovární `15 500`, 2.0.2 i 2.0.3 `16 300` instrukcí za sekundu (+5 %). Spodní řádek bez sekund `11 300`.
- **Výška ve spodním řádku:** do 2.0.2 první 1,5 minuty po stisku 45 až 79 tisíc (měření po 1 s). Od 2.0.3 stále `11 400` s krátkou špičkou každých 10 s.
- **Blikání ikony** (odložený budík, stopky, odpočet, podsvícení) přidá asi `11 000`, v továrním firmwaru stejně.
- Jde o práci procesoru, ne o proud. Odběr senzorů, displeje, podsvícení a bzučáku emulátor neumí.

### 3.145 Rychlejší kreslení (2.0.1)
- `k_blit` nahrazuje tovární `BLIT` (`SITE["BL_BLIT"]`), který zabral polovinu času každého textu. Výsledek je bajt po bajtu stejný (100 000 náhodných vstupů proti originálu v Unicornu), neobvyklé šířky přes 32 bitů dál kreslí originál. Řádek kroků se překreslí jen při změně textu, kroky a vzdálenost se střídají po 3 s jako `Cycle`.
- České popisky vedle čísel hlídá `row_check` v `kdata.py`: s nejdelším číslem se musí vejít do 49 bodů, tovární popisky ve vlastním poli (`Alti`, `baro`, `ref.`) nesmí být širší než anglické.

### 3.144 Kontrola jmen v mapě adres (2.0.1)
- Slovníky `port_<ver>.py` se pro zdrojové kódy slučují. Stejné jméno s jinou hodnotou by tiše přepsalo adresu (`CS_CAL` jako funkce i proměnná poslalo při vývoji kód do RAM), build se proto při takové kolizi zastaví.

---

## 5. Pravidla pro přidávání budoucích patchů

Při každé další úpravě firmwaru dodržte tento postup, aby portovatelnost zůstala zachována:

1. **Žádné hardcoded adresy v `corium.s` / `corium_b.s`:** Každá adresa funkce, struktury, RAM nebo patch site patří do `port_<ver>.py` a do kódu se dostane přes `gen/port.inc`. Adresy, které lze odvodit z továrních dat (potomci view, tabulky kláves, seznamy panelů), ať odvozuje `build_corium.py` s `assert` na očekávanou strukturu (vzor: stopky ve 3.65).
2. **Bezpečné zápisy v `build_corium.py`:** Každé patch site zapisujte přes `img.put` / `img.put16` / `img.putraw` / `img.putbl` s kontrolou původní hodnoty.
3. **Alokace RAM a EEPROM:** Nové proměnné přidávejte sekvenčně za konec tabulek v sekcích 2.2 a 2.3 a zapište je do tabulek.
   - `FREE_RAM` leží na spodku zásobníku a po resetu **není vynulovaná**: každou proměnnou inicializujte v některé `boot_*` funkci volané z `load_hook`. Nuluje ji `early_init` hned v reset kódu; blok nové proměnné musí ležet v jeho rozsahu (`FR_SIZE`, `NX_SIZE`).
   - `s32` zarovnávejte na 4 B.
   - Každý perzistentní záznam (`persObj {size, ram, default, ee}`) zabírá `size + 1` B (checksum). Po `persLoad` hodnoty vždy ověřte a nesmyslné nahraďte výchozími.
4. **Nic, co firmware zapisuje, nesmí ukazovat do flash:** data panelů s proměnnou (select panel: index a hodnota; panel typu `8`: `data + 12`; editory) musí ukazovat do RAM. Před vydáním vždy proveďte kontrolu zápisů do flash (krok 4b).
5. **Souběh s přerušením:** proměnné sdílené s ISR (např. `TC_US` s RTC ISR v `tick_hook`) čtěte a měňte pod `mrs PRIMASK` / `cpsid i` / `msr PRIMASK`.
6. **Assembler Cortex-M0+:**
   - `ldrsb` / `ldrsh` mají jen registrový offset;
   - literal pool dosáhne max. ~1 KB, proto po delších blocích vložte `.align 2` + `.ltorg`;
   - `DIVMOD` je bez znaménka, se zápornými čísly počítejte s posunem do kladných hodnot;
   - funkce volané z hooků zachovávají `r4–r7`.
7. **Displej:**
   - maticová část má 51 × 32 px, spodní textový řádek pojme ~50 px (cca 10–12 znaků);
   - před použitím ověřte šířku textu v emulátoru (`snapshot` → LCD RAM);
   - velké číslice neumí písmena.
8. **Klávesy view:** vstupní klávesa `0x01` může přijít víckrát, proto z ní neodvozujte vlastnictví zdrojů. Úklid dělejte v `0x04` (odchod) nebo v `BACK`.
9. **Rozšíření `find_anchors.py`:** Pokud nový patch přidá klíče do `port_<ver>.py`, přidejte pro ně vyhledávací pravidlo a ověřte `--verify-port 1_14_2`.
10. **Aktualizace `Patches.md`:** Přidejte novou podsekci do sekce 3 (*Účel / Jak funguje / Ověřeno / Dotčená místa*) a doplňte tabulky 2.2, 2.3 a 2.4.

**d) Přísný přístup do paměti (povinné):** Renode nezarovnané čtení ani čtení mimo paměť nehlásí, skutečný Cortex-M0+ spadne. `scripts/strict_memory.cs` v repozitáři [core2-emulator](https://github.com/kruzelaadam/core2-emulator) je rozšíření monitoru: po načtení platformy `include @scripts/strict_memory.cs` a `sysbus.cpu StrictMem "<soubor>"`. Do souboru zapíše každé místo `UNALIGNED`, `NOMEM` nebo `FLASHWRITE`. Celý průchod menu, aplikací a všech spodních řádků musí skončit jen řádkem `alive`. Emulace je s ním několikrát pomalejší.

**f) Dlouhá práce na pomalých hodinách (povinné):** emulátor provádí na 32 kHz asi 30× víc kódu než čip, takže dlouhý výpočet v pozadí neukáže. Měřte instrukce od probuzení po uspání, obnovu watchdogu (`WDT_KICK`) nebo `CLK_REQ`. Nad 150 tisíc hrozí restart, nad 30 tisíc viditelné zpoždění.

**g) Obsluhy tlačítek (povinné):** `python patches/check_handlers.py Application.bin` projde tabulky kláves a hledá obsluhu, která čte `r0`, `r2` nebo `r3` dřív, než do něj něco zapíše (dispečer v `r0` předává jen adresu obsluhy, v `r1` klávesu). Musí skončit `suspicious 0`. Takhle od 1.6.1 do prvního vydání 2.0.1 nefungovalo ukládání budíků: `ae_commit` nenačetl `AL_SLOT`, takže `Off` zapsalo budík 1, `Once / Everyday / Weekdays` budík 1 / 2 / 3, `Weekend` přepsal `FADE … ZON` (zmizel řádek Zulu) a `Custom` psal mimo RAM.

**e) Start s nesmysly v RAM a EEPROM (povinné):** v emulátoru je RAM po startu nulová, na hodinkách ne. Před `cpu Reset` zaplňte celou `0x20000000..0x2001FFFF` náhodnými bajty (několik seedů, `0xFF`, `0x36`) a zopakujte d). Totéž s náhodnými hodnotami s platným kontrolním součtem (XOR) ve všech vlastních záznamech EEPROM.

---

## 6. Pravidla pro každé vydání nové verze Corium

> **Důležité:** Číslo verze Corium nikdy nezvyšuj a novou verzi nevydávej bez explicitního pokynu uživatele – jednotlivé funkce a větší změny se často vyvíjejí a testují postupně přes více kroků. Opravu nalezenou před vydáním (nebo krátce po něm, než se verze rozšíří) lze se souhlasem uživatele vydat pod stejným číslem.

Jakmile uživatel explicitně požádá o vydání nové verze **Corium**, je nutné splnit všechny body:

1. **Přenositelný zápis do patchů:** Nové úpravy zapsat do `patches/port_<ver>.py`, `patches/corium.s` / `corium_b.s`, `patches/build_corium.py`, `patches/find_anchors.py` a zdokumentovat v `Patches.md` tak, aby šly přenést na budoucí oficiální updaty firmwaru.
2. **Kontroly před vydáním:**
   - `find_anchors.py --verify-port` bez nových odchylek;
   - testy v emulátoru (krok 4a);
   - **0 zápisů do flash** (krok 4b);
   - rezerva zásobníku (krok 4c).
3. **Flashovatelný `Application.bin`:**
   - Sestavit `Application_v<fw>-corium<ver>.bin` s `--version-text "Corium <ver>"`.
   - Zabalit OTA `.zip` a ověřit `validate_package.py` (`ok`).
4. **Release Notes v `.txt`:** Vygenerovat `Corium_<ver>_Release_Notes.txt` v tomto formátu. Prázdné kategorie vynechat. Kategorie jsou `Display`, `Clock`, `System`, `Apps` (od 1.2.4) a `Other`. Text je anglicky a opravy začínají `Fixed:`.
5. **Zveřejnění:** Do repozitáře patří jen zdrojové kódy, skripty a dokumentace. Sestavený `.bin`, `.zip` ani `patches/gen/` nezveřejňovat, obsahují oficiální firmware.

```text
Corium 1.0.4 Release Notes
16.12.2026 23:00
Welcome to the first release of Corium, an alternative firmware for the Suunto Core 2.
This release introduces the first set of improvements and new features, with many more updates planned for upcoming versions.

Display
·      Brightness setting to the Display menu
Clock
·      RTC calibration to Time settings
·      Date on the main watch face now includes the year
System
·      Up button on the main watch face now opens Tools (menu or back exit)
·      Selectable battery percentage on the bottom display line
Other
·      Corium version is now shown in Settings > About
·      Renamed the "Tool" menu to "Tools"
```

