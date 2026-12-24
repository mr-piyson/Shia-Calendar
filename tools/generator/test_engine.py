from datetime import date, timedelta
import csv
import sqlite3
from pathlib import Path

from engine import next_month_start, prayer_times, crescent_q

STARTS = """2026-12-11 2027-01-10 2027-02-09 2027-03-10 2027-04-09 2027-05-08 2027-06-06
2027-07-06 2027-08-04 2027-09-03 2027-10-02 2027-11-01 2027-11-30 2027-12-30""".split()
S = """01-01 05:04 06:26 11:42 17:16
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

mins = lambda s: int(s[:2]) * 60 + int(s[3:])
worst = {}
for line in S.split("\n"):
    d, *v = line.split()
    got = prayer_times(date.fromisoformat("2027-" + d))
    for k, w in zip(got, v):
        worst[k] = max(worst.get(k, 0), abs(mins(got[k]) - mins(w)))
print("worst minutes", worst)
assert max(worst.values()) <= 2


def test_golden_2027_has_every_day():
    root = Path(__file__).resolve().parents[2]
    golden = root / "data" / "golden_2027.csv"
    assert golden.exists()
    with golden.open("r", encoding="utf-8", newline="") as handle:
        rows = list(csv.DictReader(handle))
    assert len(rows) == 365
    dates = [date.fromisoformat(row["g_date"]) for row in rows]
    assert dates == [date(2027, 1, 1) + timedelta(days=i) for i in range(365)]


def test_month_lengths_and_database_ranges():
    root = Path(__file__).resolve().parents[2]
    database = root / "data" / "calendar.db"
    assert database.exists()
    with sqlite3.connect(database) as connection:
        months = connection.execute(
            "SELECT h_year, h_month, g_start FROM month "
            "WHERE profile_id = 'naked_eye_bh' "
            "ORDER BY g_start"
        ).fetchall()
    assert len(months) >= 47
    assert months[0][2] == "2026-12-11"
    assert date.fromisoformat(months[-1][2]) <= date(2031, 1, 31)
    for current, following in zip(months, months[1:]):
        length = (date.fromisoformat(following[2]) - date.fromisoformat(current[2])).days
        assert length in (29, 30), (current, following, length)


if __name__ == "__main__":
    test_golden_2027_has_every_day()
    test_month_lengths_and_database_ranges()
    print("golden and database: OK")
