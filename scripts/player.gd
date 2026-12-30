extends CharacterBody3D
## One angler. The owner moves it; everyone else sees a smoothed copy.

const Ship := preload("res://scripts/ship.gd")
const Kit := preload("res://scripts/kit.gd")
const Looks := preload("res://scripts/looks.gd")

const WALK: float = 5.4
const SPRINT: float = 8.0
const SWIM: float = 3.2
const JUMP: float = 7.0
const GRAVITY: float = 18.0
const SENS: float = 0.0025  # scaled by the mouse setting
const HOLD_OFFSET: float = 1.9
const LOCK_RANGE: float = 42.0

## Driver at the back, then bow, then the middle bench.
const SEATS: Array[Vector3] = [Vector3(0, 0.2, 1.3), Vector3(0, 0.2, -0.85), Vector3(-0.36, 0.2, 0.25), Vector3(0.36, 0.2, 0.25)]

## Line modes, shared with game.gd
const LINE_NONE: int = 0
const LINE_WAIT: int = 1
const LINE_FRIEND: int = 2
const LINE_BITE: int = 3
const LINE_FIGHT: int = 4
const LINE_BOSS: int = 5
## Seconds each one-off move takes
const CLIPS: Dictionary = {"cast": 0.5, "hook": 0.45, "reach": 0.5, "eat": 1.5, "hurt": 0.45, "buy": 0.8, "shot": 0.35, "wake": 0.9, "dig": 1.0, "flare": 0.7, "heave": 0.4}

var main: Node3D
var id: int = 0
var title: String = ""
var is_local: bool = false

## What this player's own screen knows about its fishing: idle, charge, waiting, bite, fight, tether
var act: String = "idle"
var charge: float = 0.0
var tension: float = 0.0
var progress: float = 0.0
var surging: bool = false
var fish: int = 0
var helpers: int = 0
var lock_id: int = 0
var can_land: bool = false
var aiming_boss: bool = false
var fuse: float = 0.0
var gull: float = 0.0  # seconds until a thief gull reaches us
var _dodged: bool = false
var _wave_rest: float = 0.0
var seated: bool = false
var diving: bool = false  # swimming freely below the surface
var prey_id: int = 0  # the fish the harpoon is pointing at, or -1 for the shark
var spear_t: float = 0.0  # until the harpoon is loaded
var _bubbles: GPUParticles3D
var _torch: SpotLight3D
var driving: bool = false
var on_ship: bool = false  # aboard something big enough to walk about on
var afoot: bool = false  # aboard, and not at the wheel
var deck_pos: Vector3 = Vector3.ZERO  # where on the ship, measured from the ship
var _net_deck: Vector3 = Vector3.ZERO
var _last_deck: Vector3 = Vector3.ZERO
var resting: int = -1  # which of the ship's seats or bunks this is, or -1
var _lift: float = 0.0  # rising or falling, on deck
var _standing: bool = true
var _went_over: bool = false
var _aboard_t: float = 0.0
var _far_back: float = 0.0  # the camera pulls away at the wheel, 0 to 1
var _boat_yaw: float = 0.0
var fainted: bool = false  # passed out, waiting for a friend
var line_mode: int = LINE_NONE

var cam: Camera3D
var shake: float = 0.0
var _pivot: Node3D
var _boom: SpringArm3D
var _near: float = 0.0  # 0 is behind the player, 1 is looking out of their eyes
var _inside: bool = false  # first person, with nothing going on that needs the whole body
var _torso: Node3D
var _fresh_parts: bool = false
var _pitch: float = -0.15
var _yaw: float = 0.0
var _surge_t: float = 1.0
var _marker: MeshInstance3D

var _body: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _rod: Node3D
var _tip: Node3D
var _coat: Color = Color.WHITE
var _crew_color: Color = Color.WHITE
var _look: Array = []
var _worn: Array[Node3D] = []  # everything dress() can take off again
var _crown: Node3D  # hair that a hat would flatten
var _frame: Vector3 = Vector3.ONE
var _hat: Node3D
var _hat_id: int = -1
var _pet: Node3D
var _pet_id: int = 0
var _pet_t: float = 0.0
var _emote: int = 0  # 1 wave, 2 dance, 3 cheer, 4 sit
var _emote_t: float = 0.0
var _stick: StandardMaterial3D
var _eyes: Array[Node3D] = []
var _tails: Array[Node3D] = []
var _name_tag: Label3D
var _bobber: Node3D
var _line_mesh: ImmediateMesh
var _line_pos: Vector3 = Vector3.ZERO
var _line_target: int = 0
var _prize: Node3D
var _prize_t: float = 0.0
var _prize_size: Vector3 = Vector3.ONE

var _net_pos: Vector3 = Vector3.ZERO
var _net_yaw: float = 0.0
var _send_t: float = 0.0
var _walk_t: float = 0.0
var _last_pos: Vector3 = Vector3.ZERO
var _was_wet: bool = false
var _was_down: bool = true
var _head: Node3D  # everything above the collar, so it can look around
var _crank: Node3D  # the handle on the reel
var _gun: Node3D
var _tool: Node3D
var _snack: Node3D  # the fish in the right hand
var _snack_kind: int = -1
var _tool_id: int = 0
var _tool_t: float = 0.0  # shows the tool a moment longer than its button is held
var _zip_to: Vector3 = Vector3.ZERO
var _zip_t: float = 0.0
var _zip_age: float = 0.0
var _bang: Label3D
var _bang_t: float = 0.0
var _clip: String = ""  # a short one-off move: see CLIPS
var _clip_k: float = 0.0  # 0 at the start of the move, 1 at the end
var _still: float = 0.0  # seconds spent standing about
var _fidget: int = 0
var _fidget_t: float = 0.0
var _hop: float = 1.0  # climbing into a boat, 0 to 1
var _hop_from: Vector3 = Vector3.ZERO
var _squash: float = 0.0
var _blink: float = 2.0
var _ripple_t: float = 0.0


func setup(owner_game: Node3D, player_id: int, player_name: String, color: Color, local: bool) -> void:
	main = owner_game
	id = player_id
	title = player_name
	is_local = local
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.3
	var cs: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.6
	cs.shape = cap
	add_child(cs)
	cs.position.y = 0.8
	_crew_color = color
	_build_look(color)
	dress(Looks.plain(), color)
	if is_local:
		_build_camera()


func teleport(p: Vector3) -> void:
	global_position = p
	_net_pos = p
	_last_pos = p
	velocity = Vector3.ZERO
	diving = false
	_zip_t = 0.0


func look_along(yaw: float) -> void:
	_yaw = yaw
	_pitch = 0.0
	_pivot.rotation = Vector3(_pitch, _yaw, 0)


func net_move(p: Vector3, y: float, aboard: bool = false) -> void:
	if aboard:
		_net_deck = p
	else:
		_net_pos = p
	_net_yaw = y


func set_line(mode: int, p: Vector3, target: int) -> void:
	if mode == LINE_WAIT:
		main.sfx.play("cast", randf_range(0.9, 1.1))
		main.world.splash(p, 0.5)
	elif mode == LINE_BITE:
		main.world.splash(p, 0.9)
	elif mode == LINE_BOSS:
		main.sfx.play("cast", 0.8)
	if mode != LINE_FIGHT or p != Vector3.ZERO:
		_line_pos = p
	line_mode = mode
	_line_target = target
	if mode == LINE_WAIT or mode == LINE_BOSS or mode == LINE_FRIEND:
		act_out("cast")
	elif mode == LINE_FIGHT:
		act_out("hook")
	elif mode == LINE_BITE:
		_bang_t = 1.1


func show_prize(index: int, big: float) -> void:
	if is_instance_valid(_prize):
		_prize.queue_free()
	_prize = Kit.make_fish(index)
	_prize.scale *= big
	_prize_size = _prize.scale
	add_child(_prize)
	_prize.position.y = 2.6
	_prize_t = 2.4
	_clip = ""
	if line_mode != LINE_NONE:
		main.world.splash(_line_pos, 1.4)


## Puts something else in the left hand.
func _carry(id_tool: int) -> void:
	if id_tool == _tool_id:
		return
	_tool_id = id_tool
	_tool_t = 0.0
	if _tool != null:
		_tool.queue_free()
		_tool = null
	if id_tool > 0:
		_tool = Kit.make_tool(id_tool)
		_arm_l.add_child(_tool)
		_tool.position = Vector3(0, -0.48, 0)
		_fresh_parts = true
		_tool.visible = false


func show_tool(seconds: float) -> void:
	_tool_t = seconds


## Which way the body is turned.
func facing() -> float:
	return _body.rotation.y


## Off along the rope.
func zip_along(at: Vector3) -> void:
	_zip_to = at + Vector3(0, 0.25, 0)
	_zip_t = global_position.distance_to(at) / 19.0 + 0.5
	_zip_age = 0.0


## Reels you in until you arrive or bump into something. Returns false once it's over.
func _zip(delta: float) -> bool:
	_zip_t -= delta
	_zip_age += delta
	var way: Vector3 = _zip_to - global_position
	var stuck: bool = _zip_age > 0.3 and get_real_velocity().length() < 3.5
	if _zip_t <= 0.0 or way.length() < 1.6 or stuck or fainted:
		_zip_t = 0.0
		# A little hop at the end, to clear the edge.
		velocity = Vector3(velocity.x * 0.3, 5.5 if not under() else 0.0, velocity.z * 0.3)
		return false
	velocity = velocity.lerp(way.normalized() * 19.0, clampf(delta * 10.0, 0.0, 1.0))
	move_and_slide()
	_body.rotation.y = lerp_angle(_body.rotation.y, atan2(-way.x, -way.z), clampf(delta * 12.0, 0.0, 1.0))
	return true


func yank(v: Vector3) -> void:
	_zip_t = 0.0
	velocity = v
	shake = 0.5


# ------------------------------------------------------------------ look

func _build_look(color: Color) -> void:
	_body = Node3D.new()
	add_child(_body)
	# Clothes, face and hair hang on these, and get swapped in dress().
	_head = Node3D.new()
	_body.add_child(_head)
	_head.position.y = 1.3
	_arm_l = _joint(Vector3(-0.38, 1.12, 0))
	_arm_r = _joint(Vector3(0.38, 1.12, 0))
	_leg_l = _joint(Vector3(-0.17, 0.45, 0))
	_leg_r = _joint(Vector3(0.17, 0.45, 0))
	# Creel on the back. Tails poke out as it fills.
	Kit.add(_body, Kit.lathe([Vector2(0.18, 0), Vector2(0.25, 0.12), Vector2(0.24, 0.42), Vector2(0.2, 0.44)], 14), Color(0.62, 0.43, 0.26), Vector3(0, 0.62, 0.42))
	for i in 5:
		var tail: Node3D = Kit.make_fish([2, 4, 6, 3, 8][i])
		_body.add_child(tail)
		tail.scale *= 0.42
		tail.position = Vector3(-0.14 + 0.07 * i, 1.1, 0.4 + 0.05 * float(i % 2))
		tail.rotation = Vector3(PI * 0.5, 0.4 * i, 0.2 * (i - 2))
		tail.visible = false
		_tails.append(tail)
	_rod = Node3D.new()
	_body.add_child(_rod)
	_rod.position = Vector3(0.4, 0.92, -0.42)
	_rod.rotation.x = -0.75
	Kit.add(_rod, Kit.tube(0.028, 0.032, 0.5), Color(0.75, 0.52, 0.34), Vector3(0, 0.05, 0))
	_stick = Kit.add(_rod, Kit.tube(0.008, 0.022, 2.1), Color(0.72, 0.58, 0.32), Vector3(0, 1.25, 0)).material_override
	for i in 4:
		Kit.add(_rod, Kit.ring(0.02, 0.035), Color(0.9, 0.75, 0.4), Vector3(0, 0.8 + i * 0.45, -0.03)).rotation.x = PI * 0.5
	var reel: MeshInstance3D = Kit.add(_rod, Kit.tube(0.09, 0.09, 0.09), Color(0.85, 0.65, 0.3), Vector3(0, 0.32, 0.09))
	reel.rotation.z = PI * 0.5
	_crank = Node3D.new()
	_rod.add_child(_crank)
	_crank.position = Vector3(-0.08, 0.32, 0.09)
	Kit.add(_crank, Kit.box(Vector3(0.02, 0.16, 0.025)), Color(0.8, 0.82, 0.88), Vector3(0, 0.06, 0))
	Kit.add(_crank, Kit.ball(0.03), Color(0.75, 0.25, 0.2), Vector3(-0.03, 0.13, 0))
	# The harpoon gun lies along the right arm.
	_gun = Node3D.new()
	_arm_r.add_child(_gun)
	_gun.position = Vector3(0, -0.52, -0.06)
	Kit.add(_gun, Kit.tube(0.035, 0.035, 0.7), Color(0.35, 0.4, 0.48), Vector3(0, -0.2, 0))
	Kit.add(_gun, Kit.box(Vector3(0.07, 0.24, 0.12)), Color(0.85, 0.3, 0.25), Vector3(0, 0.08, 0.02))
	Kit.add(_gun, Kit.tube(0.05, 0.0, 0.18), Color(0.9, 0.94, 1.0), Vector3(0, -0.62, 0), 0.2)
	_gun.visible = false
	_bang = Label3D.new()
	_bang.text = "!"
	_bang.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bang.font_size = 160
	_bang.outline_size = 40
	_bang.pixel_size = 0.006
	_bang.modulate = Color(1.0, 0.85, 0.3)
	add_child(_bang)
	_bang.visible = false
	_tip = Node3D.new()
	_rod.add_child(_tip)
	_tip.position.y = 2.3

	_name_tag = Label3D.new()
	_name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_tag.font_size = 48
	_name_tag.outline_size = 14
	_name_tag.pixel_size = 0.006
	_name_tag.modulate = color.lightened(0.45)
	add_child(_name_tag)
	_name_tag.position.y = 2.4
	_name_tag.visible = not is_local

	_bubbles = Kit.particles(16, 2.2, Color(0.85, 1.0, 1.0, 0.7), 0.14, Vector3(0.15, 0.1, 0.15), Vector2(0.5, 1.2), Vector3(0, 1.6, 0), 1.0)
	add_child(_bubbles)
	_bubbles.position.y = 1.5
	_bubbles.emitting = false
	_bobber = Node3D.new()
	add_child(_bobber)
	_bobber.top_level = true
	_bobber.visible = false
	Kit.add(_bobber, Kit.lathe([Vector2(0.01, -0.16), Vector2(0.12, -0.08), Vector2(0.15, 0.0)], 16), Color(0.98, 0.96, 0.9), Vector3.ZERO)
	Kit.add(_bobber, Kit.lathe([Vector2(0.15, 0.0), Vector2(0.12, 0.09), Vector2(0.03, 0.15), Vector2(0.02, 0.32), Vector2(0.001, 0.32)], 16), Color(1.0, 0.25, 0.18), Vector3.ZERO, 0.5)
	_line_mesh = ImmediateMesh.new()
	var lm: StandardMaterial3D = StandardMaterial3D.new()
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	lm.albedo_color = Color(1, 1, 1)
	var line: MeshInstance3D = Kit.add_mat(self, _line_mesh, lm, Vector3.ZERO)
	line.top_level = true
	line.global_transform = Transform3D.IDENTITY
	Kit.no_shadow(line)


func _wear(id_hat: int) -> void:
	if id_hat == _hat_id:
		return
	_hat_id = id_hat
	if _hat != null:
		_hat.queue_free()
	_hat = Kit.make_hat(id_hat, _coat) if id_hat > 0 else Looks.make_cap(_look, _coat)
	_crown.visible = id_hat == 0 and int(_look[Looks.CAP]) == 1
	_head.add_child(_hat)
	_hat.position = Vector3(0, 0.36, 0.02)


func _adopt(id_pet: int) -> void:
	if id_pet == _pet_id:
		return
	_pet_id = id_pet
	if _pet != null:
		_pet.queue_free()
		_pet = null
	if id_pet > 0:
		_pet = Kit.make_pet(id_pet)
		add_child(_pet)
		_pet.top_level = true
		_pet.global_position = global_position


## Trots along behind, hops into the boat, and sits when you stand still.
func _animate_pet(delta: float) -> void:
	if _pet == null:
		return
	var back: Vector3 = Vector3(0.75, 0, 0.7).rotated(Vector3.UP, _body.rotation.y)
	var goal: Vector3 = global_position + back
	var here: Vector3 = _pet.global_position
	if on_ship:
		goal = global_position + back * 0.8
		_pet.global_position = here.lerp(goal, clampf(delta * 11.0, 0.0, 1.0)) if here.distance_to(goal) < 9.0 else goal
		_pet.rotation.y = lerp_angle(_pet.rotation.y, _body.rotation.y, clampf(delta * 6.0, 0.0, 1.0))
		return
	if seated:
		goal = global_position + Vector3(0.45, 0.15, -0.35).rotated(Vector3.UP, _boat_yaw)
		_pet.global_position = here.lerp(goal, clampf(delta * 14.0, 0.0, 1.0))
		_pet.rotation.y = _boat_yaw
		return
	if Vector2(goal.x - here.x, goal.z - here.z).length() > 14.0 or absf(global_position.y - here.y) > 40.0:
		here = goal
	var flat: Vector3 = Vector3(goal.x - here.x, 0, goal.z - here.z)
	var going: bool = flat.length() > 0.45
	if going:
		var step: float = minf(flat.length() - 0.4, delta * maxf(flat.length() * 2.6, 1.5))
		here += flat.normalized() * step
		_pet_t += delta * 11.0
		_pet.rotation.y = lerp_angle(_pet.rotation.y, atan2(-flat.x, -flat.z), clampf(delta * 9.0, 0.0, 1.0))
	var level_y: float = main.world.floor_at(Vector3(here.x, global_position.y, here.z))
	here.y = lerpf(here.y, level_y, clampf(delta * 12.0, 0.0, 1.0)) if absf(here.y - level_y) < 6.0 else level_y
	_pet.global_position = here + Vector3(0, absf(sin(_pet_t)) * 0.02 if going else 0.0, 0)
	_pet.rotation.z = sin(_pet_t) * 0.12 if going else 0.0


func _joint(at: Vector3) -> Node3D:
	var limb: Node3D = Node3D.new()
	_body.add_child(limb)
	limb.position = at
	return limb


## Changes clothes, face and hair. Does nothing if they're already on.
func dress(look: Array, crew_color: Color) -> void:
	if look == _look and _worn.size() > 0:
		return
	_look = look.duplicate()
	for part in _worn:
		part.queue_free()
	_worn.clear()
	_coat = Looks.coat_of(_look, crew_color)
	_frame = Looks.FRAMES[int(_look[Looks.BUILD])]
	_torso = _layer(_body)
	_fresh_parts = true
	Looks.add_outfit(_torso, _look, _coat)
	_eyes = Looks.add_face(_layer(_head), _look)
	var low: Node3D = _layer(_head)
	_crown = _layer(_head)
	Looks.add_hair(low, _crown, _look)
	for limb: Node3D in [_arm_l, _arm_r]:
		Looks.add_arm(_layer(limb), _look, _coat)
	for limb: Node3D in [_leg_l, _leg_r]:
		Looks.add_leg(_layer(limb), _look, _coat)
	if _name_tag != null:
		_name_tag.modulate = _coat.lightened(0.45)
	# The hat may match the coat, so it goes back on too.
	var hat_now: int = maxi(_hat_id, 0)
	_hat_id = -1
	_wear(hat_now)


func _layer(parent: Node3D) -> Node3D:
	var part: Node3D = Node3D.new()
	parent.add_child(part)
	_worn.append(part)
	return part


## For the mirror, which has no game going on round it.
func stand_still() -> void:
	set_physics_process(false)
	collision_layer = 0
	_rod.visible = false
	_name_tag.visible = false


func frame_height() -> float:
	return _frame.y


## Breathing, blinking and looking about. A spin of 1 is a full turn with both arms up.
func pose_for_mirror(time: float, spin: float) -> void:
	_body.rotation.y = smoothstep(0.0, 1.0, spin) * TAU
	_body.position.y = sin(spin * PI) * 0.16
	_body.scale = Vector3(1.0, 1.0 + sin(time * 2.2) * 0.012, 1.0) * _frame
	var cheer: float = sin(spin * PI)
	_arm_l.rotation = Vector3(sin(time * 1.3) * 0.05 + cheer * 2.6, 0, -0.14 - cheer * 0.3)
	_arm_r.rotation = Vector3(-sin(time * 1.3) * 0.05 + cheer * 2.6, 0, 0.14 + cheer * 0.3)
	_head.rotation = Vector3(sin(time * 0.9) * 0.04, sin(time * 0.55) * 0.16, 0)
	for eye in _eyes:
		eye.scale.y = 0.1 if fmod(time, 3.7) < 0.12 else 1.0


func _build_camera() -> void:
	_pivot = Node3D.new()
	add_child(_pivot)
	_pivot.position.y = 2.2
	_boom = SpringArm3D.new()
	_boom.spring_length = 5.0
	_boom.collision_mask = 1
	_boom.margin = 0.25
	_pivot.add_child(_boom)
	cam = Camera3D.new()
	cam.fov = 72.0
	cam.far = 420.0
	_boom.add_child(cam)
	_torch = SpotLight3D.new()
	_torch.light_color = Color(0.95, 0.98, 1.0)
	_torch.light_energy = 5.0
	_torch.spot_range = 34.0
	_torch.spot_angle = 34.0
	_torch.visible = false
	cam.add_child(_torch)
	cam.make_current()
	_marker = Kit.add(self, Kit.ring(0.45, 0.6), Color.WHITE, Vector3.ZERO, 2.5)
	_marker.top_level = true
	_marker.visible = false
	Kit.no_shadow(_marker)


# ------------------------------------------------------------------ frame

func _physics_process(delta: float) -> void:
	var t9: int = Time.get_ticks_usec()
	_physics_process_x(delta)
	if Time.get_ticks_usec() - t9 > 6000:
		print('TICKS player.gd _physics_process ', Time.get_ticks_usec() - t9, ' at ', Engine.get_process_frames())

func _physics_process_x(delta: float) -> void:
	if main.frozen():
		return
	var bait: Dictionary = main.bait_held_by(id)
	var held: bool = not bait.is_empty()
	fainted = main.vital(id, 3) > 0.0
	var seat: Array = main.seat_of(id)
	if seat.is_empty() and seated and is_local and not held:
		if not on_ship:
			global_position = main.world.landing_spot(global_position)
		elif not _went_over:
			_climb_off()
		_went_over = false
	if not seat.is_empty() and not seated:
		_boat_yaw = main.boats[seat[0]].view_yaw
		_hop = 0.0
		_hop_from = global_position
		_climb_on(seat)
	seated = not seat.is_empty()
	driving = seated and int(seat[1]) == 0
	on_ship = seated and Ship.is_ship(int(main.boats[seat[0]].type))
	afoot = on_ship and not driving
	var was_at: int = resting
	resting = int(main.rests.get(id, -1)) if afoot else -1
	if was_at >= 0 and resting < 0 and afoot:
		deck_pos = Ship.rise_spot(was_at)
		_net_deck = deck_pos
	if held:
		var hang: Vector3 = bait.node.global_position - Vector3(0, HOLD_OFFSET, 0)
		global_position = global_position.lerp(hang, clampf(delta * 14.0, 0.0, 1.0))
		_net_pos = global_position
		velocity = Vector3.ZERO
	elif seated:
		_ride(delta, seat)
	elif is_local:
		_move_local(delta)
	else:
		if global_position.distance_to(_net_pos) > 12.0:
			global_position = _net_pos
		global_position = global_position.lerp(_net_pos, clampf(delta * 14.0, 0.0, 1.0))
		_body.rotation.y = lerp_angle(_body.rotation.y, _net_yaw, clampf(delta * 14.0, 0.0, 1.0))
	if is_local:
		_pad_look(delta)
		if main.phase == "vault":
			_watch_waves(delta)
		_watch_gull(delta, held)
		_fish_local(delta, held)
		_send_t -= delta
		if _send_t <= 0.0:
			_send_t = 0.05
			main.send_move(id, deck_pos if on_ship else global_position, _body.rotation.y, on_ship)
	_animate(delta, held, bait)


## Being off the ground as the gull arrives makes it miss.
func _watch_gull(delta: float, held: bool) -> void:
	if gull <= 0.0:
		return
	gull -= delta
	var ducked: bool = seated and not afoot and Input.is_action_pressed("jump")
	if gull < 0.3 and (main.tools.up(id, main.tools.UMBRELLA) or held or swimming() or ducked or (afoot and Ship.indoors(deck_pos)) or ((not seated or afoot) and not _footing())):
		_dodged = true
	if gull <= 0.0:
		main.ask("gull", 1 if _dodged else 0)


## A shockwave only hurts if your feet are on the ground as it goes by.
func _watch_waves(delta: float) -> void:
	_wave_rest -= delta
	var out: float = Vector2(global_position.x, global_position.z).length()
	for wave in main.world.piggy.waves:
		if _wave_rest <= 0.0 and absf(wave.radius - out) < 0.35 and is_on_floor() and not fainted:
			_wave_rest = 1.0
			main.ask("wave", 0)


func gull_coming(seconds: float) -> void:
	gull = seconds
	_dodged = false


func bait_spot() -> Vector3:
	return _line_pos


func swimming() -> bool:
	return not seated and global_position.y < sea_here() - 0.35


## How high the water is standing where you are.
func sea_here() -> float:
	return main.world.level_at(global_position.x, global_position.z) if absf(global_position.y) < 60.0 else 0.0


## Properly below the surface, not just bobbing in it.
func under() -> bool:
	return not seated and main.world.deep and global_position.y < sea_here() - 1.6


## Standing on something, whether that's the ground or a moving ship.
func _footing() -> bool:
	return _standing if afoot else is_on_floor()


func _climb_on(seat: Array) -> void:
	if not Ship.is_ship(int(main.boats[seat[0]].type)):
		return
	var from: Vector3 = main.on_boat(int(seat[0]), global_position)
	# Already up there, or hauled up over the side.
	deck_pos = from if from.y > Ship.DECK - 0.4 and not Ship.outside(from) else Ship.entry(from)
	_net_deck = deck_pos
	_last_deck = deck_pos
	_lift = 0.0
	_standing = true


## Back to a dock or a beach if there's one in reach, otherwise into the water beside the hull.
func _climb_off() -> void:
	var index: int = -1
	for i in main.boats.size():
		if Ship.is_ship(int(main.boats[i].type)) and (index < 0 or main.boats[i].view.distance_to(global_position) < main.boats[index].view.distance_to(global_position)):
			index = i
	if index < 0:
		return
	var water: Vector3 = main.from_boat(index, Ship.beside(deck_pos))
	var dry: Vector3 = main.world.landing_spot(water)
	global_position = dry if Ship.gap(main.on_boat(index, dry)) > 0.4 else water + Vector3(0, 0.2, 0)


## Follows the ship on every frame drawn, not just every step of the physics, or the deck would shiver.
func _process(_delta: float) -> void:
	if on_ship and seated and _hop >= 1.0 and not main.frozen():
		var seat: Array = main.seat_of(id)
		if not seat.is_empty():
			global_position = main.world.boat_frame(int(seat[0])) * deck_pos


func _ride_ship(delta: float, index: int) -> void:
	var boat: Dictionary = main.boats[index]
	var turned: float = wrapf(boat.view_yaw - _boat_yaw, -PI, PI)
	_boat_yaw = boat.view_yaw
	if is_local:
		_yaw = wrapf(_yaw + turned, -PI, PI)
		_body.rotation.y += turned
	if driving:
		deck_pos = deck_pos.lerp(Ship.HELM, clampf(delta * 9.0, 0.0, 1.0))
		_standing = true
		_lift = 0.0
	elif resting >= 0:
		_rest(delta)
	elif is_local:
		_walk_deck(delta)
	else:
		deck_pos = deck_pos.lerp(_net_deck, clampf(delta * 14.0, 0.0, 1.0)) if deck_pos.distance_to(_net_deck) < 5.0 else _net_deck
	global_position = main.world.boat_frame(index) * deck_pos
	if _hop < 1.0:
		_hop = minf(_hop + delta * 2.2, 1.0)
		if _hop_from.distance_to(global_position) < 14.0:
			global_position = _hop_from.lerp(global_position, smoothstep(0.0, 1.0, _hop)) + Vector3(0, sin(_hop * PI) * 1.6, 0)
		if _hop >= 1.0:
			_squash = 0.25
	_net_pos = global_position
	velocity = Vector3.ZERO
	if not is_local:
		_body.rotation.y = lerp_angle(_body.rotation.y, _net_yaw, clampf(delta * 14.0, 0.0, 1.0))
		return
	_pivot.rotation = Vector3(_pitch, _yaw, 0)
	if driving and act == "idle" and not _inside:
		_body.rotation.y = lerp_angle(_body.rotation.y, _boat_yaw, clampf(delta * 12.0, 0.0, 1.0))
	elif act != "idle" or (_inside and resting < 0):
		_body.rotation.y = lerp_angle(_body.rotation.y, _yaw, clampf(delta * 12.0, 0.0, 1.0))


## Sitting or lying down. Any step gets you up again.
func _rest(delta: float) -> void:
	var spot: Array = Ship.SPOTS[resting]
	deck_pos = deck_pos.lerp(spot[1], clampf(delta * 8.0, 0.0, 1.0))
	_standing = true
	_lift = 0.0
	_net_yaw = _boat_yaw + float(spot[2])
	if not is_local:
		return
	if act == "idle":
		_body.rotation.y = lerp_angle(_body.rotation.y, _net_yaw, clampf(delta * 10.0, 0.0, 1.0))
	_aboard_t -= delta
	if main.controls_on() and act == "idle" and _aboard_t <= 0.0 and (Input.get_vector("left", "right", "forward", "back").length() > 0.4 or Input.is_action_just_pressed("jump")):
		_aboard_t = 0.4
		var up: Vector3 = Ship.rise_spot(resting)
		main.ask("rise", 0)
		deck_pos = up


func _walk_deck(delta: float) -> void:
	var stick: Vector2 = Vector2.ZERO
	var speed: float = WALK
	if main.controls_on() and not fainted and _hop >= 1.0:
		stick = Input.get_vector("left", "right", "forward", "back")
		if Input.is_action_pressed("sprint") and main.vital(id, 0) > 20.0:
			speed = SPRINT
		if Input.is_action_just_pressed("jump") and _standing:
			_lift = JUMP
			_standing = false
	speed *= 1.0 + 0.1 * main.level("boots")
	if act != "idle":
		speed *= 0.38
	if not _standing:
		_lift -= GRAVITY * delta
	var wish: Vector3 = Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, _yaw) * speed
	var step: Array = Ship.walk(deck_pos, wish.rotated(Vector3.UP, -_boat_yaw), _lift, _standing, delta)
	deck_pos = step[0]
	_lift = step[1]
	_standing = step[2]
	if wish.length() > 0.1 and act == "idle" and not _inside:
		_body.rotation.y = lerp_angle(_body.rotation.y, atan2(-wish.x, -wish.z), clampf(delta * 12.0, 0.0, 1.0))
	_aboard_t -= delta
	if Ship.outside(deck_pos) and _aboard_t <= 0.0:
		# Over the side. The host lets go of you, and the sea does the rest.
		_went_over = true
		_aboard_t = 0.4
		main.ask("overboard", 0)
	if deck_pos.y < -0.6:
		deck_pos.y = -0.6
		_lift = 0.0


## The hull is solid from outside, and anyone who lands on deck is aboard.
func _meet_ships(delta: float) -> void:
	_aboard_t -= delta
	for i in main.boats.size():
		if not Ship.is_ship(int(main.boats[i].type)):
			continue
		var here: Vector3 = main.on_boat(i, global_position)
		if here.y > 9.0 or here.y < -Ship.DRAFT - 1.7 or absf(here.z) > Ship.LONG * 0.5 + 0.3:
			continue
		var wide: float = Ship.half_at(here.z, 0.8) + Ship.BODY
		if absf(here.x) > wide:
			continue
		if here.y > Ship.DECK - 0.4:
			if _aboard_t <= 0.0 and velocity.y <= 0.0 and not Ship.outside(here):
				_aboard_t = 0.5
				main.ask("aboard", 0)
			if here.y < Ship.DECK and not Ship.outside(here):
				global_position.y += Ship.DECK - here.y
				velocity.y = maxf(velocity.y, 0.0)
			continue
		here.x = wide * (1.0 if here.x >= 0.0 else -1.0)
		var out: Vector3 = main.from_boat(i, here)
		global_position.x = out.x
		global_position.z = out.z


func _ride(delta: float, seat: Array) -> void:
	var index: int = seat[0]
	if is_local and driving:
		var stick: Vector2 = Vector2.ZERO
		if main.controls_on() and not fainted and act == "idle":
			stick = Input.get_vector("left", "right", "forward", "back")
		main.drive(index, delta, -stick.y, stick.x)
	if on_ship:
		_ride_ship(delta, index)
		return
	var boat: Dictionary = main.boats[index]
	var kind: Array = Kit.BOATS[int(boat.type)]
	var spot: Vector3 = SEATS[int(seat[1])] * float(kind[6])
	spot.y = float(kind[7])
	if int(boat.type) == 4:
		spot.y += maxf(main.world.height(boat.view.x, boat.view.z), 0.0)
	global_position = boat.view + spot.rotated(Vector3.UP, boat.view_yaw)
	if _hop < 1.0:
		# A hop over the side instead of appearing in the seat.
		_hop = minf(_hop + delta * 2.8, 1.0)
		if _hop_from.distance_to(global_position) < 8.0:
			global_position = _hop_from.lerp(global_position, smoothstep(0.0, 1.0, _hop)) + Vector3(0, sin(_hop * PI) * 0.9, 0)
		if _hop >= 1.0:
			_squash = 0.25
			main.world.rock_boat(index, 1.0)
	_net_pos = global_position
	velocity = Vector3.ZERO
	var turned: float = wrapf(boat.view_yaw - _boat_yaw, -PI, PI)
	_boat_yaw = boat.view_yaw
	if is_local:
		# The camera swings with the boat.
		_yaw = wrapf(_yaw + turned, -PI, PI)
		_pivot.rotation = Vector3(_pitch, _yaw, 0)
		var face: float = _boat_yaw if act == "idle" and not _inside else _yaw
		_body.rotation.y = lerp_angle(_body.rotation.y, face, clampf(delta * 12.0, 0.0, 1.0))
	else:
		_body.rotation.y = lerp_angle(_body.rotation.y, _net_yaw, clampf(delta * 14.0, 0.0, 1.0))


func _move_local(delta: float) -> void:
	if _zip_t > 0.0 and _zip(delta):
		diving = global_position.y < -2.2
		return
	var gliding: bool = main.tools.up(id, main.tools.UMBRELLA)
	var stick: Vector2 = Vector2.ZERO
	var jump: bool = false
	var speed: float = WALK
	if main.controls_on() and not fainted:
		stick = Input.get_vector("left", "right", "forward", "back")
		jump = Input.is_action_just_pressed("jump")
		if Input.is_action_pressed("sprint") and main.vital(id, 0) > 20.0:
			speed = SPRINT
	speed *= 1.0 + 0.1 * main.level("boots")
	if act != "idle":
		speed *= 0.38
	elif gliding:
		speed *= 0.8
	var wish: Vector3 = Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, _yaw)
	var wet: bool = swimming()
	var grounded: bool = is_on_floor()
	if main.world.deep:
		if wet and not diving and main.controls_on() and not fainted and act == "idle" and Input.is_action_pressed("dive"):
			diving = true
			velocity.y = -3.0
			main.sfx.play("splash", 0.7)
		if global_position.y < sea_here() - 2.2:
			diving = true
		if diving:
			_swim_down(delta, stick)
			return
	if wet:
		speed = minf(speed, SWIM)
		velocity.y = lerpf(velocity.y, (sea_here() - 0.95 - global_position.y) * 5.0, clampf(delta * 6.0, 0.0, 1.0))
	elif not grounded:
		velocity.y -= GRAVITY * delta
		if gliding:
			velocity.y = maxf(velocity.y, -2.2)
	if jump and (wet or grounded):
		velocity.y = JUMP
	var grip: float = 12.0 if (grounded or wet) else 2.5
	velocity.x = lerpf(velocity.x, wish.x * speed, clampf(delta * grip, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, wish.z * speed, clampf(delta * grip, 0.0, 1.0))
	move_and_slide()
	var flat: Vector2 = Vector2(global_position.x, global_position.z)
	if flat.length() > main.world.brink:
		flat = flat.normalized() * main.world.brink
		global_position.x = flat.x
		global_position.z = flat.y
	if main.phase == "vault" and flat.length() > 16.6:
		flat = flat.normalized() * 16.6
		global_position.x = flat.x
		global_position.z = flat.y
	_stay_above()
	_meet_ships(delta)
	if global_position.y < (-400.0 if main.world.deep else -12.0):
		teleport(Vector3(4, 2, 4))
	if act != "idle" or _inside:
		_body.rotation.y = lerp_angle(_body.rotation.y, _yaw, clampf(delta * 12.0, 0.0, 1.0))
	elif wish.length() > 0.1:
		_body.rotation.y = lerp_angle(_body.rotation.y, atan2(-wish.x, -wish.z), clampf(delta * 12.0, 0.0, 1.0))


## The far sea floor is put down as you go. If you ever beat it there, this holds you up.
func _stay_above() -> void:
	if not main.world.deep or global_position.y < -120.0 or maxf(absf(global_position.x), absf(global_position.z)) < 195.0:
		return
	var floor_y: float = main.world.height(global_position.x, global_position.z)
	if global_position.y < floor_y - 0.4:
		global_position.y = floor_y + 0.1
		velocity.y = maxf(velocity.y, 0.0)


## Swims wherever the camera points. Space goes up and C goes down.
func _swim_down(delta: float, stick: Vector2) -> void:
	var speed: float = 4.2 * (1.0 + 0.15 * main.level("fins"))
	var wish: Vector3 = Vector3.ZERO
	var sinking: bool = false
	if fainted:
		# Limp, and slowly floating home.
		wish = Vector3(0, 0.4, 0)
	else:
		wish = cam.global_transform.basis * Vector3(stick.x, 0, stick.y)
		if main.controls_on():
			sinking = Input.is_action_pressed("dive")
			wish.y += (1.0 if Input.is_action_pressed("jump") else 0.0) - (1.0 if sinking else 0.0)
			if Input.is_action_pressed("sprint") and main.vital(id, 0) > 20.0:
				speed *= 1.4
		wish = wish.limit_length(1.0)
	velocity = velocity.lerp(wish * speed, clampf(delta * 3.5, 0.0, 1.0))
	move_and_slide()
	var flat: Vector2 = Vector2(global_position.x, global_position.z)
	if flat.length() > main.world.brink:
		flat = flat.normalized() * main.world.brink
		global_position.x = flat.x
		global_position.z = flat.y
	_stay_above()
	_meet_ships(delta)
	if main.phase == "dream":
		# The dream has edges.
		if flat.length() > 34.0:
			global_position.x *= 34.0 / flat.length()
			global_position.z *= 34.0 / flat.length()
		global_position.y = clampf(global_position.y, -299.6, -266.0)
		# Close enough to see your own face in his eye, and no closer.
		var middle: Vector3 = Vector3(0, -282.0, 0)
		if global_position.distance_to(middle) < 10.5:
			global_position = middle + (global_position - middle).normalized() * 10.5
		var waist: Vector2 = Vector2(global_position.x, global_position.z)
		if global_position.y < -289.0 and waist.length() < 10.0:
			waist = waist.normalized() * 10.0
			global_position.x = waist.x
			global_position.z = waist.y
	if global_position.y > sea_here() - 0.8 and not sinking:
		# Head's out. Back to bobbing.
		diving = false
	if _inside:
		_body.rotation.y = _yaw
	elif Vector2(wish.x, wish.z).length() > 0.1:
		_body.rotation.y = lerp_angle(_body.rotation.y, atan2(-wish.x, -wish.z), clampf(delta * 8.0, 0.0, 1.0))


## A click fires the harpoon. The host decides what it hit.
func _hunt(delta: float, on: bool, fire_now: bool) -> void:
	act = "idle"
	aiming_boss = false
	lock_id = 0
	spear_t = maxf(spear_t - delta, 0.0)
	var from: Vector3 = cam.global_position
	var look: Vector3 = -cam.global_transform.basis.z
	var far: float = main.voyage.reach()
	# Measured from the camera, which may sit a little way behind.
	var back: float = from.distance_to(global_position + Vector3(0, 1.2, 0))
	if main.phase == "dream":
		prey_id = -2 if main.dream.aimed(from, look, far + maxf(back - 5.0, -2.2)) else 0
	else:
		prey_id = main.world.reef.aimed(from, look, far + back)
	var shark: Node3D = main.world.shark
	if shark.visible and main.phase == "day":
		var to: Vector3 = shark.global_position - from
		if to.length() < far + 2.0 + back and look.angle_to(to) < 0.2:
			prey_id = -1
	if on and Input.is_action_just_pressed("grab") and main.phase != "dream":
		main.ask("use", 0)
	if not on or not fire_now or spear_t > 0.0:
		return
	spear_t = main.voyage.SPEAR_REST
	main.sfx.play("cast", 0.6)
	act_out("shot")
	if prey_id != 0:
		main.ask("spear", prey_id)
	else:
		main.world.reef.shoot(global_position + Vector3(0, 1.1, 0), from + look * (far + 5.0), false)


## The right stick turns the camera.
func _pad_look(delta: float) -> void:
	if not main.controls_on():
		return
	var turn: Vector2 = Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if turn.length() < 0.18:
		return
	var speed: float = 2.7 * float(main.prefs.mouse) * delta * turn.length() * (0.25 if main.tools.zooming() else 1.0)
	_yaw = wrapf(_yaw - turn.x * speed, -PI, PI)
	_pitch = clampf(_pitch - turn.y * speed * 0.75, -1.2, 1.2)
	_pivot.rotation = Vector3(_pitch, _yaw, 0)


func _unhandled_input(event: InputEvent) -> void:
	if not is_local:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion: InputEventMouseMotion = event
		var sens: float = SENS * float(main.prefs.mouse) * (0.25 if main.tools.zooming() else 1.0)
		_yaw = wrapf(_yaw - motion.relative.x * sens, -PI, PI)
		_pitch = clampf(_pitch - motion.relative.y * sens, -1.2, 1.2)
		_pivot.rotation = Vector3(_pitch, _yaw, 0)


# ------------------------------------------------------------------ fishing (own screen)

func reset_fishing() -> void:
	act = "idle"
	helpers = 0
	fuse = 0.0
	gull = 0.0


func _fish_local(delta: float, held: bool) -> void:
	_marker.visible = false
	lock_id = _find_lock()
	aiming_boss = _looking_at_boss()
	var on: bool = main.controls_on() and not fainted
	if fainted:
		act = "idle"
		return
	var cast_down: bool = on and Input.is_action_pressed("cast")
	var cast_hit: bool = on and Input.is_action_just_pressed("cast")
	if fuse > 0.0:
		var before: int = ceili(fuse)
		fuse = maxf(fuse - delta, 0.0)
		if ceili(fuse) != before:
			main.sfx.play("tick", 1.6 if fuse < 5.0 else 1.0)
	if under() and not held:
		_hunt(delta, on, cast_hit)
		return
	prey_id = 0
	if held:
		act = "idle"
		if on and Input.is_action_just_pressed("jump"):
			main.ask("let_go", 0)
		return
	if on and Input.is_action_just_pressed("cancel") and act == "idle" and main.cooler.hand != 0:
		main.cooler.put_away()
		return
	if on and Input.is_action_just_pressed("cancel") and act != "idle":
		if act != "charge" and act != "heave":
			main.ask("cancel", 0)
		act = "idle"
		return
	if on and Input.is_action_just_pressed("grab"):
		main.press_use()
	if on and Input.is_action_just_pressed("cook") and resting >= 0 and main.pack.items.is_empty():
		main.ask("cheers", 0)
	elif on and Input.is_action_just_pressed("cook") and resting >= 0 and not main.by_stove(global_position):
		main.ask("cheers", 0)
	elif on and Input.is_action_just_pressed("cook") and not swimming():
		var here: Vector3 = global_position
		if main.cooler.hand != 0:
			if act == "heave":
				act = "idle"
			main.cooler.put_away()
		elif main.near_fire(here) or main.world.near_brazier(here) or main.by_stove(here) or not main.cooler.in_reach(here):
			main.ask("cook", 0)
		else:
			main.cooler.take_out()
	if on and Input.is_action_just_pressed("throw"):
		if act == "tether":
			main.ask("cancel", 0)
		elif lock_id != 0 and (act == "idle" or act == "charge") and not swimming():
			act = "idle"
			main.ask("throw", lock_id)
	match act:
		"idle":
			if cast_hit and main.cooler.hand != 0 and not (resting >= 0 and Ship.SPOTS[resting][0] == "gun"):
				act = "heave"
				charge = 0.0
			elif cast_hit and not swimming() and main.phase != "shop":
				if resting >= 0 and Ship.SPOTS[resting][0] == "sleep":
					pass
				elif resting >= 0 and Ship.SPOTS[resting][0] == "gun":
					main.wilds.fire_gun()
				elif afoot and Ship.below(deck_pos):
					main.hud.toast("Go up on deck to fish", 0)
				elif aiming_boss:
					main.ask("boss", 0)
				else:
					act = "charge"
					charge = 0.0
		"charge":
			_charge(delta, on, cast_down)
		"heave":
			_heave(delta, on, cast_down)
		"waiting", "bite":
			if cast_hit:
				if act == "waiting":
					act = "idle"
				main.ask("hook", 0)
		"fight":
			_fight(delta, cast_down)


func _charge(delta: float, on: bool, cast_down: bool) -> void:
	if swimming() or not on:
		act = "idle"
		return
	charge = minf(charge + delta * 0.8, 1.0)
	var reach: float = 4.0 + charge * (18.0 + float(main.rod_of(id)[3]))
	var spot: Vector3 = global_position + Vector3(0, 0, -1).rotated(Vector3.UP, _yaw) * reach
	spot.y = 0.0
	can_land = main.world.is_water(spot)
	_marker.visible = true
	var lift: float = 0.2 if can_land else main.world.height(spot.x, spot.z) + 0.2
	_marker.global_position = Vector3(spot.x, lift, spot.z)
	var mm: StandardMaterial3D = _marker.material_override
	mm.albedo_color = Color(0.5, 1.0, 0.7) if can_land else Color(1.0, 0.35, 0.3)
	mm.emission = mm.albedo_color
	if not cast_down:
		act = "idle"
		if can_land:
			act = "waiting"
			main.ask_cast(spot)
		else:
			main.hud.toast("Aim for open water", 1)


## Winding up to throw a fish. The marker turns green when it would land in the cooler.
func _heave(delta: float, on: bool, cast_down: bool) -> void:
	if swimming() or not on or main.cooler.hand == 0:
		act = "idle"
		return
	charge = minf(charge + delta * 0.55, 1.0)
	var spot: Vector3 = global_position + Vector3(0, 0, -1).rotated(Vector3.UP, _yaw) * lerpf(main.cooler.NEAREST, main.cooler.FARTHEST, charge)
	can_land = main.cooler.goes_in(spot) and not main.cooler.too_close(global_position)
	_marker.visible = true
	_marker.global_position = Vector3(spot.x, 1.65 if can_land else main.world.floor_at(Vector3(spot.x, global_position.y, spot.z)) + 0.2, spot.z)
	var mm: StandardMaterial3D = _marker.material_override
	mm.albedo_color = Color(0.5, 1.0, 0.7) if can_land else Color(1.0, 0.85, 0.4)
	mm.emission = mm.albedo_color
	if cast_down:
		return
	act = "idle"
	if main.cooler.too_close(global_position):
		main.hud.toast("Step back behind the gold ring", 1)
		return
	main.cooler.let_fly(spot)


## The fish everyone sees in this player's right hand.
func _show_snack(kind: int) -> void:
	if kind == _snack_kind:
		return
	_snack_kind = kind
	if _snack != null:
		_snack.queue_free()
		_snack = null
	if kind >= 0:
		_snack = Kit.hand_model(kind)
		_arm_r.add_child(_snack)
		_snack.position = Vector3(0, -0.62, 0)
		_snack.scale *= 0.8
		_fresh_parts = true
		_squash = maxf(_squash, 0.08)


func _fight(delta: float, reeling: bool) -> void:
	var hard: float = 0.72
	if fish != Kit.BOSS_FISH:
		var row: Array = Kit.FISH[fish]
		hard = row[2]
	# Everything in a fight runs a little slower than real time.
	delta *= 0.8
	_surge_t -= delta
	if _surge_t <= 0.0:
		surging = not surging
		_surge_t = randf_range(0.5, 0.7 + hard * 0.6) if surging else randf_range(0.7, 2.0 - hard * 0.6)
	if reeling:
		var strain: float = 0.32 + hard * 0.12 + (0.55 + hard * 0.7 if surging else 0.0)
		strain *= pow(0.88, main.level("line")) * pow(0.6, helpers) * main.level_row()[4] * main.rod_of(id)[4]
		if main.vital(id, 1) < 20.0:
			strain *= 1.2  # shivering hands
		tension += strain * delta
		var pull: float = 0.42 / (0.6 + hard) * (0.35 if surging else 1.0)
		progress += pull * (1.0 + 0.15 * main.level("reel") + 0.25 * helpers) * float(main.rod_of(id)[5]) * delta
	else:
		tension -= 0.75 * delta
		progress -= (0.03 + hard * 0.05) * delta
	tension = maxf(tension, 0.0)
	if surging and reeling:
		shake = maxf(shake, 0.12)
	if tension >= 1.0:
		act = "idle"
		main.sfx.play("snap")
		main.hud.toast("SNAP! Ease off when it thrashes", 1)
		main.ask("result", 0)
	elif progress >= 1.0:
		act = "idle"
		main.ask("result", 1)
	elif progress <= 0.0:
		act = "idle"
		main.hud.toast("It slipped away", 1)
		main.ask("result", 0)


## Messages from the host about this player's own line.
func fish_event(kind: String, value: int) -> void:
	match kind:
		"waiting":
			act = "waiting"
		"bite":
			act = "bite"
			main.sfx.play("bite")
			if _pet_id == 1:
				main.sfx.play("quack")
		"fight":
			act = "fight"
			fish = value
			tension = 0.25
			progress = 0.25
			surging = false
			helpers = 0
			_surge_t = 1.0
		"help":
			helpers = value
		"tether":
			act = "tether"
			main.sfx.play("cast")
		"fuse":
			fuse = float(value)
		"missed":
			act = "idle"
			main.hud.toast("Too slow, it got away", 1)
		"idle":
			# A late message must not interrupt a cast already being wound up.
			if act != "charge":
				act = "idle"


func _looking_at_boss() -> bool:
	if not main.boss_in_reach(global_position):
		return false
	var to: Vector3 = main.boss_anchor() - cam.global_position
	return (-cam.global_transform.basis.z).angle_to(to) < (0.34 if main.phase == "vault" else [0.38, 0.2, 0.26][maxi(main.foe(), 0)])


## The friend nearest the middle of the screen, for throwing a line at.
func _find_lock() -> int:
	var from: Vector3 = cam.global_position
	var look: Vector3 = -cam.global_transform.basis.z
	var best: int = 0
	var best_score: float = 99.0
	for pid: int in main.players:
		if pid == id:
			continue
		var other: Node3D = main.players[pid]
		var to: Vector3 = other.global_position + Vector3(0, 1, 0) - from
		if global_position.distance_to(other.global_position) > LOCK_RANGE:
			continue
		var angle: float = look.angle_to(to)
		var urgent: bool = not main.bait_held_by(pid).is_empty()
		if angle > (0.3 if urgent else 0.12):
			continue
		var score: float = angle - (1.0 if urgent else 0.0)
		if score < best_score:
			best_score = score
			best = pid
	return best


# ------------------------------------------------------------------ animation

## Starts a one-off move. Anything already going gives way to it.
func act_out(kind: String) -> void:
	_clip = kind
	_clip_k = 0.0
	_still = 0.0


func _animate(delta: float, held: bool, bait: Dictionary) -> void:
	var moved: Vector3 = global_position - _last_pos
	_last_pos = global_position
	# Aboard a ship, only your own steps count.
	var place: String = Ship.SPOTS[resting][0] if resting >= 0 else ""
	var sitting: bool = (seated and not on_ship) or place == "sit"
	if on_ship:
		moved = (deck_pos - _last_deck).rotated(Vector3.UP, _boat_yaw)
	_last_deck = deck_pos
	var pace: float = Vector2(moved.x, moved.z).length() / maxf(delta, 0.001)
	var rise: float = moved.y / maxf(delta, 0.001)
	if sitting or driving:
		pace = 0.0
	_walk_t += delta * pace * 1.7
	var stride: float = clampf(pace / 6.0, 0.0, 1.0)
	var swing: float = sin(_walk_t) * stride
	var time: float = Time.get_ticks_msec() * 0.001
	var ease_in: float = clampf(delta * 12.0, 0.0, 1.0)
	var deep_down: bool = under()
	var wet: bool = swimming() and not deep_down
	var airborne: bool = not sitting and not driving and not held and not wet and not deep_down and (not _footing() if is_local else absf(rise) > 2.2)
	var down: bool = not airborne
	if down and not _was_down:
		_squash = 0.22
		if not swimming():
			main.world.dust(global_position, 9)
	_was_down = down
	_squash = lerpf(_squash, 0.0, clampf(delta * 9.0, 0.0, 1.0))
	var breathe: float = sin(time * 2.2 + id) * 0.012
	_body.scale = Vector3(1.0 + _squash * 0.6, 1.0 - _squash + breathe, 1.0 + _squash * 0.6) * _frame
	_body.position.y = absf(cos(_walk_t)) * 0.09 * stride
	var fighting: bool = line_mode == LINE_FIGHT or line_mode == LINE_BOSS or line_mode == LINE_FRIEND
	# Where everything wants to be. The rest of this function changes its mind a few times.
	var left: Vector2 = Vector2(-swing * 1.0, 0.0)  # forward, outward
	var right: Vector2 = Vector2(1.1 + swing * 0.12, 0.0)
	var legs: Vector2 = Vector2(swing * 0.95, -swing * 0.95)
	var lean: float = -0.06 * stride - 0.16 * smoothstep(0.8, 1.3, pace / 6.0)
	var roll: float = sin(_walk_t) * 0.05 * stride
	var nod: Vector2 = Vector2.ZERO  # head: up, sideways
	var snap: float = ease_in  # how quickly limbs get there
	if is_local:
		nod = Vector2(clampf(_pitch * 0.6, -0.45, 0.5), clampf(wrapf(_yaw - _body.rotation.y, -PI, PI), -1.0, 1.0))
	else:
		nod = Vector2(sin(time * 0.6 + id) * 0.08, sin(time * 0.43 + id * 2.0) * 0.35)
	if sitting:
		legs = Vector2(1.3, 1.3)
	if seated:
		if driving and line_mode == LINE_NONE:
			left = Vector2(1.0 + sin(time * 3.0) * 0.04, -0.15)
	if held:
		var kick: float = sin(time * 18.0)
		left = Vector2(PI, 0.0)
		right = Vector2(PI, 0.0)
		legs = Vector2(kick * 0.8, -kick * 0.8)
		lean = kick * (0.35 if int(bait.phase) == 4 else 0.08)
		nod = Vector2(0.6, 0.0)
		snap = 1.0
	elif deep_down and not fainted:
		# Flat out. The free arm sweeps, the other points the harpoon.
		var hurry: float = 1.0 if pace + absf(rise) > 0.6 else 0.35
		var stroke: float = fmod(time * (0.4 + hurry * 0.75), 1.0)
		var sweep: float = smoothstep(0.0, 0.45, stroke) * (1.0 - smoothstep(0.55, 1.0, stroke))
		left = Vector2(PI - sweep * 2.5, 0.25 + sin(stroke * PI) * 0.9)
		right = Vector2(2.75 + sin(time * 1.7) * 0.05, 0.05)
		var beat: float = sin(time * (9.5 if hurry > 0.5 else 3.5)) * (0.55 if hurry > 0.5 else 0.3)
		legs = Vector2(beat, -beat)
		lean = lerpf(-0.55, clampf(-1.3 + rise * 0.09, -1.75, -0.6), hurry)
		roll = sin(time * 2.4) * 0.09
		nod = Vector2(0.75 * hurry + 0.15, 0.0)
		_body.position.y = 0.5
	elif wet and not fainted:
		if pace > 0.6:
			# Front crawl.
			left = Vector2(fposmod(-time * 5.5, TAU), 0.1)
			right = Vector2(fposmod(-time * 5.5 + PI, TAU), 0.1)
			var beat: float = sin(time * 14.0) * 0.45
			legs = Vector2(beat, -beat)
			lean = -0.95
			roll = sin(time * 5.5) * 0.2
			nod = Vector2(0.55, 0.0)
			_body.position.y = 0.35
			snap = 1.0
		else:
			# Treading water.
			left = Vector2(0.7 + sin(time * 3.2) * 0.3, 0.95 + cos(time * 3.2) * 0.25)
			right = Vector2(0.7 - sin(time * 3.2) * 0.3, 0.95 + cos(time * 3.2) * 0.25)
			legs = Vector2(sin(time * 4.0) * 0.5, -sin(time * 4.0) * 0.5)
			_body.position.y = sin(time * 2.0) * 0.05
	elif fighting:
		# Leaning back on the rod and winding for all it's worth.
		var wind: float = time * (15.0 if not is_local or Input.is_action_pressed("cast") else 3.0)
		left = Vector2(1.2 + sin(wind) * 0.24, -0.28 + cos(wind) * 0.12)
		right = Vector2(1.35 + sin(time * 9.0) * 0.06, 0.0)
		lean = 0.24 + sin(time * 9.0) * 0.05 + (0.1 if surging else 0.0)
		roll = sin(time * 4.3) * 0.06
		legs = Vector2(0.35, -0.25) if not sitting else legs
		_crank.rotation.x = -wind
	elif line_mode == LINE_BITE:
		left = Vector2(1.15, -0.2)
		lean = 0.1
	elif airborne:
		var up: float = clampf(rise / 5.0, -1.0, 1.0)
		left = Vector2(1.5 + up * 0.9, 0.55)
		legs = Vector2(0.75, -0.35) if up > 0.0 else Vector2(0.35, 0.15)
		lean = -0.12 * up
	elif is_local and act == "charge":
		# Winding up.
		right = Vector2(1.1 + charge * 1.5, 0.0)
		left = Vector2(0.9, -0.1)
		lean = charge * 0.2
	elif main.vital(id, 1) < 20.0 and pace < 1.5 and line_mode == LINE_NONE:
		# Hugging itself to keep warm.
		left = Vector2(1.35, -0.55)
		right = Vector2(1.25, -0.55)
		roll = sin(time * 45.0) * 0.02
		nod.x = -0.25
	var idle: bool = down and pace < 0.3 and line_mode == LINE_NONE and act == "idle" and not sitting and not held and not swimming() and not fainted
	_still = _still + delta if idle and _emote_t <= 0.0 and _clip == "" and _prize_t <= 0.0 else 0.0
	if _still > 5.0:
		_fidget_t -= delta
		if _fidget_t <= 0.0:
			_fidget = randi_range(0, 4)
			_fidget_t = 2.6
		var k: float = sin(clampf(1.0 - _fidget_t / 2.6, 0.0, 1.0) * PI)
		match _fidget:
			0:
				nod.y += sin(_fidget_t * 2.4) * 0.8 * k
			1:
				# A good stretch.
				left = left.lerp(Vector2(PI - 0.1, 0.2), k)
				lean += 0.16 * k
				nod.x += 0.4 * k
			2:
				legs.x = maxf(sin(time * 11.0), 0.0) * 0.35 * k
			3:
				# Something itches.
				left = left.lerp(Vector2(2.55 + sin(time * 22.0) * 0.12, -0.35), k)
				nod.y -= 0.2 * k
			_:
				roll += sin(time * 1.8) * 0.12 * k
	if place == "sleep":
		lean = 1.5
		left = Vector2(0.25, 0.1)
		right = Vector2(0.25, 0.1)
		legs = Vector2(0.05, 0.0)
		nod = Vector2(0.1, 0.35)
		_body.position.y = 0.1 + sin(time * 1.3) * 0.015
	if fainted:
		lean = -1.5
		_body.position.y = 0.3
		left = Vector2(0.4, 0.9)
		right = Vector2(0.4, 0.9)
		legs = Vector2(0.15, -0.1)
		nod = Vector2.ZERO
	var bend: float = -0.75 + sin(time * 1.6) * 0.02
	if is_local and act == "charge":
		bend = -0.75 + charge * 1.4
	elif line_mode == LINE_BITE:
		bend = -0.95 + sin(time * 30.0) * 0.13
	elif line_mode == LINE_FIGHT or line_mode == LINE_BOSS:
		bend = -0.45 + sin(time * 40.0) * 0.06 * (3.0 if surging else 1.0)
	_rod.rotation.x = lerpf(_rod.rotation.x, bend, ease_in)
	if _prize_t > 0.0 and not held and not fainted and not deep_down and not wet:
		# Both hands up: look at that!
		left = Vector2(PI - 0.25, 0.12)
		right = Vector2(PI - 0.25, 0.12)
		nod = Vector2(0.35, 0.0)
		lean = 0.08
		if not sitting:
			_body.position.y += absf(sin(_prize_t * 7.0)) * 0.12 * clampf(_prize_t - 0.9, 0.0, 1.0)
	var lifted: bool = _tool != null and bool(main.tools.raised.get(id, false)) and not held and not fainted
	_tool_t = maxf(_tool_t - delta, 0.0)
	var fishy: bool = _snack != null and not held and not fainted and not swimming()
	if fishy:
		# Holding it up by the tail, then right back behind the ear.
		right = Vector2(1.45 + sin(time * 9.0) * 0.05, 0.12)
		if is_local and act == "heave":
			right = Vector2(1.6 + charge * 1.7, 0.1)
			left = Vector2(1.3, -0.1)
			lean = 0.1 + charge * 0.2
	if lifted and _prize_t <= 0.0:
		match _tool_id:
			1:
				left = Vector2(1.72, -0.42)
				nod.y = 0.0
			3:
				# Held out in front, swinging a little.
				left = Vector2(1.25 + sin(time * 2.1) * 0.05 + swing * 0.1, 0.2)
			4:
				left = Vector2(PI - 0.08 + sin(time * 1.9) * 0.03, -0.12)
			6:
				left = Vector2(1.35, -0.35)
				nod = Vector2(-0.3, 0.3)
	if _clip != "":
		_clip_k += delta / float(CLIPS[_clip])
		if _clip_k >= 1.0 or held or fainted:
			_clip = ""
		else:
			snap = clampf(delta * 26.0, 0.0, 1.0)
			var k: float = _clip_k
			var hump: float = sin(k * PI)
			match _clip:
				"cast":
					var throw: float = smoothstep(0.0, 0.35, k)
					right.x = lerpf(2.7, 0.75, throw) if k < 0.6 else 1.1
					left.x = lerpf(-0.4, 0.6, throw)
					lean = lerpf(0.2, -0.28, throw) * (1.0 - smoothstep(0.6, 1.0, k))
					_rod.rotation.x = lerpf(lerpf(0.7, -1.75, throw), -0.75, smoothstep(0.5, 1.0, k))
				"hook":
					lean = 0.42 * hump
					right.x = 1.1 + 1.0 * hump
					left.x = 1.4
					_rod.rotation.x = -0.75 + 1.25 * hump
				"reach":
					left = Vector2(1.0 + hump * 0.4, -0.15)
					lean = -0.75 * hump
					legs = Vector2(0.25, -0.35) * hump if not sitting else legs
				"eat":
					left = Vector2(2.25 + sin(time * 16.0) * 0.14, -0.62)
					nod = Vector2(0.12 + sin(time * 16.0) * 0.08, 0.0)
				"hurt":
					left = Vector2(1.7, 1.1) * hump
					lean = 0.5 * hump
					roll = sin(k * 30.0) * 0.16 * (1.0 - k)
					nod = Vector2(0.4 * hump, 0.0)
				"buy":
					left = Vector2(PI - 0.2, 0.15)
					_body.position.y += absf(sin(k * TAU)) * 0.25
				"shot":
					right = Vector2(2.75 + 0.55 * (1.0 - k), 0.05)
					if _tool_t > 0.0:
						# That was the grappling hook, not the harpoon.
						right = Vector2(1.1, 0.0)
						left = Vector2(1.75 + 0.4 * (1.0 - k), -0.1)
					lean += 0.22 * (1.0 - k)
				"heave":
					var fling: float = smoothstep(0.0, 0.4, k)
					right = Vector2(lerpf(3.0, 0.7, fling), 0.0)
					left = Vector2(lerpf(1.3, -0.5, fling), 0.0)
					lean = lerpf(0.2, -0.35, fling) * (1.0 - smoothstep(0.6, 1.0, k))
				"dig":
					# Down, and up over the shoulder, twice.
					var heave: float = sin(k * TAU * 2.0 - PI * 0.5) * 0.5 + 0.5
					left = Vector2(lerpf(0.45, 1.7, heave), -0.25)
					right = Vector2(lerpf(0.6, 1.5, heave), -0.35)
					lean = lerpf(-0.75, 0.05, heave)
					legs = Vector2(0.35, -0.3)
				"flare":
					left = Vector2(PI - 0.1, 0.05 + 0.3 * smoothstep(0.25, 0.4, k) * (1.0 - k))
					lean = 0.1 * hump
					nod = Vector2(0.45, 0.0)
				"wake":
					nod.y = sin(k * 34.0) * 0.5 * (1.0 - k)
					left = Vector2(2.4, -0.3)
	if _inside and deep_down:
		# The body lies flat in the water, but these eyes look straight ahead.
		left.x -= 1.3
		right.x = maxf(right.x - 1.3, 1.1)
	if _emote_t > 0.0:
		_emote_t -= delta
		if held or fainted or sitting or pace > 1.5 or line_mode != LINE_NONE or swimming():
			_emote_t = 0.0
	if _emote_t > 0.0:
		_body.rotation.z = 0.0
		_pose(time)
	else:
		# Angles go the short way round, so an arm never spins through the body.
		_arm_l.rotation = Vector3(lerp_angle(_arm_l.rotation.x, left.x, snap), 0, lerpf(_arm_l.rotation.z, -left.y, snap))
		_arm_r.rotation = Vector3(lerp_angle(_arm_r.rotation.x, right.x, snap), 0, lerpf(_arm_r.rotation.z, right.y, snap))
		_leg_l.rotation.x = lerpf(_leg_l.rotation.x, legs.x, maxf(snap, clampf(delta * 22.0, 0.0, 1.0)))
		_leg_r.rotation.x = lerpf(_leg_r.rotation.x, legs.y, maxf(snap, clampf(delta * 22.0, 0.0, 1.0)))
		_body.rotation.z = lerpf(_body.rotation.z, roll, clampf(delta * 14.0, 0.0, 1.0))
	_body.rotation.x = lerpf(_body.rotation.x, lean, maxf(ease_in, snap if _clip != "" else 0.0))
	_head.rotation.x = lerpf(_head.rotation.x, nod.x, clampf(delta * 9.0, 0.0, 1.0))
	_head.rotation.y = lerpf(_head.rotation.y, nod.y, clampf(delta * 9.0, 0.0, 1.0))
	_rod.visible = place != "sleep" and place != "gun" and not (place == "sit" and act == "idle" and line_mode == LINE_NONE) and not held and not fainted and _emote_t <= 0.0 and not deep_down and not (wet and pace > 0.6) and _prize_t <= 0.0 and not (_tool_t > 0.0 and _tool_id == 2)
	if fishy:
		_rod.visible = false
	if _snack != null:
		_snack.visible = fishy and _clip != "heave" and _prize_t <= 0.0
	if _tool != null:
		# Lanterns hang and screens face you, whatever the arm is doing.
		_tool.rotation.x = -_arm_l.rotation.x - _body.rotation.x if _tool_id == 3 or _tool_id == 6 else 0.0
		_tool.visible = (lifted or _tool_t > 0.0) and _prize_t <= 0.0
	_gun.visible = deep_down and not fainted
	_blink -= delta
	if _blink < -0.12:
		_blink = randf_range(1.5, 5.0)
	for eye in _eyes:
		eye.scale.y = 0.1 if _blink < 0.0 or fainted or (resting >= 0 and Ship.SPOTS[resting][0] == "sleep") else (1.4 if held or _prize_t > 0.6 or line_mode == LINE_BITE else 1.0)
	_bang_t = maxf(_bang_t - delta, 0.0)
	_bang.visible = _bang_t > 0.0 and line_mode == LINE_BITE
	if _bang.visible:
		var age: float = 1.1 - _bang_t
		_bang.position.y = 2.55 + absf(sin(age * 9.0)) * 0.22
		_bang.scale = Vector3.ONE * (1.0 + 0.7 * maxf(1.0 - age * 6.0, 0.0))
	_animate_water(delta, pace)
	_animate_pet(delta)
	if _prize_t > 0.0:
		_prize_t -= delta
		if is_instance_valid(_prize):
			var age: float = 2.4 - _prize_t
			# Bursts out of the water, flaps about, then goes into the basket.
			var pop: float = 1.0 + 0.45 * sin(minf(age * 5.0, PI)) if age > 0.15 else age / 0.15
			var away: float = smoothstep(0.45, 0.0, _prize_t)
			_prize.scale = _prize_size * maxf(pop * (1.0 - away * 0.8), 0.05)
			_prize.rotation.y += delta * 2.6
			_prize.rotation.z = sin(age * 26.0) * 0.4 * (1.0 - away) * (1.0 - smoothstep(0.8, 2.0, age) * 0.7)
			var basket: Vector3 = Vector3(0, 1.0, 0.42).rotated(Vector3.UP, _body.rotation.y)
			var shown: Vector3 = Vector3(0, 2.35 + sin(_prize_t * 4.0) * 0.08, 0)
			if _inside:
				# Held out where you can see it.
				shown = _pivot.position + Basis.from_euler(Vector3(_pitch, _yaw, 0)) * Vector3(0, 0.05, -1.7)
				basket = shown + Vector3(0, -1.2, 0)
			_prize.position = shown.lerp(basket, away)
			if _prize_t <= 0.0:
				_prize.queue_free()
	_show_snack(int(main.cooler.hands.get(id, -1)))
	var stats: Array = main.stats_of(id)
	if stats.size() > 4:
		var bag: int = stats[3]
		_stick.albedo_color = main.rod_of(id)[7]
		if stats.size() > 11:
			_wear(int(stats[10]))
			_adopt(int(stats[11]))
		if stats.size() > 13:
			_carry(int(stats[13]))
		if stats.size() > 14:
			dress(stats[14], _crew_color)
		_name_tag.text = title if bag == 0 else "%s\n%d in bag" % [title, bag]
		if fainted:
			_name_tag.text = "%s\nPASSED OUT" % title
		for i in _tails.size():
			_tails[i].visible = i < int(stats[4])
	if is_local:
		shake = maxf(shake - delta * 0.9, 0.0)
		var rattle: float = shake * 0.25 if main.prefs.shake else 0.0
		cam.h_offset = randf_range(-1.0, 1.0) * rattle
		cam.v_offset = randf_range(-1.0, 1.0) * rattle
		var glass: bool = main.tools.zooming()
		# Your own head would only be in the way.
		_body.visible = not glass or cam.fov > 50.0
		var wide: float = 15.0 if glass else (78.0 if pace > 7.5 else 72.0) + 4.0 * _near
		cam.fov = lerpf(cam.fov, 64.0 if act == "fight" else wide, clampf(delta * (9.0 if glass or cam.fov < 60.0 else 4.0), 0.0, 1.0))
		main.world.clear = lerpf(main.world.clear, 0.45 if main.tools.up(id, main.tools.LANTERN) else (0.7 if glass else 1.0), clampf(delta * 3.0, 0.0, 1.0))
		_look_out(delta, pace)
	_draw_line(time)


## Moves the camera between the two views. In first person the arms and whatever they hold
## follow your eyes, and the rest of the body is put out of sight. Everyone else still sees all of you.
func _look_out(delta: float, pace: float) -> void:
	# Fainting and dancing are better seen from outside.
	# Below deck and in the wheelhouse, a camera over your shoulder would only show you planks.
	# At a cannon you look along the barrel.
	var gunner: bool = resting >= 0 and Ship.SPOTS[resting][0] == "gun"
	var walls: bool = afoot and resting < 0 and Ship.indoors(deck_pos)
	var want: bool = (bool(main.prefs.first) or walls or gunner) and (resting < 0 or gunner) and not fainted and _emote_t <= 0.0 and main.phase != "won" and main.phase != "lost"
	_near = move_toward(_near, 1.0 if want else 0.0, delta * 3.5)
	var k: float = smoothstep(0.0, 1.0, _near)
	var eye: float = 1.5 * _frame.y
	if seated and not on_ship and Kit.BOATS[int(main.boats[main.seat_of(id)[0]].type)][6] > 1.1:
		eye += 0.35  # over the wheelhouse roof
	if gunner:
		eye += 0.45  # over the rail
	# At the wheel of a ship you need to see the ship.
	_far_back = move_toward(_far_back, 1.0 if on_ship and driving else 0.0, delta * 1.4)
	var away: float = smoothstep(0.0, 1.0, _far_back)
	_boom.spring_length = lerpf(lerpf(5.0, 14.0, away), 0.0, k)
	_pivot.position.y = lerpf(lerpf(1.35 if resting >= 0 else 2.2, 4.6, away), eye, k)
	if afoot and k < 0.99:
		# Walls and decks on board aren't physics, so the camera has to be told about them.
		var seat: Array = main.seat_of(id)
		if not seat.is_empty():
			var from: Vector3 = main.on_boat(int(seat[0]), _pivot.global_position)
			var to: Vector3 = main.on_boat(int(seat[0]), _pivot.global_position + _pivot.global_transform.basis.z * _boom.spring_length)
			_boom.spring_length = minf(_boom.spring_length, Ship.sight(from, to))
	var was: bool = _inside
	_inside = _near > 0.85 and want and main.cut == ""
	if _inside != was or _fresh_parts:
		_fresh_parts = false
		_head.visible = not _inside
		_torso.visible = not _inside
		_leg_l.visible = not _inside
		_leg_r.visible = not _inside
		_arm_l.visible = true
		if _snack != null:
			_snack.position = Vector3(0, -0.62, 0)
			_snack.basis = Basis.IDENTITY.scaled(Vector3.ONE * 0.8)
		_shade(not _inside)
	_bubbles.position.y = 0.8 if _inside else 1.5
	if not _inside:
		return
	if main.prefs.shake:
		# Footsteps.
		var stride: float = clampf(pace / 6.0, 0.0, 1.0) if _footing() else 0.0
		cam.v_offset += absf(sin(_walk_t)) * 0.05 * stride
		cam.h_offset += sin(_walk_t) * 0.025 * stride
	var turned: Basis = Basis.from_euler(Vector3(_pitch, _yaw, 0))
	_body.rotation = Vector3(_pitch, _yaw, 0)
	# Shoulders come up and forward a little, or your hands would never be in view.
	_body.position = Vector3(0, eye, 0) - turned * Vector3(0, 1.5 * _frame.y - 0.1, 0.4)
	# An arm that's only hanging there would block the corner of the screen.
	_arm_l.visible = absf(wrapf(_arm_l.rotation.x, -PI, PI)) > 0.7
	if _snack != null:
		# Lifted clear of the hand, side on, so you can see which fish it is.
		_snack.position = Vector3(-0.12, -0.6, -0.2)
		_snack.basis = Basis(Vector3(0, -1, 0), Vector3(0, 0, -1), Vector3(1, 0, 0)).scaled(Vector3.ONE * 0.8)
	if _tool != null and _tool.visible and (_tool_id == 3 or _tool_id == 6):
		# Up where you can see them.
		_arm_l.rotation.x = 1.75
	if _tool != null and _tool_id == 3:
		_tool.rotation.x = -_arm_l.rotation.x - _pitch
	elif _tool != null and _tool_id == 6:
		_tool.rotation.x = -_arm_l.rotation.x


## Two floating arms shouldn't cast a shadow. Remembers what each part did before.
func _shade(on: bool) -> void:
	for part: GeometryInstance3D in _body.find_children("*", "GeometryInstance3D", true, false):
		if not on:
			if not part.has_meta("shade"):
				part.set_meta("shade", part.cast_shadow)
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif part.has_meta("shade"):
			part.cast_shadow = part.get_meta("shade")


func emote(kind: int) -> void:
	_emote = kind
	_emote_t = 6.0 if kind == 4 else 2.6


func _pose(time: float) -> void:
	match _emote:
		1:
			_arm_l.rotation.x = PI
			_arm_l.rotation.z = sin(time * 11.0) * 0.45
		2:
			var beat: float = time * 7.5
			_arm_l.rotation.x = 1.6 + sin(beat) * 1.2
			_arm_r.rotation.x = 1.6 - sin(beat) * 1.2
			_leg_l.rotation.x = sin(beat) * 0.6
			_leg_r.rotation.x = -sin(beat) * 0.6
			_body.rotation.z = sin(beat) * 0.16
			_body.position.y = absf(sin(beat)) * 0.14
		3:
			_arm_l.rotation.x = PI
			_arm_r.rotation.x = PI
			_arm_l.rotation.z = -0.35
			_arm_r.rotation.z = 0.35
			_body.position.y = absf(sin(time * 8.0)) * 0.28
		4:
			_body.position.y = -0.36
			_leg_l.rotation.x = 1.45
			_leg_r.rotation.x = 1.45
			_arm_l.rotation.x = 0.5
			_arm_r.rotation.x = 0.5


## Where the middle of the screen meets the lake or the ground.
func look_spot() -> Vector3:
	var from: Vector3 = cam.global_position
	var look: Vector3 = -cam.global_transform.basis.z
	var level_y: float = 150.2 if main.phase == "vault" else 0.3
	if look.y < -0.02:
		var there: Vector3 = from + look * ((level_y - from.y) / look.y)
		if there.distance_to(from) < 90.0:
			return there
	var flat: Vector3 = Vector3(look.x, 0, look.z).normalized() * 60.0
	return Vector3(from.x + flat.x, level_y, from.z + flat.z)


func _animate_water(delta: float, pace: float) -> void:
	var wet: bool = swimming()
	_bubbles.emitting = under()
	if _torch != null:
		_torch.visible = cam.global_position.y < -7.0
	if wet != _was_wet:
		_was_wet = wet
		if wet:
			main.sfx.play("splash", randf_range(0.9, 1.1))
			main.world.splash(global_position, 1.8)
	_ripple_t -= delta
	if _ripple_t <= 0.0:
		_ripple_t = 0.45
		if wet and pace > 0.5 and not under():
			main.world.ripple(global_position, 1.3)
		if line_mode == LINE_FIGHT:
			main.world.splash(_line_pos, randf_range(0.5, 1.0))
		elif line_mode == LINE_WAIT and randf() < 0.25:
			main.world.ripple(_line_pos, 0.8)


func _draw_line(time: float) -> void:
	_line_mesh.clear_surfaces()
	_bobber.visible = line_mode == LINE_WAIT or line_mode == LINE_BITE
	if line_mode == LINE_NONE:
		return
	var from: Vector3 = _tip.global_position
	var to: Vector3 = _line_pos
	var sag: float = 0.0
	match line_mode:
		LINE_WAIT:
			to.y = main.world.level_at(to.x, to.z) + 0.08 + sin(time * 2.0) * 0.05
			sag = 0.9
		LINE_BITE:
			to.y = -0.12 + sin(time * 30.0) * 0.18
			sag = 0.15
		LINE_FIGHT:
			to += Vector3(sin(time * 3.1) * 1.3, 0, cos(time * 2.3) * 1.3)
			to.y = -0.1
		LINE_FRIEND:
			if not main.players.has(_line_target):
				return
			to = main.players[_line_target].global_position + Vector3(0, 1.0, 0)
		LINE_BOSS:
			to = main.boss_anchor()
	_bobber.global_position = to
	var viewer: Camera3D = get_viewport().get_camera_3d()
	if viewer == null:
		return
	var eye: Vector3 = viewer.global_position
	var along: Vector3 = to - from
	_line_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 17:
		var k: float = i / 16.0
		var p: Vector3 = from.lerp(to, k)
		p.y -= sin(k * PI) * sag
		var away: float = p.distance_to(eye)
		var side: Vector3 = along.cross(p - eye).normalized() * maxf(0.006, away * 0.0011)
		_line_mesh.surface_add_vertex(p - side)
		_line_mesh.surface_add_vertex(p + side)
	_line_mesh.surface_end()
