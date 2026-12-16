// ZerØ shell · OSD de volumen y brillo: una caja TTY abajo con un medidor de puntos.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire

Scope {
    id: root
    property string etiqueta: "vol"
    property real valor: 0
    property string texto: ""
    property bool mostrar: false
    property bool listo: false

    function ver(e, v, t) {
        if (!listo) return;
        etiqueta = e; valor = v; texto = t; mostrar = true; ocultar.restart();
    }
    Timer { id: ocultar; interval: 1400; onTriggered: root.mostrar = false }
    // No mostrar nada por los valores iniciales al arrancar.
    Timer { interval: 1500; running: true; onTriggered: root.listo = true }

    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    Connections {
        target: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
        function onVolumeChanged() { const a = Pipewire.defaultAudioSink.audio; root.ver("vol", Math.min(1, a.volume), a.muted ? "mute" : Math.round(a.volume * 100) + "%") }
        function onMutedChanged() { const a = Pipewire.defaultAudioSink.audio; root.ver("vol", Math.min(1, a.volume), a.muted ? "mute" : Math.round(a.volume * 100) + "%") }
    }

    // Brillo: /sys no avisa de cambios, así que se lee cada 300 ms (un archivo de pocos bytes).
    property string luz: ""
    property real brilloMax: 0
    property real brillo: -1
    Process {
        running: true
        command: ["sh", "-c", "d=$(ls -d /sys/class/backlight/* 2>/dev/null | head -1); [ -n \"$d\" ] && echo \"$d\" && cat \"$d/max_brightness\""]
        stdout: StdioCollector {
            onStreamFinished: { const l = this.text.trim().split("\n"); if (l.length === 2) { root.luz = l[0]; root.brilloMax = Number(l[1]) } }
        }
    }
    FileView { id: fb; path: root.luz ? root.luz + "/brightness" : "" }
    Timer {
        interval: 300; repeat: true; running: root.luz !== ""
        onTriggered: {
            fb.reload();
            const v = Number(fb.text());
            if (!isNaN(v) && root.brilloMax > 0 && v !== root.brillo) {
                if (root.brillo >= 0) root.ver("luz", v / root.brilloMax, Math.round(v / root.brilloMax * 100) + "%");
                root.brillo = v;
            }
        }
    }

    PanelWindow {
        visible: root.mostrar
        screen: Quickshell.screens.find(s => Hyprland.focusedMonitor && s.name === Hyprland.focusedMonitor.name) || Quickshell.screens[0]
        anchors.bottom: true
        margins.bottom: Theme.g(8 * Theme.ch)
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "zerolayer-osd"
        implicitWidth: Theme.g(32 * Theme.ch + 2)
        implicitHeight: Theme.g(2 * Theme.linea + Theme.ch)
        color: "transparent"
        mask: Region {}

        Caja {
            opacidad: 1
            anchors.fill: parent
            titulo: root.etiqueta
            color: Theme.tinta
            Item {
                width: parent.width; height: Theme.linea
                Puntos { y: 12; valor: root.valor; n: 26 }
                T { x: parent.width - implicitWidth; text: root.texto; color: Theme.texto }
            }
        }
    }
}
