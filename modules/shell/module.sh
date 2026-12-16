#!/usr/bin/env bash
# ZerØ shell: barra, widgets de escritorio, notificaciones y OSD propios en estilo
# halftone / TTY, a píxel exacto. Instalarlo solo deja lista la unidad de systemd;
# el cambio de escritorio lo hace «zerolayer shell on» (y «off» lo deshace).

MODULE_DESC="ZerØ shell: barra y escritorio halftone / TTY propios (se activa con zerolayer shell on)"
MODULE_DEFAULT=0

module_check() {
  command -v qs >/dev/null || command -v quickshell >/dev/null || { echo "falta quickshell"; return 1; }
  command -v hyprctl >/dev/null || { echo "falta hyprctl (hace falta Hyprland)"; return 1; }
  command -v systemctl >/dev/null || { echo "falta systemd"; return 1; }
}

module_apply() {
  local unit="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user/zerolayer-shell.service"
  zl_backup shell "$unit"
  if [[ $ZL_DRY_RUN == 1 ]]; then
    zl_dim "  (prueba) escribiría $unit"
    return 0
  fi
  mkdir -p "$(dirname "$unit")"
  sed "s|@RUN@|$ZL_ROOT/modules/shell/run.sh|" "$MODULE_DIR/zerolayer-shell.service" >"$unit"
  systemctl --user daemon-reload 2>/dev/null || true
  zl_dim "  Unidad lista. Para usarlo: zerolayer shell on   ·   para volver: zerolayer shell off"
}

module_revert() {
  local unit="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user/zerolayer-shell.service"
  ZL_ROOT=$ZL_ROOT "$MODULE_DIR/shell.sh" off || true
  zl_run rm -f "$unit"
  [[ $ZL_DRY_RUN == 1 ]] || systemctl --user daemon-reload 2>/dev/null || true
}
