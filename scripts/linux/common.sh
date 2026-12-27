# Shared settings and helpers (sourced by the other scripts). Your changes go in ~/.config/nemochonk.env, for example:
#   NC_ENGINE=gyro        # the noted experiment: Gyro-M on a Strata fork
#   NC_DRAFT=off          # Gyro-M without speculative decoding
NC_ENV="$HOME/.config/nemochonk.env"
# shellcheck disable=SC1090
[ -f "$NC_ENV" ] && . "$NC_ENV"
NC_ENGINE="${NC_ENGINE:-strata}"             # strata = GSQ-RCO on the official Strata; gyro = Gyro-M on a Strata fork
NC_CONTEXT="${NC_CONTEXT:-256k}"             # 64k | 128k | 256k
NC_PORT="${NC_PORT:-18080}"
NC_DATA_DIR="${NC_DATA_DIR:-}"               # where the model goes; empty = ~/.local/share/nemochonk (gyro) or Strata's default
NC_EXTRA="${NC_EXTRA:-}"                     # extra flags for the engine in use

# --- gyro ---
NC_GYRO="${NC_GYRO:-M}"                      # M = Gyro-M; S = Gyro-S, smaller and a little less faithful
# 32 = all experts also stay in RAM, missing ones can be computed on the card. 16 = RAM only holds what the card cannot:
# fits a 16 GB PC, but the processor does the rest. Default: by the RAM installed.
if [ -z "${NC_GYRO_RAM:-}" ]; then
  NC_GYRO_RAM="$(awk '/^MemTotal/ {print ($2 / 1048576 < 24) ? 16 : 32}' /proc/meminfo)"
fi
if [ "$NC_ENGINE" = gyro ] && [ "$NC_GYRO_RAM" = 16 ]; then
  NC_CONTEXT="${NC_CONTEXT_16:-64k}"         # in the 16 GB mode the window is its own setting
  GY_CHUNK=1024
  STRATA_PCIE_COLD_PREFILL=0                 # not available in this mode, so do not reserve memory for it
else
  GY_CHUNK=4096
fi
if [ "$NC_GYRO_RAM" = 16 ] || [ "$NC_GYRO" = S ]; then NC_DRAFT="${NC_DRAFT:-off}"; fi
NC_DRAFT="${NC_DRAFT:-mtp}"                  # speculative decoding: mtp (extra 1.8 GB file, Gyro-M only) | lookup | off
NC_REASONING="${NC_REASONING:-high}"         # used when the harness does not choose: none | low | high | max
NC_THINK_BUDGET="${NC_THINK_BUDGET:-8192}"   # thinking tokens before the engine closes the reasoning; 0 = no limit
# This PC has a slow PCIe link (3.0 x8), where the engine would read long prompts on the processor. 1 = always on the card.
export STRATA_PCIE_COLD_PREFILL="${STRATA_PCIE_COLD_PREFILL:-1}"
GY_REPO=https://github.com/grogroningem-code/Strata.git
GY_COMMIT=c26cc807ea30801c7d05e9edbf2002ad3c40b484
GY_HF=https://huggingface.co/agentionai/NemoChonk-Nano-95B-A7B-Preview-Gyro-GGUF/resolve/5eb066b1af7d2dcd2c94064b6dd99bf721649419
if [ "$NC_GYRO" = S ]; then
  GY_MODEL=NemoChonk-Nano-95B-A7B-Gyro-S.gguf
  GY_MODEL_SHA=74f5f6fdc824ec2a5b07feb4f29644374f7de3b992f9c103a8313f45d1cfbed1
else
  GY_MODEL=NemoChonk-Nano-95B-A7B-Gyro-M-Fast.gguf
  GY_MODEL_SHA=9e396ca74550438af8dccd9d83a289069b014f4eb7f125ef23521a2ebc7f9e8c
fi
GY_MTP=mtp-Nano-95B-A7B-Q6_K.gguf
GY_MTP_SHA=e62d1b55235da4b624439e9e74149d8fd65b2396b64c583a3e192eba49bfdffd
GY_HOME="${NC_DATA_DIR:-$HOME/.local/share/nemochonk}"
GY_BIN="$GY_HOME/engine/${GY_COMMIT:0:10}/strata-nemochonk"
GY_LOG="$GY_HOME/server.log"
GY_PID="$GY_HOME/server.pid"

# --- strata ---
NC_BUILD="${NC_BUILD:-GSQ-RCO-IQ3_S}"        # GSQ-RCO-IQ3_S | IQ3_XXS | IQ2_S (always with the GSQ-RCO- prefix)
NC_ACCESS="${NC_ACCESS:-local}"              # strata only: lan = the home network too, with an API key

# Free RAM needed. gyro: our own sum (experts in RAM + MTP, embeddings, context), not measured.
# strata: its planner says 28.5 for IQ3_S, 26 for IQ3_XXS, 23 for IQ2_S.
if [ "$NC_ENGINE" = gyro ]; then
  case "$NC_GYRO$NC_GYRO_RAM" in M16) gy_min=14 ;; S16) gy_min=10.5 ;; S*) gy_min=21 ;; *) gy_min=26 ;; esac
  NC_MIN_FREE_GIB="${NC_MIN_FREE_GIB:-$gy_min}"; NC_NAME="Gyro-$NC_GYRO (modo de $NC_GYRO_RAM GB)"
else
  NC_MIN_FREE_GIB="${NC_MIN_FREE_GIB:-28.5}"; NC_NAME="$NC_BUILD"
fi
PATH="$HOME/.local/bin:$PATH"

die() { echo "ERRO: $*" >&2; exit 1; }
free_gib() { awk '/^MemAvailable/ {printf "%.1f", $2 / 1048576}' /proc/meminfo; }
less_than() { awk -v a="$1" -v b="$2" 'BEGIN {exit !(a < b)}'; }
case "$NC_ENGINE" in gyro|strata) ;; *) die "NC_ENGINE deve ser gyro ou strata (esta: $NC_ENGINE)" ;; esac
case "$NC_GYRO" in M|S) ;; *) die "NC_GYRO deve ser M ou S (esta: $NC_GYRO)" ;; esac
case "$NC_GYRO_RAM" in 16|32) ;; *) die "NC_GYRO_RAM deve ser 16 ou 32 (esta: $NC_GYRO_RAM)" ;; esac
[ "$NC_GYRO$NC_DRAFT" != Smtp ] || die "o arquivo MTP nao funciona com o Gyro-S: use NC_DRAFT=lookup ou off"
case "$NC_DRAFT" in mtp|lookup|off) ;; *) die "NC_DRAFT deve ser mtp, lookup ou off (esta: $NC_DRAFT)" ;; esac

need_strata() { command -v strata >/dev/null || die "o Strata nao esta instalado: rode scripts/linux/install.sh"; }

launch() {   # official Strata: launch [extra flags...]
  local args=(launch --family nemochonk --model "$NC_BUILD" --context "$NC_CONTEXT" --vision off
              --access "$NC_ACCESS" --port "$NC_PORT")
  if [ -n "$NC_DATA_DIR" ]; then args+=(--data-dir "$NC_DATA_DIR"); fi
  # shellcheck disable=SC2086
  strata "${args[@]}" $NC_EXTRA "$@"
}

fetch() {   # fetch FILE SHA256: resumes a broken download; the final name only exists after the hash matched
  local out="$GY_HOME/models/$1"
  [ -f "$out" ] && return 0
  mkdir -p "$GY_HOME/models"
  echo "Baixando $1"
  curl -fL --retry 5 --retry-delay 5 -C - -o "$out.part" "$GY_HF/$1" || die "o download de $1 parou: rode de novo para continuar"
  echo "Conferindo $1"
  if ! echo "$2  $out.part" | sha256sum -c --quiet; then rm -f "$out.part"; die "$1 veio corrompido e foi apagado: rode de novo"; fi
  mv "$out.part" "$out"
}

gyro_files() {
  fetch "$GY_MODEL" "$GY_MODEL_SHA"
  if [ "$NC_DRAFT" = mtp ]; then fetch "$GY_MTP" "$GY_MTP_SHA"; fi
}

gyro_pid() {   # prints the PID when our server is alive
  local pid
  pid="$(cat "$GY_PID" 2>/dev/null)" || return 1
  case "$(ps -p "$pid" -o args= 2>/dev/null)" in *strata-nemochonk*) echo "$pid" ;; *) return 1 ;; esac
}

gyro_healthy() { curl -fsS --max-time 3 "http://127.0.0.1:$NC_PORT/health" >/dev/null 2>&1; }

gyro_start() {
  [ -x "$GY_BIN" ] || die "o motor do Gyro nao esta instalado: rode scripts/linux/install.sh"
  gyro_files
  local ctx pid args
  case "$NC_CONTEXT" in *k) ctx=$(( ${NC_CONTEXT%k} * 1024 )) ;; *) ctx="$NC_CONTEXT" ;; esac
  # No API key in this server, so it only ever listens on this PC.
  args=(--model "$GY_HOME/models/$GY_MODEL" --served-model-name "nemochonk-gyro-$(echo "$NC_GYRO" | tr MS ms)" --host 127.0.0.1 --port "$NC_PORT"
        --gpus 1 --parallel 1 --ctx "$ctx" --chunk "$GY_CHUNK" --kv kvarn65 --kv-idx q8 --kv-resident 32768
        --temp 1 --top-p 1 --min-p 0.005 --reasoning "$NC_REASONING" --think-budget "$NC_THINK_BUDGET")
  if [ "$NC_GYRO_RAM" = 16 ]; then args+=(--promote 0); fi
  case "$NC_DRAFT" in
    mtp) args+=(--mtp 1 --mtp-gguf "$GY_HOME/models/$GY_MTP" --mtp-depth 3 --spec-min-p 0.8) ;;
    lookup) args+=(--lookup 3) ;;
  esac
  [ -f "$GY_LOG" ] && mv "$GY_LOG" "$GY_LOG.1"
  # shellcheck disable=SC2086
  nohup "$GY_BIN" "${args[@]}" $NC_EXTRA >"$GY_LOG" 2>&1 </dev/null &
  pid=$!
  echo "$pid" >"$GY_PID"
  echo "Carregando o $NC_NAME, contexto $NC_CONTEXT, draft $NC_DRAFT (log: $GY_LOG)"
  for _ in $(seq "${NC_START_WAIT:-900}"); do
    if gyro_healthy; then return 0; fi
    if ! kill -0 "$pid" 2>/dev/null; then tail -n 20 "$GY_LOG" >&2; rm -f "$GY_PID"; die "o motor parou ao carregar (acima, o fim do log)"; fi
    sleep 1
  done
  die "o modelo nao respondeu a tempo: veja $GY_LOG"
}

gyro_stop() {
  local pid
  pid="$(gyro_pid)" || { rm -f "$GY_PID"; return 0; }
  kill "$pid"
  for _ in $(seq 30); do kill -0 "$pid" 2>/dev/null || break; sleep 1; done
  if kill -0 "$pid" 2>/dev/null; then kill -9 "$pid"; fi
  rm -f "$GY_PID"
}
