#!/bin/sh
# ZerØ shell · lanza una app en su propio scope de systemd, fuera del cgroup del shell.
# Así, parar o reiniciar el shell (zerolayer shell off) no se lleva por delante las apps
# abiertas desde la barra o los widgets. Sin gestor de usuario de systemd, la lanza tal cual.
if command -v systemd-run >/dev/null 2>&1 && [ -S "${XDG_RUNTIME_DIR:-/nonexistent}/systemd/private" ]; then
  exec systemd-run --user --scope --quiet --collect --slice=app-graphical.slice -- "$@"
fi
exec "$@"
