pragma Singleton
// ZerØ shell · CPU, memoria, temperatura y disco, cada 2 s y sin dependencias,
// y el lanzador de apps (cada una en su propio scope, fuera del cgroup del shell).
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property real cpu: 0
    property real ram: 0
    property real ramGb: 0
    property real temp: 0
    property real disco: 0
    property string uptime: ""
    property var _prev: null

    // sh(guion, [args]): ejecuta un guion de sh como app independiente ($1, $2… son args).
    function sh(guion, args) {
        Quickshell.execDetached([Quickshell.shellDir + "/lanzar.sh", "sh", "-c", guion, "_"].concat(args || []))
    }
    function app(argv) { Quickshell.execDetached([Quickshell.shellDir + "/lanzar.sh"].concat(argv)) }

    Process {
        id: sonda
        command: ["sh", "-c",
            "head -1 /proc/stat; " +
            "awk '/MemTotal|MemAvailable/{print $2}' /proc/meminfo | tr '\\n' ' '; echo; " +
            "t=0; for h in /sys/class/hwmon/hwmon*; do n=$(cat $h/name 2>/dev/null); case $n in k10temp|coretemp|zenpower|cpu_thermal) t=$(cat $h/temp1_input 2>/dev/null); break;; esac; done; " +
            "[ \"$t\" = 0 ] && t=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null || echo 0); echo $t; " +
            "df -P / | awk 'NR==2{print $5}'; cut -d. -f1 /proc/uptime"]
        stdout: StdioCollector {
            onStreamFinished: root.leer(this.text)
        }
    }
    Timer {
        interval: 2000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: sonda.running = true
    }

    function leer(txt) {
        const l = txt.trim().split("\n");
        if (l.length < 5) return;
        const c = l[0].trim().split(/\s+/).slice(1).map(Number);
        const idle = c[3] + (c[4] || 0), total = c.reduce((a, b) => a + b, 0);
        if (_prev) {
            const dt = total - _prev.total, di = idle - _prev.idle;
            if (dt > 0) cpu = Math.max(0, Math.min(1, 1 - di / dt));
        }
        _prev = { total: total, idle: idle };
        const m = l[1].trim().split(/\s+/).map(Number);
        if (m.length === 2 && m[0] > 0) { ram = 1 - m[1] / m[0]; ramGb = (m[0] - m[1]) / 1048576 }
        temp = Number(l[2]) / 1000 || 0;
        disco = (parseInt(l[3]) || 0) / 100;
        const s = parseInt(l[4]) || 0;
        const h = Math.floor(s / 3600), mi = Math.floor(s % 3600 / 60);
        uptime = (h > 23 ? Math.floor(h / 24) + "d " + (h % 24) + "h" : h + "h " + mi + "m");
    }
}
