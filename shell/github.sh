#!/bin/sh
# ZerØ shell · contribuciones de GitHub para el widget del escritorio.
# Usa la sesión de `gh` (no guarda tokens) y deja el resultado en
# $XDG_CACHE_HOME/zerolayer/github.json, que el widget lee y vigila.
#   github.sh <usuario> [minutos]   no pregunta si la caché tiene menos de [minutos] (30)
# Salida: {"usuario","total","t","semanas":[[["2026-12-16",3,2],…7 días],…]} (nivel 0..4).
set -eu
u=${1:-}
min=${2:-30}
# Los nombres de usuario de GitHub: letras, números y guiones, hasta 39.
case $u in "" | *[!A-Za-z0-9-]*) exit 2 ;; esac
[ ${#u} -le 39 ] || exit 2
case $min in "" | *[!0-9]*) exit 2 ;; esac

dir=${XDG_CACHE_HOME:-$HOME/.cache}/zerolayer
out=$dir/github.json
mkdir -p "$dir"
if [ -n "$(find "$out" -mmin -"$min" 2>/dev/null)" ] && grep -q "\"usuario\":\"$u\"" "$out"; then
    exit 0
fi

error() {
    # Si ya había datos de este usuario se quedan (y se reintenta la próxima vez).
    grep -q "\"usuario\":\"$u\",\"total\"" "$out" 2>/dev/null && exit 0
    printf '{"usuario":"%s","error":"%s"}\n' "$u" "$1" >"$out.tmp" && mv -f "$out.tmp" "$out"
    exit 0
}
command -v gh >/dev/null || error sin-gh
command -v jq >/dev/null || error sin-jq

q='query($login:String!){user(login:$login){contributionsCollection{contributionCalendar{totalContributions weeks{contributionDays{date contributionCount contributionLevel}}}}}}'
r=$(timeout 20 gh api graphql -f query="$q" -f login="$u" 2>/dev/null) || error sin-conexion
printf '%s' "$r" | jq -c --arg u "$u" --argjson t "$(date +%s)" '
    .data.user.contributionsCollection.contributionCalendar
    | {usuario: $u, total: (.totalContributions | tonumber), t: $t,
       semanas: (.weeks[-30:] | map([.contributionDays[]
         | [(.date | tostring | .[0:10]), (.contributionCount | tonumber),
            (.contributionLevel as $l | ["NONE", "FIRST_QUARTILE", "SECOND_QUARTILE", "THIRD_QUARTILE", "FOURTH_QUARTILE"]
              | index($l) // 0)]]))}' >"$out.tmp" 2>/dev/null || { rm -f "$out.tmp"; error respuesta; }
mv -f "$out.tmp" "$out"
