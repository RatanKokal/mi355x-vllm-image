#!/usr/bin/env bash
# Concurrency sweep against a running server (start scripts/serve.sh first).
# Env: TAG (label for results, default $PROFILE or "run"), INPUT_LEN, OUTPUT_LEN,
#      CONCURRENCIES (space separated).
set -euo pipefail
source "$(dirname "$0")/env.sh"

TAG="${TAG:-${PROFILE:-run}}"
INPUT_LEN="${INPUT_LEN:-1024}"
OUTPUT_LEN="${OUTPUT_LEN:-512}"
CONCURRENCIES="${CONCURRENCIES:-1 8 16 32 64}"
TOKENIZER="$MODEL_DIR"; [ -f "$MODEL_DIR/config.json" ] || TOKENIZER="$MODEL_ID"
OUT="$RESULTS_DIR/$TAG"; mkdir -p "$OUT"

until curl -sf "http://localhost:$PORT/v1/models" >/dev/null; do
  echo "waiting for server on :$PORT ..."; sleep 10
done

for c in $CONCURRENCIES; do
  n=$(( c * 8 )); [ "$n" -lt 16 ] && n=16     # enough prompts to reach steady state
  echo "=== concurrency $c ($n prompts) ==="
  vllm bench serve \
    --backend vllm --base-url "http://localhost:$PORT" \
    --model "$SERVED_NAME" --tokenizer "$TOKENIZER" \
    --dataset-name random --random-input-len "$INPUT_LEN" --random-output-len "$OUTPUT_LEN" \
    --num-prompts "$n" --max-concurrency "$c" --num-warmups 2 \
    --save-result --result-dir "$OUT" --result-filename "c${c}.json" \
    2>&1 | tee "$OUT/c${c}.log"
done

echo
echo "Results in $OUT  (copy them off before the sandbox is deleted)"
