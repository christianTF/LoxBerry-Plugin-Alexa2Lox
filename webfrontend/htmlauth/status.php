<?php

// State of the connection to Amazon and the devices, for the web pages.
// With refresh=1 the device list is downloaded again.

require_once "loxberry_system.php";
require_once "lib/ui.php";

header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');

if (trim((string)$refresh_token) == '') {
	echo json_encode(array('state' => 'notoken'));
	exit;
}

$file = TMP . '/.alexa.devicelist.json';
$before = cached_devices() ? file_get_contents($file) : null;
if (!empty($_POST['refresh']) && $before !== null) {
	// The script only downloads the list if there is none
	unlink($file);
}

exec(LBPHTMLAUTHDIR . '/alexa_remote_control.sh -a 2>&1', $output, $exitcode);
$list = cached_devices();
$output = join("\n", $output);

if ($list && $exitcode == 0) {
	$state = 'ok';
} elseif (preg_match('/refresh_token|CSRF|log in failed/', $output)) {
	$state = 'login';
} else {
	$state = 'error';
}

if (!$list && $state == 'error' && $before !== null) {
	// Download failed: an old list is better than none for tts.php and start.sh
	file_put_contents($file, $before);
	$list = cached_devices();
}

echo json_encode(array('state' => $state, 'list' => $list));
