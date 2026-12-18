#!/bin/zsh
# Multi-model review council: one round.
#   run_round.sh <round> [seat ...]        default seats: codex grok gemini
#
# Each seat gets the same briefing (00_briefing.md), the summaries of earlier
# rounds (r*_summary.md, written by the human/Claude judge), its own role from
# roles.md, and this round's task (r<N>_task.md). Seats run in parallel; output
# goes to r<N>_<seat>.md. A watchdog kills a seat that hangs, and an empty
# answer is retried once.
#
# Grok's seat (grok-4.7, no tools, no web search) was usually the
# "outsider" red team: the first-time visitor, the non-church teenager,
# the beginner who has never used AI.
#
# The original prompts were in Korean; they are translated here.
set -u
D="${0:A:h}"; N=$1; shift; SEATS=($@); (( $#SEATS )) || SEATS=(codex grok gemini); cd "$D"
GROK_BIN=${GROK_BIN:-grok}
LIMIT=480   # seconds per seat

COMMON="You are one seat of a 4-model review council (Claude, Codex, Grok, Gemini). Read the briefing and the earlier round summaries below and answer this round's task.
Rules: do not use web search, file reading or shell tools; answer from the briefing only. Mark anything not in the briefing as a guess. No praise, no comfort, no generic advice: only concrete points specific to this case. Do not create or edit files; print the answer only. About 2,500 characters. Do not open with praise.
"
PREV=""; for f in r*_summary.md(N); do [[ $f == r${N}_summary.md ]] || PREV+=$'\n\n'"$(cat $f)"; done
PG=(perl -e 'setpgrp(0,0); exec @ARGV')   # own process group so the watchdog can kill the whole tree

watch() {
  local pid=$1 out=$2 seat=$3 t=0 last=-1 still=0 cur
  while kill -0 $pid 2>/dev/null; do
    sleep 5; (( t += 5 )); cur=$(wc -c < $out)
    if (( cur > 0 && cur == last )); then (( still += 5 )); else still=0; fi; last=$cur
    if (( t >= LIMIT )) || { (( still >= 60 )) && [[ $seat == gemini ]]; }; then
      kill -9 -- -$pid 2>/dev/null || kill -9 $pid 2>/dev/null
      echo "[watchdog] killed at ${t}s (output ${cur} bytes, stalled ${still}s)" >> r${N}_$seat.err; break
    fi
  done
}

run_seat() {
  local seat=$1 try P pid
  ROLE=$(sed -n "/^## $seat/,/^## /p" roles.md | sed '1d;$d')
  printf '%s\n[Your seat]\n%s\n\n[Briefing]\n%s\n\n[Earlier rounds]\n%s\n\n[This round]\n%s\n' \
    "$COMMON" "$ROLE" "$(cat 00_briefing.md)" "${PREV:-none (round 1)}" "$(cat r${N}_task.md)" > p_r${N}_$seat.txt
  P="$(cat p_r${N}_$seat.txt)"
  for try in 1 2; do
    case $seat in
      codex)  $PG codex exec --skip-git-repo-check -s read-only "$P" < /dev/null > r${N}_codex.md 2>> r${N}_codex.err & ;;
      grok)   $PG $GROK_BIN -m grok-4.7 --max-turns 1 --disable-web-search -p "Answer directly without using tools.

$P" < /dev/null > r${N}_grok.md 2>> r${N}_grok.err & ;;
      gemini) $PG agy --mode plan --print-timeout 550s --log-file r${N}_gemini.log -p "Do not use shell or terminal tools. Answer directly without using any tool.

$P" < /dev/null > r${N}_gemini.md 2>> r${N}_gemini.err & ;;
    esac
    pid=$!; watch $pid r${N}_$seat.md $seat
    (( $(wc -c < r${N}_$seat.md) > 200 )) && break
    echo "[watchdog] empty output (try $try)" >> r${N}_$seat.err
  done
}

pids=(); for s in $SEATS; do run_seat $s > /dev/null 2>&1 & pids+=($!); done
for p in $pids; do wait $p; done
for s in $SEATS; do printf '%s %s bytes %s\n' $s $(wc -c < r${N}_$s.md) "$(grep '\[watchdog\]' r${N}_$s.err 2>/dev/null | tail -1)"; done
