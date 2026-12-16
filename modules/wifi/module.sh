#!/usr/bin/env bash
# Wifi de ZerØLayer: un plugin de barra del shell de Omarchy (zerolayer.wifi), escrito desde
# cero, en estilo ZERØ Dot: redes con la señal en puntos, la clave en la misma fila,
# desconectar, olvidar, wifi on/off y buscar. Usa NetworkManager (nmcli).
# Al instalarlo ocupa el sitio de omarchy.network en la barra (o va a la derecha si no estaba)
# y al desinstalarlo devuelve omarchy.network a ese mismo sitio.
# Se puede usar sin el resto de ZerØLayer: basta con copiar esta carpeta a
# ~/.config/omarchy/plugins/zerolayer.wifi y activarla (ver README).

MODULE_DESC="Wifi ZERØ Dot en la barra de Omarchy (redes en puntos, clave en línea; NetworkManager)"
MODULE_DEFAULT=0

WIFI_ID="zerolayer.wifi"
PLUGINS_DIR="${ZEROLAYER_PLUGINS_DIR:-$HOME/.config/omarchy/plugins}"
WIFI_DST="$PLUGINS_DIR/$WIFI_ID"
SHELL_JSON="${OMARCHY_SHELL_JSON:-$HOME/.config/omarchy/shell.json}"

# Sección e índice de un widget en la barra («right 4»), o nada si no está.
sitio() {
  [[ -f $SHELL_JSON ]] || return 0
  jq -r --arg id "$1" '.bar.layout // {} | to_entries[] | .key as $s
    | (.value | to_entries[] | select(.value.id == $id) | "\($s) \(.key)")' "$SHELL_JSON" 2>/dev/null | head -1
}

module_check() {
  command -v omarchy-plugin-enable >/dev/null && command -v omarchy-shell >/dev/null ||
    { echo "hace falta Omarchy con el shell de plugins (omarchy-plugin-enable)"; return 1; }
  command -v nmcli >/dev/null || { echo "falta nmcli (NetworkManager)"; return 1; }
  command -v jq >/dev/null || { echo "falta jq"; return 1; }
  omarchy-plugin-validate "$MODULE_DIR" >/dev/null 2>&1 ||
    { echo "el plugin no pasa omarchy-plugin-validate (¿versión de Omarchy distinta?)"; return 1; }
}

module_apply() {
  if [[ -d $WIFI_DST ]]; then
    zl_run cp -a "$WIFI_DST" "$WIFI_DST.bak-$(date +%F-%H%M%S)"
  fi
  zl_run mkdir -p "$WIFI_DST/i18n"
  zl_run install -m 0644 "$MODULE_DIR/manifest.json" "$MODULE_DIR/Panel.qml" "$MODULE_DIR/Nm.qml" "$WIFI_DST/"
  zl_run install -m 0644 "$MODULE_DIR"/i18n/*.json "$WIFI_DST/i18n/"
  [[ $ZL_DRY_RUN == 1 ]] && return 0
  omarchy-shell shell rescanPlugins >/dev/null 2>&1 || true
  omarchy-plugin-enable "$WIFI_ID" >/dev/null || { zl_err "No se pudo activar $WIFI_ID"; return 1; }

  # En la barra: en el sitio de omarchy.network si estaba; si no, a la derecha.
  local antes; antes=$(sitio omarchy.network)
  [[ -n $antes ]] && zl_state_set wifi sitio_network "$antes"
  if [[ -z $(sitio "$WIFI_ID") ]]; then
    if [[ -n $antes ]]; then
      zl_backup wifi "$SHELL_JSON"
      local tmp; tmp=$(mktemp)
      jq --arg s "${antes% *}" --argjson i "${antes#* }" --arg id "$WIFI_ID" \
        '.bar.layout[$s][$i] = { id: $id }' "$SHELL_JSON" >"$tmp" && mv "$tmp" "$SHELL_JSON" ||
        { rm -f "$tmp"; zl_warn "No pude cambiar omarchy.network por $WIFI_ID en la barra"; }
    else
      omarchy bar put "$WIFI_ID" --section right >/dev/null 2>&1 || zl_warn "No pude poner $WIFI_ID en la barra"
    fi
  fi
  zl_ok "Wifi activo: $WIFI_ID${antes:+ (en el sitio de omarchy.network)}"
  zl_dim "  Atajo opcional: omarchy-shell $WIFI_ID toggle"
}

module_revert() {
  local antes; antes=$(zl_state_get wifi sitio_network)
  if [[ $ZL_DRY_RUN != 1 && -f $SHELL_JSON ]]; then
    local ahora; ahora=$(sitio "$WIFI_ID")
    if [[ -n $ahora ]]; then
      local tmp; tmp=$(mktemp)
      if [[ -n $antes && -z $(sitio omarchy.network) ]]; then
        # Vuelve omarchy.network a donde estaba el nuestro.
        jq --arg s "${ahora% *}" --argjson i "${ahora#* }" '.bar.layout[$s][$i] = { id: "omarchy.network" }' \
          "$SHELL_JSON" >"$tmp" && mv "$tmp" "$SHELL_JSON" || rm -f "$tmp"
      else
        jq --arg id "$WIFI_ID" '.bar.layout |= with_entries(.value |= map(select(.id != $id)))' \
          "$SHELL_JSON" >"$tmp" && mv "$tmp" "$SHELL_JSON" || rm -f "$tmp"
      fi
    fi
    omarchy-plugin-disable "$WIFI_ID" >/dev/null 2>&1 || true
  fi
  zl_run rm -rf "$WIFI_DST"
}
