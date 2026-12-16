pragma Singleton
// ZerØ shell · paleta, fuente y medidas. Lee ~/.config/zerolayer/theme.json en caliente
// (lo escribe el hook de ZerØLayer al cambiar de tema) y cae a ZERØ Dot si no existe.
//
// Píxeles exactos: el lanzador (modules/shell/run.sh) arranca quickshell con
// QT_SCALE_FACTOR = 1 / escala del monitor, así que aquí 1 unidad = 1 píxel físico.
// Las fuentes de píxel solo son nítidas a múltiplos de su rejilla; las medidas salen de la
// fuente (medidas()):
//   Departure Mono: rejilla de 11 px; a 22 px cada carácter mide 14 × 28.
//   Monocraft: 1 píxel del dibujo = 1/9 de em; a 18 px mide 12 × 27, con líneas de 22.
// La fuente es la del tema (theme.json) salvo que shell.json diga otra: "fuente": "Monocraft".
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string configDir: (Quickshell.env("XDG_CONFIG_HOME") || home + "/.config") + "/zerolayer"

    property color fondo: "#000000"
    property color superficie: "#0f0f0f"
    property color borde: "#292929"
    property color texto: "#cfcfcf"
    property color tenue: "#6e6e6e"
    property color tinta: "#f2f2f2"
    property color acento2: "#9d9d9d"
    property color ok: "#93c89c"
    property color aviso: "#d9c27c"
    property color peligro: "#e0707a"
    property string monoTema: "DepartureMono Nerd Font"
    property string fuenteShell: ""
    readonly property string mono: fuenteShell || monoTema
    property string nombre: "ZERØ Dot"
    property string fondoPantalla: ""
    property bool claro: false

    function medidas(f) {
        if (/monocraft/i.test(f)) return { px: 18, grande: 36, enorme: 72, ch: 12, linea: 22, barra: 30 };
        return { px: 22, grande: 44, enorme: 88, ch: 14, linea: 28, barra: 40 };
    }
    readonly property var m: medidas(mono)
    readonly property int px: m.px              // texto
    readonly property int pxGrande: m.grande
    readonly property int pxEnorme: m.enorme    // reloj del escritorio
    readonly property int ch: m.ch              // ancho de un carácter a px
    readonly property int linea: m.linea        // alto de una línea a px
    readonly property int barra: m.barra        // alto de la barra

    // Las ventanas (capas de Wayland) se miden en píxeles lógicos enteros: con escala 1,25
    // solo caen en píxel exacto los tamaños múltiplos de 5. El lanzador calcula ese «grano».
    readonly property int grano: Math.max(1, parseInt(Quickshell.env("ZEROLAYER_GRANO")) || 1)
    function g(v) { return Math.ceil(v / grano) * grano }

    // ZEROLAYER_SHELL_PRUEBA=1: junto a otro shell, sin servidor de notificaciones.
    // ZEROLAYER_SHELL_VITRINA=1: además tapa el escritorio y dibuja el fondo, para capturas.
    readonly property bool vitrina: !!Quickshell.env("ZEROLAYER_SHELL_VITRINA")
    readonly property bool prueba: vitrina || !!Quickshell.env("ZEROLAYER_SHELL_PRUEBA")

    readonly property var es: Qt.locale("es_ES")
    function fecha(d, formato) { return d.toLocaleString(es, formato).replace(/\./g, "").toLowerCase() }

    function plano(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }

    FileView {
        id: archivo
        path: root.configDir + "/theme.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.aplicar(text())
        onLoadFailed: {}
    }

    FileView {
        path: root.configDir + "/shell.json"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoadFailed: root.fuenteShell = ""
        onLoaded: {
            let j;
            try { j = JSON.parse(text()) } catch (e) { return }
            root.fuenteShell = typeof j.fuente === "string" && j.fuente.length < 80 ? j.fuente : "";
        }
    }

    function aplicar(txt) {
        let j;
        try { j = JSON.parse(txt) } catch (e) { return }
        const c = j.colores || {};
        const hex = v => typeof v === "string" && /^#[0-9a-fA-F]{6}$/.test(v);
        if (hex(c.fondo)) fondo = c.fondo;
        if (hex(c.superficie)) superficie = c.superficie;
        if (hex(c.borde)) borde = c.borde;
        if (hex(c.texto)) texto = c.texto;
        if (hex(c.tenue)) tenue = c.tenue;
        if (hex(c.acento)) tinta = c.acento;
        if (hex(c.tinta)) tinta = c.tinta;
        if (hex(c.acento2)) acento2 = c.acento2;
        if (hex(c.ok)) ok = c.ok;
        if (hex(c.aviso)) aviso = c.aviso;
        if (hex(c.peligro)) peligro = c.peligro;
        if (j.fuentes && typeof j.fuentes.mono === "string" && j.fuentes.mono.length < 80) monoTema = j.fuentes.mono;
        if (typeof j.nombre === "string") nombre = j.nombre.slice(0, 40);
        if (typeof j.fondo_pantalla === "string" && j.fondo_pantalla.startsWith("/")) fondoPantalla = j.fondo_pantalla;
        claro = j.modo === "light";
    }
}
