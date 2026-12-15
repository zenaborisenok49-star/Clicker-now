extends Control

# --- ИГРОВЫЕ ПЕРЕМЕННЫЕ ---
var score: float = 0.0
var clicks: int = 0
var pwr: float = 1.0
var cps: float = 0.0
var p_cost: float = 15.0
var a_cost: float = 50.0
var prestige_cores: int = 0
var prestige_mult: float = 1.0

var snd_on: bool = true
var fps_limit: int = 0
var gfx_level: int = 2

var combo: float = 1.0
var combo_timer: float = 0.0
var last_click_time: float = -10.0

var golden_active: bool = false
var golden_timer: float = 0.0
var next_golden_timer: float = 45.0
var buff_mult: int = 1
var buff_timer: float = 0.0
var auto_timer: float = 0.0
var save_timer: float = 0.0
var core_pulse: float = 0.0

# --- ЦВЕТА ---
const COL_BG = Color(0.047, 0.055, 0.078)
const COL_CARD = Color(0.094, 0.110, 0.157)
const COL_CYAN = Color(0.0, 1.0, 1.0)
const COL_GOLD = Color(1.0, 0.784, 0.196)
const COL_PURPLE = Color(0.706, 0.196, 1.0)
const COL_PINK = Color(1.0, 0.0, 0.502)
const COL_BUY = Color(0.157, 0.784, 0.471)
const COL_DISABLED = Color(0.196, 0.216, 0.275)

# --- UI УЗЛЫ ---
var lbl_fps: Label
var lbl_score: Label
var lbl_combo: Label
var lbl_buff: Label
var lbl_core_sub: Label
var lbl_stats: Label
var lbl_mult: Label
var btn_snd: Button
var btn_fs: Button
var btn_core: Button
var core_style: StyleBoxFlat
var btn_pwr: Button
var btn_aut: Button
var btn_prestige: Button
var btn_golden: Button
var settings_panel: ColorRect
var lbl_set_cores: Label
var lbl_set_mult: Label
var floating_labels: Array = []

# --- ЗВУК ---
var audio_player: AudioStreamPlayer
var snd_click: AudioStreamWAV
var snd_buy: AudioStreamWAV
var snd_prestige: AudioStreamWAV

func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	load_game()
	setup_audio()
	build_ui()

func setup_audio() -> void:
	audio_player = AudioStreamPlayer.new()
	add_child(audio_player)
	snd_click = make_tone(880.0, 0.05, 40.0, 0.3)
	snd_buy = make_tone(550.0, 0.15, 15.0, 0.4)
	snd_prestige = make_sweep(440.0, 1320.0, 0.6, 4.0, 0.4)

func make_tone(freq: float, dur: float, decay: float, vol: float) -> AudioStreamWAV:
	var rate = 44100
	var count = int(rate * dur)
	var data = PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t = float(i) / rate
		var s = sin(TAU * freq * t) * exp(-t * decay) * vol
		var val = int(clamp(s, -1.0, 1.0) * 32767)
		data.encode_s16(i * 2, val)
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

func make_sweep(f0: float, f1: float, dur: float, decay: float, vol: float) -> AudioStreamWAV:
	var rate = 44100
	var count = int(rate * dur)
	var data = PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t = float(i) / rate
		var f = lerp(f0, f1, t / dur)
		var s = sin(TAU * f * t) * exp(-t * decay) * vol
		var val = int(clamp(s, -1.0, 1.0) * 32767)
		data.encode_s16(i * 2, val)
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

func play_sfx(stream: AudioStreamWAV, pitch: float = 1.0) -> void:
	if snd_on and stream != null:
		audio_player.stream = stream
		audio_player.pitch_scale = pitch
		audio_player.play()

func make_style(bg: Color, radius: int = 8, border_w: int = 0, border_col: Color = Color.WHITE) -> StyleBoxFlat:
	var st = StyleBoxFlat.new()
	st.bg_color = bg
	st.corner_radius_top_left = radius
	st.corner_radius_top_right = radius
	st.corner_radius_bottom_left = radius
	st.corner_radius_bottom_right = radius
	if border_w > 0:
		st.border_width_left = border_w
		st.border_width_right = border_w
		st.border_width_top = border_w
		st.border_width_bottom = border_w
		st.border_color = border_col
	return st

func build_ui() -> void:
	var bg = ColorRect.new()
	bg.color = COL_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Верхняя панель
	var fps_box = Panel.new()
	fps_box.position = Vector2(15, 15)
	fps_box.size = Vector2(85, 32)
	fps_box.add_theme_stylebox_override("panel", make_style(COL_CARD, 8))
	add_child(fps_box)

	lbl_fps = Label.new()
	lbl_fps.size = Vector2(85, 32)
	lbl_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_fps.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_fps.add_theme_font_size_override("font_size", 18)
	lbl_fps.add_theme_color_override("font_color", Color(0.6, 0.65, 0.75))
	fps_box.add_child(lbl_fps)

	btn_snd = create_btn(Vector2(110, 15), Vector2(130, 32), "SOUND: ON", 16, COL_CYAN, COL_CARD, 8, func():
		snd_on = !snd_on
		btn_snd.text = "SOUND: ON" if snd_on else "SOUND: OFF"
		btn_snd.add_theme_color_override("font_color", COL_CYAN if snd_on else Color.GRAY)
	)

	btn_fs = create_btn(Vector2(1055, 15), Vector2(165, 32), "FULLSCREEN", 16, Color.WHITE, COL_CARD, 8, func():
		var mode = DisplayServer.window_get_mode()
		if mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	)

	create_btn(Vector2(1230, 15), Vector2(35, 32), "⚙", 18, Color.WHITE, COL_CARD, 8, func():
		lbl_set_cores.text = "PRESTIGE CORES: %d" % prestige_cores
		lbl_set_mult.text = "INCOME MULTIPLIER: x%.1f" % prestige_mult
		settings_panel.visible = true
	)

	# Счет и комбо
	lbl_score = create_lbl(Vector2(340, 45), Vector2(600, 75), "0", 60, Color.WHITE)
	lbl_combo = create_lbl(Vector2(440, 118), Vector2(400, 36), "", 26, COL_CYAN)
	lbl_buff = create_lbl(Vector2(440, 154), Vector2(400, 34), "", 24, COL_GOLD)

	# Центральное ядро F
	btn_core = Button.new()
	btn_core.position = Vector2(530, 215)
	btn_core.size = Vector2(220, 220)
	btn_core.pivot_offset = Vector2(110, 110)
	btn_core.text = "F"
	btn_core.add_theme_font_size_override("font_size", 92)
	btn_core.add_theme_color_override("font_color", COL_CYAN)
	core_style = make_style(COL_CARD, 110, 5, COL_CYAN)
	btn_core.add_theme_stylebox_override("normal", core_style)
	btn_core.add_theme_stylebox_override("hover", core_style)
	btn_core.add_theme_stylebox_override("pressed", core_style)
	btn_core.pressed.connect(_on_core_click)
	add_child(btn_core)

	lbl_core_sub = create_lbl(Vector2(0, 165), Vector2(220, 32), "+ 1", 20, Color(0.6, 0.65, 0.75))
	btn_core.add_child(lbl_core_sub)

	# Престиж
	btn_prestige = create_btn(Vector2(480, 450), Vector2(320, 44), "NEXT PRESTIGE IN 10 000", 17, Color.GRAY, COL_CARD, 8, _on_prestige)
	lbl_mult = create_lbl(Vector2(490, 498), Vector2(300, 28), "MULT: x1.0", 17, COL_CYAN)

	# Нижняя панель
	var panel = Panel.new()
	panel.position = Vector2(380, 545)
	panel.size = Vector2(520, 145)
	panel.add_theme_stylebox_override("panel", make_style(COL_CARD, 12, 2, Color(0.23, 0.27, 0.35)))
	add_child(panel)

	lbl_stats = create_lbl(Vector2(20, 12), Vector2(480, 28), "Clicks: 0          Auto: 0/sec", 17, Color(0.6, 0.65, 0.75))
	panel.add_child(lbl_stats)

	btn_pwr = create_btn(Vector2(20, 55), Vector2(230, 68), "UPGRADE CLICK\nCost: 15", 17, Color.WHITE, COL_DISABLED, 10, _on_buy_pwr)
	panel.add_child(btn_pwr)

	btn_aut = create_btn(Vector2(270, 55), Vector2(230, 68), "AUTO-CLICKER\nCost: 50", 17, Color.WHITE, COL_DISABLED, 10, _on_buy_aut)
	panel.add_child(btn_aut)

	# Золотой бонус
	btn_golden = create_btn(Vector2(900, 250), Vector2(54, 54), "x7", 20, COL_BG, COL_GOLD, 27, _on_golden_click)
	btn_golden.visible = false

	# Окно настроек
	build_settings()

func build_settings() -> void:
	settings_panel = ColorRect.new()
	settings_panel.color = Color(0.02, 0.02, 0.03, 0.88)
	settings_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	settings_panel.visible = false
	add_child(settings_panel)

	var box = Panel.new()
	box.position = Vector2(240, 110)
	box.size = Vector2(800, 500)
	box.add_theme_stylebox_override("panel", make_style(COL_CARD, 16, 2, Color(0.23, 0.27, 0.35)))
	settings_panel.add_child(box)

	var title = create_lbl(Vector2(200, 25), Vector2(400, 50), "SETTINGS", 42, Color.WHITE)
	box.add_child(title)

	var fps_t = create_lbl(Vector2(170, 95), Vector2(200, 30), "FPS LIMIT", 20, Color.GRAY)
	fps_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(fps_t)

	var limits = [["30", 30], ["60", 60], ["120", 120], ["MAX", 0]]
	for i in range(4):
		var item = limits[i]
		var b = create_btn(Vector2(170 + i * 120, 132), Vector2(100, 44), item[0], 18, Color.WHITE, COL_CARD, 8, func():
			fps_limit = item[1]
			Engine.max_fps = fps_limit
		)
		box.add_child(b)

	lbl_set_cores = create_lbl(Vector2(150, 240), Vector2(500, 34), "PRESTIGE CORES: 0", 20, COL_PURPLE)
	box.add_child(lbl_set_cores)

	lbl_set_mult = create_lbl(Vector2(150, 276), Vector2(500, 34), "INCOME MULTIPLIER: x1.0", 20, COL_PURPLE)
	box.add_child(lbl_set_mult)

	var b_reset = create_btn(Vector2(210, 380), Vector2(190, 48), "RESET DATA", 18, Color.WHITE, Color(0.7, 0.2, 0.2), 8, func():
		score = 0.0; clicks = 0; pwr = 1.0; cps = 0.0
		p_cost = 15.0; a_cost = 50.0; prestige_cores = 0; prestige_mult = 1.0
		save_game()
		settings_panel.visible = false
	)
	box.add_child(b_reset)

	var b_back = create_btn(Vector2(430, 380), Vector2(160, 48), "BACK", 18, Color.WHITE, COL_PINK, 8, func():
		settings_panel.visible = false
	)
	box.add_child(b_back)

func create_lbl(pos: Vector2, sz: Vector2, txt: String, fsize: int, col: Color) -> Label:
	var l = Label.new()
	l.position = pos
	l.size = sz
	l.text = txt
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	add_child(l)
	return l

func create_btn(pos: Vector2, sz: Vector2, txt: String, fsize: int, tcol: Color, bcol: Color, rad: int, cb: Callable) -> Button:
	var b = Button.new()
	b.position = pos
	b.size = sz
	b.text = txt
	b.add_theme_font_size_override("font_size", fsize)
	b.add_theme_color_override("font_color", tcol)
	var st = make_style(bcol, rad)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st)
	b.add_theme_stylebox_override("pressed", st)
	b.pressed.connect(cb)
	add_child(b)
	return b

func spawn_float(pos: Vector2, txt: String, col: Color, fsize: int = 26) -> void:
	var l = create_lbl(pos - Vector2(100, 20), Vector2(200, 40), txt, fsize, col)
	floating_labels.append({"node": l, "life": 0.7})

func _on_core_click() -> void:
	var now = Time.get_ticks_msec() / 1000.0
	if now - last_click_time < 0.6:
		combo = min(combo + 0.05, 5.0)
	else:
		combo = 1.0
	combo_timer = 1.2
	last_click_time = now
	core_pulse = 1.0

	var dmg = floor(pwr * combo * buff_mult * prestige_mult)
	score += dmg
	clicks += 1

	var col = COL_PURPLE if prestige_cores > 0 else COL_CYAN
	spawn_float(get_viewport().get_mouse_position(), "+" + fmt(dmg), col)
	play_sfx(snd_click, min(2.0, 0.8 + combo * 0.2))

func _on_buy_pwr() -> void:
	if score >= p_cost:
		score -= p_cost
		pwr += 1.0
		p_cost = floor(p_cost * 1.35)
		play_sfx(snd_buy, 1.0)

func _on_buy_aut() -> void:
	if score >= a_cost:
		score -= a_cost
		cps += 1.0
		a_cost = floor(a_cost * 1.4)
		play_sfx(snd_buy, 1.0)

func get_prestige_cost() -> float:
	return 10000.0 * pow(prestige_cores + 1, 2)

func _on_prestige() -> void:
	var cost = get_prestige_cost()
	if score >= cost:
		prestige_cores += 1
		prestige_mult = 1.0 + prestige_cores
		score = 0.0; clicks = 0; pwr = 1.0; cps = 0.0
		p_cost = 15.0; a_cost = 50.0
		combo = 1.0; combo_timer = 0.0
		buff_mult = 1; buff_timer = 0.0
		golden_active = false
		btn_golden.visible = false
		play_sfx(snd_prestige, 1.0)
		spawn_float(Vector2(640, 360), "PRESTIGE! x%.0f MULT" % prestige_mult, COL_PURPLE, 38)
		save_game()

func _on_golden_click() -> void:
	golden_active = false
	btn_golden.visible = false
	buff_mult = 7
	buff_timer = 10.0
	play_sfx(snd_buy, 1.2)
	spawn_float(btn_golden.position, "x7 BONUS!", COL_GOLD, 34)

func _process(delta: float) -> void:
	lbl_fps.text = str(Engine.get_frames_per_second())

	if combo_timer > 0.0:
		combo_timer -= delta
		if combo_timer <= 0.0:
			combo = 1.0

	if buff_timer > 0.0:
		buff_timer -= delta
		if buff_timer <= 0.0:
			buff_mult = 1

	if cps > 0.0:
		auto_timer += delta
		if auto_timer >= 1.0:
			score += floor(cps * prestige_mult)
			auto_timer -= 1.0

	if not golden_active:
		next_golden_timer -= delta
		if next_golden_timer <= 0.0:
			golden_active = true
			golden_timer = 6.0
			var gx = randf_range(60.0, 380.0) if randf() > 0.5 else randf_range(840.0, 1160.0)
			btn_golden.position = Vector2(gx, randf_range(160.0, 480.0))
			btn_golden.visible = true
	else:
		golden_timer -= delta
		if golden_timer <= 0.0:
			golden_active = false
			btn_golden.visible = false
			next_golden_timer = randf_range(40.0, 80.0)

	if core_pulse > 0.0:
		core_pulse = max(0.0, core_pulse - delta * 6.0)
		var sc = 1.0 + core_pulse * 0.06
		btn_core.scale = Vector2(sc, sc)

	for i in range(floating_labels.size() - 1, -1, -1):
		var item = floating_labels[i]
		item["life"] -= delta
		item["node"].position.y -= 90.0 * delta
		if item["life"] <= 0.0:
			item["node"].queue_free()
			floating_labels.remove_at(i)

	save_timer += delta
	if save_timer >= 10.0:
		save_game()
		save_timer = 0.0

	update_ui()

func update_ui() -> void:
	lbl_score.text = fmt(score)
	lbl_combo.text = "COMBO x%.2f" % combo if combo > 1.01 else ""
	lbl_combo.add_theme_color_override("font_color", COL_PINK if combo > 3.0 else COL_CYAN)
	lbl_buff.text = "BONUS x%d (%ds)" % [buff_mult, int(ceil(buff_timer))] if buff_timer > 0.0 else ""

	var active_col = COL_GOLD if buff_timer > 0.0 else (COL_PURPLE if prestige_cores > 0 else COL_CYAN)
	core_style.border_color = active_col
	btn_core.add_theme_color_override("font_color", active_col)
	lbl_core_sub.text = "+ " + fmt(floor(pwr * combo * buff_mult * prestige_mult))

	btn_pwr.text = "UPGRADE CLICK\nCost: " + fmt(p_cost)
	btn_pwr.add_theme_stylebox_override("normal", make_style(COL_BUY if score >= p_cost else COL_DISABLED, 10))

	btn_aut.text = "AUTO-CLICKER\nCost: " + fmt(a_cost)
	btn_aut.add_theme_stylebox_override("normal", make_style(COL_BUY if score >= a_cost else COL_DISABLED, 10))

	lbl_stats.text = "Clicks: %s          Auto: %s/sec" % [fmt(clicks), fmt(cps)]

	var p_req = get_prestige_cost()
	if score >= p_req:
		btn_prestige.text = "PRESTIGE (+1 CORE) x%.0f" % prestige_mult
		btn_prestige.add_theme_color_override("font_color", Color.WHITE)
		btn_prestige.add_theme_stylebox_override("normal", make_style(COL_PURPLE, 8))
	else:
		btn_prestige.text = "NEXT PRESTIGE IN " + fmt(p_req - score)
		btn_prestige.add_theme_color_override("font_color", Color.GRAY)
		btn_prestige.add_theme_stylebox_override("normal", make_style(COL_CARD, 8))

	lbl_mult.text = "MULT: x%.1f" % prestige_mult

func fmt(n: float) -> String:
	var s = str(int(floor(n)))
	var res = ""
	var count = 0
	for i in range(s.length() - 1, -1, -1):
		res = s[i] + res
		count += 1
		if count % 3 == 0 and i > 0:
			res = " " + res
	return res

func save_game() -> void:
	var data = {
		"score": score, "clicks": clicks, "pwr": pwr, "cps": cps,
		"p_cost": p_cost, "a_cost": a_cost, "prestige_cores": prestige_cores
	}
	var f = FileAccess.open("user://save.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

func load_game() -> void:
	if FileAccess.file_exists("user://save.json"):
		var f = FileAccess.open("user://save.json", FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY:
			score = parsed.get("score", 0.0)
			clicks = parsed.get("clicks", 0)
			pwr = parsed.get("pwr", 1.0)
			cps = parsed.get("cps", 0.0)
			p_cost = parsed.get("p_cost", 15.0)
			a_cost = parsed.get("a_cost", 50.0)
			prestige_cores = parsed.get("prestige_cores", 0)
			prestige_mult = 1.0 + prestige_cores

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()
