#!/usr/bin/env bash
# ZerØLayer · parte del módulo boot que necesita root. Se ejecuta con sudo desde module.sh:
#   sudo install-root.sh install <usuario> [logo.png]
#   sudo install-root.sh remove
set -euo pipefail
[[ $EUID == 0 ]] || { echo "ejecútalo con sudo" >&2; exit 1; }
HERE=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
LIB=/usr/local/lib/zerolayer STATE=/var/lib/zerolayer-boot CONF=/etc/zerolayer/boot.conf
LIMINE=${ZL_LIMINE_CONF:-/boot/limine.conf} ESP=${ZL_ESP:-/boot}

case ${1:-} in
install)
  user=${2:?falta el usuario}; logo=${3:-$HERE/zero-logo.png}
  [[ $user =~ ^[a-z_][a-z0-9_-]*$ ]] && id "$user" >/dev/null || { echo "usuario no válido: $user" >&2; exit 1; }
  home=$(getent passwd "$user" | cut -d: -f6)
  [[ -f $logo && ! -L $logo ]] && [[ $(head -c 8 "$logo" | od -An -tx1 | tr -d ' \n') == 89504e470d0a1a0a ]] \
    && (( $(stat -c %s "$logo") <= 64*1024*1024 )) || { echo "el logo debe ser un PNG normal (≤ 64 MiB): $logo" >&2; exit 1; }
  install -d -m 0755 "$LIB" /etc/zerolayer "$STATE"
  install -m 0755 -T "$HERE/boot-sync.sh" "$LIB/boot-sync"
  install -m 0644 -T "$logo" "$LIB/zero-logo.png"
  install -d -m 0755 "$LIB/splash"
  for f in Logo.qml zerolayer-splash 90-zerolayer.conf; do install -m 0644 -T "$HERE/splash/$f" "$LIB/splash/$f"; done
  # RES y LIMINE_MENU se conservan; con MENU=oculto|visible delante se cambia el menú.
  { printf 'ZL_USER=%s\n' "$user"
    [[ -f $CONF ]] && grep '^RES=' "$CONF" || true
    menu=${MENU:-$(sed -n 's/^LIMINE_MENU=//p' "$CONF" 2>/dev/null | head -1)}
    [[ $menu =~ ^(visible|oculto)$ ]] && printf 'LIMINE_MENU=%s\n' "$menu"; true
  } >"$CONF.zl-new"; mv -f "$CONF.zl-new" "$CONF"; chmod 0644 "$CONF"
  install -m 0644 "$HERE/zerolayer-boot.service" /etc/systemd/system/zerolayer-boot.service
  sed "s|@HOME@|$home|g" "$HERE/zerolayer-boot.path" >/etc/systemd/system/zerolayer-boot.path
  systemctl daemon-reload
  systemctl enable --now zerolayer-boot.path
  systemctl start --no-block zerolayer-boot.service
  echo "instalado; primera sincronización en curso (journalctl -u zerolayer-boot -f)"
  ;;
remove)
  systemctl disable --now zerolayer-boot.path 2>/dev/null || true
  systemctl stop zerolayer-boot.service 2>/dev/null || true
  rm -f /etc/systemd/system/zerolayer-boot.service /etc/systemd/system/zerolayer-boot.path
  systemctl daemon-reload
  # Limine: devuelve la cabecera original (colores, marca…) y conserva las entradas actuales.
  if [[ -f $STATE/limine.conf.original && -f $LIMINE ]]; then
    python3 -I - "$STATE/limine.conf.original" "$LIMINE" <<'PY'
import sys
orig, cur = (open(p, encoding="utf-8").read().split("\n") for p in sys.argv[1:3])
cut = lambda ls: next((n for n, l in enumerate(ls) if l.startswith("/")), len(ls))
open(sys.argv[2] + ".zl-new", "w", encoding="utf-8").write("\n".join(orig[:cut(orig)] + cur[cut(cur):]))
PY
    mv -f "$LIMINE.zl-new" "$LIMINE"
  fi
  # Splash y apagado: fuera el hook (la imagen se rehace sin él) y el icono, que Omarchy
  # vuelve a generar en el siguiente cambio de tema (omarchy-theme-set-splash).
  splash=0
  [[ -f /etc/initcpio/install/zerolayer-splash ]] && splash=1
  rm -f /etc/initcpio/install/zerolayer-splash /etc/mkinitcpio.conf.d/90-zerolayer.conf
  rm -f /var/lib/omarchy/login/shutdown.png
  command -v omarchy-theme-set-splash >/dev/null && runuser -u "$(sed -n 's/^ZL_USER=//p' "$CONF" 2>/dev/null | head -1)" -- omarchy-theme-set-splash 2>/dev/null || true
  if ((splash)); then
    if command -v limine-mkinitcpio >/dev/null; then limine-mkinitcpio; else mkinitcpio -P; fi
  fi
  rm -rf "$ESP/zerolayer" "$LIB" /etc/zerolayer/boot.conf "$STATE"
  rmdir /etc/zerolayer 2>/dev/null || true
  echo "desinstalado; vuelven el logo y el icono de apagado de Omarchy"
  ;;
*) echo "uso: install-root.sh install <usuario> [logo.png] | remove" >&2; exit 2 ;;
esac
