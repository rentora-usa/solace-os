pragma Singleton
import QtQuick
import Quickshell

// Weather for the desktop widget, from Open-Meteo (free, no account or key).
// Only asks while the widget is on and a place has been chosen in Settings.
Singleton {
    id: root

    readonly property bool enabled: Settings.opts.widgetWeather && placeSet
    readonly property bool placeSet: Settings.opts.weatherPlace.length > 0
    property var current: null      // { temp, code, isDay, feels, wind, humidity }
    property var days: []            // [{ date, max, min, code }]
    property bool failed: false
    property real fetchedAt: 0
    property var searchResults: []
    property bool searching: false

    onEnabledChanged: if (enabled) fetch()
    Connections {
        target: Settings.opts
        function onWeatherLatChanged() { if (root.enabled) refetch.restart(); }
        function onWeatherFahrenheitChanged() { if (root.enabled) refetch.restart(); }
    }
    Timer { id: refetch; interval: 400; onTriggered: root.fetch() }
    Timer { running: root.enabled; repeat: true; interval: 30 * 60 * 1000; onTriggered: root.fetch() }
    Component.onCompleted: if (enabled) fetch()

    function get(url, done) {
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            if (xhr.status !== 200) { done(null); return; }
            try { done(JSON.parse(xhr.responseText)); } catch (e) { done(null); }
        };
        xhr.open("GET", url);
        xhr.send();
    }

    function fetch() {
        if (!placeSet) return;
        const o = Settings.opts;
        const unit = o.weatherFahrenheit ? "&temperature_unit=fahrenheit&wind_speed_unit=mph" : "";
        get("https://api.open-meteo.com/v1/forecast?latitude=" + o.weatherLat.toFixed(4) + "&longitude=" + o.weatherLon.toFixed(4)
            + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,is_day,wind_speed_10m"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=5" + unit, data => {
            if (!data || !data.current) { failed = true; return; }
            failed = false;
            fetchedAt = Date.now();
            const c = data.current;
            current = { temp: Math.round(c.temperature_2m), feels: Math.round(c.apparent_temperature), code: c.weather_code,
                        isDay: c.is_day === 1, wind: Math.round(c.wind_speed_10m), humidity: c.relative_humidity_2m };
            const d = data.daily;
            days = d.time.map((t, i) => ({ date: t, max: Math.round(d.temperature_2m_max[i]), min: Math.round(d.temperature_2m_min[i]), code: d.weather_code[i] }));
        });
    }

    function search(name) {
        if (name.trim().length < 2) { searchResults = []; return; }
        searching = true;
        get("https://geocoding-api.open-meteo.com/v1/search?count=6&language=en&format=json&name=" + encodeURIComponent(name.trim()), data => {
            searching = false;
            searchResults = (data?.results ?? []).map(r => ({
                name: r.name, lat: r.latitude, lon: r.longitude,
                label: [r.name, r.admin1, r.country].filter(s => s).join(", ")
            }));
        });
    }
    function choose(place) {
        Settings.opts.weatherPlace = place.name + (place.label.split(", ").length > 1 ? ", " + place.label.split(", ").slice(-1)[0] : "");
        Settings.opts.weatherLat = place.lat;
        Settings.opts.weatherLon = place.lon;
        // Fahrenheit by default where people use it
        Settings.opts.weatherFahrenheit = /United States|Liberia|Myanmar/.test(place.label);
        searchResults = [];
        fetch();
    }

    // WMO weather codes → Material Symbols icon and words
    function icon(code, isDay) {
        if (code === 0) return isDay === false ? "clear_night" : "clear_day";
        if (code <= 2) return isDay === false ? "nights_stay" : "partly_cloudy_day";
        if (code === 3) return "cloud";
        if (code === 45 || code === 48) return "foggy";
        if (code >= 51 && code <= 67) return "rainy";
        if (code >= 71 && code <= 77) return "weather_snowy";
        if (code >= 80 && code <= 82) return "rainy";
        if (code >= 85 && code <= 86) return "weather_snowy";
        if (code >= 95) return "thunderstorm";
        return "cloud";
    }
    function words(code) {
        return ({ 0: "Clear", 1: "Mostly clear", 2: "Partly cloudy", 3: "Cloudy", 45: "Fog", 48: "Freezing fog",
                  51: "Light drizzle", 53: "Drizzle", 55: "Heavy drizzle", 56: "Freezing drizzle", 57: "Freezing drizzle",
                  61: "Light rain", 63: "Rain", 65: "Heavy rain", 66: "Freezing rain", 67: "Freezing rain",
                  71: "Light snow", 73: "Snow", 75: "Heavy snow", 77: "Snow grains", 80: "Showers", 81: "Showers", 82: "Heavy showers",
                  85: "Snow showers", 86: "Snow showers", 95: "Thunderstorms", 96: "Thunderstorms, hail", 99: "Thunderstorms, hail" })[code] ?? "";
    }
}
