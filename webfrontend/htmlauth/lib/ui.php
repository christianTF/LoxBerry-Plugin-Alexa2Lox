<?php

// Common parts of the web pages

require_once "loxberry_system.php";
require_once "loxberry_web.php";
require_once LBPHTMLAUTHDIR . "/lib/alexa_env.php";

$L = LBSystem::readlanguage("language.ini");

$navbar[1]['Name'] = $L['NAV.TALK'];
$navbar[1]['URL'] = 'index.php';
$navbar[2]['Name'] = $L['NAV.SETTINGS'];
$navbar[2]['URL'] = 'settings.php';
$navbar[99]['Name'] = $L['NAV.LOG'];
$navbar[99]['URL'] = '/admin/system/tools/logfile.cgi?logfile=system_tmpfs/apache2/php.log&header=html&format=template';
$navbar[99]['target'] = '_blank';

// Escape text for html
function h($text)
{
	return htmlspecialchars(is_scalar($text) ? (string)$text : '', ENT_QUOTES, 'UTF-8');
}

// Escaped phrase
function t($key)
{
	global $L;
	return h(isset($L[$key]) ? $L[$key] : $key);
}

// Data for the scripts. HEX_TAG and HEX_AMP: a device name must not end the script element
function json_block($id, $data)
{
	return '<script type="application/json" id="' . $id . '">' . json_encode($data, JSON_HEX_TAG | JSON_HEX_AMP | JSON_UNESCAPED_UNICODE) . "</script>\n";
}

// Devices in the cache of alexa_remote_control.sh, null if there is no valid list
function cached_devices()
{
	$file = TMP . '/.alexa.devicelist.json';
	clearstatcache();
	$list = is_readable($file) ? json_decode(file_get_contents($file), true) : null;
	if (!isset($list['devices']) || !is_array($list['devices'])) {
		return null;
	}
	$devices = array();
	foreach ($list['devices'] as $device) {
		if (!is_array($device) || !isset($device['accountName']) || !is_string($device['accountName'])) {
			continue;
		}
		$devices[] = array(
			'name' => $device['accountName'],
			'family' => isset($device['deviceFamily']) ? $device['deviceFamily'] : '',
			'online' => !empty($device['online']),
			'version' => isset($device['softwareVersion']) ? $device['softwareVersion'] : '',
		);
	}
	return array('time' => date('H:i', filemtime($file)), 'day' => date('d.m.', filemtime($file)), 'today' => date('Y-m-d', filemtime($file)) == date('Y-m-d'), 'devices' => $devices);
}

function page_start($active)
{
	global $navbar;
	$navbar[$active]['active'] = true;
	LBWeb::lbheader("Alexa2Lox " . LBSystem::pluginversion(), "https://wiki.loxberry.de/plugins/alexa2lox/", "help.html");
	echo '<link rel="stylesheet" href="alexa2lox.css?v=' . filemtime(LBPHTMLAUTHDIR . '/alexa2lox.css') . '">' . "\n";
	echo '<div class="ax">' . "\n";
}

// Phrases for the scripts are those of the section JS
function page_end()
{
	global $L, $refresh_token;
	$phrases = array();
	foreach ($L as $key => $text) {
		if (strncmp($key, 'JS.', 3) == 0) {
			$phrases[substr($key, 3)] = $text;
		}
	}
	echo "</div>\n" . json_block('ax-data', array('phrases' => $phrases, 'token' => trim((string)$refresh_token) != '', 'list' => cached_devices()));
	echo '<script src="alexa2lox.js?v=' . filemtime(LBPHTMLAUTHDIR . '/alexa2lox.js') . '"></script>' . "\n";
	LBWeb::lbfooter();
}
