"""Genera la familia ZERØ Dot de ZerØLayer: paletas, iconos de carpeta, fondos, logo y vistas previas.

Estilo: halftone + TTY. El emblema es el Ø en trama de puntos de zero-dots.json, que reproduce
punto a punto la imagen original (rejilla de 25 x 31, dos tamaños de punto). Se dibuja en
vectorial a cualquier resolución, así que el logo de cada tema es exactamente el mismo, en su color.

Uso (desde la raíz del repo, sin instalar nada global):
    uv run --with pillow modules/theme/halftone.py               # todo
    uv run --with pillow modules/theme/halftone.py zero-dot      # un tema
    uv run --with pillow modules/theme/halftone.py --solo-datos  # solo colors.toml, zerolayer.toml e iconos
    uv run --with pillow modules/theme/halftone.py --arranque    # solo modules/boot/zero-logo.png

Salida, junto a este archivo:
    themes/<id>/   colors.toml, icons.theme, zerolayer.toml, preview.png (y light.mode en los claros)
    fondos/<id>/   <id>-<ancho>x<alto>.png en las resoluciones de TAMANOS
    icons/Zero-<X>/ iconos de carpeta en los colores del tema
    logo/          zero-dots.svg, zero-dots-<tam>.png (blanco sobre transparente) y zero-dots.txt (ASCII)
    ../boot/zero-logo.png  el Ø a píxel exacto para el arranque (lo colorea boot-sync con el acento)
"""
import json
import os
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
TAMANOS = [(1920, 1200), (1920, 1080), (2560, 1440), (2560, 1600), (3440, 1440), (3840, 2160)]
REJILLA = json.load(open(os.path.join(AQUI, "zero-dots.json")))["rejilla"]
COLS, FILAS = len(REJILLA[0]), len(REJILLA)
# Radios relativos al paso de la rejilla, medidos en la imagen original (7,04 y 3,74 px con paso 23,27).
R_GRANDE, R_PEQUENO = 0.303, 0.161
# Alto del Ø respecto al alto de la pantalla.
ALTO_LOGO = 0.24

def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mezcla(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def hexa(c):
    return "#%02x%02x%02x" % c


# ───────────────────────── paletas ─────────────────────────
# tinta = color de los puntos del logo; el resto sigue las claves de Omarchy (colors.toml)
# más los extras ZERØ que lee theme.json.
BASE_ANSI_OSCURO = dict(
    red="#e0707a", yellow="#d9c27c", orange="#dc9a6c", green="#93c89c", cyan="#8ccad0", blue="#8eaadc", magenta="#b99be0", brown="#9a8268",
    bright_red="#f08e96", bright_yellow="#eedb9c", bright_green="#b0deb8", bright_cyan="#ade0e4", bright_blue="#adc4ec", bright_magenta="#d2b8f0",
)


def oscuro(tid, nombre, tinta, idea, fondo="#000000", tinte=None, yaru="Yaru", icono=None, **extra):
    """Tema oscuro de la familia: negro, grises neutros y la tinta como único acento."""
    tinte = tinte or tinta
    t = dict(
        nombre=nombre, idea=idea, modo="dark", tinta=tinta, yaru=yaru, icono=icono or "Zero-" + tid.split("-")[-1].capitalize(),
        background=fondo, dark_background=fondo, darker_background=fondo,
        lighter_background=mezcla_hex(fondo, tinte, 0.06),
        foreground="#cfcfcf", dark_foreground="#6e6e6e", light_foreground="#e4e4e4", bright_foreground="#ffffff",
        accent=tinta, selection=mezcla_hex(fondo, tinte, 0.22), muted="#4a4a4a",
        hyprland_active_border=tinta, hyprland_inactive_border=mezcla_hex(fondo, tinte, 0.12),
        superficie=mezcla_hex(fondo, tinte, 0.06), borde=mezcla_hex(fondo, tinte, 0.16), tenue="#6e6e6e",
        acento2=mezcla_hex(tinta, "#000000", 0.35), ok="#93c89c", aviso="#d9c27c", peligro="#e0707a",
    )
    t.update(BASE_ANSI_OSCURO)
    t.update(extra)
    return t


def mezcla_hex(a, b, k):
    return hexa(mezcla(rgb(a), rgb(b), k))


TEMAS = {
    "zero-dot": oscuro("zero-dot", "ZERØ Dot", "#f2f2f2", "Negro puro y puntos blancos: el Ø en trama, sin color.", tinte="#ffffff", icono="Zero-Dot"),
    "zero-dot-green": oscuro("zero-dot-green", "ZERØ Dot Green", "#8dffa8", "Halftone sobre negro con tinta de fósforo verde.",
                             fondo="#010402", yaru="Yaru-sage", icono="Zero-DotGreen", green="#8dffa8", bright_green="#b4ffc6"),
    "zero-dot-amber": oscuro("zero-dot-amber", "ZERØ Dot Amber", "#ffb547", "Halftone sobre negro con tinta ámbar de monitor antiguo.",
                             fondo="#040201", yaru="Yaru-yellow", icono="Zero-DotAmber", yellow="#ffc56a", bright_yellow="#ffd796"),
    "zero-dot-ice": oscuro("zero-dot-ice", "ZERØ Dot Ice", "#9cc9ff", "Halftone sobre negro con tinta azul hielo (el Frost, en minimal).",
                           fondo="#010207", yaru="Yaru-blue", icono="Zero-DotIce", blue="#9cc9ff", bright_blue="#c0dcff"),
    "zero-dot-red": oscuro("zero-dot-red", "ZERØ Dot Red", "#ff4a4a", "Halftone sobre negro con tinta rojo señal.",
                           fondo="#040101", yaru="Yaru-red", icono="Zero-DotRed", red="#ff5a5a", bright_red="#ff8080"),
    "zero-dot-paper": dict(
        nombre="ZERØ Dot Paper", idea="Papel hueso y puntos de tinta negra; el rojo, solo para errores.", modo="light", tinta="#141414",
        yaru="Yaru", icono="Zero-DotPaper",
        background="#ecE9e1".lower(), dark_background="#e2ded4", darker_background="#d8d3c7", lighter_background="#f4f2ec",
        foreground="#1a1a1a", dark_foreground="#6b675e", light_foreground="#2a2a2a", bright_foreground="#000000",
        accent="#141414", selection="#cfc9bb", muted="#9a958a",
        red="#b3261e", yellow="#8a6d00", orange="#a5521c", green="#2f6b3a", cyan="#1f6670", blue="#2a4f8a", magenta="#6b3f8a", brown="#6b4f32",
        bright_red="#d0342b", bright_yellow="#a78700", bright_green="#3d8a4b", bright_cyan="#2a8290", bright_blue="#3866ad", bright_magenta="#8652ad",
        hyprland_active_border="#141414", hyprland_inactive_border="#c9c3b5",
        superficie="#f4f2ec", borde="#cfc9bb", tenue="#6b675e", acento2="#4a4a4a", ok="#2f6b3a", aviso="#8a6d00", peligro="#b3261e",
    ),
}
CLAVES_OMARCHY = ["accent", "selection", "muted", "background", "dark_background", "darker_background", "lighter_background",
                  "foreground", "dark_foreground", "light_foreground", "bright_foreground",
                  "red", "yellow", "orange", "green", "cyan", "blue", "magenta", "brown",
                  "bright_red", "bright_yellow", "bright_green", "bright_cyan", "bright_blue", "bright_magenta",
                  "hyprland_active_border", "hyprland_inactive_border"]
CLAVES_ZERO = ["superficie", "borde", "tenue", "acento2", "ok", "aviso", "peligro"]
MONO = "DepartureMono Nerd Font"


def buscar_fuente(rutas, patron):
    for r in rutas:
        r = os.path.expanduser(r)
        if os.path.exists(r):
            return r
    try:
        r = subprocess.run(["fc-match", "-f", "%{file}", patron], capture_output=True, text=True).stdout.strip()
        if r:
            return r
    except OSError:
        pass
    sys.exit(f"Falta la fuente «{patron}»")


F_MONO = buscar_fuente(["~/.local/share/fonts/DepartureMono/DepartureMonoNerdFontMono-Regular.otf"], "DepartureMono Nerd Font Mono")


def fuente(size):
    return ImageFont.truetype(F_MONO, max(6, int(size)))


# ───────────────────────── el Ø en puntos ─────────────────────────
def puntos():
    """(columna, fila, radio relativo) de cada punto del emblema."""
    for f, fila in enumerate(REJILLA):
        for c, ch in enumerate(fila):
            if ch in "Oo":
                yield c, f, R_GRANDE if ch == "O" else R_PEQUENO


def dibujar_logo(d, cx, cy, alto, color, ss=1):
    """Dibuja el Ø centrado en (cx, cy) con `alto` px de alto (coordenadas ya multiplicadas por ss)."""
    paso = alto / FILAS
    x0 = cx - paso * (COLS - 1) / 2
    y0 = cy - paso * (FILAS - 1) / 2
    for c, f, r in puntos():
        x, y, rr = x0 + c * paso, y0 + f * paso, r * paso
        d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=color)


def lienzo_logo(W, H, fondo, tinta, alto, cx=None, cy=None, ss=4):
    """Imagen W x H con el Ø suavizado (se dibuja a ss aumentos y se reduce)."""
    cx = W / 2 if cx is None else cx
    cy = H / 2 if cy is None else cy
    m = int(alto / FILAS * 1.2) + 4
    caja = (int(cx - alto * COLS / FILAS / 2) - m, int(cy - alto / 2) - m, int(cx + alto * COLS / FILAS / 2) + m, int(cy + alto / 2) + m)
    w, h = caja[2] - caja[0], caja[3] - caja[1]
    big = Image.new("RGB", (w * ss, h * ss), rgb(fondo))
    dibujar_logo(ImageDraw.Draw(big), (cx - caja[0]) * ss, (cy - caja[1]) * ss, alto * ss, rgb(tinta))
    img = Image.new("RGB", (W, H), rgb(fondo))
    img.paste(big.resize((w, h), Image.LANCZOS), caja[:2])
    return img


def fondo(W, H, t):
    """Fondo de escritorio: solo el Ø en el centro, nada más."""
    return lienzo_logo(W, H, t["background"], t["tinta"], H * ALTO_LOGO)


# ───────────────────────── datos del tema ─────────────────────────
ICONO_SVG = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48">'
             '<path fill="none" stroke="{tinta}" stroke-width="2" d="M5 13a3 3 0 0 1 3-3h11l4 4h17a3 3 0 0 1 3 3v20a3 3 0 0 1-3 3H8a3 3 0 0 1-3-3z"/>'
             '<path fill="{relleno}" d="M5 19h38v18a3 3 0 0 1-3 3H8a3 3 0 0 1-3-3z"/>{marca}</svg>')
# Marca de cada carpeta: puntos en trama (columnas, filas) dentro de la parte frontal.
MARCAS = {"folder": [], "folder-documents": [(0, 0), (1, 0), (2, 0), (3, 0), (0, 1), (1, 1), (2, 1)],
          "folder-download": [(1, 0), (1, 1), (0, 1), (2, 1), (1, 2)], "folder-pictures": [(0, 2), (1, 1), (2, 2), (3, 1), (3, 2)],
          "folder-music": [(2, 0), (2, 1), (2, 2), (1, 2), (3, 0)], "folder-videos": [(1, 0), (1, 1), (1, 2), (2, 1)],
          "user-home": [(1, 0), (0, 1), (1, 1), (2, 1), (0, 2), (2, 2)], "user-desktop": [(0, 0), (1, 0), (2, 0), (3, 0), (0, 1), (3, 1), (1, 2), (2, 2)]}


def escribir_datos(tid, t):
    dst = os.path.join(AQUI, "themes", tid)
    os.makedirs(dst, exist_ok=True)
    with open(os.path.join(dst, "colors.toml"), "w") as f:
        f.write(f"# {t['nombre']} · familia ZERØ Dot de ZerØLayer (generado por modules/theme/halftone.py)\n")
        f.write(f'mode = "{t["modo"]}"\n')
        for k in CLAVES_OMARCHY:
            f.write(f'{k} = "{t[k]}"\n')
    luz = os.path.join(dst, "light.mode")
    if t["modo"] == "light":
        open(luz, "w").close()
    elif os.path.exists(luz):
        os.remove(luz)
    with open(os.path.join(dst, "icons.theme"), "w") as f:
        f.write(t["icono"])
    with open(os.path.join(dst, "zerolayer.toml"), "w") as f:
        f.write("# Metadatos ZERØ: los lee el hook de ZerØLayer para escribir ~/.config/zerolayer/theme.json\n")
        f.write(f'id = "{tid}"\nnombre = "{t["nombre"]}"\nfamilia = "dot"\nglifo = "Ø"\nkanji = "零"\nidea = "{t["idea"]}"\n\n[colores]\n')
        for k in CLAVES_ZERO:
            f.write(f'{k} = "{t[k]}"\n')
        f.write(f'tinta = "{t["tinta"]}"\n')
        f.write(f'\n[fuentes]\nsans = "{MONO}"\nmono = "{MONO}"\n')
    idir = os.path.join(AQUI, "icons", t["icono"])
    os.makedirs(os.path.join(idir, "scalable", "places"), exist_ok=True)
    with open(os.path.join(idir, "index.theme"), "w") as f:
        f.write(f"[Icon Theme]\nName={t['icono']}\nComment=Iconos de carpeta {t['nombre']} (ZerØLayer)\n"
                f"Inherits={t['yaru']},breeze-dark,hicolor\nDirectories=scalable/places\n\n"
                "[scalable/places]\nSize=48\nMinSize=16\nMaxSize=256\nType=Scalable\nContext=Places\n")
    relleno = t["selection"]
    for nombre, celdas in MARCAS.items():
        marca = "".join(f'<circle cx="{17 + c * 4.6:.1f}" cy="{25 + f * 4.6:.1f}" r="1.6" fill="{t["tinta"]}"/>' for c, f in celdas)
        with open(os.path.join(idir, "scalable", "places", nombre + ".svg"), "w") as f:
            f.write(ICONO_SVG.format(tinta=t["tinta"], relleno=relleno, marca=marca))


def vista_previa(tid, t, img_fondo):
    """preview.png para el selector de Omarchy: el fondo y una caja TTY con la paleta."""
    W, H = 1280, 720
    img = img_fondo.resize((W, H), Image.LANCZOS)
    d = ImageDraw.Draw(img)
    f = fuente(22)
    x0, y0, x1, y1 = 48, 440, 520, 668
    d.rectangle([x0, y0, x1, y1], fill=rgb(t["background"]), outline=rgb(t["tinta"]), width=2)
    d.rectangle([x0 + 18, y0 - 12, x0 + 40 + d.textlength(t["nombre"], font=f), y0 + 12], fill=rgb(t["background"]))
    d.text((x0 + 28, y0 - 11), t["nombre"], font=f, fill=rgb(t["tinta"]))
    d.text((x0 + 22, y0 + 30), "$ zerolayer theme " + tid.removeprefix("zero-"), font=f, fill=rgb(t["foreground"]))
    d.text((x0 + 22, y0 + 62), "> aplicado", font=f, fill=rgb(t["green"]))
    for i, k in enumerate(["red", "yellow", "green", "cyan", "blue", "magenta", "tinta", "foreground"]):
        cx, cy = x0 + 40 + i * 54, y0 + 128
        d.ellipse([cx - 16, cy - 16, cx + 16, cy + 16], fill=rgb(t[k]))
    d.text((x0 + 22, y0 + 170), f"tinta {t['tinta']}  fondo {t['background']}", font=f, fill=rgb(t["dark_foreground"]))
    img.save(os.path.join(AQUI, "themes", tid, "preview.png"), optimize=True)


def logos():
    """Logo suelto para el arranque, la pantalla de bloqueo y la terminal."""
    out = os.path.join(AQUI, "logo")
    os.makedirs(out, exist_ok=True)
    for alto in (128, 256, 512):
        ss = 4
        W = int(alto * COLS / FILAS) + 8
        big = Image.new("RGBA", (W * ss, (alto + 8) * ss), (0, 0, 0, 0))
        dibujar_logo(ImageDraw.Draw(big), W * ss / 2, (alto + 8) * ss / 2, alto * ss, (255, 255, 255, 255))
        big.resize((W, alto + 8), Image.LANCZOS).save(os.path.join(out, f"zero-dots-{alto}.png"), optimize=True)
    paso = 10
    circ = "".join(f'<circle cx="{c * paso + 5}" cy="{f * paso + 5}" r="{r * paso:.2f}"/>' for c, f, r in puntos())
    with open(os.path.join(out, "zero-dots.svg"), "w") as f:
        f.write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {COLS * paso} {FILAS * paso}" fill="currentColor">{circ}</svg>\n')
    # ASCII: dos caracteres por columna para compensar que las celdas de la terminal son altas.
    with open(os.path.join(out, "zero-dots.txt"), "w") as f:
        for fila in REJILLA:
            f.write("".join({"O": "● ", "o": "· "}.get(ch, "  ") for ch in fila).rstrip() + "\n")


def logo_arranque(paso=14, grande=8, pequeno=4, margen=1):
    """El Ø a píxel exacto, sin suavizado: cada punto es un octógono de píxeles enteros
    (los mismos que dibuja la pantalla de bloqueo), blanco sobre transparente. Las pantallas
    de arranque lo muestran a su tamaño, sin reescalar, así que no se emborrona."""
    W, H = (COLS + 2 * margen) * paso, (FILAS + 2 * margen) * paso
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    blanco = (255, 255, 255, 255)
    for c, f, r in puntos():
        s = grande if r == R_GRANDE else pequeno
        k = 2 if s >= 8 else 1
        x = (c + margen) * paso + (paso - s) // 2
        y = (f + margen) * paso + (paso - s) // 2
        d.rectangle([x, y + k, x + s - 1, y + s - 1 - k], fill=blanco)
        d.rectangle([x + k, y, x + s - 1 - k, y + s - 1], fill=blanco)
    img.save(os.path.join(AQUI, "..", "boot", "zero-logo.png"), optimize=True)


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    solo_datos = "--solo-datos" in sys.argv
    if "--arranque" in sys.argv:
        logo_arranque()
        return
    ids = args or list(TEMAS)
    logos()
    for tid in ids:
        t = TEMAS[tid]
        escribir_datos(tid, t)
        if solo_datos:
            continue
        os.makedirs(os.path.join(AQUI, "fondos", tid), exist_ok=True)
        for (W, H) in TAMANOS:
            im = fondo(W, H, t)
            im.save(os.path.join(AQUI, "fondos", tid, f"{tid}-{W}x{H}.png"), optimize=True)
            if (W, H) == (1920, 1080):
                vista_previa(tid, t, im)
        print("ok", tid, flush=True)


if __name__ == "__main__":
    main()
