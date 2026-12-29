extends Node3D
## The thing above the clouds. Peeks through them on normal days, comes down on the last one.

const Kit := preload("res://scripts/kit.gd")

var goal: Vector3 = Vector3(0, 36, 0)
var gape: float = 0.2
var diving: bool = false

var _jaw: Node3D
var _tail: Node3D
var _fins: Array[Node3D] = []
var _eyes: Array[Node3D] = []
var _skin: StandardMaterial3D
var _bulb: Node3D
var _hurt: float = 0.0
var _blink: float = 3.0
var _t: float = 0.0


func _ready() -> void:
	var dark: Color = Color(0.16, 0.13, 0.3)
	_skin = Kit.material(dark, 0.0, 0.45)
	_skin.rim = 0.9
	_skin.rim_tint = 0.2
	_skin.emission_enabled = true
	_skin.emission = Color(0.1, 0.07, 0.22)
	_skin.emission_energy_multiplier = 0.6
	var body: MeshInstance3D = Kit.add_mat(self, Kit.ball(5.0), _skin, Vector3.ZERO)
	body.scale = Vector3(1.1, 0.95, 1.35)
	var brow: MeshInstance3D = Kit.add_mat(self, Kit.ball(3.0), _skin, Vector3(0, 2.6, -3.6))
	brow.scale = Vector3(1.5, 0.7, 1.0)
	Kit.no_shadow(body)
	Kit.no_shadow(brow)
	var mouth: MeshInstance3D = Kit.add(self, Kit.ball(3.6), Color(0.55, 0.08, 0.14), Vector3(0, -1.0, -3.9), 0.35)
	mouth.scale = Vector3(1.1, 0.5, 0.9)
	Kit.no_shadow(mouth)
	_jaw = Node3D.new()
	add_child(_jaw)
	_jaw.position = Vector3(0, -1.2, -0.8)
	var chin: MeshInstance3D = Kit.add_mat(_jaw, Kit.ball(4.0), _skin, Vector3(0, -1.6, -3.4))
	chin.scale = Vector3(1.15, 0.42, 1.0)
	Kit.no_shadow(chin)
	var tooth: CylinderMesh = Kit.tube(0.02, 0.3, 1.6)
	for i in 13:
		var a: float = lerpf(-1.25, 1.25, i / 12.0)
		var at: Vector3 = Vector3(sin(a) * 4.0, 0, -cos(a) * 3.7)
		var low: MeshInstance3D = Kit.add(_jaw, tooth, Color(1.0, 0.96, 0.82), at + Vector3(0, -0.6, -3.2), 0.25)
		low.scale = Vector3.ONE * (0.75 + 0.4 * float(i % 2))
		var top: MeshInstance3D = Kit.add(self, tooth, Color(1.0, 0.96, 0.82), at + Vector3(0, 0.1, -4.0), 0.25)
		top.rotation.x = PI
		top.scale = Vector3.ONE * (1.1 - 0.35 * float(i % 2))
	for side: float in [-1.0, 1.0]:
		var eye: Node3D = Node3D.new()
		add_child(eye)
		eye.position = Vector3(3.1 * side, 2.5, -5.4)
		Kit.no_shadow(Kit.add(eye, Kit.ball(1.35), Color(1.0, 0.9, 0.45), Vector3.ZERO, 1.6))
		Kit.no_shadow(Kit.add(eye, Kit.ball(0.7), Color(0.03, 0.0, 0.06), Vector3(-0.1 * side, -0.2, -0.85)))
		_eyes.append(eye)
		var pivot: Node3D = Node3D.new()
		add_child(pivot)
		pivot.position = Vector3(5.0 * side, -0.5, 0.5)
		Kit.fin(pivot, [Vector3.ZERO, Vector3(5.0 * side, 1.5, 1.0), Vector3(5.6 * side, 0, 3.0), Vector3(4.0 * side, -0.8, 4.0), Vector3(0, -0.4, 2.8)], Color(0.32, 0.24, 0.55))
		_fins.append(pivot)
	_tail = Node3D.new()
	add_child(_tail)
	_tail.position = Vector3(0, 0, 6.0)
	Kit.fin(_tail, [Vector3.ZERO, Vector3(0, 4.5, 4.5), Vector3(0, 1.2, 3.4), Vector3(0, -1.2, 3.4), Vector3(0, -4.0, 4.5)], Color(0.32, 0.24, 0.55))
	Kit.fin(self, [Vector3(0, 4.0, -1.5), Vector3(0, 7.0, 0.5), Vector3(0, 5.8, 2.5), Vector3(0, 6.0, 4.0), Vector3(0, 3.0, 5.0)], Color(0.32, 0.24, 0.55))
	# The famous lamp.
	_bulb = Node3D.new()
	add_child(_bulb)
	_bulb.position = Vector3(0, 4.4, -3.0)
	for i in 7:
		var k: float = i / 6.0
		var link: MeshInstance3D = Kit.add_mat(_bulb, Kit.ball(0.24), _skin, Vector3(0, sin(k * 2.4) * 3.0, -k * 5.0))
		link.scale = Vector3(1, 1, 2.2)
	Kit.no_shadow(Kit.add(_bulb, Kit.ball(0.75), Color(0.45, 1.0, 0.85), Vector3(0, 1.6, -5.6), 5.0))
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_color = Color(0.45, 1.0, 0.85)
	lamp.light_energy = 4.0
	lamp.omni_range = 26.0
	_bulb.add_child(lamp)
	lamp.position = Vector3(0, 1.6, -5.6)
	position = goal


func hurt() -> void:
	_hurt = 1.0


func _process(delta: float) -> void:
	_t += delta
	var pull: float = 0.5 if not diving else 1.6
	var before: Vector3 = position
	position = position.lerp(goal, clampf(delta * pull, 0.0, 1.0))
	var moved: Vector3 = position - before
	# Look toward the middle of the island, tipped down.
	var flat: Vector2 = Vector2(position.x, position.z)
	var yaw: float = atan2(position.x, position.z) if flat.length() > 3.0 else rotation.y + delta * 0.15
	rotation.y = lerp_angle(rotation.y, yaw, clampf(delta * 1.5, 0.0, 1.0))
	var tip: float = -1.35 if diving else -0.55 + clampf(moved.y * 2.0, -0.3, 0.3)
	rotation.x = lerpf(rotation.x, tip, clampf(delta * 1.5, 0.0, 1.0))
	rotation.z = sin(_t * 0.7) * 0.06 + sin(_t * 40.0) * 0.05 * _hurt
	_jaw.rotation.x = lerpf(_jaw.rotation.x, -gape - absf(sin(_t * 0.8)) * 0.12 - _hurt * 0.4, clampf(delta * 5.0, 0.0, 1.0))
	_tail.rotation.y = sin(_t * 2.0) * 0.45
	_fins[0].rotation.z = sin(_t * 1.6) * 0.3
	_fins[1].rotation.z = -sin(_t * 1.6) * 0.3
	_bulb.rotation.z = sin(_t * 1.1) * 0.2
	_blink -= delta
	if _blink < -0.16:
		_blink = randf_range(2.0, 6.0)
	for eye in _eyes:
		eye.scale.y = 0.1 if _blink < 0.0 or _hurt > 0.6 else 1.0
	_hurt = maxf(_hurt - delta * 1.4, 0.0)
	_skin.emission = Color(0.1, 0.07, 0.22).lerp(Color(1.0, 0.25, 0.2), _hurt)
	_skin.emission_energy_multiplier = 0.6 + _hurt * 2.0
