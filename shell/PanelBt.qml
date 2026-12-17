// ZerØ shell · panel del Bluetooth: tus dispositivos (los conectados primero) con su batería
// en puntos, conectar, desconectar, olvidar, buscar nuevos y emparejarlos, y apagarlo.
// Usa BlueZ por Quickshell.Bluetooth; encender y apagar va por `omarchy bluetooth power`,
// que lo recuerda al reiniciar.
//   ↑/↓ elegir · Enter conectar o desconectar · B buscar · E encender/apagar · Esc cierra
import QtQuick
import Quickshell.Bluetooth

Panel {
    id: p
    columnas: 38
    titulo: "bluetooth"
    readonly property var ad: Bluetooth.defaultAdapter
    readonly property bool encendido: !!ad && ad.enabled
    // Conectados, luego emparejados, luego (buscando) los nuevos que tienen nombre.
    readonly property var lista: {
        if (!ad || !ad.enabled) return [];
        const v = ad.devices.values.filter(d => d.connected || d.paired || (ad.discovering && d.name && d.name !== d.address));
        const peso = d => d.connected ? 0 : d.paired ? 1 : 2;
        return v.sort((a, b) => peso(a) - peso(b) || String(a.name).localeCompare(String(b.name))).slice(0, 12);
    }
    readonly property int conectados: lista.filter(d => d.connected).length
    extra: !ad ? "sin adaptador" : !encendido ? "apagado" : conectados === 0 ? "ninguno conectado" : conectados === 1 ? "1 conectado" : conectados + " conectados"

    property int sel: 0
    property string mensaje: ""
    readonly property var elegido: lista[sel] || null

    onVisibleChanged: {
        sel = 0;
        mensaje = "";
        if (!visible && ad && ad.discovering) ad.discovering = false;
    }
    onTeclas: ev => {
        const n = lista.length;
        if (ev.key === Qt.Key_Down && n) sel = (sel + 1) % n;
        else if (ev.key === Qt.Key_Up && n) sel = (sel + n - 1) % n;
        else if ((ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) && elegido) usar(elegido);
        else if (ev.key === Qt.Key_B) buscar();
        else if (ev.key === Qt.Key_E) encender(!encendido);
        else return;
        ev.accepted = true;
    }

    function encender(si) {
        mensaje = si ? "encendiendo…" : "apagando…";
        Sys.sh('omarchy bluetooth power "$1" >/dev/null 2>&1 || bluetoothctl power "$1"', [si ? "on" : "off"]);
    }
    function buscar() {
        if (!encendido) return;
        ad.discovering = !ad.discovering;
        mensaje = ad.discovering ? "buscando dispositivos cerca…" : "";
    }
    function usar(d) {
        if (!d || d.state === BluetoothDeviceState.Connecting || d.state === BluetoothDeviceState.Disconnecting || d.pairing) return;
        if (d.connected) { d.disconnect(); mensaje = "" }
        else if (d.paired) { d.connect(); mensaje = "conectando con " + d.name + "…" }
        else { d.trusted = true; d.pair(); mensaje = "emparejando con " + d.name + "… (mira si te pide confirmar)" }
    }
    function estado(d) {
        if (d.pairing) return "emparejando…";
        if (d.state === BluetoothDeviceState.Connecting) return "conectando…";
        if (d.state === BluetoothDeviceState.Disconnecting) return "…";
        if (d.connected) return "conectado";
        return d.paired ? "" : "nuevo";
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
                    text: p.encendido ? "[on]" : "[off]"
                    color: p.encendido ? Theme.ok : Theme.tenue
                    activo: !!p.ad
                    onPulsado: p.encender(!p.encendido)
                }
                T { text: !p.ad ? "no hay adaptador" : p.encendido ? "bluetooth encendido" : "bluetooth apagado"; color: Theme.tenue }
            }
            Boton {
                anchors.right: parent.right
                activo: p.encendido
                text: Iconos.buscar + (p.ad && p.ad.discovering ? " parar" : " buscar")
                onPulsado: p.buscar()
            }
        }
        Item { width: 1; height: Theme.linea / 2 }
        Rectangle { width: parent.width; height: 1; color: Theme.borde }
        Item { width: 1; height: Theme.linea / 2 }

        T {
            visible: p.lista.length === 0
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            color: Theme.tenue
            text: !p.encendido ? "enciéndelo para ver tus dispositivos"
                : p.ad.discovering ? "buscando…" : "sin dispositivos · pulsa buscar"
        }

        // ── dispositivos ──
        Repeater {
            model: p.lista
            delegate: Item {
                id: fila
                required property var modelData
                required property int index
                readonly property var d: modelData
                readonly property bool marcada: p.sel === index
                readonly property bool conBateria: d.connected && d.batteryAvailable
                width: parent.width; height: Theme.linea

                Rectangle {
                    anchors.fill: parent; anchors.leftMargin: -Theme.ch / 2; anchors.rightMargin: -Theme.ch / 2
                    color: Theme.superficie
                    visible: fila.marcada || zf.containsMouse
                }
                T { text: Iconos.dispositivo(fila.d.icon); color: fila.d.connected ? Theme.ok : Theme.tenue }
                T {
                    x: 3 * Theme.ch
                    width: parent.width - x - der.width - Theme.ch
                    text: String(fila.d.name || fila.d.deviceName || fila.d.address).slice(0, 40)
                    color: fila.d.connected ? Theme.tinta : Theme.texto
                }
                Row {
                    id: der
                    anchors.right: parent.right
                    spacing: Theme.ch
                    // Batería: cinco puntos y el porcentaje.
                    Row {
                        visible: fila.conBateria
                        y: Math.floor((Theme.linea - 6) / 2)
                        spacing: 2
                        Repeater {
                            model: 5
                            Punto {
                                required property int index
                                d: 6
                                nivel: fila.d.battery * 5 > index + 0.5 ? 2 : 0
                                color: fila.d.battery <= 0.15 ? Theme.peligro : Theme.tinta
                            }
                        }
                    }
                    T {
                        visible: fila.conBateria
                        text: Math.round(fila.d.battery * 100) + "%"
                        color: fila.d.battery <= 0.15 ? Theme.peligro : Theme.texto
                    }
                    T {
                        visible: !fila.conBateria
                        text: p.estado(fila.d)
                        color: fila.d.connected ? Theme.ok : Theme.tenue
                    }
                }
                MouseArea {
                    id: zf
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: p.sel = fila.index
                    onClicked: p.usar(fila.d)
                }
            }
        }

        Item { width: 1; height: Theme.linea / 2 }
        T {
            width: parent.width
            visible: !!p.mensaje
            text: p.mensaje
            color: Theme.tenue
        }
        Item { width: 1; height: p.mensaje ? Theme.linea / 2 : 0 }
        Rectangle { width: parent.width; height: 1; color: Theme.borde }
        Item { width: 1; height: Theme.linea / 2 }

        // ── acciones ──
        Item {
            width: parent.width; height: Theme.linea
            Row {
                spacing: 2 * Theme.ch
                Boton {
                    text: p.elegido && p.elegido.connected ? "desconectar" : "conectar"
                    activo: !!p.elegido
                    onPulsado: p.usar(p.elegido)
                }
                Boton {
                    text: "olvidar"
                    activo: !!p.elegido && p.elegido.paired
                    onPulsado: { const d = p.elegido; p.sel = 0; d.forget() }
                }
            }
            Boton {
                anchors.right: parent.right
                text: "más ajustes"
                onPulsado: { p.visible = false; Sys.sh("exec xdg-terminal-exec bluetoothctl") }
            }
        }
        Item { width: 1; height: Theme.linea / 2 }
    }
}
