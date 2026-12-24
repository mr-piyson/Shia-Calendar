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
    return (arcv - (11.8371 - 6.3226 * w + 0.7319 * w * w - 0.1018 * w ** 3)) / 10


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
    return {
        "fajr": _round(_sun_at(day, 17.8, True)),
        "sunrise": _round(_sun_at(day, 0.6, True)),
        "dhuhr": _round(noon + timedelta(minutes=1)),
        "maghrib": _round(_sun_at(day, 4.7, False)),
    }
