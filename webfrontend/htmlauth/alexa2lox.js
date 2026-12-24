/* Alexa2Lox plugin: speak, build the commands for Loxone, settings */
(function () {
	'use strict';
	const $ = (selector, root = document) => root.querySelector(selector);
	const $$ = (selector, root = document) => [...root.querySelectorAll(selector)];
	const data = JSON.parse($('#ax-data').textContent);
	const phrases = data.phrases;
	const fill = (text, ...values) => values.reduce((result, value) => result.replace('%s', () => value), text);
	const element = (tag, text, className) => { const e = document.createElement(tag); if (text !== undefined) e.textContent = text; if (className) e.className = className; return e; };

	function say(target, text, kind = '') {
		target.textContent = text;
		target.dataset.kind = kind;
	}

	// Families tts.php can talk to
	const speakers = { ECHO: 'round', KNIGHT: 'show', ROOK: 'spot', WHA: 'group' };
	const isEcho = device => Object.hasOwn(speakers, device.family);

	const state = $('#state');
	function showState(answer) {
		const list = answer.list;
		if (answer.state === 'ok') {
			const echos = list.devices.filter(isEcho);
			say(state, fill(phrases.CONNECTED, echos.length, echos.filter(d => d.online).length, list.today ? list.time : list.day + ' ' + list.time), 'ok');
		} else {
			say(state, { notoken: phrases.NO_TOKEN, login: phrases.LOGIN_FAILED }[answer.state] || phrases.AMAZON_ERROR, 'error');
		}
	}
	async function getState(refresh) {
		say(state, phrases.CHECKING);
		let answer;
		try {
			const response = await fetch('status.php', { method: 'POST', body: new URLSearchParams(refresh ? { refresh: 1 } : {}), credentials: 'same-origin' });
			if (!response.ok) throw new Error(response.status);
			answer = await response.json();
		} catch (error) {
			answer = { state: 'error' };
		}
		showState(answer);
		return answer;
	}

	/* ---- Speak ---- */
	const talk = $('#talk');
	if (talk && !data.token) {
		$('#setup').hidden = false;
		talk.hidden = true;
	} else if (talk) {
		const text = $('#text');
		const command = $('#command');
		const value = $('#value');
		const echos = $('#echos');
		const message = $('#message');
		const mode = () => talk.elements.mode.value;
		const inputs = () => $$('input', echos);
		const chosen = () => inputs().filter(i => i.checked).map(i => i.value);
		// The value of a command, vol:20
		const values = { vol: phrases.VALUE_VOL, textcommand: phrases.VALUE_TEXTCOMMAND, automation: phrases.VALUE_AUTOMATION };
		// These characters do not survive the way through the shell scripts
		const clean = input => input.replace(/["`$\\]/g, '').replace(/\s+/g, ' ').trim();

		let devices = [];
		const draw = list => {
			const before = echos.children.length ? chosen() : null;
			devices = list ? list.devices : [];
			const found = devices.filter(isEcho).sort((a, b) => b.online - a.online || a.name.localeCompare(b.name));
			echos.replaceChildren();
			const add = (name, label, kind, note) => {
				const tile = element('label', undefined, 'ax-echo' + (note ? ' ax-offline' : ''));
				const input = element('input');
				input.type = 'checkbox';
				input.value = name;
				input.dataset.role = 'none';
				input.checked = !!before && before.includes(name);
				const picture = element('span', undefined, 'ax-dev ax-' + kind);
				picture.setAttribute('aria-hidden', 'true');
				tile.append(input, picture, element('span', label, 'ax-name'));
				if (note) tile.append(element('small', note));
				echos.append(tile);
			};
			if (found.length > 1) add('ALL', phrases.ALL, 'all');
			found.forEach(d => add(d.name, d.name, speakers[d.family], d.online ? '' : phrases.OFFLINE));
			if (!chosen().length) {
				const first = inputs().find(i => i.value !== 'ALL');
				if (first) first.checked = true;
			}
			$('#noechos').hidden = !!found.length;
			$('#table').replaceChildren(...devices.map(d => {
				const row = element('tr');
				const name = element('th', d.name);
				name.scope = 'row';
				row.append(name, element('td', d.online ? phrases.ONLINE : phrases.OFFLINE), element('td', d.family), element('td', d.version || ''));
				return row;
			}));
			update();
		};

		// Path of the call. Loxone replaces <v> itself, so it must stay as it is.
		const path = variable => {
			const enc = encodeURIComponent;
			const names = chosen().map(enc).join(',');
			if (mode() === 'say') {
				return 'tts.php?device=' + names + '&text=' + (variable ? '<v>' : enc(clean(text.value))) + ($('#setvolume').checked ? '&vol=' + $('#volume').value : '');
			}
			const name = command.value;
			if (name === 'playerstate') return 'alexa.php?device=' + names + '&playerstate';
			return 'alexa.php?device=' + names + '&execute=' + name + (values[name] ? ':' + (variable ? '<v>' : enc(clean(value.value))) : '');
		};

		function update() {
			const speaking = mode() === 'say';
			$$('[data-mode]', talk).forEach(e => { e.hidden = e.dataset.mode !== mode(); });
			// start.sh knows one device per call
			const all = inputs().find(i => i.value === 'ALL');
			if (all) {
				all.closest('label').hidden = !speaking;
				if (!speaking) all.checked = false;
			}
			if (!speaking) chosen().slice(1).forEach(name => { inputs().find(i => i.value === name).checked = false; });
			if (!chosen().length) {
				const first = inputs().find(i => i.value !== 'ALL');
				if (first && !speaking) first.checked = true;
			}
			const name = command.value;
			$('#valuefield').hidden = !values[name];
			$('#valuefield label').textContent = values[name] || '';
			value.inputMode = name === 'vol' ? 'numeric' : 'text';
			$('#volumefield').hidden = !$('#setvolume').checked;
			$('#volumeout').textContent = $('#volume').value;
			$('#send').textContent = speaking ? phrases.SEND_SAY : phrases.SEND_DO;

			const base = window.location.pathname.replace(/[^/]*$/, '');
			const port = window.location.protocol === 'http:' && window.location.port ? ':' + window.location.port : '';
			$('#address').textContent = 'http://' + phrases.USER + ':' + phrases.PASSWORD + '@' + window.location.hostname + port;
			$('#fixed').textContent = chosen().length ? base + path(false) : phrases.CHOOSE;
			$('#variable').textContent = chosen().length ? base + path(true) : phrases.CHOOSE;
			$('#variablerow').hidden = !speaking && !values[name];
			$('#mqtthint').hidden = speaking || name !== 'playerstate';
			$$('[data-copy=fixed], [data-copy=variable]').forEach(b => { b.disabled = !chosen().length; });
		}

		talk.addEventListener('input', event => {
			const input = event.target;
			if (input.closest('#echos') && input.checked) {
				// "All" and single devices exclude each other
				inputs().forEach(i => { if (i !== input && (mode() === 'do' || input.value === 'ALL' || i.value === 'ALL')) i.checked = false; });
			}
			if (input === command) value.value = '';
			say(message, '');
			update();
		});

		talk.addEventListener('submit', async event => {
			event.preventDefault();
			event.stopPropagation();
			const names = chosen();
			const speaking = mode() === 'say';
			const field = speaking ? text : value;
			const needed = speaking || values[command.value];
			if (!names.length) return say(message, phrases.CHOOSE, 'error');
			if (needed && !clean(field.value)) { field.focus(); return say(message, phrases.MISSING, 'error'); }
			if (!speaking && command.value === 'vol' && !/^(\d{1,2}|100)$/.test(clean(value.value))) { field.focus(); return say(message, phrases.WRONG_VOL, 'error'); }
			const online = names[0] === 'ALL' ? names : names.filter(n => devices.some(d => d.name === n && d.online));
			$('#send').disabled = true;
			talk.classList.add('ax-busy');
			say(message, phrases.SENDING);
			try {
				const response = await fetch(path(false), { credentials: 'same-origin' });
				const answer = await response.text();
				const error = speaking ? null : answer.match(/ERROR: .*|Could not check device.*|Kein bekannter Befehl.*/);
				if (!response.ok) say(message, phrases.NOT_FOUND, 'error');
				else if (error) say(message, phrases.FAILED + ' ' + error[0], 'error');
				else say(message, names[0] === 'ALL' ? phrases.SENT_ALL : fill(phrases.SENT, (speaking ? online : names).join(', ')), 'ok');
			} catch (error) {
				say(message, phrases.FAILED + ' ' + error.message, 'error');
			}
			talk.classList.remove('ax-busy');
			$('#send').disabled = false;
		});

		$$('[data-copy]').forEach(button => button.addEventListener('click', async () => {
			const code = $('#' + button.dataset.copy);
			const label = button.textContent;
			let done = false;
			// navigator.clipboard needs https
			try { await navigator.clipboard.writeText(code.textContent); done = true; } catch (error) {
				window.getSelection().selectAllChildren(code);
				done = document.execCommand('copy');
			}
			if (!done) return;
			button.textContent = phrases.COPIED;
			setTimeout(() => { button.textContent = label; }, 1500);
		}));

		const load = async refresh => {
			$('#reload').disabled = true;
			const answer = await getState(refresh);
			if (answer.list) draw(answer.list);
			$('#reload').disabled = false;
		};
		$('#reload').addEventListener('click', () => load(true));
		draw(data.list);
		load(false);
	}

	/* ---- Settings ---- */
	const settings = $('#settings');
	if (settings) {
		const token = $('#Refresh_Token');
		const message = $('#message');
		const hint = () => { $('#tokenhint').hidden = !token.value.trim() || /^Atnr\|/.test(token.value.trim()); };
		token.addEventListener('input', hint);
		settings.addEventListener('input', () => say(message, phrases.UNSAVED));
		hint();
		$('#showtoken').addEventListener('click', event => {
			const show = token.type === 'password';
			token.type = show ? 'text' : 'password';
			event.target.setAttribute('aria-pressed', show);
			event.target.textContent = show ? phrases.HIDE : phrases.SHOW;
		});
		settings.addEventListener('submit', async event => {
			event.preventDefault();
			event.stopPropagation();
			token.value = token.value.trim();
			$('#save').disabled = true;
			say(message, phrases.SAVING);
			try {
				const response = await fetch('DatenWrite.php', { method: 'POST', body: new URLSearchParams(new FormData(settings)), credentials: 'same-origin' });
				if (!response.ok) throw new Error(response.status + ' ' + response.statusText);
				say(message, phrases.SAVED, 'ok');
				await getState(false);
			} catch (error) {
				say(message, phrases.NOT_SAVED + ' ' + error.message, 'error');
			}
			$('#save').disabled = false;
		});
		if (data.token) getState(false);
		else showState({ state: 'notoken' });

		const button = $('#update');
		button.addEventListener('click', async () => {
			button.disabled = true;
			say($('#updatemessage'), phrases.UPDATING);
			try {
				const response = await fetch('update.php', { credentials: 'same-origin' });
				if (!response.ok) throw new Error();
				$('#version').textContent = (await response.json()).version;
				say($('#updatemessage'), phrases.UPDATED, 'ok');
			} catch (error) {
				say($('#updatemessage'), phrases.UPDATE_FAILED, 'error');
			}
			button.disabled = false;
		});
	}
})();
