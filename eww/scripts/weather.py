#!/usr/bin/env python3
"""Weather for the desktop card, from open-meteo.com (free, no account). Prints JSON every 15 minutes.
  weather.py                  keep printing (used by eww)
  weather.py set "City" [f]   change the city; add f for Fahrenheit
Only the city's coordinates are sent. The city is kept in ~/.config/weather-city.json, outside the dotfiles."""
import datetime, json, os, sys, time, urllib.parse, urllib.request

CONF = os.path.expanduser("~/.config/weather-city.json")
CACHE = os.path.expanduser("~/.cache/eww/weather.json")
EVERY = 15 * 60
DEFAULT = {"name": "Toronto", "lat": 43.7, "lon": -79.42, "unit": "celsius"}
SUN, NIGHT, PARTLY, NPARTLY, CLOUD, FOG, RAIN, POUR, SNOW, STORM = (chr(c) for c in (
    0xF0599, 0xF0594, 0xF0595, 0xF0F31, 0xF0590, 0xF0591, 0xF0597, 0xF0596, 0xF0598, 0xF0593))


def get(url, **params):
    with urllib.request.urlopen(url + "?" + urllib.parse.urlencode(params), timeout=15) as r:
        return json.load(r)


def describe(code, day=True):
    for codes, icon, text in (
            ((0,), SUN if day else NIGHT, "Clear"), ((1,), SUN if day else NIGHT, "Mostly clear"),
            ((2,), PARTLY if day else NPARTLY, "Partly cloudy"), ((3,), CLOUD, "Cloudy"),
            ((45, 48), FOG, "Fog"), ((51, 53, 55), RAIN, "Drizzle"), ((56, 57, 66, 67), RAIN, "Freezing rain"),
            ((61,), RAIN, "Light rain"), ((63,), RAIN, "Rain"), ((65,), POUR, "Heavy rain"),
            ((71,), SNOW, "Light snow"), ((73, 77), SNOW, "Snow"), ((75,), SNOW, "Heavy snow"),
            ((80, 81, 82), POUR, "Showers"), ((85, 86), SNOW, "Snow showers"), ((95, 96, 99), STORM, "Thunderstorm")):
        if code in codes: return icon, text
    return CLOUD, ""


def city():
    try: return {**DEFAULT, **json.load(open(CONF))}
    except (OSError, ValueError): return DEFAULT


def fetch(c):
    f = c["unit"] == "fahrenheit"
    d = get("https://api.open-meteo.com/v1/forecast", latitude=c["lat"], longitude=c["lon"], timezone="auto",
            forecast_days=6, temperature_unit=c["unit"], wind_speed_unit="mph" if f else "kmh",
            current="temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,wind_speed_10m,is_day",
            daily="weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max")
    now, day = d["current"], d["daily"]
    icon, text = describe(now["weather_code"], now["is_day"])
    days = [{"day": datetime.date.fromisoformat(day["time"][i]).strftime("%a"),
             "icon": describe(day["weather_code"][i])[0],
             "hi": round(day["temperature_2m_max"][i]), "lo": round(day["temperature_2m_min"][i]),
             "rain": day["precipitation_probability_max"][i] or 0} for i in range(6)]
    return {"ok": True, "city": c["name"], "icon": icon, "text": text,
            "temp": f"{round(now['temperature_2m'])}°{'F' if f else 'C'}", "feels": round(now["apparent_temperature"]),
            "humidity": now["relative_humidity_2m"], "wind": f"{round(now['wind_speed_10m'])} {'mph' if f else 'km/h'}",
            "today": days[0], "days": days[1:]}


def set_city(name, unit):
    hits = get("https://geocoding-api.open-meteo.com/v1/search", name=name, count=1).get("results")
    if not hits: sys.exit(f"No city found for '{name}'")
    h = hits[0]
    json.dump({"name": h["name"], "lat": round(h["latitude"], 2), "lon": round(h["longitude"], 2), "unit": unit},
              open(CONF, "w"))
    print("Weather set to", ", ".join(x for x in (h["name"], h.get("admin1"), h.get("country")) if x))


def main():
    os.makedirs(os.path.dirname(CACHE), exist_ok=True)
    due, shown = 0, None
    try:
        saved = json.load(open(CACHE))
        if saved["for"] == city():      # last known weather, until the first update
            print(json.dumps(saved["data"]), flush=True)
            shown, due = saved["for"], saved["at"] + EVERY
    except (OSError, ValueError, KeyError): pass
    while True:
        c = city()
        if time.time() >= due or c != shown:
            try:
                data = fetch(c)
                json.dump({"for": c, "at": time.time(), "data": data}, open(CACHE, "w"))
                print(json.dumps(data), flush=True)
                shown, due = c, time.time() + EVERY
            except (OSError, ValueError, KeyError):     # offline: keep what is shown, try again soon
                shown, due = c, time.time() + 60
        time.sleep(10)


if len(sys.argv) > 2 and sys.argv[1] == "set":
    set_city(sys.argv[2], "fahrenheit" if sys.argv[3:4] == ["f"] else "celsius")
else: main()
