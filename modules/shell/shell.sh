#!/usr/bin/env bash
# ZerØ shell · cambiar de escritorio sin perder nada.
#   zerolayer shell on [--rescatar]   ZerØ shell en lugar de Serpantinum (o de la barra de Omarchy)
#   zerolayer shell off               vuelve exactamente a lo que había antes de «on»
#   zerolayer shell status            qué escritorio está activo y qué cuelga de cada uno
#   zerolayer shell prueba [seg]      probarlo junto al actual (por defecto 15 s)
#   zerolayer shell vitrina [seg]     igual, tapando el escritorio (para capturas)
#
# El problema del cgroup: lo que abres desde el lanzador de Serpantinum (p. ej. Claude
# desktop) vive dentro de serpantinum-personal.service, y parar el servicio lo mata.
# Por eso «on» no para Serpantinum si cuelga alguna app de él: avisa y no cambia nada.
# Con --rescatar primero mueve esas apps a su propio scope (siguen abiertas) y luego
# cambia. El ZerØ shell abre cada app en su scope (shell/lanzar.sh): no tiene este problema.
set -euo pipefail

ZL_ROOT=${ZL_ROOT:-$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../.." && pwd)}
# shellcheck source=../../lib/common.sh
source "$ZL_ROOT/lib/common.sh"

UNIT=zerolayer-shell.service
SERP=serpantinum-personal.service
UNIT_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user/$UNIT"
ANTES="$ZL_STATE/data/shell.antes"
OMARCHY_SHELL_JSON="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/shell.json"
BAR_OFF="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy/toggles/bar-off"
# El ZerØ shell trae su salvapantallas (Salvapantallas.qml): el de Omarchy se apaga con su interruptor.
SS_OFF="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy/toggles/screensaver-off"
# Ayudantes que Serpantinum lanza por su cuenta: no cuentan como apps abiertas.
AYUDANTES=" quickshell qs .quickshell-wra cava sh bash dash python3 python sleep timeout stdbuf inotifywait socat grep awk sed cat jq nmcli playerctl pactl wpctl pw-dump pw-cli brightnessctl hyprctl curl wget ffmpeg ffprobe wl-paste wl-copy cliphist "

unidad() { systemctl --user "$@"; }
activa() { unidad is-active --quiet "$1"; }
habilitada() { unidad is-enabled --quiet "$1" 2>/dev/null; }
existe() { unidad cat "$1" >/dev/null 2>&1; }

plugin_activo() {  # sí si el plugin de Omarchy no está en disabledPlugins
  python3 -I -c 'import json,sys
try: d=json.load(open(sys.argv[1]))
except Exception: sys.exit(0)
sys.exit(1 if sys.argv[2] in d.get("disabledPlugins", []) else 0)' "$OMARCHY_SHELL_JSON" "$1"
}
plugin_poner() {  # plugin_poner <id> on|off
  command -v omarchy >/dev/null || return 0
  if [[ $2 == on ]]; then zl_run omarchy plugin enable "$1" >/dev/null; else zl_run omarchy plugin disable "$1" >/dev/null; fi
}
barra_omarchy() {  # on: visible, off: oculta
  command -v omarchy >/dev/null || return 0
  if [[ $1 == off ]]; then zl_run omarchy toggle bar-off on >/dev/null; else zl_run omarchy toggle bar-off off >/dev/null; fi
  zl_run omarchy-shell -q omarchy.bar syncHidden >/dev/null 2>&1 || true
}
salvapantallas_omarchy() {  # on: el de Omarchy salta solo, off: no
  command -v omarchy >/dev/null || return 0
  if [[ $1 == off ]]; then zl_run omarchy toggle screensaver-off on >/dev/null; else zl_run omarchy toggle screensaver-off off >/dev/null; fi
}

# Procesos de un servicio que no son el principal ni ayudantes suyos: «pid nombre» por línea.
ajenos() {
  local svc=$1 cg main pid comm
  activa "$svc" || return 0
  cg=$(unidad show -p ControlGroup --value "$svc")
  main=$(unidad show -p MainPID --value "$svc")
  [[ -n $cg && -r /sys/fs/cgroup$cg/cgroup.procs ]] || return 0
  while read -r pid; do
    [[ $pid == "$main" ]] && continue
    comm=$(cat "/proc/$pid/comm" 2>/dev/null) || continue
    [[ $AYUDANTES == *" $comm "* ]] && continue
    printf '%s %s\n' "$pid" "$comm"
  done <"/sys/fs/cgroup$cg/cgroup.procs"
}

# Mueve esos procesos a un scope propio (systemd StartTransientUnit con PIDs): siguen vivos.
rescatar() {
  local svc=$1 pids=() linea
  while read -r linea; do [[ -n $linea ]] && pids+=("${linea%% *}"); done < <(ajenos "$svc")
  ((${#pids[@]})) || return 0
  local scope="zerolayer-rescate-$(date +%s).scope"
  zl_info "Saco ${#pids[@]} procesos de $svc a $scope"
  [[ $ZL_DRY_RUN == 1 ]] && { zl_dim "  (prueba) busctl StartTransientUnit $scope PIDs ${pids[*]}"; return 0; }
  # Un proceso puede terminar entre la lista y la llamada: se reintenta con los que quedan.
  local intento vivos p
  for intento in 1 2 3; do
    vivos=()
    for p in "${pids[@]}"; do kill -0 "$p" 2>/dev/null && vivos+=("$p"); done
    ((${#vivos[@]})) || return 0
    if busctl --user call org.freedesktop.systemd1 /org/freedesktop/systemd1 org.freedesktop.systemd1.Manager \
      StartTransientUnit 'ssa(sv)a(sa(sv))' "$scope" fail 3 \
      PIDs au "${#vivos[@]}" "${vivos[@]}" Slice s app-graphical.slice CollectMode s inactive-or-failed 0 >/dev/null; then
      sleep 0.5
      [[ -z $(ajenos "$svc") ]] && return 0
      scope="zerolayer-rescate-$(date +%s)-$intento.scope"
      mapfile -t pids < <(ajenos "$svc" | cut -d' ' -f1)
    fi
  done
  zl_err "No he podido sacar todos los procesos de $svc:"
  ajenos "$svc" | sed 's/^/    /' >&2
  return 1
}

instalar_unidad() {
  existe "$UNIT" && [[ -f $UNIT_FILE ]] && grep -qF "$ZL_ROOT/modules/shell/run.sh" "$UNIT_FILE" && return 0
  [[ $ZL_DRY_RUN == 1 ]] && { zl_dim "  (prueba) escribiría $UNIT_FILE"; return 0; }
  mkdir -p "$(dirname "$UNIT_FILE")"
  sed "s|@RUN@|$ZL_ROOT/modules/shell/run.sh|" "$ZL_ROOT/modules/shell/zerolayer-shell.service" >"$UNIT_FILE"
  unidad daemon-reload
}

guardar_antes() {
  [[ -f $ANTES ]] && return 0   # ya estaba en «on»: se conserva el estado original
  local serp_hab=no serp_act=no notif=no osd=no barra=visible salva=sí
  existe "$SERP" && habilitada "$SERP" && serp_hab=sí
  activa "$SERP" && serp_act=sí
  plugin_activo omarchy.notifications && notif=sí
  plugin_activo omarchy.osd && osd=sí
  [[ -e $BAR_OFF ]] && barra=oculta
  [[ -e $SS_OFF ]] && salva=no
  [[ $ZL_DRY_RUN == 1 ]] && return 0
  mkdir -p "$(dirname "$ANTES")"
  printf 'serpantinum_habilitado=%s\nserpantinum_activo=%s\nnotificaciones=%s\nosd=%s\nbarra=%s\nsalvapantallas=%s\nfecha=%s\n' \
    "$serp_hab" "$serp_act" "$notif" "$osd" "$barra" "$salva" "$(date '+%F %T')" >"$ANTES"
}
antes() { sed -n "s/^$1=//p" "$ANTES" 2>/dev/null; }

cmd_on() {
  local rescate=0
  [[ ${1:-} == --rescatar ]] && rescate=1
  command -v qs >/dev/null || command -v quickshell >/dev/null || { zl_err "Falta quickshell"; return 1; }
  [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]] || { zl_err "Hace falta una sesión de Hyprland"; return 1; }
  if activa "$UNIT"; then zl_ok "El ZerØ shell ya está activo (zerolayer shell off para volver)"; return 0; fi

  # 1. Serpantinum: no se para si cuelgan apps de él (morirían con el servicio).
  local colgadas
  colgadas=$(ajenos "$SERP")
  if [[ -n $colgadas ]]; then
    if ((rescate)); then
      rescatar "$SERP" || return 1
    else
      zl_warn "Serpantinum tiene apps abiertas que se cerrarían al pararlo:"
      sed 's/^/    /' <<<"$colgadas" >&2
      zl_dim "No he cambiado nada. Opciones:"
      zl_dim "  · ciérralas y repite: zerolayer shell on"
      zl_dim "  · sácalas a su propio scope y cambia: zerolayer shell on --rescatar"
      return 1
    fi
  fi

  instalar_unidad
  guardar_antes

  zl_info "Cambiando al ZerØ shell"
  if existe "$SERP"; then
    zl_run systemctl --user disable --now "$SERP" >/dev/null 2>&1 || true
  fi
  plugin_poner omarchy.notifications off
  plugin_poner omarchy.osd off
  barra_omarchy off
  salvapantallas_omarchy off

  zl_run systemctl --user enable --now "$UNIT" >/dev/null 2>&1 || true
  [[ $ZL_DRY_RUN == 1 ]] && return 0
  sleep 2
  if ! activa "$UNIT"; then
    zl_err "El ZerØ shell no ha arrancado; vuelvo a lo de antes. Registro: journalctl --user -u $UNIT"
    cmd_off
    return 1
  fi
  zl_ok "ZerØ shell activo. Para volver: zerolayer shell off"
}

cmd_off() {
  if [[ ! -f $ANTES ]] && ! activa "$UNIT" && ! habilitada "$UNIT"; then
    zl_info "El ZerØ shell no está activo; no hay nada que deshacer."
    return 0
  fi
  # Por si se abrió algo sin pasar por lanzar.sh (p. ej. desde la bandeja): se salva antes.
  existe "$UNIT" && { rescatar "$UNIT" || true; }
  zl_info "Quitando el ZerØ shell"
  if existe "$UNIT"; then zl_run systemctl --user disable --now "$UNIT" >/dev/null 2>&1 || true; fi

  local notif osd barra salva serp_hab serp_act
  notif=$(antes notificaciones) osd=$(antes osd) barra=$(antes barra) salva=$(antes salvapantallas)
  serp_hab=$(antes serpantinum_habilitado) serp_act=$(antes serpantinum_activo)
  # Sin estado guardado se vuelve a la barra de Omarchy, que siempre está disponible.
  [[ -f $ANTES ]] || { notif=sí osd=sí barra=visible serp_hab=no serp_act=no; }
  [[ -n $salva ]] || salva=sí   # estados guardados antes de esta versión

  if [[ $serp_hab == sí || $serp_act == sí ]] && existe "$SERP"; then
    if [[ $serp_hab == sí ]]; then zl_run systemctl --user enable "$SERP" >/dev/null 2>&1 || true; fi
    if ! zl_run systemctl --user start "$SERP"; then
      zl_warn "Serpantinum no arranca: dejo la barra de Omarchy"
      notif=sí osd=sí barra=visible
    fi
  fi
  if [[ $notif == sí ]]; then plugin_poner omarchy.notifications on; else plugin_poner omarchy.notifications off; fi
  if [[ $osd == sí ]]; then plugin_poner omarchy.osd on; else plugin_poner omarchy.osd off; fi
  if [[ $barra == oculta ]]; then barra_omarchy off; else barra_omarchy on; fi
  if [[ $salva == no ]]; then salvapantallas_omarchy off; else salvapantallas_omarchy on; fi
  [[ $ZL_DRY_RUN == 1 ]] || rm -f "$ANTES"
  zl_ok "Vuelto a lo de antes"
}

# Fila alineada por caracteres (printf %-14s cuenta bytes y descuadra «ø» o «í»).
fila() { local l=$1; shift; printf '  %s%*s %b\n' "$l" $((14 - ${#l})) "" "$*"; }

estado_unidad() {
  existe "$1" || { echo "no instalado"; return; }
  printf '%s, %s' "$(unidad is-active "$1" 2>/dev/null || true)" "$(unidad is-enabled "$1" 2>/dev/null || true)"
}

cmd_status() {
  local estado
  if activa "$UNIT"; then estado="${ZL_C_OK}● ZerØ shell activo${ZL_C_RESET}"
  elif activa "$SERP"; then estado="${ZL_C_OK}● Serpantinum activo${ZL_C_RESET}"
  else estado="${ZL_C_DIM}○ barra de Omarchy${ZL_C_RESET}"; fi
  fila escritorio "$estado"
  fila "zerø shell" "$(estado_unidad "$UNIT")"
  existe "$SERP" && fila serpantinum "$(estado_unidad "$SERP")"
  fila "barra omarchy" "$([[ -e $BAR_OFF ]] && echo oculta || echo visible)"
  fila "salvapantallas" "$([[ -e $SS_OFF ]] && echo "el de omarchy, apagado" || echo "el de omarchy, activo")"
  local svc lista
  for svc in "$SERP" "$UNIT"; do
    lista=$(ajenos "$svc" | awk '{print $2"("$1")"}' | tr '\n' ' ')
    [[ -n $lista ]] && fila "apps dentro" "${svc%.service}: $lista"
  done
  [[ -f $ANTES ]] && fila "antes de on" "$(tr '\n' ' ' <"$ANTES")"
  fila "píxel exacto" "$("$ZL_ROOT/modules/shell/run.sh" --entorno | head -2 | tr '\n' ' ')"
}

main() {
  local cmd=${1:-status}
  shift || true
  case $cmd in
    on) cmd_on "$@" ;;
    off) cmd_off ;;
    status) cmd_status ;;
    prueba) exec "$ZL_ROOT/modules/shell/run.sh" --prueba "${1:-15}" ;;
    vitrina) exec "$ZL_ROOT/modules/shell/run.sh" --vitrina "${1:-15}" ;;
    -h | --help | help) sed -n '2,7p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//' ;;
    *) zl_err "Uso: zerolayer shell on [--rescatar] | off | status | prueba [seg] | vitrina [seg]"; return 2 ;;
  esac
}

main "$@"
