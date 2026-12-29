extends Node3D
## The secret vault and the pig who guards it: Captain Oinkbeard. Hidden far above the clouds until someone gets in.

const Kit := preload("res://scripts/kit.gd")

const FLOOR_Y: float = 150.0
const RADIUS: float = 18.0
const WAVE_SPEED: float = 7.5
const JUMP_TIME: float = 1.3

var open: bool = false
var angry: bool = false
var face_toward: Vector3 = Vector3.ZERO
var waves: Array[Dictionary] = []  # radius, ring

var _pig: Node3D
var _cracks: Array[Node3D] = []
var _shards: Array[Node3D] = []
var _whole: Node3D
var _burst: GPUParticles3D
var _fountain: GPUParticles3D
var _porcelain: StandardMaterial3D
var _torches: Array[OmniLight3D] = []
var _jump_t: float = -1.0
var _hurt: float = 0.0
var _t: float = 0.0


func _ready() -> void:
	position.y = FLOOR_Y
	_build_cave()
	_build_pig()
	_burst = _coin_spray(90, 1.6, 9.0)
	_fountain = _coin_spray(700, 4.0, 17.0)
	_fountain.one_shot = false
	_fountain.explosiveness = 0.0
	set_open(false)


func set_open(on: bool) -> void:
	open = on
	visible = on
	angry = false
	_jump_t = -1.0
	_hurt = 0.0
	_fountain.emitting = false
	_whole.visible = true
	for crack in _cracks:
		crack.visible = false
	for shard in _shards:
		shard.visible = false
	for wave in waves:
		wave.ring.queue_free()
	waves.clear()


## Where a fishing line catches him: the coin slot on his back.
func hold_point() -> Vector3:
	return _pig.global_position + Vector3(0, 6.5, 0)


func hurt(part: float) -> void:
	_hurt = 1.0
	_burst.restart()
	_burst.emitting = true
	# More cracks the closer he is to breaking.
	for i in _cracks.size():
		_cracks[i].visible = i < int(part * _cracks.size())


func figure() -> Node3D:
	return _pig


func leap() -> void:
	_jump_t = 0.0


func smash() -> void:
	_whole.visible = false
	_fountain.emitting = true
	for i in _shards.size():
		var shard: Node3D = _shards[i]
		var a: float = TAU * i / _shards.size()
		shard.visible = true
		shard.position = Vector3(sin(a) * 2.5, 4.0 + 2.0 * float(i % 3), cos(a) * 2.5)
		var tw: Tween = create_tween()
		tw.set_parallel(true)
		var far: Vector3 = Vector3(sin(a) * randf_range(9.0, 15.0), 0.3, cos(a) * randf_range(9.0, 15.0))
		tw.tween_property(shard, "position:x", far.x, 1.3)
		tw.tween_property(shard, "position:z", far.z, 1.3)
		tw.tween_property(shard, "position:y", 0.4, 1.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_property(shard, "rotation", Vector3(randf() * 9.0, randf() * 9.0, randf() * 9.0), 1.3)


func tick(delta: float) -> void:
	if not open:
		return
	_t += delta
	for i in _torches.size():
		_torches[i].light_energy = 3.0 + sin(_t * 11.0 + i * 2.0) * 0.5 + sin(_t * 23.0 + i) * 0.3
	_hurt = maxf(_hurt - delta * 1.5, 0.0)
	_porcelain.emission_energy_multiplier = _hurt * 1.2
	if _whole.visible:
		var to: Vector3 = face_toward - global_position
		_pig.rotation.y = lerp_angle(_pig.rotation.y, atan2(-to.x, -to.z), clampf(delta * 1.2, 0.0, 1.0))
		_pig.rotation.z = sin(_t * 38.0) * 0.06 * _hurt + sin(_t * 1.4) * 0.025
		_pig.scale = Vector3.ONE
		_pig.position.y = 0.0
		if _jump_t >= 0.0:
			_jump_t += delta
			var k: float = _jump_t / JUMP_TIME
			if k < 0.45:
				# Crouches first, so there's time to see it coming.
				var squat: float = sin(k / 0.45 * PI * 0.5) * 0.2
				_pig.scale = Vector3(1.0 + squat * 0.5, 1.0 - squat, 1.0 + squat * 0.5)
			elif k < 1.0:
				_pig.position.y = sin((k - 0.45) / 0.55 * PI) * 5.0
			else:
				_jump_t = -1.0
				_start_wave()
	for i in range(waves.size() - 1, -1, -1):
		var w: Dictionary = waves[i]
		w.radius += WAVE_SPEED * delta
		w.ring.scale = Vector3(w.radius, 1.0 + sin(w.radius * 2.0) * 0.2, w.radius)
		if w.radius > RADIUS:
			w.ring.queue_free()
			waves.remove_at(i)


func _start_wave() -> void:
	var hoop: MeshInstance3D = Kit.add(self, Kit.ring(0.93, 1.0), Color(1.0, 0.75, 0.2), Vector3(0, 0.25, 0), 3.0)
	Kit.no_shadow(hoop)
	hoop.scale = Vector3(5.0, 1.0, 5.0)
	waves.append({"radius": 5.0, "ring": hoop})


func _coin_spray(amount: int, life: float, speed: float) -> GPUParticles3D:
	var p: GPUParticles3D = Kit.particles(amount, life, Color(1, 1, 1), 0.3, Vector3(1.5, 0.5, 1.5), Vector2(speed * 0.5, speed), Vector3(0, -12.0, 0), 0.0)
	var pm: ParticleProcessMaterial = p.process_material
	pm.color_ramp = null
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	var coin: CylinderMesh = Kit.tube(0.2, 0.2, 0.05)
	coin.radial_segments = 10
	coin.material = Kit.material(Color(1.0, 0.8, 0.25), 0.5, 0.25)
	p.draw_pass_1 = coin
	p.one_shot = true
	p.explosiveness = 0.9
	p.emitting = false
	add_child(p)
	p.position.y = 6.5
	return p


func _build_cave() -> void:
	var dome_mat: StandardMaterial3D = StandardMaterial3D.new()
	dome_mat.albedo_color = Color(0.09, 0.05, 0.1)
	dome_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dome_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	dome_mat.disable_fog = true
	Kit.no_shadow(Kit.add_mat(self, Kit.ball(52.0), dome_mat, Vector3(0, 6.0, 0)))
	Kit.add(self, Kit.tube(RADIUS + 1.0, RADIUS - 4.0, 5.0), Color(0.33, 0.23, 0.2), Vector3(0, -2.5, 0))
	Kit.add(self, Kit.tube(RADIUS - 0.6, RADIUS - 0.6, 0.08), Color(0.95, 0.72, 0.25), Vector3(0, 0.0, 0), 0.12)
	var ground: StaticBody3D = StaticBody3D.new()
	ground.collision_layer = 1
	ground.collision_mask = 0
	add_child(ground)
	var slab: CylinderShape3D = CylinderShape3D.new()
	slab.radius = RADIUS + 1.0
	slab.height = 4.0
	var under: CollisionShape3D = CollisionShape3D.new()
	under.shape = slab
	ground.add_child(under)
	under.position.y = -1.96
	var belly: CylinderShape3D = CylinderShape3D.new()
	belly.radius = 4.6
	belly.height = 8.0
	var block: CollisionShape3D = CollisionShape3D.new()
	block.shape = belly
	ground.add_child(block)
	block.position.y = 4.0
	# Loose coins everywhere, and heaps of them round the edge.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 99
	var coin: CylinderMesh = Kit.tube(0.19, 0.19, 0.05)
	coin.radial_segments = 10
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = coin
	mm.instance_count = 2600
	for i in mm.instance_count:
		var a: float = rng.randf() * TAU
		var r: float = sqrt(rng.randf()) * (RADIUS + 0.5)
		var lift: float = maxf(r - 14.5, 0.0) * rng.randf() * 0.7
		var tip: Basis = Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5)))
		mm.set_instance_transform(i, Transform3D(tip, Vector3(sin(a) * r, 0.07 + lift, cos(a) * r)))
	var scatter: MultiMeshInstance3D = MultiMeshInstance3D.new()
	scatter.multimesh = mm
	scatter.material_override = Kit.material(Color(1.0, 0.8, 0.25), 0.3, 0.25)
	add_child(scatter)
	for i in 16:
		var a2: float = TAU * i / 16.0
		var out: Vector3 = Vector3(sin(a2), 0, cos(a2))
		var tall: float = rng.randf_range(1.6, 4.2)
		var heap: MeshInstance3D = Kit.add(self, Kit.lathe([Vector2(2.9, -0.3), Vector2(2.1, tall * 0.35), Vector2(1.0, tall * 0.8), Vector2(0.05, tall)], 18, 0.06), Color(0.98, 0.74, 0.22), out * (RADIUS + 1.2), 0.18)
		heap.rotation.y = rng.randf() * TAU
		if i % 4 == 0:
			_build_chest(out * (RADIUS - 1.0), a2)
		if i % 3 == 1:
			# Ribs of the ships he's sunk.
			for side: float in [-1.0, 1.0]:
				var rib: MeshInstance3D = Kit.add(self, Kit.tube(0.1, 0.35, 9.0), Color(0.3, 0.2, 0.15), out * (RADIUS + 3.5) + Vector3(cos(a2), 0, -sin(a2)) * 1.6 * side + Vector3(0, 4.0, 0))
				rib.rotation = Vector3(cos(a2) * 0.3, 0, -sin(a2) * 0.3)
	for i in 6:
		var a3: float = TAU * i / 6.0 + 0.3
		var post: Vector3 = Vector3(sin(a3) * (RADIUS - 0.4), 0, cos(a3) * (RADIUS - 0.4))
		Kit.add(self, Kit.tube(0.08, 0.12, 3.0), Color(0.3, 0.2, 0.15), post + Vector3(0, 1.5, 0))
		var flame: GPUParticles3D = Kit.particles(18, 0.7, Color(1.0, 0.5, 0.15, 0.85), 0.5, Vector3(0.12, 0.05, 0.12), Vector2(0.8, 1.5), Vector3(0, 1.0, 0), 2.6)
		add_child(flame)
		flame.position = post + Vector3(0, 3.1, 0)
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.68, 0.32)
		lamp.omni_range = 19.0
		add_child(lamp)
		lamp.position = post + Vector3(0, 3.6, 0)
		_torches.append(lamp)


func _build_chest(at: Vector3, turn: float) -> void:
	var chest: Node3D = Node3D.new()
	add_child(chest)
	chest.position = at
	chest.rotation.y = turn
	Kit.add(chest, Kit.box(Vector3(1.8, 0.9, 1.1)), Color(0.45, 0.26, 0.15), Vector3(0, 0.45, 0))
	Kit.add(chest, Kit.box(Vector3(1.6, 0.25, 0.9)), Color(1.0, 0.8, 0.25), Vector3(0, 0.95, 0), 0.6)
	var lid: MeshInstance3D = Kit.add(chest, Kit.box(Vector3(1.8, 0.2, 1.1)), Color(0.52, 0.3, 0.17), Vector3(0, 1.4, 0.65))
	lid.rotation.x = -1.2


func _build_pig() -> void:
	var pink: Color = Color(1.0, 0.56, 0.66)
	_porcelain = Kit.material(pink, 0.0, 0.12)
	_porcelain.metallic_specular = 0.9
	_porcelain.clearcoat_enabled = true
	_porcelain.clearcoat = 1.0
	_porcelain.emission_enabled = true
	_porcelain.emission = Color(1.0, 0.35, 0.3)
	_porcelain.emission_energy_multiplier = 0.0
	_pig = Node3D.new()
	add_child(_pig)
	_whole = Node3D.new()
	_pig.add_child(_whole)
	var body: MeshInstance3D = Kit.add_mat(_whole, Kit.ball(4.0), _porcelain, Vector3(0, 4.3, 0.4))
	body.scale = Vector3(1.0, 0.92, 1.18)
	var head: MeshInstance3D = Kit.add_mat(_whole, Kit.ball(2.5), _porcelain, Vector3(0, 5.0, -3.6))
	head.scale = Vector3(1.05, 1.0, 0.95)
	var snout: MeshInstance3D = Kit.add(_whole, Kit.tube(1.05, 1.2, 1.1), pink.darkened(0.12), Vector3(0, 4.6, -6.0))
	snout.rotation.x = PI * 0.5
	for side: float in [-1.0, 1.0]:
		var nostril: MeshInstance3D = Kit.add(_whole, Kit.ball(0.27), Color(0.35, 0.1, 0.16), Vector3(0.42 * side, 4.65, -6.5))
		nostril.scale = Vector3(0.8, 1.2, 0.5)
		var ear: MeshInstance3D = Kit.add_mat(_whole, Kit.tube(0.05, 0.85, 1.6), _porcelain, Vector3(1.75 * side, 7.0, -3.2))
		ear.rotation = Vector3(-0.35, 0, -0.55 * side)
		Kit.add(_whole, Kit.ball(0.5), Color(1.0, 0.4, 0.5), Vector3(1.75 * side, 4.4, -5.2)).scale = Vector3(1, 0.7, 0.5)
		# Tusks, one of them gold.
		var tusk: MeshInstance3D = Kit.add(_whole, Kit.tube(0.02, 0.2, 0.9), Color(1.0, 0.8, 0.25) if side > 0.0 else Color(1.0, 0.97, 0.88), Vector3(0.95 * side, 3.95, -5.8), 0.5 if side > 0.0 else 0.0)
		tusk.rotation.z = -0.35 * side
	# One good eye, one patch.
	Kit.add(_whole, Kit.ball(0.55), Color(1, 1, 1), Vector3(-1.0, 5.75, -5.45))
	Kit.add(_whole, Kit.ball(0.3), Color(0.05, 0.03, 0.05), Vector3(-1.05, 5.7, -5.88))
	var brow: MeshInstance3D = Kit.add(_whole, Kit.box(Vector3(1.4, 0.28, 0.4)), Color(0.2, 0.1, 0.08), Vector3(-1.0, 6.45, -5.5))
	brow.rotation.z = -0.35
	var patch: MeshInstance3D = Kit.add(_whole, Kit.ball(0.72), Color(0.07, 0.06, 0.08), Vector3(1.0, 5.75, -5.35))
	patch.scale = Vector3(1, 1, 0.55)
	var strap: MeshInstance3D = Kit.add(_whole, Kit.ring(2.5, 2.66), Color(0.07, 0.06, 0.08), Vector3(0, 5.85, -3.6))
	strap.rotation = Vector3(0.05, 0, 0.32)
	strap.scale = Vector3(1.05, 1.6, 0.97)
	# The beard he's named for.
	for i in 9:
		var a: float = lerpf(-0.95, 0.95, i / 8.0)
		var lock: MeshInstance3D = Kit.add(_whole, Kit.tube(0.42, 0.06, 2.2 - absf(a) * 0.7), Color(0.16, 0.09, 0.07), Vector3(sin(a) * 1.75, 2.75 + absf(a) * 0.5, -4.5 - cos(a) * 0.9))
		lock.rotation = Vector3(0.15, 0, a * 0.45)
	# Tricorn hat with a gold trim and a skull.
	var felt: Color = Color(0.1, 0.08, 0.13)
	var brim: MeshInstance3D = Kit.add(_whole, Kit.lathe([Vector2(1.7, 0.0), Vector2(3.1, 0.55), Vector2(3.15, 0.7), Vector2(1.7, 0.25)], 3), felt, Vector3(0, 7.15, -3.5))
	brim.rotation.y = PI
	Kit.add(_whole, Kit.lathe([Vector2(1.75, 0), Vector2(1.6, 0.9), Vector2(1.0, 1.5), Vector2(0.05, 1.6)]), felt, Vector3(0, 7.2, -3.5))
	Kit.add(_whole, Kit.ring(1.6, 1.85), Color(1.0, 0.8, 0.25), Vector3(0, 7.4, -3.5), 0.4)
	Kit.add(_whole, Kit.ball(0.48), Color(0.98, 0.96, 0.9), Vector3(0, 8.05, -5.05))
	Kit.add(_whole, Kit.box(Vector3(0.45, 0.3, 0.3)), Color(0.98, 0.96, 0.9), Vector3(0, 7.65, -5.1))
	for side: float in [-1.0, 1.0]:
		Kit.add(_whole, Kit.ball(0.13), Color(0.05, 0.04, 0.06), Vector3(0.18 * side, 8.08, -5.48))
		# Front trotters, then a back one and a peg.
		Kit.add_mat(_whole, Kit.tube(0.95, 0.8, 1.9), _porcelain, Vector3(1.9 * side, 0.95, -1.9))
		Kit.add(_whole, Kit.tube(0.82, 0.86, 0.45), Color(0.4, 0.18, 0.22), Vector3(1.9 * side, 0.22, -1.9))
	Kit.add_mat(_whole, Kit.tube(0.95, 0.8, 1.9), _porcelain, Vector3(-1.9, 0.95, 2.8))
	Kit.add(_whole, Kit.tube(0.4, 0.22, 2.0), Color(0.5, 0.33, 0.2), Vector3(1.9, 0.95, 2.8))
	# Coin slot and a coin forever on its way in.
	Kit.add(_whole, Kit.box(Vector3(0.35, 0.2, 2.3)), Color(0.2, 0.06, 0.1), Vector3(0, 7.92, 0.8))
	var stuck: MeshInstance3D = Kit.add(_whole, Kit.tube(0.9, 0.9, 0.16), Color(1.0, 0.8, 0.25), Vector3(0, 8.4, 0.8), 0.7)
	stuck.rotation.z = PI * 0.5
	# Curly tail.
	for i in 14:
		var k: float = i / 13.0
		Kit.add_mat(_whole, Kit.ball(0.22 - k * 0.08), _porcelain, Vector3(cos(k * 12.0) * 0.45, 4.8 + sin(k * 12.0) * 0.45, 5.1 + k * 1.3))
	for i in 9:
		var a2: float = i * 2.4
		var crack: Node3D = Node3D.new()
		_whole.add_child(crack)
		var dir: Vector3 = Vector3(sin(a2) * 0.85, 0.25 + 0.06 * i, cos(a2) * 0.85).normalized()
		crack.position = Vector3(0, 4.3, 0.4) + dir * Vector3(4.03, 3.71, 4.75)
		crack.quaternion = Quaternion(Vector3.UP, dir)
		var last: Vector3 = Vector3.ZERO
		for k in 5:
			var next: Vector3 = last + Vector3(0.45 + 0.1 * k, 0, 0.45 if k % 2 == 0 else -0.4)
			var seam: MeshInstance3D = Kit.add(crack, Kit.box(Vector3(0.1, 0.08, last.distance_to(next) + 0.08)), Color(1.0, 0.85, 0.35), (last + next) * 0.5 - Vector3(1.2, 0, 0), 1.6)
			seam.rotation.y = atan2(next.x - last.x, next.z - last.z)
			last = next
		_cracks.append(crack)
	for i in 14:
		var shard: MeshInstance3D = Kit.add_mat(self, Kit.lathe([Vector2(1.3, 0), Vector2(1.1, 0.3), Vector2(0.1, 0.5)], 5), _porcelain, Vector3.ZERO)
		shard.scale = Vector3.ONE * (0.7 + 0.12 * float(i % 5))
		_shards.append(shard)
