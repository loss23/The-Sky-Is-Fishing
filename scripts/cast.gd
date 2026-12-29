extends Node3D
## The people and props that only turn up in the story.

const Kit := preload("res://scripts/kit.gd")
const NELL_HOME: Vector3 = Vector3(3.1, 0.6, 8.1)
var _parts: Dictionary = {}  # name -> model
var _nell: Node3D  # the one who lives by the lighthouse after week 1
var _says: Label3D
var _t: float = 0.0
var _met: float = 0.0  # how long she's known you were there


func _ready() -> void:
	_nell = make_nell()
	add_child(_nell)
	_nell.visible = false
	_says = Label3D.new()
	_says.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_says.font_size = 40
	_says.outline_size = 12
	_says.pixel_size = 0.005
	_says.modulate = Color(1.0, 0.93, 0.72)
	_nell.add_child(_says)
	_says.position.y = 2.35
	for key: String in ["nell", "bottle", "page", "line", "line2", "line3", "thread", "moon", "moon2"]:
		var model: Node3D
		match key:
			"nell":
				model = make_nell()
			"bottle":
				model = _make_bottle()
			"page":
				model = _make_page()
			"moon", "moon2":
				model = Node3D.new()
				Kit.no_shadow(Kit.add(model, Kit.ball(3.2), Color(0.93, 0.96, 1.0), Vector3.ZERO, 2.6))
			"thread":
				model = Node3D.new()
				Kit.no_shadow(Kit.add(model, Kit.tube(0.02, 0.02, 60.0), Color(0.85, 1.0, 0.95), Vector3(0, 30.0, 0), 0.8))
			_:
				model = _make_line()
		add_child(model)
		model.visible = false
		_parts[key] = model


func _process(delta: float) -> void:
	_t += delta
	# Nell breathes and shifts her weight.
	for one: Node3D in [_nell, _parts["nell"]]:
		if one.visible:
			one.scale.y = 1.0 + sin(_t * 2.0) * 0.012
			one.rotation.z = sin(_t * 0.9) * 0.025
			var arms: Array[Node3D] = one.get_meta("arms")
			if one == _nell:
				_greet(delta, arms)
			else:
				# In a scene she talks with her hands.
				arms[0].rotation.x = 0.35 + sin(_t * 2.3) * 0.3
				arms[1].rotation.x = 0.55 + sin(_t * 3.1 + 1.0) * 0.45
				one.rotation.x = sin(_t * 1.7) * 0.03


## At home she turns to whoever comes by, and waves the first time.
func _greet(delta: float, arms: Array[Node3D]) -> void:
	var viewer: Camera3D = get_viewport().get_camera_3d()
	if viewer == null:
		return
	var way: Vector3 = viewer.global_position - _nell.global_position
	var near: bool = Vector2(way.x, way.z).length() < 10.0 and absf(way.y) < 8.0
	_met = move_toward(_met, 1.0 if near else 0.0, delta * (0.4 if near else 0.25))
	var home_turn: float = atan2(NELL_HOME.x, NELL_HOME.z)
	_nell.rotation.y = lerp_angle(_nell.rotation.y, atan2(-way.x, -way.z) if near else home_turn, clampf(delta * 3.5, 0.0, 1.0))
	var wave: float = smoothstep(0.05, 0.15, _met) * (1.0 - smoothstep(0.75, 0.95, _met)) if near else 0.0
	arms[1].rotation.x = lerpf(arms[1].rotation.x, lerpf(sin(_t * 1.3) * 0.08, 2.8, wave), clampf(delta * 8.0, 0.0, 1.0))
	arms[1].rotation.z = 0.2 + sin(_t * 11.0) * 0.4 * wave
	arms[0].rotation.x = sin(_t * 1.1) * 0.08


## Nell moves in by the lighthouse once she's back.
func settle(home: bool, words: String, ground: float) -> void:
	_nell.visible = home
	_nell.position = Vector3(NELL_HOME.x, ground, NELL_HOME.z)
	_nell.rotation.y = atan2(NELL_HOME.x, NELL_HOME.z)
	_says.text = words


## Puts out what this shot needs and clears the rest away. Rows are [who, from, to, facing].
func dress(rows: Array, at_home: bool) -> void:
	for key: String in _parts:
		_parts[key].visible = false
	var busy: bool = false
	for row: Array in rows:
		_parts[row[0]].visible = true
		if row[0] == "nell":
			busy = true
	_nell.visible = at_home and not busy
	# Only speaks when you're there to hear it, not over a scene.
	_says.visible = false
	move(rows, 0.0)


func move(rows: Array, k: float) -> void:
	for row: Array in rows:
		var model: Node3D = _parts[row[0]]
		var from: Vector3 = row[1]
		var to: Vector3 = row[2]
		model.position = from.lerp(to, k)
		if row.size() > 3:
			var way: Vector3 = row[3] - model.position
			if Vector2(way.x, way.z).length() > 0.1:
				model.rotation.y = atan2(-way.x, -way.z)


## One of the moons shuts, and opens again.
func blink() -> void:
	var tw: Tween = create_tween()
	tw.tween_property(_parts["moon2"], "scale:y", 0.04, 0.18)
	tw.tween_interval(0.22)
	tw.tween_property(_parts["moon2"], "scale:y", 1.0, 0.25)


func strike(at_home: bool) -> void:
	for key: String in _parts:
		_parts[key].visible = false
	_nell.visible = at_home
	_says.visible = true


# ------------------------------------------------------------------ models

static func make_nell() -> Node3D:
	var n: Node3D = Node3D.new()
	var coat: Color = Color(0.13, 0.25, 0.42)
	var skin: Color = Color(0.86, 0.66, 0.52)
	var hair: Color = Color(0.9, 0.9, 0.94)
	var arms: Array[Node3D] = []
	Kit.add(n, Kit.lathe([Vector2(0.44, 0.24), Vector2(0.43, 0.45), Vector2(0.36, 0.8), Vector2(0.31, 1.08), Vector2(0.22, 1.24), Vector2(0.02, 1.28)]), coat, Vector3.ZERO)
	Kit.add(n, Kit.ring(0.16, 0.32), Color(0.85, 0.3, 0.25), Vector3(0, 1.22, 0))
	for i in 3:
		for side: float in [-1.0, 1.0]:
			Kit.add(n, Kit.ball(0.035), Color(1.0, 0.8, 0.35), Vector3(0.09 * side, 0.6 + i * 0.19, -0.41 + i * 0.045), 0.3)
	Kit.add(n, Kit.ball(0.3), skin, Vector3(0, 1.5, 0))
	Kit.add(n, Kit.ball(0.065), skin.darkened(0.12), Vector3(0, 1.47, -0.3))
	var bun: MeshInstance3D = Kit.add(n, Kit.ball(0.31), hair, Vector3(0, 1.53, 0.06))
	bun.scale = Vector3(1.05, 1.02, 0.95)
	Kit.add(n, Kit.ball(0.15), hair, Vector3(0, 1.5, 0.38))
	for side: float in [-1.0, 1.0]:
		Kit.add(n, Kit.ball(0.045), Color(0.06, 0.05, 0.09), Vector3(0.115 * side, 1.54, -0.27))
		Kit.add(n, Kit.ball(0.015), Color.WHITE, Vector3(0.115 * side + 0.015, 1.56, -0.31), 0.5)
		var brow: MeshInstance3D = Kit.add(n, Kit.ball(0.05), hair, Vector3(0.12 * side, 1.64, -0.27))
		brow.scale = Vector3(1.4, 0.45, 0.6)
		Kit.add(n, Kit.ball(0.12), hair, Vector3(0.27 * side, 1.47, -0.05))
		var arm: Node3D = Node3D.new()
		n.add_child(arm)
		arm.position = Vector3(0.35 * side, 1.12, 0)
		arm.rotation.z = 0.2 * side
		Kit.add(arm, Kit.tube(0.09, 0.12, 0.56), coat.darkened(0.12), Vector3(0, -0.25, 0))
		Kit.add(arm, Kit.ball(0.09), skin, Vector3(0, -0.55, 0))
		arms.append(arm)
		var boot: MeshInstance3D = Kit.add(n, Kit.ball(0.15), Color(0.2, 0.15, 0.13), Vector3(0.16 * side, 0.12, -0.04))
		boot.scale = Vector3(0.9, 0.9, 1.4)
	var cap: Node3D = Kit.make_hat(2, coat)
	n.add_child(cap)
	cap.position = Vector3(0, 1.7, 0.02)
	n.set_meta("arms", arms)
	return n


func _make_bottle() -> Node3D:
	var b: Node3D = Node3D.new()
	Kit.no_shadow(Kit.add(b, Kit.lathe([Vector2(0.01, 0), Vector2(0.13, 0.01), Vector2(0.14, 0.05), Vector2(0.14, 0.34), Vector2(0.05, 0.46), Vector2(0.05, 0.58), Vector2(0.065, 0.6)]), Color(0.35, 0.8, 0.6, 0.45), Vector3.ZERO, 0.15))
	Kit.add(b, Kit.tube(0.05, 0.045, 0.1), Color(0.7, 0.5, 0.32), Vector3(0, 0.62, 0))
	var note: MeshInstance3D = Kit.add(b, Kit.tube(0.055, 0.055, 0.32), Color(0.97, 0.91, 0.74), Vector3(0, 0.21, 0), 0.25)
	note.rotation.z = 0.16
	Kit.add(b, Kit.ring(0.045, 0.07), Color(0.85, 0.3, 0.25), Vector3(0, 0.21, 0))
	return b


## Half a letter, standing upright and facing -Z, torn along the bottom.
func _make_page() -> Node3D:
	var p: Node3D = Node3D.new()
	var cream: Color = Color(0.97, 0.91, 0.74)
	Kit.add(p, Kit.box(Vector3(0.62, 0.5, 0.012)), cream, Vector3(0, 0.1, 0), 0.2)
	for i in 7:
		var tear: MeshInstance3D = Kit.add(p, Kit.box(Vector3(0.09, 0.08 + 0.05 * float(i * 3 % 4), 0.012)), cream, Vector3(-0.265 + i * 0.0883, -0.17, 0), 0.2)
		tear.rotation.z = 0.12 * (float(i % 3) - 1.0)
	for i in 5:
		var wide: float = 0.5 - 0.09 * float(i * 2 % 3)
		Kit.add(p, Kit.box(Vector3(wide, 0.018, 0.006)), Color(0.16, 0.2, 0.36), Vector3((0.5 - wide) * 0.5, 0.27 - i * 0.08, -0.008))
	return p


## A hook the size of an anchor, on a line that goes up out of sight.
func _make_line() -> Node3D:
	var l: Node3D = Node3D.new()
	var steel: Color = Color(0.75, 0.8, 0.88)
	Kit.no_shadow(Kit.add(l, Kit.tube(0.02, 0.02, 60.0), Color(0.85, 1.0, 0.95), Vector3(0, 30.9, 0), 0.8))
	Kit.add(l, Kit.tube(0.05, 0.05, 0.9), steel, Vector3(0, 0.45, 0), 0.15)
	Kit.add(l, Kit.ring(0.05, 0.11), steel, Vector3(0, 0.95, 0)).rotation.x = PI * 0.5
	for i in 13:
		var a: float = PI * i / 12.0
		Kit.add(l, Kit.ball(0.055), steel, Vector3(0.28 - cos(a) * 0.28, -sin(a) * 0.3, 0), 0.15)
	Kit.add(l, Kit.tube(0.0, 0.06, 0.3), steel, Vector3(0.56, 0.13, 0), 0.15)
	return l
