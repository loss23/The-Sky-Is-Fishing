extends Node3D
## The one behind the door, and the drowned city he dreams about. It all sits far below the real sea floor.
## He looks like the studio's logo, which should have been a warning.

const Kit := preload("res://scripts/kit.gd")

const FLOOR_Y: float = -300.0
const RADIUS: float = 36.0
const HEAD: Vector3 = Vector3(0, 17.0, 0)
const TEAL: Color = Color(0.36, 0.765, 0.74)
const DARK: Color = Color(0.105, 0.5, 0.535)
const NAVY: Color = Color(0.062, 0.157, 0.227)
const GOLD: Color = Color(1.0, 0.89, 0.36)
const RED: Color = Color(1.0, 0.12, 0.1)
const LINKS: int = 10

var awake: bool = false  # eyes open
var mood: String = "calm"  # calm, warn, stare, inhale
var angry: bool = false
var sinking: bool = false
var face_toward: Vector3 = Vector3(0, 0, -20)

var _body: Node3D
var _head: Node3D
var _eyes: Array[Node3D] = []
var _eye_mat: StandardMaterial3D
var _skin: StandardMaterial3D
var _brows: Array[Node3D] = []
var _maw: Node3D
var _feelers: Array[Array] = []
var _wings: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _beams: Array[SpotLight3D] = []
var _open: float = 0.0
var _hurt: float = 0.0
var _t: float = 0.0


func _ready() -> void:
	position.y = FLOOR_Y
	_build_city()
	_build_him()
	visible = false


func _solid(shape: Shape3D, at: Vector3, turn: float = 0.0) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs: CollisionShape3D = CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	body.position = at
	body.rotation.y = turn


# ------------------------------------------------------------------ the city

## Nothing here stands up straight, and all of it has eight sides.
func _build_city() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 8
	var stone: Color = Color(0.13, 0.24, 0.25)
	Kit.add(self, Kit.lathe([Vector2(0.1, 0.0), Vector2(14.0, 0.0), Vector2(RADIUS + 14.0, -1.5), Vector2(RADIUS + 60.0, 9.0)], 8), stone, Vector3.ZERO)
	var ground: CylinderShape3D = CylinderShape3D.new()
	ground.radius = RADIUS + 12.0
	ground.height = 2.0
	_solid(ground, Vector3(0, -1.1, 0))
	for i in 3:
		var groove: MeshInstance3D = Kit.add(self, _octagon_ring(16.0 + i * 8.0), Color(0.3, 1.0, 0.7), Vector3(0, 0.12 - i * 0.18, 0), 1.6 - i * 0.4)
		Kit.no_shadow(groove)
	for i in 16:
		var a: float = TAU * i / 16.0 + 0.1
		var far: float = RADIUS + (3.0 if i % 2 == 0 else 11.0)
		var tall: float = rng.randf_range(12.0, 34.0)
		var tower: MeshInstance3D = Kit.add(self, Kit.lathe([Vector2(3.4, 0.0), Vector2(2.6, tall * 0.55), Vector2(3.0, tall * 0.6), Vector2(1.7, tall), Vector2(0.02, tall + 2.5)], 8), stone.lightened(rng.randf() * 0.06), Vector3(sin(a) * far, -1.5, cos(a) * far))
		tower.rotation = Vector3(rng.randf_range(-0.16, 0.16), rng.randf() * TAU, rng.randf_range(-0.16, 0.16))
		if i % 2 == 0:
			var window: Vector3 = Vector3(sin(a) * (far - 3.2), tall * 0.5, cos(a) * (far - 3.2))
			Kit.no_shadow(Kit.add(self, Kit.ball(0.45), Color(0.35, 1.0, 0.7), window, 4.0))
			var lamp: OmniLight3D = OmniLight3D.new()
			lamp.light_color = Color(0.35, 1.0, 0.7)
			lamp.light_energy = 3.0
			lamp.omni_range = 22.0
			add_child(lamp)
			lamp.position = window
	var motes: GPUParticles3D = Kit.particles(160, 7.0, Color(0.5, 1.0, 0.8, 0.7), 0.16, Vector3(RADIUS, 14.0, RADIUS), Vector2(0.1, 0.5), Vector3(0, 0.1, 0), 2.0)
	motes.visibility_aabb = AABB(Vector3(-50, -20, -50), Vector3(100, 60, 100))
	add_child(motes)
	motes.position.y = 14.0


func _octagon_ring(r: float) -> TorusMesh:
	var ring: TorusMesh = Kit.ring(r - 0.12, r + 0.12)
	ring.rings = 8
	return ring


# ------------------------------------------------------------------ him

func _build_him() -> void:
	_body = Node3D.new()
	add_child(_body)
	_skin = Kit.material(TEAL, 0.0, 0.55)
	_skin.emission_enabled = true
	_skin.emission = TEAL
	_skin.emission_energy_multiplier = 0.16
	var pelt: StandardMaterial3D = Kit.material(DARK.darkened(0.25), 0.08, 0.7)
	# Shoulders, coming up out of the floor.
	Kit.add_mat(_body, Kit.lathe([Vector2(9.5, -3.0), Vector2(9.0, 3.0), Vector2(7.6, 8.0), Vector2(4.2, 11.0), Vector2(0.5, 12.0)], 24), pelt, Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var wing: Node3D = Node3D.new()
		_body.add_child(wing)
		wing.position = Vector3(5.0 * side, 9.0, 4.0)
		Kit.fin(wing, [Vector3.ZERO, Vector3(7.0 * side, 15.0, 2.0), Vector3(17.0 * side, 12.0, 4.0), Vector3(13.5 * side, 6.0, 3.6), Vector3(15.5 * side, 1.0, 4.0), Vector3(9.5 * side, -1.0, 3.0), Vector3(8.0 * side, -6.0, 3.0), Vector3(2.0 * side, -5.0, 1.0)], DARK)
		for tip: Vector3 in [Vector3(17.0, 12.0, 4.0), Vector3(15.5, 1.0, 4.0), Vector3(8.0, -6.0, 3.0)]:
			_bone(wing, Vector3.ZERO, Vector3(tip.x * side, tip.y, tip.z), 0.42, NAVY)
		_wings.append(wing)
		var arm: Node3D = Node3D.new()
		_body.add_child(arm)
		arm.position = Vector3(8.0 * side, 7.5, -1.0)
		_bone(arm, Vector3.ZERO, Vector3(4.5 * side, -5.0, -3.5), 1.5, DARK.darkened(0.2))
		_bone(arm, Vector3(4.5 * side, -5.0, -3.5), Vector3(3.0 * side, -7.0, -11.0), 1.2, DARK.darkened(0.15))
		Kit.add(arm, Kit.ball(1.7), DARK.darkened(0.1), Vector3(3.0 * side, -7.0, -11.5))
		for i in 4:
			_bone(arm, Vector3((3.0 + (i - 1.5) * 0.7) * side, -7.0, -12.5), Vector3((3.0 + (i - 1.5) * 1.3) * side, -7.8, -15.6), 0.42, GOLD.darkened(0.35))
		_arms.append(arm)
	_build_head()


func _bone(parent: Node3D, from: Vector3, to: Vector3, thick: float, color: Color) -> void:
	var span: Vector3 = to - from
	var bone: MeshInstance3D = Kit.add(parent, Kit.tube(thick * 0.45, thick, span.length()), color, (from + to) * 0.5)
	if absf(span.normalized().y) < 0.999:
		bone.quaternion = Quaternion(Vector3.UP, span.normalized())
	Kit.add(parent, Kit.ball(thick), color, from)


func _build_head() -> void:
	_head = Node3D.new()
	_body.add_child(_head)
	_head.position = HEAD
	var dome: MeshInstance3D = Kit.add_mat(_head, Kit.ball(8.0), _skin, Vector3(0, 1.0, 0))
	dome.scale = Vector3(1.0, 0.95, 0.95)
	# The three marks on his forehead.
	for i in 3:
		for k in 7:
			var up: float = 0.42 + k * 0.085
			var side_way: float = (i - 1) * (0.26 + 0.09 * sin(k / 6.0 * PI))
			var way: Vector3 = Vector3(sin(side_way), sin(up * 1.25), -cos(side_way) * cos(up * 1.25)).normalized()
			Kit.add(_head, Kit.ball(0.34), NAVY, Vector3(0, 1.0, 0) + Vector3(way.x * 7.95, way.y * 7.55, way.z * 7.55))
	_eye_mat = Kit.material(GOLD, 2.6, 0.4)
	for side: float in [-1.0, 1.0]:
		var fin: Node3D = Node3D.new()
		_head.add_child(fin)
		fin.position = Vector3(7.2 * side, 1.5, 0.6)
		Kit.fin(fin, [Vector3(0, 1.8, 0), Vector3(-0.4 * side, 5.6, 0.5), Vector3(3.4 * side, 1.6, 1.0), Vector3(2.3 * side, -0.6, 0.9), Vector3(2.4 * side, -2.6, 0.8), Vector3(0.6 * side, -3.1, 0.4), Vector3(-0.2 * side, -2.0, 0)], DARK)
		var eye: Node3D = Node3D.new()
		_head.add_child(eye)
		eye.position = Vector3(3.3 * side, 0.0, -6.7)
		eye.rotation = Vector3(0, -0.42 * side, 0.0)
		var rim: MeshInstance3D = Kit.add(eye, Kit.ball(2.45), NAVY, Vector3(0, 0, 0.35))
		rim.scale = Vector3(1.1, 0.85, 0.5)
		var ball: MeshInstance3D = Kit.add_mat(eye, Kit.ball(2.0), _eye_mat, Vector3(0, -0.05, -0.15))
		ball.scale = Vector3(1.1, 0.8, 0.55)
		Kit.no_shadow(ball)
		Kit.add(eye, Kit.ball(1.0), NAVY, Vector3(0, -0.05, -0.95)).scale = Vector3(0.22, 1.25, 0.4)
		_eyes.append(eye)
		var brow: Node3D = Node3D.new()
		_head.add_child(brow)
		brow.position = Vector3(3.4 * side, 1.9, -7.2)
		brow.rotation.z = 0.5 * side
		var bar: MeshInstance3D = Kit.add(brow, Kit.tube(0.62, 0.62, 7.4), NAVY, Vector3.ZERO)
		bar.rotation.z = PI * 0.5
		for end: float in [-3.7, 3.7]:
			Kit.add(brow, Kit.ball(0.62), NAVY, Vector3(end, 0, 0))
		_brows.append(brow)
		var beam: SpotLight3D = SpotLight3D.new()
		beam.light_color = GOLD
		beam.light_energy = 0.0
		beam.spot_range = 60.0
		beam.spot_angle = 30.0
		eye.add_child(beam)
		beam.position.z = -1.5
		_beams.append(beam)
	_maw = Node3D.new()
	_head.add_child(_maw)
	_maw.position = Vector3(0, -5.4, -4.6)
	Kit.add(_maw, Kit.ball(2.6), Color(0.2, 0.02, 0.05), Vector3.ZERO, 0.4).scale = Vector3(1.1, 0.7, 0.8)
	for i in 14:
		var a: float = TAU * i / 14.0
		var tooth: MeshInstance3D = Kit.add(_maw, Kit.tube(0.0, 0.26, 1.3), Color(1.0, 0.96, 0.82), Vector3(cos(a) * 2.2, sin(a) * 1.3, -1.6), 0.2)
		tooth.rotation = Vector3(0, 0, a + PI * 0.5)
	_maw.scale = Vector3.ONE * 0.05
	# Eight feelers, curling up at the ends like the ones on the sign.
	for i in 8:
		var links: Array[MeshInstance3D] = []
		for k in LINKS:
			var f: float = k / float(LINKS - 1)
			links.append(Kit.add_mat(_head, Kit.ball(lerpf(1.35, 0.32, f)), _skin, Vector3.ZERO))
		_feelers.append(links)


# ------------------------------------------------------------------ moving

## Where the two eyes are, for aiming at.
func eye_spots() -> Array[Vector3]:
	return [_eyes[0].global_position, _eyes[1].global_position]


func mouth() -> Vector3:
	return _maw.global_position


func hurt() -> void:
	_hurt = 1.0


func reset() -> void:
	awake = false
	sinking = false
	angry = false
	mood = "calm"
	_open = 0.0
	_body.position.y = 0.0


func _process(delta: float) -> void:
	# Only there when somebody is down there to see it.
	var viewer: Camera3D = get_viewport().get_camera_3d()
	visible = viewer != null and viewer.global_position.y < -150.0
	if not visible:
		return
	_t += delta
	_hurt = maxf(_hurt - delta * 2.2, 0.0)
	var pace: float = 1.6 if angry else 1.0
	_open = move_toward(_open, 1.0 if awake and not sinking else 0.0, delta * 0.8)
	_body.position.y = lerpf(_body.position.y, -34.0 if sinking else sin(_t * 0.6) * 0.5, clampf(delta * (0.35 if sinking else 2.0), 0.0, 1.0))
	var way: Vector3 = face_toward - global_position
	if Vector2(way.x, way.z).length() > 1.0:
		_body.rotation.y = lerp_angle(_body.rotation.y, atan2(-way.x, -way.z), clampf(delta * 0.8, 0.0, 1.0))
	var staring: bool = mood == "stare"
	var warning: bool = mood == "warn"
	_head.rotation.x = lerpf(_head.rotation.x, -0.14 if warning else (0.1 if staring else sin(_t * 0.7) * 0.05), clampf(delta * 4.0, 0.0, 1.0))
	_head.rotation.z = sin(_t * 0.5) * 0.05 + sin(_t * 44.0) * 0.03 * maxf(_hurt, 0.8 if staring else 0.0)
	var squint: float = 1.0 - (0.45 if warning else 0.0) - _hurt * 0.7
	for i in 2:
		var side: float = -1.0 if i == 0 else 1.0
		_eyes[i].scale.y = lerpf(_eyes[i].scale.y, maxf(_open * squint, 0.04), clampf(delta * 14.0, 0.0, 1.0))
		_brows[i].position.y = lerpf(_brows[i].position.y, 1.9 - (0.9 if warning or staring else 0.0) - (1.0 - _open) * 1.7, clampf(delta * 9.0, 0.0, 1.0))
		_brows[i].rotation.z = lerpf(_brows[i].rotation.z, (0.62 if angry or warning or staring else 0.46) * side * maxf(_open, 0.15), clampf(delta * 6.0, 0.0, 1.0))
		_beams[i].light_energy = lerpf(_beams[i].light_energy, (26.0 if staring else 5.0) * _open, clampf(delta * 8.0, 0.0, 1.0))
		_beams[i].light_color = RED if staring or warning else GOLD
		_wings[i].rotation.y = sin(_t * 0.8 * pace) * 0.16 * side - 0.2 * side
		_wings[i].rotation.z = sin(_t * 0.8 * pace + 0.6) * 0.07 * side
		_arms[i].rotation.x = sin(_t * 0.9 * pace + i * 1.7) * 0.1 - (0.25 if mood == "inhale" else 0.0)
	var glare: Color = RED if staring or (warning and fmod(_t, 0.3) < 0.15) else GOLD
	_eye_mat.emission = glare
	_eye_mat.albedo_color = glare
	_eye_mat.emission_energy_multiplier = 5.0 if staring else 2.6
	_skin.emission = TEAL.lerp(Color(1.0, 0.4, 0.4), _hurt)
	_skin.emission_energy_multiplier = 0.16 + _hurt * 1.4
	_maw.scale = _maw.scale.lerp(Vector3.ONE * (1.25 + sin(_t * 20.0) * 0.06 if mood == "inhale" else 0.05), clampf(delta * 5.0, 0.0, 1.0))
	_curl(pace)


func _curl(pace: float) -> void:
	# While he breathes in, they spread to let everything past.
	var wide: float = lerpf(1.0, 1.7, clampf(_maw.scale.x, 0.0, 1.0))
	for i in 8:
		var s: float = (i - 3.5) / 3.5
		var root: Vector3 = Vector3(s * 5.6, -4.0 + absf(s) * 1.3, -5.6 + absf(s) * 2.6)
		var out: Vector3 = Vector3(s * 0.95 * wide, -1.0 + absf(s) * 0.45, -0.32).normalized()
		var at: Vector3 = root
		var links: Array = _feelers[i]
		for k in LINKS:
			var f: float = k / float(LINKS - 1)
			links[k].position = at
			# Swings from the root, then turns up at the tip.
			var bend: float = sin(_t * 1.3 * pace + i * 0.9 - f * 2.4) * 0.22 * f + smoothstep(0.5, 1.0, f) * 2.3 * (1.0 if s > 0.0 else -1.0)
			var step: Vector3 = out.rotated(Vector3.BACK, bend)
			step.z += sin(_t * 1.1 * pace + i - f * 2.0) * 0.18
			at += step * lerpf(1.45, 0.75, f)


## A knot of darkness that tightens round a spot, then a ring of claws.
func grab(at: Vector3, seconds: float, reach: float) -> void:
	var root: Node3D = Node3D.new()
	get_parent().add_child(root)
	root.global_position = at
	var gloom: MeshInstance3D = Kit.add(root, Kit.ball(reach), Color(0.55, 0.1, 0.75, 0.24), Vector3.ZERO, 0.7)
	Kit.no_shadow(gloom)
	gloom.scale = Vector3.ONE * 0.1
	var tw: Tween = root.create_tween()
	tw.tween_property(gloom, "scale", Vector3.ONE, seconds).set_ease(Tween.EASE_OUT)
	for i in 8:
		var pivot: Node3D = Node3D.new()
		root.add_child(pivot)
		pivot.rotation = Vector3(0, TAU * i / 8.0, 0)
		var claw: MeshInstance3D = Kit.add(pivot, Kit.tube(0.05, 0.55, reach * 2.1), TEAL.darkened(0.25), Vector3(0, reach * 0.6, -reach * 1.7), 0.15)
		claw.rotation.x = -0.75
		claw.scale = Vector3.ONE * 0.05
		var reachout: Tween = root.create_tween()
		reachout.tween_property(claw, "scale", Vector3.ONE, seconds * 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		reachout.tween_interval(seconds * 0.12)
		reachout.tween_property(claw, "position", Vector3(0, reach * 0.2, -reach * 0.45), 0.14)
		reachout.parallel().tween_property(claw, "rotation:x", 0.5, 0.14)
		reachout.tween_property(claw, "scale", Vector3.ONE * 0.05, 0.5)
	tw.tween_interval(0.9)
	tw.tween_callback(root.queue_free)
