#!/usr/bin/env bash
# Reloj de ZerØLayer: un plugin de barra del shell de Omarchy (zerolayer.clock), escrito desde
# cero, en estilo ZERØ Dot: la hora en la barra y, al pulsarla, el tiempo (Open-Meteo) y el
# calendario del mes.
# Al instalarlo ocupa el sitio de omarchy.clock (con su mismo formato) y, si ZerØLayer ya tiene
# una ubicación en ~/.config/zerolayer/shell.json, se la pasa al widget. Al desinstalarlo vuelve
# la entrada de omarchy.clock tal como estaba.
# Se puede usar sin el resto de ZerØLayer (ver README).
source "$ZL_ROOT/lib/plugin.sh"

MODULE_DESC="Reloj ZERØ Dot en la barra de Omarchy (tiempo de Open-Meteo y calendario)"
MODULE_DEFAULT=0
CLOCK_ID="zerolayer.clock"
ZL_SHELL_JSON="${XDG_CONFIG_HOME:-$HOME/.config}/zerolayer/shell.json"

module_check() {
  command -v omarchy-plugin-enable >/dev/null && command -v omarchy-shell >/dev/null ||
    { echo "hace falta Omarchy con el shell de plugins (omarchy-plugin-enable)"; return 1; }
  command -v jq >/dev/null || { echo "falta jq"; return 1; }
  omarchy-plugin-validate "$MODULE_DIR" >/dev/null 2>&1 ||
    { echo "el plugin no pasa omarchy-plugin-validate (¿versión de Omarchy distinta?)"; return 1; }
}

module_apply() {
  zl_plugin_instalar clock "$CLOCK_ID" "$MODULE_DIR"
  [[ $ZL_DRY_RUN == 1 ]] && return 0
  # Lo que se lleva el widget: el formato de omarchy.clock y la ubicación de ZerØLayer, si las hay.
  local extra='{}' suyo
  suyo=$(zl_bar_entrada omarchy.clock)
  [[ -n $suyo ]] && extra=$(jq -c '{format, weekStartDay} | with_entries(select(.value != null))' <<<"$suyo")
  if [[ -f $ZL_SHELL_JSON ]]; then
    extra=$(jq -c --argjson x "$extra" '$x + (.ubicacion // {}
      | {lat: (.lat | numbers), lon: (.lon | numbers), city: (.ciudad | strings)}
      | with_entries(select(.value != null)))' "$ZL_SHELL_JSON" 2>/dev/null) || extra='{}'
  fi
  zl_plugin_activar "$CLOCK_ID" center || return 1
  zl_plugin_ocupar clock "$CLOCK_ID" omarchy.clock "$extra"
  zl_ok "Reloj activo: $CLOCK_ID"
  jq -e 'has("lat")' <<<"$extra" >/dev/null ||
    zl_dim "  Para el tiempo: omarchy bar set $CLOCK_ID lat <lat> --json · lon <lon> --json · city <nombre>"
  zl_dim "  Atajo opcional: omarchy-shell $CLOCK_ID toggle"
}

module_revert() {
  zl_plugin_quitar clock "$CLOCK_ID" omarchy.clock
}
