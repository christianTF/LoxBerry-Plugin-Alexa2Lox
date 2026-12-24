#!/bin/bash

# Tests for tts.php with a stand-in for alexa_remote_control.sh (see stubs/), without access to Amazon.
# Works in a temporary directory. Needs php-cli and procps.

REPO=$(cd "$(dirname "$0")/.." && pwd)
export TEST_DIR=$(mktemp -d)
TMPDIR_PLUGIN="$TEST_DIR/tmp"
FAILED=0

trap 'pkill -f "$TEST_DIR/htmlauth/" ; rm -rf "$TEST_DIR"' EXIT

mkdir "$TEST_DIR/config"
cp -r "$REPO/webfrontend/htmlauth" "$TEST_DIR/htmlauth"
cp "$REPO/tests/stubs/alexa_remote_control.sh" "$TEST_DIR/htmlauth/"
chmod +x "$TEST_DIR"/htmlauth/*.sh	# As the plugin installation does
echo "REFRESH_TOKEN=test" > "$TEST_DIR/config/amazon.cfg"

# Use the temporary directory instead of /tmp
sed -i "s#/tmp#$TMPDIR_PLUGIN#" "$TEST_DIR/htmlauth/lib/alexa_env.php"

# Call tts.php like a web request. Apache on the LoxBerry runs with LANG=C.
# Parameters: device=... text=... vol=...
request() {
	( cd "$TEST_DIR/htmlauth" && LC_ALL=C php -d include_path=".:$REPO/tests/stubs" \
		-d auto_prepend_file="$REPO/tests/stubs/request.php" tts.php "$@" ) >> "$TEST_DIR/output" 2>> "$TEST_DIR/errors"
}

# Wait until all background processes have ended
wait_idle() {
	for (( i=0; i<240; i++ )) ; do
		pgrep -f "$TEST_DIR/htmlauth/" > /dev/null || return
		sleep 0.5
	done
	echo "   Background processes are still running after 120 seconds"
	FAILED=1
}

start_test() {
	echo "$1"
	rm -rf "$TMPDIR_PLUGIN"
	mkdir "$TMPDIR_PLUGIN"
	cat > "$TMPDIR_PLUGIN/.alexa.devicelist.json" <<-JSON
	{ "devices": [
		{ "accountName": "Küche", "deviceFamily": "ECHO", "online": true },
		{ "accountName": "Bad", "deviceFamily": "ECHO", "online": true },
		{ "accountName": "Büro oben", "deviceFamily": "KNIGHT", "online": true },
		{ "accountName": "Oma's Zimmer", "deviceFamily": "ROOK", "online": true }
	] }
	JSON
	: > "$TMPDIR_PLUGIN/received"
	: > "$TMPDIR_PLUGIN/rejected"
	: > "$TEST_DIR/output"
	: > "$TEST_DIR/errors"
}

# Parameters: description, expected, actual
check() {
	if [ "$2" == "$3" ] ; then
		echo "   ok: $1"
	else
		echo "   FAILED: $1"
		echo "   --- expected:"
		echo "$2"
		echo "   --- actual:"
		echo "$3"
		echo "   --- errors:"
		grep "tts.sh:" "$TEST_DIR/errors"
		FAILED=1
	fi
}

received() {
	LC_ALL=C sort "$TMPDIR_PLUGIN/received"
}


start_test "One text to one device"
request "device=bad" "text=Das Essen ist fertig" "vol=30"
wait_idle
check "Device, volume and text have arrived" "Bad|30|Das Essen ist fertig" "$(received)"


start_test "Four requests at the same time, one device each"
SECONDS=0
PIDS=()
for DEVICE in "Küche" "Bad" "Büro oben" "Oma's Zimmer" ; do
	request "device=$DEVICE" "text=Text für $DEVICE" "vol=20" &
	PIDS+=($!)
done
wait "${PIDS[@]}"
DURATION=$SECONDS
wait_idle
check "Every device has got its own text exactly once" "$(LC_ALL=C sort <<-LIST
	Küche|20|Text für Küche
	Bad|20|Text für Bad
	Büro oben|20|Text für Büro oben
	Oma's Zimmer|20|Text für Oma's Zimmer
	LIST
	)" "$(received)"
# One after the other, the texts take at least 4 x 1 second plus the pauses in between
check "The requests did not wait for the texts" "yes" "$( [ $DURATION -lt 4 ] && echo yes || echo "no, $DURATION seconds" )"


start_test "One request for all devices"
request "device=ALL" "text=Es klingelt"
wait_idle
check "Every device has got the text exactly once" "$(LC_ALL=C sort <<-LIST
	Küche||Es klingelt
	Bad||Es klingelt
	Büro oben||Es klingelt
	Oma's Zimmer||Es klingelt
	LIST
	)" "$(received)"


start_test "Amazon answers \"Rate exceeded\" twice"
echo 2 > "$TMPDIR_PLUGIN/reject"
request "device=Bad" "text=Hallo"
wait_idle
check "The text has arrived after the retries" "Bad||Hallo" "$(received)"
check "Two attempts were rejected" "2" "$(wc -l < "$TMPDIR_PLUGIN/rejected")"


start_test "Amazon always answers \"Rate exceeded\""
echo 1000 > "$TMPDIR_PLUGIN/reject"
request "device=Bad" "text=Hallo"
wait_idle
check "It ends after three retries" "4" "$(wc -l < "$TMPDIR_PLUGIN/rejected")"
check "There is an error message" "1" "$(grep -c 'tts.sh: Bad: .*giving up' "$TEST_DIR/errors")"


start_test "The text itself contains \"Rate exceeded\""
request "device=Bad" "text=Rate exceeded"
wait_idle
check "The text is not repeated" "Bad||Rate exceeded" "$(received)"


start_test "Special characters"
while IFS= read -r TEXT ; do
	: > "$TMPDIR_PLUGIN/received"
	request "device=Küche" "text=$TEXT"
	wait_idle
	check "$TEXT" "Küche||$TEXT" "$(received)"
done <<'TEXTS'
Öffne die Tür, es ist kühl und schön
Wie geht's dir?
Sie sagt "Hallo" und 'Tschüss'
<amazon:effect name="whispered">Pst, es ist spät</amazon:effect>
100 % & mehr; (fast) * alles #1
TEXTS


if [ $FAILED -ne 0 ] ; then
	echo "Tests failed"
	exit 1
fi
echo "All tests passed"
