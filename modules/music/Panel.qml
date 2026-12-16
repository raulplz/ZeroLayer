import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// zerolayer.music · lo que suena, en estilo ZERØ Dot, para el shell de Omarchy: portada pixelada
// (en color), controles, progreso, letra sincronizada (LRCLIB) y ecualizador de 10 bandas en puntos.
//   Espacio/Enter pausa · ←/→ (h/l) ±5 s · n/p siguiente/anterior · t letra · e ecualizador · Esc cierra
// Ajustes (omarchy bar set zerolayer.music <clave> <valor>):
//   lyrics false              no pide letras a lrclib.net (por defecto sí, solo con el panel abierto)
//   radio "<lista>"           botón de radio: esa lista de cliamp, aleatoria y sin fin
//   instrumentalArtists "A,B" artistas sin letra (no se pregunta); por defecto C418
//   title false               solo el icono en la barra · maxChars 28
// Atajo: omarchy-shell zerolayer.music toggle
Panel {
  id: root
  moduleName: "zerolayer.music"
  ipcTarget: "zerolayer.music"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  function ajuste(nombre, defecto) {
    const v = setting(nombre, defecto)
    if (typeof defecto === "boolean") return !(v === false || v === "false" || v === 0 || v === "0")
    if (typeof defecto === "number") { const n = Number(v); return isFinite(n) ? n : defecto }
    return String(v === undefined || v === null ? defecto : v)
  }

  Player {
    id: m
    activo: root.opened
    dir: decodeURIComponent(String(Qt.resolvedUrl(".")).replace(/^file:\/\//, "").replace(/\/$/, ""))
    letraActiva: root.ajuste("lyrics", true)
    listaRadio: root.ajuste("radio", "").slice(0, 120)
    instrumentales: root.ajuste("instrumentalArtists", "C418").split(",").map(s => s.trim()).filter(s => s).slice(0, 20)
  }

  property string vista: "letra"   // letra | eq
  onOpenedChanged: if (!opened && vista === "eq" && !m.hayEq) vista = "letra"

  // Colores y letra del tema de Omarchy.
  readonly property color fg: Commons.Color.popups.text
  readonly property color dim: Qt.darker(fg, 1.7)
  readonly property color faint: Qt.darker(fg, 3.4)
  readonly property color good: Commons.Color.accent
  readonly property color surface: Qt.rgba(fg.r, fg.g, fg.b, 0.05)
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family
  readonly property int px: Style.font.body
  readonly property int fila: Math.round(px * 2)
  readonly property real ch: medida.advanceWidth
  TextMetrics { id: medida; font.family: root.fontFamily; font.pixelSize: root.px; text: "0" }

  readonly property string iconoPlay: "\u{F040A}"
  readonly property string iconoPausa: "\u{F03E4}"
  readonly property string iconoMusica: "\u{F075A}"
  readonly property string iconoPeli: "\u{F0381}"

  // En la barra: icono y, si cabe, el título recortado.
  readonly property int maxChars: Math.max(4, Math.min(80, ajuste("maxChars", 28)))
  readonly property string corto: m.titulo.length > maxChars ? m.titulo.slice(0, maxChars - 1) + "…" : m.titulo
  readonly property string etiqueta: (m.sonando ? (m.video ? iconoPeli : iconoMusica) : m.hay ? iconoPausa : iconoMusica)
    + (ajuste("title", true) && m.hay ? "  " + corto : "")

  function presetNombre(n) {
    const t = strings.t("preset." + n)
    return t === "preset." + n ? n.toLowerCase() : t
  }

  component Txt: Text {
    textFormat: Text.PlainText
    font.family: root.fontFamily
    font.pixelSize: root.px
    color: root.fg
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
    height: root.fila
  }
  component Btn: Txt {
    id: b
    signal pulsado()
    property bool activo: true
    readonly property bool encima: zb.containsMouse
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
  // Punto de trama sin suavizado: nivel 0 apagado (2 px), 1 medio, 2 lleno.
  component Dot: Item {
    id: dot
    property int d: 6
    property int nivel: 0
    property color tono: root.fg
    width: d; height: d
    readonly property int s: nivel >= 2 ? d : nivel === 1 ? Math.max(2, d - 2 * Math.max(1, Math.floor(d / 4))) : 2
    readonly property int o: Math.floor((d - s) / 2)
    readonly property int c: s >= 8 ? 2 : s >= 5 ? 1 : 0
    readonly property color color: nivel > 0 ? tono : root.faint
    Rectangle { x: dot.o; y: dot.o + dot.c; width: dot.s; height: dot.s - 2 * dot.c; color: dot.color; antialiasing: false }
    Rectangle { x: dot.o + dot.c; y: dot.o; width: dot.s - 2 * dot.c; height: dot.s; color: dot.color; antialiasing: false }
  }
  component Raya: Rectangle { width: parent.width; height: 1; color: root.faint }
  component Hueco: Item { width: 1; height: root.fila / 2 }
  component Pestana: Item {
    id: pe
    property bool activa: false
    property string texto
    signal elegida()
    width: et.implicitWidth; height: root.fila
    Txt { id: et; text: pe.texto; color: pe.activa ? root.fg : zp.containsMouse ? Qt.darker(root.fg, 1.2) : root.dim }
    Rectangle { visible: pe.activa; y: root.fila - 2; width: parent.width; height: 2; color: root.fg; antialiasing: false }
    MouseArea { id: zp; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pe.elegida() }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.etiqueta
    dimmed: !m.hay
    tooltipText: m.hay ? (m.artista ? m.titulo + " · " + m.artista : m.titulo) : strings.t("nothing")
    onPressed: function(b) {
      if (b === Qt.MiddleButton) m.alternar()
      else root.toggle()
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(400))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight)

    content: PanelKeyCatcher {
      id: keys
      implicitHeight: col.implicitHeight
      anchors.fill: parent

      onMoveRequested: function(dx, dy) { if (dx) m.ir(m.posicion + 5 * dx) }
      onActivateRequested: m.alternar()
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }
      onTextKey: function(t) {
        t = t.toLowerCase()
        if (t === "n") m.siguiente()
        else if (t === "p") m.anterior()
        else if (t === "t") root.vista = "letra"
        else if (t === "e" && m.hayEq) root.vista = "eq"
      }

      Column {
        id: col
        width: parent.width

        // ── cabecera ──
        Item {
          width: parent.width; height: root.fila
          Txt {
            font.bold: true
            text: !m.hay ? strings.t("title") : !m.sonando ? strings.t("paused") : m.video ? strings.t("watching") : strings.t("playing")
          }
          Txt {
            anchors.right: parent.right
            width: Math.min(implicitWidth, parent.width / 2)
            horizontalAlignment: Text.AlignRight
            text: m.fuente.toLowerCase()
            color: root.dim
          }
        }
        Raya {}
        Hueco {}

        // ── portada y datos ──
        Item {
          width: parent.width
          height: 5 * root.fila
          Rectangle {
            id: marco
            width: 5 * root.fila; height: width
            color: root.surface
            border.width: 1; border.color: root.faint
            antialiasing: false
            Txt {
              anchors.centerIn: parent
              visible: portada.status !== Image.Ready
              font.pixelSize: Style.font.display
              height: implicitHeight
              text: m.video ? root.iconoPeli : root.iconoMusica
              color: root.faint
            }
            // La portada a 35 × 35 y ampliada sin suavizar: píxeles grandes, como el resto.
            Image {
              id: portada
              anchors.fill: parent; anchors.margins: 1
              source: m.portada
              sourceSize: Qt.size(35, 35)
              fillMode: Image.PreserveAspectCrop
              smooth: false; mipmap: false
              asynchronous: true
              cache: false
            }
          }
          Column {
            x: marco.width + 2 * root.ch
            width: parent.width - x
            Txt { width: parent.width; text: m.hay ? m.titulo : strings.t("nothing"); font.bold: m.hay }
            Txt { width: parent.width; text: m.artista; color: Qt.darker(root.fg, 1.15) }
            Txt { width: parent.width; text: m.album; color: root.dim }
            Item { width: 1; height: root.fila }
            Row {
              spacing: 3 * root.ch
              Btn { text: "\u{F04AE}"; activo: !!m.jugador && m.jugador.canGoPrevious; onPulsado: m.anterior() }
              Btn { text: m.sonando ? root.iconoPausa : root.iconoPlay; color: root.fg; activo: !!m.jugador; onPulsado: m.alternar() }
              Btn { text: "\u{F04AD}"; activo: !!m.jugador && m.jugador.canGoNext; onPulsado: m.siguiente() }
              Btn {
                visible: m.listaRadio !== ""
                text: root.iconoMusica + " " + strings.t("radio")
                color: m.esRadio ? root.good : root.dim
                onPulsado: m.radio()
              }
            }
          }
        }

        // ── progreso ──
        Hueco {}
        Item {
          width: parent.width
          height: root.fila
          visible: m.duracion > 0
          Txt { id: tIni; text: m.tiempo(m.posicion) }
          Txt { id: tFin; x: parent.width - width; text: m.tiempo(m.duracion); color: root.dim }
          Item {
            id: pista
            x: tIni.width + root.ch
            width: tFin.x - x - root.ch
            height: root.fila
            readonly property real f: m.duracion > 0 ? Math.min(1, m.posicion / m.duracion) : 0
            Rectangle { y: root.fila / 2 - 1; width: parent.width; height: 2; color: root.faint; antialiasing: false }
            Rectangle { y: root.fila / 2 - 1; width: Math.round(parent.width * pista.f); height: 2; color: root.fg; antialiasing: false }
            Dot { d: 10; nivel: 2; x: Math.round(parent.width * pista.f) - 5; y: root.fila / 2 - 5 }
            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: function(ev) { m.ir(ev.x / width * m.duracion) }
            }
          }
        }

        // ── pestañas ──
        Hueco {}
        Row {
          spacing: 3 * root.ch
          Pestana { texto: "\u{F0F8D} " + strings.t("lyrics"); activa: root.vista === "letra"; onElegida: root.vista = "letra" }
          Pestana { visible: m.hayEq; texto: "\u{F00EC} " + strings.t("equalizer"); activa: root.vista === "eq"; onElegida: root.vista = "eq" }
        }
        Raya {}
        Hueco {}

        // ── letra ──
        Item {
          visible: root.vista === "letra"
          width: parent.width
          height: 9 * root.fila
          Txt {
            anchors.centerIn: parent
            visible: m.lineas.length === 0
            color: root.dim
            text: !m.hay ? "" : m.estadoLetra === "buscando" ? strings.t("lyricsSearching")
              : m.estadoLetra === "instrumental" ? strings.t("instrumental")
              : m.estadoLetra === "apagada" ? strings.t("lyricsOff") : strings.t("noLyrics")
          }
          ListView {
            id: letra
            anchors.fill: parent
            clip: true
            model: m.lineas
            interactive: !m.sincronizada
            currentIndex: m.actual
            highlightRangeMode: m.sincronizada ? ListView.StrictlyEnforceRange : ListView.NoHighlightRange
            preferredHighlightBegin: 4 * root.fila
            preferredHighlightEnd: 5 * root.fila
            highlightMoveDuration: Style.duration(220)
            boundsBehavior: Flickable.StopAtBounds
            delegate: Txt {
              required property var modelData
              required property int index
              width: letra.width
              horizontalAlignment: m.sincronizada ? Text.AlignHCenter : Text.AlignLeft
              text: modelData.texto || (m.sincronizada ? "·" : "")
              color: !m.sincronizada ? Qt.darker(root.fg, 1.1)
                : index === m.actual ? root.fg
                : Math.abs(index - m.actual) <= 1 ? root.dim : root.faint
              font.bold: m.sincronizada && index === m.actual
            }
            onCountChanged: positionViewAtBeginning()
          }
        }

        // ── ecualizador ──
        Column {
          visible: root.vista === "eq" && m.hayEq
          width: parent.width
          Row {
            id: bandas
            anchors.horizontalCenter: parent.horizontalCenter
            readonly property int colAncho: Math.floor(col.width / 10)
            readonly property int paso: 3        // dB por punto
            readonly property int d: 10
            readonly property int sep: 6
            Repeater {
              model: 10
              delegate: Column {
                id: banda
                required property int index
                readonly property real db: m.eq.ganancias[index] || 0
                width: bandas.colAncho
                Txt {
                  width: parent.width; horizontalAlignment: Text.AlignHCenter
                  text: (banda.db > 0 ? "+" : "") + Math.round(banda.db)
                  color: Math.abs(banda.db) >= 0.5 ? root.fg : root.dim
                }
                // 9 puntos: +12 arriba, 0 en medio, -12 abajo; se llenan desde el medio.
                Item {
                  id: columna
                  width: parent.width
                  height: 9 * (bandas.d + bandas.sep)
                  Repeater {
                    model: 9
                    delegate: Dot {
                      required property int index
                      readonly property int nivelDb: (4 - index) * bandas.paso
                      d: bandas.d
                      x: Math.round((columna.width - d) / 2)
                      y: index * (bandas.d + bandas.sep) + bandas.sep / 2
                      nivel: nivelDb === 0 ? 1
                        : (nivelDb > 0 && banda.db >= nivelDb - bandas.paso / 2) || (nivelDb < 0 && banda.db <= nivelDb + bandas.paso / 2) ? 2 : 0
                      tono: m.eq.activo ? root.fg : root.dim
                    }
                  }
                  MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    function valor(y) { return Math.round((4 - Math.floor(y / (bandas.d + bandas.sep))) * bandas.paso) }
                    onPressed: function(ev) { m.eqBanda(banda.index, valor(ev.y)) }
                    onPositionChanged: function(ev) { if (pressed && valor(ev.y) !== Math.round(banda.db)) m.eqBanda(banda.index, valor(ev.y)) }
                    onWheel: function(w) { m.eqBanda(banda.index, Math.round(banda.db) + (w.angleDelta.y > 0 ? 1 : -1)) }
                  }
                }
                Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: m.eqFrecs[banda.index]; color: root.dim }
              }
            }
          }
          Hueco {}
          Flow {
            width: parent.width
            spacing: root.ch
            Repeater {
              model: m.eqIntegrados.concat(m.eqPresets)
              delegate: Btn {
                required property string modelData
                readonly property bool elegido: m.eq.preset === modelData
                text: (elegido ? "[" : " ") + root.presetNombre(modelData) + (elegido ? "]" : " ")
                color: elegido || encima ? root.fg : root.dim
                onPulsado: m.eqPreset(modelData)
              }
            }
            Btn {
              text: m.eq.activo ? "[" + strings.t("on") + "]" : "[" + strings.t("off") + "]"
              color: m.eq.activo ? root.good : root.dim
              onPulsado: m.eqAlternar()
            }
          }
        }

        Hueco {}
        Raya {}
        Txt {
          width: parent.width
          text: m.hayEq ? strings.t("keys") : strings.t("keysNoEq")
          color: root.faint
          font.pixelSize: Style.font.caption
        }
      }
    }
  }
}
