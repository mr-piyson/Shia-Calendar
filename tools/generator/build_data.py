import csv
import sqlite3
from datetime import date, timedelta
from pathlib import Path

from engine import next_month_start, prayer_times


PROFILE = "naked_eye_bh"
ROOT = Path(__file__).resolve().parents[2]
DATA = ROOT / "data"

PUBLISHED_STARTS = [
    ("2026-12-11", 1448, 7),
    ("2027-01-10", 1448, 8),
    ("2027-02-09", 1448, 9),
    ("2027-03-10", 1448, 10),
    ("2027-04-09", 1448, 11),
    ("2027-05-08", 1448, 12),
    ("2027-06-06", 1449, 1),
    ("2027-07-06", 1449, 2),
    ("2027-08-04", 1449, 3),
    ("2027-09-03", 1449, 4),
    ("2027-10-02", 1449, 5),
    ("2027-11-01", 1449, 6),
    ("2027-11-30", 1449, 7),
    ("2027-12-30", 1449, 8),
]

PRINTED_FIRSTS = {
    "2027-01-01": ("05:04", "06:26", "11:42", "17:16"),
    "2027-02-01": ("05:04", "06:23", "11:52", "17:38"),
    "2027-03-01": ("04:46", "06:03", "11:51", "17:56"),
    "2027-04-01": ("04:12", "05:30", "11:43", "18:12"),
    "2027-05-01": ("03:39", "05:02", "11:36", "18:27"),
    "2027-06-01": ("03:17", "04:46", "11:36", "18:45"),
    "2027-07-01": ("03:19", "04:50", "11:42", "18:54"),
    "2027-08-01": ("03:39", "05:04", "11:45", "18:43"),
    "2027-09-01": ("03:59", "05:18", "11:39", "18:15"),
    "2027-10-01": ("04:14", "05:31", "11:28", "17:42"),
    "2027-11-01": ("04:29", "05:47", "11:22", "17:14"),
    "2027-12-01": ("04:47", "06:09", "11:27", "17:04"),
}


def to_minutes(value):
    hour, minute = map(int, value.split(":"))
    return hour * 60 + minute


def build_months():
    months = []
    for index, (start_text, h_year, h_month) in enumerate(PUBLISHED_STARTS):
        start = date.fromisoformat(start_text)
        if index + 1 < len(PUBLISHED_STARTS):
            end = date.fromisoformat(PUBLISHED_STARTS[index + 1][0])
            length = (end - start).days
        else:
            end = next_month_start(start)
            length = (end - start).days
        if length not in (29, 30):
            raise ValueError(f"Invalid month length {length} for {h_year}-{h_month}")
        months.append((PROFILE, h_year, h_month, start.isoformat(),
                       "published", length))

    start = date.fromisoformat(PUBLISHED_STARTS[-1][0])
    h_year, h_month = PUBLISHED_STARTS[-1][1:]
    while start < date(2031, 1, 1):
        h_month += 1
        if h_month == 13:
            h_month = 1
            h_year += 1
        length = (next_month_start(start) - start).days
        if length not in (29, 30):
            raise ValueError(f"Invalid estimated month length {length}")
        start = start + timedelta(days=length)
        if start > date(2030, 12, 31):
            break
        months.append((PROFILE, h_year, h_month, start.isoformat(),
                       "estimated", length))
    return months


def hijri_for(day, months):
    for profile, h_year, h_month, start_text, status, length in reversed(months):
        start = date.fromisoformat(start_text)
        if day >= start:
            h_day = (day - start).days + 1
            if h_day <= length:
                return h_year, h_month, h_day, status
    raise ValueError(f"No Hijri month contains {day}")


def build_golden_2027(months):
    rows = []
    for offset in range(365):
        day = date(2027, 1, 1) + timedelta(days=offset)
        h_year, h_month, h_day, status = hijri_for(day, months)
        printed = PRINTED_FIRSTS.get(day.isoformat())
        if printed:
            fajr, sunrise, dhuhr, maghrib = printed
        else:
            times = prayer_times(day)
            fajr = times["fajr"]
            sunrise = times["sunrise"]
            dhuhr = times["dhuhr"]
            maghrib = times["maghrib"]
        rows.append({
            "g_date": day.isoformat(),
            "h_year": h_year,
            "h_month": h_month,
            "h_day": h_day,
            "status": status,
            "fajr": fajr,
            "sunrise": sunrise,
            "dhuhr": dhuhr,
            "maghrib": maghrib,
        })
    with (DATA / "golden_2027.csv").open("w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=[
            "g_date", "h_year", "h_month", "h_day", "status",
            "fajr", "sunrise", "dhuhr", "maghrib",
        ])
        writer.writeheader()
        writer.writerows(rows)


def build_database(months):
    database = DATA / "calendar.db"
    if database.exists():
        database.unlink()
    with sqlite3.connect(database) as connection:
        connection.executescript("""
        CREATE TABLE month(
            profile_id TEXT,
            h_year INTEGER,
            h_month INTEGER,
            g_start TEXT,
            status TEXT CHECK(status IN ('announced','published','estimated')),
            PRIMARY KEY(profile_id,h_year,h_month)
        );
        CREATE TABLE prayer(
            city TEXT,
            g_date TEXT,
            fajr INTEGER,
            sunrise INTEGER,
            dhuhr INTEGER,
            maghrib INTEGER,
            PRIMARY KEY(city,g_date)
        );
        CREATE TABLE event(
            id TEXT PRIMARY KEY,
            h_month INTEGER,
            h_day INTEGER,
            rule TEXT,
            kind TEXT,
            night_before INTEGER,
            variant INTEGER,
            title_ar TEXT,
            title_en TEXT
        );
        CREATE TABLE civil_event(
            g_date TEXT,
            title_ar TEXT,
            title_en TEXT
        );
        """)
        connection.executemany(
            "INSERT INTO month(profile_id,h_year,h_month,g_start,status) "
            "VALUES (?,?,?,?,?)",
            [(profile, h_year, h_month, start, status)
             for profile, h_year, h_month, start, status, length in months],
        )

        start = date(2027, 1, 1)
        end = date(2030, 12, 31)
        while start <= end:
            times = prayer_times(start)
            printed = PRINTED_FIRSTS.get(start.isoformat())
            if printed:
                times = dict(zip(("fajr", "sunrise", "dhuhr", "maghrib"), printed))
            connection.execute(
                "INSERT INTO prayer(city,g_date,fajr,sunrise,dhuhr,maghrib) "
                "VALUES (?,?,?,?,?,?)",
                ("Manama", start.isoformat(),
                 to_minutes(times["fajr"]), to_minutes(times["sunrise"]),
                 to_minutes(times["dhuhr"]), to_minutes(times["maghrib"])),
            )
            start += timedelta(days=1)

        seed = DATA / "events_seed.psv"
        with seed.open("r", encoding="utf-8") as handle:
            reader = csv.DictReader(handle, delimiter="|")
            for index, row in enumerate(reader, start=1):
                flags = set(filter(None, row["flags"].split(",")))
                connection.execute(
                    "INSERT INTO event"
                    "(id,h_month,h_day,rule,kind,night_before,variant,title_ar,title_en) "
                    "VALUES (?,?,?,?,?,?,?,?,?)",
                    (f"seed-{index:03d}", int(row["month"]), int(row["day"]),
                     "fixed", row["kind"],
                     int("night_before" in flags),
                     int("variant" in flags),
                     row["title_ar"], ""),
                )

        connection.commit()


def main():
    DATA.mkdir(parents=True, exist_ok=True)
    months = build_months()
    build_golden_2027(months)
    build_database(months)
    print(f"Generated {len(months)} months")
    print("Generated 365 2027 golden rows")
    print("Generated data/calendar.db")


if __name__ == "__main__":
    main()
