<?php
require_once "loxberry_system.php";
require_once "loxberry_io.php";
require_once "lib/ui.php";

$mqttcred = mqtt_connectiondetails();
$version = exec(LBPHTMLAUTHDIR . '/alexa_remote_control.sh --version');

page_start(2);
?>
<form id="settings" action="DatenWrite.php" method="post" data-ajax="false" novalidate>
	<h2>Amazon</h2>
	<p class="ax-text"><?=t('SETTINGS.AMAZON')?> <a href="https://wiki.loxberry.de/plugins/alexa2lox/alexa2lox_refresh_token_erzeugen" target="_blank"><?=t('SETUP.WIKI')?></a></p>
	<div class="ax-row">
		<label for="Refresh_Token"><?=t('SETTINGS.TOKEN')?></label>
		<div>
			<div class="ax-with"><input type="password" id="Refresh_Token" name="Refresh_Token" value="<?=h($refresh_token)?>" placeholder="Atnr|…" autocomplete="off" spellcheck="false" autocapitalize="off" data-role="none">
				<button type="button" class="ax-btn" id="showtoken" aria-pressed="false" data-role="none"><?=t('SETTINGS.SHOW')?></button></div>
			<p class="ax-soft" id="tokenhint" hidden><?=t('SETTINGS.TOKEN_HINT')?></p>
			<p class="ax-state"><span id="state" role="status"></span></p>
		</div>
	</div>
	<div class="ax-row">
		<label for="listDelimiter"><?=t('SETTINGS.DELIMITER')?></label>
		<div>
			<input type="text" id="listDelimiter" name="listDelimiter" value="<?=h($listDelimiter === null ? '|' : $listDelimiter)?>" class="ax-short" autocomplete="off" data-role="none">
			<p class="ax-soft"><?=t('SETTINGS.DELIMITER_HELP')?></p>
		</div>
	</div>
	<div class="ax-actions">
		<button type="submit" class="ax-btn ax-main" id="save" data-role="none"><?=t('SETTINGS.SAVE')?></button>
		<span class="ax-msg" id="message" role="status"></span>
	</div>
</form>

<h2><?=t('SETTINGS.SCRIPT')?></h2>
<p class="ax-text"><?=t('SETTINGS.SCRIPT_TEXT')?> <a href="https://blog.loetzimmer.de/2021/09/alexa-remote-control-shell-script.html" target="_blank">blog.loetzimmer.de</a></p>
<div class="ax-actions">
	<span><?=t('SETTINGS.VERSION')?> <b id="version"><?=$version ? h($version) : t('SETTINGS.NO_VERSION')?></b></span>
	<button type="button" class="ax-btn" id="update" data-role="none"><?=t('SETTINGS.UPDATE')?></button>
	<span class="ax-msg" id="updatemessage" role="status"></span>
</div>

<h2>MQTT</h2>
<p class="ax-text"><?=t('SETTINGS.MQTT_TEXT')?> <code>alexa2lox/#</code></p>
<p class="ax-text"><b><?=!empty($mqttcred['brokerhost']) ? t('SETTINGS.MQTT_OK') : t('SETTINGS.MQTT_MISSING')?></b></p>
<?php
page_end();
