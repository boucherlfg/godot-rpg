#!/usr/bin/env bash
# Runs every tests/test_*.gd headless. Usage: GODOT=/path/to/godot tests/run.sh   (GODOT defaults to `godot`)
cd "$(dirname "$0")/.." || exit 1
GODOT=${GODOT:-godot}
status=0
for t in tests/test_*.gd; do
	[ "$t" = tests/test_base.gd ] && continue
	out=$(timeout 300 "$GODOT" --headless --path . --script "$t" 2>&1)
	echo "$out" | grep -E "FAIL|OK$|FAILED$"
	if echo "$out" | grep -qE "SCRIPT ERROR|Parse Error|FAIL"; then
		echo "$out" | grep -E "SCRIPT ERROR|Parse Error" | head -5
		status=1
	fi
	echo "$out" | grep -qE ": OK$" || status=1
done
exit $status
