#!/usr/bin/env bash
# Ayudas para los módulos que son plugins del shell de Omarchy (wifi, music, clock).
# omarchy-plugin-enable pasa por el shell, que coloca el widget en la barra y guarda shell.json
# por su cuenta: por eso aquí se espera a que lo haya guardado antes de tocar el archivo.

ZL_OMARCHY_SHELL_JSON="${OMARCHY_SHELL_JSON:-$HOME/.config/omarchy/shell.json}"

# Sección e índice de un widget en la barra («right 4»), o nada si no está.
zl_bar_sitio() {
  [[ -f $ZL_OMARCHY_SHELL_JSON ]] || return 0
  jq -r --arg id "$1" '.bar.layout // {} | to_entries[] | .key as $s
    | (.value | to_entries[] | select(.value.id == $id) | "\($s) \(.key)")' "$ZL_OMARCHY_SHELL_JSON" 2>/dev/null | head -1
}

# Entrada completa de un widget (JSON en una línea), o nada.
zl_bar_entrada() {
  [[ -f $ZL_OMARCHY_SHELL_JSON ]] || return 0
  jq -c --arg id "$1" 'first(.bar.layout // {} | .[][] | select(.id == $id)) // empty' "$ZL_OMARCHY_SHELL_JSON" 2>/dev/null
}

# zl_bar_jq <filtro> [args de jq…]: reescribe shell.json de una vez (el shell lo recarga solo).
zl_bar_jq() {
  local filtro=$1; shift
  local tmp; tmp=$(mktemp)
  if jq "$@" "$filtro" "$ZL_OMARCHY_SHELL_JSON" >"$tmp" && [[ -s $tmp ]]; then
    cat "$tmp" >"$ZL_OMARCHY_SHELL_JSON"; rm -f "$tmp"
  else
    rm -f "$tmp"; return 1
  fi
  sleep 0.5
}

# zl_bar_esperar <id> si|no: hasta 5 s a que el widget esté (o deje de estar) en shell.json.
zl_bar_esperar() {
  local n
  for n in $(seq 50); do
    if [[ -n $(zl_bar_sitio "$1") ]]; then [[ $2 == si ]] && return 0
    else [[ $2 == no ]] && return 0; fi
    sleep 0.1
  done
  return 1
}

# zl_plugin_instalar <módulo> <id> <origen>: copia los archivos del plugin (manifest, *.qml,
# i18n/) a ~/.config/omarchy/plugins/<id>, con copia del anterior si lo había.
zl_plugin_instalar() {
  local mod=$1 id=$2 src=$3
  local dst="${ZEROLAYER_PLUGINS_DIR:-$HOME/.config/omarchy/plugins}/$id"
  [[ -d $dst ]] && zl_run cp -a "$dst" "$dst.bak-$(date +%F-%H%M%S)"
  zl_run mkdir -p "$dst/i18n"
  zl_run install -m 0644 "$src/manifest.json" "$src"/*.qml "$dst/"
  zl_run install -m 0644 "$src"/i18n/*.json "$dst/i18n/"
}

# zl_plugin_activar <id> <sección>: lo activa y espera a que el shell lo ponga en la barra.
zl_plugin_activar() {
  local id=$1 seccion=$2
  omarchy-shell shell rescanPlugins >/dev/null 2>&1 || true
  omarchy-plugin-enable "$id" >/dev/null || { zl_err "No se pudo activar $id"; return 1; }
  zl_bar_esperar "$id" si && return 0
  omarchy bar put "$id" --section "$seccion" >/dev/null 2>&1 && zl_bar_esperar "$id" si ||
    zl_warn "No pude poner $id en la barra"
}

# zl_plugin_ocupar <módulo> <id> <id_omarchy> [extra]: pone <id> en el hueco de <id_omarchy>
# (si está en la barra) con los ajustes que ya tuviera más los de [extra] (objeto JSON), y
# guarda la entrada de <id_omarchy> para devolverla. Si no está, solo añade [extra] a <id>.
zl_plugin_ocupar() {
  local mod=$1 id=$2 suyo=$3 extra=${4:-'{}'}
  local sitio; sitio=$(zl_bar_sitio "$suyo")
  zl_backup "$mod" "$ZL_OMARCHY_SHELL_JSON"
  if [[ -z $sitio ]]; then
    [[ $extra == '{}' ]] || zl_bar_jq '.bar.layout |= with_entries(.value |= map(if .id == $id then . + $x else . end))' \
      --arg id "$id" --argjson x "$extra"
    return
  fi
  zl_state_set "$mod" entrada "$(zl_bar_entrada "$suyo")"
  zl_state_set "$mod" sitio "$sitio"
  local mio; mio=$(zl_bar_entrada "$id"); [[ -n $mio ]] || mio="{\"id\":\"$id\"}"
  zl_bar_jq '.bar.layout[$s][$i] = { id: "__zerolayer__" }
      | .bar.layout |= with_entries(.value |= map(select(.id != $id)))
      | .bar.layout |= with_entries(.value |= map(if .id == "__zerolayer__" then ($m + $x) else . end))' \
    --arg s "${sitio% *}" --argjson i "${sitio#* }" --arg id "$id" --argjson m "$mio" --argjson x "$extra" ||
    zl_warn "No pude poner $id en el sitio de $suyo"
}

# zl_plugin_quitar <módulo> <id> [id_omarchy]: lo desactiva, lo saca de la barra y devuelve
# <id_omarchy> a su hueco tal como estaba (si se guardó y no ha vuelto ya).
zl_plugin_quitar() {
  local mod=$1 id=$2 suyo=${3:-}
  local dst="${ZEROLAYER_PLUGINS_DIR:-$HOME/.config/omarchy/plugins}/$id"
  if [[ $ZL_DRY_RUN != 1 && -f $ZL_OMARCHY_SHELL_JSON ]]; then
    local ahora; ahora=$(zl_bar_sitio "$id")
    omarchy-plugin-disable "$id" >/dev/null 2>&1 || true
    zl_bar_esperar "$id" no || true
    local entrada sitio; entrada=$(zl_state_get "$mod" entrada || true); sitio=$(zl_state_get "$mod" sitio || true)
    if [[ -n $ahora ]]; then sitio=$ahora; fi
    if [[ -n $(zl_bar_sitio "$id") ]]; then
      zl_bar_jq '.bar.layout |= with_entries(.value |= map(select(.id != $id)))' --arg id "$id" || true
    fi
    if [[ -n $suyo && -n $entrada && -n $sitio && -z $(zl_bar_sitio "$suyo") ]]; then
      zl_bar_jq '.bar.layout[$s] = ((.bar.layout[$s] // []) | .[:$i] + [$o] + .[$i:])' \
        --arg s "${sitio% *}" --argjson i "${sitio#* }" --argjson o "$entrada" || true
    fi
    rm -f "$ZL_STATE/data/$mod.entrada" "$ZL_STATE/data/$mod.sitio"
  fi
  zl_run rm -rf "$dst"
}
