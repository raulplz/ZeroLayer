// ZerØ shell · panel del wifi: redes cercanas con su señal en puntos, conectar (con clave
// si hace falta), desconectar, olvidar, apagar el wifi y buscar de nuevo.
//   ↑/↓ elegir · Enter conectar · B buscar · D desconectar · W wifi on/off · Esc cierra
import QtQuick

Panel {
    id: p
    columnas: 38
    titulo: "wifi"
    extra: !Red.encendido ? "apagado" : Red.ssidActiva || "sin conexión"

    property int sel: 0
    property string pidiendo: ""          // ssid de la red que espera la clave
    readonly property var elegida: Red.redes[sel] || null
    onPidiendoChanged: Red.quieta = !!pidiendo

    onVisibleChanged: {
        Red.vigilar = visible;
        pidiendo = "";
        sel = 0;
        if (visible) { Red.mensaje = ""; Red.recargar(); Red.buscar() }
    }
    onTeclas: ev => {
        const n = Red.redes.length;
        if (ev.key === Qt.Key_Down && n) sel = (sel + 1) % n;
        else if (ev.key === Qt.Key_Up && n) sel = (sel + n - 1) % n;
        else if ((ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) && elegida) elegir(elegida);
        else if (ev.key === Qt.Key_B) Red.buscar();
        else if (ev.key === Qt.Key_D) Red.desconectar();
        else if (ev.key === Qt.Key_W) Red.encender(!Red.encendido);
        else return;
        ev.accepted = true;
    }

    function elegir(r) {
        if (!r || r.activa || Red.ocupado) return;
        if (r.guardada || !r.segura) { pidiendo = ""; Red.conectar(r.ssid, "") }
        else pidiendo = r.ssid;
    }

    component Boton: T {
        id: b
        signal pulsado()
        property bool activo: true
        color: !activo ? Theme.borde : zb.containsMouse ? Theme.tinta : Theme.texto
        MouseArea { id: zb; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: b.activo; onClicked: b.pulsado() }
    }

    Column {
        width: parent.width
        Item { width: 1; height: Theme.linea / 2 }

        // ── interruptor y buscar ──
        Item {
            width: parent.width; height: Theme.linea
            Row {
                spacing: Theme.ch
                Boton {
                    text: Red.encendido ? "[on]" : "[off]"
                    color: Red.encendido ? Theme.ok : Theme.tenue
                    onPulsado: Red.encender(!Red.encendido)
                }
                T { text: Red.encendido ? "wifi encendido" : "wifi apagado"; color: Theme.tenue }
            }
            Boton {
                anchors.right: parent.right
                activo: Red.encendido
                text: Iconos.buscar + " buscar"
                onPulsado: Red.buscar()
            }
        }
        Item { width: 1; height: Theme.linea / 2 }
        Rectangle { width: parent.width; height: 1; color: Theme.borde }
        Item { width: 1; height: Theme.linea / 2 }

        T {
            visible: !Red.encendido || Red.redes.length === 0
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            color: Theme.tenue
            text: !Red.encendido ? "enciéndelo para ver redes" : "buscando redes…"
        }

        // ── redes ──
        Repeater {
            model: Red.encendido ? Red.redes : []
            delegate: Column {
                id: fila
                required property var modelData
                required property int index
                readonly property bool marcada: p.sel === index
                width: parent.width

                Item {
                    width: parent.width; height: Theme.linea
                    Rectangle {
                        anchors.fill: parent; anchors.leftMargin: -Theme.ch / 2; anchors.rightMargin: -Theme.ch / 2
                        color: Theme.superficie
                        visible: fila.marcada || zf.containsMouse
                    }
                    // Señal: cuatro puntos, como las barras del icono.
                    Row {
                        x: 0; y: Math.floor((Theme.linea - 6) / 2)
                        spacing: 2
                        Repeater {
                            model: 4
                            Punto {
                                required property int index
                                d: 6
                                nivel: fila.modelData.senal > index * 25 ? 2 : 0
                                color: fila.modelData.activa ? Theme.ok : Theme.tinta
                            }
                        }
                    }
                    T {
                        x: 3 * Theme.ch
                        width: parent.width - x - estado.width - Theme.ch
                        text: fila.modelData.ssid
                        color: fila.modelData.activa ? Theme.tinta : Theme.texto
                    }
                    T {
                        id: estado
                        anchors.right: parent.right
                        text: Red.ocupado === fila.modelData.ssid ? "…"
                            : fila.modelData.activa ? "conectada"
                            : (fila.modelData.guardada ? "guardada " : "") + (fila.modelData.segura ? Iconos.candado : " ")
                        color: fila.modelData.activa ? Theme.ok : Theme.tenue
                    }
                    MouseArea {
                        id: zf
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: fila.modelData.activa ? Qt.ArrowCursor : Qt.PointingHandCursor
                        onEntered: p.sel = fila.index
                        onClicked: p.elegir(fila.modelData)
                    }
                }

                // Clave, debajo de la red que la pide.
                Item {
                    visible: p.pidiendo === fila.modelData.ssid
                    width: parent.width; height: visible ? Theme.linea + 8 : 0
                    T { x: 3 * Theme.ch; y: 4; text: "clave"; color: Theme.tenue }
                    Rectangle {
                        x: 9 * Theme.ch; y: 0
                        width: parent.width - x; height: Theme.linea + 8
                        color: Theme.fondo
                        border.width: 1; border.color: clave.activeFocus ? Theme.tinta : Theme.borde
                    }
                    TextInput {
                        id: clave
                        x: 9 * Theme.ch + Theme.ch / 2; y: 4
                        width: parent.width - x - Theme.ch / 2; height: Theme.linea
                        visible: parent.visible
                        onVisibleChanged: if (visible) { text = ""; forceActiveFocus() }
                        echoMode: TextInput.Password
                        passwordCharacter: "*"
                        font.family: Theme.mono
                        font.pixelSize: Theme.px
                        font.hintingPreference: Font.PreferFullHinting
                        renderType: Text.NativeRendering
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.tinta
                        selectionColor: Theme.acento2
                        clip: true
                        Keys.onEscapePressed: ev => { text = ""; p.pidiendo = ""; p.enfocar(); ev.accepted = true }
                        onAccepted: { const s = fila.modelData.ssid, c = text; text = ""; p.pidiendo = ""; p.enfocar(); Red.conectar(s, c) }
                    }
                }
            }
        }

        Item { width: 1; height: Theme.linea / 2 }
        T {
            width: parent.width
            visible: !!Red.mensaje
            text: Red.mensaje
            color: Red.error ? Theme.peligro : Theme.tenue
        }
        Item { width: 1; height: Red.mensaje ? Theme.linea / 2 : 0 }
        Rectangle { width: parent.width; height: 1; color: Theme.borde }
        Item { width: 1; height: Theme.linea / 2 }

        // ── acciones ──
        Item {
            width: parent.width; height: Theme.linea
            Row {
                spacing: 2 * Theme.ch
                Boton { text: "desconectar"; activo: !!Red.activa && !Red.ocupado; onPulsado: Red.desconectar() }
                Boton {
                    text: "olvidar"
                    activo: !!p.elegida && p.elegida.guardada && !Red.ocupado
                    onPulsado: Red.olvidar(p.elegida.ssid)
                }
            }
            Boton {
                anchors.right: parent.right
                text: "más ajustes"
                onPulsado: { p.visible = false; Sys.sh("exec xdg-terminal-exec nmtui") }
            }
        }
        Item { width: 1; height: Theme.linea / 2 }
    }
}
