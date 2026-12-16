import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// zerolayer.clock · la hora en la barra y, al pulsarla, el tiempo de tu ciudad (ahora, hoy y las
// próximas horas, de Open-Meteo) y el calendario del mes, en estilo ZERØ Dot.
//   ←/→ (h/l) o la rueda cambian de mes · Enter vuelve a hoy · r recarga el tiempo · Esc cierra
// Ajustes (omarchy bar set zerolayer.clock <clave> <valor>):
//   format "dddd HH:mm"       formato de la barra (el de Qt; por defecto HH:mm)
//   lat 38.72 · lon -9.14     ubicación del tiempo (con --json); city "Lisboa" para el título
//   weather false             sin tiempo: solo calendario, y nada se conecta a la red
//   weekStartDay monday       primer día de la semana (el mismo ajuste que omarchy.clock); por defecto, el del idioma
// Atajo: omarchy-shell zerolayer.clock toggle
Panel {
  id: root
  moduleName: "zerolayer.clock"
  ipcTarget: "zerolayer.clock"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  function ajuste(nombre, defecto) {
    const v = setting(nombre, defecto)
    if (typeof defecto === "boolean") return !(v === false || v === "false" || v === 0 || v === "0")
    if (typeof defecto === "number") { const n = Number(v); return isFinite(n) ? n : defecto }
    return String(v === undefined || v === null ? defecto : v)
  }

  readonly property bool conTiempo: ajuste("weather", true)
  readonly property string ciudad: ajuste("city", "").slice(0, 40)
  readonly property string formato: ajuste("format", "HH:mm").slice(0, 60)
  readonly property var loc: Qt.locale(Commons.I18n.formatLocale)
  readonly property int inicioSemana: {
    const v = setting("weekStartDay", null)
    if (typeof v === "number" && isFinite(v)) return ((Math.round(v) % 7) + 7) % 7
    const i = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"].indexOf(String(v || "").trim().toLowerCase())
    return i >= 0 ? i : loc.firstDayOfWeek % 7
  }

  Weather {
    id: w
    lat: root.ajuste("lat", NaN)
    lon: root.ajuste("lon", NaN)
  }

  // ── la hora: un tic al cambiar de minuto (o de segundo, si el formato los enseña) ──
  property date ahora: new Date()
  readonly property bool segundos: /s/.test(formato.replace(/'[^']*'/g, ""))
  Timer {
    id: tic
    repeat: false
    onTriggered: {
      root.ahora = new Date()
      interval = root.segundos ? 1000 - root.ahora.getMilliseconds() + 5
        : 60000 - (root.ahora.getSeconds() * 1000 + root.ahora.getMilliseconds()) + 50
      start()
    }
  }
  Component.onCompleted: tic.triggered()
  onSegundosChanged: tic.triggered()
  readonly property string etiqueta: ahora.toLocaleString(loc, formato)

  // ── calendario ──
  property int mes: ahora.getMonth()
  property int anio: ahora.getFullYear()
  function hoy() { mes = ahora.getMonth(); anio = ahora.getFullYear() }
  function mover(n) { const d = new Date(anio, mes + n, 1); mes = d.getMonth(); anio = d.getFullYear() }
  onOpenedChanged: if (opened) { ahora = new Date(); hoy(); if (conTiempo) w.siHaceFalta() }

  // Colores y letra del tema de Omarchy.
  readonly property color fg: Commons.Color.popups.text
  readonly property color dim: Qt.darker(fg, 1.7)
  readonly property color faint: Qt.darker(fg, 3.4)
  readonly property color good: Commons.Color.accent
  readonly property color bg: Commons.Color.popups.background
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family
  readonly property int px: Style.font.body
  readonly property int fila: Math.round(px * 2)
  readonly property real ch: medida.advanceWidth
  TextMetrics { id: medida; font.family: root.fontFamily; font.pixelSize: root.px; text: "0" }

  readonly property string mensajeTiempo: w.error === "noLocation" ? strings.t("noLocation")
    : w.error === "offline" ? strings.t("offline")
    : w.error === "bad" ? strings.t("badAnswer") : strings.t("asking")

  component Txt: Text {
    textFormat: Text.PlainText
    font.family: root.fontFamily
    font.pixelSize: root.px
    color: root.fg
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
    height: root.fila
  }
  component Raya: Rectangle { width: parent.width; height: 1; color: root.faint }
  component Hueco: Item { width: 1; height: root.fila / 2 }
  component Dato: Row {
    property string icono
    property string valor
    spacing: root.ch / 2
    Txt { text: parent.icono; color: root.dim }
    Txt { text: parent.valor }
  }
  component Flecha: Txt {
    id: f
    signal pulsado()
    color: zf.containsMouse ? root.fg : root.dim
    MouseArea { id: zf; anchors.fill: parent; anchors.margins: -Style.space(6); hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: f.pulsado() }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.etiqueta
    horizontalMargin: 8.75
    tooltipText: root.ahora.toLocaleDateString(root.loc, Locale.LongFormat)
    pressFeedbackButtons: Qt.NoButton
    onPressed: function(b) { root.toggle() }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(340))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight)

    content: PanelKeyCatcher {
      id: keys
      implicitHeight: col.implicitHeight
      anchors.fill: parent

      onMoveRequested: function(dx, dy) { if (dx || dy) root.mover(dx || dy) }
      onActivateRequested: root.hoy()
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }
      onTextKey: function(t) { if (t.toLowerCase() === "r" && root.conTiempo) w.pedir() }

      Column {
        id: col
        width: parent.width
        WheelHandler { onWheel: function(ev) { root.mover(ev.angleDelta.y > 0 ? -1 : 1) } }

        // ── cabecera: ciudad (o «tiempo») y la fecha ──
        Item {
          width: parent.width; height: root.fila
          Txt {
            font.bold: true
            width: parent.width / 2
            text: root.conTiempo ? (root.ciudad ? root.ciudad.toLowerCase() : strings.t("weather")) : strings.t("calendar")
          }
          Txt {
            anchors.right: parent.right
            text: root.ahora.toLocaleDateString(root.loc, "dddd d").toLowerCase()
            color: root.dim
          }
        }
        Raya {}

        // ── el tiempo ──
        Column {
          visible: root.conTiempo
          width: parent.width
          Hueco {}
          Item {
            width: parent.width
            height: 2 * root.fila
            visible: w.listo
            Txt {
              id: icono
              height: parent.height
              font.pixelSize: Style.font.display
              text: w.ahora ? w.icono(w.ahora.codigo, w.ahora.dia) : ""
            }
            Txt {
              id: grados
              x: icono.width + root.ch
              height: parent.height
              font.pixelSize: Style.font.display
              text: w.ahora ? Commons.I18n.formatNumber(w.ahora.temp) + "°" : ""
            }
            Column {
              x: grados.x + grados.width + 2 * root.ch
              width: parent.width - x
              Txt { width: parent.width; text: w.ahora ? strings.t("wmo." + w.grupo(w.ahora.codigo)) : "" }
              Txt {
                width: parent.width; color: root.dim
                text: w.ahora && w.hoy ? strings.t("feels").arg(Commons.I18n.formatNumber(w.ahora.sensacion))
                  + " · " + Commons.I18n.formatNumber(w.hoy.max) + "°/" + Commons.I18n.formatNumber(w.hoy.min) + "°" : ""
              }
            }
          }
          Txt {
            visible: !w.listo
            width: parent.width
            height: 2 * root.fila
            wrapMode: Text.WordWrap
            color: root.dim
            text: root.mensajeTiempo
          }
          Row {
            visible: w.listo
            spacing: 2 * root.ch
            Dato { icono: "\u{F058C}"; valor: Commons.I18n.formatNumber(w.hoy ? w.hoy.lluvia : 0) + "%" }
            Dato { icono: "\u{F059D}"; valor: Commons.I18n.formatNumber(w.ahora ? w.ahora.viento : 0) + " km/h" }
            Dato { icono: "\u{F059C}"; valor: w.hoy ? w.hoy.amanecer : "" }
            Dato { icono: "\u{F059B}"; valor: w.hoy ? w.hoy.ocaso : "" }
          }

          // Próximas horas, de dos en dos.
          Hueco {}
          Row {
            visible: w.listo
            Repeater {
              model: w.horas.filter((h, i) => i % 2 === 0).slice(0, 6)
              delegate: Column {
                required property var modelData
                width: Math.floor(col.width / 6)
                Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; color: root.dim; text: parent.modelData.hora + "h" }
                Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: w.icono(parent.modelData.codigo, parent.modelData.dia) }
                Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Commons.I18n.formatNumber(parent.modelData.temp) + "°" }
                Txt {
                  width: parent.width; horizontalAlignment: Text.AlignHCenter
                  color: parent.modelData.lluvia >= 50 ? root.fg : root.dim
                  text: parent.modelData.lluvia >= 10 ? Commons.I18n.formatNumber(parent.modelData.lluvia) + "%" : "·"
                }
              }
            }
          }
          Hueco {}
          Raya {}
        }

        // ── calendario ──
        Hueco {}
        Item {
          width: parent.width
          height: root.fila
          Flecha { x: root.ch; text: "\u{F0141}"; onPulsado: root.mover(-1) }
          Txt {
            anchors.horizontalCenter: parent.horizontalCenter
            text: new Date(root.anio, root.mes, 1).toLocaleDateString(root.loc, "MMMM yyyy").toLowerCase()
            color: root.mes === root.ahora.getMonth() && root.anio === root.ahora.getFullYear() ? root.fg : root.dim
            font.bold: true
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.hoy() }
          }
          Flecha { x: parent.width - width - root.ch; text: "\u{F0142}"; onPulsado: root.mover(1) }
        }
        Grid {
          id: rejilla
          columns: 7
          anchors.horizontalCenter: parent.horizontalCenter
          readonly property int celda: Math.floor(col.width / 7)
          // Primer día de la semana (weekStartDay o el del idioma); 6 semanas fijas para que no salte la altura.
          readonly property int primero: root.inicioSemana
          readonly property int hueco: (new Date(root.anio, root.mes, 1).getDay() - primero + 7) % 7
          Repeater {
            model: 7
            delegate: Txt {
              required property int index
              readonly property int diaSemana: (rejilla.primero + index) % 7
              width: rejilla.celda; horizontalAlignment: Text.AlignHCenter; color: root.dim
              text: root.loc.dayName(diaSemana, Locale.NarrowFormat).toLowerCase()
            }
          }
          Repeater {
            model: 42
            delegate: Item {
              required property int index
              readonly property date dia: new Date(root.anio, root.mes, index - rejilla.hueco + 1)
              readonly property bool delMes: dia.getMonth() === root.mes
              readonly property bool esHoy: dia.toDateString() === root.ahora.toDateString()
              readonly property bool finde: dia.getDay() === 0 || dia.getDay() === 6
              width: rejilla.celda
              height: root.fila
              Rectangle {
                visible: parent.esHoy
                anchors.centerIn: parent
                width: Math.min(parent.width - 2, 4 * root.ch); height: parent.height - 2
                color: root.fg
                antialiasing: false
              }
              Txt {
                width: parent.width; horizontalAlignment: Text.AlignHCenter
                text: Commons.I18n.formatNumber(parent.dia.getDate())
                color: parent.esHoy ? root.bg : !parent.delMes ? root.faint : parent.finde ? root.dim : root.fg
                font.bold: parent.esHoy
              }
            }
          }
        }
        Hueco {}
        Raya {}
        Txt {
          width: parent.width
          text: root.conTiempo ? strings.t("keys") : strings.t("keysNoWeather")
          color: root.faint
          font.pixelSize: Style.font.caption
        }
      }
    }
  }
}
