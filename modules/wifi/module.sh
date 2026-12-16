#!/usr/bin/env bash
# Wifi de ZerØLayer: un plugin de barra del shell de Omarchy (zerolayer.wifi), escrito desde
# cero, en estilo ZERØ Dot: redes con la señal en puntos, la clave en la misma fila,
# desconectar, olvidar, wifi on/off y buscar. Usa NetworkManager (nmcli).
# Al instalarlo ocupa el sitio de omarchy.network en la barra (o va a la derecha si no estaba)
# y al desinstalarlo devuelve omarchy.network a ese mismo sitio, tal como estaba.
# Se puede usar sin el resto de ZerØLayer (ver README).
source "$ZL_ROOT/lib/plugin.sh"

MODULE_DESC="Wifi ZERØ Dot en la barra de Omarchy (redes en puntos, clave en línea; NetworkManager)"
MODULE_DEFAULT=0
WIFI_ID="zerolayer.wifi"

module_check() {
  command -v omarchy-plugin-enable >/dev/null && command -v omarchy-shell >/dev/null ||
    { echo "hace falta Omarchy con el shell de plugins (omarchy-plugin-enable)"; return 1; }
  command -v nmcli >/dev/null || { echo "falta nmcli (NetworkManager)"; return 1; }
  command -v jq >/dev/null || { echo "falta jq"; return 1; }
  omarchy-plugin-validate "$MODULE_DIR" >/dev/null 2>&1 ||
    { echo "el plugin no pasa omarchy-plugin-validate (¿versión de Omarchy distinta?)"; return 1; }
}

module_apply() {
  zl_plugin_instalar wifi "$WIFI_ID" "$MODULE_DIR"
  [[ $ZL_DRY_RUN == 1 ]] && return 0
  zl_plugin_activar "$WIFI_ID" right || return 1
  zl_plugin_ocupar wifi "$WIFI_ID" omarchy.network
  zl_ok "Wifi activo: $WIFI_ID"
  zl_dim "  Atajo opcional: omarchy-shell $WIFI_ID toggle"
}

module_revert() {
  zl_plugin_quitar wifi "$WIFI_ID" omarchy.network
}
