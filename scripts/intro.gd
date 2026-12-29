extends Node3D
## Plays once when the game starts: a quiet dock, a bite, no more fisherman, and the studio's name.
## Everything runs off one clock, so to change the timing change the numbers in CUTS.

const Kit := preload("res://scripts/kit.gd")
const Player := preload("res://scripts/player.gd")

## When each part starts, in seconds
const CUTS: Dictionary = {"bobber": 3.6, "gone": 4.5, "drag": 5.1, "air": 6.5, "water": 7.15, "above": 7.9, "logo": 9.5, "leave": 13.6, "end": 14.4}
const COAT: Color = Color(1.0, 0.76, 0.2)
const INK: Color = Color(0.02, 0.05, 0.1)
const CREAM: Color = Color(1.0, 0.96, 0.87)
const TEAL: Color = Color(0.32, 0.84, 0.78)
const NAME: String = "OCTAGON"
const DOCK_Y: float = 0.65

signal finished

var main: Node3D

var _t: float = 0.0
var _out: float = -1.0  # counts up once somebody skips
var _cam: Camera3D
var _man: Node3D
var _bobber: Node3D
var _line: MeshInstance3D
var _hat: Node3D
var _paint: Control
var _font: SystemFont
var _done: Dictionary = {}  # sounds and splashes that have already happened


func _ready() -> void:
	_cam = Camera3D.new()
	_cam.far = 420.0
	add_child(_cam)
	_cam.make_current()
	_man = Player.new()
	add_child(_man)
	_man.setup(main, -8, "", COAT, false)
	# A stand-in: this script moves the arms and legs itself.
	_man.set_physics_process(false)
	_man._name_tag.visible = false
	_man.collision_layer = 0
	_bobber = Node3D.new()
	add_child(_bobber)
	Kit.add(_bobber, Kit.lathe([Vector2(0.01, -0.16), Vector2(0.12, -0.08), Vector2(0.15, 0.0)], 16), Color(0.98, 0.96, 0.9), Vector3.ZERO)
	Kit.add(_bobber, Kit.lathe([Vector2(0.15, 0.0), Vector2(0.12, 0.09), Vector2(0.03, 0.15), Vector2(0.02, 0.32), Vector2(0.001, 0.32)], 16), Color(1.0, 0.25, 0.18), Vector3.ZERO, 0.5)
	_line = Kit.add(self, Kit.tube(0.008, 0.008, 1.0), Color(0.95, 0.97, 1.0), Vector3.ZERO, 0.6)
	Kit.no_shadow(_line)
	_hat = Kit.make_hat(0, COAT)
	add_child(_hat)
	_hat.visible = false
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_paint = Control.new()
	_paint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_paint.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(_paint)
	_paint.draw.connect(_on_draw)
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["Avenir Next", "Century Gothic", "Trebuchet MS", "Ubuntu", "Verdana", "sans-serif"])
	_font.font_weight = 800
	main.hud.visible = false
	main.world.set_look(4)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), true)
	_move(0.0)


## Any key, click or button goes straight to the menu.
func _input(event: InputEvent) -> void:
	var press: bool = (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed) or (event is InputEventJoypadButton and event.pressed)
	if not press:
		return
	get_viewport().set_input_as_handled()
	if _t > 0.4 and _out < 0.0:
		_out = 0.0


func _process(delta: float) -> void:
	# A slow first frame shouldn't eat the opening.
	delta = minf(delta, 0.05)
	_t += delta
	if _out >= 0.0:
		_out += delta
	_move(delta)
	_paint.queue_redraw()
	if _t >= float(CUTS.end) or _out > 0.35:
		_finish()


func _finish() -> void:
	set_process(false)
	# Back to whatever the settings say, which might still be silence.
	main.sfx.set_volume("Music", main.prefs.music)
	main.world.set_look(0)
	main.hud.visible = true
	finished.emit()
	queue_free()


## True the first time the clock passes a moment.
func _at(key: String, when: float) -> bool:
	if _t < when or _done.has(key):
		return false
	_done[key] = true
	return _out < 0.0


func _ease(from: float, to: float) -> float:
	return smoothstep(from, to, _t)


# ------------------------------------------------------------------ the scene

func _move(_delta: float) -> void:
	var float_at: Vector3 = Vector3(0.6, 0.05 + sin(_t * 2.0) * 0.04, 31.0)
	if _t > 2.2 and _t < float(CUTS.gone):
		# Something is having a look at it.
		var nibble: float = maxf(sin(_t * 5.0), 0.0) * (0.06 if _t < float(CUTS.bobber) else 0.16)
		float_at.y -= nibble
		if _at("nibble1", 2.5) or _at("nibble2", 3.75):
			main.sfx.play("plop", 1.5)
			main.world.ripple(float_at, 1.2)
	if _t >= float(CUTS.gone):
		float_at.y = lerpf(0.05, -5.0, _ease(CUTS.gone, float(CUTS.gone) + 0.5))
		float_at.z = 31.0 + _ease(CUTS.drag, CUTS.water) * 6.0
	if _at("gone", CUTS.gone):
		main.sfx.play("hooked", 0.8)
		main.world.splash(Vector3(0.6, 0, 31.0), 1.4)
	_bobber.position = float_at
	_pose_man()
	_string()
	_point_camera()
	if _t > float(CUTS.water):
		var age: float = _t - float(CUTS.water)
		_hat.visible = age > 0.45
		_hat.position = Vector3(0.45, 0.02 + sin(_t * 2.1) * 0.05 + 0.5 * maxf(0.75 - age, 0.0), 30.4)
		_hat.rotation = Vector3(sin(_t * 1.6) * 0.14, age * 0.5, cos(_t * 1.3) * 0.12)
		for i in 5:
			if _at("ring%d" % i, float(CUTS.water) + 0.55 + i * 0.42):
				main.world.ripple(Vector3(0.45, 0, 30.4), 3.4 + i * 0.7)
				if i > 0:
					main.sfx.play("plop", 0.9 + 0.12 * i)


func _pose_man() -> void:
	var where: Vector3 = Vector3(0.2, DOCK_Y, 23.4)
	var lean: float = sin(_t * 1.4) * 0.02
	var left: float = 0.9
	var right: float = 1.1
	var legs: Vector2 = Vector2.ZERO
	var rod: float = -0.75 + sin(_t * 1.6) * 0.02
	var head: Vector2 = Vector2(sin(_t * 0.8) * 0.06, sin(_t * 0.55) * 0.3)
	if _t > 2.4 and _t < float(CUTS.gone):
		# Is that...?
		lean = -0.14 * _ease(2.4, 3.0)
		head = Vector2(-0.12, 0.0)
	if _t >= float(CUTS.gone):
		var pull: float = _ease(CUTS.gone, CUTS.drag)
		rod = lerpf(-0.75, -1.5, pull) + sin(_t * 45.0) * 0.05
		left = 1.35
		right = 1.4
		lean = 0.32 * pull
		head = Vector2(0.15, 0.0)
	if _t >= float(CUTS.drag):
		# Heels dug in, and it makes no difference at all.
		var k: float = clampf((_t - float(CUTS.drag)) / (float(CUTS.air) - float(CUTS.drag)), 0.0, 1.0)
		where.z = 23.4 + k * k * 1.7
		lean = 0.45 + sin(_t * 31.0) * 0.05
		legs = Vector2(0.7 + sin(_t * 26.0) * 0.12, 0.45 - sin(_t * 26.0) * 0.12)
		head = Vector2(0.1, sin(_t * 24.0) * 0.35)
		for i in 4:
			if _at("skid%d" % i, float(CUTS.drag) + i * 0.33):
				main.sfx.play("snap", 0.5 + 0.1 * i)
				main.world.dust(where + Vector3(0, 0, 0.3), 12)
	if _t >= float(CUTS.air):
		# Off the end, flat out, still holding the rod.
		var k: float = clampf((_t - float(CUTS.air)) / (float(CUTS.water) - float(CUTS.air)), 0.0, 1.0)
		where = Vector3(0.2 + k * 0.25, DOCK_Y + sin(k * PI) * 0.7 - k * k * 1.9, 25.1 + k * 5.3)
		lean = lerpf(0.3, -1.45, smoothstep(0.0, 0.45, k))
		left = PI - 0.3
		right = PI - 0.4
		legs = Vector2(sin(_t * 28.0), -sin(_t * 28.0)) * 0.8
		rod = -1.9
	if _at("yank", CUTS.air):
		main.sfx.play("grab", 0.9)
	if _at("in", CUTS.water):
		main.sfx.play("splash", 0.7)
		main.sfx.play("boom", 0.8)
		main.world.splash(Vector3(0.45, 0, 30.4), 4.5)
		main.world.splash(Vector3(0.9, 0, 31.2), 2.0)
	_man.visible = _t < float(CUTS.water)
	_man.position = where
	_man.rotation.y = PI
	_man._body.rotation.x = lean
	_man._body.position.y = 0.0
	_man._arm_l.rotation = Vector3(left, 0, 0.12)
	_man._arm_r.rotation = Vector3(right, 0, 0)
	_man._leg_l.rotation.x = legs.x
	_man._leg_r.rotation.x = legs.y
	_man._rod.rotation.x = rod
	_man._head.rotation = Vector3(head.x, head.y, 0)
	for eye: Node3D in _man._eyes:
		eye.scale.y = 1.0 if _t < float(CUTS.gone) else 1.6


func _string() -> void:
	_line.visible = _t < float(CUTS.water)
	var from: Vector3 = _man._tip.global_position
	var span: Vector3 = _bobber.position - from
	_line.position = (from + _bobber.position) * 0.5
	if absf(span.normalized().y) < 0.99:
		_line.quaternion = Quaternion(Vector3.UP, span.normalized())
	_line.scale = Vector3(1, maxf(span.length(), 0.01), 1)


func _point_camera() -> void:
	var from: Vector3
	var to: Vector3
	var wide: float = 50.0
	if _t < float(CUTS.bobber):
		var k: float = _ease(0.0, CUTS.bobber)
		from = Vector3(8.0, 2.1, 19.6).lerp(Vector3(6.4, 1.9, 21.0), k)
		to = Vector3(0.4, 1.7, 25.0)
	elif _t < float(CUTS.drag):
		var k: float = _ease(CUTS.bobber, CUTS.drag)
		from = Vector3(2.9, 0.75, 27.9).lerp(Vector3(2.5, 0.65, 28.5), k)
		to = Vector3(0.6, 0.1, 31.0)
		wide = 40.0
	elif _t < float(CUTS.above):
		var k: float = _ease(CUTS.drag, CUTS.above)
		from = Vector3(5.6, 1.5, 28.6).lerp(Vector3(5.2, 1.7, 29.4), k)
		to = _man.position + Vector3(0, 1.0, 0) if _t < float(CUTS.water) else Vector3(0.45, 0.3, 30.4)
		wide = 54.0
	else:
		# Straight down on the rings, which is where the logo comes from.
		var k: float = _ease(CUTS.above, CUTS.logo)
		from = Vector3(0.45, lerpf(8.5, 6.5, k), 30.4)
		_cam.fov = 50.0
		_cam.look_at_from_position(from, Vector3(0.45, 0, 30.4), Vector3(0, 0, 1))
		return
	var rattle: float = 0.05 if _t > float(CUTS.drag) and _t < float(CUTS.water) and main.prefs.shake else 0.0
	from += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * rattle
	_cam.fov = wide
	_cam.look_at_from_position(from, to, Vector3.UP)


# ------------------------------------------------------------------ the logo

func _corner(mid: Vector2, r: float, i: int) -> Vector2:
	var a: float = TAU * (i + 0.5) / 8.0 - PI * 0.5
	return mid + Vector2(cos(a), sin(a)) * r


## An eight-sided outline, drawn as far round as k says.
func _ring(mid: Vector2, r: float, k: float, color: Color, thick: float) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var far: float = clampf(k, 0.0, 1.0) * 8.0
	for i in 9:
		if float(i) <= far:
			points.append(_corner(mid, r, i))
		else:
			var part: float = far - float(i - 1)
			if part > 0.0:
				points.append(_corner(mid, r, i - 1).lerp(_corner(mid, r, i), part))
			break
	if points.size() > 1:
		_paint.draw_polyline(points, color, thick, true)


func _on_draw() -> void:
	var view: Vector2 = _paint.size
	var logo: float = CUTS.logo
	# Film bars for the scene, and black to start from.
	var bar: float = view.y * 0.1
	_paint.draw_rect(Rect2(0, 0, view.x, bar), Color.BLACK)
	_paint.draw_rect(Rect2(0, view.y - bar, view.x, bar), Color.BLACK)
	var dark: float = 1.0 - _ease(0.5, 1.7)
	if dark > 0.0:
		_paint.draw_rect(Rect2(Vector2.ZERO, view), Color(0, 0, 0, dark))
	var night: float = _ease(logo - 0.7, logo + 0.1)
	if night > 0.0:
		_paint.draw_rect(Rect2(Vector2.ZERO, view), Color(INK.r, INK.g, INK.b, night))
	if _t > logo - 0.5:
		_draw_logo(view, _t - logo)
	if _t < logo and _t > 1.6:
		_paint.draw_string(_font, Vector2(view.x - 210, view.y - bar * 0.4), "Any key skips", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.45))
	# Out to the menu, or out early.
	var away: float = maxf(_ease(CUTS.leave, float(CUTS.end) - 0.1), clampf(_out / 0.3, 0.0, 1.0))
	if away > 0.0:
		_paint.draw_rect(Rect2(Vector2.ZERO, view), Color(0, 0, 0, away))


func _draw_logo(view: Vector2, age: float) -> void:
	var mid: Vector2 = Vector2(view.x * 0.5, view.y * 0.4)
	var r: float = view.y * 0.19
	if _at("ding", float(CUTS.logo) + 0.95):
		main.sfx.play("horn", 0.75)
		main.sfx.play("bank", 0.5)
	# Ripples with corners.
	for i in 4:
		var k: float = age * 0.55 - i * 0.16 + 0.25
		if k > 0.0 and k < 1.0:
			_ring(mid, r * (0.25 + k * 2.6), 1.0, Color(TEAL.r, TEAL.g, TEAL.b, (1.0 - k) * 0.4), 2.0 + (1.0 - k) * 3.0)
	if age < 0.0:
		return
	var land: float = smoothstep(0.0, 0.95, age)
	# A small bounce as the last side closes.
	var big: float = r * (1.0 + sin(clampf((age - 0.95) * 4.0, 0.0, 1.0) * PI) * 0.06)
	var full: float = smoothstep(0.9, 1.25, age)
	if full > 0.0:
		var plate: PackedVector2Array = PackedVector2Array()
		var water: PackedVector2Array = PackedVector2Array()
		for i in 8:
			plate.append(_corner(mid, big * 0.86, i))
		_paint.draw_colored_polygon(plate, Color(0.07, 0.2, 0.28, full))
		# The bottom of the badge is lake, and the lake moves.
		var inner: float = big * 0.86 * cos(PI / 8.0)
		var low: float = big * 0.86 * sin(PI / 8.0)
		for i in 17:
			var x: float = lerpf(-inner, inner, i / 16.0)
			water.append(mid + Vector2(x, big * 0.2 + sin(i * 0.9 + _t * 3.0) * big * 0.022))
		water.append(mid + Vector2(inner, low))
		water.append(mid + Vector2(low, inner))
		water.append(mid + Vector2(-low, inner))
		water.append(mid + Vector2(-inner, low))
		_paint.draw_colored_polygon(water, Color(TEAL.r, TEAL.g, TEAL.b, full))
	_ring(mid, big, land, CREAM, big * 0.085)
	if land > 0.0:
		# Rounds off the corner where the outline starts and ends.
		_paint.draw_circle(_corner(mid, big, 0), big * 0.0425, CREAM)
	# A line comes down through the top, with a hook on it.
	var drop: float = smoothstep(1.0, 1.5, age)
	if drop > 0.0:
		var sway: float = sin(_t * 1.8) * big * 0.02
		var eye: Vector2 = mid + Vector2(sway, lerpf(-big * 0.8, -big * 0.12, drop))
		var thick: float = big * 0.055
		_paint.draw_line(mid + Vector2(0, -big * 0.86), eye, Color(1, 1, 1, 0.85), maxf(big * 0.016, 1.5), true)
		_paint.draw_line(eye, eye + Vector2(0, big * 0.38), CREAM, thick, true)
		_paint.draw_arc(eye + Vector2(-big * 0.14, big * 0.38), big * 0.14, 0.0, PI, 24, CREAM, thick, true)
		_paint.draw_line(eye + Vector2(-big * 0.28, big * 0.39), eye + Vector2(-big * 0.28, big * 0.24), CREAM, thick, true)
		_paint.draw_line(eye + Vector2(-big * 0.28, big * 0.24), eye + Vector2(-big * 0.2, big * 0.31), CREAM, thick * 0.7, true)
		_paint.draw_arc(eye + Vector2(0, -big * 0.04), big * 0.045, 0.0, TAU, 20, CREAM, thick * 0.6, true)
	# The name, one letter at a time.
	var size: int = int(view.y * 0.095)
	var gap: float = size * 0.24
	var wide: float = -gap
	for i in NAME.length():
		wide += _font.get_string_size(NAME[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + gap
	var x_at: float = mid.x - wide * 0.5
	for i in NAME.length():
		var k: float = smoothstep(1.15 + i * 0.08, 1.5 + i * 0.08, age)
		_paint.draw_string(_font, Vector2(x_at, view.y * 0.77 + (1.0 - k) * size * 0.5), NAME[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(CREAM.r, CREAM.g, CREAM.b, k))
		x_at += _font.get_string_size(NAME[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + gap
	var after: float = smoothstep(2.1, 2.7, age)
	var words: String = "PRESENTS"
	var small: int = int(view.y * 0.026)
	var long: float = _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
	_paint.draw_string(_font, Vector2(mid.x - long * 0.5, view.y * 0.84), words, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Color(TEAL.r, TEAL.g, TEAL.b, after))
