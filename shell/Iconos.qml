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
    readonly property string ventana: g(0xf05b2)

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
}
