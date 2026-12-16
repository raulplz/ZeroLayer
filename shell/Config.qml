pragma Singleton
// ZerØ shell · ajustes del usuario.
//   ~/.config/zerolayer/shell.json        qué widgets salen y dónde, notificaciones, barra
//   ~/.config/zerolayer/serpantinum.json  notas y chats destacados (compartido con el módulo serpantinum)
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    // Widgets del escritorio, en orden: columna izquierda y columna derecha.
    property var izquierda: ["reloj", "sistema", "notas"]
    property var derecha: ["chats", "zerostudy"]
    property bool espectro: true
    property bool notificaciones: true
    property bool osd: true
    property string notesDir: home + "/Notas"
    property var chats: []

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
