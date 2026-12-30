extends CanvasLayer
## Menus, the between-days shop, the fish journal and the in-game display.

const Kit := preload("res://scripts/kit.gd")
const Player := preload("res://scripts/player.gd")
const Backpack := preload("res://scripts/backpack.gd")
const Ship := preload("res://scripts/ship.gd")
const Shop := preload("res://scripts/shop.gd")
const Mirror := preload("res://scripts/mirror.gd")

const INK: Color = Color(0.05, 0.09, 0.16, 0.86)
const DEEP: Color = Color(0.09, 0.15, 0.25, 0.95)
const CREAM: Color = Color(1.0, 0.95, 0.85)
const SOFT: Color = Color(0.74, 0.82, 0.9)
const CORAL: Color = Color(1.0, 0.46, 0.36)
const TEAL: Color = Color(0.34, 0.86, 0.76)
const GOLD: Color = Color(1.0, 0.79, 0.32)

const HOW_TO: String = "WASD move    Shift run    Space jump    J fish journal\nHold left mouse to cast. Click when it bites, then hold to reel.\nEase off while the fish thrashes or the line snaps.\nThree uses for a fish: the red cooler fills the day's quota (R takes a fish\nout, the wheel picks which, hold click and let go to throw),\nthe Fish Market pays coins, and R at the campfire makes it supper.\nStay fed and warm. E picks things up, feeds the fire, wakes friends.\nE at a counter opens the shop. E also boards boats. Steer with WASD.\nE grabs a prize from the sky, Space lets go. Red line means hooked!\nCo-op: F throws a line to a friend to save them or help them reel.\nG drops a crab pot   Q uses your tool, Z or the wheel swaps it\nT points something out   1 to 4 emote   P photo   B boss lure   V first person\nI or Tab opens your backpack. 5 chowder   6 grilled fish   7 first aid\nDeep sea: C dives, Space swims up, click fires the harpoon.\nOn a ship, E works the wheel, the cannons, the net winch and any leaks.\nController: sticks move and look, RT casts, X uses, LB cooks, RB drops a pot,\nand clicking the right stick uses your tool."

var main: Node3D
var _paint: Control
var _font: SystemFont
var _menu: Control
var _menu_art: TextureRect
var _logo: TextureRect
var _shown_coins: float = -1.0
var _shown_bag: float = 0.0
var _purse_pop: float = 0.0
var _bag_pop: float = 0.0
var _gauges: Array[float] = [100.0, 100.0, 100.0]
var _banner_age: float = 0.0
var _below_plates: float = 0.0  # where the ship's own news stops, so nothing lands on top of it
var _pause: Control
var _end: Control
var _log: Control
var _log_title: Label
var _backpack: Node
var _shop: Node  # a shopkeeper's counter
var _mirror: Node  # the "Your look" screen
var _log_tip: Label
var _log_story: GridContainer
var _doze_t: float = 0.0
var _log_page: int = 0  # 0 lake fish, 1 deep-sea fish, 2 the story
var _note: Label
var _name_edit: LineEdit
var _addr_edit: LineEdit
var _end_title: Label
var _end_text: Label
var _again: Button
var _endless: Button
var _log_grid: GridContainer
var _toasts: Array = []  # [text, kind, seconds left]
var _banner: Array = ["", "", 0.0]  # title, line below, seconds left
var _shown_bank: float = 0.0
var _box: StyleBoxFlat
var _help: Control
var _settings: Control
var _rate: Label  # frames a second, for anybody who asks
var _cabinet: Control
var _cabinet_grid: GridContainer
var _won_trophies: Array = []  # [key, seconds left]
var _ink: float = 0.0
var _flash: float = 0.0
var _bars: float = 0.0  # film bars, 0 hidden to 1 in place
var _held_end: bool = false
var _jackpot_t: float = 0.0
var _jackpot_sum: int = 0
var _blots: Array[Vector3] = []
var _end_pic: TextureRect
var _pictures: Dictionary = {}
var _catch: Array = [0, "", "", 0.0]  # fish, name, line below, seconds left


func _ready() -> void:
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["Baloo 2", "Trebuchet MS", "Avenir Next", "Ubuntu", "Verdana", "sans-serif"])
	_font.font_weight = 700
	_box = StyleBoxFlat.new()
	_box.bg_color = INK
	_box.set_corner_radius_all(14)
	_paint = Control.new()
	_paint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_paint)
	_paint.draw.connect(_on_draw)
	_build_menu()
	_build_end()
	_build_log()
	_build_pause()
	_build_help()
	_build_settings()
	_build_rate()
	_build_cabinet()
	_backpack = Backpack.new()
	_backpack.hud = self
	_backpack.main = main
	add_child(_backpack)
	_backpack.build()
	_shop = Shop.new()
	_shop.hud = self
	_shop.main = main
	add_child(_shop)
	_shop.build()
	_mirror = Mirror.new()
	_mirror.hud = self
	_mirror.main = main
	add_child(_mirror)
	_mirror.build()
	show_menu("")


func _process(delta: float) -> void:
	_rate.visible = main.prefs.fps
	if _rate.visible:
		_rate.text = "%d FPS" % Engine.get_frames_per_second()
	_bars = move_toward(_bars, 1.0 if main.cut != "" else 0.0, delta * 2.2)
	if main.cut != "":
		# Messages wait until the scene is over.
		_paint.queue_redraw()
		return
	if _menu.visible:
		# The painting drifts, and the logo rides the swell.
		var t: float = Time.get_ticks_msec() * 0.001
		_menu_art.pivot_offset = _menu_art.size * 0.5
		_menu_art.scale = Vector2.ONE * (1.045 + sin(t * 0.13) * 0.025)
		_menu_art.rotation = sin(t * 0.17) * 0.004
		if _logo != null:
			_logo.pivot_offset = _logo.size * 0.5
			_logo.rotation = sin(t * 0.9) * 0.018
	_purse_pop = maxf(_purse_pop - delta * 3.0, 0.0)
	_bag_pop = maxf(_bag_pop - delta * 3.0, 0.0)
	_banner_age += delta
	for i in range(_toasts.size() - 1, -1, -1):
		_toasts[i][2] -= delta
		if _toasts[i][2] <= 0.0:
			_toasts.remove_at(i)
	_banner[2] = maxf(_banner[2] - delta, 0.0)
	_catch[3] = maxf(_catch[3] - delta, 0.0)
	_ink = maxf(_ink - delta, 0.0)
	_flash = maxf(_flash - delta * 2.5, 0.0)
	if not _won_trophies.is_empty():
		_won_trophies[0][1] -= delta
		if _won_trophies[0][1] <= 0.0:
			_won_trophies.remove_at(0)
	_jackpot_t = maxf(_jackpot_t - delta, 0.0)
	if not main.crew.is_empty():
		_shown_bank = lerpf(_shown_bank, float(main.crew.banked), clampf(delta * 5.0, 0.0, 1.0))
	_paint.queue_redraw()


## A picture from the art folder, or null if it isn't there.
func _art(key: String) -> Texture2D:
	if not _pictures.has(key):
		_pictures[key] = Kit.art(key)
	return _pictures[key]


func _picture(parent: Node, key: String, size: Vector2, cover: bool) -> TextureRect:
	var t: TextureRect = TextureRect.new()
	t.texture = _art(key)
	t.custom_minimum_size = size
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t


func show_catch(fish: int, title: String, below: String) -> void:
	_catch = [fish, title, below, 3.5]


func toast(text: String, kind: int) -> void:
	if _shop != null and _shop.is_open() and text != "":
		# The counter covers the messages, so the keeper passes them on.
		_shop.say(text)
	_toasts.append([text, kind, 6.0])
	if _toasts.size() > 4:
		_toasts.remove_at(0)


func announce(title: String, below: String, seconds: float) -> void:
	if float(_banner[2]) < 0.5:
		_banner = [title, below, seconds]
		_banner_age = 0.0


func announce_day(day: int) -> void:
	var row: Array = main.day_row()
	_banner = ["Day %d   %s" % [day, row[0]], row[1], 5.0]
	_banner_age = 0.0


func replay_menu() -> void:
	_menu.visible = false
	_menu.visible = true


func show_menu(message: String) -> void:
	_menu.visible = true
	_pause.visible = false
	_end.visible = false
	_log.visible = false
	_help.visible = false
	_settings.visible = false
	_cabinet.visible = false
	close_bag()
	_note.text = message
	_note.visible = message != ""
	_toasts.clear()
	_shown_coins = -1.0


func bag_open() -> bool:
	return _backpack != null and (_backpack.is_open() or (_shop != null and _shop.is_open()))


func open_shop(which: int) -> void:
	_shop.open(which)


func open_bag() -> void:
	_backpack.open()


func close_bag() -> void:
	if _shop != null:
		_shop.close()
	if _mirror != null:
		_mirror.put_away()
	_backpack.close()


func show_pause(on: bool) -> void:
	_mirror.put_away()
	_pause.visible = on
	_settings.visible = false
	_cabinet.visible = false
	_log.visible = false


func enter_phase(phase: String) -> void:
	close_bag()
	_menu.visible = false
	_pause.visible = false
	_settings.visible = false
	_cabinet.visible = false
	_log.visible = false
	_end.visible = phase == "won" or phase == "lost"
	_shown_bank = 0.0
	if _end.visible:
		_fill_end(phase == "won")


# ------------------------------------------------------------------ building blocks

func _panel(width: float) -> Array:
	var full: CenterContainer = CenterContainer.new()
	full.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(full)
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size.x = width
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(DEEP.r, DEEP.g, DEEP.b, 0.93)
	sb.set_corner_radius_all(22)
	sb.set_content_margin_all(28)
	sb.border_width_top = 4
	sb.border_color = GOLD
	sb.shadow_color = Color(0, 0, 0, 0.4)
	sb.shadow_size = 18
	card.add_theme_stylebox_override("panel", sb)
	full.add_child(card)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)
	# Cards spring open instead of just being there.
	full.visibility_changed.connect(func() -> void:
		if not full.is_visible_in_tree():
			return
		card.pivot_offset = card.size * 0.5
		card.scale = Vector2.ONE * 0.9
		card.modulate.a = 0.0
		var tw: Tween = card.create_tween()
		tw.set_parallel(true)
		tw.tween_property(card, "scale", Vector2.ONE, 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.tween_property(card, "modulate:a", 1.0, 0.14)
	)
	return [full, col]


func _label(parent: Node, text: String, size: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func _button(parent: Node, text: String, color: Color, action: Callable) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size.y = 46
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", 19)
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = color
		if state == "hover":
			sb.bg_color = color.lightened(0.18)
		elif state == "disabled":
			sb.bg_color = Color(0.2, 0.27, 0.37)
		sb.set_corner_radius_all(12)
		sb.set_content_margin_all(10)
		if state == "focus":
			sb.draw_center = false
			sb.set_border_width_all(3)
			sb.border_color = CREAM
		b.add_theme_stylebox_override(state, sb)
	for item: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(item, Color(0.06, 0.1, 0.18))
	b.add_theme_color_override("font_disabled_color", SOFT)
	b.pressed.connect(action)
	b.mouse_entered.connect(_nudge.bind(b, 1.035))
	b.mouse_exited.connect(_nudge.bind(b, 1.0))
	b.focus_entered.connect(_nudge.bind(b, 1.035))
	b.focus_exited.connect(_nudge.bind(b, 1.0))
	b.button_down.connect(_nudge.bind(b, 0.96))
	b.button_up.connect(_nudge.bind(b, 1.0))
	parent.add_child(b)
	return b


## Buttons lean toward you when you point at them and give when pressed.
func _nudge(b: Button, size: float) -> void:
	if not b.is_inside_tree():
		return
	b.pivot_offset = b.size * 0.5
	b.create_tween().tween_property(b, "scale", Vector2.ONE * (size if not b.disabled else 1.0), 0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


func _edit(parent: Node, text: String, hint: String, limit: int) -> LineEdit:
	var e: LineEdit = LineEdit.new()
	e.text = text
	e.placeholder_text = hint
	e.max_length = limit
	e.custom_minimum_size.y = 42
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.add_theme_font_override("font", _font)
	e.add_theme_font_size_override("font_size", 18)
	parent.add_child(e)
	return e


func _build_rate() -> void:
	_rate = _label(self, "", 16, SOFT)
	_rate.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 8)
	_rate.position.y -= 18
	_rate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rate.z_index = 50


func _row(parent: Node) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	return row


# ------------------------------------------------------------------ panels

func _build_menu() -> void:
	# Title art fills the window, with the card over its quiet right-hand side.
	_menu = Control.new()
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_menu)
	_menu_art = _picture(_menu, "title", Vector2.ZERO, true)
	_menu_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var made: Array = _panel(560.0)
	var holder: Control = made[0]
	remove_child(holder)
	_menu.add_child(holder)
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.set_anchor(SIDE_LEFT, 0.53, true)
	var col: VBoxContainer = made[1]
	col.add_theme_constant_override("separation", 9)
	if _art("logo") != null:
		_logo = _picture(col, "logo", Vector2(0, 96), false)
	else:
		_label(col, "The Sky Is Fishing", 42, CREAM)
	var who_row: HBoxContainer = _row(col)
	_name_edit = _edit(who_row, "Angler", "Your name", 14)
	_button(who_row, "Your look", Color(0.72, 0.6, 0.92), func() -> void: _mirror.open()).custom_minimum_size.y = 42
	var view: TextureRect = _picture(col, "map_0", Vector2(0, 92), true)
	var picks: HBoxContainer = _row(col)
	_map_button(picks, view)
	_level_button(picks)
	_deep_button(col)
	_continue_button(col)
	_button(col, "Play solo", GOLD, func() -> void: main.start_solo(_player_name()))
	_button(col, "Host co-op (2 to 4 players)", CORAL, func() -> void: main.start_host(_player_name()))
	var row: HBoxContainer = _row(col)
	_addr_edit = _edit(row, "127.0.0.1", "Host's IP address", 64)
	_button(row, "Join co-op", TEAL, func() -> void: main.start_join(_player_name(), _addr_edit.text.strip_edges()))
	_note = _label(col, "", 16, GOLD)
	var extras: HBoxContainer = _row(col)
	_button(extras, "How to play", Color(0.55, 0.66, 0.78), func() -> void: _help.visible = true).custom_minimum_size.y = 36
	_extra_buttons(extras)


## Switches the whole menu between the lake and the deep sea.
func _deep_button(parent: Node) -> void:
	var b: Button = _button(parent, "", Color(0.45, 0.8, 1.0), func() -> void: pass)
	b.custom_minimum_size.y = 40
	var refresh: Callable = func() -> void:
		b.text = "Playing: The Deep Sea   (click for the lake)" if main.map_choice == Kit.DEEP_MAP else "Playing: The Lake   (click for the endless deep sea)"
	b.pressed.connect(func() -> void:
		main.choose_deep(main.map_choice != Kit.DEEP_MAP)
		# Everything else on the card redraws itself when the menu reappears.
		_menu.visible = false
		_menu.visible = true
	)
	_menu.visibility_changed.connect(func() -> void:
		if _menu.visible:
			refresh.call()
	)
	refresh.call()


## Only shows when there's a run to go back to.
func _continue_button(parent: Node) -> void:
	var b: Button = _button(parent, "", TEAL, func() -> void: main.continue_run(_player_name()))
	var refresh: Callable = func() -> void:
		var save: Dictionary = main.latest_save()
		b.visible = not save.is_empty()
		if b.visible:
			var kind: String = "solo" if save.solo else "co-op"
			b.text = "Continue %s, day %d on %s" % [kind, int(save.crew.day), Kit.MAPS[clampi(int(save.crew.map), 0, Kit.MAPS.size() - 1)].name]
	_menu.visibility_changed.connect(func() -> void:
		if _menu.visible:
			refresh.call()
	)
	refresh.call()


func _extra_buttons(parent: Node) -> void:
	var gray: Color = Color(0.55, 0.66, 0.78)
	_button(parent, "Trophies", gray, _open_cabinet).custom_minimum_size.y = 36
	_button(parent, "Settings", gray, func() -> void: _settings.visible = true).custom_minimum_size.y = 36


func _build_settings() -> void:
	var made: Array = _panel(560.0)
	_settings = made[0]
	var col: VBoxContainer = made[1]
	_label(col, "Settings", 34, CREAM)
	_slider(col, "Sound effects", "sound", 0.0, 1.5)
	_slider(col, "Music", "music", 0.0, 1.5)
	_slider(col, "Voices", "voice", 0.0, 1.5)
	_slider(col, "Mouse speed", "mouse", 0.3, 2.5)
	_slider(col, "Sharpness", "sharp", 0.5, 1.0)
	var folder: HBoxContainer = _row(col)
	_button(folder, "Open your radio folder", Color(0.55, 0.66, 0.78), func() -> void: main.radio.open_folder())
	_switch(folder, "fps", "Frame rate: shown", "Frame rate: hidden")
	var look: HBoxContainer = _row(col)
	var names: Array[String] = ["Graphics: low (fastest)", "Graphics: medium", "Graphics: high"]
	var level: Button = _button(look, names[int(main.prefs.detail)], Color(0.55, 0.66, 0.78), func() -> void: pass)
	level.pressed.connect(func() -> void:
		main.set_pref("detail", (int(main.prefs.detail) + 2) % 3)
		level.text = names[int(main.prefs.detail)]
	)
	_switch(look, "full", "Fullscreen: on", "Fullscreen: off")
	var pair: HBoxContainer = _row(col)
	_switch(pair, "first", "View: first person", "View: third person")
	_switch(pair, "shake", "Screen shake: on", "Screen shake: off")
	var other: HBoxContainer = _row(col)
	_switch(other, "scenes", "Cutscenes: on", "Cutscenes: off")
	_switch(other, "intro", "Octagon intro: on", "Octagon intro: off")
	for part: Control in folder.get_children() + look.get_children() + pair.get_children() + other.get_children():
		part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(col, "Done", GOLD, func() -> void: _settings.visible = false)
	_settings.visible = false


func _slider(parent: Node, title: String, key: String, low: float, high: float) -> void:
	var row: HBoxContainer = _row(parent)
	var words: Label = _label(row, title, 18, SOFT)
	words.custom_minimum_size.x = 170
	var bar: HSlider = HSlider.new()
	bar.min_value = low
	bar.max_value = high
	bar.step = 0.05
	bar.value = main.prefs[key]
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.custom_minimum_size.y = 28
	row.add_child(bar)
	var shown: Label = _label(row, "%d%%" % int(round(bar.value * 100.0)), 18, GOLD)
	shown.custom_minimum_size.x = 60
	bar.value_changed.connect(func(value: float) -> void:
		shown.text = "%d%%" % int(round(value * 100.0))
		main.set_pref(key, value)
	)


func _switch(parent: Node, key: String, yes: String, no: String) -> void:
	var b: Button = _button(parent, yes if main.prefs[key] else no, Color(0.55, 0.66, 0.78), func() -> void: pass)
	b.pressed.connect(func() -> void:
		main.set_pref(key, not bool(main.prefs[key]))
		b.text = yes if main.prefs[key] else no
	)
	# V changes the view without coming here.
	b.visibility_changed.connect(func() -> void: b.text = yes if main.prefs[key] else no)


func _build_cabinet() -> void:
	var made: Array = _panel(1080.0)
	_cabinet = made[0]
	var col: VBoxContainer = made[1]
	_label(col, "Trophies", 34, CREAM)
	_cabinet_grid = GridContainer.new()
	_cabinet_grid.columns = 4
	_cabinet_grid.add_theme_constant_override("h_separation", 12)
	_cabinet_grid.add_theme_constant_override("v_separation", 12)
	col.add_child(_cabinet_grid)
	_button(col, "Done", GOLD, func() -> void: _cabinet.visible = false)
	_cabinet.visible = false


func _open_cabinet() -> void:
	_cabinet.visible = true
	for old in _cabinet_grid.get_children():
		old.queue_free()
	for key: String in Kit.TROPHIES:
		var row: Array = Kit.TROPHIES[key]
		var mine: bool = main.has_trophy(key)
		var hidden: bool = bool(row[2]) and not mine
		var cell: HBoxContainer = _row(_cabinet_grid)
		cell.custom_minimum_size.x = 246
		var cup: TextureRect = _picture(cell, "trophy", Vector2(44, 44), false)
		if not mine:
			cup.modulate = Color(0.0, 0.0, 0.0, 0.45)
		var text: String = "? ? ?\nA secret" if hidden else "%s\n%s" % [row[0], row[1]]
		var words: Label = _label(cell, text, 13, CREAM if mine else Color(0.5, 0.58, 0.68))
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.custom_minimum_size.x = 188


func show_trophy(key: String) -> void:
	_won_trophies.append([key, 5.5])


func _draw_trophy(view: Vector2) -> void:
	if _won_trophies.is_empty():
		return
	var left: float = _won_trophies[0][1]
	var row: Array = Kit.TROPHIES[_won_trophies[0][0]]
	var slide: float = smoothstep(0.0, 1.0, clampf(minf(left, 5.5 - left) * 4.0, 0.0, 1.0))
	var at: Vector2 = Vector2(view.x - 376.0 * slide, view.y * 0.5 - 60.0)
	_plate(Rect2(at, Vector2(360, 92)), DEEP)
	var cup: Texture2D = _art("trophy")
	if cup != null:
		_paint.draw_texture_rect(cup, Rect2(at + Vector2(12, 12), Vector2(68, 68)), false)
	_text(at + Vector2(92, 28), "Trophy earned", 15, SOFT)
	_text(at + Vector2(92, 54), row[0], 20, GOLD)
	_text(at + Vector2(92, 78), row[1], 14, CREAM)


func _build_help() -> void:
	var made: Array = _panel(660.0)
	_help = made[0]
	var col: VBoxContainer = made[1]
	_label(col, "How to play", 34, CREAM)
	_label(col, HOW_TO, 16, SOFT)
	_button(col, "Got it", GOLD, func() -> void: _help.visible = false)
	_help.visible = false


func _map_button(parent: Node, view: TextureRect) -> void:
	var b: Button = _button(parent, "", Color(0.55, 0.66, 0.78), func() -> void: pass)
	var show_map: Callable = func() -> void:
		b.text = "Map: %s" % Kit.MAPS[main.map_choice].name
		b.tooltip_text = Kit.MAPS[main.map_choice].about
		view.texture = _art("map_%d" % main.map_choice)
	b.pressed.connect(func() -> void:
		main.choose_map(main.map_choice + 1)
		show_map.call()
		_menu.visibility_changed.emit()
	)
	b.visibility_changed.connect(show_map)
	show_map.call()


func _level_button(parent: Node) -> void:
	var b: Button = _button(parent, "", Color(0.55, 0.66, 0.78), func() -> void: pass)
	var show_level: Callable = func() -> void:
		var row: Array = Kit.LEVELS[main.difficulty]
		var best: int = main.best_day(main.difficulty)
		b.text = "%s" % row[0]
		if best > 0:
			b.text += "  (best: day %d)" % best
	b.pressed.connect(func() -> void:
		main.difficulty = (main.difficulty + 1) % Kit.LEVELS.size()
		show_level.call()
	)
	b.visibility_changed.connect(show_level)
	show_level.call()


func _player_name() -> String:
	var n: String = _name_edit.text.strip_edges()
	return n if n != "" else "Angler"


func _build_pause() -> void:
	var made: Array = _panel(560.0)
	_pause = made[0]
	var col: VBoxContainer = made[1]
	_label(col, "Paused", 34, CREAM)
	_label(col, HOW_TO, 15, SOFT)
	_button(col, "Back to the lake", GOLD, func() -> void: main.set_paused(false))
	var more: HBoxContainer = _row(col)
	_button(more, "Your look", Color(0.72, 0.6, 0.92), func() -> void: _mirror.open()).custom_minimum_size.y = 36
	_extra_buttons(more)
	_button(col, "Leave the run", CORAL, func() -> void: main.leave())
	_pause.visible = false


func _build_end() -> void:
	var made: Array = _panel(620.0)
	_end = made[0]
	var col: VBoxContainer = made[1]
	_end_pic = _picture(col, "week_1", Vector2(0, 190), true)
	_end_title = _label(col, "", 38, CREAM)
	_end_text = _label(col, "", 19, SOFT)
	_again = _button(col, "New run", GOLD, func() -> void: main.srv_start_run())
	_endless = _button(col, "Start week 2", TEAL, func() -> void: main.srv_endless())
	_button(col, "Leave", CORAL, func() -> void: main.leave())
	_end.visible = false


func _fill_end(won: bool) -> void:
	var which: int = maxi(main.foe(), 0)
	var week: int = main.lap() + 1
	_end_title.text = ["You caught the sky!", "You sank the Undertow!", "You saw off the Night Heron!"][which] if won else "The last lantern went out"
	# Winning shows what's waiting next.
	_end_pic.visible = won
	_end_pic.texture = _art(["week_2", "week_3", "week_1"][which])
	_endless.text = "Start free play" if which == 2 else "Start week %d" % (week + 1)
	var text: String = "Week %d done. %s\n\n" % [week, ["Nell Marrow is home. Whatever the Big One was holding down is awake.", "The lighthouse is lit again. Something a long way off has noticed.", "No more quotas and no more bosses, unless you go looking for one."][which]] if won else "You made it to day %d on %s. Your best is day %d.\n\n" % [int(main.crew.day), main.level_row()[0], main.best_day(int(main.crew.diff))]
	for row: Array in main.roster.values():
		text += "%s     banked %d     %d fish     %d rescues\n" % [row[0], row[2], row[6], row[5]]
	_end_text.text = text.strip_edges()
	_again.visible = main.hosting()
	_endless.visible = won and main.hosting()


func _build_log() -> void:
	var made: Array = _panel(960.0)
	_log = made[0]
	var col: VBoxContainer = made[1]
	_log_title = _label(col, "Fish journal", 34, CREAM)
	_log_grid = GridContainer.new()
	_log_grid.columns = 6
	_log_grid.add_theme_constant_override("h_separation", 14)
	_log_grid.add_theme_constant_override("v_separation", 10)
	col.add_child(_log_grid)
	_log_story = GridContainer.new()
	_log_story.columns = 2
	_log_story.add_theme_constant_override("h_separation", 24)
	_log_story.add_theme_constant_override("v_separation", 5)
	col.add_child(_log_story)
	_log_tip = _label(col, "", 15, SOFT)
	_log.visible = false


func journal_open() -> bool:
	return _log.visible


func close_journal() -> void:
	_log.visible = false


## J opens the fish, then turns to the story, then closes.
func toggle_journal() -> void:
	if _pause.visible or _end.visible:
		return
	if not _log.visible:
		# Opens on the fish that live wherever you are.
		_log_page = 1 if main.deep_sea() else 0
	elif main.deep_sea():
		_log_page = {1: 0, 0: 2, 2: 3}[_log_page]
	else:
		_log_page = {0: 1, 1: 2, 2: 3}[_log_page]
	if _log_page == 3:
		_log.visible = false
		return
	var story: bool = _log_page == 2
	_log.visible = true
	_log_story.visible = story
	_log_grid.visible = not story
	_log_title.text = ["Fish journal", "Deep-sea journal", "The story so far"][_log_page]
	_log_tip.text = "J closes this" if story else "J turns the page"
	if story:
		_fill_story()
		return
	for old in _log_grid.get_children():
		old.queue_free()
	for i in Kit.FISH.size():
		if (i >= Kit.FIRST_DEEP) != (_log_page == 1):
			continue
		var fish_name: String = Kit.FISH[i][0]
		var known: bool = main.journal.has(fish_name)
		var cell: VBoxContainer = VBoxContainer.new()
		cell.custom_minimum_size.x = 138
		cell.add_theme_constant_override("separation", 0)
		_log_grid.add_child(cell)
		var pic: TextureRect = _picture(cell, "fish_%d" % i, Vector2(138, 62), false)
		var text: String = "? ? ?\n"
		if known:
			var seen: Array = main.journal[fish_name]
			text = "%s\n%d caught, %.1f kg" % [fish_name, int(seen[0]), float(seen[1])]
		else:
			# Just a silhouette until it's been landed.
			pic.modulate = Color(0.0, 0.0, 0.0, 0.45)
		var words: Label = _label(cell, text, 13, CREAM if known else Color(0.45, 0.53, 0.63))
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _fill_story() -> void:
	for old in _log_story.get_children():
		old.queue_free()
	var seen: int = main.chapters()
	for i in Kit.STORY.size():
		var known: bool = i < seen
		var cell: VBoxContainer = VBoxContainer.new()
		cell.custom_minimum_size.x = 440
		cell.add_theme_constant_override("separation", 0)
		_log_story.add_child(cell)
		_label(cell, Kit.STORY[i][0] if known else "? ? ?", 16, GOLD if known else Color(0.45, 0.53, 0.63))
		if known:
			var told: Label = _label(cell, Kit.STORY[i][1], 13, CREAM)
			told.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			told.custom_minimum_size.x = 440


# ------------------------------------------------------------------ in-game display

## Swaps key names for controller buttons while one is in use.
func _for_pad(text: String) -> String:
	var out: String = "      " + text
	for pair: Array in [["      E  ", "      X  "], ["      F  ", "      Y  "], ["      R  ", "      LB  "], ["      B  ", "      D-pad up  "], ["      C  ", "      LB  "], ["Tap E", "Tap X"], ["(F ", "(Y "], ["(E ", "(X "], ["SPACE", "A"], ["Space", "A"], ["Enter", "D-pad up"], ["CLICK", "PULL RT"], ["hold click", "hold RT"], ["WASD", "Left stick"]]:
		out = out.replace(pair[0], pair[1])
	return out.substr(6)


## Lets a controller into whichever panel is open. Returns true if it just picked a button.
func pad_focus() -> bool:
	for panel: Control in [_shop.panel(), _backpack.panel(), _mirror.panel(), _cabinet, _settings, _help, _end, _pause, _menu]:
		if not panel.visible:
			continue
		var now: Control = get_viewport().gui_get_focus_owner()
		if now != null and panel.is_ancestor_of(now) and now.is_visible_in_tree():
			return false
		for b in panel.find_children("*", "Button", true, false):
			if b.is_visible_in_tree() and not b.disabled:
				b.grab_focus()
				return true
		return false
	return false


## Panels stay out of the way until the scene is done.
func start_cut() -> void:
	close_bag()
	_held_end = _end.visible
	_end.visible = false
	_log.visible = false


func end_cut() -> void:
	_end.visible = _held_end and (main.phase == "won" or main.phase == "lost")
	_held_end = false


## Eyes shut, night, eyes open.
func doze() -> void:
	_doze_t = 5.0


func _draw_cut(view: Vector2) -> void:
	if _doze_t > 0.0:
		_doze_t -= get_process_delta_time()
		var me: Node3D = main.my_player()
		if me != null and me.resting < 0:
			# Up already? Then let the light back in.
			_doze_t = minf(_doze_t, 1.0)
		_paint.draw_rect(Rect2(Vector2.ZERO, view), Color(0.01, 0.01, 0.04, clampf(minf((5.0 - _doze_t) * 0.8, _doze_t * 0.9), 0.0, 1.0)))
	var tall: float = view.y * 0.115 * smoothstep(0.0, 1.0, _bars)
	_paint.draw_rect(Rect2(0, 0, view.x, tall), Color.BLACK)
	_paint.draw_rect(Rect2(0, view.y - tall, view.x, tall), Color.BLACK)
	if main.cut == "":
		return
	var show_me: float = main.director.fade
	var low: float = view.y - tall
	if main.director.title != "":
		_text(Vector2(view.x * 0.5, low - 92.0), main.director.title, 62, Color(GOLD.r, GOLD.g, GOLD.b, show_me), true)
	if main.director.words != "":
		# Long lines shrink to fit narrow windows.
		var wide: float = _font.get_string_size(main.director.words, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
		var size: int = int(27.0 * minf(1.0, view.x * 0.92 / maxf(wide, 1.0)))
		_text(Vector2(view.x * 0.5, low - 38.0), main.director.words, size, Color(CREAM.r, CREAM.g, CREAM.b, show_me), true)
		if main.director.who != "":
			_text(Vector2(view.x * 0.5, low - 72.0), main.director.who, 19, Color(GOLD.r, GOLD.g, GOLD.b, show_me), true)
	var tip: String = "Space skips"
	if main.skip_asked() and main.players.size() > 1:
		tip = "Waiting for the others to skip"
	_text(Vector2(view.x - 250.0, view.y - tall * 0.5 + 5.0), tip, 15, Color(SOFT.r, SOFT.g, SOFT.b, 0.75))


func flash() -> void:
	_flash = 1.0


func _draw_event(mid: Vector2) -> void:
	if main.surprise.is_empty() or main.phase != "day":
		return
	var row: Array = Kit.EVENTS[main.surprise.kind]
	var left: float = main.surprise.left
	_plate(Rect2(mid.x - 170, 122, 340, 40), DEEP)
	_paint.draw_rect(Rect2(mid.x - 160, 154, 320.0 * clampf(left / float(row[2]), 0.0, 1.0), 4), GOLD)
	var words: String = "%s   %d" % [row[0], ceili(left)]
	if main.surprise.kind == "contest":
		words = "Weigh-In   %.1f kg to win   %d" % [float(main.surprise.value), ceili(left)]
	_text(Vector2(mid.x, 147), words, 18, GOLD, true)


func _text(pos: Vector2, text: String, size: int, color: Color, centered: bool = false) -> void:
	if main.using_pad:
		text = _for_pad(text)
	var at: Vector2 = pos
	if centered:
		at.x -= _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5
	_paint.draw_string_outline(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 7, Color(0.03, 0.06, 0.12, 0.75 * color.a))
	_paint.draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _plate(rect: Rect2, color: Color = INK) -> void:
	_box.bg_color = color
	_paint.draw_style_box(_box, rect)


func _bar(pos: Vector2, size: Vector2, value: float, color: Color) -> void:
	_plate(Rect2(pos - Vector2(4, 4), size + Vector2(8, 8)))
	var w: float = size.x * clampf(value, 0.0, 1.0)
	if w > 2.0:
		_paint.draw_rect(Rect2(pos, Vector2(w, size.y)), color)
		_paint.draw_rect(Rect2(pos, Vector2(w, size.y * 0.35)), Color(1, 1, 1, 0.22))


func _on_draw() -> void:
	if main != null and (main.cut != "" or _bars > 0.0 or _doze_t > 0.0):
		_draw_cut(_paint.size)
		if main.cut != "":
			return
	if main != null and _end.visible:
		_draw_trophy(_paint.size)
	if main == null or not (main.playing() or main.phase == "lobby" or main.phase == "shop" or main.phase == "vault" or main.phase == "dream") or main.crew.is_empty():
		return
	var me: Node3D = main.my_player()
	if me == null or me.cam == null:
		return
	var view: Vector2 = _paint.size
	var mid: Vector2 = view * 0.5
	_draw_ink(view)
	_draw_feelings(me, view)
	_draw_top(mid)
	_draw_crew()
	_draw_banner(mid)
	_draw_event(mid)
	if _flash > 0.0:
		_paint.draw_rect(Rect2(Vector2.ZERO, view), Color(1, 1, 1, _flash * 0.8))
	_draw_toasts(mid)
	_draw_bag(me, view)
	_draw_jobs(view)
	_draw_vitals(me, view)
	_draw_map(me, view)
	_draw_catch(mid)
	_draw_trophy(view)
	_draw_jackpot(view, mid)
	if bag_open() and me.fainted:
		main.toggle_bag(false)
	if _log.visible or bag_open():
		return
	_draw_action(me, view, mid)
	_draw_harm(me, view)
	if main.deep_sea():
		_draw_dive(me, view, mid)
		_draw_wilds(me, view, mid)
	_draw_speech(view)


func _draw_top(mid: Vector2) -> void:
	if main.phase == "lobby":
		_plate(Rect2(mid.x - 300, 14, 600, 78))
		_text(Vector2(mid.x, 46), "Friends join at  %s" % main.local_ip if main.hosting() else "Waiting for the host", 24, CREAM, true)
		_text(Vector2(mid.x, 76), "%d of 4 here.  Enter sets off" % main.players.size() if main.hosting() else "Try a few casts while you wait", 17, GOLD, true)
		return
	var crew: Dictionary = main.crew
	if main.phase == "shop":
		var next: Array = main.day_row()
		_plate(Rect2(mid.x - 330, 12, 660, 96))
		_text(Vector2(mid.x, 42), "Market   next: day %d, %s" % [int(crew.day), next[0]], 24, CREAM, true)
		_text(Vector2(mid.x, 67), next[1], 16, SOFT, true)
		var waiting: String = "" if main.players.size() < 2 else "   (%d of %d ready)" % [int(crew.ready), main.players.size()]
		if main.hosting() and not main.solo:
			_text(Vector2(mid.x, 130), "Friends can join at  %s" % main.local_ip, 17, GOLD, true)
		_text(Vector2(mid.x, 95), "Enter when you're done shopping" + waiting, 17, TEAL, true)
		return
	var left: int = ceili(main.time_left)
	var clock: String = "%d:%02d" % [left / 60, left % 60]
	_plate(Rect2(mid.x - 230, 12, 460, 78))
	_text(Vector2(mid.x - 212, 42), "Deep sea" if main.deep_sea() else "Free play" if main.free_play() else "Week %d   Day %d" % [main.lap() + 1, int(crew.day)], 18, SOFT)
	var tick_pop: float = absf(1.0 - fmod(main.time_left, 1.0) * 2.0) if left <= 10 and not main.free_play() else 0.0
	_text(Vector2(mid.x, 44), clock, 30 + int(tick_pop * 8.0), CORAL if left <= 30 else CREAM, true)
	# Nothing puts the lanterns out in free play, so there's nothing to count.
	for i in 0 if main.free_play() else 3:
		var at: Vector2 = Vector2(mid.x + 150 + i * 28, 35)
		var lit: bool = i < int(crew.lanterns)
		var lamp: Texture2D = _art("lantern_on" if lit else "lantern_off")
		if lamp != null:
			_paint.draw_texture_rect(lamp, Rect2(at - Vector2(15, 17), Vector2(30, 30)), false)
		else:
			_paint.draw_circle(at, 7.5, GOLD if lit else Color(0.22, 0.28, 0.36))
	if main.phase == "vault":
		_bar(Vector2(mid.x - 210, 60), Vector2(420, 16), float(crew.pig) / maxf(float(crew.pig_max), 1.0), Color(1.0, 0.56, 0.66))
		_text(Vector2(mid.x, 74), main.boss_name(), 15, CREAM, true)
		return
	if main.phase == "boss" or main.phase == "dream":
		_bar(Vector2(mid.x - 210, 60), Vector2(420, 16), float(crew.boss) / maxf(float(crew.boss_max), 1.0), CORAL)
		_text(Vector2(mid.x, 74), main.boss_name(), 15, CREAM, true)
		return
	if main.free_play():
		_text(Vector2(mid.x + 140, 42), "Day %d" % int(crew.day), 18, SOFT)
		if int(crew.call) > 0:
			_text(Vector2(mid.x, 74), "B  throws the %s" % Kit.CALLS[int(crew.call) - 1][0], 16, GOLD, true)
		else:
			_text(Vector2(mid.x, 74), "No quota. The cooler pays coins", 15, SOFT, true)
		return
	var quota: float = maxf(float(crew.quota), 1.0)
	var done: bool = int(crew.banked) >= int(crew.quota)
	_bar(Vector2(mid.x - 210, 60), Vector2(420, 16), _shown_bank / quota, TEAL if done else GOLD)
	_text(Vector2(mid.x, 74), "%d / %d" % [int(crew.banked), int(crew.quota)], 15, CREAM, true)
	if done and main.hosting():
		_text(Vector2(mid.x, 114), "Enter ends the day early", 16, TEAL, true)


func _draw_crew() -> void:
	if main.roster.size() < 2:
		return
	var y: float = 24.0
	for row: Array in main.roster.values():
		_plate(Rect2(16, y, 214, 32))
		_paint.draw_circle(Vector2(34, y + 16), 7.0, main.tint_of(row))
		_text(Vector2(50, y + 22), "%s   %d" % [row[0], row[2]], 17, CREAM)
		y += 38.0


func _draw_banner(mid: Vector2) -> void:
	var seconds: float = _banner[2]
	if seconds <= 0.0:
		return
	var a: float = clampf(minf(seconds, 1.0), 0.0, 1.0)
	# Lands big and settles. The line below slides in after it.
	var land: float = 1.0 - pow(1.0 - clampf(_banner_age * 2.6, 0.0, 1.0), 3.0)
	var size: int = int(lerpf(68.0, 46.0, land))
	_text(Vector2(mid.x, mid.y - 120 + (1.0 - land) * 14.0), _banner[0], size, Color(CREAM.r, CREAM.g, CREAM.b, a * land), true)
	var late: float = smoothstep(0.25, 0.6, _banner_age)
	_text(Vector2(mid.x + (1.0 - late) * 60.0, mid.y - 84), _banner[1], 21, Color(GOLD.r, GOLD.g, GOLD.b, a * late), true)


func _draw_toasts(mid: Vector2) -> void:
	var y: float = maxf(188.0 if not main.surprise.is_empty() and main.phase == "day" else 144.0, _below_plates + 34.0)
	for t: Array in _toasts:
		var tint: Color = [CREAM, CORAL, TEAL][int(t[1])]
		tint.a = clampf(float(t[2]) * 2.0, 0.0, 1.0)
		var pop: float = clampf((float(t[2]) - 5.8) * 5.0, 0.0, 1.0)
		_text(Vector2(mid.x, y - pop * 10.0), t[0], 21 + int(pop * 5.0), tint, true)
		y += 30.0


func _draw_bag(me: Node3D, view: Vector2) -> void:
	var row: Array = main.stats_of(me.id)
	if row.size() < 5:
		return
	var bag: int = row[3]
	var coins: float = float(main.crew.wallet)
	if _shown_coins < 0.0:
		_shown_coins = coins
	# Numbers roll to where they're going, and jump when they go up.
	if coins > _shown_coins + 0.5 and _purse_pop <= 0.0:
		_purse_pop = 1.0
	if bag > int(_shown_bag) and _bag_pop <= 0.0:
		_bag_pop = 1.0
	_shown_coins = lerpf(_shown_coins, coins, 0.14) if absf(coins - _shown_coins) > 0.6 else coins
	_shown_bag = float(bag)
	_plate(Rect2(16, view.y - 92, 330, 76))
	var purse: Texture2D = _art("coin")
	if purse != null:
		_paint.draw_texture_rect(purse, Rect2(236, view.y - 50, 26, 26), false)
	_text(Vector2(266, view.y - 30), Kit.commas(int(round(_shown_coins))), (20 if coins < 100000.0 else 15) + int(sin(_purse_pop * PI) * 7.0), GOLD)
	_text(Vector2(34, view.y - 54), "Bag  %d" % bag, 28 + int(sin(_bag_pop * PI) * 9.0), GOLD if bag > 0 else CREAM)
	_text(Vector2(190, view.y - 56), "%d of %d" % [int(row[4]), main.pack.room()], 17, CORAL if int(row[4]) >= main.pack.room() else SOFT)
	_draw_supplies(view)
	_draw_tool(me, view)
	_draw_radio(view)
	_text(Vector2(34, view.y - 29), "I  opens your backpack" if bag > 0 else "Go catch something", 15, SOFT)
	if me.fuse > 0.0:
		_text(Vector2(364, view.y - 40), "FUSE %d" % ceili(me.fuse), 34, CORAL if fmod(me.fuse, 0.5) > 0.25 else GOLD)


## The station, and what's on it.
func _draw_radio(view: Vector2) -> void:
	var on_air: Array = main.radio.playing()
	if on_air.is_empty() or main.phase == "dream" or main.phase == "vault" or float(_catch[3] if _catch.size() > 3 else 0.0) > 0.0:
		return
	var at: Vector2 = Vector2(16, view.y - 386)
	var tint: Color = main.radio.TINTS[main.radio._mine()]
	_plate(Rect2(at, Vector2(330, 48)))
	# Bars that jump about like they're listening.
	var time: float = Time.get_ticks_msec() * 0.001
	for i in 4:
		var high: float = 6.0 + 20.0 * absf(sin(time * (3.1 + i * 1.3) + i * 1.7))
		_paint.draw_rect(Rect2(at + Vector2(14 + i * 8, 36 - high), Vector2(5, high)), tint)
	_text(at + Vector2(56, 20), on_air[0], 16, tint)
	var words: String = on_air[1]
	while words.length() > 4 and _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x > 262.0:
		words = words.substr(0, words.length() - 4).strip_edges() + "..."
	_text(at + Vector2(56, 38), words, 13, SOFT)


## What's in your free hand, and how long until it's ready again.
func _draw_tool(me: Node3D, view: Vector2) -> void:
	var kind: int = main.tools.held_by(me.id)
	if kind < 1 or not (main.playing() or main.phase == "shop"):
		return
	var row: Array = Kit.TOOLS[kind]
	var at: Vector2 = Vector2(16, view.y - 332)
	var up: bool = bool(main.tools.raised.get(me.id, false))
	_plate(Rect2(at, Vector2(330, 56)), DEEP if up else INK)
	var pic: Texture2D = _art("tool_%d" % kind)
	if pic != null:
		_paint.draw_texture_rect(pic, Rect2(at + Vector2(10, 5), Vector2(46, 46)), false)
	_text(at + Vector2(68, 24), row[0], 18, GOLD if up else CREAM)
	var wait: float = main.tools.left(kind)
	if wait > 0.0:
		_paint.draw_rect(Rect2(at + Vector2(68, 36), Vector2(200, 8)), Color(0.16, 0.22, 0.32))
		_paint.draw_rect(Rect2(at + Vector2(68, 36), Vector2(200.0 * (1.0 - wait / maxf(main.tools.REST[kind], 0.1)), 8)), TEAL)
		_text(at + Vector2(280, 46), "%d s" % ceili(wait), 15, SOFT)
	else:
		var how: String = str(row[3])
		if main.using_pad:
			how = how.replace("Q", "Right stick click")
		_text(at + Vector2(68, 45), how + ("      Z swaps" if main.crew.tools.size() > 1 and not main.using_pad else ""), 14, SOFT)


## What a raised spyglass, fish finder or grappling hook shows you.
func _draw_tool_view(me: Node3D, view: Vector2, mid: Vector2) -> void:
	if main.tools.zooming():
		var round_edge: float = view.y * 0.44
		var thick: float = view.length()
		_paint.draw_arc(mid, round_edge + thick * 0.5, 0.0, TAU, 96, Color(0.02, 0.03, 0.05), thick, true)
		_paint.draw_arc(mid, round_edge, 0.0, TAU, 96, Color(0.72, 0.52, 0.24), 8.0, true)
		var seen: Array = main.tools.sighted(me)
		if not seen.is_empty():
			_text(mid + Vector2(0, round_edge * 0.6), seen[0], 26, GOLD, true)
			_text(mid + Vector2(0, round_edge * 0.6 + 28), "%d metres" % int(seen[1]), 18, CREAM, true)
	elif main.tools.up(me.id, main.tools.FINDER):
		var at: Vector2 = mid + Vector2(130, -140)
		var list: Array = main.tools.bites(me)
		_plate(Rect2(at, Vector2(290, 62 + 44 * maxi(list.size(), 1))), DEEP)
		_text(at + Vector2(18, 32), "Likely to bite here", 18, TEAL)
		if list.is_empty():
			_text(at + Vector2(18, 72), "Point it at open water", 16, SOFT)
		for i in list.size():
			var y: float = at.y + 50.0 + i * 44.0
			var pic: Texture2D = _art("fish_%d" % int(list[i][0]))
			if pic != null:
				var fit: Vector2 = pic.get_size() * minf(52.0 / pic.get_width(), 36.0 / pic.get_height())
				_paint.draw_texture_rect(pic, Rect2(Vector2(at.x + 16, y) + (Vector2(52, 36) - fit) * 0.5, fit), false)
			_text(Vector2(at.x + 80, y + 24), Kit.FISH[int(list[i][0])][0], 16, CREAM)
			_text(Vector2(at.x + 234, y + 24), "%d%%" % int(list[i][1]), 16, GOLD)
	elif main.tools.aim.is_finite() and main.tools.left(main.tools.GRAPPLE) <= 0.0 and me.lock_id == 0 and not me.aiming_boss:
		_paint.draw_arc(mid, 20.0, 0.0, TAU, 40, TEAL, 3.0, true)
		_text(mid + Vector2(0, 48), "%d m" % int(main.tools.aim.distance_to(me.global_position)), 16, TEAL, true)


## Food and first aid within easy reach, when you have any.
func _draw_supplies(view: Vector2) -> void:
	var x: float = 16.0
	for i in main.pack.SUPPLIES.size():
		var what: String = main.pack.SUPPLIES[i]
		var have: int = main.pack.held(what)
		if have < 1:
			continue
		_plate(Rect2(x, view.y - 268, 104, 54))
		var pic: Texture2D = _art(what)
		if pic != null:
			_paint.draw_texture_rect(pic, Rect2(x + 28, view.y - 264, 44, 44), false)
		_text(Vector2(x + 10, view.y - 234), str(i + 5), 16, SOFT)
		_text(Vector2(x + 74, view.y - 226), "x%d" % have, 15, GOLD)
		x += 110.0


## Colour creeps over the screen when something is wrong.
func _draw_feelings(me: Node3D, view: Vector2) -> void:
	var all: Rect2 = Rect2(Vector2.ZERO, view)
	var hp: float = main.vital(me.id, 2)
	var warm: float = main.vital(me.id, 1)
	if me.fainted:
		_paint.draw_rect(all, Color(0.02, 0.02, 0.06, 0.72))
		return
	if warm < 25.0:
		_paint.draw_rect(all, Color(0.55, 0.8, 1.0, (25.0 - warm) * 0.007))
	if hp < 35.0:
		var beat: float = 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.008)
		_paint.draw_rect(all, Color(0.8, 0.05, 0.05, (35.0 - hp) * 0.007 * beat))


func _draw_vitals(me: Node3D, view: Vector2) -> void:
	if main.phase == "lobby":
		return
	var top: float = view.y - 206.0
	_plate(Rect2(16, top, 330, 106))
	var names: Array = ["Food", "Warmth", "Health"]
	var icons: Array = ["food", "warm", "health"]
	var tints: Array = [GOLD, Color(1.0, 0.56, 0.3), TEAL]
	for i in 3:
		var value: float = main.vital(me.id, i)
		var low: bool = value < 25.0
		_gauges[i] = lerpf(_gauges[i], value, 0.12)
		var y: float = top + 24.0 + i * 23.0
		var icon: Texture2D = _art(icons[i])
		var left: float = 64.0
		if icon != null:
			# An icon beats faster the worse things are.
			var beat: float = absf(sin(Time.get_ticks_msec() * 0.007)) * 5.0 if low else 0.0
			_paint.draw_texture_rect(icon, Rect2(32 - beat * 0.5, y - 18 - beat * 0.5, 24 + beat, 24 + beat), false)
		else:
			left = 110.0
			_text(Vector2(34, y), names[i], 15, CORAL if low else SOFT)
		var tint: Color = CORAL if low and fmod(Time.get_ticks_msec() * 0.001, 0.6) < 0.3 else tints[i]
		_paint.draw_rect(Rect2(left, y - 11, 328.0 - left, 11), Color(0.16, 0.22, 0.32))
		_paint.draw_rect(Rect2(left, y - 11, (328.0 - left) * clampf(_gauges[i] / 100.0, 0.0, 1.0), 11), tint)
	var burn: int = ceili(main.fire)
	_text(Vector2(34, top + 95), "Campfire %d%%" % burn if burn > 0 else "Campfire is out!", 15, CORAL if burn < 20 else SOFT)
	_text(Vector2(200, top + 95), "Wood %d / 3    Pots %d" % [int(main.vital(me.id, 4)), _my_pots(me)], 15, SOFT)


func _my_pots(me: Node3D) -> int:
	var row: Array = main.stats_of(me.id)
	return int(row[12]) if row.size() > 12 else 0


func _loot_hint(lid: int) -> String:
	return ["E  open the crate", "E  eat the berries", "E  dig here", "E  grab the star", "E  grab the fish", "E  open the oyster", "E  open the chest", "E  pick it up", "E  pick the fish back up"][int(main.loot[lid][0])]


## The same, for whoever is aboard something big.
func _ship_hint(me: Node3D) -> String:
	if me.driving:
		return "WASD steers      E  leave the wheel"
	var at: Vector3 = me.deck_pos
	if me.resting >= 0:
		if Ship.SPOTS[me.resting][0] == "gun":
			return "Aim and click to fire      E  step away"
		if Ship.SPOTS[me.resting][0] == "sit":
			return "R  raise a mug      E  get up"
		if not main.free_play():
			return "Resting      E  get up"
		var asleep: int = 0
		for pid: int in main.rests:
			asleep += int(Ship.SPOTS[int(main.rests[pid])][0] == "sleep")
		return "Good night" if asleep >= main.players.size() else "Asleep: %d of %d. Everyone, and it's tomorrow" % [asleep, main.players.size()]
	var berth: Array = main.seat_of(me.id)
	if not berth.is_empty() and main.wilds.near_leak(int(berth[0]), at) >= 0:
		return "Tap E to patch the leak"
	var what: Array = Ship.action(at, main.rests.values())
	var doing: String = what[0] if not what.is_empty() else ""
	if doing == "wheel":
		var seat: Array = main.seat_of(me.id)
		var busy: int = 0 if seat.is_empty() else int(main.boats[seat[0]].seats[0])
		return "E  take the wheel" if busy == 0 else "%s is steering" % main.who(busy)
	var cook: String = "      R  cook a fish" if Ship.by_stove(at) and not main.pack.items.is_empty() else ""
	match doing:
		"sit":
			return "E  sit down" + cook
		"sleep":
			return "E  sleep until tomorrow" if main.free_play() else "E  lie down and rest"
		"music":
			return "E  %s the gramophone" % ("stop" if main.gramophone else "play")
		"radio":
			return "E  ask Nell about the weather"
		"gun":
			return "E  man the cannon"
		"net":
			return "E  lower the trawl net" if main.wilds.net.is_empty() else "E  haul in the net"
	if Ship.by_stove(at):
		return "R  cook a fish" if cook != "" else "Warming up by the fire"
	if doing == "rail":
		return "E  climb off      hold click to fish"
	return ""


## What E and R would do here, or an empty string.
func _camp_hint(me: Node3D) -> String:
	if main.phase == "lobby":
		if me.on_ship:
			return _ship_hint(me)
		if me.seated:
			return "WASD steers      E  hop out"
		return "E  board the boat" if main.near_boat(me.global_position) >= 0 else ""
	var fallen: int = main.near_fallen(me.id)
	if fallen != 0:
		return "Tap E to wake %s" % main.who(fallen)
	var pot: int = main.near_pot(me.global_position)
	if pot != 0:
		return "E  empty the crab pot (%d)" % int(main.pots[pot][1]) if int(main.pots[pot][1]) > 0 else "E  take the empty pot back"
	if main.deep_sea() and not me.seated:
		var who: int = main.voyage.near_folk(me.global_position)
		if who >= 0:
			return "E  talk to %s" % main.voyage.folk_name(who)
		if main.wilds.hint(me.global_position) != "":
			return main.wilds.hint(me.global_position)
	if me.on_ship:
		return _ship_hint(me)
	if me.seated:
		return "WASD steers      E  hop out      hold click to fish" if me.driving else "E  hop out      hold click to fish"
	var lid: int = main.near_loot(me.global_position)
	if lid != 0:
		return _loot_hint(lid)
	if main.world.near_chest(me.global_position):
		if main.crew.pig_done:
			return "The chest is empty. Worth it."
		if int(main.crew.scraps) >= 3 and main.phase == "day":
			return "E  fit the scraps of map into the lid"
		return "There's a map carved in the lid, with three pieces missing" if int(main.crew.scraps) == 0 else "The lid is missing %d more" % (3 - int(main.crew.scraps))
	if main.world.near_shrine(me.global_position):
		return "E  offer a fish to the stones"
	if main.near_wood(me.global_position) != 0:
		return "E  pick up driftwood"
	var at: Vector3 = me.global_position
	if not main.near_fire(at) and not main.world.near_brazier(at) and main.near_boat(at) < 0 and main.cooler.in_reach(at) and not main.cooler.choices().is_empty():
		return "R  take out a fish for the cooler"
	if not main.near_fire(at) and not main.world.near_brazier(at):
		return "E  board the boat" if main.near_boat(at) >= 0 else ""
	var parts: PackedStringArray = PackedStringArray()
	if main.vital(me.id, 4) > 0.0 and main.near_fire(at):
		parts.append("E  feed the fire")
	var row: Array = main.stats_of(me.id)
	if row.size() > 4 and int(row[4]) > 0 and main.cozy(at):
		parts.append("R  cook a fish")
	if parts.is_empty():
		return "Warming up ..." if main.cozy(at) else "The fire is out. Find driftwood on the beach"
	return "      ".join(parts)


## The picture card for the fish you just landed.
func _draw_catch(mid: Vector2) -> void:
	var seconds: float = _catch[3]
	var pic: Texture2D = _art("fish_%d" % int(_catch[0]))
	if seconds <= 0.0 or pic == null:
		return
	# Slides in from the left, then out again.
	var slide: float = clampf(minf(seconds, 3.5 - seconds) * 5.0, 0.0, 1.0)
	var at: Vector2 = Vector2(-260.0 + 276.0 * smoothstep(0.0, 1.0, slide), mid.y - 96.0)
	_plate(Rect2(at, Vector2(244, 184)))
	_paint.draw_texture_rect(pic, Rect2(at + Vector2(26, 6), Vector2(192, 120)), false)
	_text(at + Vector2(122, 146), _catch[1], 19, CREAM, true)
	_text(at + Vector2(122, 170), _catch[2], 17, GOLD, true)


## A crow's nest shows you more of the sea.
func _reach() -> float:
	return 1.0 + 0.4 * main.level("nest")


## Round map, turned so that up is where the camera looks.
func _draw_map(me: Node3D, view: Vector2) -> void:
	if main.phase == "vault" or main.phase == "dream":
		return
	var mid: Vector2 = Vector2(view.x - 96.0, view.y - 96.0)
	var size: float = 78.0
	_paint.draw_circle(mid, size + 5.0, INK)
	_paint.draw_arc(mid, size + 5.0, 0.0, TAU, 64, Color(GOLD.r, GOLD.g, GOLD.b, 0.7), 2.0, true)
	var turn: float = me.cam.global_rotation.y
	var here: Vector3 = me.global_position
	_blip(mid, size, here, turn, Vector3.ZERO, 7.0, GOLD, "Home")
	var tints: Array = [Color(0.85, 0.65, 0.42), Color(0.5, 0.85, 0.45), Color(0.35, 0.75, 1.0), Color(1.0, 0.6, 0.55), Color(0.45, 1.0, 0.8), Color(1.0, 0.85, 0.35), Color(1.0, 0.42, 0.25), Color(0.8, 0.78, 0.88)]
	if main.phase == "day" and (main.deep_sea() or main.world.rough > 0.2):
		_edge_text(view, 234.0, "%s, %.1f m waves" % [main.weather.title(), main.weather.waves()], CORAL if main.world.rough > 0.9 else CREAM)
	if main.deep_sea():
		var home: float = Vector2(here.x, here.z).length()
		_edge_text(view, 216.0, "%s m from home   %d charted" % [Kit.commas(int(home)), main.crew.charted.size()], SOFT)
		for isle: Dictionary in main.world.ocean.isles_near(here, 430.0 * _reach()):
			var known: bool = main.crew.charted.has(isle.key)
			_blip(mid, size, here, turn, isle.pos, 5.0 if known else 4.0, tints[int(isle.kind) - 1] if known else Color(0.6, 0.68, 0.78), isle.name if known else ("Uncharted village, with a shipwright" if isle.lived_in else "Uncharted"))
	for isle in main.world.isles:
		# Past the edge of the chart, only what's close is worth a dot.
		if main.deep_sea() and here.distance_to(isle.pos) > 430.0 * _reach():
			continue
		_blip(mid, size, here, turn, isle.pos, 6.0, tints[int(isle.kind) - 1], isle.name)
	if main.undertow_up():
		_blip(mid, size, here, turn, main.undertow_spot(), 8.0, CORAL, "The Undertow")
	if main.heron_up():
		_blip(mid, size, here, turn, main.world.heron.torso().global_position, 8.0, CREAM, "The Night Heron")
	if main.deep_sea():
		for i in Kit.FOLK.size():
			var mark: int = main.voyage.mark_of(i)
			if mark > 0:
				_blip(mid, size, here, turn, main.world.reef.folk[i], 4.5, TEAL if mark == 2 else GOLD, "%s has %s" % [Kit.FOLK[i][0], "your reward" if mark == 2 else "a quest"])
		if not main.wilds.cargo().is_empty():
			_blip(mid, size, here, turn, main.wilds.cargo().pos, 6.0, TEAL, "%s wants its cargo" % main.wilds.cargo().name)
			_edge_text(view, 252.0, "Aboard: %s for %s" % [main.wilds.cargo().what, main.wilds.cargo().name], TEAL)
		if not main.wilds.chart().is_empty():
			_blip(mid, size, here, turn, main.wilds.chart().pos, 6.0, CORAL, "X marks the spot, %s" % main.wilds.chart().name)
		if main.wilds.bottle != Vector3.INF:
			_blip(mid, size, here, turn, main.wilds.bottle, 3.5, Color(0.55, 1.0, 0.7), "Something floating")
		if not main.wilds.whale.is_empty() and not main.wilds.whale.shot:
			_blip(mid, size, here, turn, main.wilds.whale_spot(main.wilds.whale, main.wilds.whale.age)[0], 6.0, Color(0.6, 0.8, 1.0), "Something huge")
		if not main.wilds.raider.is_empty():
			_blip(mid, size, here, turn, main.wilds.raider.view, 7.0, Color(1.0, 0.2, 0.2), main.wilds.raider.name)
		for lid: int in main.loot:
			if int(main.loot[lid][0]) == 7:
				_blip(mid, size, here, turn, main.loot[lid][1], 5.0, CORAL, "%s, %d m down" % [Kit.RELICS[int(main.loot[lid][2])], int(-main.loot[lid][1].y)])
	if main.deep_sea() and main.dream.awake_stones() >= 3 and not main.crew.slept:
		_blip(mid, size, here, turn, main.world.reef.secrets[3], 5.0, Color(0.36, 1.0, 0.75), "Something is knocking")
	for id: int in main.pots:
		_blip(mid, size, here, turn, main.pots[id][0], 3.0, Color(1.0, 0.45, 0.2), "")
	for b: Dictionary in main.boats:
		_blip(mid, size, here, turn, b.pos, 3.5, CREAM, "")
	for pid: int in main.players:
		if pid != me.id:
			_blip(mid, size, here, turn, main.players[pid].global_position, 4.0, main.tint_of(main.stats_of(pid)), "")
	_paint.draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -7), mid + Vector2(5, 6), mid + Vector2(-5, 6)]), CREAM)


## A line over the round map, kept clear of the edge of the screen.
func _edge_text(view: Vector2, up: float, words: String, tint: Color) -> void:
	var wide: float = _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	_text(Vector2(minf(view.x - 96.0 - wide * 0.5, view.x - 18.0 - wide), view.y - up), words, 14, tint)


func _blip(mid: Vector2, size: float, here: Vector3, turn: float, there: Vector3, r: float, tint: Color, words: String) -> void:
	var off: Vector2 = Vector2(there.x - here.x, there.z - here.z).rotated(turn)
	var away: float = off.length()
	var at: Vector2 = off / (150.0 * _reach() if main.deep_sea() else 100.0) * size
	if at.length() > size:
		at = at.normalized() * size
	_paint.draw_circle(mid + at, r, tint)
	# Name whatever you're facing.
	if words != "" and away > 24.0 and off.y < 0.0 and absf(off.x) < away * 0.26:
		_text(mid + Vector2(0, -size - 14.0), "%s  %d m" % [words, int(away)], 15, tint, true)


func _draw_jobs(view: Vector2) -> void:
	if main.phase != "day":
		return
	var y: float = 16.0
	for job: Array in main.crew.jobs:
		var need: int = job[2]
		var have: int = mini(int(job[1]), need)
		var done: bool = have >= need
		_plate(Rect2(view.x - 326, y, 310, 56))
		_text(Vector2(view.x - 310, y + 23), str(Kit.JOBS[job[0]][0]) % need, 16, TEAL if done else CREAM)
		_text(Vector2(view.x - 310, y + 45), "done" if done else "%d / %d" % [have, need], 15, TEAL if done else SOFT)
		_text(Vector2(view.x - 72, y + 45), "+%d" % int(job[3]), 16, GOLD)
		y += 64.0
	if not main.deep_sea():
		return
	for i: int in main.crew.quests:
		var row: Array = Kit.QUESTS[i]
		var ready_now: bool = main.voyage.is_done(i)
		_plate(Rect2(view.x - 326, y, 310, 48), DEEP)
		_text(Vector2(view.x - 310, y + 19), row[1], 15, GOLD)
		_text(Vector2(view.x - 310, y + 38), "Go and tell %s" % main.voyage.folk_name(int(row[0])) if ready_now else str(row[10]), 13, TEAL if ready_now else CREAM)
		if int(row[6]) > 1 and not ready_now:
			_text(Vector2(view.x - 72, y + 19), "%d / %d" % [int(main.crew.quests[i]), int(row[6])], 14, SOFT)
		y += 54.0


## Threats that need an answer right now.
func _draw_danger(me: Node3D, mid: Vector2) -> void:
	if main.phase == "vault":
		var out: float = Vector2(me.global_position.x, me.global_position.z).length()
		for wave in main.world.piggy.waves:
			var gap: float = out - float(wave.radius)
			if gap > 0.0 and gap < 5.0:
				_text(mid + Vector2(0, -150), "JUMP!" if gap < 2.0 else "Shockwave ...", 40 if gap < 2.0 else 24, CORAL if gap < 2.0 else GOLD, true)
		return
	if me.gull > 0.0:
		var now: bool = me.gull < 0.45
		_paint.draw_arc(mid + Vector2(0, -150), 26.0, 0.0, TAU, 40, CREAM, 3.0, true)
		_paint.draw_arc(mid + Vector2(0, -150), 26.0 + me.gull * 34.0, 0.0, TAU, 48, CORAL if now else GOLD, 4.0, true)
		_text(mid + Vector2(0, -196 if now else -192), "SPACE!" if now else "Thief gull! Press Space as the ring closes", 34 if now else 20, CORAL if now else GOLD, true)
	if not main.world.shark.visible:
		return
	var fin: Vector3 = main.world.shark.global_position
	if me.swimming():
		if fin.distance_to(me.global_position) < 16.0:
			_text(mid + Vector2(0, 100), "SHARK! Get out of the water!", 28, CORAL, true)
	elif me.act == "fight" and me.line_mode == Player.LINE_FIGHT:
		var gap: float = fin.distance_to(me.bait_spot())
		if gap < 14.0:
			_text(mid + Vector2(0, 100), "Shark after your catch!  %d m" % int(gap), 26, CORAL, true)


func _draw_action(me: Node3D, view: Vector2, mid: Vector2) -> void:
	if me.fainted:
		_text(mid, "The lava got you" if Time.get_ticks_msec() - main.burnt_at < 4000 else "You passed out", 44, CREAM, true)
		var left: int = ceili(main.vital(me.id, 3))
		_text(mid + Vector2(0, 40), "Nobody is coming" if main.players.size() < 2 else "A friend can wake you: %d" % left, 22, CORAL, true)
		return
	_draw_tool_view(me, view, mid)
	_draw_danger(me, mid)
	var low: Vector2 = Vector2(mid.x, view.y - 130.0)
	var bait: Dictionary = main.bait_held_by(me.id)
	if not bait.is_empty():
		_text(Vector2(mid.x, mid.y - 90), "+%d" % int(bait.value), 54, GOLD, true)
		if int(bait.phase) == 4:
			_text(low, "MASH SPACE!", 36, CORAL, true)
			_bar(low + Vector2(-150, 14), Vector2(300, 18), bait.mash, TEAL)
			_bar(low + Vector2(-150, 48), Vector2(300, 8), me.global_position.y / 25.0, CORAL)
			_text(low + Vector2(0, 82), "how close you are to its mouth", 14, CREAM, true)
		else:
			_text(low, "SPACE lets go", 28, CORAL if int(bait.phase) == 3 else CREAM, true)
		return
	_paint.draw_circle(mid, 3.0, CREAM)
	if me.lock_id != 0 and (me.act == "idle" or me.act == "charge"):
		_draw_lock(me, mid)
	elif me.aiming_boss and me.act == "idle":
		_paint.draw_arc(mid, 26.0, 0.0, TAU, 40, CORAL, 3.0, true)
		_text(mid + Vector2(0, 58), "Click to hook it", 24, CORAL, true)
	match me.act:
		"charge":
			_bar(low + Vector2(-120, 0), Vector2(240, 14), me.charge, TEAL if me.can_land else CORAL)
		"heave":
			_draw_hand(me, low)
		"waiting":
			_text(low, "Wait for it ...   (click to reel in)", 18, CREAM, true)
		"bite":
			_text(low, "BITE!  CLICK!", 48, GOLD, true)
		"tether":
			_text(low, "Holding their line   (F lets go)", 24, TEAL, true)
		"fight":
			_draw_fight(me, low)
		"idle":
			if main.cooler.hand != 0:
				_draw_hand(me, low)
			elif _draw_store(me, low):
				pass
			elif main.playing() and main.bait_near(me.global_position):
				_text(low, "E  grab the free prize (what could go wrong?)", 24, GOLD, true)
			elif me.under() and main.dream.near_thing(me.global_position) != 0:
				_text(low, main.dream.hint(main.dream.near_thing(me.global_position)), 24, Color(0.45, 1.0, 0.78), true)
			elif me.under():
				var lid: int = main.near_loot(me.global_position)
				if lid != 0:
					_text(low, _loot_hint(lid), 24, GOLD, true)
			elif me.swimming() and main.deep_sea():
				_text(low, "C  dive      E  climb into a boat      Space hops out", 18, CREAM, true)
			elif me.swimming():
				_text(low, "You can't cast while swimming. Space hops out.", 18, CREAM, true)
			elif _camp_hint(me) != "":
				_text(low, _camp_hint(me), 24, GOLD, true)
			elif (main.phase == "boss" or main.phase == "vault") and not me.aiming_boss:
				_text(low, _boss_hint(me), 20, CREAM, true)


## The fish in your hand, with its neighbours in the bag on either side.
func _draw_hand(me: Node3D, low: Vector2) -> void:
	var list: Array = main.cooler.choices()
	var at: int = main.cooler.place(list)
	if at < 0:
		return
	var item: Array = list[at]
	var top: Vector2 = low + Vector2(-240, -58)
	_plate(Rect2(top, Vector2(480, 108)), DEEP)
	for side: int in [-1, 0, 1]:
		if side != 0 and list.size() < (3 if side < 0 else 2):
			continue
		var other: Array = list[posmod(at + side, list.size())]
		var pic: Texture2D = _art(Kit.item_art(int(other[1])))
		if pic == null:
			continue
		var room: Vector2 = Vector2(120, 78) if side == 0 else Vector2(62, 42)
		var fit: Vector2 = pic.get_size() * minf(room.x / pic.get_width(), room.y / pic.get_height())
		_paint.draw_texture_rect(pic, Rect2(top + Vector2(240 + side * 178, 42) - fit * 0.5, fit), false, Color(1, 1, 1, 1.0 if side == 0 else 0.5))
	_text(top + Vector2(240, 98), "%s   +%d      %d of %d" % [Kit.item_name(int(item[1])), int(item[2]), at + 1, list.size()], 18, GOLD, true)
	if list.size() > 1:
		_text(top + Vector2(12, 48), "<", 24, SOFT)
		_text(top + Vector2(454, 48), ">", 24, SOFT)
	if me.act == "heave":
		_bar(top + Vector2(120, -30), Vector2(240, 14), me.charge, TEAL if me.can_land else GOLD)
		_text(top + Vector2(240, -44), "Let go!" if me.can_land else "Let go when the ring turns green", 20, TEAL if me.can_land else CREAM, true)
	elif main.cooler.too_close(me.global_position):
		_text(top + Vector2(240, -16), "Step back behind the gold ring", 20, CORAL, true)
	else:
		_text(top + Vector2(240, -16), "Hold RT to throw      Right stick click changes fish      B puts it away" if main.using_pad else "Hold click to throw      Wheel or Z changes fish      R puts it away", 17, CREAM, true)


## What's left of the boat you're in, once there's something missing.
func _draw_harm(me: Node3D, view: Vector2) -> void:
	var seat: Array = main.seat_of(me.id)
	if seat.is_empty() or not main.playing():
		return
	var left: float = main.wear.left(int(seat[0]))
	if left >= 99.5:
		return
	var tint: Color = TEAL if left > 60.0 else (GOLD if left > 30.0 else CORAL)
	_plate(Rect2(16, view.y - 258, 330, 44))
	_text(Vector2(30, view.y - 239), "Boat  %d%%" % ceili(left), 15, tint)
	_bar(Vector2(30, view.y - 231), Vector2(302, 8), left / 100.0, tint)


## Pirates, leaks, the net, and a whale worth a photo.
func _draw_wilds(me: Node3D, view: Vector2, mid: Vector2) -> void:
	var wilds: Node3D = main.wilds
	var y: float = 108.0
	_below_plates = 0.0
	if not wilds.raider.is_empty():
		_plate(Rect2(mid.x - 170, y, 340, 44))
		_text(Vector2(mid.x, y + 19), wilds.raider.name, 17, CORAL, true)
		_bar(Vector2(mid.x - 150, y + 27), Vector2(300, 9), float(wilds.raider.hp) / maxf(float(wilds.raider.max), 1.0), CORAL)
		y += 52.0
	var seat: Array = main.seat_of(me.id)
	var ship: int = int(seat[0]) if me.on_ship and not seat.is_empty() else -1
	if wilds.hulls.has(ship):
		var holes: int = wilds.hulls[ship].holes.size()
		_plate(Rect2(mid.x - 170, y, 340, 44))
		_text(Vector2(mid.x, y + 19), "%d leak%s below deck" % [holes, "" if holes == 1 else "s"] if holes > 0 else "Pumping her dry", 16, CORAL if holes > 0 else TEAL, true)
		_bar(Vector2(mid.x - 150, y + 27), Vector2(300, 9), float(wilds.hulls[ship].water) / 100.0, Color(0.35, 0.7, 1.0))
		y += 52.0
	if not wilds.net.is_empty() and int(wilds.net.ship) == ship:
		var pace: float = absf(float(main.boats[ship].speed))
		_plate(Rect2(mid.x - 170, y, 340, 44))
		_text(Vector2(mid.x, y + 19), "Net full. Haul it in!" if float(wilds.net.fill) >= 100.0 else ("Net's down. Keep moving" if pace < wilds.NET_BEST.x else ("Too fast. Ease off a little" if pace > wilds.NET_BEST.y else "Net's filling nicely")), 16, GOLD, true)
		_bar(Vector2(mid.x - 150, y + 27), Vector2(300, 9), float(wilds.net.fill) / 100.0, TEAL)
		y += 52.0
	if y > 108.0:
		_below_plates = y
	if me.resting >= 0 and Ship.SPOTS[me.resting][0] == "gun":
		var ready_now: bool = wilds.gun_t <= 0.0
		_paint.draw_arc(mid, 20.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - wilds.gun_t / wilds.reload()), 40, TEAL if ready_now else CREAM, 3.0, true)
		if not wilds.raider.is_empty():
			# Where to aim so that she sails into it.
			var spot: Vector3 = wilds.lead_point(me.global_position)
			if not me.cam.is_position_behind(spot) and me.global_position.distance_to(spot) < wilds.GUN_FAR:
				var at: Vector2 = me.cam.unproject_position(spot) * (view / get_viewport().get_visible_rect().size)
				_paint.draw_arc(at, 13.0, 0.0, TAU, 32, CORAL, 2.5, true)
				_paint.draw_circle(at, 2.5, CORAL)
	elif wilds.whale_in_view():
		_text(Vector2(mid.x, view.y - 168.0), "P  photograph the whale", 20, Color(0.7, 0.88, 1.0), true)


## Says whose counter this is.
func _draw_store(me: Node3D, low: Vector2) -> bool:
	var which: int = main.store_here(me)
	if which < 0:
		return false
	var row: Array = Kit.store_row(which)
	var at: Vector2 = low + Vector2(-190, -30)
	_plate(Rect2(at, Vector2(380, 80)), DEEP)
	var pic: Texture2D = _art(row[1])
	if pic != null:
		_paint.draw_texture_rect(pic, Rect2(at + Vector2(14, 12), Vector2(56, 56)), false)
	_text(at + Vector2(88, 34), str(row[0]).capitalize(), 23, CREAM)
	_text(at + Vector2(88, 62), "E  sell your fish" if which == 0 else "E  see what's for sale", 18, GOLD)
	return true


## Air, depth, and what the harpoon is pointing at.
func _draw_dive(me: Node3D, view: Vector2, mid: Vector2) -> void:
	if not me.under() or me.fainted:
		return
	if main.phase == "dream":
		_draw_dream(me, view, mid)
		return
	var air: float = main.vital(me.id, 5)
	var down: float = -me.global_position.y
	var most: int = main.voyage.limit()
	var at: Vector2 = Vector2(mid.x - 170.0, 104.0)
	_plate(Rect2(at, Vector2(340, 64)), DEEP)
	var low_air: bool = air < 30.0
	var blink: bool = fmod(Time.get_ticks_msec() * 0.001, 0.5) < 0.25
	_text(at + Vector2(16, 24), "Air", 16, CORAL if low_air else SOFT)
	_paint.draw_rect(Rect2(at + Vector2(56, 12), Vector2(268, 14)), Color(0.16, 0.22, 0.32))
	_paint.draw_rect(Rect2(at + Vector2(56, 12), Vector2(268.0 * clampf(air / 100.0, 0.0, 1.0), 14)), CORAL if low_air and blink else Color(0.6, 0.95, 1.0))
	var crushed: bool = down > most + 1.0
	_text(at + Vector2(16, 52), "%d m" % int(down), 20, CORAL if crushed else CREAM)
	_text(at + Vector2(90, 51), "Your suit is good to %d m" % most, 14, CORAL if crushed else SOFT)
	if crushed:
		_text(Vector2(mid.x, 206), "TOO DEEP! Swim up", 30, CORAL, true)
	elif air <= 0.0:
		_text(Vector2(mid.x, 206), "OUT OF AIR! Swim up", 30, CORAL, true)
	elif low_air:
		_text(Vector2(mid.x, 206), "Air is low. Head up, or find a bubbling vent", 22, GOLD, true)
	if me.prey_id == 0:
		_paint.draw_arc(mid, 14.0, 0.0, TAU, 32, Color(CREAM.r, CREAM.g, CREAM.b, 0.6), 2.0, true)
		return
	_paint.draw_arc(mid, 24.0, 0.0, TAU, 40, TEAL if me.spear_t <= 0.0 else SOFT, 3.0, true)
	_text(mid + Vector2(0, 54), "Shark! Click to scare it off" if me.prey_id == -1 else main.world.reef.name_of(me.prey_id), 20, CORAL if me.prey_id == -1 else CREAM, true)


## Down there the only things worth knowing are where he's looking and when to stop looking back.
func _draw_dream(me: Node3D, view: Vector2, mid: Vector2) -> void:
	var mood: String = main.dream.mood
	var beat: float = fmod(Time.get_ticks_msec() * 0.001, 0.4)
	if mood == "warn":
		_text(Vector2(mid.x, 150), "LOOK AWAY!", 46 if beat < 0.2 else 40, CORAL, true)
	elif mood == "stare":
		if main.dream.looking():
			# The edges close in for as long as you keep looking.
			var red: Color = Color(0.8, 0.0, 0.05, 0.3 + 0.15 * sin(beat * 15.0))
			_paint.draw_rect(Rect2(Vector2.ZERO, view), red)
			_text(Vector2(mid.x, 150), "DON'T LOOK AT HIM", 46, CREAM, true)
		else:
			_text(Vector2(mid.x, 150), "Keep looking away ...", 26, GOLD, true)
	elif mood == "inhale":
		_text(Vector2(mid.x, 150), "SWIM AWAY!   (Shift is faster)", 38, CORAL, true)
	var lined_up: bool = me.prey_id == -2
	_paint.draw_arc(mid, 24.0 if lined_up else 14.0, 0.0, TAU, 40, (TEAL if me.spear_t <= 0.0 else SOFT) if lined_up else Color(CREAM.r, CREAM.g, CREAM.b, 0.6), 3.0 if lined_up else 2.0, true)
	if mood == "calm" and not lined_up:
		_text(mid + Vector2(0, 54), "Get closer and aim for an eye", 18, SOFT, true)


## Somebody's talking to you.
func _draw_speech(view: Vector2) -> void:
	var left: float = main.voyage.speech[2]
	if left <= 0.0:
		return
	var shown: float = clampf(left * 3.0, 0.0, 1.0)
	var lines: PackedStringArray = _wrapped(main.voyage.speech[1], 62)
	var tall: float = 58.0 + lines.size() * 24.0
	var at: Vector2 = Vector2(view.x * 0.5 - 300.0, view.y - 188.0 - tall)
	_plate(Rect2(at, Vector2(600, tall)), Color(DEEP.r, DEEP.g, DEEP.b, 0.94 * shown))
	_text(at + Vector2(24, 32), main.voyage.speech[0], 20, Color(GOLD.r, GOLD.g, GOLD.b, shown))
	for i in lines.size():
		_text(at + Vector2(24, 60 + i * 24), lines[i], 18, Color(CREAM.r, CREAM.g, CREAM.b, shown))


func _wrapped(words: String, wide: int) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	var line: String = ""
	for word: String in words.split(" "):
		if line.length() + word.length() + 1 > wide:
			lines.append(line)
			line = word
		else:
			line = word if line == "" else line + " " + word
	lines.append(line)
	return lines


func _boss_hint(me: Node3D) -> String:
	if main.phase == "vault":
		return "Hook the coin slot on his back. Jump his shockwaves." if int(main.crew.pig) > 0 else ""
	if main.foe() == 2:
		if main.beak_stuck():
			return "Its beak is stuck! Aim at its head and click." if main.boss_in_reach(me.global_position) else "Its beak is stuck! Get closer."
		return "Get out of the white circle!" if main.beak_wait > 0.0 else "It's choosing. Keep moving ..."
	if not main.undertow_week():
		return "Look up. Aim at the beast and click."
	if not main.undertow_up():
		return "It's under. Watch the water ..."
	return "Aim at the Undertow and click." if main.boss_in_reach(me.global_position) else "Too far. Take a boat or a dock closer."


## A million coins deserves a moment.
func jackpot(sum: int) -> void:
	_jackpot_sum = sum
	_jackpot_t = 10.0


func _draw_jackpot(view: Vector2, mid: Vector2) -> void:
	if _jackpot_t <= 0.0:
		return
	var age: float = 10.0 - _jackpot_t
	var fade: float = clampf(minf(age * 2.0, _jackpot_t), 0.0, 1.0)
	_paint.draw_rect(Rect2(Vector2.ZERO, view), Color(0.12, 0.05, 0.02, 0.45 * fade))
	var pic: Texture2D = _art("oinkbeard")
	if pic != null:
		var tall: float = 330.0
		var wide: float = tall * pic.get_width() / pic.get_height()
		_paint.draw_texture_rect(pic, Rect2(mid.x - wide * 0.5, mid.y - 310.0, wide, tall), false, Color(1, 1, 1, fade))
	var count: int = int(_jackpot_sum * smoothstep(0.3, 4.0, age))
	_text(Vector2(mid.x, mid.y + 90), "+ " + Kit.commas(count), 92 + int(sin(age * 9.0) * 4.0), Color(GOLD.r, GOLD.g, GOLD.b, fade), true)
	_text(Vector2(mid.x, mid.y + 136), "An absurd amount of money", 28, Color(CREAM.r, CREAM.g, CREAM.b, fade), true)


## Ink on the lens after a hit on the Undertow.
func splat() -> void:
	_ink = 3.2
	_blots.clear()
	for i in 9:
		_blots.append(Vector3(randf_range(0.08, 0.92), randf_range(0.12, 0.88), randf_range(0.07, 0.17)))


func _draw_ink(view: Vector2) -> void:
	if _ink <= 0.0:
		return
	var shade: Color = Color(0.03, 0.02, 0.07, clampf(_ink * 0.6, 0.0, 0.93))
	for b in _blots:
		var at: Vector2 = Vector2(b.x, b.y) * view
		var r: float = b.z * view.y
		_paint.draw_circle(at, r, shade)
		# Drips run down as it clears.
		_paint.draw_rect(Rect2(at.x - r * 0.18, at.y, r * 0.36, r * (1.2 + (3.2 - _ink) * 0.7)), shade)
		_paint.draw_circle(at + Vector2(r * 1.1, -r * 0.5), r * 0.3, shade)


func _draw_lock(me: Node3D, mid: Vector2) -> void:
	var friend: Node3D = main.players.get(me.lock_id)
	if friend == null:
		return
	var words: String = "F  yank %s"
	var tint: Color = CREAM
	if not main.bait_held_by(me.lock_id).is_empty():
		words = "F  save %s!"
		tint = CORAL
	elif friend.line_mode == Player.LINE_FIGHT or friend.line_mode == Player.LINE_BOSS:
		words = "F  help %s reel"
		tint = TEAL
	_paint.draw_arc(mid, 18.0, 0.0, TAU, 32, tint, 2.5, true)
	_text(mid + Vector2(0, 44), words % main.who(me.lock_id), 17 if tint == CREAM else 24, tint, true)


func _draw_fight(me: Node3D, low: Vector2) -> void:
	var tight: float = me.tension
	var shake: Vector2 = Vector2.ZERO
	if me.surging:
		shake = Vector2(randf_range(-3, 3), randf_range(-3, 3))
	_plate(Rect2(low + Vector2(-260, -60), Vector2(520, 124)))
	_text(low + Vector2(0, -26) + shake, "THRASHING, EASE OFF!" if me.surging else "Hold to reel", 26, CORAL if me.surging else CREAM, true)
	_text(low + Vector2(-240, 13), "Line", 16, SOFT)
	_bar(low + Vector2(-180, -4) + shake, Vector2(410, 22), tight, TEAL.lerp(CORAL, clampf(tight * 1.3 - 0.3, 0.0, 1.0)))
	_text(low + Vector2(-240, 47), "Catch", 16, SOFT)
	_bar(low + Vector2(-180, 34), Vector2(410, 14), me.progress, GOLD)
	if me.helpers > 0:
		_text(low + Vector2(0, -72), "%d friend%s pulling with you" % [me.helpers, "" if me.helpers == 1 else "s"], 18, TEAL, true)
