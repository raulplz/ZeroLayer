#!/usr/bin/env bash
# ZerØ shell · lanzador. Arranca quickshell con el shell de ZerØLayer a píxel exacto:
# QT_SCALE_FACTOR = 1 / escala del monitor, para que 1 unidad del QML sea 1 píxel físico
# (Departure Mono solo es nítida en múltiplos de 11 px físicos).
#   run.sh                    como escritorio (lo usa zerolayer-shell.service)
#   run.sh --prueba [seg]     junto al shell actual, sin notificaciones, durante seg (15)
#   run.sh --vitrina [seg]    como --prueba, pero tapando el escritorio, para capturas
#   run.sh --entorno          solo muestra las variables que usaría
set -euo pipefail

SHELL_DIR=$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../../shell" && pwd)

modo=escritorio segundos=15
case ${1:-} in
  --prueba) modo=prueba; segundos=${2:-15} ;;
  --vitrina) modo=vitrina; segundos=${2:-15} ;;
  --entorno) modo=entorno ;;
  "") ;;
  *) echo "Uso: run.sh [--prueba [seg] | --vitrina [seg] | --entorno]" >&2; exit 2 ;;
esac
[[ $segundos =~ ^[0-9]+$ ]] || { echo "segundos no válidos: $segundos" >&2; exit 2; }

# Escala del monitor principal (el interno si lo hay; si no, el primero). Qt en Wayland
# no aplica factores por pantalla, así que en un segundo monitor de otra escala el
# shell se ve bien de tamaño pero no a píxel exacto.
# Grano: menor tamaño en píxeles físicos que cae en píxel lógico entero (1,25 → 5).
read -r ESCALA FACTOR GRANO < <(
  hyprctl monitors -j 2>/dev/null | python3 -I -c '
import json, sys
from fractions import Fraction
try:
    mons = json.load(sys.stdin)
except Exception:
    mons = []
m = next((m for m in mons if m.get("name", "").startswith(("eDP", "LVDS", "DSI"))), mons[0] if mons else {"scale": 1})
s = float(m.get("scale") or 1)
f = Fraction(s).limit_denominator(120)
print(f"{s:g}", f"{1 / s:.10g}", f.numerator)
' || echo "1 1 1"
)

export QT_SCALE_FACTOR=$FACTOR
export QT_SCALE_FACTOR_ROUNDING_POLICY=PassThrough
export ZEROLAYER_GRANO=$GRANO
export ZEROLAYER_ESCALA=$ESCALA
unset QT_SCREEN_SCALE_FACTORS QT_AUTO_SCREEN_SCALE_FACTOR

QS=$(command -v qs || command -v quickshell || true)

case $modo in
  entorno)
    printf 'QT_SCALE_FACTOR=%s\nZEROLAYER_GRANO=%s\nZEROLAYER_ESCALA=%s\nshell=%s\nquickshell=%s\n' \
      "$QT_SCALE_FACTOR" "$ZEROLAYER_GRANO" "$ZEROLAYER_ESCALA" "$SHELL_DIR/shell.qml" "${QS:-no encontrado}"
    ;;
  prueba)
    [[ -n $QS ]] || { echo "falta quickshell" >&2; exit 1; }
    ZEROLAYER_SHELL_PRUEBA=1 exec timeout "$segundos" "$QS" -p "$SHELL_DIR/shell.qml"
    ;;
  vitrina)
    [[ -n $QS ]] || { echo "falta quickshell" >&2; exit 1; }
    ZEROLAYER_SHELL_VITRINA=1 exec timeout "$segundos" "$QS" -p "$SHELL_DIR/shell.qml"
    ;;
  escritorio)
    [[ -n $QS ]] || { echo "falta quickshell" >&2; exit 1; }
    exec "$QS" -p "$SHELL_DIR/shell.qml"
    ;;
esac
