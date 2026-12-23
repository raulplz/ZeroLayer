pragma Singleton
// ZerØ shell · glifos Nerd Font (vienen en Departure Mono Nerd Font) para la barra:
// el de cada app por su clase de ventana y los de estado que cambian con el nivel.
import QtQuick
import Quickshell

Singleton {
    function g(cp) { return String.fromCodePoint(cp) }

    readonly property string menu: "Ø"
    readonly property string cpu: g(0xf4bc)
    readonly property string ram: g(0xf035b)
    readonly property string fecha: g(0xf00ed)
    readonly property string apagar: g(0xf0425)
    readonly property string eth: g(0xf0200)
    readonly property string sinRed: g(0xf092e)
    readonly property string candado: g(0xf033e)
    readonly property string buscar: g(0xf0450)
    readonly property string ventana: g(0xf05b2)
    // Modos de energía: hoja, balanza y cohete.
    readonly property string ahorro: g(0xf032a)
    readonly property string equilibrado: g(0xf05d1)
    readonly property string rendimiento: g(0xf14de)
    readonly property string bt: g(0xf00af)
    readonly property string btConectado: g(0xf00b1)
    readonly property string btApagado: g(0xf00b2)
    // Dispositivo Bluetooth por su icono freedesktop (el que da BlueZ).
    function dispositivo(icono) {
        const i = String(icono || "");
        if (/headset|headphone|audio-card|speaker/.test(i)) return g(0xf02cb);
        if (/keyboard/.test(i)) return g(0xf030c);
        if (/mouse|tablet/.test(i)) return g(0xf037d);
        if (/phone/.test(i)) return g(0xf03f2);
        if (/gaming|joystick/.test(i)) return g(0xf0297);
        if (/computer/.test(i)) return g(0xf0322);
        return bt;
    }

    // Clase de ventana (en minúsculas, también por prefijo) → glifo.
    readonly property var apps: [
        [["foot", "kitty", "alacritty", "ghostty", "org.wezfurlong.wezterm", "xterm", "com.mitchellh.ghostty"], 0xe795],
        [["brave-browser", "brave"], 0xf059f],
        [["firefox", "librewolf", "zen"], 0xf0239],
        [["chromium", "google-chrome"], 0xf268],
        [["com.anthropic.claude", "claude"], 0xf06a9],
        [["code", "code-oss", "vscodium", "dev.zed.zed", "cursor"], 0xf0a1e],
        [["nvim", "neovim"], 0xe62b],
        [["org.gnome.nautilus", "nautilus", "thunar", "pcmanfm"], 0xf024b],
        [["spotify", "mpv", "vlc", "org.gnome.totem"], 0xf075a],
        [["steam", "heroic", "lutris"], 0xf04d3],
        [["obsidian"], 0xf0219],
        [["discord", "vesktop"], 0xf066f],
        [["org.telegram.desktop", "telegram"], 0xf2c6],
        [["libreoffice", "onlyoffice"], 0xf0219],
        [["gimp", "org.inkscape.inkscape", "krita"], 0xf03e]
    ]

    function claseDe(t) {
        if (!t) return "";
        const o = t.lastIpcObject || {};
        return String(o.class || o.initialClass || (t.wayland ? t.wayland.appId : "") || "").toLowerCase();
    }

    function app(t) {
        const c = claseDe(t);
        if (!c) return ventana;
        for (const [nombres, cp] of apps)
            if (nombres.some(n => c === n || c.startsWith(n + "-") || c.startsWith(n + ".")))
                return g(cp);
        return ventana;
    }

    function wifi(senal) {
        return g(senal > 75 ? 0xf0928 : senal > 50 ? 0xf0925 : senal > 25 ? 0xf0922 : 0xf091f)
    }

    function volumen(v, mudo) {
        return g(mudo ? 0xf075f : v > 0.66 ? 0xf057e : v > 0.33 ? 0xf0580 : 0xf057f)
    }

    function bateria(pct, carga) {
        if (carga) return g(pct >= 99 ? 0xf0085 : 0xf0084);
        if (pct <= 10) return g(0xf0083);
        if (pct >= 95) return g(0xf0079);
        return g(0xf007a + Math.min(8, Math.max(0, Math.floor(pct / 10) - 1)));
    }

    // ── música ──
    readonly property string play: g(0xf040a)
    readonly property string pausa: g(0xf03e4)
    readonly property string siguiente: g(0xf04ad)
    readonly property string anterior: g(0xf04ae)
    readonly property string musica: g(0xf075a)
    readonly property string peli: g(0xf0381)
    readonly property string letra: g(0xf0f8d)
    readonly property string eq: g(0xf00ec)

    // ── tiempo ──
    readonly property string gota: g(0xf058c)
    readonly property string viento: g(0xf059d)
    readonly property string amanecer: g(0xf059c)
    readonly property string ocaso: g(0xf059b)
    readonly property string izquierda: g(0xf0141)
    readonly property string derecha: g(0xf0142)
    // Código WMO de Open-Meteo → icono (de día o de noche).
    function tiempo(codigo, dia) {
        const c = codigo;
        if (c === 0) return g(dia ? 0xf0599 : 0xf0594);
        if (c <= 2) return g(dia ? 0xf0595 : 0xf0f31);
        if (c === 3) return g(0xf0590);
        if (c <= 48) return g(0xf0591);
        if (c <= 57) return g(0xf0f33);
        if (c <= 67 || (c >= 80 && c <= 81)) return g(0xf0597);
        if (c === 82) return g(0xf0596);
        if (c <= 77 || (c >= 85 && c <= 86)) return g(0xf0598);
        return g(0xf0593);
    }
}
