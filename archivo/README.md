# Archivo

Material retirado de ZerØLayer que se conserva por si quieres volver a usarlo.

## v0.5-temas

Los siete temas ZERØ hasta la versión 0.5.2 (Frost, Corp, Neon, Phosphor, Amber, Void y Mono): paletas, fondos HUD, iconos de carpeta y su generador `generar.py`. Se retiraron en la 0.6.0, cuando la familia pasó al estilo halftone / TTY (`modules/theme/halftone.py`).

Para volver a instalar uno a mano:

```bash
cp -r archivo/v0.5-temas/themes/zero-corp ~/.config/omarchy/themes/
mkdir -p ~/.config/omarchy/themes/zero-corp/backgrounds
cp archivo/v0.5-temas/fondos/zero-corp/zero-corp-2560x1440.png ~/.config/omarchy/themes/zero-corp/backgrounds/
omarchy-theme-set zero-corp
```
