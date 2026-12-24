#!/bin/bash

# Tests for start.sh together with alexa_remote_control.sh and a stand-in for curl (see stubs/),
# without access to Amazon. Works in a temporary directory. Needs jq.

REPO=$(cd "$(dirname "$0")/.." && pwd)
export TEST_DIR=$(mktemp -d)
FAILED=0

trap 'rm -rf "$TEST_DIR"' EXIT

mkdir -p "$TEST_DIR/bin" "$TEST_DIR/home/config/system" "$TEST_DIR/config"
export TMP="$TEST_DIR/tmp"
cp -r "$REPO/webfrontend/htmlauth" "$TEST_DIR/htmlauth"
cp "$REPO/tests/stubs/curl" "$TEST_DIR/bin/"
chmod +x "$TEST_DIR"/htmlauth/*.sh "$TEST_DIR/bin/curl"	# As the plugin installation does
echo '{ "Mqtt": { "Udpinport": "11884" } }' > "$TEST_DIR/home/config/system/general.json"
echo "REFRESH_TOKEN=test" > "$TEST_DIR/config/amazon.cfg"

# Set the directories as the plugin installation does, and use the temporary directory instead of /tmp
sed -i "s#REPLACELBHOMEDIR#$TEST_DIR/home#; s#REPLACELBPHTMLAUTHDIR#$TEST_DIR/htmlauth#; s#REPLACELBPCONFIGDIR#$TEST_DIR/config#; s#^TMP=.*#TMP=\"$TMP\"#" \
	"$TEST_DIR/htmlauth/_plugindirs.sh"

# alexa_remote_control.sh uses /usr/bin/curl if CURL is not set
export CURL="$TEST_DIR/bin/curl"
export PATH="$TEST_DIR/bin:$PATH"

# Call start.sh as alexa.php does
start() {
	( cd "$TEST_DIR/htmlauth" && ./start.sh "$@" ) > "$TEST_DIR/output" 2>&1
}

start_test() {
	echo "$1"
	rm -rf "$TMP"
	mkdir "$TMP"
	cat > "$TMP/.alexa.devicelist.json" <<-JSON
	{ "devices": [
		{ "accountName": "Küche", "deviceFamily": "ECHO", "deviceType": "T1", "serialNumber": "S-KUECHE", "online": true },
		{ "accountName": "Bad", "deviceFamily": "KNIGHT", "deviceType": "T2", "serialNumber": "S-BAD", "online": true },
		{ "accountName": "Büro oben", "deviceFamily": "ROOK", "deviceType": "T3", "serialNumber": "S-BUERO", "online": true },
		{ "accountName": "Keller", "deviceFamily": "ECHO", "deviceType": "T1", "serialNumber": "S-KELLER", "online": false },
		{ "accountName": "Handy", "deviceFamily": "VOX", "deviceType": "T4", "serialNumber": "S-HANDY", "online": true }
	] }
	JSON
	jq -r '.devices[] | "\(.accountName)=\(.deviceType)=\(.serialNumber)=\(.deviceFamily)"' "$TMP/.alexa.devicelist.json" > "$TMP/.alexa.devicelist.txt"
	: > "$TMP/.alexa.cookie"
	: > "$TEST_DIR/received"
	: > "$TEST_DIR/player"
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
		grep "ERROR" "$TEST_DIR/output"
		FAILED=1
	fi
}

received() {
	LC_ALL=C sort "$TEST_DIR/received"
}


for OPTION in --d --device ; do
	start_test "Volume of all devices with $OPTION"
	start $OPTION ALL --execute vol:35
	check "Every Echo that is online has got the volume exactly once" "$(printf '%s\n' "S-BAD|35" "S-BUERO|35" "S-KUECHE|35")" "$(received)"
done


start_test "Volume of one device"
start --device bad --execute vol:20
check "Only this device has got the volume" "S-BAD|20" "$(received)"
check "The player state is queried" "1" "$(grep -c 'deviceSerialNumber=S-BAD&' "$TEST_DIR/player")"


start_test "Device name with a space"
start --device "Büro%20oben" --execute vol:20
check "Only this device has got the volume" "S-BUERO|20" "$(received)"


start_test "Unknown device"
start --device Garage --execute vol:20
check "No device has got the volume" "" "$(received)"
check "There is an error message" "1" "$(grep -c 'ERROR: unknown device' "$TEST_DIR/output")"


if [ $FAILED -ne 0 ] ; then
	echo "Tests failed"
	exit 1
fi
echo "All tests passed"
