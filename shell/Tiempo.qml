pragma Singleton
// ZerØ shell · el tiempo de Open-Meteo (sin cuenta ni clave) para la ubicación de shell.json.
// Pide el ahora, las próximas horas y hoy; refresca cada 30 minutos y al cambiar la ubicación.
// La misma lógica está en modules/clock/Weather.qml (el plugin zerolayer.clock): si cambias una, cambia la otra.
import QtQuick
import Quickshell

Singleton {
    id: root

    property bool listo: false
    property string error: ""
    property var ahora: null     // { temp, sensacion, codigo, dia, viento, humedad }
    property var hoy: null       // { max, min, lluvia, amanecer, ocaso }
    property var horas: []       // [{ hora, temp, codigo, lluvia, dia }] desde la hora actual
    property date actualizado: new Date(0)

    readonly property var lugar: Config.ubicacion
    onLugarChanged: pedir()

    function descripcion(c) {
        if (c === 0) return "despejado";
        if (c === 1) return "casi despejado";
        if (c === 2) return "parcialmente nublado";
        if (c === 3) return "nublado";
        if (c <= 48) return "niebla";
        if (c <= 57) return "llovizna";
        if (c <= 65) return "lluvia";
        if (c <= 67) return "lluvia helada";
        if (c <= 77) return "nieve";
        if (c <= 82) return "chubascos";
        if (c <= 86) return "nevadas";
        return "tormenta";
    }

    function pedir() {
        if (!lugar) { error = "sin ubicación en shell.json"; return }
        const q = "latitude=" + lugar.lat + "&longitude=" + lugar.lon + "&timezone=auto&forecast_days=2" +
            "&current=temperature_2m,apparent_temperature,weather_code,is_day,wind_speed_10m,relative_humidity_2m" +
            "&hourly=temperature_2m,precipitation_probability,weather_code,is_day" +
            "&daily=temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset";
        const x = new XMLHttpRequest();
        x.onreadystatechange = () => {
            if (x.readyState !== XMLHttpRequest.DONE) return;
            if (x.status !== 200) { error = "sin conexión"; return }
            try { leer(JSON.parse(x.responseText)) } catch (e) { error = "respuesta rara" }
        };
        x.open("GET", "https://api.open-meteo.com/v1/forecast?" + q);
        x.send();
    }

    function leer(j) {
        const c = j.current, h = j.hourly, d = j.daily;
        ahora = {
            temp: Math.round(c.temperature_2m), sensacion: Math.round(c.apparent_temperature),
            codigo: c.weather_code, dia: c.is_day === 1,
            viento: Math.round(c.wind_speed_10m), humedad: Math.round(c.relative_humidity_2m)
        };
        const hm = s => String(s).slice(11, 16);
        hoy = {
            max: Math.round(d.temperature_2m_max[0]), min: Math.round(d.temperature_2m_min[0]),
            lluvia: d.precipitation_probability_max[0] || 0,
            amanecer: hm(d.sunrise[0]), ocaso: hm(d.sunset[0])
        };
        // Horas en la zona de la ubicación: «2026-12-16T17:00». La actual es la de c.time.
        const desde = Math.max(0, h.time.indexOf(String(c.time).slice(0, 13) + ":00"));
        const lista = [];
        for (let i = desde + 1; i < Math.min(h.time.length, desde + 13); i++)
            lista.push({ hora: h.time[i].slice(11, 13), temp: Math.round(h.temperature_2m[i]),
                         codigo: h.weather_code[i], lluvia: h.precipitation_probability[i] || 0, dia: h.is_day[i] === 1 });
        horas = lista;
        error = "";
        listo = true;
        actualizado = new Date();
    }

    Timer { interval: 30 * 60 * 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.pedir() }
}
