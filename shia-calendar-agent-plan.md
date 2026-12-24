# Shia Calendar App: AI Agent Build Plan

Version 1.0 · 24 December 2026 · Source calendar: `2027.pdf` (1448–1449 AH, Bahrain)

## 0. How the agent must work

You are building a cross-platform Shia calendar app. Read this whole file first, then work one phase at a time (section 9).

**Rules**
1. Do not start a phase until the previous phase's checks pass. Run them; do not assume.
2. Write the test before the logic for anything involving dates.
3. Never use a generic Hijri library (Umm al-Qura or tabular) for month starts.
4. Never invent religious dates, names or rulings. If data is missing or unclear, add it to `OPEN_QUESTIONS.md` and ask the owner.
5. A calculated date is always labelled **تقديري** (estimated) until announced.
6. Do not take Arabic text from the PDF's text layer: letters are reversed or broken and some days are out of order. Use section 12, or read the rendered pages.
7. At project start use the latest stable Flutter and packages, then pin them and commit the lockfile. Check each package's current docs before using it.
8. Commit after each completed task. Keep `PROGRESS.md` (done, next, blocked).
9. Ask before anything that costs money, publishes to a store, or uses signing keys.

## 1. Product scope (version 1)

- Month view showing Gregorian and Hijri dates together, Arabic first and right-to-left, English second
- Day view: events and Fajr, sunrise, Dhuhr, Maghrib
- Event list and search
- Local notifications: prayer times, events (with lead time), night observances
- Home screen widgets (Android and iOS) and iOS lock screen widget
- Works fully offline; updates month starts when online
- Bahrain only; no accounts, ads or tracking

**Not in version 1:** qibla, Quran, duas, audio library, social features, other countries.

## 2. Decisions

| Decision | Choice | Why |
|---|---|---|
| App | Flutter (Dart) | One UI codebase, compiled to native code |
| iOS widgets | SwiftUI + WidgetKit | Widgets must be native |
| Android widgets | Kotlin + RemoteViews | Light on weak phones |
| Widget bridge | `home_widget` | Shares data with native widgets |
| State | `flutter_riverpod` | Testable, small rebuild scope |
| Database | SQLite (`sqlite3` or `drift`) | Indexed, offline |
| Notifications | `flutter_local_notifications` + `timezone` | Scheduled on device |
| Announcements | Firebase Cloud Messaging + signed static JSON on a CDN | No server to run |
| Data generator | Python + `ephem` | Astronomy runs at build time, never on the phone |
| CI | GitHub Actions | Tests and builds |

## 3. Architecture

```
tools/generator (Python) ──► calendar.db (bundled, 3+ years)
                                   │
CDN overrides.json ──► repository ─┤
                                   ▼
                           resolver (pure Dart)
                  ┌────────────┼──────────────┐
                  ▼            ▼              ▼
              Flutter UI   scheduler    widget snapshot (JSON)
                                              ▼
                                    WidgetKit / RemoteViews
```

```
app/
  lib/core/        date types, resolver (no Flutter imports)
  lib/data/        database, sync, signature check
  lib/features/    month, day, events, settings
  lib/services/    notifications, widgets
  android/         widgets, boot receiver
  ios/             widget extension, app group
tools/generator/   engine.py, events, PDF extractor, tests
data/              golden fixtures, overrides.json
```

## 4. Domain logic

### 4.1 Month start, in priority order
1. **Announced** start from `overrides.json`
2. **Published** start from the printed calendar
3. **Calculated** start: the engine in section 11

A month is 29 or 30 days. If an announcement moves month N, recalculate every later month that is not itself announced or published, and check that no month becomes 28 or 31 days. If it does, stop and flag it.

### 4.2 Calculated rule
On the evening of day 29, compute the Yallop crescent visibility value `q` at Manama. If `q > -0.014`, the next month starts the following day; otherwise the month has 30 days.

This rule was **inferred** from the 2027 calendar and reproduces its 13 month starts. It is not confirmed by the publisher. Before release, test it against at least two other years and report every mismatch.

### 4.3 Religious authority
Authorities differ. Sistani requires naked-eye sighting; Khamenei's office accepts optical instruments. Version 1 ships one profile, `naked_eye_bh`, which matches the source calendar. Keep `profile_id` in the database so more can be added. Do not guess thresholds for another profile: the owner must get them confirmed.

### 4.4 Prayer times (Manama)

| Time | Rule | Checked against the 1st of each month in 2027 |
|---|---|---|
| Fajr | Sun 17.8° below horizon | exact |
| Sunrise | Sun 0.6° below horizon | within 1 minute |
| Dhuhr | Solar noon + 1 minute | within 1 minute |
| Maghrib | Sun 4.7° below horizon | exact |

For 2027 use the printed times. Use the formulas only for years with no printed calendar. The PDF prints 12-hour times in the order Fajr, sunrise, Dhuhr, Maghrib.

### 4.5 Events
- Stored as Hijri rules, never as fixed Gregorian dates.
- `night_before`: the observance begins at Maghrib on the evening before the Hijri date (Laylat al-Qadr).
- `variant`: show "على رواية" (according to one narration).
- Relative rule: International Quds Day = last Friday of Ramadan.
- Eid al-Fitr covers 1–3 Shawwal; Eid al-Adha covers 10–12 Dhu al-Hijjah.
- An event on day 30 of a 29-day month is shown on day 29 and flagged for owner review.
- Gregorian holidays and school dates live in a separate yearly table. Do not repeat them automatically in later years.

### 4.6 "Today"
The calendar date changes at midnight, as printed. After Maghrib, the UI and widgets also show "ليلة" plus the next Hijri date. Bahrain time is UTC+3 with no daylight saving.

## 5. Data

```sql
CREATE TABLE month(profile_id TEXT, h_year INT, h_month INT, g_start TEXT,
  status TEXT CHECK(status IN ('announced','published','estimated')),
  PRIMARY KEY(profile_id,h_year,h_month));
CREATE TABLE prayer(city TEXT, g_date TEXT, fajr INT, sunrise INT,
  dhuhr INT, maghrib INT, PRIMARY KEY(city,g_date));  -- minutes after midnight
CREATE TABLE event(id TEXT PRIMARY KEY, h_month INT, h_day INT, rule TEXT,
  kind TEXT, night_before INT, variant INT, title_ar TEXT, title_en TEXT);
CREATE TABLE civil_event(g_date TEXT, title_ar TEXT, title_en TEXT);
```

Keep announced data in a separate user database so an app update can replace `calendar.db` safely.

`overrides.json`:

```json
{"version": 3, "issued": "2027-02-08T19:00:00+03:00",
 "months": [{"profile": "naked_eye_bh", "h": "1448-09", "start": "2027-02-09"}],
 "signature": "<ed25519>"}
```

Accept a file only if the signature is valid, `version` is higher than the stored one, and month lengths stay 29 or 30. The private key never goes in the repository or app.

## 6. Notifications
- **iOS:** at most 64 pending. Use one rolling queue, nearest first, across prayers and events. Refill on app open, background refresh and data change. With four prayer alerts a day this covers about two weeks or less, so reserve 10 slots for events and add a final "open the app to keep reminders active" notice.
- **iOS sound:** custom notification sounds are limited to 30 seconds.
- **Android:** request notification permission (13+). Use `USE_EXACT_ALARM` only if the app qualifies as a calendar app under Play policy; otherwise ask for `SCHEDULE_EXACT_ALARM` and fall back to inexact alarms.
- Reschedule after reboot, app update, time or time zone change, and data change.
- Use stable IDs (`type + date + key`) so rescheduling never duplicates.
- Settings: each prayer, event kinds, lead time, quiet tone for martyrdom days.
- Month announcements arrive as a visible push; do not rely on silent push.

## 7. Widgets

| Widget | Content |
|---|---|
| Small | Hijri and Gregorian date, next prayer |
| Medium | Date, four times, today's event |
| Lock screen (iOS) | Hijri date, next prayer |

- Flutter writes a 30-day JSON snapshot to shared storage; widgets only read it.
- iOS: build timeline entries at each prayer time and at midnight.
- Android: update at those same moments with alarms; do not poll.
- If the snapshot is stale, show "افتح التطبيق للتحديث" instead of a wrong date.
- Use neutral or mourning styling according to the event kind.

## 8. Performance budgets (targets, measure on a 2 GB Android phone)

| Measure | Target |
|---|---|
| Cold start to month view | under 2 s |
| Month swipe | no dropped frames at 60 Hz |
| Download size per device | under 20 MB |
| Memory while browsing | under 150 MB |
| Background polling | none |

Load one month plus its neighbours, use `const` widgets and lazy lists, bundle one subsetted Arabic font, avoid heavy animation and large images, ship an Android App Bundle.

## 9. Phases

### Phase 1: Data generator
- [ ] Set up `tools/generator` with the code in sections 10–12
- [ ] Extract all 365 days from the PDF into `data/golden_2027.csv`; visually check the first and last day of every month
- [ ] Build `calendar.db` for 2027–2030

**Done when:** section 10 tests pass; 365 rows with no gaps; each Hijri month is 29 or 30 days; all differences between formula and printed prayer times over 2 minutes are listed.

### Phase 2: Dart core
- [ ] Resolver: Gregorian ⇄ Hijri, month status, events, today/night
- [ ] Override merge and signature check

**Done when:** unit tests cover every day of 2027, year rollover, 29/30 changes, Quds Day, night events and a rejected bad override.

### Phase 3: UI
- [ ] Month, day, events, settings; Arabic RTL; dark mode; large text; screen reader labels

**Done when:** golden tests pass and the performance budgets are measured and reported.

### Phase 4: Notifications
- [ ] Scheduler as a pure function `(data, settings, now) → list`, then the platform adapter

**Done when:** tests prove the 64 cap, no duplicates and correct night-before timing; reboot tested on a real Android device.

### Phase 5: Widgets
- [ ] Snapshot writer, WidgetKit extension, Android providers

**Done when:** widgets stay correct over 48 hours with the app closed, including across midnight and Maghrib.

### Phase 6: Sync and release
- [ ] CDN file, push topic, admin script that signs an announcement
- [ ] CI, privacy policy, store listings, beta with real users

**Done when:** a test announcement moves a month on both platforms and updates events, notifications and widgets.

**Owner must do:** developer accounts, signing keys, Firebase project, religious review of all content, and written permission from the calendar's publisher to use its data.

## 10. Reference tests

`tools/generator/test_engine.py`. Run with `pip install ephem && python test_engine.py`. Expected: every line `OK` and no difference above 1 minute.

```python
from datetime import date
from engine import next_month_start, prayer_times, crescent_q

STARTS = """2026-12-11 2027-01-10 2027-02-09 2027-03-10 2027-04-09 2027-05-08 2027-06-06
2027-07-06 2027-08-04 2027-09-03 2027-10-02 2027-11-01 2027-11-30 2027-12-30""".split()
S="""01-01 05:04 06:26 11:42 17:16
02-01 05:04 06:23 11:52 17:38
03-01 04:46 06:03 11:51 17:56
04-01 04:12 05:30 11:43 18:12
05-01 03:39 05:02 11:36 18:27
06-01 03:17 04:46 11:36 18:45
07-01 03:19 04:50 11:42 18:54
08-01 03:39 05:04 11:45 18:43
09-01 03:59 05:18 11:39 18:15
10-01 04:14 05:31 11:28 17:42
11-01 04:29 05:47 11:22 17:14
12-01 04:47 06:09 11:27 17:04"""

cur = date.fromisoformat(STARTS[0])
for want in STARTS[1:]:
    cur = next_month_start(cur)
    print(cur, want, "OK" if str(cur) == want else "FAIL")
mins = lambda s: int(s[:2])*60+int(s[3:])
worst = {}
for line in S.split("\n"):
    d, *v = line.split()
    got = prayer_times(date.fromisoformat("2027-"+d))
    for k, w in zip(got, v):
        worst[k] = max(worst.get(k,0), abs(mins(got[k])-mins(w)))
print("worst minutes", worst)
```

## 11. Reference engine

`tools/generator/engine.py`

```python
import math
from datetime import date, datetime, timedelta, timezone
import ephem

LAT, LON, ELEV = "26.2235", "50.5860", 10      # Manama
TZ = timezone(timedelta(hours=3))              # Bahrain, no DST
VISIBLE_Q = -0.014                             # Yallop class A or B

def _observer():
    o = ephem.Observer()
    o.lat, o.lon, o.elevation, o.pressure = LAT, LON, ELEV, 0
    return o

def crescent_q(evening: date) -> float:
    """Yallop q for the given evening; -9 if the moon sets before the sun."""
    o = _observer()
    o.date = f"{evening:%Y/%m/%d} 09:00"       # 12:00 local
    sunset = o.next_setting(ephem.Sun(), use_center=False)
    moonset = o.next_setting(ephem.Moon(), start=o.date, use_center=False)
    lag = moonset - sunset
    if lag <= 0:
        return -9.0
    o.date = ephem.Date(sunset + lag * 4 / 9)  # best time
    sun, moon = ephem.Sun(o), ephem.Moon(o)
    arcv = math.degrees(moon.alt - sun.alt)
    elong = ephem.separation((moon.az, moon.alt), (sun.az, sun.alt))
    w = math.degrees(moon.radius) * 60 * (1 - math.cos(elong))
    return (arcv - (11.8371 - 6.3226*w + 0.7319*w*w - 0.1018*w**3)) / 10

def next_month_start(start: date) -> date:
    day29 = start + timedelta(28)
    return start + timedelta(29 if crescent_q(day29) > VISIBLE_Q else 30)

def _sun_at(day: date, depression: float, rising: bool) -> datetime:
    o = _observer()
    o.date = f"{day:%Y/%m/%d} 09:00"
    o.horizon = str(-depression)
    fn = o.previous_rising if rising else o.next_setting
    t = fn(ephem.Sun(), use_center=True).datetime()
    return t.replace(tzinfo=timezone.utc).astimezone(TZ)

def _round(t: datetime) -> str:
    return (t + timedelta(seconds=30)).strftime("%H:%M")

def prayer_times(day: date) -> dict:
    o = _observer()
    o.date = f"{day:%Y/%m/%d} 06:00"
    noon = o.next_transit(ephem.Sun()).datetime().replace(tzinfo=timezone.utc).astimezone(TZ)
    return {"fajr": _round(_sun_at(day, 17.8, True)),
            "sunrise": _round(_sun_at(day, 0.6, True)),
            "dhuhr": _round(noon + timedelta(minutes=1)),
            "maghrib": _round(_sun_at(day, 4.7, False))}
```

## 12. Event seed data

71 events transcribed from the calendar's event index. Their Hijri rules reproduce the printed 2027 dates (`date_2027`, month-day). Titles are shortened and retyped, so they need proofreading by a person. English titles are to be added and reviewed. Quds Day, civil holidays and school dates are not in this table.

```text
month|day|kind|flags|date_2027|title_ar
7|1|birth||11-30|مولد الإمام محمد الباقر (ع)
7|2|birth||12-01|مولد الإمام علي الهادي (ع)
7|3|martyrdom||12-02|استشهاد الإمام علي الهادي (ع)
7|9|birth|variant|12-08|مولد عبدالله الرضيع (ع)
7|10|birth||12-09|مولد الإمام محمد الجواد (ع)
7|13|birth||12-12|مولد الإمام علي (ع)
7|15|martyrdom||12-14|وفاة السيدة زينب الكبرى (ع)
7|25|martyrdom||01-04|استشهاد الإمام موسى الكاظم (ع)
7|27|occasion||01-06|المبعث النبوي الشريف
8|3|birth||01-12|مولد الإمام الحسين (ع)
8|4|birth||01-13|مولد أبي الفضل العباس (ع)
8|5|birth||01-14|مولد الإمام زين العابدين (ع)
8|11|birth||01-20|مولد علي الأكبر (ع)
8|15|birth||01-24|مولد الإمام الحجة (عج)
9|1|occasion||02-09|بداية شهر رمضان المبارك
9|7|martyrdom|variant|02-15|وفاة أبي طالب (ع)
9|10|martyrdom||02-18|وفاة السيدة خديجة الكبرى (ع)
9|15|birth||02-23|مولد الإمام الحسن المجتبى (ع)
9|19|night|night_before|02-26|ليلة القدر 19
9|19|martyrdom||02-27|ضربة الإمام علي (ع)
9|21|night|night_before|02-28|ليلة القدر 21
9|21|martyrdom||03-01|استشهاد الإمام علي (ع)
9|23|night|night_before|03-02|ليلة القدر 23
10|1|eid||03-10|عيد الفطر المبارك
10|8|martyrdom||03-17|ذكرى هدم قبور أئمة البقيع (ع)
10|15|martyrdom||03-24|استشهاد الحمزة (ع)
10|25|martyrdom||04-03|استشهاد الإمام جعفر الصادق (ع)
11|1|birth||04-09|مولد السيدة فاطمة المعصومة (ع)
11|11|birth||04-19|مولد الإمام علي الرضا (ع)
11|25|occasion||05-03|يوم دحو الأرض
11|29|martyrdom||05-07|استشهاد الإمام محمد الجواد (ع)
12|1|occasion||05-08|زواج الإمام علي بالسيدة فاطمة (ع)
12|7|martyrdom||05-14|استشهاد الإمام محمد الباقر (ع)
12|8|occasion||05-15|يوم التروية وخروج الإمام الحسين من مكة
12|9|occasion||05-16|يوم عرفة / استشهاد مسلم بن عقيل (ع)
12|10|eid||05-17|عيد الأضحى المبارك
12|18|eid||05-25|عيد الغدير الأغر
12|20|birth|variant|05-27|مولد الإمام موسى الكاظم (ع)
1|1|occasion||06-06|رأس السنة الهجرية
1|2|occasion||06-07|وصول الإمام الحسين (ع) إلى كربلاء
1|3|occasion||06-08|وصول جيش عمر بن سعد إلى كربلاء
1|9|martyrdom||06-14|تاسوعاء
1|10|martyrdom||06-15|عاشوراء
1|13|martyrdom||06-18|دفن شهداء الطف
1|25|martyrdom||06-30|استشهاد الإمام زين العابدين (ع)
2|5|martyrdom||07-10|وفاة السيدة رقية (ع)
2|7|martyrdom|variant|07-12|استشهاد الإمام الحسن (ع)
2|7|birth|variant|07-12|مولد الإمام الكاظم (ع)
2|17|martyrdom|variant|07-22|استشهاد الإمام الرضا (ع)
2|20|martyrdom||07-25|أربعين الإمام الحسين (ع)
2|25|martyrdom|variant|07-30|وفاة مريم بنت عمران (ع)
2|26|martyrdom||07-31|استشهاد أولاد مسلم (ع)
2|27|martyrdom|variant|08-01|استشهاد النبي يحيى (ع)
2|28|martyrdom||08-02|استشهاد الرسول الأعظم محمد (ص)
3|1|occasion||08-04|الهجرة النبوية الشريفة
3|5|martyrdom||08-08|وفاة السيدة سكينة (ع)
3|8|martyrdom||08-11|استشهاد الإمام الحسن العسكري (ع)
3|9|occasion||08-12|بدء إمامة الحجة (عج)
3|12|occasion||08-15|بداية أسبوع الوحدة الإسلامية
3|17|birth||08-20|مولد الرسول (ص) والإمام الصادق (ع)
3|27|occasion|variant|08-30|معراج الرسول (ص)
4|8|birth||09-10|مولد الإمام الحسن العسكري (ع)
4|8|martyrdom|variant|09-10|شهادة الزهراء (ع) - الأربعين
4|10|martyrdom||09-12|وفاة السيدة فاطمة المعصومة (ع)
5|5|birth||10-06|مولد السيدة زينب الكبرى (ع)
5|13|martyrdom|variant|10-14|استشهاد الزهراء (ع) - 75 يوماً
5|22|martyrdom||10-23|وفاة القاسم ابن الإمام الكاظم (ع)
6|3|martyrdom|variant|11-03|استشهاد الزهراء (ع) - 95 يوماً
6|13|martyrdom||11-13|وفاة السيدة أم البنين (ع)
6|20|birth||11-20|مولد السيدة فاطمة الزهراء (ع)
6|29|martyrdom||11-29|وفاة السيد محمد ابن الإمام الهادي (ع)
```

## 13. Open questions for the owner
1. Who publishes the calendar, and do they allow its use?
2. Which authority does it follow, and how do they calculate estimates?
3. Is page 17 of the PDF a method note? It could not be read.
4. Who announces the month start in Bahrain, and who will publish the override?
5. Should users be able to choose another authority or city later?
6. App name, branding and languages beyond Arabic and English?

Until answered, use the defaults in this plan.
