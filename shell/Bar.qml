// ZerØ shell · barra superior mínima. Lo que suena abre PanelMusica y la hora PanelReloj.
// Cuatro estilos, en ~/.config/zerolayer/shell.json
// ("barra": "minima" | "numeros" | "izquierda" | "ultra"):
//   minima     · · ● ·            10:42             󰖩 󰕾 󰁹 96%
//   numeros    1 2 3 4 5     mié 16 dic  10:42     󰖩  󰕾 55%  󰁹 96%
//   izquierda  10:42  · · ● ·                      󰖩 󰕾 󰁹 96%
//   ultra      · · ● ·                                  10:42
// Sin título de ventana ni botones: lo demás se hace con el teclado. Medidas en píxeles
// físicos (Theme.qml); el icono va en tono tenue y el dato en color de texto.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import Quickshell.Bluetooth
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

    readonly property string estilo: ["minima", "numeros", "izquierda", "ultra"].includes(Config.barra) ? Config.barra : "minima"
    readonly property var monitor: Hyprland.monitorFor(modelData)
    readonly property int cy: Math.floor((height - Theme.linea) / 2)

    component Ico: T { color: Theme.tenue }

    function irA(id) {
        Hyprland.dispatch(Hyprland.usingLua ? `hl.dsp.focus({ workspace = "${id}" })` : `workspace ${id}`)
    }

    // ── escritorios: los que existen y, como mínimo, del 1 al 5 ──
    readonly property var escritorios: {
        const ws = Hyprland.workspaces.values.filter(w => w.id > 0 && (!w.monitor || !bar.monitor || w.monitor === bar.monitor));
        const ids = new Set(ws.map(w => w.id));
        const base = ws.length ? Math.floor((Math.min(...ws.map(w => w.id)) - 1) / 10) * 10 : 0;
        for (let i = base + 1; i <= base + 5; i++) ids.add(i);
        return Array.from(ids).sort((a, b) => a - b);
    }

    Row {
        id: fila
        readonly property bool numeros: bar.estilo === "numeros"
        x: bar.estilo === "izquierda" ? reloj.x + reloj.width + 2 * Theme.ch : Theme.ch
        y: bar.cy
        spacing: numeros ? Theme.ch : Theme.ch / 2
        Repeater {
            model: bar.escritorios
            delegate: Item {
                id: e
                required property int modelData
                readonly property var ws: Hyprland.workspaces.values.find(w => w.id === modelData) || null
                readonly property bool activo: !!(bar.monitor && bar.monitor.activeWorkspace && bar.monitor.activeWorkspace.id === modelData)
                readonly property bool ocupado: ws !== null && ws.toplevels.values.length > 0
                width: Theme.ch
                height: Theme.linea
                // Puntos: lleno el activo, medio con ventanas, apagado vacío.
                Punto {
                    visible: !fila.numeros
                    d: 10
                    x: Math.floor((parent.width - d) / 2)
                    y: Math.floor((parent.height - d) / 2)
                    nivel: e.activo ? 2 : e.ocupado ? 1 : 0
                    color: e.activo ? Theme.tinta : Theme.texto
                    apagado: zw.containsMouse ? Theme.texto : Theme.tenue
                }
                // Números: el activo en tinta y subrayado; vacío, tenue.
                T {
                    visible: fila.numeros
                    text: String((e.modelData - 1) % 10 + 1)
                    color: e.activo ? Theme.tinta : e.ocupado || zw.containsMouse ? Theme.texto : Theme.tenue
                }
                Rectangle {
                    visible: fila.numeros && e.activo
                    y: Theme.linea - 2; width: Theme.ch; height: 2
                    color: Theme.tinta
                }
                MouseArea { id: zw; anchors.fill: parent; anchors.margins: -3; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bar.irA(e.modelData) }
            }
        }
    }

    // ── lo que suena: icono y «título · artista»; clic abre el panel, clic derecho pausa ──
    Item {
        id: musica
        // Sin nada sonando queda solo una nota tenue, que abre el panel (y su radio).
        visible: bar.estilo !== "ultra"
        x: fila.x + fila.width + 2 * Theme.ch
        y: bar.cy
        // Hasta donde empiece la hora (con aire), y como mucho 40 caracteres.
        readonly property int limite: (bar.estilo === "izquierda" ? est.x : reloj.x) - x - 3 * Theme.ch
        width: Math.max(0, Math.min(filaMusica.implicitWidth, limite, 40 * Theme.ch))
        height: Theme.linea
        clip: true
        Row {
            id: filaMusica
            spacing: Theme.ch / 2
            Ico { text: !Musica.hay || Musica.sonando ? (Musica.video ? Iconos.peli : Iconos.musica) : Iconos.pausa; color: Musica.sonando ? Theme.texto : Theme.tenue }
            T {
                visible: Musica.hay
                text: Musica.titulo + (Musica.artista ? " · " + Musica.artista : "")
                color: Musica.sonando ? Theme.texto : Theme.tenue
                width: Math.max(0, Math.min(implicitWidth, Math.min(musica.limite, 40 * Theme.ch) - x))
            }
        }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            cursorShape: Qt.PointingHandCursor
            onClicked: m => {
                if (m.button === Qt.LeftButton) { panelReloj.visible = false; panelRed.visible = false; panelBt.visible = false; panelBat.visible = false; panelMusica.alternar() }
                else Musica.alternar()
            }
            onWheel: w => w.angleDelta.y > 0 ? Musica.anterior() : Musica.siguiente()
        }
    }

    // ── reloj ──
    property var ahora: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: bar.ahora = new Date() }
    // Clic en la hora: tiempo en tu ciudad, las próximas horas y el calendario.
    PanelReloj { id: panelReloj; barra: bar; centro: reloj.x + reloj.width / 2 }
    PanelMusica { id: panelMusica; barra: bar; centro: musica.x + musica.width / 2 }
    PanelRed { id: panelRed; barra: bar; centro: est.x + icoRed.x + icoRed.width / 2 }
    PanelBt { id: panelBt; barra: bar; centro: est.x + icoBt.x + icoBt.width / 2 }
    PanelBat { id: panelBat; barra: bar; centro: est.x + icoBat.x + icoBat.width / 2 }
    Connections {
        target: Paneles
        function onPedir(cual) {
            if (Hyprland.focusedMonitor !== bar.monitor) return;
            panelReloj.visible = cual === "reloj" && !panelReloj.visible;
            panelMusica.visible = cual === "musica" && !panelMusica.visible;
            panelRed.visible = cual === "red" && !panelRed.visible;
            panelBt.visible = cual === "bluetooth" && !panelBt.visible;
            panelBat.visible = cual === "bateria" && bar.hayBateria && !panelBat.visible;
        }
    }
    Row {
        id: reloj
        readonly property bool conFecha: bar.estilo === "numeros"
        x: bar.estilo === "izquierda" ? Theme.ch
         : bar.estilo === "ultra" ? bar.width - width - Theme.ch
         : Math.round((bar.width - width) / 2 / Theme.ch) * Theme.ch
        y: bar.cy
        spacing: Theme.ch
        T { visible: reloj.conFecha; text: Theme.fecha(bar.ahora, "ddd dd MMM"); color: Theme.tenue }
        T { text: Qt.formatDateTime(bar.ahora, "HH:mm"); color: Theme.texto }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: { panelMusica.visible = false; panelRed.visible = false; panelBt.visible = false; panelBat.visible = false; panelReloj.alternar() } }
    }

    // ── estado: bluetooth, red, volumen, batería ──
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    readonly property var audio: Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio ? Pipewire.defaultAudioSink.audio : null
    readonly property var bat: UPower.displayDevice
    readonly property bool hayBateria: !!(bat && bat.isLaptopBattery)
    readonly property int pct: bat ? Math.round(bat.percentage * 100) : 0
    readonly property bool carga: !!bat && (bat.state === UPowerDeviceState.Charging || bat.state === UPowerDeviceState.FullyCharged)
    readonly property color tonoBat: !carga && pct <= 15 ? Theme.peligro : !carga && pct <= 30 ? Theme.aviso : Theme.texto

    property string red: "…"
    property string redIcono: Iconos.sinRed
    readonly property bool sinRed: red === "sin red"
    Process {
        id: nm
        // Primera línea: tipo:conexión; segunda (si es wifi): señal, de la caché (sin escanear).
        command: ["sh", "-c", "nmcli -t -f TYPE,STATE,CONNECTION dev 2>/dev/null | awk -F: '$2==\"connected\"{print $1\":\"$3; exit}'; " +
                  "nmcli -t -f IN-USE,SIGNAL dev wifi list --rescan no 2>/dev/null | awk -F: '$1==\"*\"{print $2; exit}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = this.text.trim().split("\n");
                const t = (l[0] || "").trim();
                if (!t) { bar.red = "sin red"; bar.redIcono = Iconos.sinRed; return }
                const [tipo, ...nombre] = t.split(":");
                bar.red = nombre.join(":").replace(/\\:/g, ":");
                bar.redIcono = tipo === "wifi" ? Iconos.wifi(parseInt(l[1]) || 0) : tipo === "ethernet" ? Iconos.eth : Iconos.ventana;
            }
        }
    }
    Timer { interval: 10000; running: true; repeat: true; triggeredOnStart: true; onTriggered: nm.running = true }

    Row {
        id: est
        readonly property bool porcentajes: bar.estilo === "numeros"
        visible: bar.estilo !== "ultra"
        x: bar.width - width - Theme.ch
        y: bar.cy
        spacing: Theme.ch
        // Bandeja: solo si alguna app tiene icono (Steam, Discord…) y no se ha quitado
        // con "bandeja": false en shell.json.
        Row {
            spacing: Theme.ch / 2
            visible: Config.bandeja && SystemTray.items.values.length > 0
            Repeater {
                model: SystemTray.items
                delegate: Item {
                    required property var modelData
                    width: Theme.linea; height: Theme.linea
                    IconImage {
                        x: Math.floor((parent.width - 16) / 2); y: Math.floor((parent.height - 16) / 2)
                        implicitSize: 16
                        source: parent.modelData.icon
                        opacity: zt.containsMouse ? 1 : 0.7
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
        // Bluetooth: solo si hay adaptador. Con algo conectado, el icono de conectado en claro.
        Ico {
            id: icoBt
            readonly property var ad: Bluetooth.defaultAdapter
            readonly property int conectados: ad ? ad.devices.values.filter(d => d.connected).length : 0
            visible: !!ad
            text: !ad || !ad.enabled ? Iconos.btApagado : conectados > 0 ? Iconos.btConectado : Iconos.bt
            color: conectados > 0 ? Theme.texto : Theme.tenue
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: { panelReloj.visible = false; panelMusica.visible = false; panelRed.visible = false; panelBat.visible = false; panelBt.alternar() } }
        }
        Ico {
            id: icoRed
            text: bar.redIcono
            color: bar.sinRed ? Theme.aviso : Theme.tenue
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: { panelReloj.visible = false; panelMusica.visible = false; panelBt.visible = false; panelBat.visible = false; panelRed.alternar() } }
        }
        Row {
            spacing: Theme.ch / 2
            Ico { text: Iconos.volumen(bar.audio ? bar.audio.volume : 0, !bar.audio || bar.audio.muted) }
            T {
                visible: est.porcentajes
                text: !bar.audio ? "--" : bar.audio.muted ? "mute" : Math.round(bar.audio.volume * 100) + "%"
                color: bar.audio && bar.audio.muted ? Theme.tenue : Theme.texto
            }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: if (bar.audio) bar.audio.muted = !bar.audio.muted }
            WheelHandler {
                onWheel: ev => { if (bar.audio) bar.audio.volume = Math.max(0, Math.min(1.5, bar.audio.volume + (ev.angleDelta.y > 0 ? 0.05 : -0.05))) }
            }
        }
        Row {
            id: icoBat
            spacing: Theme.ch / 2
            visible: bar.hayBateria
            Ico { text: Iconos.bateria(bar.pct, bar.carga); color: bar.tonoBat === Theme.texto ? Theme.tenue : bar.tonoBat }
            T { text: bar.pct + "%"; color: bar.tonoBat }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: { panelReloj.visible = false; panelMusica.visible = false; panelRed.visible = false; panelBt.visible = false; panelBat.alternar() } }
        }
    }

    // ── ultra: la batería solo cuando importa, a la izquierda de la hora ──
    Row {
        visible: bar.estilo === "ultra" && bar.hayBateria && !bar.carga && bar.pct <= 30
        x: reloj.x - width - 2 * Theme.ch
        y: bar.cy
        spacing: Theme.ch / 2
        Ico { text: Iconos.bateria(bar.pct, false); color: bar.tonoBat }
        T { text: bar.pct + "%"; color: bar.tonoBat }
    }
}
