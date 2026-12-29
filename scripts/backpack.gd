extends Node
## The backpack screen. It only shows things and asks. The host decides.

const Kit := preload("res://scripts/kit.gd")
const CREAM: Color = Color(1.0, 0.96, 0.87)
const GOLD: Color = Color(1.0, 0.79, 0.34)
const TEAL: Color = Color(0.32, 0.8, 0.72)
const CORAL: Color = Color(1.0, 0.45, 0.38)
const SOFT: Color = Color(0.7, 0.78, 0.86)
const GRAY: Color = Color(0.55, 0.66, 0.78)
const TABS: Array[String] = ["Fish", "Gear", "Supplies"]
const SORTS: Array[String] = ["newest", "worth", "kind"]

var hud: CanvasLayer
var main: Node3D

var _full: Control
var _info: Label
var _grid: GridContainer
var _side: VBoxContainer
var _tab_buttons: Array[Button] = []
var _sorter: Button
var _tab: int = 0
var _sort: int = 0
var _picked: String = ""  # which slot is open on the right
var _due: bool = false


func build() -> void:
	var made: Array = hud._panel(1060.0)
	_full = made[0]
	var col: VBoxContainer = made[1]
	var top: HBoxContainer = hud._row(col)
	hud._label(top, "Backpack", 34, CREAM).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info = hud._label(top, "", 17, SOFT)
	_info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tabs: HBoxContainer = hud._row(col)
	for i in TABS.size():
		_tab_buttons.append(hud._button(tabs, TABS[i], GRAY, _open_tab.bind(i)))
	_sorter = hud._button(tabs, "", Color(0.4, 0.5, 0.62), func() -> void:
		_sort = (_sort + 1) % SORTS.size()
		refresh()
	)
	for b in _tab_buttons:
		b.custom_minimum_size.y = 38
	_sorter.custom_minimum_size.y = 38
	var body: HBoxContainer = hud._row(col)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(696, 402)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	body.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 6
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_grid)
	_side = VBoxContainer.new()
	_side.custom_minimum_size = Vector2(290, 402)
	_side.add_theme_constant_override("separation", 8)
	body.add_child(_side)
	hud._label(col, "I or Tab closes      5 chowder   6 grilled fish   7 first aid, any time", 15, SOFT)
	_full.visible = false
	main.pack.changed.connect(func() -> void: _due = true)


func is_open() -> bool:
	return _full.visible


func panel() -> Control:
	return _full


func open() -> void:
	_full.visible = true
	refresh()


func close() -> void:
	_full.visible = false


func _process(_delta: float) -> void:
	# Several changes in one frame only redraw once.
	if _due and _full != null and _full.visible:
		refresh()
	_due = false


func _open_tab(which: int) -> void:
	_tab = which
	_picked = ""
	refresh()


# ------------------------------------------------------------------ what's in it

## One slot: key, picture, name, words, corner number, mark, and buttons as [text, ask, value, allowed, colour].
func _entries() -> Array[Dictionary]:
	match _tab:
		0:
			return _fish()
		1:
			return _gear()
	return _supplies()


func _fish() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var me: Node3D = main.my_player()
	var at: Vector3 = me.global_position
	var warm: bool = main.playing() and main.cozy(at) and (main.near_fire(at) or main.world.near_brazier(at))
	var ware: int = main.near_ware(at)
	var market: bool = ware >= 0 and main.world.wares[ware].kind == "sell"
	var friend: int = main.pack.near_friend(me.id)
	var list: Array = main.pack.items.duplicate()
	match _sort:
		0:
			list.reverse()
		1:
			list.sort_custom(func(a: Array, b: Array) -> bool: return int(a[2]) > int(b[2]))
		2:
			list.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) < int(b[1]) if int(a[1]) != int(b[1]) else int(a[2]) > int(b[2]))
	for item: Array in list:
		var kind: int = item[1]
		var food: bool = kind <= Kit.CRAB
		var words: String = "Worth %d" % int(item[2])
		if kind < Kit.CRAB:
			words += "      %.1f kg" % float(item[3])
		words += "\nThe market pays %d today" % main.pack.price_of(item)
		if kind == int(main.crew.wanted):
			words += "\nWanted! Pays double"
		if kind == Kit.FUSEFISH:
			words += "\nDon't keep this one long"
		if item[4]:
			words += "\nTied on. Nothing can take it"
		var acts: Array = [
			["Take it out to throw", "hold", item[0], main.playing() and not item[4], GOLD],
			["Untie it" if item[4] else "Tie it on (keep)", "keep", item[0], true, GOLD],
			["Sell it" if market else "Sell it (at the Fish Market)", "sell_one", item[0], market, TEAL],
		]
		if food:
			acts.append(["Cook and eat" if warm else "Cook and eat (by a fire)", "cook_one", item[0], warm, CORAL])
			acts.append(["Grill and pack" if warm else "Grill and pack (by a fire)", "grill", item[0], warm, CORAL])
		if friend != 0:
			acts.append(["Give to %s" % main.who(friend), "give", item[0], true, GRAY])
		acts.append(["Let it go", "toss", item[0], true, GRAY])
		out.append({"key": "f%d" % int(item[0]), "pic": Kit.item_art(kind), "name": Kit.item_name(kind), "words": words, "count": str(int(item[2])), "mark": "KEPT" if item[4] else ("x2" if kind == int(main.crew.wanted) else ""), "acts": acts})
	return out


func _gear() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var row: Array = main.stats_of(main.my_player().id)
	if row.size() < 14:
		return out
	var kinds: Array = [["rod", Kit.RODS, main.crew.rods, 7], ["lure", Kit.LURES, main.crew.lures, 8], ["hat", Kit.HATS, main.crew.hats, 10], ["pet", Kit.PETS, main.crew.pets, 11], ["tool", Kit.TOOLS, main.crew.tools, 13]]
	for group: Array in kinds:
		var kind: String = group[0]
		for id: int in group[2]:
			if id == 0 and kind == "pet":
				continue
			var on: bool = int(row[group[3]]) == id
			var verb: String = {"rod": "Use this rod", "lure": "Use this lure", "hat": "Wear it", "pet": "Bring it along", "tool": "Carry it"}[kind]
			var acts: Array = [[verb if not on else "In use", "wear_" + kind, id, not on, GOLD]]
			if kind == "pet" and on:
				acts = [["Leave it at home", "wear_pet", 0, true, GRAY]]
			if kind == "tool" and on:
				acts = [["Put it away", "wear_tool", 0, true, GRAY]]
			var pic: String = "%s_%d" % [kind, id]
			if id == 0:
				pic = {"rod": "up_rod", "lure": "up_lure", "hat": "up_coat"}[kind]
			out.append({"key": "%s%d" % [kind, id], "pic": pic, "name": group[1][id][0], "words": str(group[1][id][1]) if kind != "tool" else "%s\n%s. Z or the mouse wheel swaps tools" % [group[1][id][1], group[1][id][3]], "count": "", "mark": "ON" if on else "", "acts": acts})
	for key: String in Kit.UPGRADES:
		var have: int = main.level(key)
		if have < 1:
			continue
		var up: Array = Kit.UPGRADES[key]
		out.append({"key": "up_" + key, "pic": "up_" + key, "name": up[0], "words": "%s\nLevel %d of %d. Always on" % [up[1], have, int(up[3])], "count": "%d/%d" % [have, int(up[3])], "mark": "", "acts": []})
	return out


func _supplies() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var me: Node3D = main.my_player()
	var row: Array = main.stats_of(me.id)
	var about: Array = [
		["chowder", "Hot Chowder", "Fills you up and warms you through.\nThe Outfitter sells it"],
		["grilled", "Grilled Fish", "A good meal, wherever you are.\nGrill any fish by a fire to make one"],
		["kit", "First Aid Kit", "Gives back half your health.\nThe Outfitter sells it"],
	]
	for i in about.size():
		var have: int = main.pack.held(about[i][0])
		if have > 0:
			out.append({"key": about[i][0], "pic": about[i][0], "name": about[i][1], "words": "%s\nPress %d to use one any time" % [about[i][2], i + 5], "count": "x%d" % have, "mark": "", "acts": [["Use one", "supply", i, true, TEAL]]})
	var pots: int = int(row[12]) if row.size() > 12 else 0
	if pots > 0:
		out.append({"key": "pots", "pic": "pot", "name": "Crab Pot", "words": "Drop it near water and come back for the crabs", "count": "x%d" % pots, "mark": "", "acts": [["Drop one here", "supply", 3, main.phase == "day", TEAL]]})
	var wood: int = int(main.vital(me.id, 4))
	if wood > 0:
		var by_fire: bool = main.playing() and main.near_fire(me.global_position)
		out.append({"key": "wood", "pic": "warm", "name": "Driftwood", "words": "Keeps the campfire going", "count": "x%d" % wood, "mark": "", "acts": [["Feed the fire" if by_fire else "Feed the fire (stand by it)", "supply", 4, by_fire, TEAL]]})
	var lure: int = int(main.crew.call)
	if lure > 0:
		out.append({"key": "call", "pic": "call_%d" % lure, "name": Kit.CALLS[lure - 1][0], "words": "%s\nShared by the crew" % Kit.CALLS[lure - 1][1], "count": "", "mark": "BOSS", "acts": [["Throw it", "supply", 5, main.free_play() and main.phase == "day", CORAL]]})
	return out


# ------------------------------------------------------------------ drawing it

func _empty_out(box: Node) -> void:
	for old in box.get_children():
		box.remove_child(old)
		old.queue_free()


func refresh() -> void:
	_due = false
	if main.crew.is_empty() or main.my_player() == null:
		return
	var list: Array[Dictionary] = _entries()
	var open_one: Dictionary = {}
	for entry in list:
		if entry.key == _picked:
			open_one = entry
	if open_one.is_empty() and not list.is_empty():
		open_one = list[0]
		_picked = open_one.key
	var used: int = main.pack.items.size()
	_info.text = "%d of %d slots      worth %d      %s coins" % [used, main.pack.room(), int(main.stats_of(main.my_player().id)[3]), Kit.commas(int(main.crew.wallet))]
	for i in _tab_buttons.size():
		_tab_buttons[i].text = "%s (%d)" % [TABS[i], used] if i == 0 else TABS[i]
		_tab_buttons[i].modulate = Color.WHITE if i == _tab else Color(0.62, 0.66, 0.74)
	_sorter.visible = _tab == 0
	_sorter.text = "Sort: %s" % SORTS[_sort]
	_empty_out(_grid)
	for entry in list:
		_slot(entry, entry.key == _picked)
	if _tab == 0:
		# Empty slots show how much more would fit.
		for i in maxi(main.pack.room() - list.size(), 0):
			_blank()
	elif list.is_empty():
		hud._label(_grid, "Nothing here yet", 18, SOFT)
	_show_side(open_one)


func _box(color: Color, border: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(12)
	sb.set_border_width_all(3)
	sb.border_color = border
	return sb


func _blank() -> void:
	var hole: Panel = Panel.new()
	hole.custom_minimum_size = Vector2(108, 94)
	hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hole.add_theme_stylebox_override("panel", _box(Color(0.06, 0.1, 0.17, 0.55), Color(0.2, 0.28, 0.4, 0.6)))
	_grid.add_child(hole)


func _slot(entry: Dictionary, chosen: bool) -> void:
	var b: Button = Button.new()
	b.custom_minimum_size = Vector2(108, 94)
	b.tooltip_text = entry.name
	var edge: Color = GOLD if chosen else Color(0.26, 0.36, 0.5)
	b.add_theme_stylebox_override("normal", _box(Color(0.13, 0.2, 0.32), edge))
	b.add_theme_stylebox_override("hover", _box(Color(0.19, 0.29, 0.44), GOLD))
	b.add_theme_stylebox_override("pressed", _box(Color(0.1, 0.15, 0.25), GOLD))
	b.add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0), CREAM))
	b.pressed.connect(func() -> void:
		_picked = entry.key
		# The slot that was pressed is about to be replaced.
		refresh.call_deferred()
	)
	_grid.add_child(b)
	var pic: TextureRect = hud._picture(b, entry.pic, Vector2.ZERO, false)
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.offset_left = 10
	pic.offset_right = -10
	pic.offset_top = 8
	pic.offset_bottom = -20
	var count: Label = hud._label(b, entry.count, 14, GOLD if _tab == 0 else CREAM)
	count.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	count.offset_top = -23
	count.offset_right = -9
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if entry.mark != "":
		var mark: Label = hud._label(b, entry.mark, 12, TEAL)
		mark.position = Vector2(8, 5)
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if chosen and main.using_pad:
		b.grab_focus.call_deferred()


func _show_side(entry: Dictionary) -> void:
	_empty_out(_side)
	if entry.is_empty():
		hud._label(_side, "Go catch something" if _tab == 0 else "", 18, SOFT)
		return
	hud._picture(_side, entry.pic, Vector2(290, 104), false)
	hud._label(_side, entry.name, 22, CREAM)
	var words: Label = hud._label(_side, entry.words, 15, SOFT)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size.x = 290
	for act: Array in entry.acts:
		var b: Button = hud._button(_side, act[0], act[4], main.ask.bind(act[1], act[2]) if act[1] != "hold" else main.take_fish.bind(act[2]))
		b.custom_minimum_size.y = 34
		b.add_theme_font_size_override("font_size", 15)
		b.disabled = not act[3]
