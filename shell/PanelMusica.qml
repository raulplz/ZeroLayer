// ZerØ shell · panel de lo que suena: portada pixelada (en color), controles, progreso,
// letra sincronizada y ecualizador de 10 bandas.
//   Espacio pausa · ←/→ ±5 s · N/P siguiente/anterior · L letra · E ecualizador · Esc cierra
import QtQuick

Panel {
    id: p
    columnas: 44
    titulo: !Musica.sonando ? "en pausa" : Musica.video ? "viendo" : "sonando"
    extra: Musica.fuente.toLowerCase()

    property string vista: "letra"   // letra | eq
    onVisibleChanged: if (visible) { Musica.sincronizar(); Musica.eqRecargar() }
    onTeclas: ev => {
        if (ev.key === Qt.Key_Space) Musica.alternar();
        else if (ev.key === Qt.Key_Right) Musica.ir(Musica.posicion + 5);
        else if (ev.key === Qt.Key_Left) Musica.ir(Math.max(0, Musica.posicion - 5));
        else if (ev.key === Qt.Key_N) Musica.siguiente();
        else if (ev.key === Qt.Key_P) Musica.anterior();
        else if (ev.key === Qt.Key_L) vista = "letra";
        else if (ev.key === Qt.Key_E) vista = "eq";
        else return;
        ev.accepted = true;
    }

    component Boton: T {
        id: b
        signal pulsado()
        property bool activo: true
        color: !activo ? Theme.borde : zb.containsMouse ? Theme.tinta : Theme.texto
        MouseArea { id: zb; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.pulsado() }
    }
    component Pestana: Item {
        id: pe
        property bool activa: false
        signal elegida()
        property string icono
        property string nombre
        width: fila.implicitWidth; height: Theme.linea
        Row { id: fila; spacing: Theme.ch / 2
            T { text: pe.icono; color: pe.activa ? Theme.tinta : Theme.tenue }
            T { text: pe.nombre; color: pe.activa ? Theme.tinta : zp.containsMouse ? Theme.texto : Theme.tenue }
        }
        Rectangle { visible: pe.activa; y: Theme.linea - 2; width: parent.width; height: 2; color: Theme.tinta }
        MouseArea { id: zp; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pe.elegida() }
    }

    Column {
        width: parent.width
        Item { width: 1; height: Theme.linea / 2 }

        // ── portada y datos ──
        Item {
            width: parent.width
            height: 5 * Theme.linea
            Rectangle {
                id: marco
                width: 5 * Theme.linea; height: width
                color: Theme.superficie
                border.width: 1; border.color: Theme.borde
                T {
                    anchors.centerIn: parent
                    visible: portada.status !== Image.Ready
                    font.pixelSize: Theme.pxGrande
                    text: Musica.video ? Iconos.peli : Iconos.musica
                    color: Theme.borde
                }
                // La portada a 35 × 35 y ampliada ×4 sin suavizar: píxeles grandes, como el resto.
                Image {
                    id: portada
                    anchors.fill: parent; anchors.margins: 1
                    source: Musica.portada
                    sourceSize: Qt.size(35, 35)
                    fillMode: Image.PreserveAspectCrop
                    smooth: false; mipmap: false
                    asynchronous: true
                }
            }
            Column {
                x: marco.width + 2 * Theme.ch
                width: parent.width - x
                T { width: parent.width; text: Musica.hay ? Musica.titulo : "nada sonando"; color: Theme.tinta }
                T { width: parent.width; text: Musica.artista }
                T { width: parent.width; text: Musica.album; color: Theme.tenue }
                Item { width: 1; height: Theme.linea }
                Row {
                    spacing: 3 * Theme.ch
                    Boton { text: Iconos.anterior; activo: !!Musica.jugador && Musica.jugador.canGoPrevious; onPulsado: Musica.anterior() }
                    Boton { text: Musica.sonando ? Iconos.pausa : Iconos.play; color: Theme.tinta; onPulsado: Musica.alternar() }
                    Boton { text: Iconos.siguiente; activo: !!Musica.jugador && Musica.jugador.canGoNext; onPulsado: Musica.siguiente() }
                    Boton {
                        text: Iconos.musica + " radio C418"
                        color: Musica.esRadio ? Theme.tinta : Theme.tenue
                        onPulsado: Musica.radio()
                    }
                }
            }
        }

        // ── progreso ──
        Item { width: 1; height: Theme.linea / 2 }
        Item {
            width: parent.width
            height: Theme.linea
            visible: Musica.duracion > 0
            T { id: tIni; text: Musica.tiempo(Musica.posicion); color: Theme.texto }
            T { id: tFin; x: parent.width - width; text: Musica.tiempo(Musica.duracion); color: Theme.tenue }
            Item {
                id: pista
                x: tIni.width + Theme.ch
                width: tFin.x - x - Theme.ch
                height: Theme.linea
                readonly property real f: Musica.duracion > 0 ? Math.min(1, Musica.posicion / Musica.duracion) : 0
                Rectangle { y: Theme.linea / 2 - 1; width: parent.width; height: 2; color: Theme.borde }
                Rectangle { y: Theme.linea / 2 - 1; width: Math.round(parent.width * pista.f); height: 2; color: Theme.tinta }
                Punto { d: 10; nivel: 2; x: Math.round(parent.width * pista.f) - 5; y: Theme.linea / 2 - 5 }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: m => Musica.ir(m.x / width * Musica.duracion)
                }
            }
        }

        // ── pestañas ──
        Item { width: 1; height: Theme.linea / 2 }
        Row {
            spacing: 2 * Theme.ch
            Pestana { activa: p.vista === "letra"; onElegida: p.vista = "letra"; icono: Iconos.letra; nombre: "letra" }
            Pestana { activa: p.vista === "eq"; onElegida: p.vista = "eq"; icono: Iconos.eq; nombre: "ecualizador" }
        }
        Rectangle { width: parent.width; height: 1; color: Theme.borde }
        Item { width: 1; height: Theme.linea / 2 }

        // ── letra ──
        Item {
            visible: p.vista === "letra"
            width: parent.width
            height: 9 * Theme.linea
            T {
                anchors.centerIn: parent
                visible: Musica.lineas.length === 0
                color: Theme.tenue
                text: !Musica.hay ? "" : Musica.estadoLetra === "buscando" ? "buscando la letra…"
                    : Musica.estadoLetra === "instrumental" ? "instrumental" : "sin letra para esta canción"
            }
            ListView {
                id: letra
                anchors.fill: parent
                clip: true
                model: Musica.lineas
                interactive: !Musica.sincronizada
                currentIndex: Musica.actual
                highlightRangeMode: Musica.sincronizada ? ListView.StrictlyEnforceRange : ListView.NoHighlightRange
                preferredHighlightBegin: 4 * Theme.linea
                preferredHighlightEnd: 5 * Theme.linea
                highlightMoveDuration: 220
                boundsBehavior: Flickable.StopAtBounds
                delegate: T {
                    required property var modelData
                    required property int index
                    width: letra.width
                    height: Theme.linea
                    horizontalAlignment: Musica.sincronizada ? Text.AlignHCenter : Text.AlignLeft
                    text: modelData.texto || (Musica.sincronizada ? "·" : "")
                    color: !Musica.sincronizada ? Theme.texto
                        : index === Musica.actual ? Theme.tinta
                        : Math.abs(index - Musica.actual) <= 1 ? Theme.acento2 : Theme.tenue
                }
                onCountChanged: positionViewAtBeginning()
            }
        }

        // ── ecualizador ──
        Column {
            visible: p.vista === "eq"
            width: parent.width
            Row {
                id: bandas
                anchors.horizontalCenter: parent.horizontalCenter
                readonly property int col: 4 * Theme.ch
                readonly property int paso: 3        // dB por punto
                readonly property int d: 10
                readonly property int sep: 6
                Repeater {
                    model: 10
                    delegate: Column {
                        id: banda
                        required property int index
                        readonly property real db: Musica.eq.ganancias[index] || 0
                        width: bandas.col
                        T {
                            width: parent.width; horizontalAlignment: Text.AlignHCenter
                            text: (banda.db > 0 ? "+" : "") + Math.round(banda.db)
                            color: Math.abs(banda.db) >= 0.5 ? Theme.texto : Theme.tenue
                        }
                        // 9 puntos: +12 arriba, 0 en medio, -12 abajo; se llenan desde el medio.
                        Item {
                            id: columna
                            width: parent.width
                            height: 9 * (bandas.d + bandas.sep)
                            Repeater {
                                model: 9
                                delegate: Punto {
                                    required property int index
                                    readonly property int nivelDb: (4 - index) * bandas.paso
                                    d: bandas.d
                                    x: (columna.width - d) / 2
                                    y: index * (bandas.d + bandas.sep) + bandas.sep / 2
                                    nivel: nivelDb === 0 ? 1
                                        : (nivelDb > 0 && banda.db >= nivelDb - bandas.paso / 2) || (nivelDb < 0 && banda.db <= nivelDb + bandas.paso / 2) ? 2 : 0
                                    color: Musica.eq.activo ? Theme.tinta : Theme.tenue
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                function valor(y) { return Math.round((4 - Math.floor(y / (bandas.d + bandas.sep))) * bandas.paso) }
                                onPressed: m => Musica.eqBanda(banda.index, valor(m.y))
                                onPositionChanged: m => { if (pressed && valor(m.y) !== Math.round(banda.db)) Musica.eqBanda(banda.index, valor(m.y)) }
                                onWheel: w => Musica.eqBanda(banda.index, Math.round(banda.db) + (w.angleDelta.y > 0 ? 1 : -1))
                            }
                        }
                        T { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Musica.eqFrecs[banda.index]; color: Theme.tenue }
                    }
                }
            }
            Item { width: 1; height: Theme.linea / 2 }
            Flow {
                width: parent.width
                spacing: Theme.ch
                Repeater {
                    model: Musica.eqIntegrados.concat(Musica.eqPresets)
                    delegate: Boton {
                        required property string modelData
                        text: (Musica.eq.preset === modelData ? "[" : " ") + modelData.toLowerCase() + (Musica.eq.preset === modelData ? "]" : " ")
                        color: Musica.eq.preset === modelData ? Theme.tinta : Theme.texto
                        onPulsado: Musica.eqPreset(modelData)
                    }
                }
                Boton {
                    text: Musica.eq.activo ? " on " : " off"
                    color: Musica.eq.activo ? Theme.ok : Theme.tenue
                    onPulsado: Musica.eqAlternar()
                }
            }
        }
        Item { width: 1; height: Theme.linea / 2 }
    }
}
