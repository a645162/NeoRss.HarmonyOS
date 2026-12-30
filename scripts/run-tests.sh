#!/usr/bin/env bash
# Build main + ohosTest HAPs, sign them locally, install on the running device/emulator
# and run the on-device (hypium) test suite with `aa test`.
#
# Usage: scripts/run-tests.sh [testClass] [waitSec]
# Env:   HOS_DEVICE   target id for `hdc -t` (default: the only connected device)
#        HOS_CLT      command-line-tools dir
set -euo pipefail

CLT="${HOS_CLT:-/home/konghaomin/data/Dev/Huawei/command-line-tools}"
export PATH="$CLT/bin:$CLT/sdk/default/openharmony/toolchains:$PATH"
PROJ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJ"

TEST_CLASS="${1:-}"
WAIT_SEC="${2:-90}"
DEV="${HOS_DEVICE:-}"
export PATH="$CLT/tool/jre/bin:$PATH"

hdc_cmd() { if [ -n "$DEV" ]; then hdc -t "$DEV" "$@"; else hdc "$@"; fi; }
build() {
  local log="$PROJ/.hvigor-build.log"
  if ! hvigorw "$@" >"$log" 2>&1; then
    sed 's/\x1b\[[0-9;]*m//g' "$log" | tail -40
    echo "BUILD FAILED: hvigorw $*" >&2
    exit 1
  fi
}

echo "==> ohpm install"
ohpm install --all >/dev/null 2>&1 || ohpm install --all

echo "==> build main hap"
build assembleHap --mode module -p module=entry -p productName=default -p buildMode=debug
echo "==> build ohosTest hap"
build assembleHap --mode module -p module=entry@ohosTest -p productName=default -p buildMode=debug

MAIN_UNSIGNED=$(ls entry/build/default/outputs/default/*-unsigned.hap | head -1)
TEST_UNSIGNED=$(ls entry/build/default/outputs/ohosTest/*-unsigned.hap | head -1)
bash scripts/sign.sh "$MAIN_UNSIGNED" >/dev/null
bash scripts/sign.sh "$TEST_UNSIGNED" >/dev/null
MAIN_SIGNED="${MAIN_UNSIGNED%-unsigned.hap}-signed.hap"
TEST_SIGNED="${TEST_UNSIGNED%-unsigned.hap}-signed.hap"

BUNDLE=$(python3 - "$MAIN_SIGNED" <<'PY'
import sys, zipfile, json
with zipfile.ZipFile(sys.argv[1]) as z:
    print(json.loads(z.read('module.json'))['app']['bundleName'])
PY
)

echo "==> install $BUNDLE"
hdc_cmd install "$MAIN_SIGNED" 2>&1 | tr -d '\r' | grep -E 'successfully|error' || true
hdc_cmd install "$TEST_SIGNED" 2>&1 | tr -d '\r' | grep -E 'successfully|error' || true

echo "==> aa test"
ARGS="-b $BUNDLE -m entry_test -s unittest OpenHarmonyTestRunner -s timeout 60000 -w $WAIT_SEC"
if [ -n "$TEST_CLASS" ]; then ARGS="$ARGS -s class $TEST_CLASS"; fi
OUT=$(hdc_cmd shell "aa test $ARGS" 2>&1 | tr -d '\r' || true)
echo "$OUT" | grep -E 'OHOS_REPORT_RESULT|TestFinished-ResultCode|TestFinished-ResultMsg' || true
if ! echo "$OUT" | grep -q 'TestFinished-ResultCode: 0'; then
  echo "TESTS FAILED" >&2
  echo "$OUT" | tail -30 >&2
  exit 1
fi
echo "TESTS PASSED"
