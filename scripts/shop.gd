extends Node
## The screen you see at a shopkeeper's counter: a real shelf of 3D goods on the left, and on the right
## the keeper with whatever you picked. It only shows and asks. The host takes the money.

const Kit := preload("res://scripts/kit.gd")
const Goods := preload("res://scripts/goods.gd")
const CREAM: Color = Color(1.0, 0.96, 0.87)
const GOLD: Color = Color(1.0, 0.79, 0.34)
const TEAL: Color = Color(0.32, 0.8, 0.72)
const CORAL: Color = Color(1.0, 0.45, 0.38)
const SOFT: Color = Color(0.7, 0.78, 0.86)
const GRAY: Color = Color(0.55, 0.66, 0.78)
const STEP_X: float = 1.32
const STEP_Y: float = 1.42
const PER_PAGE: int = 8  # fish at the market; stores never have more than twelve things
const HELLOS: Array = [
	["Fresh today? Let's see them.", "I pay by weight, and a bit by mood."],
	["Something here always bites.", "Don't lick that one."],
	["Dress for the weather you'll get.", "You forgot your lunch again."],
	["A good rod forgives a lot.", "Careful, that one's springy."],
	["She floats. I checked twice.", "No refunds after sinking."],
	["It suits you. Everything does.", "The otter picked you."],
	["You'd be amazed what a shovel solves.", "Two hands, eight tools."],
	["Down is easy. Up costs extra.", "Mind the pressure, love."],
	["That hull's seen better days. Let's give her some.", "I built my first boat with my teeth. Never again."],
]
const THANKS: Array[String] = ["Good choice!", "Pleasure doing business.", "Look after it.", "You won't regret it. Probably."]

var hud: CanvasLayer
var main: Node3D
var store: int = -1

var _full: Control
var _title: Label
var _wallet: Label
var _shelf_view: SubViewport
var _shelf_cam: Camera3D
var _shelf: Node3D
var _cover: Control  # holds the see-through buttons over the goods
var _show_view: SubViewport
var _show_cam: Camera3D
var _show_set: Node3D
var _keeper: Node3D
var _model: Node3D  # the picked item, up close
var _model_key: String = ""
var _speech: Label
var _name: Label
var _words: Label
var _pips: HBoxContainer
var _buy: Button
var _all: Button
var _back: Button
var _next: Button
var _pager: HBoxContainer
var _list: Array[Dictionary] = []
var _slots: Array[Dictionary] = []  # node, tag, button for each thing on the shelf
var _picked: String = ""
var _hover: int = -1
var _page: int = 0
var _seen: String = ""  # what the shelf showed last, to notice changes
var _look_t: float = 0.0
var _t: float = 0.0
var _turn: float = 0.0
var _glad: float = 0.0
var _hope: float = 0.0  # a purchase was just asked for


func build() -> void:
	var made: Array = hud._panel(1120.0)
	_full = made[0]
	var col: VBoxContainer = made[1]
	col.add_theme_constant_override("separation", 10)
	var top: HBoxContainer = hud._row(col)
	_title = hud._label(top, "", 32, CREAM)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wallet = hud._label(top, "", 24, GOLD)
	_wallet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var body: HBoxContainer = hud._row(col)
	body.add_theme_constant_override("separation", 18)
	_build_shelf(body)
	var side: VBoxContainer = VBoxContainer.new()
	side.custom_minimum_size.x = 372
	side.add_theme_constant_override("separation", 7)
	body.add_child(side)
	_build_showcase(side)
	_speech = hud._label(side, "", 15, SOFT)
	_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech.custom_minimum_size.x = 372
	_name = hud._label(side, "", 25, CREAM)
	_name.clip_text = true
	_words = hud._label(side, "", 16, SOFT)
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.custom_minimum_size = Vector2(372, 64)
	_pips = hud._row(side)
	_pips.custom_minimum_size.y = 16
	_buy = hud._button(side, "", GOLD, _press_buy)
	_all = hud._button(side, "", TEAL, func() -> void: main.ask("sell_all", store))
	_all.custom_minimum_size.y = 40
	_pager = hud._row(col)
	_back = hud._button(_pager, "<", GRAY, _flip.bind(-1))
	_next = hud._button(_pager, ">", GRAY, _flip.bind(1))
	for b: Button in [_back, _next]:
		b.custom_minimum_size = Vector2(80, 34)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	hud._label(col, "Click something to see it up close. Drag the big one to turn it. E or I leaves the counter", 14, SOFT)
	_full.visible = false


func is_open() -> bool:
	return _full != null and _full.visible


func panel() -> Control:
	return _full


func open(which: int) -> void:
	store = which
	_page = 0
	_picked = ""
	_seen = ""
	_model_key = ""
	_hover = -1
	_glad = 0.0
	_hope = 0.0
	var row: Array = Kit.store_row(which)
	_title.text = str(row[0]).capitalize()
	if _keeper != null:
		_keeper.queue_free()
	_keeper = main.world.make_keeper(which, row[3])
	_show_set.add_child(_keeper)
	_keeper.position = Vector3(-0.72, -0.62, -1.0)
	var lines: Array = HELLOS[which % HELLOS.size()]
	speak(lines[randi() % lines.size()])
	_full.visible = true
	_check()


func close() -> void:
	if not is_open():
		return
	_full.visible = false
	store = -1
	main.voice.hush()
	# Nothing here needs to exist until the next visit.
	_clear_shelf()
	if _model != null:
		_model.queue_free()
		_model = null


func say(words: String) -> void:
	_speech.text = words


## Out loud, in this keeper's own voice.
func speak(words: String) -> void:
	say(words)
	main.voice.say("Keeper %d" % store, words)


# ------------------------------------------------------------------ the two little stages

func _stage(parent: Node, size: Vector2, sky: Color) -> SubViewport:
	var frame: SubViewportContainer = SubViewportContainer.new()
	frame.stretch = true
	frame.custom_minimum_size = size
	parent.add_child(frame)
	var view: SubViewport = SubViewport.new()
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	frame.add_child(view)
	var place: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.9, 0.8)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	place.environment = env
	view.add_child(place)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	view.add_child(sun)
	sun.rotation_degrees = Vector3(-42.0, 28.0, 0.0)
	return view


func _build_shelf(parent: Node) -> void:
	_shelf_view = _stage(parent, Vector2(676, 452), Color(0.13, 0.09, 0.08))
	_shelf_cam = Camera3D.new()
	_shelf_cam.fov = 26.0
	_shelf_view.add_child(_shelf_cam)
	_shelf_cam.make_current()
	_shelf = Node3D.new()
	_shelf_view.add_child(_shelf)
	_cover = Control.new()
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shelf_view.get_parent().add_child(_cover)


func _build_showcase(parent: Node) -> void:
	_show_view = _stage(parent, Vector2(372, 206), Color(0.16, 0.2, 0.3))
	_show_view.get_parent().gui_input.connect(_on_drag)
	_show_cam = Camera3D.new()
	_show_cam.fov = 30.0
	_show_view.add_child(_show_cam)
	_show_cam.position = Vector3(0, 0.85, 3.7)
	_show_cam.look_at_from_position(Vector3(0, 0.85, 3.7), Vector3(0, 0.55, 0))
	_show_cam.make_current()
	_show_set = Node3D.new()
	_show_view.add_child(_show_set)
	Kit.add(_show_set, Kit.box(Vector3(5.0, 0.12, 1.3)), Color(0.6, 0.42, 0.28), Vector3(0, -0.06, 0.1))
	Kit.add(_show_set, Kit.box(Vector3(5.0, 1.0, 0.1)), Color(0.45, 0.31, 0.21), Vector3(0, -0.6, 0.7))
	# A turntable, which is only polite.
	Kit.add(_show_set, Kit.tube(0.5, 0.54, 0.06), Color(0.92, 0.7, 0.32), Vector3(0.55, 0.03, 0.15))
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.78, 0.5)
	lamp.light_energy = 1.6
	lamp.omni_range = 5.0
	_show_set.add_child(lamp)
	lamp.position = Vector3(0, 2.0, 1.2)


func _on_drag(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_turn += event.relative.x * 0.014


# ------------------------------------------------------------------ what's for sale

func _goods() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var row: Array = Kit.store_row(store)
	if row[4][0][0] == "sell":
		var fish: Array = main.pack.items.duplicate()
		fish.sort_custom(func(a: Array, b: Array) -> bool: return main.pack.price_of(a) > main.pack.price_of(b))
		for item: Array in fish:
			var wanted: bool = int(item[1]) == int(main.crew.wanted)
			var about: String = "Worth %d. Today's market pays %d for it." % [int(item[2]), main.pack.price_of(item)]
			if wanted:
				about = "Wanted today, so it pays double: %d coins." % main.pack.price_of(item)
			elif item[4]:
				about = "Tied on, so it won't go with the rest. You can still sell it by itself."
			out.append({"key": "f%d" % int(item[0]), "kind": "fish", "id": int(item[1]), "ask": "sell_one", "value": int(item[0]), "name": Kit.item_name(int(item[1])), "about": about, "tag": "+%d" % main.pack.price_of(item), "verb": "Sell it for %d" % main.pack.price_of(item), "can": true, "mark": "x2" if wanted else ("KEPT" if item[4] else ""), "pips": []})
		return out
	for i in row[4].size():
		var info: Dictionary = main.ware_info(row[4][i][0], row[4][i][1], main.my_player().id)
		info.key = "%s/%s" % [row[4][i][0], str(row[4][i][1])]
		info.kind = row[4][i][0]
		info.id = row[4][i][1]
		info.ask = "buy"
		info.value = store * 100 + i
		out.append(info)
	return out


## Looks for anything that changed, and redraws only as much as it has to.
func _check() -> void:
	if main.crew.is_empty() or main.my_player() == null:
		return
	var fresh: Array[Dictionary] = _goods()
	var now: String = "%d|%d|%s" % [int(main.crew.wallet), _page, str(fresh)]
	if now == _seen:
		return
	if _seen != "" and _hope > 0.0:
		_hope = 0.0
		_glad = 1.5
		speak(THANKS[randi() % THANKS.size()])
	_seen = now
	var same: bool = fresh.size() == _list.size() and not _slots.is_empty()
	for i in fresh.size():
		same = same and fresh[i].key == _list[i].key
	_list = fresh
	var pages: int = maxi(ceili(_list.size() / float(_most())), 1)
	_page = clampi(_page, 0, pages - 1)
	if _find(_picked) < 0:
		_picked = _list[mini(_page * _most(), _list.size() - 1)].key if not _list.is_empty() else ""
	if not same or _slots.size() != _on_page().size():
		_stock()
	_dress()
	_pager.visible = pages > 1
	_back.disabled = _page == 0
	_next.disabled = _page >= pages - 1


func _most() -> int:
	return PER_PAGE if store == 0 else 12


func _on_page() -> Array:
	return _list.slice(_page * _most(), (_page + 1) * _most())


func _find(key: String) -> int:
	for i in _list.size():
		if _list[i].key == key:
			return i
	return -1


func _flip(way: int) -> void:
	_page += way
	_picked = ""
	_clear_shelf()
	_seen = ""
	_check()


# ------------------------------------------------------------------ the shelf

func _clear_shelf() -> void:
	for part in _shelf.get_children():
		part.queue_free()
	for b in _cover.get_children():
		b.queue_free()
	_slots.clear()
	_hover = -1


## Puts everything on boards, in as many rows as it takes.
func _stock() -> void:
	_clear_shelf()
	var goods: Array = _on_page()
	var count: int = goods.size()
	var wide: int = 4 if count > 6 else (3 if count > 4 else maxi(mini(count, 4), 2))
	if count == 4:
		wide = 2
	var tall: int = maxi(ceili(count / float(wide)), 1)
	var row: Array = Kit.store_row(store)
	var wood: Color = Color(0.52, 0.36, 0.25)
	var width: float = wide * STEP_X + 0.5
	var height: float = tall * STEP_Y + 0.3
	for k in ceili(width / 0.42):
		Kit.add(_shelf, Kit.box(Vector3(0.41, height - 0.25, 0.08)), Color(row[3]).lerp(Color(0.3, 0.2, 0.15), 0.62).darkened(0.07 * (k % 2)), Vector3(-width * 0.5 + 0.21 + k * 0.42, (height - 0.3) * 0.5, -0.62))
	for r in tall + 1:
		Kit.add(_shelf, Kit.box(Vector3(width + 0.1, 0.09, 1.2)), wood.lightened(0.08 * (r % 2)), Vector3(0, r * STEP_Y - 0.045, -0.05))
	for side: float in [-1.0, 1.0]:
		Kit.add(_shelf, Kit.box(Vector3(0.12, height - 0.2, 1.24)), wood.darkened(0.12), Vector3((width * 0.5 + 0.05) * side, (height - 0.3) * 0.5 - 0.04, -0.05))
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.8, 0.55)
		lamp.light_energy = 1.1
		lamp.omni_range = 6.0
		_shelf.add_child(lamp)
		lamp.position = Vector3(width * 0.3 * side, height * 0.6, 1.9)
	for i in count:
		var r: int = i / wide
		var in_row: int = mini(wide, count - r * wide)
		var at: Vector3 = Vector3((i % wide - (in_row - 1) * 0.5) * STEP_X, (tall - 1 - r) * STEP_Y, 0.0)
		var stand: Node3D = Node3D.new()
		_shelf.add_child(stand)
		stand.position = at
		var glow: MeshInstance3D = Kit.add(stand, Kit.tube(0.52, 0.52, 0.02), GOLD, Vector3(0, 0.012, 0), 1.2)
		Kit.no_shadow(glow)
		var model: Node3D = _make(goods[i])
		stand.add_child(model)
		var tag: Label3D = Label3D.new()
		tag.font_size = 52
		tag.outline_size = 14
		tag.pixel_size = 0.0043
		_shelf.add_child(tag)
		tag.position = at + Vector3(0, -0.045, 0.6)
		var mark: Label3D = Label3D.new()
		mark.font_size = 40
		mark.outline_size = 12
		mark.pixel_size = 0.0042
		mark.modulate = TEAL
		_shelf.add_child(mark)
		mark.position = at + Vector3(-0.42, 1.14, 0.3)
		var b: Button = Button.new()
		b.flat = true
		var ring: StyleBoxFlat = StyleBoxFlat.new()
		ring.draw_center = false
		ring.set_border_width_all(3)
		ring.border_color = CREAM
		ring.set_corner_radius_all(12)
		b.add_theme_stylebox_override("focus", ring)
		for state: String in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		b.mouse_entered.connect(_point.bind(i))
		b.mouse_exited.connect(_point.bind(-1))
		b.focus_entered.connect(_point.bind(i))
		b.pressed.connect(_pick.bind(str(goods[i].key)))
		_cover.add_child(b)
		_slots.append({"stand": stand, "model": model, "glow": glow, "tag": tag, "mark": mark, "button": b})
	# Far enough back to see all of it.
	var lens: float = tan(deg_to_rad(_shelf_cam.fov * 0.5))
	var away: float = maxf((height + 0.35) * 0.5 / lens, (width + 0.5) * 0.5 / (lens * 1.49)) + 0.6
	var middle: Vector3 = Vector3(0, (height - 0.3) * 0.5 - 0.03, 0)
	_shelf_cam.look_at_from_position(middle + Vector3(0, away * 0.07, away), middle)


func _make(entry: Dictionary) -> Node3D:
	if entry.kind != "fish":
		return Goods.make(entry.kind, entry.id, main.world)
	var plate: Node3D = Node3D.new()
	Kit.add(plate, Kit.lathe([Vector2(0.3, 0.0), Vector2(0.46, 0.06), Vector2(0.44, 0.07), Vector2(0.02, 0.03)]), Color(0.8, 0.93, 1.0), Vector3.ZERO)
	var fish: Node3D = Kit.hand_model(int(entry.id))
	plate.add_child(fish)
	if int(entry.id) < Kit.FISH.size():
		# Big ones get a smaller portrait, so nothing pokes the next plate.
		fish.scale = Vector3.ONE * minf(1.0, 1.0 / float(Kit.FISH[int(entry.id)][5]))
	fish.position.y = 0.42
	fish.rotation.y = PI * 0.5
	return plate


## Prices, marks and the details on the right.
func _dress() -> void:
	_wallet.text = "%s coins" % Kit.commas(int(main.crew.wallet))
	var goods: Array = _on_page()
	for i in mini(goods.size(), _slots.size()):
		var entry: Dictionary = goods[i]
		var slot: Dictionary = _slots[i]
		slot.tag.text = entry.tag
		slot.tag.modulate = GOLD if entry.can else (SOFT if entry.mark != "" else CORAL)
		slot.mark.text = entry.mark
		slot.glow.visible = entry.key == _picked
		slot.button.tooltip_text = entry.name
	var market: bool = store == 0
	_all.visible = market
	if market:
		var sum: int = main.pack.sale_value()
		_all.text = "Sell everything for %d" % sum if sum > 0 else "Nothing loose to sell"
		_all.disabled = sum <= 0
	var at: int = _find(_picked)
	for pip in _pips.get_children():
		pip.queue_free()
	if at < 0:
		_name.text = "Your bag is empty"
		_words.text = "Wanted today: %s, pays double. Everything else pays %d%%." % [Kit.FISH[int(main.crew.wanted)][0], int(round(float(main.crew.rate) * 100.0))]
		_buy.visible = false
		_show("", {})
		return
	var it: Dictionary = _list[at]
	_name.text = it.name
	_words.text = it.about
	_buy.visible = true
	_buy.text = it.verb
	_buy.disabled = not it.can
	if it.pips.size() == 2:
		for i in int(it.pips[1]):
			var pip: Panel = Panel.new()
			pip.custom_minimum_size = Vector2(46, 10)
			var sb: StyleBoxFlat = StyleBoxFlat.new()
			sb.bg_color = TEAL if i < int(it.pips[0]) else Color(0.2, 0.28, 0.4)
			sb.set_corner_radius_all(5)
			pip.add_theme_stylebox_override("panel", sb)
			_pips.add_child(pip)
	_show(it.key, it)


func _show(key: String, entry: Dictionary) -> void:
	if key == _model_key and _model != null:
		return
	_model_key = key
	if _model != null:
		_model.queue_free()
		_model = null
	if key == "":
		return
	_model = _make(entry)
	_show_set.add_child(_model)
	_model.position = Vector3(0.55, 0.06, 0.15)
	_model.scale = Vector3.ONE * 0.05
	_turn = 0.4


func _point(slot: int) -> void:
	if slot >= 0 and slot != _hover:
		main.sfx.play("tick", 1.3)
	_hover = slot


func _pick(key: String) -> void:
	_picked = key
	main.sfx.play("tick", 0.9)
	_dress()


func _press_buy() -> void:
	var at: int = _find(_picked)
	if at < 0:
		return
	_hope = 1.5
	main.ask(_list[at].ask, int(_list[at].value))


# ------------------------------------------------------------------ keeping it alive

func _process(delta: float) -> void:
	if not is_open():
		return
	_t += delta
	_hope = maxf(_hope - delta, 0.0)
	_glad = maxf(_glad - delta, 0.0)
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = 0.12
		_check()
	var goods: Array = _on_page()
	for i in _slots.size():
		var slot: Dictionary = _slots[i]
		var model: Node3D = slot.model
		var up: bool = i == _hover
		var chosen: bool = i < goods.size() and goods[i].key == _picked
		var ease_in: float = clampf(delta * 10.0, 0.0, 1.0)
		# Whatever you point at steps forward and turns to show itself.
		model.position = model.position.lerp(Vector3(0, 0.1 if up else 0.02, 0.32 if up else 0.0), ease_in)
		model.scale = model.scale.lerp(Vector3.ONE * (1.14 if up else (1.05 if chosen else 1.0)), ease_in)
		if up:
			model.rotation.y += delta * 2.6
		else:
			model.rotation.y = lerp_angle(model.rotation.y, sin(_t * 0.7 + i * 0.9) * 0.22, clampf(delta * 4.0, 0.0, 1.0))
		# The buttons lie exactly over what they belong to.
		var base: Vector3 = slot.stand.position
		var a: Vector2 = _shelf_cam.unproject_position(base + Vector3(-0.6, 1.24, 0.3))
		var b: Vector2 = _shelf_cam.unproject_position(base + Vector3(0.6, -0.16, 0.5))
		slot.button.position = a
		slot.button.size = b - a
	if _model != null:
		_turn += delta * 0.7
		_model.rotation.y = _turn
		_model.scale = _model.scale.lerp(Vector3.ONE * 1.12, clampf(delta * 9.0, 0.0, 1.0))
	if _keeper != null:
		var cheer: float = clampf(_glad * 2.0, 0.0, 1.0)
		var paws: Array[Node3D] = _keeper.get_meta("paws")
		_keeper.position.y = -0.62 + absf(sin(_t * 1.8)) * 0.03 + absf(sin(_t * 9.0)) * 0.16 * cheer
		_keeper.rotation.y = 0.25 + sin(_t * 0.8) * 0.12 + sin(_t * 13.0) * 0.3 * cheer
		paws[0].rotation.x = lerpf(paws[0].rotation.x, -2.3 * cheer, clampf(delta * 9.0, 0.0, 1.0))
		paws[1].rotation.x = lerpf(paws[1].rotation.x, -2.3 * cheer, clampf(delta * 9.0, 0.0, 1.0))
