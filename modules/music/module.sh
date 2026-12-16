#!/usr/bin/env bash
# Música de ZerØLayer: un plugin de barra del shell de Omarchy (zerolayer.music), escrito desde
# cero, en estilo ZERØ Dot: lo que suena (MPRIS) con portada pixelada, controles, progreso,
# letra sincronizada de LRCLIB y ecualizador de 10 bandas sobre EasyEffects.
# El ecualizador usa shell/eq.py y shell/lanzar.sh, que se copian dentro del plugin al instalar.
# Se puede usar sin el resto de ZerØLayer (ver README).
source "$ZL_ROOT/lib/plugin.sh"

MODULE_DESC="Música ZERØ Dot en la barra de Omarchy (portada, letra sincronizada, ecualizador en puntos)"
MODULE_DEFAULT=0
MUSIC_ID="zerolayer.music"

module_check() {
  command -v omarchy-plugin-enable >/dev/null && command -v omarchy-shell >/dev/null ||
    { echo "hace falta Omarchy con el shell de plugins (omarchy-plugin-enable)"; return 1; }
  command -v jq >/dev/null || { echo "falta jq"; return 1; }
  [[ -f $ZL_ROOT/shell/eq.py && -f $ZL_ROOT/shell/lanzar.sh ]] || { echo "faltan shell/eq.py o shell/lanzar.sh"; return 1; }
  omarchy-plugin-validate "$MODULE_DIR" >/dev/null 2>&1 ||
    { echo "el plugin no pasa omarchy-plugin-validate (¿versión de Omarchy distinta?)"; return 1; }
}

module_apply() {
  zl_plugin_instalar music "$MUSIC_ID" "$MODULE_DIR"
  zl_run install -m 0755 "$ZL_ROOT/shell/eq.py" "$ZL_ROOT/shell/lanzar.sh" \
    "${ZEROLAYER_PLUGINS_DIR:-$HOME/.config/omarchy/plugins}/$MUSIC_ID/"
  [[ $ZL_DRY_RUN == 1 ]] && return 0
  zl_plugin_activar "$MUSIC_ID" right || return 1
  command -v easyeffects >/dev/null || zl_dim "  Sin EasyEffects no sale la pestaña del ecualizador."
  zl_ok "Música activa: $MUSIC_ID"
  zl_dim "  Atajo opcional: omarchy-shell $MUSIC_ID toggle · sin letras: omarchy bar set $MUSIC_ID lyrics false --json"
}

module_revert() {
  zl_plugin_quitar music "$MUSIC_ID"
}
