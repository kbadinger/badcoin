#!/usr/bin/env bash
#
# mine.sh — mine N blocks one at a time, with progress + auto-retry.
#
# The actual mining happens in badcoind; this just feeds it RPC calls in
# small batches so each call returns well within the client timeout (instead
# of one giant `generatetoaddress 1000` that blows past it). Safe to run
# inside tmux/screen so it survives a disconnect.
#
# Usage:
#   ./mine.sh [TARGET] [ADDRESS]
#
#   TARGET    number of blocks to mine            (default: 1000)
#   ADDRESS   address to mine to                  (default: built-in below)
#
# Env overrides:
#   BADCOIN_CLI   path to badcoin-cli             (auto-detected if unset)
#   DATADIR       data dir; passed as -datadir=   (only if set)
#   RPC_TIMEOUT   client RPC timeout in seconds    (default: 1800)
#
# Recommended: run detached so you can disconnect.
#   tmux new -s mining
#   ./mine.sh 1000
#   (detach: Ctrl+b then d   |   reattach: tmux attach -t mining)

set -u

TARGET="${1:-1000}"
ADDR="${2:-BRxdoDgDs2AhDZPQHKJNcJCZ89FXzUtwvA}"
RPC_TIMEOUT="${RPC_TIMEOUT:-1800}"

# --- locate badcoin-cli ------------------------------------------------------
if [ -n "${BADCOIN_CLI:-}" ]; then
  CLI_BIN="$BADCOIN_CLI"
elif [ -x "./src/badcoin-cli" ]; then
  CLI_BIN="./src/badcoin-cli"
elif [ -x "./badcoin/src/badcoin-cli" ]; then
  CLI_BIN="./badcoin/src/badcoin-cli"
elif command -v badcoin-cli >/dev/null 2>&1; then
  CLI_BIN="$(command -v badcoin-cli)"
else
  echo "ERROR: could not find badcoin-cli." >&2
  echo "       Set BADCOIN_CLI=/path/to/badcoin-cli and re-run." >&2
  exit 1
fi

# Assemble the CLI command with common flags.
CLI=("$CLI_BIN" "-rpcclienttimeout=${RPC_TIMEOUT}")
[ -n "${DATADIR:-}" ] && CLI+=("-datadir=${DATADIR}")

# --- sanity check: is the daemon reachable? ----------------------------------
if ! "${CLI[@]}" getblockcount >/dev/null 2>&1; then
  echo "ERROR: cannot reach badcoind via RPC." >&2
  echo "       Is the daemon running? (needs -noonion -maxtipage=120000000)" >&2
  echo "       If it uses a non-default data dir, set DATADIR=/path/to/badcoin-data" >&2
  exit 1
fi

start_height="$("${CLI[@]}" getblockcount)"
echo "$(date '+%Y-%m-%d %H:%M:%S')  starting at height ${start_height}, mining ${TARGET} block(s) to ${ADDR}"

# --- mine loop ---------------------------------------------------------------
mined=0
while [ "$mined" -lt "$TARGET" ]; do
  if "${CLI[@]}" generatetoaddress 1 "$ADDR" >/dev/null 2>&1; then
    mined=$((mined + 1))
    height="$("${CLI[@]}" getblockcount 2>/dev/null || echo '?')"
    echo "$(date '+%Y-%m-%d %H:%M:%S')  mined ${mined}/${TARGET}  (height=${height})"
  else
    echo "$(date '+%Y-%m-%d %H:%M:%S')  call failed (daemon busy/down?) — retrying in 30s"
    sleep 30
  fi
done

echo "$(date '+%Y-%m-%d %H:%M:%S')  done: mined ${mined} block(s)."
