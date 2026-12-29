extends Node3D
## The second week's boss: something vast that lives under the lake.

const Kit := preload("res://scripts/kit.gd")

const HIDDEN_Y: float = -14.0
const LINKS: int = 11

var up: bool = false
var peek: bool = false  # just the crown above water, for a scene
var furious: bool = false
var spot: Vector3 = Vector3.ZERO

var _arms: Array[Array] = []
var _eyes: Array[Node3D] = []
var _head: Node3D
var _swirl: Node3D
var _skin: StandardMaterial3D
var _lamp: OmniLight3D
var _hurt: float = 0.0
var _blink: float = 2.0
var _t: float = 0.0


func _ready() -> void:
	position.y = HIDDEN_Y
	var tone: Color = Color(0.08, 0.3, 0.32)
	_skin = Kit.material(tone, 0.0, 0.25)
	_skin.rim = 0.9
	_skin.rim_tint = 0.3
	_skin.emission_enabled = true
	_skin.emission = Color(0.02, 0.16, 0.17)
	_skin.emission_energy_multiplier = 0.7
	_head = Node3D.new()
	add_child(_head)
	var dome: MeshInstance3D = Kit.add_mat(_head, Kit.ball(4.2), _skin, Vector3(0, 5.6, 1.6))
	dome.scale = Vector3(1.0, 1.25, 1.15)
	dome.rotation.x = -0.35
	var face: MeshInstance3D = Kit.add_mat(_head, Kit.ball(3.3), _skin, Vector3(0, 2.6, -0.8))
	face.scale = Vector3(1.15, 0.95, 1.0)
	# Spots, barnacles and a crown of drowned ship timbers.
	for i in 22:
		var a: float = i * 2.4
		var h: float = 0.95 - i * 0.055
		var dir: Vector3 = Vector3(cos(a) * sqrt(1.0 - h * h), h, sin(a) * sqrt(1.0 - h * h))
		var dot: MeshInstance3D = Kit.add(_head, Kit.ball(0.28 + 0.14 * float(i % 3)), Color(0.35, 1.0, 0.8), Vector3(0, 5.6, 1.6) + dir * Vector3(4.15, 5.1, 4.6), 0.9)
		dot.scale = Vector3(1.0, 0.5, 1.0)
	for i in 7:
		var a2: float = TAU * i / 7.0
		var spar: MeshInstance3D = Kit.add(_head, Kit.tube(0.05, 0.34, 2.6), Color(0.42, 0.3, 0.22), Vector3(sin(a2) * 2.1, 10.6, 1.9 + cos(a2) * 2.1))
		spar.rotation = Vector3(cos(a2) * 0.35, 0, -sin(a2) * 0.35)
	for side: float in [-1.0, 1.0]:
		var eye: Node3D = Node3D.new()
		_head.add_child(eye)
		eye.position = Vector3(2.0 * side, 3.7, -3.0)
		Kit.add(eye, Kit.ball(1.05), Color(1.0, 0.55, 0.2), Vector3.ZERO, 1.5)
		var slit: MeshInstance3D = Kit.add(eye, Kit.ball(0.62), Color(0.02, 0.02, 0.04), Vector3(0, 0, -0.6))
		slit.scale = Vector3(1.35, 0.4, 0.9)
		var brow: MeshInstance3D = Kit.add_mat(_head, Kit.ball(1.0), _skin, Vector3(2.0 * side, 4.85, -3.0))
		brow.scale = Vector3(1.5, 0.45, 1.0)
		brow.rotation.z = 0.35 * side
		_eyes.append(eye)
	# Eight arms, each a chain of shrinking links with pale suckers.
	for i in 8:
		var chain: Array = []
		for k in LINKS:
			var r: float = 1.0 - k * 0.078
			var link: MeshInstance3D = Kit.add_mat(self, Kit.ball(r), _skin, Vector3.ZERO)
			if k % 2 == 1:
				var sucker: MeshInstance3D = Kit.add(link, Kit.ball(r * 0.5), Color(0.95, 0.75, 0.72), Vector3(0, 0, -r * 0.72))
				sucker.scale = Vector3(1.0, 1.0, 0.5)
			chain.append(link)
		_arms.append(chain)
	_swirl = Node3D.new()
	add_child(_swirl)
	for i in 5:
		var loop: MeshInstance3D = Kit.add(_swirl, Kit.ring(0.95, 1.0), Color(0.8, 1.0, 0.95, 0.5), Vector3(0.5 * float(i % 2), 0.15, 0.0), 0.6)
		loop.scale = Vector3(8.0 + i * 3.4, 1.0, 7.4 + i * 3.4)
		Kit.no_shadow(loop)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(0.3, 1.0, 0.8)
	_lamp.light_energy = 4.0
	_lamp.omni_range = 24.0
	add_child(_lamp)
	_lamp.position = Vector3(0, 7.0, -5.0)
	visible = false


func hurt() -> void:
	_hurt = 1.0


## Where a fishing line catches it.
func hold_point() -> Vector3:
	return Vector3(position.x, maxf(position.y + 4.0, 0.2), position.z)


func _process(delta: float) -> void:
	_t += delta
	if (up or peek) and position.y < HIDDEN_Y + 2.0:
		position.x = spot.x
		position.z = spot.z
	position.y = lerpf(position.y, 0.0 if up else (-8.6 if peek else HIDDEN_Y - 1.0), clampf(delta * (1.3 if up else 0.9), 0.0, 1.0))
	visible = position.y > HIDDEN_Y + 0.5
	if not visible:
		return
	# Always faces the island.
	rotation.y = atan2(position.x, position.z)
	_head.position.y = sin(_t * 0.9) * 0.35
	_head.rotation.z = sin(_t * 0.6) * 0.07 + sin(_t * 42.0) * 0.05 * _hurt
	_head.rotation.x = -0.12 - _hurt * 0.25
	_swirl.position.y = -position.y
	_swirl.rotation.y -= delta * (2.2 if furious else 0.7)
	_swirl.scale = Vector3.ONE * (1.5 if furious else 1.0)
	var lively: float = 1.5 if furious else 1.0
	for i in _arms.size():
		var a: float = TAU * (i + 0.5) / _arms.size()
		var out: Vector3 = Vector3(sin(a), 0, cos(a))
		var side: Vector3 = Vector3(out.z, 0, -out.x)
		var before: Vector3 = out * 3.0
		for k in LINKS:
			var f: float = k / float(LINKS - 1)
			var wave: float = sin(_t * 1.3 * lively + i * 1.7 - f * 3.0)
			var p: Vector3 = out * (3.2 + f * 6.0 + wave * 0.6) + side * wave * f * 2.4
			p.y = -1.2 + sin(f * 2.5) * (5.2 + sin(_t * 0.8 * lively + i) * 2.2)
			var link: MeshInstance3D = _arms[i][k]
			link.position = p
			var along: Vector3 = p - before
			if along.length() > 0.01:
				link.quaternion = Quaternion(Vector3.UP, along.normalized())
			before = p
	_blink -= delta
	if _blink < -0.15:
		_blink = randf_range(2.0, 5.0)
	for eye in _eyes:
		eye.scale.y = 0.1 if _blink < 0.0 or _hurt > 0.6 else 1.0
	_hurt = maxf(_hurt - delta * 1.4, 0.0)
	var mood: Color = Color(0.3, 0.04, 0.05) if furious else Color(0.02, 0.16, 0.17)
	_skin.emission = mood.lerp(Color(1.0, 0.3, 0.2), _hurt)
	_skin.emission_energy_multiplier = 0.7 + _hurt * 2.0
	_lamp.light_color = Color(1.0, 0.35, 0.25) if furious else Color(0.3, 1.0, 0.8)
