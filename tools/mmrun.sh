#!/bin/zsh
# Run Mini Micro with the given folder mounted as /usr (its startup.ms runs
# automatically), and optionally a second folder as /usr2.  Mini Micro can't
# quit itself, so this script kills it when the test script writes /usr/done
# (a file named "done" in the folder), or after a timeout, whichever is first.
# Usage: tools/mmrun.sh <usr-folder> [seconds] [usr2-folder]
MM="/Users/jstrout/archive/MiniScript-archive/MiniMicro.app/Contents/MacOS/Mini Micro"
DIR="${1:?usage: mmrun.sh <usr-folder> [seconds] [usr2-folder]}"
SECS="${2:-40}"
USR2="$3"
rm -f "$DIR/done"
if [[ -n "$USR2" ]]; then
	"$MM" -usr "$DIR" -usr2 "$USR2" > "$DIR/stdout.txt" 2>&1 &
else
	"$MM" -usr "$DIR" > "$DIR/stdout.txt" 2>&1 &
fi
PID=$!
for (( i = 0; i < SECS * 4; i++ )); do
	[[ -e "$DIR/done" ]] && break
	kill -0 $PID 2>/dev/null || break
	sleep 0.25
done
if [[ -e "$DIR/done" ]]; then echo "Test signaled done."; else echo "Timed out after $SECS s."; fi
kill $PID 2>/dev/null
wait $PID 2>/dev/null
echo "Files in $DIR:"; ls "$DIR"
