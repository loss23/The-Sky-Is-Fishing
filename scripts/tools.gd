extends Node
## Things you carry in your free hand and use with Q. The crew owns them, and everyone picks their own.
## Names starting with srv run on the host. The host checks every use again.

const Kit := preload("res://scripts/kit.gd")

const SPYGLASS: int = 1
const SHOVEL: int = 2
const LANTERN: int = 3
const UMBRELLA: int = 4
const NET: int = 5
const FINDER: int = 6
const FLARE: int = 7
const GRAPPLE: int = 8
const RADIO: int = 9

## Seconds before each can be used again, in the same order. 0 means any time.
const REST: Array[float] = [0.0, 0.0, 9.0, 0.0, 12.0, 45.0, 0.0, 40.0, 5.0, 0.0]
const NET_REACH: float = 14.0
const ROPE_REACH: float = 26.0
const WORM_CASTS: int = 3

var main: Node3D
var raised: Dictionary = {}  # id -> whether that player is holding theirs up
var rests: Dictionary = {}  # this player's own tools: seconds left
var aim: Vector3 = Vector3.INF  # what the grappling hook would catch on
var lit: bool = false

var _sent: bool = false
var _ropes: Dictionary = {}  # id -> [mesh, where to, seconds left]
# Host only
var _ready_at: Dictionary = {}
var _holes: Array[Vector3] = []
var _worms: Dictionary = {}


func held_by(pid: int) -> int:
	var row: Array = main.stats_of(pid)
	return int(row[13]) if row.size() > 13 else 0


## Is this player holding up this very thing?
func up(pid: int, kind: int) -> bool:
	return bool(raised.get(pid, false)) and held_by(pid) == kind


func zooming() -> bool:
	return up(multiplayer.get_unique_id(), SPYGLASS)


# ------------------------------------------------------------------ this player's hands

func _physics_process(delta: float) -> void:
	if main.phase == "menu":
		raised.clear()
		rests.clear()
		lit = false
		_sent = false
		main.world.clear = 1.0
		return
	if main.crew.is_empty() or main.frozen() or main.cut != "":
		return
	for which: int in rests:
		rests[which] = maxf(float(rests[which]) - delta, 0.0)
	var me: Node3D = main.my_player()
	if me == null or me.cam == null:
		return
	var kind: int = held_by(me.id)
	if main.using_pad and main.cooler.hand != 0:
		# Controllers have no wheel, so this button turns through the fish instead.
		kind = 0
		if main.controls_on() and Input.is_action_just_pressed("tool"):
			main.cooler.swap(1)
	var able: bool = kind > 0 and (main.playing() or main.phase == "shop") and not me.fainted and main.bait_held_by(me.id).is_empty()
	var on: bool = able and main.controls_on()
	var want: bool = false
	aim = Vector3.INF
	match kind:
		SPYGLASS, FINDER:
			want = on and me.act == "idle" and not me.swimming() and Input.is_action_pressed("tool")
		UMBRELLA:
			want = on and me.act == "idle" and not me.swimming() and Input.is_action_pressed("tool") and left(UMBRELLA) <= 0.0
		LANTERN:
			if on and Input.is_action_just_pressed("tool"):
				lit = not lit
				main.sfx.play("tick", 0.7)
			want = lit and able
		RADIO:
			if on and Input.is_action_just_pressed("tool"):
				main.radio.turn()
				me.show_tool(2.5)
		GRAPPLE:
			if on and main.playing() and me.act == "idle" and not me.seated:
				aim = _anchor(me)
	if want != _sent:
		_sent = want
		raised[me.id] = want
		_ask_raise.rpc_id(1, want)
	if on and main.playing() and Input.is_action_just_pressed("tool") and [SHOVEL, NET, FLARE, GRAPPLE].has(kind):
		_try(me, kind)


func left(kind: int) -> float:
	return float(rests.get(kind, 0.0))


func _try(me: Node3D, kind: int) -> void:
	if me.act != "idle":
		main.hud.toast("Your hands are full. Reel in first", 0)
		return
	if left(kind) > 0.0:
		main.sfx.play("tick", 0.6)
		return
	var at: Vector3 = me.global_position
	match kind:
		SHOVEL:
			at += Vector3(0, 0, -0.9).rotated(Vector3.UP, me.facing())
			if me.seated or me.swimming() or main.world.on_dock(at) or main.world.height(at.x, at.z) < 0.15:
				main.hud.toast("You need dry land to dig in", 0)
				return
		NET:
			if me.under():
				main.hud.toast("The net only works from above", 0)
				return
			at = net_spot(me)
			if not main.world.is_water(at):
				main.hud.toast("Aim the net at open water", 0)
				return
		FLARE:
			if me.under():
				main.hud.toast("Flares don't burn down here", 0)
				return
			at += Vector3(0, 1.4, 0)
		GRAPPLE:
			if not aim.is_finite():
				main.hud.toast("Climb out of the boat first" if me.seated else "Nothing to catch on. Aim at land, a dock or a boat", 0)
				return
			at = aim
	_ask_use.rpc_id(1, kind, at)


## Where the net would land: where you're looking, or as far that way as you can throw.
func net_spot(me: Node3D) -> Vector3:
	var out: Vector3 = me.look_spot() - me.global_position
	out.y = 0.0
	out = out.limit_length(NET_REACH)
	return Vector3(me.global_position.x + out.x, 0.0, me.global_position.z + out.z)


## The spot in the middle of the screen, if the hook would hold there.
func _anchor(me: Node3D) -> Vector3:
	var from: Vector3 = me.cam.global_position
	var look: Vector3 = -me.cam.global_transform.basis.z
	var best: Vector3 = Vector3.INF
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + look * (ROPE_REACH + 6.0), 1)
	var hit: Dictionary = me.get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		best = hit.position
	for b: Dictionary in main.boats:
		var there: Vector3 = b.pos + Vector3(0, 0.5, 0)
		var to: Vector3 = there - from
		if look.angle_to(to) < 1.7 / maxf(to.length(), 1.0) and (not best.is_finite() or to.length() < from.distance_to(best)):
			best = there
	if not best.is_finite() or best.y > 4.5:
		return Vector3.INF
	var far: float = best.distance_to(me.global_position)
	return best if far > 3.0 and far < ROPE_REACH else Vector3.INF


## What the spyglass is pointed at: [name, distance], or an empty list.
func sighted(me: Node3D) -> Array:
	var from: Vector3 = me.cam.global_position
	var look: Vector3 = -me.cam.global_transform.basis.z
	var best: Array = []
	var least: float = 0.12
	for sight: Array in _sights(me):
		var to: Vector3 = sight[0] - from
		var off: float = look.angle_to(to)
		if off < least:
			least = off
			best = [sight[1], int(me.global_position.distance_to(sight[0]))]
	return best


func _sights(me: Node3D) -> Array:
	var world: Node3D = main.world
	var out: Array = []
	for isle: Dictionary in world.isles:
		out.append([isle.pos + Vector3(0, 1.0, 0), isle.name])
	if world.deep:
		for isle: Dictionary in world.ocean.isles_near(me.global_position, 600.0):
			out.append([isle.pos + Vector3(0, 1.0, 0), isle.name if main.crew.charted.has(isle.key) else "An island nobody has charted"])
	if main.undertow_up():
		out.append([main.undertow_spot() + Vector3(0, 4.0, 0), "The Undertow"])
	if main.heron_up():
		out.append([world.heron.torso().global_position, "The Night Heron"])
	if world.shark.visible:
		out.append([world.shark.global_position, "Shark"])
	if world.bubbling().is_finite():
		out.append([world.bubbling(), "Bubbling water: rare fish"])
	for lid: int in main.loot:
		if main.loot[lid][1].y > -1.0:
			out.append([main.loot[lid][1], "Something to pick up"])
	for wid: int in main.wood:
		out.append([main.wood[wid], "Driftwood"])
	for id: int in main.pots:
		out.append([main.pots[id][0], "Crab pot: %d inside" % int(main.pots[id][1])])
	for b: Dictionary in main.boats:
		if not b.seats.has(me.id):
			out.append([b.pos, Kit.BOATS[int(b.type)][0]])
	for pid: int in main.players:
		if pid != me.id:
			out.append([main.players[pid].global_position + Vector3(0, 1.0, 0), main.who(pid)])
	return out


## The likeliest bites where you're looking, best first, as [fish, percent].
func bites(me: Node3D) -> Array:
	var spot: Vector3 = me.look_spot()
	spot.y = 0.0
	if not main.world.is_water(spot):
		return []
	var weights: Array[float] = main.odds(main.rare_at(me.id, spot), main.world.area_kind(spot))
	var total: float = 0.0
	var out: Array = []
	for i in weights.size():
		total += weights[i]
		if weights[i] > 0.0:
			out.append([i, weights[i]])
	out.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) > float(b[1]))
	out = out.slice(0, 4)
	for row: Array in out:
		row[1] = int(round(float(row[1]) / maxf(total, 0.001) * 100.0))
	return out


# ------------------------------------------------------------------ host: what they do

func srv_new_day() -> void:
	_holes.clear()
	_worms.clear()


func srv_new_run() -> void:
	srv_new_day()
	_ready_at.clear()


## Tells someone who just joined who has what up.
func srv_welcome(pid: int) -> void:
	for other: int in raised:
		if raised[other]:
			_set_raised.rpc_id(pid, other, true)


func _sender() -> int:
	var pid: int = multiplayer.get_remote_sender_id()
	return pid if pid != 0 else multiplayer.get_unique_id()


func _rested(pid: int, kind: int) -> bool:
	return main._clock >= float(_ready_at.get("%d/%d" % [pid, kind], 0.0))


func _srv_rest(pid: int, kind: int) -> void:
	# A hair less than the client waits, so a click right on time never bounces.
	_ready_at["%d/%d" % [pid, kind]] = main._clock + REST[kind] - 0.2
	_resting.rpc_id(pid, kind, REST[kind])


@rpc("any_peer", "call_local", "reliable")
func _ask_raise(on: bool) -> void:
	var pid: int = _sender()
	if main.hosting() and main._srv.has(pid):
		_set_raised.rpc(pid, on)


@rpc("any_peer", "call_local", "reliable")
func _ask_use(kind: int, at: Vector3) -> void:
	var pid: int = _sender()
	if not main.hosting() or not main._srv.has(pid) or not main.players.has(pid) or not at.is_finite():
		return
	var p: Dictionary = main._srv[pid]
	if not main.playing() or int(p.tool) != kind or not main.owns("tool", kind):
		return
	if p.down > 0.0 or p.fs != "idle" or main._held_bait(pid) != 0 or not _rested(pid, kind):
		return
	if at.distance_to(main.players[pid].global_position) > ROPE_REACH + 4.0:
		return
	var done: bool = false
	match kind:
		SHOVEL:
			done = _srv_dig(pid, at)
		NET:
			done = _srv_net(pid, at)
		FLARE:
			done = _srv_flare(pid)
		GRAPPLE:
			done = _srv_grapple(pid, at)
	if done:
		_srv_rest(pid, kind)


func _srv_dig(pid: int, at: Vector3) -> bool:
	var world: Node3D = main.world
	var here: Vector3 = main.players[pid].global_position
	at.y = world.height(at.x, at.z)
	if at.y < 0.1 or world.on_dock(at) or at.distance_to(here) > 3.5 or not main.seat_of(pid).is_empty():
		return false
	for hole: Vector3 in _holes:
		if hole.distance_to(at) < 6.0:
			main._note.rpc_id(pid, "Somebody already dug around here. Try farther off", "tick")
			return false
	_holes.append(at)
	_dug.rpc(pid, at)
	var p: Dictionary = main._srv[pid]
	# Other islands have better things buried in them.
	var abroad: bool = world.area_at(at) > 0 or (world.deep and not world.ocean.isle_at(at).is_empty())
	var roll: float = randf()
	if roll < (0.14 if abroad else 0.05):
		var sum: int = randi_range(30, 60)
		main.crew.wallet = int(main.crew.wallet) + sum
		main._crew_dirty = true
		main._srv_job("dig", 1)
		main._note.rpc_id(pid, "Buried treasure!  +%d coins" % sum, "win")
	elif roll < 0.4:
		var few: int = randi_range(3, 8) * (2 if abroad else 1)
		main.crew.wallet = int(main.crew.wallet) + few
		main._crew_dirty = true
		main._note.rpc_id(pid, "Old coins.  +%d" % few, "bank")
	elif roll < 0.62:
		_worms[pid] = WORM_CASTS
		main._note.rpc_id(pid, "Worms! Your next %d casts bite twice as fast" % WORM_CASTS, "catch")
	elif roll < 0.76 and int(p.wood) < main.MAX_WOOD:
		p.wood = int(p.wood) + 1
		main._send_vitals()
		main._note.rpc_id(pid, "Driftwood, for the campfire", "catch")
	elif roll < 0.88 and main.pack.srv_add(pid, Kit.CRAB, 6, 0.3):
		main._note.rpc_id(pid, "A crab! It was asleep. It's in your bag now, and furious", "catch")
	else:
		main._note.rpc_id(pid, ["Sand. Mostly sand", "A smaller hole, inside the hole", "One left boot. Not even your size"][randi() % 3], "tick")
	return true


## Lots of small fish at once. Anything big swims off before the net closes.
func _srv_net(pid: int, at: Vector3) -> bool:
	at.y = 0.0
	var here: Vector3 = main.players[pid].global_position
	if not main.world.is_water(at) or Vector2(at.x - here.x, at.z - here.z).length() > NET_REACH + 2.0:
		return false
	var p: Dictionary = main._srv[pid]
	var tries: int = randi_range(2, 4)
	if main._event_kind == "frenzy" or (main._spot_on and at.distance_to(main._spot) < 5.0):
		tries += 2
	var got: Array = []
	var sum: int = 0
	for i in tries:
		var fish: int = main._pick_fish(0.0, main.world.area_kind(at))
		var row: Array = Kit.FISH[fish]
		if fish == Kit.FUSEFISH or int(row[1]) > 18:
			continue
		var big: float = randf_range(0.6, 0.9)
		var worth: int = maxi(int(round(int(row[1]) * big)), 1)
		var kg: float = float(row[9]) * pow(big, 3.0)
		if not main.pack.srv_add(pid, fish, worth, kg):
			break
		got.append([fish, kg])
		sum += worth
		p.caught += 1
		main.voyage.srv_landed(fish)
		main._kinds[fish] = true
		main._srv_job("count", 1)
		main._srv_job("kinds", main._kinds.size(), true)
	main._dirty = true
	_netted.rpc(pid, at, got, sum)
	return true


## Bright, loud, and nothing with wings or fins likes it.
func _srv_flare(pid: int) -> bool:
	var here: Vector3 = main.players[pid].global_position
	var fled: PackedStringArray = PackedStringArray()
	if main._shark_on and main._shark_pos().distance_to(here) < 50.0:
		main._shark_rest = maxf(main._shark_rest, 25.0)
		fled.append("the shark")
	var gulls: bool = false
	for other: int in main._srv:
		if main._srv[other].gull and main.players.has(other) and main.players[other].global_position.distance_to(here) < 40.0:
			main._srv_gull_result(other, true)
			gulls = true
	if gulls:
		fled.append("the gulls")
	main._gull_t = maxf(main._gull_t, 40.0)
	if main.heron_up():
		main._stab_t += 8.0
		fled.append("the heron")
	_flared.rpc(pid, " and ".join(fled))
	return true


func _srv_grapple(pid: int, at: Vector3) -> bool:
	if at.y > 5.0 or not main.seat_of(pid).is_empty():
		return false
	_zipped.rpc(pid, at)
	return true


## True if an open umbrella takes the hit from lightning, a sky hook or a falling feather.
func srv_shield(pid: int, type: int) -> bool:
	if not [0, 1, 5].has(type) or not up(pid, UMBRELLA) or not _rested(pid, UMBRELLA):
		return false
	_srv_rest(pid, UMBRELLA)
	_blocked.rpc(pid)
	return true


## How much of the cold gets through.
func srv_chill(pid: int) -> float:
	if up(pid, LANTERN):
		return 0.65
	if up(pid, UMBRELLA) and main.kind_of_day() == 3:
		return 0.6
	return 1.0


## Fresh worms on the hook. Returns how much of the usual wait is left.
func srv_bait(pid: int) -> float:
	var few: int = int(_worms.get(pid, 0))
	if few < 1:
		return 1.0
	_worms[pid] = few - 1
	return 0.5


# ------------------------------------------------------------------ news from the host

@rpc("authority", "call_local", "reliable")
func _set_raised(pid: int, on: bool) -> void:
	# This player already knows about their own hands.
	if pid != multiplayer.get_unique_id():
		raised[pid] = on


@rpc("authority", "call_local", "reliable")
func _resting(kind: int, seconds: float) -> void:
	rests[kind] = seconds


@rpc("authority", "call_local", "reliable")
func _dug(pid: int, at: Vector3) -> void:
	if main.players.has(pid):
		main.players[pid].show_tool(1.1)
		main.players[pid].act_out("dig")
	main.sfx.play("splash", 1.5)
	var pit: Node3D = Node3D.new()
	main.world.add_child(pit)
	pit.position = at
	Kit.add(pit, Kit.tube(0.42, 0.42, 0.04), Color(0.16, 0.1, 0.07), Vector3(0, 0.04, 0))
	for i in 7:
		var a: float = TAU * i / 7.0
		var clod: MeshInstance3D = Kit.add(pit, Kit.ball(0.16), Color(0.42, 0.29, 0.18).lightened(0.05 * (i % 3)), Vector3(sin(a) * 0.5, 0.06, cos(a) * 0.5))
		clod.scale = Vector3(1.2, 0.7, 1.0)
	pit.scale = Vector3.ONE * 0.05
	var tw: Tween = pit.create_tween()
	tw.tween_interval(0.3)
	tw.tween_callback(main.world.dust.bind(at, 14))
	tw.tween_property(pit, "scale", Vector3.ONE, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(75.0)
	tw.tween_property(pit, "scale", Vector3(1.0, 0.02, 1.0), 1.5)
	tw.tween_callback(pit.queue_free)


@rpc("authority", "call_local", "reliable")
func _netted(pid: int, at: Vector3, got: Array, sum: int) -> void:
	main.sfx.play("cast", 0.75)
	var from: Vector3 = at + Vector3(0, 1.5, 0)
	if main.players.has(pid):
		from = main.players[pid].global_position + Vector3(0, 1.8, 0)
		main.players[pid].show_tool(0.5)
		main.players[pid].act_out("cast")
	var web: Node3D = Node3D.new()
	main.world.add_child(web)
	web.position = from
	for i in 4:
		Kit.no_shadow(Kit.add(web, Kit.ring(0.55 + i * 0.6, 0.6 + i * 0.6), Color(0.93, 0.86, 0.68), Vector3(0, -0.12 * i, 0)))
	for i in 8:
		var spoke: MeshInstance3D = Kit.add(web, Kit.box(Vector3(0.03, 0.03, 2.4)), Color(0.93, 0.86, 0.68), Vector3(sin(TAU * i / 8.0), -0.2, cos(TAU * i / 8.0)) * Vector3(1.2, 1.0, 1.2))
		spoke.rotation.y = TAU * i / 8.0
		Kit.no_shadow(spoke)
	web.scale = Vector3.ONE * 0.15
	var middle: Vector3 = (from + at) * 0.5 + Vector3(0, 2.2, 0)
	var tw: Tween = web.create_tween()
	tw.tween_property(web, "position", middle, 0.28)
	tw.parallel().tween_property(web, "scale", Vector3.ONE, 0.45)
	tw.tween_property(web, "position", at, 0.3).set_ease(Tween.EASE_IN)
	tw.tween_callback(_net_lands.bind(pid, at, got, sum))
	tw.tween_property(web, "position", at + Vector3(0, -0.8, 0), 0.6)
	tw.parallel().tween_property(web, "scale", Vector3(0.2, 1.0, 0.2), 0.6)
	tw.tween_callback(web.queue_free)


func _net_lands(pid: int, at: Vector3, got: Array, sum: int) -> void:
	main.world.splash(at, 2.0)
	main.sfx.play("splash", 0.9)
	if not main.is_me(pid):
		return
	if got.is_empty():
		main.hud.toast("The net comes up empty", 0)
		return
	var names: PackedStringArray = PackedStringArray()
	for one: Array in got:
		var title: String = Kit.FISH[int(one[0])][0]
		main._write_journal(title, float(one[1]))
		if not names.has(title):
			names.append(title)
	main.sfx.play("catch")
	main.hud.toast("Netted %d: %s   +%d in your bag" % [got.size(), ", ".join(names), sum], 2)


@rpc("authority", "call_local", "reliable")
func _flared(pid: int, fled: String) -> void:
	if not main.players.has(pid):
		return
	var from: Vector3 = main.players[pid].global_position + Vector3(0, 2.0, 0)
	main.players[pid].show_tool(0.9)
	main.players[pid].act_out("flare")
	main.sfx.play("cast", 0.45)
	var star: Node3D = Node3D.new()
	main.world.add_child(star)
	star.position = from
	Kit.no_shadow(Kit.add(star, Kit.ball(0.3), Color(1.0, 0.35, 0.25), Vector3.ZERO, 9.0))
	var glow: OmniLight3D = OmniLight3D.new()
	glow.light_color = Color(1.0, 0.45, 0.32)
	glow.light_energy = 9.0
	glow.omni_range = 46.0
	star.add_child(glow)
	var trail: GPUParticles3D = Kit.particles(40, 1.6, Color(1.0, 0.6, 0.45, 0.7), 0.3, Vector3(0.1, 0.1, 0.1), Vector2(0.1, 0.6), Vector3(0, -0.6, 0), 3.0)
	star.add_child(trail)
	var tw: Tween = star.create_tween()
	tw.tween_property(star, "position", from + Vector3(0, 24.0, 0), 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(main.sfx.play.bind("boom", 1.7))
	tw.tween_property(star, "position", from + Vector3(1.5, 14.0, 1.0), 8.0)
	tw.parallel().tween_property(glow, "light_energy", 0.0, 8.0).set_ease(Tween.EASE_IN)
	tw.tween_callback(star.queue_free)
	var me: Node3D = main.my_player()
	if me != null and me.global_position.distance_to(from) < 40.0:
		me.gull = 0.0
	if main.is_me(pid):
		main.hud.toast("You scared off %s" % fled if fled != "" else "Your flare lights up the water", 2 if fled != "" else 0)
	else:
		main.world.ping(from - Vector3(0, 2.0, 0), main.tint_of(main.stats_of(pid)), main.who(pid))
		main.hud.toast("%s fired a flare" % main.who(pid), 0)


@rpc("authority", "call_local", "reliable")
func _zipped(pid: int, at: Vector3) -> void:
	if not main.players.has(pid):
		return
	var them: Node3D = main.players[pid]
	them.show_tool(1.0)
	them.act_out("shot")
	main.sfx.play("cast", 0.7)
	main.sfx.play("snap", 1.6)
	if _ropes.has(pid):
		_ropes[pid][0].queue_free()
	var rope: MeshInstance3D = Kit.add(main.world, Kit.box(Vector3(0.045, 0.045, 1.0)), Color(0.85, 0.74, 0.52), at)
	Kit.no_shadow(rope)
	_ropes[pid] = [rope, at, them.global_position.distance_to(at) / 19.0 + 0.35]
	if main.is_me(pid):
		them.zip_along(at)


@rpc("authority", "call_local", "reliable")
func _blocked(pid: int) -> void:
	if main.players.has(pid):
		main.world.splash(main.players[pid].global_position + Vector3(0, 2.6, 0), 0.8)
	main.sfx.play("snap", 0.8)
	if main.is_me(pid):
		main.my_player().shake = 0.5
		main.hud.toast("Your umbrella took the hit, and turned inside out", 2)


## Keeps each rope stretched between a hand and what it caught on.
func _process(delta: float) -> void:
	for pid: int in _ropes.keys():
		var row: Array = _ropes[pid]
		if not is_instance_valid(row[0]):
			_ropes.erase(pid)
			continue
		var rope: MeshInstance3D = row[0]
		row[2] = float(row[2]) - delta
		if float(row[2]) <= 0.0 or not main.players.has(pid):
			rope.queue_free()
			_ropes.erase(pid)
			continue
		var from: Vector3 = main.players[pid].global_position + Vector3(0, 1.2, 0)
		var along: Vector3 = row[1] - from
		var far: float = along.length()
		if far < 0.3:
			rope.visible = false
			continue
		rope.visible = true
		rope.global_transform = Transform3D(Basis(Quaternion(Vector3.BACK, along / far)) * Basis.from_scale(Vector3(1.0, 1.0, far)), from + along * 0.5)
