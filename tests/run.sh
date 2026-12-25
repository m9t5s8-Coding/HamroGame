#!/usr/bin/env bash
# Runs all test groups. The quick "rules" group goes first and stops everything if the
# scripts do not even load; the rest are independent and run at the same time.
cd "$(dirname "$0")/.." || exit 1
out=$(mktemp -d)
trap 'rm -r "$out"' EXIT

forest=(climb sound ember creatures moss mosswalk mossstory choir voices sylvane fermata)

run() {
	local runner=test_runner
	[[ " ${forest[*]} " == *" $1 "* ]] && runner=forest_runner
	timeout 45 godot --headless --fixed-fps 60 --quit-after "$2" --path . \
		"res://tests/$runner.tscn" -- "$1" >"$out/$1" 2>&1
	# A broken script can exit cleanly, so also require the final summary line.
	grep -q ' 0 failed' "$out/$1" && ! grep -q 'SCRIPT ERROR' "$out/$1"
}
show() { grep -vE '^(Godot Engine.*)?$' "$out/$1" | head -60; }

run rules 300 || { show rules; echo "Stopped: rules failed"; exit 1; }
show rules
groups=(movement combat magic enemies boss world camera valley story walk dungeon elites ondru gear menus village answer "${forest[@]}")
pids=()
for g in "${groups[@]}"; do run "$g" 40000 & pids+=($!); done
status=0
for i in "${!pids[@]}"; do
	wait "${pids[$i]}" || { status=1; echo "FAILED GROUP: ${groups[$i]}"; }
	show "${groups[$i]}"
done
exit $status
