extends Node
## The "Your look" screen: a live model on the left and everything you can change on the right.

const Kit := preload("res://scripts/kit.gd")
const Looks := preload("res://scripts/looks.gd")
const Player := preload("res://scripts/player.gd")
const CREAM: Color = Color(1.0, 0.96, 0.87)
const GOLD: Color = Color(1.0, 0.79, 0.34)
const TEAL: Color = Color(0.32, 0.8, 0.72)
const SOFT: Color = Color(0.7, 0.78, 0.86)
const GRAY: Color = Color(0.55, 0.66, 0.78)

var hud: CanvasLayer
var main: Node3D

var _full: Control
var _look: Array = []
var _model: CharacterBody3D
var _cam: Camera3D
var _stage: SubViewport
var _turn: float = 0.0
var _spin: float = 0.0  # a happy little turn after each change
var _close: float = 0.0  # 0 shows all of you, 1 just the face
var _face: bool = false
var _t: float = 0.0
var _swatches: Dictionary = {}  # field -> its colour buttons
var _names: Dictionary = {}  # field -> the label between its arrows
var _crew_color: Color = Color(1.0, 0.76, 0.2)


func build() -> void:
	var made: Array = hud._panel(1060.0)
	_full = made[0]
	var col: VBoxContainer = made[1]
	col.add_theme_constant_override("separation", 10)
	hud._label(col, "Your look", 32, CREAM)
	var body: HBoxContainer = hud._row(col)
	body.add_theme_constant_override("separation", 22)
	_build_stage(body)
	var side: VBoxContainer = VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 5)
	body.add_child(side)
	for field in Looks.FIELDS.size():
		_build_row(side, field)
	var foot: HBoxContainer = hud._row(col)
	hud._button(foot, "Surprise me", GRAY, func() -> void: _wear(Looks.surprise_me()))
	hud._button(foot, "Start over", GRAY, func() -> void: _wear(Looks.plain()))
	hud._button(foot, "Done", GOLD, close)
	_full.visible = false


func panel() -> Control:
	return _full


func open() -> void:
	_look = Looks.clean(main.prefs.look)
	_turn = 0.35
	_close = 0.0
	_face = false
	# In a run the crew has already given you a colour.
	var row: Array = main.stats_of(multiplayer.get_unique_id()) if main.phase != "menu" else []
	_crew_color = main.color_at(int(row[1])) if row.size() > 1 else main.color_at(0)
	_full.visible = true
	_refresh()


## Keeps whatever is on screen, and shows the crew.
func close() -> void:
	if not _full.visible:
		return
	_full.visible = false
	main.set_look(_look)


## The same, for when something else takes over the screen.
func put_away() -> void:
	if _full != null:
		close()


# ------------------------------------------------------------------ the model

func _build_stage(parent: Node) -> void:
	var frame: SubViewportContainer = SubViewportContainer.new()
	frame.stretch = true
	frame.custom_minimum_size = Vector2(350, 480)
	frame.tooltip_text = "Drag to turn around"
	frame.gui_input.connect(_on_drag)
	parent.add_child(frame)
	_stage = SubViewport.new()
	_stage.own_world_3d = true
	_stage.msaa_3d = Viewport.MSAA_4X
	_stage.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	frame.add_child(_stage)
	var place: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.15, 0.27, 0.38)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.85, 1.0)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	place.environment = env
	_stage.add_child(place)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.94, 0.84)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	_stage.add_child(sun)
	sun.rotation_degrees = Vector3(-38.0, 150.0, 0.0)
	var rim: DirectionalLight3D = DirectionalLight3D.new()
	rim.light_color = Color(0.45, 0.85, 0.9)
	rim.light_energy = 0.6
	_stage.add_child(rim)
	rim.rotation_degrees = Vector3(-20.0, -40.0, 0.0)
	# A bit of dock to stand on.
	for i in 5:
		Kit.add(_stage_root(), Kit.box(Vector3(2.4, 0.1, 0.42)), Color(0.5, 0.36, 0.24).lightened(0.05 * (i % 2)), Vector3(0, -0.05, -0.9 + i * 0.45))
	_cam = Camera3D.new()
	_cam.fov = 32.0
	_stage.add_child(_cam)
	_cam.make_current()


func _stage_root() -> Node3D:
	var root: Node3D = _stage.get_node_or_null("Set")
	if root == null:
		root = Node3D.new()
		root.name = "Set"
		_stage.add_child(root)
	return root


## Built the first time it's needed, since the intro comes before the menu.
func _stand_in() -> void:
	if _model != null:
		return
	_model = Player.new()
	_stage.add_child(_model)
	_model.setup(main, -9, "", _crew_color, false)
	_model.stand_still()


func _on_drag(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_turn += event.relative.x * 0.012


func _process(delta: float) -> void:
	if _full == null or not _full.visible or _model == null:
		return
	_t += delta
	if main.using_pad:
		_turn += Input.get_joy_axis(0, JOY_AXIS_RIGHT_X) * delta * 3.0 if absf(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)) > 0.2 else 0.0
	_spin = maxf(_spin - delta * 2.0, 0.0)
	_close = lerpf(_close, 1.0 if _face else 0.0, clampf(delta * 5.0, 0.0, 1.0))
	_model.rotation.y = _turn
	_model.pose_for_mirror(_t, _spin)
	var target: Vector3 = Vector3(0, 0.98, 0).lerp(Vector3(0, 1.5 * _model.frame_height(), 0), _close)
	_cam.position = target + Vector3(0, 0.12, -lerpf(4.3, 2.5, _close))
	_cam.look_at(target)


# ------------------------------------------------------------------ the choices

func _build_row(parent: Node, field: int) -> void:
	var info: Array = Looks.FIELDS[field]
	var row: HBoxContainer = hud._row(parent)
	row.add_theme_constant_override("separation", 7)
	var title: Label = hud._label(row, info[0], 16, SOFT)
	title.custom_minimum_size.x = 112
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if info[1][0] is Color:
		_swatches[field] = []
		for i in info[1].size():
			_swatches[field].append(_swatch(row, field, i))
		return
	var back: Button = hud._button(row, "<", GRAY, _step.bind(field, -1))
	var words: Label = hud._label(row, "", 17, CREAM)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_names[field] = words
	var next: Button = hud._button(row, ">", GRAY, _step.bind(field, 1))
	for b: Button in [back, next]:
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.custom_minimum_size = Vector2(56, 34)
		b.tooltip_text = info[0]


func _swatch(parent: Node, field: int, choice: int) -> Button:
	var b: Button = Button.new()
	b.custom_minimum_size = Vector2(38, 34)
	b.pressed.connect(_pick.bind(field, choice))
	b.mouse_entered.connect(hud._nudge.bind(b, 1.12))
	b.mouse_exited.connect(hud._nudge.bind(b, 1.0))
	if field == Looks.COLOR and choice == 0:
		b.tooltip_text = "Crew colour: a different one for each player"
	parent.add_child(b)
	return b


func _paint_swatch(b: Button, color: Color, chosen: bool) -> void:
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = color
		sb.set_corner_radius_all(9)
		sb.set_border_width_all(4 if chosen or state == "focus" else 2)
		sb.border_color = GOLD if chosen else (CREAM if state == "focus" or state == "hover" else Color(0.05, 0.09, 0.16))
		if state == "focus":
			sb.draw_center = false
		b.add_theme_stylebox_override(state, sb)


func _step(field: int, way: int) -> void:
	_pick(field, posmod(int(_look[field]) + way, Looks.FIELDS[field][1].size()))


func _pick(field: int, choice: int) -> void:
	_look[field] = choice
	_face = bool(Looks.FIELDS[field][2])
	# Turned round to where the change can be seen, unless you're already looking.
	if _face and absf(wrapf(_turn, -PI, PI)) > 1.2:
		_turn = 0.35
	_changed()


func _wear(look: Array) -> void:
	_look = look
	_face = false
	_spin = 1.0
	_changed()


func _changed() -> void:
	main.sfx.play("tick", 1.0)
	_refresh()


func _refresh() -> void:
	_stand_in()
	_model.dress(_look, _crew_color)
	for field: int in _swatches:
		var shades: Array = Looks.FIELDS[field][1]
		for i in shades.size():
			_paint_swatch(_swatches[field][i], _crew_color if field == Looks.COLOR and i == 0 else shades[i], int(_look[field]) == i)
			if field == Looks.COLOR and i == 0:
				_swatches[field][i].text = "?"
	for field: int in _names:
		_names[field].text = Looks.FIELDS[field][1][int(_look[field])]
