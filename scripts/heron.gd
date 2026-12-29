extends Node3D
## The Night Heron: as tall as a lighthouse, with eyes like two moons. It wades, it aims, it strikes, and its beak gets stuck.
## Everything here is in world space. The game says where to stand and what to strike.

const Kit := preload("res://scripts/kit.gd")

const TALL: float = 13.0
const BEAK: float = 5.2
const LINKS: int = 18

var here: bool = false
var stand: Vector3 = Vector3(0, 0, 38)
var aim: Vector3 = Vector3.ZERO
var poised: bool = false  # drawing its head back
var down: bool = false  # beak in the ground
var furious: bool = false
var ground: Callable  # (x, z) -> height
var on_step: Callable  # (where a foot landed)

var _torso: Node3D
var _head: Node3D
var _wings: Array[Node3D] = []
var _links: Array[MeshInstance3D] = []
var _legs: Array[Dictionary] = []  # foot, from, to, t, thigh, shin, claw
var _eyes: Array[Node3D] = []
var _skin: StandardMaterial3D
var _k: float = 0.0  # 0 gone, 1 standing here
var _hit: float = 0.0  # 0 head up, 1 beak down
var _hurt: float = 0.0
var _blink: float = 3.0
var _t: float = 0.0


func _ready() -> void:
	var night: Color = Color(0.16, 0.2, 0.38)
	var pale: Color = Color(0.72, 0.78, 0.92)
	_skin = Kit.material(night, 0.0, 0.6)
	_skin.rim = 0.8
	_skin.emission_enabled = true
	_skin.emission = Color(0.08, 0.1, 0.24)
	_skin.emission_energy_multiplier = 0.7
	_torso = Node3D.new()
	add_child(_torso)
	var body: MeshInstance3D = Kit.add_mat(_torso, Kit.ball(2.6), _skin, Vector3.ZERO)
	body.scale = Vector3(0.95, 0.95, 1.75)
	var chest: MeshInstance3D = Kit.add(_torso, Kit.ball(1.9), pale, Vector3(0, -0.5, -2.2))
	chest.scale = Vector3(0.85, 1.0, 1.1)
	# Long breast plumes and a stubby tail.
	for i in 5:
		var x: float = (i - 2) * 0.5
		Kit.fin(_torso, [Vector3(x - 0.25, -1.2, -3.0), Vector3(x + 0.25, -1.2, -3.0), Vector3(x, -4.2 + absf(x), -2.4)], pale)
	Kit.fin(_torso, [Vector3(-1.2, 0.3, 3.4), Vector3(1.2, 0.3, 3.4), Vector3(0.9, -0.6, 7.0), Vector3(-0.9, -0.6, 7.0)], night.darkened(0.25))
	for side: float in [-1.0, 1.0]:
		var wing: Node3D = Node3D.new()
		_torso.add_child(wing)
		wing.position = Vector3(2.1 * side, 1.2, -1.0)
		Kit.fin(wing, [Vector3.ZERO, Vector3(5.0 * side, 0.6, -1.6), Vector3(11.0 * side, 0.2, 0.4), Vector3(12.5 * side, -0.1, 3.0), Vector3(8.0 * side, 0, 4.2), Vector3(4.0 * side, 0, 4.8), Vector3(0, 0, 4.4)], night.lightened(0.08))
		Kit.fin(wing, [Vector3(7.0 * side, 0.12, 1.2), Vector3(12.4 * side, -0.02, 2.9), Vector3(8.0 * side, 0.08, 4.1), Vector3(4.0 * side, 0.08, 4.6)], night.darkened(0.45))
		_wings.append(wing)
	for i in LINKS:
		var f: float = i / float(LINKS - 1)
		var link: MeshInstance3D = Kit.add_mat(self, Kit.ball(lerpf(1.15, 0.62, f)), _skin, Vector3.ZERO)
		_links.append(link)
	_build_head(night, pale)
	for side: float in [-1.0, 1.0]:
		var stick: Color = Color(0.85, 0.6, 0.28)
		var leg: Dictionary = {"side": side, "foot": Vector3.ZERO, "from": Vector3.ZERO, "to": Vector3.ZERO, "t": 1.0}
		leg.thigh = Kit.add(self, Kit.tube(0.42, 0.22, 1.0), stick.darkened(0.15), Vector3.ZERO)
		leg.shin = Kit.add(self, Kit.tube(0.2, 0.17, 1.0), stick, Vector3.ZERO)
		leg.knee = Kit.add(self, Kit.ball(0.34), stick.darkened(0.1), Vector3.ZERO)
		var claw: Node3D = Node3D.new()
		add_child(claw)
		for i in 4:
			var a: float = [-0.55, 0.0, 0.55, PI][i]
			var toe: MeshInstance3D = Kit.add(claw, Kit.tube(0.05, 0.15, 1.7), stick, Vector3(sin(a) * 0.8, 0.12, -cos(a) * 0.8))
			toe.rotation = Vector3(-PI * 0.5, -a, 0)
		leg.claw = claw
		_legs.append(leg)
	visible = false


func _build_head(night: Color, pale: Color) -> void:
	_head = Node3D.new()
	add_child(_head)
	var skull: MeshInstance3D = Kit.add_mat(_head, Kit.ball(1.05), _skin, Vector3.ZERO)
	skull.scale = Vector3(0.9, 0.9, 1.25)
	var cheek: MeshInstance3D = Kit.add(_head, Kit.ball(0.8), pale, Vector3(0, -0.35, -0.25))
	cheek.scale = Vector3(0.95, 0.7, 1.2)
	var gold: Color = Color(1.0, 0.72, 0.25)
	for part: Array in [[0.12, gold, 0.38], [-0.14, gold.darkened(0.25), 0.32]]:
		var bill: MeshInstance3D = Kit.add(_head, Kit.tube(0.02, part[2], BEAK - 0.6), part[1], Vector3(0, part[0], -0.8 - (BEAK - 0.6) * 0.5), 0.15)
		bill.rotation.x = -PI * 0.5
	# Two long feathers trail from the crown.
	for side: float in [-1.0, 1.0]:
		Kit.fin(_head, [Vector3(0.15 * side, 0.8, 0.2), Vector3(0.4 * side, 0.95, 0.4), Vector3(0.9 * side, 0.5, 5.4)], night.darkened(0.4))
		var eye: Node3D = Node3D.new()
		_head.add_child(eye)
		eye.position = Vector3(0.78 * side, 0.3, -0.55)
		Kit.no_shadow(Kit.add(eye, Kit.ball(0.5), Color(0.93, 0.96, 1.0), Vector3.ZERO, 3.2))
		Kit.no_shadow(Kit.add(eye, Kit.ball(0.2), Color(0.03, 0.03, 0.08), Vector3(0.36 * side, 0, -0.12)))
		_eyes.append(eye)
	var glow: OmniLight3D = OmniLight3D.new()
	glow.light_color = Color(0.8, 0.88, 1.0)
	glow.light_energy = 3.0
	glow.omni_range = 16.0
	_head.add_child(glow)


func torso() -> Node3D:
	return _torso


## Where a fishing line catches: just behind the beak.
func hold_point() -> Vector3:
	return _head.global_position


func hurt() -> void:
	_hurt = 1.0


func _process(delta: float) -> void:
	_t += delta
	_k = move_toward(_k, 1.0 if here else 0.0, delta * (0.5 if here else 0.38))
	visible = _k > 0.02
	if not visible:
		# Wait offstage, right above where it's wanted next.
		_torso.position = Vector3(stand.x, TALL + 60.0, stand.z)
		return
	_hurt = maxf(_hurt - delta * 1.3, 0.0)
	_skin.emission = Color(0.08, 0.1, 0.24).lerp(Color(1.0, 0.3, 0.3), _hurt)
	_skin.emission_energy_multiplier = 0.7 + _hurt * 2.0
	_pose_body(delta)
	_pose_head(delta)
	_pose_legs(delta)
	_blink -= delta
	if _blink < -0.18:
		_blink = randf_range(2.0, 5.0)
	for eye in _eyes:
		eye.scale.y = 0.08 if _blink < 0.0 or _hurt > 0.6 else 1.0


func _pose_body(delta: float) -> void:
	var settled: float = smoothstep(0.0, 1.0, _k)
	var goal: Vector3 = Vector3(stand.x, TALL + (1.0 - settled) * 60.0 + sin(_t * 0.9) * 0.3 - _hit * 2.2, stand.z)
	_torso.position.x = lerpf(_torso.position.x, goal.x, clampf(delta * 1.6, 0.0, 1.0))
	_torso.position.z = lerpf(_torso.position.z, goal.z, clampf(delta * 1.6, 0.0, 1.0))
	_torso.position.y = goal.y
	var look: Vector3 = (aim if poised or down else Vector3.ZERO) - _torso.position
	if Vector2(look.x, look.z).length() > 1.0:
		_torso.rotation.y = lerp_angle(_torso.rotation.y, atan2(-look.x, -look.z), clampf(delta * 2.5, 0.0, 1.0))
	_torso.rotation.x = lerpf(_torso.rotation.x, 0.25 - _hit * 0.55, clampf(delta * 4.0, 0.0, 1.0))
	_torso.rotation.z = sin(_t * 38.0) * 0.05 * _hurt
	# Folded against its sides, or beating while it flies or fights to get loose.
	var spread: float = maxf(1.0 - settled, _hurt * 0.8)
	for i in 2:
		var side: float = -1.0 if i == 0 else 1.0
		var flap: float = sin(_t * (5.0 if furious else 3.6)) * 0.55 * spread
		_wings[i].rotation = Vector3(0, -side * lerpf(1.35, 0.0, spread), side * lerpf(-0.35, 0.15 + flap, spread))


func _pose_head(delta: float) -> void:
	_hit = move_toward(_hit, 1.0 if down else 0.0, delta * (5.5 if down else 1.1))
	var ahead: Vector3 = Vector3(0, 0, -1).rotated(Vector3.UP, _torso.rotation.y)
	var root: Vector3 = _torso.position + ahead * 3.6 + Vector3(0, 1.2, 0)
	var rest: Vector3 = root + ahead * (1.0 if poised else 3.6) + Vector3(0, 8.6 if poised else 6.6 + sin(_t * 1.1) * 0.4, 0)
	var toward: Vector3 = (aim - root).normalized()
	var stab: Vector3 = (toward * 0.6 + Vector3(0, -0.8, 0)).normalized()
	var low: Vector3 = aim + Vector3(0, -0.35, 0) - stab * BEAK
	low += Vector3(sin(_t * 23.0), 0, cos(_t * 19.0)) * 0.1 * (1.0 + _hurt * 4.0)
	var k: float = _hit * _hit * (3.0 - 2.0 * _hit)
	var at: Vector3 = rest.lerp(low, k)
	var gaze: Vector3 = (ahead + Vector3(0, -0.25, 0)).normalized()
	if poised:
		gaze = (aim - rest).normalized()
	var way: Vector3 = gaze.lerp(stab, k).normalized()
	_head.position = _head.position.lerp(at, clampf(delta * (4.0 + 30.0 * k), 0.0, 1.0))
	if absf(way.y) < 0.98:
		_head.basis = _head.basis.orthonormalized().slerp(Basis.looking_at(way, Vector3.UP), clampf(delta * 9.0, 0.0, 1.0))
	# The neck: out of the chest, up, over, and down to the back of the skull.
	var tip: Vector3 = _head.position + _head.basis.z * 0.9
	var bend_a: Vector3 = root + ahead * 3.0 + Vector3(0, 4.5 + 3.0 * k, 0)
	var bend_b: Vector3 = tip + _head.basis.z * 3.6
	for i in LINKS:
		var f: float = i / float(LINKS - 1)
		_links[i].position = root.bezier_interpolate(bend_a, bend_b, tip, f)


func _pose_legs(delta: float) -> void:
	var out: Vector3 = Vector3(1, 0, 0).rotated(Vector3.UP, _torso.rotation.y)
	var back: Vector3 = Vector3(0, 0, 1).rotated(Vector3.UP, _torso.rotation.y)
	var flying: float = 1.0 - smoothstep(0.75, 1.0, _k)
	for i in 2:
		var leg: Dictionary = _legs[i]
		var hip: Vector3 = _torso.position + out * 1.0 * leg.side + Vector3(0, -1.6, 0) + back * 0.4
		var spot: Vector3 = Vector3(hip.x, 0, hip.z) + out * 0.7 * leg.side
		var other: Dictionary = _legs[1 - i]
		if flying > 0.0:
			leg.foot = spot
			leg.t = 1.0
		elif leg.t >= 1.0 and other.t >= 1.0:
			var gap: Vector2 = Vector2(spot.x - leg.foot.x, spot.z - leg.foot.z)
			if gap.length() > 3.4:
				leg.from = leg.foot
				leg.to = spot + Vector3(gap.x, 0, gap.y).normalized() * 2.4
				leg.t = 0.0
		if leg.t < 1.0:
			leg.t = minf(leg.t + delta * 2.6, 1.0)
			leg.foot = leg.from.lerp(leg.to, leg.t)
			if leg.t >= 1.0 and on_step.is_valid():
				on_step.call(leg.foot)
		var base: float = -4.0
		if ground.is_valid():
			base = maxf(float(ground.call(leg.foot.x, leg.foot.z)), -4.0)
		var foot: Vector3 = leg.foot
		foot.y = base + sin(leg.t * PI) * 4.5 * float(leg.t < 1.0)
		# In the air they trail behind.
		foot = foot.lerp(hip + back * 8.0 + Vector3(0, -3.0, 0), flying)
		var knee: Vector3 = (hip + foot) * 0.5 + back * 1.8 * (1.0 - flying)
		_stretch(leg.thigh, knee, hip)
		_stretch(leg.shin, foot, knee)
		leg.knee.position = knee
		leg.claw.position = foot
		leg.claw.rotation.y = _torso.rotation.y


## Lays a one-metre tube between two points.
func _stretch(bone: MeshInstance3D, low: Vector3, high: Vector3) -> void:
	var span: Vector3 = high - low
	var long: float = maxf(span.length(), 0.01)
	bone.position = (low + high) * 0.5
	if span.normalized().y > -0.99:
		bone.quaternion = Quaternion(Vector3.UP, span / long)
	bone.scale = Vector3(1, long, 1)
