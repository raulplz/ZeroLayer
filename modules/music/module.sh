#!/usr/bin/env bash
# Música de ZerØLayer: un plugin de barra del shell de Omarchy (zerolayer.music), escrito desde
# cero, en estilo ZERØ Dot: lo que suena (MPRIS) con portada pixelada, controles, progreso,
# letra sincronizada de LRCLIB y ecualizador de 10 bandas sobre EasyEffects.
# El ecualizador usa shell/eq.py y shell/lanzar.sh, que se copian dentro del plugin al instalar.
# Se puede usar sin el resto de ZerØLayer (ver README).

MODULE_DESC="Música ZERØ Dot en la barra de Omarchy (portada, letra sincronizada, ecualizador en puntos)"
MODULE_DEFAULT=0

MUSIC_ID="zerolayer.music"
PLUGINS_DIR="${ZEROLAYER_PLUGINS_DIR:-$HOME/.config/omarchy/plugins}"
MUSIC_DST="$PLUGINS_DIR/$MUSIC_ID"
SHELL_JSON="${OMARCHY_SHELL_JSON:-$HOME/.config/omarchy/shell.json}"

music_en_barra() {
  [[ -f $SHELL_JSON ]] && jq -e --arg id "$MUSIC_ID" '[.bar.layout // {} | .[][] | .id] | index($id) != null' "$SHELL_JSON" >/dev/null 2>&1
}

module_check() {
  command -v omarchy-plugin-enable >/dev/null && command -v omarchy-shell >/dev/null ||
    { echo "hace falta Omarchy con el shell de plugins (omarchy-plugin-enable)"; return 1; }
  command -v jq >/dev/null || { echo "falta jq"; return 1; }
  [[ -f $ZL_ROOT/shell/eq.py && -f $ZL_ROOT/shell/lanzar.sh ]] || { echo "faltan shell/eq.py o shell/lanzar.sh"; return 1; }
  omarchy-plugin-validate "$MODULE_DIR" >/dev/null 2>&1 ||
    { echo "el plugin no pasa omarchy-plugin-validate (¿versión de Omarchy distinta?)"; return 1; }
}

module_apply() {
  if [[ -d $MUSIC_DST ]]; then
    zl_run cp -a "$MUSIC_DST" "$MUSIC_DST.bak-$(date +%F-%H%M%S)"
  fi
  zl_run mkdir -p "$MUSIC_DST/i18n"
  zl_run install -m 0644 "$MODULE_DIR/manifest.json" "$MODULE_DIR/Panel.qml" "$MODULE_DIR/Player.qml" "$MUSIC_DST/"
  zl_run install -m 0644 "$MODULE_DIR"/i18n/*.json "$MUSIC_DST/i18n/"
  zl_run install -m 0755 "$ZL_ROOT/shell/eq.py" "$ZL_ROOT/shell/lanzar.sh" "$MUSIC_DST/"
  [[ $ZL_DRY_RUN == 1 ]] && return 0
  omarchy-shell shell rescanPlugins >/dev/null 2>&1 || true
  omarchy-plugin-enable "$MUSIC_ID" >/dev/null || { zl_err "No se pudo activar $MUSIC_ID"; return 1; }
  if ! music_en_barra; then
    zl_backup music "$SHELL_JSON"
    omarchy bar put "$MUSIC_ID" --section right >/dev/null 2>&1 || zl_warn "No pude poner $MUSIC_ID en la barra"
  fi
  command -v easyeffects >/dev/null || zl_dim "  Sin EasyEffects no sale la pestaña del ecualizador."
  zl_ok "Música activa: $MUSIC_ID"
  zl_dim "  Atajo opcional: omarchy-shell $MUSIC_ID toggle · sin letras: omarchy bar set $MUSIC_ID lyrics false --json"
}

module_revert() {
  if [[ $ZL_DRY_RUN != 1 && -f $SHELL_JSON ]] && music_en_barra; then
    local tmp; tmp=$(mktemp)
    jq --arg id "$MUSIC_ID" '.bar.layout |= with_entries(.value |= map(select(.id != $id)))' \
      "$SHELL_JSON" >"$tmp" && mv "$tmp" "$SHELL_JSON" || rm -f "$tmp"
  fi
  [[ $ZL_DRY_RUN == 1 ]] || omarchy-plugin-disable "$MUSIC_ID" >/dev/null 2>&1 || true
  zl_run rm -rf "$MUSIC_DST"
}
