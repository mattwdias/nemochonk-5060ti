# Shared settings and helpers (sourced by the other scripts). Your changes go in ~/.config/nemochonk.env, for example:
#   NC_BUILD=GSQ-RCO-IQ3_XXS
#   NC_MIN_FREE_GIB=26
NC_ENV="$HOME/.config/nemochonk.env"
# shellcheck disable=SC1090
[ -f "$NC_ENV" ] && . "$NC_ENV"
NC_BUILD="${NC_BUILD:-GSQ-RCO-IQ3_S}"        # GSQ-RCO-IQ3_S | IQ3_XXS | IQ2_S (always with the GSQ-RCO- prefix)
NC_CONTEXT="${NC_CONTEXT:-256k}"             # 64k | 128k | 256k
NC_PORT="${NC_PORT:-18080}"
NC_ACCESS="${NC_ACCESS:-local}"              # local = this PC only; lan = the home network too, with an API key
NC_MIN_FREE_GIB="${NC_MIN_FREE_GIB:-28.5}"   # what Strata's planner needs free: 28.5 for IQ3_S, 26 for IQ3_XXS, 23 for IQ2_S
NC_DATA_DIR="${NC_DATA_DIR:-}"               # where the model goes; empty = Strata's default (~/.local/share/strata)
NC_EXTRA="${NC_EXTRA:-}"                     # extra strata flags, e.g. "--set conversation-cache-mib=0"
PATH="$HOME/.local/bin:$PATH"

die() { echo "ERRO: $*" >&2; exit 1; }
free_gib() { awk '/^MemAvailable/ {printf "%.1f", $2 / 1048576}' /proc/meminfo; }
less_than() { awk -v a="$1" -v b="$2" 'BEGIN {exit !(a < b)}'; }

need_strata() { command -v strata >/dev/null || die "o Strata nao esta instalado: rode scripts/linux/install.sh"; }

launch() {   # launch [extra flags...]
  local args=(launch --family nemochonk --model "$NC_BUILD" --context "$NC_CONTEXT" --vision off
              --access "$NC_ACCESS" --port "$NC_PORT")
  if [ -n "$NC_DATA_DIR" ]; then args+=(--data-dir "$NC_DATA_DIR"); fi
  # shellcheck disable=SC2086
  strata "${args[@]}" $NC_EXTRA "$@"
}
