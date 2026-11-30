#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

RESULT_FILE="$SCRIPT_DIR/pytest-result.txt"
BUILD_LOG="$SCRIPT_DIR/docker-build.log"
TESTSERVER_LOG="$SCRIPT_DIR/docker-testserver.log"
TTY0TTY_LOADED_BY_SCRIPT=false

IS_CI=false

if [[ -n "${CI:-}" ]]; then
  IS_CI=true
fi

cleanup() {
    local exit_code=$?

    if [ -f "$BUILD_LOG" ]; then
        if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
            {
                echo "### Docker Build Logs"
                echo '```text'
                cat "$BUILD_LOG"
                echo '```'
            } >> "$GITHUB_STEP_SUMMARY"
        fi
    fi
    if [ -f "$TESTSERVER_LOG" ]; then
        if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
            {
                echo "### Test Server And Mockup Logs"
                echo '```text'
                cat "$TESTSERVER_LOG"
                echo '```'
            } >> "$GITHUB_STEP_SUMMARY"
        fi
    fi
    if [ -f "$RESULT_FILE" ]; then
        if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
            {
                echo "### Pytest Report (Exit Code: ${exit_code})"
                echo '```text'
                cat "$RESULT_FILE"
                echo '```'
            } >> "$GITHUB_STEP_SUMMARY"
        elif [ "$exit_code" -ne 0 ]; then
            echo "--- Pytest Output (Failed) ---" >&2
            cat "$RESULT_FILE" >&2
        fi
    fi

    # 1. 先にコンテナを停止して /dev/tnt* の掴みを解放する
    docker compose -f docker-compose.test.yml logs >"$TESTSERVER_LOG" 2>&1
    docker compose -f docker-compose.test.yml down -v --remove-orphans >/dev/null 2>&1 || true

    # 2. このスクリプトでロードした tty0tty モジュールをアンロード（/dev/tnt* も消滅する）
    if [ "$TTY0TTY_LOADED_BY_SCRIPT" = true ]; then
        sudo modprobe -r tty0tty >/dev/null 2>&1 || true
    fi

    rm -rf "$SCRIPT_DIR/keys"

    echo "[*] Cleanup complete."
    if [ -f "$RESULT_FILE" ]; then
        echo "[*] Pytest report saved to: $RESULT_FILE"
    fi

    exit $exit_code
}
trap cleanup EXIT INT TERM

rm -f "$RESULT_FILE" "$BUILD_LOG"

echo "[1/5] Setting up virtual serial ports (tty0tty)..."
if [ "$IS_CI" = false ]; then
    echo "[Local] Setting up tty0tty virtual serial devices..."
    if ! lsmod | grep -q "^tty0tty"; then
        sudo modprobe tty0tty
        TTY0TTY_LOADED_BY_SCRIPT=true
    fi
    sudo chmod 666 /dev/tnt[0-5]

    export SERIAL_DEV_0="/dev/tnt0"
    export SERIAL_DEV_1="/dev/tnt1"
else
    echo "[CI] Skipping tty0tty setup (falling back to /dev/null)"
fi

echo "[2/5] Generating temporary SSH test keys..."
rm -rf "$SCRIPT_DIR/keys"
mkdir -p "$SCRIPT_DIR/keys"
ssh-keygen -t ed25519 -f "$SCRIPT_DIR/keys/id_ed25519" -N "" -q

echo "[3/5] Building and starting test containers..."
if [ "$IS_CI" = true ]; then
    # CIでは前段のbuild-push-actionでビルド済みのイメージを使う
    docker compose -f docker-compose.test.yml up -d >"$BUILD_LOG" 2>&1
else
    docker compose -f docker-compose.test.yml up -d --build >"$BUILD_LOG" 2>&1
fi

echo "[4/5] Waiting for Caddy & mock-target to become ready..."
READY=0
for _ in $(seq 1 60); do
    if curl -k -s -o /dev/null -w "%{http_code}" https://localhost:8443/ | grep -q "401" && \
       docker compose -f docker-compose.test.yml exec -T mock-target nc -z 127.0.0.1 8080 2>/dev/null; then
        READY=1
        break
    fi
    sleep 0.5
done

if [ "$READY" -ne 1 ]; then
    echo "[ERROR] Timeout waiting for oob-gateway or mock-target" >&2
fi

echo "[5/5] Running pytest E2E tests..."
if [ "$IS_CI" = true ]; then
    pytest -v -rA "$SCRIPT_DIR/test_oob.py" "$@" > "$RESULT_FILE" 2>&1
else
    if [ ! -d "$SCRIPT_DIR/.venv" ]; then
        echo "[*] Creating Python virtual environment in .venv ..."
        python3 -m venv "$SCRIPT_DIR/.venv"
        "$SCRIPT_DIR/.venv/bin/pip" install -q --upgrade pip pytest requests playwright
        "$SCRIPT_DIR/.venv/bin/playwright" install chromium >/dev/null
    fi
    "$SCRIPT_DIR/.venv/bin/pytest" -v -rA "$SCRIPT_DIR/test_oob.py" "$@" > "$RESULT_FILE" 2>&1
fi
