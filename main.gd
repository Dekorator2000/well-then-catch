extends Node2D

# --- Налаштування (можна сміливо змінювати) ---
const STEPS := 5                 # кількість "сегментів" у жолобі
const START_INTERVAL := 0.7      # секунд на крок на старті
const MIN_INTERVAL := 0.25       # найшвидший крок
const SPEEDUP := 0.015           # прискорення за кожне очко
const SEG_SIZE := Vector2(44, 44)
const COLOR_ON := Color(0.1, 0.12, 0.1)          # "увімкнений" РК-сегмент
const COLOR_OFF := Color(0.1, 0.12, 0.1, 0.1)    # "вимкнений" сегмент
const COLOR_BG := Color(0.72, 0.78, 0.64)        # колір екрана

# --- Комерційні налаштування ---
const SAVE_PATH := "user://save.cfg"
# true = збірка для Google Play: кнопку донату ховаємо (правила платежів Google)
# false = збірка поза магазином (сайт, itch.io): кнопка відкриває DONATE_LINK
const PLAY_BUILD := true
const DONATE_LINK := ""          # сюди вставте посилання (Ko-fi, Buy Me a Coffee тощо)
const STORE_LINK := ""           # сюди вставте посилання на гру в Google Play
const FREE_GAMES := 3            # перші ігри без реклами
const AD_EVERY := 3              # далі реклама раз на стільки ігор

# --- Мови (польська за замовчуванням) ---
const LANG_ORDER := ["en", "pl", "uk", "de"]
const TEXTS := {
	"pl": {"score": "Punkty: %d", "lives": "Życia: %d", "catch": "Jest! +1", "miss": "Oj!",
		"over": "Koniec gry", "again": "Jeszcze raz", "revive": "Reklama:\n+1 życie",
		"invite": "Rzuć wyzwanie\nznajomemu", "paste": "Wklej kod znajomego",
		"goal": "Pobij %d!", "win": "Wyzwanie wygrane!", "copied": "Skopiowano! Wyślij znajomemu",
		"nocode": "Najpierw skopiuj wiadomość", "ad": "REKLAMA (test) %d",
		"share": "Pobijesz mój wynik %d? Kod: #%d-%d %s"},
	"uk": {"score": "Очки: %d", "lives": "Життя: %d", "catch": "Є! +1", "miss": "Ой!",
		"over": "Кінець гри", "again": "Грати знову", "revive": "Реклама:\n+1 життя",
		"invite": "Кинути виклик\nдругу", "paste": "Вставити код друга",
		"goal": "Побий %d!", "win": "Виклик виграно!", "copied": "Скопійовано! Надішли другу",
		"nocode": "Спершу скопіюй повідомлення", "ad": "РЕКЛАМА (тест) %d",
		"share": "Поб'єш мій результат %d? Код: #%d-%d %s"},
	"en": {"score": "Score: %d", "lives": "Lives: %d", "catch": "Got it! +1", "miss": "Oops!",
		"over": "Game over", "again": "Play again", "revive": "Watch ad:\n+1 life",
		"invite": "Challenge\na friend", "paste": "Paste friend's code",
		"goal": "Beat %d!", "win": "Challenge won!", "copied": "Copied! Send it to a friend",
		"nocode": "Copy the message first", "ad": "AD (test) %d",
		"share": "Can you beat my score of %d? Code: #%d-%d %s"},
	"de": {"score": "Punkte: %d", "lives": "Leben: %d", "catch": "Erwischt! +1", "miss": "Ups!",
		"over": "Spiel vorbei", "again": "Nochmal", "revive": "Werbung:\n+1 Leben",
		"invite": "Freund\nherausfordern", "paste": "Freundescode einfügen",
		"goal": "Schlag %d!", "win": "Geschafft!", "copied": "Kopiert! An Freund senden",
		"nocode": "Zuerst Nachricht kopieren", "ad": "WERBUNG (Test) %d",
		"share": "Schlägst du meine %d Punkte? Code: #%d-%d %s"},
}

# Позиції героя та жолоби: 0 Верх-Ліво, 1 Низ-Ліво, 2 Верх-Право, 3 Низ-Право

# --- Стан гри ---
var score := 0
var lives := 3
var hero_slot := 0
var ticks_to_spawn := 0
var game_over := false
var items: Array[Dictionary] = []   # кожен предмет: {"gutter": 0..3, "step": 0..4}
var segments: Array = []            # segments[жолоб][крок] -> ColorRect
var lang := "en"
var lang_chosen := false
var games_played := 0
var rng := RandomNumberGenerator.new()
var seed_value := 0                 # однаковий seed = однакові предмети
var target := 0                     # рахунок друга (0 = звичайна гра)
var won := false
var revived := false
var ad_showing := false
var message_key := ""
var btn_lang: Button
var btn_paste: Button
var btn_revive: Button
var btn_invite: Button
var art: Node2D
var menu: ColorRect
var btn_play: Button
var btn_menu: Button
const SOUND_TEXT := {"pl": ["Dźwięk: tak", "Dźwięk: nie"], "uk": ["Звук: так", "Звук: ні"],
	"en": ["Sound: on", "Sound: off"], "de": ["Ton: an", "Ton: aus"]}
var sound_on := true
var btn_sound: Button
var sound_icon: Control
var sounds := {}
var hard := false
var last_score := 0
var last_seed := 0
var preview: Node2D
var share_panel: ColorRect
var share_label: Label
var pills: Array = []
var gloss: Node2D
const UI := {
	"pl": {"how": "Wyzwij znajomego", "copy": "Kopiuj (Viber, SMS)", "back": "Wstecz",
		"a": "GRA A", "b": "GRA B", "pause": "PAUZA", "first": "Najpierw zagraj jedną grę.",
		"steps": "1. Wyślij wynik przyciskiem poniżej.\n2. Znajomy kopiuje całą wiadomość.\n3. W grze: Menu → Wklej kod znajomego."},
	"uk": {"how": "Кинути виклик другу", "copy": "Копіювати (Viber, SMS)", "back": "Назад",
		"a": "ГРА А", "b": "ГРА Б", "pause": "ПАУЗА", "first": "Спершу зіграй одну гру.",
		"steps": "1. Надішли результат кнопкою нижче.\n2. Друг копіює все повідомлення.\n3. У грі: Меню → Вставити код друга."},
	"en": {"how": "Challenge a friend", "copy": "Copy (Viber, SMS)", "back": "Back",
		"a": "GAME A", "b": "GAME B", "pause": "PAUSE", "first": "Play one game first.",
		"steps": "1. Send your score with a button below.\n2. Your friend copies the whole message.\n3. In the game: Menu → Paste friend's code."},
	"de": {"how": "Freund herausfordern", "copy": "Kopieren (Viber, SMS)", "back": "Zurück",
		"a": "SPIEL A", "b": "SPIEL B", "pause": "PAUSE", "first": "Spiel zuerst eine Runde.",
		"steps": "1. Sende deinen Punktestand unten.\n2. Dein Freund kopiert die Nachricht.\n3. Im Spiel: Menü → Freundescode einfügen."},
}
var in_progress := false
const MENU := {
	"pl": {"play": "Graj", "resume": "Wróć do gry", "menu": "Menu", "rules": "Łap jabłka do koszyka!"},
	"uk": {"play": "Грати", "resume": "Продовжити", "menu": "Меню", "rules": "Лови яблука в кошик!"},
	"en": {"play": "Play", "resume": "Resume", "menu": "Menu", "rules": "Catch apples in your basket!"},
	"de": {"play": "Spielen", "resume": "Weiter", "menu": "Menü", "rules": "Fang Äpfel im Korb!"},
}
var rules_label: Label

# --- Вузли зі сцени ---
@onready var background: ColorRect = $Background
@onready var hero: ColorRect = $Hero
@onready var basket: ColorRect = $Basket
@onready var step_timer: Timer = $StepTimer
@onready var score_label: Label = $ScoreLabel
@onready var lives_label: Label = $LivesLabel
@onready var message_label: Label = $MessageLabel
@onready var btn_restart: Button = $BtnRestart
@onready var buttons: Array = [$BtnTopLeft, $BtnBottomLeft, $BtnTopRight, $BtnBottomRight]


func _ready() -> void:
	randomize()
	_setup_screen()
	# Підключаємо сигнали кодом (у редакторі нічого клікати не треба)
	for i in 4:
		var b: Button = buttons[i]
		b.button_down.connect(_set_hero.bind(i))   # реагує в мить дотику
	btn_restart.pressed.connect(_on_restart)
	step_timer.timeout.connect(_on_step)
	_add_art()
	for i in 3:
		var action: Callable = _open_menu if i == 2 else _start_mode.bind(i == 1)
		var pill := _make_button(Vector2(1115, 30 + i * 55), Vector2(130, 46), action)
		_style(pill, Color(0.42, 0.47, 0.54), 23)
		pill.add_theme_font_size_override("font_size", 22)
		pills.append(pill)
	gloss = load("res://art.gd").new()
	gloss.game = self
	gloss.overlay = true
	add_child(gloss)
	btn_revive = _make_button(Vector2(235, 628), Vector2(245, 80), _on_revive)
	btn_invite = _make_button(Vector2(800, 628), Vector2(245, 80), _invite)
	_build_menu()
	# Писк як у старих кишенькових ігор: [частота Гц, тривалість с]
	_add_sound("tick", [[1900, 0.025]])
	_add_sound("catch", [[1500, 0.05], [2300, 0.08]])
	_add_sound("miss", [[320, 0.18], [0, 0.05], [260, 0.3]])
	_add_sound("over", [[900, 0.15], [700, 0.15], [500, 0.15], [300, 0.45]])
	btn_sound = _make_button(Vector2(1168, 632), Vector2(70, 70), _toggle_sound)
	_style(btn_sound, Color(0.34, 0.4, 0.5), 35)
	sound_icon = _add_icon(btn_sound, "speaker", Vector2(13, 13), Vector2(44, 44))
	_load_settings()
	_new_game()
	in_progress = false
	_open_menu()


func _make_button(pos: Vector2, node_size: Vector2, action: Callable) -> Button:
	var b := Button.new()
	add_child(b)
	_place(b, pos, node_size)
	b.add_theme_font_size_override("font_size", 24)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	return b


func _add_art() -> void:
	art = preload("res://art.gd").new()
	art.game = self
	add_child(art)
	move_child(art, 1)      # одразу над фоном, під кнопками й написами
	hero.hide()
	basket.hide()


func _style(b: Button, color: Color, radius: int) -> void:
	for state in ["normal", "hover", "pressed"]:
		var st := StyleBoxFlat.new()
		st.bg_color = color.darkened(0.25) if state == "pressed" else color
		st.set_corner_radius_all(radius)
		st.border_color = color.darkened(0.5)
		st.set_border_width_all(3)
		if state == "pressed":
			st.border_width_top = 8
		else:
			st.border_width_bottom = 9
		st.shadow_size = 10
		st.shadow_offset = Vector2(0, 6)
		st.shadow_color = Color(0, 0, 0, 0.4)
		b.add_theme_stylebox_override(state, st)
	b.add_theme_color_override("font_color", Color.WHITE)


func _build_menu() -> void:
	menu = ColorRect.new()
	menu.color = Color(0.08, 0.11, 0.18, 0.94)
	menu.size = Vector2(1280, 720)
	add_child(menu)
	var title := Label.new()
	title.text = "Well then, catch!"
	title.position = Vector2(0, 60)
	title.size = Vector2(1280, 110)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 84)
	title.add_theme_color_override("font_color", Color(1, 0.8, 0.3))
	menu.add_child(title)
	rules_label = Label.new()
	rules_label.position = Vector2(0, 190)
	rules_label.size = Vector2(1280, 50)
	rules_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rules_label.add_theme_font_size_override("font_size", 32)
	menu.add_child(rules_label)
	btn_play = _make_button(Vector2(440, 250), Vector2(400, 90), _on_play)
	var btn_how := _make_button(Vector2(440, 370), Vector2(400, 70), _invite)
	btn_how.name = "BtnHow"
	btn_paste = _make_button(Vector2(440, 465), Vector2(400, 70), _paste_challenge)
	btn_lang = _make_button(Vector2(440, 565), Vector2(150, 70), _next_lang)
	for x in [btn_play, btn_how, btn_paste, btn_lang]:
		x.reparent(menu)
		_style(x, Color(0.22, 0.45, 0.35), 30)
	btn_play.add_theme_font_size_override("font_size", 44)
	_build_donate()
	preview = preload("res://art.gd").new()
	preview.game = self
	preview.preview = true
	menu.add_child(preview)
	_build_share_panel()


func _add_icon(parent: Control, kind: String, pos: Vector2, icon_size: Vector2) -> Control:
	var ic: Control = load("res://icons.gd").new()
	ic.set("kind", kind)
	ic.position = pos
	ic.size = icon_size
	parent.add_child(ic)
	return ic


# Кнопка "donate Кафе", де "Ка" - значок чашки гарячої кави
func _build_donate() -> void:
	var b := _make_button(Vector2(610, 565), Vector2(230, 70), _donate)
	b.reparent(menu)
	_style(b, Color(0.78, 0.42, 0.14), 30)
	b.visible = not PLAY_BUILD
	if PLAY_BUILD:          # без донату мова стає по центру
		btn_lang.position = Vector2(540, 565)
		btn_lang.size = Vector2(200, 70)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 3)
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for part in ["donate", "cup", "fe"]:
		if part == "cup":
			var cup: Control = load("res://icons.gd").new()
			cup.set("kind", "cup")
			row.add_child(cup)
		else:
			var label := Label.new()
			label.text = part
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			label.add_theme_font_size_override("font_size", 30)
			label.add_theme_color_override("font_color", Color.WHITE)
			row.add_child(label)


func _donate() -> void:
	if DONATE_LINK == "":
		rules_label.text = "Donate: set DONATE_LINK in main.gd"
	else:
		OS.shell_open(DONATE_LINK)


func _build_share_panel() -> void:
	share_panel = ColorRect.new()
	share_panel.color = Color(0.08, 0.11, 0.18, 1)
	share_panel.size = Vector2(1280, 720)
	add_child(share_panel)
	share_label = Label.new()
	share_label.position = Vector2(140, 100)
	share_label.size = Vector2(1000, 300)
	share_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	share_label.add_theme_font_size_override("font_size", 36)
	share_panel.add_child(share_label)
	var actions := [_send.bind("telegram"), _send.bind("whatsapp"), _send.bind("copy"), share_panel.hide]
	var places := [Vector2(150, 460), Vector2(480, 460), Vector2(810, 460), Vector2(480, 580)]
	for i in 4:
		var x := _make_button(places[i], Vector2(320, 90), actions[i])
		x.name = "Share%d" % i
		x.reparent(share_panel)
		_style(x, Color(0.22, 0.45, 0.35), 30)
	share_panel.get_node("Share0").text = "Telegram"
	share_panel.get_node("Share1").text = "WhatsApp"
	share_panel.hide()


func _send(how: String) -> void:
	if last_seed == 0:
		return
	var text: String = _t("share") % [last_score, last_seed, last_score, STORE_LINK]
	match how:
		"telegram": OS.shell_open("https://t.me/share/url?url=" + text.uri_encode())
		"whatsapp": OS.shell_open("https://wa.me/?text=" + text.uri_encode())
		"copy":
			DisplayServer.clipboard_set(text)
			share_label.text = _t("copied")


func _start_mode(is_hard: bool) -> void:
	if not ad_showing:
		hard = is_hard
		_on_restart()


func _open_menu() -> void:
	if ad_showing:
		return
	step_timer.paused = true
	menu.show()
	_update_labels()


func _on_play() -> void:
	if in_progress:
		menu.hide()
		step_timer.paused = false
		_update_labels()
	else:
		_on_restart()


# Генеруємо "квадратний" сигнал, без аудіофайлів
func _add_sound(id: String, notes: Array) -> void:
	var rate := 22050
	var data := PackedByteArray()
	for note in notes:
		var freq: float = note[0]
		for i in int(rate * note[1]):
			var v := 0
			if freq > 0:
				v = 30 if fmod(i * freq / rate, 1.0) < 0.5 else -30
			data.append(v & 0xFF)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = rate
	wav.data = data
	var player := AudioStreamPlayer.new()
	player.stream = wav
	add_child(player)
	sounds[id] = player


func _play(id: String) -> void:
	if sound_on:
		sounds[id].play()


func _toggle_sound() -> void:
	sound_on = not sound_on
	_save_settings()
	_update_labels()
	_play("catch")


# Плавне прискорення: на старті швидкість зростає помітніше, далі дедалі повільніше
func _interval() -> float:
	var fastest := 0.2 if hard else MIN_INTERVAL
	return fastest + (_base() - fastest) * pow(0.965, score)


func _base() -> float:
	return 0.52 if hard else START_INTERVAL


func _t(key: String) -> String:
	return TEXTS[lang][key]


func _say(key: String) -> void:
	message_key = key
	_update_labels()


func _next_lang() -> void:
	lang_chosen = true
	lang = LANG_ORDER[(LANG_ORDER.find(lang) + 1) % LANG_ORDER.size()]
	_save_settings()
	_update_labels()


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		lang_chosen = cfg.get_value("game", "lang_chosen", false)
		if lang_chosen:
			lang = cfg.get_value("game", "lang", "en")
		games_played = cfg.get_value("game", "games", 0)
		sound_on = cfg.get_value("game", "sound", true)


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "lang", lang)
	cfg.set_value("game", "lang_chosen", lang_chosen)
	cfg.set_value("game", "games", games_played)
	cfg.set_value("game", "sound", sound_on)
	cfg.save(SAVE_PATH)


# --- Виклик другу: копіюємо повідомлення з кодом #seed-рахунок ---
func _invite() -> void:
	share_label.text = UI[lang]["first"] if last_seed == 0 else UI[lang]["steps"]
	share_panel.show()


func _paste_challenge() -> void:
	var regex := RegEx.create_from_string("#(\\d+)-(\\d+)")
	var found := regex.search(DisplayServer.clipboard_get())
	if found == null:
		_say("nocode")
		return
	_new_game(found.get_string(1).to_int(), found.get_string(2).to_int())


# --- Реклама (поки що заглушка, згодом тут буде AdMob) ---
func _show_ad(after: Callable) -> void:
	ad_showing = true
	var cover := ColorRect.new()
	cover.color = Color(0, 0, 0, 0.95)
	cover.size = Vector2(1280, 720)
	add_child(cover)
	var label := Label.new()
	label.position = Vector2(440, 330)
	label.add_theme_font_size_override("font_size", 40)
	cover.add_child(label)
	for sec in range(3, 0, -1):
		label.text = _t("ad") % sec
		await get_tree().create_timer(1.0).timeout
	cover.queue_free()
	ad_showing = false
	after.call()


# Реклама за бажанням гравця: +1 життя, один раз за гру
func _on_revive() -> void:
	if not ad_showing:
		_show_ad(_revive)


func _revive() -> void:
	revived = true
	lives = 1
	game_over = false
	in_progress = true
	items.clear()
	_show_end_buttons(false)
	_render()
	_say("")
	step_timer.start()


# Ненав'язлива реклама: лише між іграми і не з перших ігор
func _on_restart() -> void:
	if ad_showing:
		return
	if games_played > FREE_GAMES and games_played % AD_EVERY == 0:
		_show_ad(_new_game)
	else:
		_new_game()


func _show_end_buttons(show_them: bool) -> void:
	btn_restart.visible = show_them
	btn_invite.visible = show_them
	btn_revive.visible = show_them and not revived and target == 0


# Центр сегмента: жолоб іде від краю екрана вниз до героя
func _segment_center(gutter: int, step: int) -> Vector2:
	var end_y := 257.0 if gutter % 2 == 0 else 397.0
	var x := 280.0 + (562.0 - 280.0) * step / 4.0
	var y := end_y - 25.0 * (4 - step)
	if gutter >= 2:                  # праві жолоби (дзеркально)
		x = 1280.0 - x
	return Vector2(x, y)


func _place(node: Control, pos: Vector2, node_size: Vector2) -> void:
	node.position = pos
	node.size = node_size


# Розставляємо все на екрані
func _setup_screen() -> void:
	_place(background, Vector2.ZERO, Vector2(1280, 720))
	background.color = COLOR_BG
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.color = COLOR_ON
	basket.color = Color(0.55, 0.27, 0.07)

	var texts := ["", "", "", ""]
	var positions := [Vector2(35, 200), Vector2(35, 440), Vector2(1075, 200), Vector2(1075, 440)]
	for i in 4:
		var b: Button = buttons[i]
		b.text = texts[i]
		_place(b, positions[i], Vector2(170, 170))
		_style(b, Color(0.12, 0.16, 0.8), 85)
		b.add_theme_font_size_override("font_size", 48)
		b.focus_mode = Control.FOCUS_NONE

	_place(btn_restart, Vector2(495, 628), Vector2(290, 80))
	btn_restart.text = ""
	btn_restart.add_theme_font_size_override("font_size", 32)
	btn_restart.focus_mode = Control.FOCUS_NONE

	_setup_label(score_label, Vector2(420, 52))
	_setup_label(lives_label, Vector2(780, 52))
	_setup_label(message_label, Vector2(240, 96))
	message_label.add_theme_font_size_override("font_size", 32)
	message_label.size = Vector2(800, 60)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _setup_label(label: Label, pos: Vector2) -> void:
	label.position = pos
	label.add_theme_font_size_override("font_size", 34)
	label.add_theme_color_override("font_color", COLOR_ON)


func _new_game(new_seed: int = 0, new_target: int = 0) -> void:
	seed_value = new_seed if new_seed > 0 else (randi_range(50000, 99999) if hard else randi_range(10000, 49999))
	hard = seed_value >= 50000
	rng.seed = seed_value
	in_progress = true
	menu.hide()
	step_timer.paused = false
	target = new_target
	won = false
	revived = false
	score = 0
	lives = 3
	ticks_to_spawn = 1
	game_over = false
	items.clear()
	message_key = "goal" if target > 0 else ""
	_show_end_buttons(false)
	_set_hero(0)
	_render()
	_update_labels()
	step_timer.wait_time = _interval()
	step_timer.start()


# Перемикання позиції героя
func _set_hero(slot: int) -> void:
	if game_over or menu.visible:
		return
	hero_slot = slot
	var is_right := slot >= 2
	var catch_point := _segment_center(slot, STEPS - 1)
	# Тулуб трохи нахиляється в бік жолоба
	var lean := 20.0 if is_right else -20.0
	_place(hero, Vector2(600 + lean, 310), Vector2(80, 220))
	# Кошик стає одразу під останнім сегментом
	var basket_x := catch_point.x + (-20.0 if is_right else 20.0)
	_place(basket, Vector2(basket_x - 50, catch_point.y + 24), Vector2(100, 22))
	art.queue_redraw()


# Один крок гри (викликається таймером)
func _on_step() -> void:
	if message_key == "catch" or message_key == "miss":
		message_key = "goal" if target > 0 else ""
		_update_labels()
	# 1. Яблуко, що стояло на 5-му сегменті, або спіймане, або падає
	for i in range(items.size() - 1, -1, -1):
		if items[i]["step"] == STEPS - 1:
			var gutter: int = items[i]["gutter"]
			items.remove_at(i)
			_check_catch(gutter)
	if game_over:
		_render()
		return

	# 2. Решта яблук робить крок вперед
	for item in items:
		item["step"] += 1

	# 3. Інколи з'являється новий предмет (не більше одного за крок)
	if not game_over:
		ticks_to_spawn -= 1
		if ticks_to_spawn <= 0:
			var gutter := rng.randi_range(0, 3)
			var kind := "apple"
			if hard and rng.randi_range(0, 2) == 0:
				kind = "pear"          # у грі Б інколи падають груші
			items.append({"gutter": gutter, "step": 0, "kind": kind})
			ticks_to_spawn = _spawn_gap()
		_play("tick")

	_render()


# Пауза між яблуками (залежить лише від очок, тому виклики друзям чесні)
func _spawn_gap() -> int:
	if score < 15:
		return 3
	if score < 50:
		return 2 if score % 2 == 0 else 3
	return 2


func _check_catch(gutter: int) -> void:
	if gutter == hero_slot:
		score += 1
		message_key = "catch"
		if target > 0 and score > target and not won:
			won = true
			message_key = "win"
		_play("catch")
		step_timer.wait_time = _interval()
	else:
		lives -= 1
		message_key = "miss"
		_play("miss" if lives > 0 else "over")
		if lives <= 0:
			game_over = true
			message_key = "over"
			in_progress = false
			last_score = score
			last_seed = seed_value
			step_timer.stop()
			games_played += 1
			_save_settings()
			_show_end_buttons(true)
	_update_labels()


func _render() -> void:
	art.queue_redraw()


func _update_labels() -> void:
	score_label.text = _t("score") % score
	lives_label.text = _t("lives") % lives
	if message_key == "":
		message_label.text = ""
	elif message_key == "goal":
		message_label.text = _t("goal") % target
	else:
		message_label.text = _t(message_key)
	btn_lang.text = lang.to_upper()
	btn_paste.text = _t("paste")
	btn_restart.text = _t("again")
	btn_revive.text = _t("revive")
	btn_invite.text = _t("invite")
	for i in 3:
		pills[i].text = UI[lang][["a", "b", "pause"][i]]
	sound_icon.set("muted", not sound_on)
	sound_icon.queue_redraw()
	menu.get_node("BtnHow").text = UI[lang]["how"]
	share_panel.get_node("Share2").text = UI[lang]["copy"]
	share_panel.get_node("Share3").text = UI[lang]["back"]
	preview.queue_redraw()
	btn_play.text = MENU[lang]["resume" if in_progress else "play"]
	rules_label.text = MENU[lang]["rules"]
	if message_key == "nocode":
		btn_paste.text = _t("nocode")
	art.queue_redraw()
	gloss.queue_redraw()


# Клавіатура для тесту на комп'ютері (працює з будь-якою розкладкою)
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_Q: _set_hero(0)
			KEY_A: _set_hero(1)
			KEY_E: _set_hero(2)
			KEY_D: _set_hero(3)
			KEY_R:
				if game_over and not ad_showing:
					_on_restart()
