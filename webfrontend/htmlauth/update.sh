#!/bin/bash
. ./_plugindirs.sh
home="$LBPHTMLAUTHDIR"

new="$home/alexa_remote_control.new"

# Replace the script only if the download is complete, otherwise update.php reports an error
wget --timeout=20 --tries=3 -O "$new" https://raw.githubusercontent.com/thorsten-gehrig/alexa-remote-control/master/alexa_remote_control.sh
if [ $? -ne 0 ] || ! grep -q '^check_status' "$new" || ! sh -n "$new"; then
	rm -f "$new"
	exit 1
fi

chmod +x "$new"
cp -p "$home/alexa_remote_control.sh" "$home/alexa_remote_control.backup"
mv "$new" "$home/alexa_remote_control.sh"
