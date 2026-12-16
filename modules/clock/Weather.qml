// zerolayer.clock · el tiempo de Open-Meteo (sin cuenta ni clave) para la ubicación de los ajustes.
// Misma lógica que shell/Tiempo.qml del shell ZerØ (allí es un singleton); si cambias una, cambia la otra.
// No sondea: el panel lo pide al abrirse si el dato tiene más de 10 minutos.
import QtQuick

Item {
  id: root
  visible: false

  property real lat: NaN
  property real lon: NaN
  readonly property bool hayLugar: isFinite(lat) && isFinite(lon) && Math.abs(lat) <= 90 && Math.abs(lon) <= 180

  property bool listo: false
  property string error: ""      // "", "noLocation", "offline", "bad"
  property bool pidiendo: false
  property var ahora: null       // { temp, sensacion, codigo, dia, viento, humedad }
  property var hoy: null         // { max, min, lluvia, amanecer, ocaso }
  property var horas: []         // [{ hora, temp, codigo, lluvia, dia }] desde la hora siguiente
  property double actualizado: 0

  onLatChanged: olvidar()
  onLonChanged: olvidar()
  function olvidar() { listo = false; actualizado = 0; ahora = null; hoy = null; horas = [] }

  // Código WMO → grupo (clave de traducción y de icono).
  function grupo(c) {
    if (c === 0) return "clear"
    if (c === 1) return "mostlyClear"
    if (c === 2) return "partlyCloudy"
    if (c === 3) return "cloudy"
    if (c <= 48) return "fog"
    if (c <= 57) return "drizzle"
    if (c <= 65) return "rain"
    if (c <= 67) return "freezingRain"
    if (c <= 77) return "snow"
    if (c <= 82) return "showers"
    if (c <= 86) return "snowShowers"
    return "storm"
  }
  function icono(c, dia) {
    const g = cp => String.fromCodePoint(cp)
    if (c === 0) return g(dia ? 0xf0599 : 0xf0594)
    if (c <= 2) return g(dia ? 0xf0595 : 0xf0f31)
    if (c === 3) return g(0xf0590)
    if (c <= 48) return g(0xf0591)
    if (c <= 57) return g(0xf0f33)
    if (c <= 67 || (c >= 80 && c <= 81)) return g(0xf0597)
    if (c === 82) return g(0xf0596)
    if (c <= 77 || (c >= 85 && c <= 86)) return g(0xf0598)
    return g(0xf0593)
  }

  function siHaceFalta() { if (!pidiendo && (!listo || Date.now() - actualizado > 10 * 60 * 1000)) pedir() }

  property var _xhr: null
  Timer { id: plazo; interval: 12000; onTriggered: if (root._xhr) root._xhr.abort() }

  function pedir() {
    if (!hayLugar) { error = "noLocation"; return }
    const q = "latitude=" + lat.toFixed(3) + "&longitude=" + lon.toFixed(3) + "&timezone=auto&forecast_days=2" +
      "&current=temperature_2m,apparent_temperature,weather_code,is_day,wind_speed_10m,relative_humidity_2m" +
      "&hourly=temperature_2m,precipitation_probability,weather_code,is_day" +
      "&daily=temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset"
    const x = new XMLHttpRequest()
    _xhr = x
    pidiendo = true
    x.onreadystatechange = () => {
      if (x.readyState !== XMLHttpRequest.DONE) return
      plazo.stop()
      pidiendo = false
      if (x.status !== 200) { error = "offline"; return }
      if (x.responseText.length > 256 * 1024) { error = "bad"; return }
      try { leer(JSON.parse(x.responseText)) } catch (e) { error = "bad" }
    }
    x.open("GET", "https://api.open-meteo.com/v1/forecast?" + q)
    x.send()
    plazo.restart()
  }

  function num(v) { const n = Number(v); if (!isFinite(n)) throw "nan"; return Math.round(n) }
  function hm(s) { const t = String(s); return /^\d{4}-\d\d-\d\dT\d\d:\d\d/.test(t) ? t.slice(11, 16) : "" }

  function leer(j) {
    const c = j.current, h = j.hourly, d = j.daily
    if (!c || !h || !d || !Array.isArray(h.time) || !Array.isArray(d.temperature_2m_max)) throw "forma"
    ahora = {
      temp: num(c.temperature_2m), sensacion: num(c.apparent_temperature),
      codigo: num(c.weather_code), dia: c.is_day === 1,
      viento: num(c.wind_speed_10m), humedad: num(c.relative_humidity_2m)
    }
    hoy = {
      max: num(d.temperature_2m_max[0]), min: num(d.temperature_2m_min[0]),
      lluvia: Number(d.precipitation_probability_max[0]) || 0,
      amanecer: hm(d.sunrise[0]), ocaso: hm(d.sunset[0])
    }
    // Horas en la zona de la ubicación: «2026-12-16T17:00». La actual es la de c.time.
    const desde = Math.max(0, h.time.indexOf(String(c.time).slice(0, 13) + ":00"))
    const lista = []
    for (let i = desde + 1; i < Math.min(h.time.length, desde + 13); i++)
      lista.push({ hora: String(h.time[i]).slice(11, 13), temp: num(h.temperature_2m[i]),
                   codigo: num(h.weather_code[i]), lluvia: Number(h.precipitation_probability[i]) || 0, dia: h.is_day[i] === 1 })
    horas = lista
    error = ""
    listo = true
    actualizado = Date.now()
  }
}
