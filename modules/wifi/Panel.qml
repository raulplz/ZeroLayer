import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// zerolayer.wifi · panel de wifi en estilo ZERØ Dot para el shell de Omarchy.
// Redes cercanas con la señal en cuatro puntos, conectar (la clave se pide en la misma fila),
// desconectar, olvidar, wifi on/off y buscar. Datos y órdenes en Nm.qml (nmcli).
//   ↑/↓ o j/k elegir · Enter conectar · b buscar · d desconectar · x olvidar · w wifi · Esc cierra
// Atajo: omarchy-shell zerolayer.wifi toggle
Panel {
  id: root
  moduleName: "zerolayer.wifi"
  ipcTarget: "zerolayer.wifi"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  Nm { id: nm; vigilar: root.opened }

  property int sel: 0
  property string pidiendo: ""          // ssid de la red que espera la clave
  readonly property var elegida: nm.redes[sel] || null
  readonly property var conectada: nm.redes.find(r => r.activa) || null
  onPidiendoChanged: nm.quieta = pidiendo !== ""

  // Colores y letra del tema de Omarchy: el plugin sigue al tema activo.
  readonly property color fg: Commons.Color.popups.text
  readonly property color dim: Qt.darker(fg, 1.7)
  readonly property color faint: Qt.darker(fg, 3.4)
  readonly property color good: Commons.Color.accent
  readonly property color bad: Commons.Color.urgent
  readonly property color hover: Qt.rgba(fg.r, fg.g, fg.b, 0.07)
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family
  readonly property int px: Style.font.body
  readonly property int fila: Math.round(px * 2)

  // Iconos Material Design (Nerd Font) de la barra.
  readonly property string icono: !nm.encendido ? "\u{F092E}"
    : !conectada ? "\u{F092B}"
    : conectada.senal > 75 ? "\u{F0928}" : conectada.senal > 50 ? "\u{F0925}" : conectada.senal > 25 ? "\u{F0922}" : "\u{F091F}"

  onOpenedChanged: {
    pidiendo = ""
    sel = 0
    if (opened) { nm.fase = ""; nm.recargar(); nm.buscar() }
  }

  function close() {
    pidiendo = ""
    root.controller.hide()
  }

  function elegir(r) {
    if (!r || r.activa || nm.ocupado) return
    if (r.guardada || !r.segura) { pidiendo = ""; nm.conectar(r.ssid, "") }
    else pidiendo = r.ssid
  }

  readonly property string mensaje: nm.fase === "conectando" ? strings.t("connecting").arg(nm.objetivo)
    : nm.fase === "conectado" ? strings.t("connectedTo").arg(nm.objetivo)
    : nm.fase === "error" ? (nm.detalle ? strings.t("failed").arg(nm.detalle.toLowerCase()) : strings.t("failedPlain"))
    : ""

  component Txt: Text {
    textFormat: Text.PlainText
    font.family: root.fontFamily
    font.pixelSize: root.px
    color: root.fg
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
  }
  component Btn: Txt {
    id: b
    signal pulsado()
    property bool activo: true
    color: !activo ? root.faint : zb.containsMouse ? root.fg : root.dim
    MouseArea {
      id: zb
      anchors.fill: parent
      anchors.margins: -Style.space(4)
      hoverEnabled: true
      enabled: b.activo
      cursorShape: Qt.PointingHandCursor
      onClicked: b.pulsado()
    }
  }
  // Punto de trama: octágono de dos rectángulos, sin suavizado, como el resto de ZERØ.
  component Dot: Item {
    property bool lleno: false
    property color tono: root.fg
    width: 6; height: 6
    Rectangle { x: lleno ? 0 : 2; y: lleno ? 1 : 2; width: lleno ? 6 : 2; height: lleno ? 4 : 2; color: lleno ? parent.tono : root.faint; antialiasing: false }
    Rectangle { visible: lleno; x: 1; y: 0; width: 4; height: 6; color: parent.tono; antialiasing: false }
  }
  component Raya: Rectangle { width: parent.width; height: 1; color: root.faint }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.icono
    tooltipText: !nm.encendido ? strings.t("radioOff") : (root.conectada ? root.conectada.ssid : strings.t("notConnected"))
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
      blocked: root.pidiendo !== ""

      onMoveRequested: function(dx, dy) {
        const n = nm.redes.length
        if (n && dy) root.sel = (root.sel + dy + n) % n
      }
      onActivateRequested: root.elegir(root.elegida)
      onDeleteRequested: if (root.elegida && root.elegida.guardada) nm.olvidar(root.elegida.ssid)
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }
      onTextKey: function(t) {
        if (t === "b" || t === "B") nm.buscar()
        else if (t === "d" || t === "D") nm.desconectar()
        else if (t === "w" || t === "W") nm.encender(!nm.encendido)
      }

      Column {
        id: col
        width: parent.width
        spacing: Style.space(6)

        // ── cabecera: título, red actual, interruptor y buscar ──
        Item {
          width: parent.width; height: root.fila
          Row {
            spacing: Style.space(10)
            anchors.verticalCenter: parent.verticalCenter
            Txt { text: strings.t("title"); font.bold: true; height: root.fila }
            Txt {
              height: root.fila
              text: !nm.encendido ? strings.t("radioOff") : root.conectada ? root.conectada.ssid : strings.t("notConnected")
              color: root.dim
              width: Math.min(implicitWidth, col.width - Style.space(200))
            }
          }
          Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.space(12)
            Btn { height: root.fila; text: "\u{F0450} " + strings.t("scan"); activo: nm.encendido; onPulsado: nm.buscar() }
            Btn {
              height: root.fila
              text: nm.encendido ? strings.t("on") : strings.t("off")
              color: nm.encendido ? root.good : root.dim
              onPulsado: nm.encender(!nm.encendido)
            }
          }
        }
        Raya {}

        Txt {
          visible: !nm.encendido || nm.redes.length === 0
          width: parent.width; height: root.fila
          horizontalAlignment: Text.AlignHCenter
          color: root.dim
          text: !nm.encendido ? strings.t("turnOnHint") : strings.t("searching")
        }

        // ── redes ──
        Column {
          width: parent.width
          Repeater {
            model: nm.encendido ? nm.redes : []
            delegate: Column {
              id: red
              required property var modelData
              required property int index
              width: col.width

              Item {
                width: parent.width; height: root.fila
                Rectangle {
                  anchors.fill: parent
                  anchors.leftMargin: -Style.space(6); anchors.rightMargin: -Style.space(6)
                  color: root.hover
                  visible: root.sel === red.index || zr.containsMouse
                }
                Row {
                  anchors.verticalCenter: parent.verticalCenter
                  spacing: 2
                  Repeater {
                    model: 4
                    Dot {
                      required property int index
                      lleno: red.modelData.senal > index * 25
                      tono: red.modelData.activa ? root.good : root.fg
                    }
                  }
                }
                Txt {
                  x: Style.space(40)
                  height: root.fila
                  width: parent.width - x - estado.implicitWidth - Style.space(10)
                  text: red.modelData.ssid
                  color: red.modelData.activa ? root.fg : Qt.darker(root.fg, 1.15)
                }
                Txt {
                  id: estado
                  anchors.right: parent.right
                  height: root.fila
                  text: nm.ocupado === red.modelData.ssid ? "…"
                    : red.modelData.activa ? strings.t("connected")
                    : (red.modelData.guardada ? strings.t("saved") + " " : "") + (red.modelData.segura ? "\u{F033E}" : "")
                  color: red.modelData.activa ? root.good : root.dim
                }
                MouseArea {
                  id: zr
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: red.modelData.activa ? Qt.ArrowCursor : Qt.PointingHandCursor
                  onEntered: root.sel = red.index
                  onClicked: root.elegir(red.modelData)
                }
              }

              // Clave, en la misma fila de la red que la pide.
              Item {
                id: hueco
                visible: root.pidiendo === red.modelData.ssid
                width: parent.width; height: visible ? root.fila + Style.space(8) : 0
                Txt { x: Style.space(40); height: parent.height; text: strings.t("password"); color: root.dim }
                Rectangle {
                  x: Style.space(110); y: Style.space(4)
                  width: parent.width - x; height: root.fila
                  color: "transparent"
                  border.width: 1
                  border.color: clave.activeFocus ? root.fg : root.faint
                  TextInput {
                    id: clave
                    anchors.fill: parent
                    anchors.leftMargin: Style.space(8); anchors.rightMargin: Style.space(8)
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: TextInput.Password
                    passwordCharacter: "*"
                    font.family: root.fontFamily
                    font.pixelSize: root.px
                    color: root.fg
                    selectionColor: root.faint
                    clip: true
                    Keys.onEscapePressed: function(ev) { text = ""; root.pidiendo = ""; keys.forceActiveFocus(); ev.accepted = true }
                    onAccepted: {
                      const s = red.modelData.ssid, c = text
                      text = ""
                      root.pidiendo = ""
                      keys.forceActiveFocus()
                      nm.conectar(s, c)
                    }
                  }
                }
                onVisibleChanged: if (visible) { clave.text = ""; clave.forceActiveFocus() }
              }
            }
          }
        }

        Txt {
          visible: root.mensaje !== ""
          width: parent.width; height: root.fila
          text: root.mensaje
          color: nm.fase === "error" ? root.bad : root.dim
        }
        Raya {}

        // ── acciones ──
        Item {
          width: parent.width; height: root.fila
          Row {
            spacing: Style.space(16)
            anchors.verticalCenter: parent.verticalCenter
            Btn { height: root.fila; text: strings.t("disconnect"); activo: nm.activa !== "" && !nm.ocupado; onPulsado: nm.desconectar() }
            Btn {
              height: root.fila
              text: strings.t("forget")
              activo: !!root.elegida && root.elegida.guardada && !nm.ocupado
              onPulsado: nm.olvidar(root.elegida.ssid)
            }
          }
          Btn {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: root.fila
            text: strings.t("more")
            onPulsado: { root.close(); Quickshell.execDetached(["xdg-terminal-exec", "nmtui"]) }
          }
        }
        Txt {
          width: parent.width
          text: strings.t("keys")
          color: root.faint
          font.pixelSize: Style.font.caption
          wrapMode: Text.WordWrap
          elide: Text.ElideNone
        }
      }
    }
  }
}
