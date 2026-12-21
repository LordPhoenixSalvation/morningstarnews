#!/bin/bash
# ============================================================================
#  run_prompt.sh — hand ONE prompt to a fresh AI conversation and wait for it
# ============================================================================
#  Used by run_agent.sh and newsletter.sh. Creates a new conversation, posts
#  the prompt, waits for the conversation to reach 'done', and exits 0.
#
#  Usage:  run_prompt.sh "<name for the conversation>" "<the whole prompt>"
# ============================================================================
set -euo pipefail
source "$(dirname "$0")/config.sh"

NAME="$1"
PROMPT="$2"

if [ "${DRY_RUN:-0}" = "1" ]; then
  printf '%s\n' "$PROMPT"
  exit 0
fi

CONV=$(rool-llm new "${AGENT_SPEAKER:-rool}" -name "$NAME" 2>/dev/null | tail -1 || true)
if [[ "${CONV:-}" != /agents/* ]]; then
  echo "could not create a conversation for: $NAME" >&2
  exit 1
fi
echo "$(date -u +%FT%TZ) $CONV" >> "$JOBS_DIR/conversations.log"

rool-llm say "$CONV" "$PROMPT"

conv_dir="$CONV"
[ -d "$conv_dir" ] || conv_dir="/agents/$(basename "$(dirname "$CONV")")/conversations/$(basename "$CONV")"
# NOTE: the state file does not exist until the run finishes. A missing file
# means "still working", never "already done" - an earlier version treated it
# that way and returned instantly, so pass 2 of a split run started before the
# brief was written and the whole paper was skipped.
waited=0
while :; do
  st=""
  if [ -f "$conv_dir/state" ]; then
    st=$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1])).get("state",""))' "$conv_dir/state" 2>/dev/null || echo "")
  fi
  [ "$st" = "done" ] && break
  sleep 5
  waited=$((waited + 5))
  if [ "$waited" -ge 2700 ]; then
    echo "agent still running after 45 minutes - giving up waiting ($NAME)" >&2
    exit 1
  fi
done
[ "$waited" -gt 0 ] && echo "$NAME finished after ${waited}s" >&2
exit 0
