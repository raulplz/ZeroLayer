pragma Singleton
// ZerØ shell · ajustes del usuario.
//   ~/.config/zerolayer/shell.json        widgets, notificaciones, estilo de la barra y fuente
//   ~/.config/zerolayer/serpantinum.json  notas y chats destacados (compartido con el módulo serpantinum)
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    // Widgets del escritorio, en orden: columna izquierda y columna derecha.
    property var izquierda: ["reloj", "sistema", "notas"]
    property var derecha: ["github", "chats", "zerostudy"]
    property bool espectro: true
    property bool notificaciones: true
    property bool osd: true
    // Segundos sin actividad hasta el salvapantallas del Ø (0 lo apaga).
    property int salvapantallas: 600
    // Estilo de la barra: minima | numeros | izquierda | ultra (Bar.qml).
    property string barra: "minima"
    // Iconos de la bandeja (Spotify, Steam, Discord…) a la derecha de la barra.
    property bool bandeja: true
    // Tiempo del panel del reloj (Open-Meteo): { "ciudad": "Lisboa", "lat": 38.72, "lon": -9.14 }.
    property var ubicacion: null
    property string notesDir: home + "/Notas"
    property var chats: []
    // Usuario de GitHub del widget: «github» en shell.json o, si no, el de serpantinum.json.
    property string githubShell: ""
    property string githubSerp: ""
    readonly property string github: githubShell || githubSerp
    function usuarioGithub(v) { return typeof v === "string" && /^[A-Za-z0-9-]{1,39}$/.test(v) ? v : "" }

    function ruta(p) { return typeof p === "string" ? p.replace(/^~(?=\/|$)/, home) : "" }
    function lista(v, defecto) {
        return Array.isArray(v) ? v.filter(x => typeof x === "string").slice(0, 8) : defecto
    }

    FileView {
        // Opcional: sin él se usan los valores por defecto (sin aviso en el journal).
        path: Theme.configDir + "/shell.json"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoadFailed: {}
        onLoaded: {
            let j;
            try { j = JSON.parse(text()) } catch (e) { return }
            const w = j.widgets || {};
            root.izquierda = root.lista(w.izquierda, root.izquierda);
            root.derecha = root.lista(w.derecha, root.derecha);
            if (typeof w.espectro === "boolean") root.espectro = w.espectro;
            if (typeof j.notificaciones === "boolean") root.notificaciones = j.notificaciones;
            if (typeof j.osd === "boolean") root.osd = j.osd;
            if (typeof j.salvapantallas === "number" && isFinite(j.salvapantallas)) root.salvapantallas = Math.max(0, Math.min(86400, Math.round(j.salvapantallas)));
            if (typeof j.bandeja === "boolean") root.bandeja = j.bandeja;
            if (typeof j.barra === "string") root.barra = j.barra.slice(0, 16);
            root.githubShell = root.usuarioGithub(j.github);
            const u = j.ubicacion;
            root.ubicacion = u && isFinite(u.lat) && isFinite(u.lon) && Math.abs(u.lat) <= 90 && Math.abs(u.lon) <= 180
                ? { ciudad: String(u.ciudad || "").slice(0, 32), lat: Number(u.lat), lon: Number(u.lon) } : null;
        }
    }

    FileView {
        path: Theme.configDir + "/serpantinum.json"
        watchChanges: true
        onFileChanged: reload()
        onLoadFailed: {}
        onLoaded: {
            let j;
            try { j = JSON.parse(text()) } catch (e) { return }
            if (typeof j.notesDir === "string") root.notesDir = root.ruta(j.notesDir);
            root.githubSerp = root.usuarioGithub(j.githubUser);
            if (Array.isArray(j.chats))
                root.chats = j.chats.slice(0, 7).filter(c => c && typeof c.id === "string").map(c => ({
                    agent: String(c.agent || "codex").slice(0, 16),
                    id: String(c.id).slice(0, 80),
                    label: String(c.label || c.id).slice(0, 28),
                    cwd: root.ruta(String(c.cwd || "~")),
                    command: typeof c.command === "string" ? c.command : ""
                }));
        }
    }
}
