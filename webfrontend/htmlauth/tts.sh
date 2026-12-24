#!/bin/bash

# Sends one text to one device. Is called by tts.php in the background:
#    tts.sh <devicename> <text>
#
# All instances of alexa_remote_control.sh use the same file /tmp/.alexa.cmd for their
# command (write, send, delete). Therefore, only one of them may run at the same time.

DEVICE="$1"
TEXT="$2"
home=$(dirname "$0")

LOCKWAIT=120	# Seconds to wait for other texts, then give up
CMDTIMEOUT=60	# Seconds one call may take, so that it cannot block the others forever
RETRIES=3		# Number of retries on "Rate exceeded"
RETRYDELAY=3	# Seconds to wait before a retry
PAUSE=2			# Seconds between two texts, Amazon rejects commands that follow too fast

# The lock is on this script itself. It only needs to be readable, and no lockfile is necessary.
exec 9<"$0"
if ! flock -w $LOCKWAIT 9 ; then
	echo "tts.sh: $DEVICE: Gave up after waiting $LOCKWAIT seconds for other texts" >&2
	exit 1
fi

RETRY=0
while true ; do
	OUTPUT=$(timeout $CMDTIMEOUT "$home/alexa_remote_control.sh" -d "$DEVICE" -e "speak:$TEXT" 9<&-)

	# alexa_remote_control.sh ends with exit code 0 even if Amazon has rejected the command.
	# It prints "sending cmd:<text> ... customerid:<id>" and then the answer from Amazon. Only check
	# the answer, as the text itself may also contain "Rate exceeded".
	case "${OUTPUT##* customerid:}" in
	*"Rate exceeded"*)
		;;
	*)
		break
		;;
	esac

	if [ $RETRY -ge $RETRIES ] ; then
		echo "tts.sh: $DEVICE: Amazon still answers \"Rate exceeded\" after $RETRIES retries, giving up" >&2
		break
	fi
	RETRY=$((RETRY+1))
	sleep $RETRYDELAY
done

sleep $PAUSE
