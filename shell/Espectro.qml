// Espectro de audio en trama de puntos: columnas de 8 puntos que se encienden desde abajo,
// en una rejilla de un carácter (14 px). Usa cava en modo raw (sin cava, no se muestra).
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root
    property int columnas: 64
    property int filas: 8
    property int paso: Theme.ch
    property bool activo: true
    property var niveles: []
    implicitWidth: columnas * paso
    implicitHeight: filas * paso
    width: implicitWidth
    height: implicitHeight
    visible: hayCava

    property bool hayCava: false
    Process {
        command: ["sh", "-c", "command -v cava"]
        running: true
        onExited: code => root.hayCava = code === 0
    }

    // cava se arranca y se para a mano: si el proceso se cierra solo (el audio aún no está
    // listo, PipeWire se reinicia…), Quickshell suelta un «running» ligado y no vuelve.
    readonly property bool debe: hayCava && activo && columnas > 0
    onDebeChanged: { cava.running = debe; if (!debe) niveles = [] }
    Timer {
        id: reintento
        interval: 3000
        onTriggered: if (root.debe && !cava.running) cava.running = true
    }
    Process {
        id: cava
        onExited: if (root.debe) reintento.restart()
        command: ["sh", "-c",
            'f=$(mktemp -t zerolayer-cava.XXXXXX); trap "rm -f $f" EXIT; ' +
            'printf "[general]\\nbars = %s\\nframerate = 24\\n[output]\\nmethod = raw\\nraw_target = /dev/stdout\\ndata_format = ascii\\nascii_max_range = %s\\nbar_delimiter = 59\\nframe_delimiter = 10\\n" "$1" "$2" >"$f"; ' +
            'cava -p "$f"', "_", String(root.columnas), String(root.filas)]
        stdout: SplitParser {
            onRead: linea => root.niveles = linea.split(";").filter(x => x !== "").map(Number)
        }
    }

    Row {
        Repeater {
            model: root.columnas
            Column {
                required property int index
                readonly property int nivel: root.niveles[index] || 0
                Repeater {
                    model: root.filas
                    Item {
                        required property int index
                        readonly property bool on: (root.filas - 1 - index) < parent.nivel
                        width: root.paso; height: root.paso
                        Punto { x: 4; y: 4; d: 6; nivel: parent.on ? 2 : 0 }
                    }
                }
            }
        }
    }
}
