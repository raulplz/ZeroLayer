pragma Singleton
// ZerØ shell · lo que suena (MPRIS: Spotify, cliamp, mpv, el navegador…), su letra y el ecualizador.
//   letra: LRCLIB (lrclib.net, abierta y sin cuenta), sincronizada si la hay; se pide una vez por canción.
//   ecualizador: eq.py sobre EasyEffects; el estado se lee de ~/.local/state/zerolayer/eq.json.
// La misma lógica está en modules/music/Player.qml (el plugin zerolayer.music): si cambias una, cambia la otra.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

Singleton {
    id: root

    // ── reproductor: el que suena; si ninguno, el último que sonó ──
    property var ultimo: null
    readonly property var lista: Mpris.players.values
    readonly property var jugador: {
        const sonando = lista.find(p => p.isPlaying);
        if (sonando) return sonando;
        if (ultimo && lista.indexOf(ultimo) >= 0) return ultimo;
        return lista.find(p => p.trackTitle) || null;
    }
    Connections {
        target: root.jugador
        function onIsPlayingChanged() { if (root.jugador.isPlaying) root.ultimo = root.jugador }
    }

    readonly property bool hay: !!jugador && !!jugador.trackTitle
    readonly property bool sonando: !!jugador && jugador.isPlaying
    readonly property string titulo: hay ? jugador.trackTitle : ""
    readonly property string artista: hay ? (jugador.trackArtist || "") : ""
    readonly property string album: hay ? (jugador.trackAlbum || "") : ""
    // Sin portada del reproductor (cliamp con archivos locales), la de la carpeta: cover.png.
    readonly property string portada: hay ? (jugador.trackArtUrl || portadaCarpeta) : ""
    readonly property string portadaCarpeta: {
        const m = jugador && jugador.metadata ? jugador.metadata : null;
        let u = m ? String(m["xesam:url"] || "") : "";
        if (u.startsWith("file://")) { try { u = decodeURIComponent(u.slice(7)) } catch (e) { return "" } }
        if (!u.startsWith("/")) return "";
        return "file://" + encodeURI(u.slice(0, u.lastIndexOf("/")) + "/cover.png").replace(/#/g, "%23").replace(/\?/g, "%3F");
    }
    readonly property string fuente: jugador ? (jugador.identity || jugador.desktopEntry || "") : ""
    readonly property real duracion: hay && jugador.lengthSupported ? jugador.length : 0
    // Navegadores y reproductores de vídeo: «viendo» en vez de «sonando».
    readonly property bool video: /brave|chrom|firefox|mpv|vlc|omaview|celluloid|zen/i.test(fuente + " " + (jugador ? jugador.desktopEntry : ""))

    // MPRIS no avisa de cada segundo: se pregunta la posición mientras suena.
    property real posicion: 0
    Timer {
        interval: 250; repeat: true
        running: root.hay && root.sonando
        onTriggered: { root.jugador.positionChanged(); root.posicion = root.jugador.position }
    }
    function sincronizar() { if (jugador) { jugador.positionChanged(); posicion = jugador.position } }
    onJugadorChanged: { if (jugador && jugador.isPlaying) ultimo = jugador; sincronizar(); buscarLetra() }
    onTituloChanged: { sincronizar(); buscarLetra() }

    // ── radio: la música de C418 de ~/Music/Minecraft (C418) en cliamp, aleatoria y sin fin ──
    readonly property string listaRadio: "Minecraft (C418)"
    readonly property var cliamp: lista.find(p => /cliamp/i.test(p.identity + " " + p.desktopEntry)) || null
    readonly property bool esRadio: !!cliamp && cliamp.isPlaying && /C418/.test(cliamp.trackArtist || "")
    function radio() {
        if (cliamp) { if (!cliamp.isPlaying) cliamp.play(); ultimo = cliamp; return }
        Sys.app(["cliamp", "-d", "--playlist", listaRadio, "--shuffle", "--repeat", "all", "--auto-play"]);
    }

    function alternar() { if (jugador && jugador.canTogglePlaying) jugador.togglePlaying() }
    function siguiente() { if (jugador && jugador.canGoNext) jugador.next() }
    function anterior() { if (jugador && jugador.canGoPrevious) jugador.previous() }
    function ir(segundos) {
        if (jugador && jugador.canSeek && jugador.positionSupported) { jugador.position = segundos; posicion = segundos }
    }
    function tiempo(s) {
        s = Math.max(0, Math.floor(s));
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    // ── letra ──
    property var lineas: []         // [{ t: segundos, texto }] (t = -1 si no es sincronizada)
    property bool sincronizada: false
    property string estadoLetra: ""  // "", "buscando", "sin letra", "instrumental"
    property var cache: ({})
    property string _clave: ""

    readonly property int actual: {
        if (!sincronizada) return -1;
        let i = -1;
        for (let k = 0; k < lineas.length; k++) { if (lineas[k].t <= posicion + 0.3) i = k; else break }
        return i;
    }

    function limpiar(t) {
        // «Canción (Remastered 2011) - Live» → «Canción»; los vídeos traen «Artista - Canción».
        return t.replace(/\s*[\(\[][^\)\]]*(remaster|live|version|edit|official|video|lyric|audio|hd|4k)[^\)\]]*[\)\]]/ig, "")
                .replace(/\s+-\s+(remaster|live|single|radio).*$/i, "").trim();
    }

    function leerLrc(txt) {
        const res = [];
        for (const l of txt.split("\n")) {
            const m = l.match(/^\[(\d+):(\d+(?:\.\d+)?)\](.*)$/);
            if (m) res.push({ t: parseInt(m[1]) * 60 + parseFloat(m[2]), texto: m[3].trim() });
        }
        return res;
    }

    function ponerLetra(r) {
        if (!r) { lineas = []; sincronizada = false; estadoLetra = "sin letra"; return }
        if (r.instrumental) { lineas = []; sincronizada = false; estadoLetra = "instrumental"; return }
        if (r.syncedLyrics) { lineas = leerLrc(r.syncedLyrics); sincronizada = lineas.length > 0 }
        if (!sincronizada) lineas = String(r.plainLyrics || "").split("\n").map(x => ({ t: -1, texto: x.trim() }));
        estadoLetra = lineas.length ? "" : "sin letra";
    }

    function pedir(url, hecho) {
        const x = new XMLHttpRequest();
        x.onreadystatechange = () => {
            if (x.readyState !== XMLHttpRequest.DONE) return;
            let j = null;
            if (x.status === 200) { try { j = JSON.parse(x.responseText) } catch (e) {} }
            hecho(j);
        };
        x.open("GET", url);
        x.setRequestHeader("Lrclib-Client", "ZeroLayer shell (https://github.com/raulplz/ZeroLayer)");
        x.send();
    }

    function buscarLetra() {
        if (!hay) { lineas = []; estadoLetra = ""; return }
        let t = limpiar(titulo), a = artista;
        // Vídeos de música: «Artista - Canción» en el título y el canal como artista.
        if (video) { const p = t.split(/\s+[-–—]\s+/); if (p.length >= 2) { a = p[0]; t = limpiar(p.slice(1).join(" - ")) } }
        // La radio de C418 es instrumental: ni se pregunta.
        if (/^C418$/i.test(artista)) { lineas = []; sincronizada = false; estadoLetra = "instrumental"; return }
        const clave = (a + "|" + t).toLowerCase();
        _clave = clave;
        if (clave in cache) { ponerLetra(cache[clave]); return }
        lineas = []; sincronizada = false; estadoLetra = "buscando";
        const listo = r => { cache[clave] = r; if (_clave === clave) ponerLetra(r) };
        const buscar = () => pedir("https://lrclib.net/api/search?q=" + encodeURIComponent((a + " " + t).trim()), l => {
            const r = Array.isArray(l) ? (l.find(x => x.syncedLyrics) || l.find(x => x.plainLyrics || x.instrumental)) : null;
            listo(r || null);
        });
        if (!a) { buscar(); return }
        let q = "artist_name=" + encodeURIComponent(a) + "&track_name=" + encodeURIComponent(t);
        if (album && !video) q += "&album_name=" + encodeURIComponent(album);
        if (duracion > 0) q += "&duration=" + Math.round(duracion);
        pedir("https://lrclib.net/api/get?" + q, r => { if (r && (r.syncedLyrics || r.plainLyrics || r.instrumental)) listo(r); else buscar() });
    }

    // ── ecualizador ──
    readonly property string eqPy: Quickshell.shellDir + "/eq.py"
    property var eq: ({ activo: true, preset: "plano", ganancias: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0] })
    property var eqIntegrados: ["plano"]
    property var eqPresets: []
    readonly property var eqFrecs: ["31", "62", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"]

    FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/zerolayer/eq.json"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoadFailed: {}
        onLoaded: { try { const e = JSON.parse(text()); if (Array.isArray(e.ganancias)) root.eq = e } catch (x) {} }
    }
    Process {
        id: eqEstado
        command: ["python3", root.eqPy, "estado"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(this.text);
                    root.eqIntegrados = j.integrados;
                    root.eqPresets = j.presets.filter(n => n !== "live_eq");
                } catch (e) {}
            }
        }
    }
    Component.onCompleted: eqEstado.running = true
    function eqRecargar() { eqEstado.running = true }

    // Las órdenes van en cola: mientras se aplica una, la última pendiente espera su turno.
    property var _pendiente: null
    Process {
        id: eqOrden
        onExited: if (root._pendiente) { command = root._pendiente; root._pendiente = null; running = true }
    }
    function eqMandar(args) {
        const cmd = ["python3", eqPy].concat(args);
        if (eqOrden.running) _pendiente = cmd; else { eqOrden.command = cmd; eqOrden.running = true }
    }
    function eqBanda(i, db) {
        const g = eq.ganancias.slice(); g[i] = Math.max(-12, Math.min(12, db));
        eq = { activo: true, preset: "ZeroLayer", ganancias: g };   // se ve al momento; eq.py lo confirma
        eqMandar(["ganancias"].concat(g.map(String)));
    }
    function eqPreset(n) { eqMandar(["preset", n]) }
    function eqAlternar() { eqMandar([eq.activo ? "off" : "on"]) }
}
