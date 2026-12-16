// zerolayer.wifi · wifi con NetworkManager (nmcli). Misma lógica que shell/Red.qml del
// shell ZerØ (allí es un singleton); si cambias una, cambia la otra.
//   redes: [{ ssid, senal, segura, activa, guardada }], de más a menos señal y sin repetir
//   conectar(ssid, clave) · desconectar() · encender(bool) · buscar()
// La clave de una red nueva llega a un sh por la entrada estándar (no queda en la orden de
// Quickshell ni en el registro); nmcli la recibe como argumento solo mientras se conecta.
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property bool encendido: true
    property var redes: []
    property string activa: ""        // nombre de la conexión wifi activa (perfil de NM)
    property string ssidActiva: ""
    property string ocupado: ""       // ssid con el que se está conectando
    // Estado de la última orden: "" | "conectando" | "conectado" | "error" (con detalle de nmcli).
    property string fase: ""
    property string objetivo: ""      // ssid de esa orden
    property string detalle: ""
    property bool vigilar: false      // el panel está abierto: refrescar a menudo
    property bool quieta: false       // se está escribiendo una clave: la lista no se reordena

    // nmcli -t escapa «:» y «\» con «\»: se parte a mano.
    function campos(l) {
        const r = []; let c = "";
        for (let i = 0; i < l.length; i++) {
            if (l[i] === "\\" && i + 1 < l.length) c += l[++i];
            else if (l[i] === ":") { r.push(c); c = "" }
            else c += l[i];
        }
        r.push(c);
        return r;
    }

    Process {
        id: leer
        command: ["sh", "-c",
            "echo '#radio'; nmcli radio wifi 2>/dev/null; " +
            "echo '#guardadas'; nmcli -t -f NAME,TYPE con show 2>/dev/null; " +
            "echo '#activa'; nmcli -t -f NAME,TYPE con show --active 2>/dev/null; " +
            "echo '#redes'; nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY dev wifi list --rescan no 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                let sec = "", guardadas = {}, activa = "", vistas = {};
                for (const l of text.split("\n")) {
                    if (l.startsWith("#")) { sec = l.slice(1); continue }
                    if (!l) continue;
                    if (sec === "radio") root.encendido = l.trim() === "enabled";
                    else if (sec === "guardadas" || sec === "activa") {
                        const f = root.campos(l);
                        if (f[1] !== "802-11-wireless") continue;
                        if (sec === "guardadas") guardadas[f[0]] = true; else activa = f[0];
                    } else if (sec === "redes") {
                        const f = root.campos(l);
                        const ssid = f[1].slice(0, 64);
                        if (!ssid) continue;                           // redes ocultas
                        const r = { ssid: ssid, senal: parseInt(f[2]) || 0, segura: !!f[3] && f[3] !== "--",
                                    activa: f[0] === "*", guardada: !!guardadas[ssid] };
                        const v = vistas[ssid];
                        if (!v) vistas[ssid] = r;
                        else { v.activa = v.activa || r.activa; v.senal = Math.max(v.senal, r.senal) }
                    }
                }
                root.activa = activa;
                const lista = Object.values(vistas);
                const act = lista.find(r => r.activa);
                root.ssidActiva = act ? act.ssid : "";
                lista.sort((a, b) => (b.activa - a.activa) || (b.senal - a.senal));
                root.redes = lista.slice(0, 9);
            }
        }
    }
    function recargar() { if (!leer.running && !quieta) leer.running = true }

    Timer { interval: root.vigilar ? 4000 : 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.recargar() }

    Process {
        id: escanear
        command: ["nmcli", "dev", "wifi", "rescan"]
        onExited: tras.restart()
    }
    Timer { id: tras; interval: 2500; onTriggered: root.recargar() }
    function buscar() { if (!escanear.running) escanear.running = true }

    Process {
        id: orden
        property string entrada: ""
        stdinEnabled: true
        stdout: StdioCollector { id: salida }
        stderr: StdioCollector { id: fallo }
        onStarted: if (entrada) { write(entrada); entrada = "" }
        onExited: code => {
            const t = (fallo.text || salida.text || "").trim().split("\n").pop().replace(/^Error:\s*/i, "");
            root.detalle = code === 0 ? "" : t.slice(0, 120);
            root.fase = code !== 0 ? "error" : root.ocupado ? "conectado" : "";
            root.ocupado = "";
            root.recargar();
        }
    }
    function lanzar(argv, entrada, ssid) {
        if (orden.running) return;
        orden.entrada = entrada || "";
        orden.command = argv;
        root.ocupado = ssid || "";
        root.objetivo = ssid || "";
        root.detalle = "";
        root.fase = ssid ? "conectando" : "";
        orden.running = true;
    }

    // Guardada: se levanta su perfil. Nueva: nmcli crea el perfil; si falla (clave mala),
    // se borra para que no quede un perfil roto que luego pida la clave a ciegas.
    function conectar(ssid, clave) {
        const r = redes.find(x => x.ssid === ssid);
        if (r && r.guardada && !clave) { lanzar(["nmcli", "-w", "30", "con", "up", "id", ssid], "", ssid); return }
        lanzar(["sh", "-c",
            'IFS= read -r clave; antes=$(nmcli -g NAME con show | grep -Fxc -- "$1"); ' +
            'if [ -n "$clave" ]; then nmcli -w 30 dev wifi connect "$1" password "$clave"; else nmcli -w 30 dev wifi connect "$1"; fi; r=$?; ' +
            '[ $r -ne 0 ] && [ "$antes" = 0 ] && nmcli con delete id "$1" >/dev/null 2>&1; exit $r', "_", ssid],
            (clave || "") + "\n", ssid);
    }
    function desconectar() { if (activa) lanzar(["nmcli", "con", "down", "id", activa], "", "") }
    function encender(si) { lanzar(["nmcli", "radio", "wifi", si ? "on" : "off"], "", "") }
    function olvidar(ssid) { lanzar(["nmcli", "con", "delete", "id", ssid], "", "") }
}
