<?php
require_once "loxberry_system.php";
require_once "lib/ui.php";

page_start(1);
?>
<div id="setup" hidden>
	<h2><?=t('SETUP.TITLE')?></h2>
	<p class="ax-text"><?=t('SETUP.TEXT')?></p>
	<p><a class="ax-btn ax-main" href="settings.php" data-ajax="false" data-role="none"><?=t('SETUP.BUTTON')?></a>
		<a href="https://wiki.loxberry.de/plugins/alexa2lox/alexa2lox_refresh_token_erzeugen" target="_blank"><?=t('SETUP.WIKI')?></a></p>
</div>

<form id="talk" novalidate data-ajax="false">
	<p class="ax-state"><span id="state" role="status"></span> <button type="button" class="ax-link" id="reload" data-role="none"><?=t('TALK.RELOAD')?></button></p>

	<div class="ax-mode" role="radiogroup" aria-label="<?=t('TALK.MODE')?>">
		<label><input type="radio" name="mode" value="say" checked data-role="none"><span><?=t('TALK.SAY')?></span></label>
		<label><input type="radio" name="mode" value="do" data-role="none"><span><?=t('TALK.DO')?></span></label>
	</div>

	<div data-mode="say">
		<label class="ax-label" for="text"><?=t('TALK.TEXT')?></label>
		<textarea id="text" rows="2" maxlength="500" data-role="none"><?=t('TALK.EXAMPLE')?></textarea>
	</div>
	<div data-mode="do" class="ax-do" hidden>
		<div><label class="ax-label" for="command"><?=t('TALK.COMMAND')?></label>
			<select id="command" data-role="none">
<?php foreach (array('MUSIC' => array('play', 'pause', 'next', 'prev', 'shuffle', 'vol'), 'TELL' => array('weather', 'traffic', 'flashbriefing', 'goodmorning', 'singasong', 'tellstory'), 'OWN' => array('textcommand', 'automation', 'playerstate')) as $group => $commands) { ?>
				<optgroup label="<?=t("COMMANDS.$group")?>">
<?php foreach ($commands as $command) { ?>
					<option value="<?=$command?>"><?=t('COMMANDS.' . strtoupper($command))?></option>
<?php } ?>
				</optgroup>
<?php } ?>
			</select></div>
		<div id="valuefield" hidden><label class="ax-label" for="value"></label>
			<input type="text" id="value" autocomplete="off" data-role="none"></div>
	</div>

	<fieldset>
		<legend class="ax-label"><?=t('TALK.WHERE')?></legend>
		<div class="ax-echos" id="echos"></div>
		<p class="ax-soft" id="noechos" hidden><?=t('TALK.NO_ECHOS')?></p>
	</fieldset>

	<div data-mode="say" class="ax-volume">
		<label><input type="checkbox" id="setvolume" data-role="none"> <?=t('TALK.VOLUME')?></label>
		<span id="volumefield" hidden><input type="range" id="volume" min="1" max="100" value="40" aria-label="<?=t('TALK.VOLUME')?>" data-role="none"> <output for="volume" id="volumeout">40</output></span>
	</div>

	<div class="ax-actions">
		<button type="submit" class="ax-btn ax-main" id="send" data-role="none"></button>
		<span class="ax-msg" id="message" role="status"></span>
	</div>

	<section class="ax-loxone">
		<h2><?=t('LOXONE.TITLE')?></h2>
		<p class="ax-text"><?=t('LOXONE.TEXT')?></p>
		<dl>
			<div><dt><?=t('LOXONE.ADDRESS')?></dt><dd><code id="address"></code><button type="button" class="ax-btn" data-copy="address" aria-label="<?=t('LOXONE.COPY')?>: <?=t('LOXONE.ADDRESS')?>" data-role="none"><?=t('LOXONE.COPY')?></button></dd></div>
			<div><dt><?=t('LOXONE.FIXED')?></dt><dd><code id="fixed"></code><button type="button" class="ax-btn" data-copy="fixed" aria-label="<?=t('LOXONE.COPY')?>: <?=t('LOXONE.FIXED')?>" data-role="none"><?=t('LOXONE.COPY')?></button></dd></div>
			<div id="variablerow"><dt><?=t('LOXONE.VARIABLE')?></dt><dd><code id="variable"></code><button type="button" class="ax-btn" data-copy="variable" aria-label="<?=t('LOXONE.COPY')?>: <?=t('LOXONE.VARIABLE')?>" data-role="none"><?=t('LOXONE.COPY')?></button></dd></div>
		</dl>
		<p class="ax-soft"><?=t('LOXONE.ADDRESS_HELP')?> <span id="mqtthint" hidden><?=t('LOXONE.PLAYERSTATE')?> <code>alexa2lox/#</code></span></p>
	</section>

	<details>
		<summary><?=t('DEVICES.TITLE')?></summary>
		<table>
			<thead><tr><th scope="col"><?=t('DEVICES.NAME')?></th><th scope="col"><?=t('DEVICES.STATE')?></th><th scope="col"><?=t('DEVICES.TYPE')?></th><th scope="col"><?=t('DEVICES.FIRMWARE')?></th></tr></thead>
			<tbody id="table"></tbody>
		</table>
	</details>
</form>
<?php
page_end();
