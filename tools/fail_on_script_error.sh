#!/usr/bin/env bash
# Runs a command (a Godot test run) and fails if it fails, or if Godot printed a SCRIPT ERROR.
# A script error aborts the function it happens in but lets the run carry on, so a test can
# skip its remaining checks and still exit 0. This catches that.
# Usage: tools/fail_on_script_error.sh godot --headless --path . -s tests/run_tests.gd
set -o pipefail
log="$(mktemp)"
"$@" 2>&1 | tee "$log"
status=$?
if grep -q "SCRIPT ERROR" "$log"; then
	echo
	echo "::error::Godot printed $(grep -c 'SCRIPT ERROR' "$log") SCRIPT ERROR(s); see above."
	grep -A2 "SCRIPT ERROR" "$log"
	status=1
fi
rm -f "$log"
exit $status
