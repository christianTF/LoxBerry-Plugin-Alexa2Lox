#!/bin/sh

# Stand-in for alexa_remote_control.sh, without access to Amazon. Like the original, it writes the
# command to ${TMP}/.alexa.cmd, sends the content of this file, deletes it, prints the answer and
# ends with exit code 0.
#
# "Sending" means: One line "<device>|<volume>|<text>" in ${TMP}/received.
# Rejected commands ("Rate exceeded") are written to ${TMP}/rejected instead. ${TMP}/reject contains
# the number of commands to reject.
#
# The delays are longer than in reality, so that simultaneous calls overlap in every test run.

while [ "$#" -gt 0 ] ; do
	case "$1" in
		-d)
			DEVICE=$2
			shift
			;;
		-e)
			COMMAND=$2
			shift
			;;
		*)
			echo "ERROR: unknown option ${1}"
			exit 1
			;;
	esac
	shift
done

printf 'sending cmd:%s to dev:%s type:TYPE serial:SERIAL customerid:CUSTOMER\n' "${COMMAND}" "${DEVICE}"

printf '%s|%s|%s\n' "${DEVICE}" "${SPEAKVOL}" "${COMMAND#speak:}" > "${TMP}/.alexa.cmd"
sleep 0.5

REJECT=$(cat "${TMP}/reject" 2>/dev/null || echo 0)
if [ "${REJECT}" -gt 0 ] ; then
	echo $((REJECT-1)) > "${TMP}/reject"
	cat "${TMP}/.alexa.cmd" >> "${TMP}/rejected"
	printf 'Rate exceeded: Too many requests.'
else
	cat "${TMP}/.alexa.cmd" >> "${TMP}/received"
fi
sleep 0.5

rm -f "${TMP}/.alexa.cmd"
echo
