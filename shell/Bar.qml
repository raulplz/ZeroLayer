// ZerØ shell · barra superior TTY:  [Ø] escritorios // ventana     fecha hora     bandeja cpu red vol bat ⏻
// Medidas en píxeles físicos (ver Theme.qml): 40 px de alto, texto de 22 px en y = 6.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import Quickshell.Widgets

PanelWindow {
    id: bar
    required property var modelData
    screen: modelData
    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.g(Theme.barra)
    color: Theme.fondo
    WlrLayershell.namespace: "zerolayer-bar"
    // En vitrina se pone encima del otro shell en vez de debajo de su barra.
    WlrLayershell.layer: Theme.vitrina ? WlrLayer.Overlay : WlrLayer.Top
    exclusionMode: Theme.vitrina ? ExclusionMode.Ignore : ExclusionMode.Auto

    readonly property var monitor: Hyprland.monitorFor(modelData)
    readonly property int cy: Math.floor((height - Theme.linea) / 2)

    function irA(id) {
        Hyprland.dispatch(Hyprland.usingLua ? `hl.dsp.focus({ workspace = "${id}" })` : `workspace ${id}`)
    }

    Rectangle { y: bar.height - 1; width: bar.width; height: 1; color: Theme.borde }

    // ── izquierda ──
    Row {
        id: izq
        x: Theme.ch
        y: bar.cy
        spacing: Theme.ch

        // [Ø]: menú de Omarchy
        Rectangle {
            width: 2 * Theme.ch; height: Theme.linea
            color: zm.containsMouse ? Theme.texto : Theme.tinta
            T { x: Theme.ch / 2; text: "Ø"; color: Theme.fondo }
            MouseArea {
                id: zm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: Sys.sh("command -v omarchy-menu >/dev/null && exec omarchy-menu; command -v fuzzel >/dev/null && exec fuzzel; exec wofi --show drun")
            }
        }

        Row {
            Repeater {
                // Escritorios del monitor: los que existen y, como mínimo, del 1 al 5.
                model: {
                    const ws = Hyprland.workspaces.values.filter(w => w.id > 0 && (!w.monitor || !bar.monitor || w.monitor === bar.monitor));
                    const ids = new Set(ws.map(w => w.id));
                    const base = ws.length ? Math.floor((Math.min(...ws.map(w => w.id)) - 1) / 10) * 10 : 0;
                    for (let i = base + 1; i <= base + 5; i++) ids.add(i);
                    return Array.from(ids).sort((a, b) => a - b);
                }
                delegate: Rectangle {
                    required property int modelData
                    readonly property var ws: Hyprland.workspaces.values.find(w => w.id === modelData) || null
                    readonly property bool activo: !!(bar.monitor && bar.monitor.activeWorkspace && bar.monitor.activeWorkspace.id === modelData)
                    readonly property bool ocupado: ws !== null && ws.toplevels.values.length > 0
                    width: 3 * Theme.ch
                    height: Theme.linea
                    color: activo ? Theme.tinta : zw.containsMouse ? Theme.superficie : "transparent"
                    T {
                        x: Theme.ch
                        text: parent.activo || parent.ocupado ? String((parent.modelData - 1) % 10 + 1) : "·"
                        color: parent.activo ? Theme.fondo : parent.ocupado ? Theme.texto : Theme.tenue
                    }
                    MouseArea { id: zw; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bar.irA(parent.modelData) }
                }
            }
        }

        T {
            // Hasta el reloj, dejando dos caracteres de aire.
            width: Math.max(0, Math.min(implicitWidth, reloj.x - izq.x - x - 2 * Theme.ch))
            readonly property var v: Hyprland.activeToplevel
            // Solo si la ventana activa está en el escritorio visible: en uno vacío, nada
            // (Hyprland conserva la última ventana activa al cambiar a un escritorio vacío).
            text: v && v.workspace && bar.monitor && v.workspace.monitor === bar.monitor
                  && bar.monitor.activeWorkspace && v.workspace.id === bar.monitor.activeWorkspace.id
                  && v.title ? "// " + v.title : ""
            color: Theme.tenue
        }
    }

    // ── centro ──
    T {
        id: reloj
        x: Math.round((bar.width - implicitWidth) / 2 / Theme.ch) * Theme.ch
        y: bar.cy
        property var ahora: new Date()
        text: Theme.fecha(ahora, "ddd dd MMM") + "  " + Qt.formatDateTime(ahora, "HH:mm")
        color: Theme.texto
        Timer { interval: 1000; running: true; repeat: true; onTriggered: reloj.ahora = new Date() }
        MouseArea {
            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
            onClicked: Sys.sh("command -v gnome-calendar >/dev/null && exec gnome-calendar; exec xdg-terminal-exec --title=cal sh -c 'cal -3m; read -r _'")
        }
    }

    // ── derecha ──
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var bat: UPower.displayDevice

    property string red: "…"
    Process {
        id: nm
        command: ["sh", "-c", "nmcli -t -f TYPE,STATE,CONNECTION dev 2>/dev/null | awk -F: '$2==\"connected\"{print $1\":\"$3; exit}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const t = this.text.trim();
                if (!t) { bar.red = "sin red"; return }
                const [tipo, ...nombre] = t.split(":");
                const n = nombre.join(":");
                bar.red = (tipo === "wifi" ? "wifi " : tipo === "ethernet" ? "eth " : "") + (n.length > 14 ? n.slice(0, 13) + "…" : n);
            }
        }
    }
    Timer { interval: 10000; running: true; repeat: true; triggeredOnStart: true; onTriggered: nm.running = true }

    Row {
        x: bar.width - width - Theme.ch
        y: bar.cy
        spacing: 2 * Theme.ch

        Row {
            spacing: Theme.ch / 2
            visible: SystemTray.items.values.length > 0
            Repeater {
                model: SystemTray.items
                delegate: Item {
                    required property var modelData
                    width: Theme.linea; height: Theme.linea
                    IconImage {
                        x: 6; y: 6
                        implicitSize: 16
                        source: parent.modelData.icon
                        opacity: zt.containsMouse ? 1 : 0.8
                    }
                    MouseArea {
                        id: zt
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: m => {
                            const it = parent.modelData;
                            if (m.button === Qt.RightButton || it.onlyMenu) {
                                const p = parent.mapToItem(null, 0, bar.height);
                                it.display(bar, p.x, p.y);
                            } else it.activate();
                        }
                    }
                }
            }
        }

        Row {
            spacing: Theme.ch / 2
            T { text: "cpu"; color: Theme.tenue }
            Item {
                width: cpu.width; height: Theme.linea
                Puntos { id: cpu; y: 12; valor: Sys.cpu; n: 6; d: 6; spacing: 3 }
            }
        }

        T {
            text: bar.red
            color: bar.red === "sin red" ? Theme.aviso : Theme.texto
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                onClicked: Sys.sh("command -v omarchy-launch-wifi >/dev/null && exec omarchy-launch-wifi; exec xdg-terminal-exec nmtui")
            }
        }

        T {
            readonly property var a: bar.sink && bar.sink.audio ? bar.sink.audio : null
            text: !a ? "vol --" : a.muted ? "vol mute" : "vol " + Math.round(a.volume * 100) + "%"
            color: a && a.muted ? Theme.tenue : Theme.texto
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                onClicked: if (parent.a) parent.a.muted = !parent.a.muted
                onWheel: w => { if (parent.a) parent.a.volume = Math.max(0, Math.min(1.5, parent.a.volume + (w.angleDelta.y > 0 ? 0.05 : -0.05))) }
            }
        }

        T {
            visible: !!(bar.bat && bar.bat.isLaptopBattery)
            readonly property int pct: bar.bat ? Math.round(bar.bat.percentage * 100) : 0
            readonly property bool carga: !!bar.bat && (bar.bat.state === UPowerDeviceState.Charging || bar.bat.state === UPowerDeviceState.FullyCharged)
            text: (carga ? "bat+" : "bat ") + pct + "%"
            color: !carga && pct <= 15 ? Theme.peligro : !carga && pct <= 30 ? Theme.aviso : Theme.texto
        }

        T {
            text: "⏻"
            color: zp.containsMouse ? Theme.tinta : Theme.tenue
            MouseArea {
                id: zp; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: Sys.sh("command -v omarchy-menu >/dev/null && exec omarchy-menu system; command -v wlogout >/dev/null && exec wlogout; exec loginctl lock-session")
            }
        }
    }
}
