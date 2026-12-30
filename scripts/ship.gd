extends RefCounted
## The big boat: a deck, a wheelhouse, and stairs down into a hull you can walk around in.
## People aboard live in the ship's own space (x across, y up, -z toward the bow), so nobody slides about when it
## moves and nothing depends on physics. This file knows its shape. player.gd does the walking.

const Kit := preload("res://scripts/kit.gd")
const LONG: float = 20.0
const BEAM: float = 3.1
const DRAFT: float = 1.0
const RIM: float = 3.6
const DECK: float = 2.85
const HOLD: float = 0.5  # just over the waterline, so the sea stays outside
const BODY: float = 0.35  # how wide a person is, from the middle out
const STEP: float = 0.55  # as high as anyone can step up
const RAIL: float = 0.75
const HELM: Vector3 = Vector3(0, DECK, 6.25)
const STOVE: Vector3 = Vector3(-1.75, HOLD, 4.1)

## Places to stop at: [what for, where, which way you face (0 is the bow), how close counts]
const SPOTS: Array = [
	["sit", Vector3(0.55, HOLD + 0.05, 4.55), -PI * 0.5], ["sit", Vector3(0.55, HOLD + 0.05, 5.15), -PI * 0.5], ["sit", Vector3(0.55, HOLD + 0.05, 5.75), -PI * 0.5],
	["sit", Vector3(-1.42, DECK + 0.05, -4.85), -PI * 0.5], ["sit", Vector3(-1.46, DECK + 0.05, -4.1), -PI * 0.5],
	["sit", Vector3(1.42, DECK + 0.05, -4.85), PI * 0.5], ["sit", Vector3(1.46, DECK + 0.05, -4.1), PI * 0.5],
	["sit", Vector3(-0.4, DECK + 0.05, 7.55), 0.0], ["sit", Vector3(0.4, DECK + 0.05, 7.55), 0.0],
	["sleep", Vector3(-1.21, HOLD + 0.62, -3.5), PI], ["sleep", Vector3(1.21, HOLD + 0.62, -3.5), PI],
	["sleep", Vector3(-1.21, HOLD + 1.52, -3.5), PI], ["sleep", Vector3(1.21, HOLD + 1.52, -3.5), PI],
	["music", Vector3(0.75, HOLD, 6.75), -PI * 0.5], ["radio", Vector3(1.0, DECK, 5.95), 0.0],
	["gun", Vector3(-1.52, DECK, -2.75), PI * 0.5], ["gun", Vector3(1.52, DECK, -2.75), -PI * 0.5],
	["net", Vector3(-1.45, DECK, 8.75), PI],
]
const HEARTH: Vector3 = Vector3(0, DECK, -4.45)  # an iron basket of fire on the foredeck

## The hole in the deck, and the stairs in it: half its width, the low end and the high end.
const HATCH_X: float = 1.0
const STAIR_LOW: float = -0.4
const STAIR_HIGH: float = 2.6

## Everything solid: [left, right, front, back, bottom, top]
const SOLID: Array = [
	# Wheelhouse, with a door on each side.
	[-1.6, 1.6, 4.9, 5.02, DECK, DECK + 2.4], [-1.6, 1.6, 7.98, 8.1, DECK, DECK + 2.4],
	[-1.66, -1.54, 4.9, 6.5, DECK, DECK + 2.4], [-1.66, -1.54, 7.6, 8.1, DECK, DECK + 2.4],
	[1.54, 1.66, 4.9, 6.5, DECK, DECK + 2.4], [1.54, 1.66, 7.6, 8.1, DECK, DECK + 2.4],
	[-0.3, 0.3, 5.3, 5.75, DECK, DECK + 1.2],
	# Rails round the stairs, open at the back.
	[-1.12, -1.0, -0.72, 2.6, DECK, DECK + 0.85], [1.0, 1.12, -0.72, 2.6, DECK, DECK + 0.85], [-1.12, 1.12, -0.72, -0.6, DECK, DECK + 0.85],
	# Mast, winch and deck cargo.
	[-0.18, 0.18, -2.0, -1.64, HOLD, DECK + 7.0], [-0.5, 0.5, -7.3, -6.7, DECK, DECK + 0.8], [-0.5, 0.5, 8.75, 9.6, DECK, DECK + 0.9],
	# A cannon on each side, and the drum the trawl net winds onto.
	[-2.7, -1.92, -3.05, -2.45, DECK, DECK + 0.9], [1.92, 2.7, -3.05, -2.45, DECK, DECK + 0.9], [-1.95, -0.95, 9.2, 9.7, DECK, DECK + 0.8],
	# The hearth, its benches, and the one at the back of the wheelhouse.
	[-0.3, 0.3, -4.75, -4.15, DECK, DECK + 0.8], [-1.72, -1.24, -5.3, -3.7, DECK, DECK + 0.45], [1.24, 1.72, -5.3, -3.7, DECK, DECK + 0.45],
	[-0.75, 0.75, 7.5, 7.98, DECK, DECK + 0.45], [0.35, 0.78, 4.2, 6.1, HOLD, HOLD + 0.45],
	# Below: two bunks, a stove, a table and barrels.
	[-1.65, -0.78, -5.3, -3.3, HOLD, HOLD + 1.65], [0.78, 1.65, -5.3, -3.3, HOLD, HOLD + 1.65],
	[-2.3, -1.45, 3.7, 4.55, HOLD, HOLD + 1.1], [1.0, 2.0, 4.2, 6.0, HOLD, HOLD + 0.8], [-2.2, -1.15, 6.5, 7.5, HOLD, HOLD + 1.05],
]


static func is_ship(type: int) -> bool:
	return type == 3 or type == 5


# ------------------------------------------------------------------ its shape

## Half the width of the hull at one place and height.
static func half_at(z: float, y: float) -> float:
	var row: Array = Kit._slice(clampf(z / LONG + 0.5, 0.0, 1.0), BEAM, LONG, DRAFT, RIM)
	if y <= float(row[2]):
		return 0.0
	var up: float = clampf((y - float(row[2])) / (float(row[3]) - float(row[2])), 0.0, 1.0)
	return float(row[1]) * pow(sin(acos(1.0 - up)), 0.72)


static func stair_y(z: float) -> float:
	return lerpf(HOLD, DECK, clampf((z - STAIR_LOW) / (STAIR_HIGH - STAIR_LOW), 0.0, 1.0))


static func in_hatch(p: Vector3) -> bool:
	return absf(p.x) < HATCH_X and p.z > STAIR_LOW - 0.2 and p.z < STAIR_HIGH


static func below(p: Vector3) -> bool:
	return p.y < DECK - 1.0


## Somewhere with walls close by, where a camera over your shoulder would only see planks.
static func indoors(p: Vector3) -> bool:
	return p.y < DECK - 0.7 or (absf(p.x) < 1.55 and p.z > 4.95 and p.z < 8.0)


## Over the side, or about to be.
static func outside(p: Vector3) -> bool:
	return absf(p.z) > LONG * 0.5 - 0.1 or absf(p.x) > half_at(p.z, DECK + 0.4) + 0.05


## How far a point in the water or on a dock is from the hull.
static func gap(p: Vector3) -> float:
	var z: float = clampf(p.z, -LONG * 0.5, LONG * 0.5)
	return Vector2(maxf(absf(p.x) - half_at(z, DECK), 0.0), p.z - z).length()


## Where you end up standing after climbing aboard from somewhere.
static func entry(from: Vector3) -> Vector3:
	# Clear of the benches and the cannons.
	var z: float = clampf(from.z, -1.7, 8.3)
	return Vector3((half_at(z, DECK) - 0.62) * (1.0 if from.x >= 0.0 else -1.0), DECK, z)


## A place in the water beside the hull, for whoever climbs off.
static func beside(p: Vector3) -> Vector3:
	return Vector3((half_at(p.z, DECK) + 1.3) * (1.0 if p.x >= 0.0 else -1.0), 0.0, p.z)


## Where getting up leaves you.
static func rise_spot(which: int) -> Vector3:
	var spot: Array = SPOTS[which]
	var at: Vector3 = spot[1]
	if spot[0] == "sleep":
		return Vector3(0.3 * signf(at.x), HOLD, -4.2)
	if spot[0] == "gun":
		return Vector3(at.x * 0.6, DECK, at.z)
	var ahead: Vector3 = Vector3(-sin(float(spot[2])), 0, -cos(float(spot[2])))
	if at.y < DECK - 1.0:
		return Vector3(-0.1, HOLD, at.z)
	return Vector3(at.x, DECK, at.z) + ahead * (0.62 if at.z < 0.0 else 0.75)


static func at_wheel(p: Vector3) -> bool:
	return p.y > DECK - 0.3 and Vector2(p.x - HELM.x, p.z - HELM.z).length() < 1.25


static func at_rail(p: Vector3) -> bool:
	return p.y > DECK - 0.3 and (half_at(p.z, DECK) - absf(p.x) < 1.15 or absf(p.z) > 8.4)


## In reach of a fire, below or on deck.
static func by_stove(p: Vector3) -> bool:
	var fire: Vector3 = STOVE if below(p) else HEARTH
	return Vector2(p.x - fire.x, p.z - fire.z).length() < 2.6


## What E does here: ["wheel"], ["sit", which], ["sleep", which], ["music"], ["radio"], ["rail"] or []. taken lists spots in use.
static func action(p: Vector3, taken: Array) -> Array:
	var best: Array = []
	var least: float = 1.15
	if at_wheel(p):
		best = ["wheel"]
		# A little behind in the race, or it would win from the bench behind it.
		least = Vector2(p.x - HELM.x, p.z - HELM.z).length() + 0.2
	for i in SPOTS.size():
		var at: Vector3 = SPOTS[i][1]
		if below(p) != (at.y < DECK - 0.5) or taken.has(i):
			continue
		var far: float = Vector2(p.x - at.x, p.z - at.z).length() + (0.05 if at.y - p.y > 1.0 else 0.0)
		if SPOTS[i][0] == "sleep":
			# Anywhere along the side of the bunk will do.
			far = Vector2(p.x - at.x, p.z - clampf(p.z, -5.2, -3.4)).length() + (0.05 if at.y > HOLD + 1.0 else 0.0)
		if far < least:
			least = far
			best = [SPOTS[i][0], i]
	return best if not best.is_empty() else (["rail"] if at_rail(p) else [])


## Is this point inside a wall, a deck or the hull? For keeping the camera on the right side of things.
static func _dim(p: Vector3) -> bool:
	if absf(p.y - DECK) < 0.09 and not in_hatch(p) and absf(p.x) < half_at(p.z, DECK) and absf(p.z) < LONG * 0.5:
		return true
	if p.y < RIM - 0.2 and absf(p.x) > half_at(p.z, p.y) - 0.12:
		return true
	if absf(p.x) < 1.95 and p.z > 4.4 and p.z < 8.5 and p.y > DECK + 2.2 and p.y < DECK + 2.6:
		return true
	for box: Array in SOLID:
		if box[5] - box[4] > 1.0 and p.x > box[0] - 0.08 and p.x < box[1] + 0.08 and p.z > box[2] - 0.08 and p.z < box[3] + 0.08 and p.y > box[4] and p.y < box[5]:
			return true
	return false


## How far along a line from here to there you can see before something on board is in the way.
static func sight(from: Vector3, to: Vector3) -> float:
	var span: float = from.distance_to(to)
	if absf(from.x) > half_at(from.z, from.y):
		return span
	for i in range(1, 26):
		if _dim(from.lerp(to, i / 25.0)):
			return maxf(span * (i - 1) / 25.0 - 0.15, 0.3)
	return span


# ------------------------------------------------------------------ walking about

static func _free(p: Vector3) -> bool:
	for box: Array in SOLID:
		if p.y + 1.6 > box[4] and p.y + STEP < box[5] and p.x > box[0] - BODY and p.x < box[1] + BODY and p.z > box[2] - BODY and p.z < box[3] + BODY:
			return false
	var on_stairs: bool = p.z > STAIR_LOW and p.z < STAIR_HIGH
	if p.y < DECK - 0.2:
		if on_stairs and absf(p.x) < HATCH_X + BODY:
			# Under the high end of the stairs there's no way through, and on them there's no way off the side.
			if stair_y(p.z) > p.y + STEP:
				return false
			if p.y > HOLD + 0.45 and absf(p.x) > HATCH_X - BODY + 0.05:
				return false
		if p.y > HOLD + 0.45 and not on_stairs and absf(p.x) > HATCH_X and p.y > DECK - 1.0:
			return false
		return p.z > -6.4 and p.z < 8.2 and absf(p.x) < half_at(p.z, HOLD) - BODY - 0.1
	# On deck the bulwark stops you, unless you jump it.
	return p.y > DECK + RAIL or (absf(p.z) < LONG * 0.5 - 0.6 and absf(p.x) < half_at(p.z, DECK + 0.4) - BODY)


## The highest thing underfoot that isn't too high to step onto.
static func floor_under(p: Vector3) -> float:
	var best: float = -30.0
	var tops: Array[float] = []
	if absf(p.z) < LONG * 0.5 - 0.3:
		if in_hatch(p):
			tops.append(stair_y(p.z))
		elif absf(p.x) < half_at(p.z, DECK):
			tops.append(DECK)
		if absf(p.x) < half_at(p.z, HOLD):
			tops.append(HOLD)
	for box: Array in SOLID:
		if p.x > box[0] and p.x < box[1] and p.z > box[2] and p.z < box[3]:
			tops.append(box[5])
	for top in tops:
		if top <= p.y + STEP and top > best:
			best = top
	return best


## One step. Returns [where you are now, how fast you're falling or rising, whether you're standing on something].
static func walk(p: Vector3, going: Vector3, lift: float, standing: bool, delta: float) -> Array:
	var stuck: bool = not _free(p)
	for side: Vector3 in [Vector3(going.x * delta, 0, 0), Vector3(0, 0, going.z * delta)]:
		# Never more than a hand's width at a time, however slow the computer is.
		var parts: int = maxi(ceili(side.length() / 0.12), 1)
		for i in parts:
			var next: Vector3 = p + side / parts
			if stuck or _free(next):
				p = next
			else:
				break
	var ground: float = floor_under(p)
	p.y += lift * delta
	if lift <= 0.0 and (p.y <= ground or (standing and p.y - ground < 0.45)):
		return [Vector3(p.x, ground, p.z), 0.0, true]
	if p.y < DECK - 0.5 and p.y + 1.75 > DECK - 0.15 and not in_hatch(p) and lift > 0.0:
		p.y = DECK - 1.9
		lift = 0.0
	return [p, lift, false]


# ------------------------------------------------------------------ building it

static func build(gold: bool, lit: bool) -> Node3D:
	var ship: Node3D = Node3D.new()
	var tint: Callable = func(color: Color) -> Color:
		return Color(1.0, 0.76, 0.24).lerp(Color(0.72, 0.46, 0.12), 1.0 - color.get_luminance()) if gold else color
	var navy: Color = tint.call(Color(0.13, 0.22, 0.42))
	var cream: Color = tint.call(Color(0.95, 0.92, 0.85))
	var red: Color = tint.call(Color(0.84, 0.28, 0.2))
	var plank: Color = tint.call(Color(0.62, 0.45, 0.3))
	var dark: Color = tint.call(Color(0.32, 0.22, 0.15))
	var iron: Color = tint.call(Color(0.28, 0.3, 0.34))
	var brass: Color = Color(0.92, 0.7, 0.32)
	var made: Node3D = Node3D.new()
	# The outside, and the same planks a hand's width in for the inside.
	made.add_child(Kit.hull(BEAM, LONG, DRAFT, RIM, navy))
	made.add_child(Kit.hull(BEAM - 0.1, LONG - 0.3, DRAFT - 0.1, RIM - 0.02, plank.darkened(0.12)))
	Kit.add(made, Kit.rail(BEAM - 0.02, LONG, DRAFT, RIM, 0.13), cream, Vector3.ZERO)
	Kit.add(made, _belt(0.7), red, Vector3.ZERO)
	Kit.add(made, _belt(2.55), cream, Vector3.ZERO)
	_lay(made, DECK, plank, true)
	_lay(made, HOLD, plank.darkened(0.18), false)
	_add_house(made, cream, red, plank, dark, brass)
	_add_deck(made, plank, dark, iron, red, cream, brass)
	_add_hold(made, plank, dark, iron, cream, red, brass)
	Kit.add_mat(ship, Kit.bake(made), null, Vector3.ZERO)
	made.free()
	var glass: StandardMaterial3D = Kit.material(Color(0.7, 0.9, 1.0, 0.16), 0.0, 0.05)
	for pane: Array in [[Vector3(3.1, 0.85, 0.03), Vector3(0, DECK + 1.4, 4.96)], [Vector3(3.1, 0.85, 0.03), Vector3(0, DECK + 1.4, 8.04)], [Vector3(0.03, 0.85, 1.5), Vector3(1.6, DECK + 1.4, 5.7)], [Vector3(0.03, 0.85, 1.5), Vector3(-1.6, DECK + 1.4, 5.7)]]:
		Kit.no_shadow(Kit.add_mat(ship, Kit.box(pane[0]), glass, pane[1]))
	if gold:
		_add_snout(ship)
	if lit:
		_lamp(ship, Vector3(0, DECK + 3.6, -1.8), Color(1.0, 0.78, 0.45), 14.0, 2.2)
		_lamp(ship, Vector3(0, DECK + 2.0, 6.6), Color(1.0, 0.82, 0.55), 5.0, 1.3)
		_lamp(ship, Vector3(0, DECK - 0.55, -3.0), Color(1.0, 0.68, 0.38), 6.5, 1.7)
		_lamp(ship, Vector3(0, DECK - 0.55, 5.2), Color(1.0, 0.68, 0.38), 6.5, 1.7)
		_lamp(ship, STOVE + Vector3(0.75, 0.6, 0), Color(1.0, 0.45, 0.15), 3.5, 1.8)
		_lamp(ship, HEARTH + Vector3(0, 1.3, 0), Color(1.0, 0.5, 0.2), 7.0, 2.4)
		var flames: GPUParticles3D = Kit.particles(24, 0.7, Color(1.0, 0.5, 0.15, 0.8), 0.34, Vector3(0.16, 0.02, 0.16), Vector2(0.7, 1.4), Vector3(0, 1.1, 0), 2.6)
		ship.add_child(flames)
		flames.position = HEARTH + Vector3(0, 0.65, 0)
		flames.local_coords = true
		var smoke: GPUParticles3D = Kit.particles(14, 3.0, Color(0.7, 0.7, 0.74, 0.25), 0.9, Vector3(0.1, 0.05, 0.1), Vector2(0.6, 1.1), Vector3(0.2, 0.3, 0.1), 0.0)
		ship.add_child(smoke)
		smoke.position = Vector3(0.9, DECK + 3.8, 7.4)
	return ship


static func _lamp(ship: Node3D, at: Vector3, tint: Color, far: float, power: float) -> void:
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_color = tint
	lamp.light_energy = power
	lamp.omni_range = far
	ship.add_child(lamp)
	lamp.position = at


## A raised line of timber all the way round at one height.
static func _belt(y: float) -> ArrayMesh:
	var spine: Array = []
	for i in 15:
		var z: float = lerpf(LONG * 0.5, -LONG * 0.5 + 0.15, i / 14.0)
		spine.append(Vector3(-half_at(z, y) - 0.02, y, z))
	for i in 15:
		var z: float = lerpf(-LONG * 0.5 + 0.15, LONG * 0.5, i / 14.0)
		spine.append(Vector3(half_at(z, y) + 0.02, y, z))
	return Kit.hose(spine, 0.07, 0.07, 6)


## Planks from side to side at one height, with the hatch left open if there is one.
static func _lay(made: Node3D, y: float, color: Color, hatch: bool) -> void:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var from: float = -LONG * 0.5 + 0.25
	var parts: int = 64
	var wide: float = (LONG - 0.5) / parts
	for i in parts:
		var z0: float = from + i * wide
		var z1: float = z0 + wide * 0.94
		var a: float = maxf(half_at(z0, y) - 0.06, 0.0)
		var b: float = maxf(half_at(z1, y) - 0.06, 0.0)
		var runs: Array = [[-a, -b, a, b]]
		if hatch and z1 > STAIR_LOW - 0.2 and z0 < STAIR_HIGH:
			runs = [[-a, -b, -HATCH_X, -HATCH_X], [HATCH_X, HATCH_X, a, b]]
		for run: Array in runs:
			st.set_color(color.darkened(0.1 * float(i % 2)).lightened(0.05 * float(i % 3)))
			for side: float in [0.0, -0.07]:
				var c: Array[Vector3] = [Vector3(run[0], y + side, z0), Vector3(run[2], y + side, z0), Vector3(run[1], y + side, z1), Vector3(run[3], y + side, z1)]
				st.set_normal(Vector3.UP if side == 0.0 else Vector3.DOWN)
				for corner: int in [0, 1, 2, 1, 3, 2] if side == 0.0 else [0, 2, 1, 1, 2, 3]:
					st.add_vertex(c[corner])
	var mat: StandardMaterial3D = Kit.material(Color.WHITE, 0.0, 0.88)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	Kit.add_mat(made, st.commit(), mat, Vector3.ZERO)


static func _add_house(made: Node3D, cream: Color, red: Color, plank: Color, dark: Color, brass: Color) -> void:
	for z: float in [4.96, 8.04]:
		Kit.add(made, Kit.box(Vector3(3.3, 0.98, 0.12)), cream, Vector3(0, DECK + 0.49, z))
		Kit.add(made, Kit.box(Vector3(3.3, 0.5, 0.12)), cream, Vector3(0, DECK + 2.05, z))
		for x: float in [-1.58, -0.53, 0.53, 1.58]:
			Kit.add(made, Kit.box(Vector3(0.14, 2.3, 0.14)), cream.darkened(0.06), Vector3(x, DECK + 1.15, z))
	for side: float in [-1.0, 1.0]:
		Kit.add(made, Kit.box(Vector3(0.12, 0.98, 1.6)), cream, Vector3(1.6 * side, DECK + 0.49, 5.7))
		Kit.add(made, Kit.box(Vector3(0.12, 0.5, 3.2)), cream, Vector3(1.6 * side, DECK + 2.05, 6.5))
		Kit.add(made, Kit.box(Vector3(0.14, 2.3, 0.14)), cream.darkened(0.06), Vector3(1.6 * side, DECK + 1.15, 6.5))
		Kit.add(made, Kit.box(Vector3(0.12, 2.3, 0.5)), cream, Vector3(1.6 * side, DECK + 1.15, 7.85))
		# A lifebelt on each side.
		var belt: MeshInstance3D = Kit.add(made, Kit.ring(0.24, 0.42), red.lightened(0.1), Vector3(1.7 * side, DECK + 0.55, 5.6))
		belt.rotation.z = PI * 0.5
	Kit.add(made, Kit.box(Vector3(3.8, 0.14, 3.9)), red, Vector3(0, DECK + 2.37, 6.45))
	Kit.add(made, Kit.box(Vector3(3.5, 0.1, 3.6)), red.darkened(0.15), Vector3(0, DECK + 2.48, 6.45))
	Kit.add(made, Kit.tube(0.28, 0.34, 1.3), dark, Vector3(0.9, DECK + 3.1, 7.4))
	Kit.add(made, Kit.tube(0.3, 0.3, 0.3), red, Vector3(0.9, DECK + 3.4, 7.4))
	Kit.add(made, Kit.tube(0.03, 0.05, 1.6), dark, Vector3(-0.9, DECK + 3.3, 7.2))
	Kit.add(made, Kit.box(Vector3(1.0, 0.12, 0.16)), cream, Vector3(-0.9, DECK + 3.9, 7.2))
	Kit.add(made, Kit.ball(0.16), Color(1.0, 0.8, 0.45), Vector3(0, DECK + 2.68, 4.9), 3.5)
	# Wheel, stand and a chart nobody has corrected.
	Kit.add(made, Kit.lathe([Vector2(0.24, 0), Vector2(0.14, 0.15), Vector2(0.13, 0.8), Vector2(0.2, 1.0), Vector2(0.02, 1.05)], 12), dark, Vector3(0, DECK, 5.5))
	var wheel: Node3D = Node3D.new()
	made.add_child(wheel)
	wheel.position = Vector3(0, DECK + 1.1, 5.72)
	Kit.add(wheel, Kit.ring(0.34, 0.42), plank.darkened(0.2), Vector3.ZERO).rotation.x = PI * 0.5
	Kit.add(wheel, Kit.tube(0.08, 0.08, 0.12), brass, Vector3.ZERO).rotation.x = PI * 0.5
	for i in 4:
		Kit.add(wheel, Kit.tube(0.025, 0.025, 1.06), plank.darkened(0.2), Vector3.ZERO).rotation.z = PI * i / 4.0
	Kit.add(made, Kit.box(Vector3(1.05, 0.08, 0.6)), plank, Vector3(-0.95, DECK + 0.95, 5.35))
	Kit.add(made, Kit.box(Vector3(0.7, 0.02, 0.45)), Color(0.96, 0.9, 0.74), Vector3(-0.95, DECK + 1.0, 5.35))
	Kit.add(made, Kit.lathe([Vector2(0.13, 0.0), Vector2(0.12, 0.08), Vector2(0.02, 0.12)], 14), brass, Vector3(0.5, DECK + 0.99, 5.2))
	Kit.add(made, Kit.box(Vector3(1.05, 0.08, 0.5)), plank, Vector3(0.95, DECK + 0.95, 5.3))
	Kit.add(made, Kit.box(Vector3(1.4, 0.45, 0.45)), plank.darkened(0.1), Vector3(0, DECK + 0.22, 7.72))
	Kit.add(made, Kit.box(Vector3(1.4, 0.07, 0.45)), red.darkened(0.1), Vector3(0, DECK + 0.47, 7.72))
	# The radio. Nell is on the other end.
	Kit.add(made, Kit.box(Vector3(0.5, 0.34, 0.26)), dark, Vector3(1.15, DECK + 1.17, 5.2))
	Kit.add(made, Kit.box(Vector3(0.2, 0.14, 0.02)), Color(1.0, 0.8, 0.45), Vector3(1.05, DECK + 1.21, 5.34), 1.8)
	Kit.add(made, Kit.tube(0.05, 0.05, 0.03), brass, Vector3(1.3, DECK + 1.2, 5.34)).rotation.x = PI * 0.5
	Kit.add(made, Kit.tube(0.012, 0.012, 0.5), brass, Vector3(1.36, DECK + 1.55, 5.2))


static func _add_deck(made: Node3D, plank: Color, dark: Color, iron: Color, red: Color, cream: Color, brass: Color) -> void:
	# Rails round the stairs.
	for side: float in [-1.0, 1.0]:
		Kit.add(made, Kit.box(Vector3(0.12, 0.16, 3.3)), dark, Vector3(1.06 * side, DECK + 0.08, 0.95))
		Kit.add(made, Kit.box(Vector3(0.09, 0.08, 3.3)), plank.lightened(0.12), Vector3(1.06 * side, DECK + 0.84, 0.95))
		for i in 5:
			Kit.add(made, Kit.tube(0.035, 0.035, 0.8), dark, Vector3(1.06 * side, DECK + 0.42, -0.62 + i * 0.8))
	Kit.add(made, Kit.box(Vector3(2.24, 0.16, 0.12)), dark, Vector3(0, DECK + 0.08, -0.66))
	Kit.add(made, Kit.box(Vector3(2.24, 0.08, 0.09)), plank.lightened(0.12), Vector3(0, DECK + 0.84, -0.66))
	# Stairs.
	for i in 10:
		var z: float = lerpf(STAIR_LOW, STAIR_HIGH, (i + 0.5) / 10.0)
		Kit.add(made, Kit.box(Vector3(1.9, 0.07, 0.36)), plank.darkened(0.08 * float(i % 2)), Vector3(0, stair_y(z) - 0.02, z))
		Kit.add(made, Kit.box(Vector3(1.86, 0.24, 0.04)), dark, Vector3(0, stair_y(z) - 0.15, z - 0.14))
	for side: float in [-1.0, 1.0]:
		var stringer: MeshInstance3D = Kit.add(made, Kit.box(Vector3(0.08, 0.34, 3.85)), dark, Vector3(0.97 * side, (HOLD + DECK) * 0.5 - 0.1, (STAIR_LOW + STAIR_HIGH) * 0.5))
		stringer.rotation.x = -atan2(DECK - HOLD, STAIR_HIGH - STAIR_LOW)
	# Mast, boom and a furled sail.
	Kit.add(made, Kit.tube(0.1, 0.17, 9.4), dark.lightened(0.08), Vector3(0, HOLD + 4.7, -1.82))
	var boom: MeshInstance3D = Kit.add(made, Kit.tube(0.06, 0.08, 5.6), dark.lightened(0.08), Vector3(0, DECK + 3.4, 0.6))
	boom.rotation.x = 1.32
	Kit.add(made, Kit.tube(0.05, 0.05, 2.6), dark, Vector3(0, DECK + 5.4, -1.82)).rotation.z = PI * 0.5
	Kit.add(made, Kit.ball(0.17), Color(1.0, 0.78, 0.42), Vector3(0, DECK + 3.7, -2.05), 4.0)
	for end: Vector3 in [Vector3(0, DECK + 1.3, -9.7), Vector3(-2.6, DECK + 0.8, 2.4), Vector3(2.6, DECK + 0.8, 2.4)]:
		Kit.add(made, Kit.hose([Vector3(0, DECK + 6.4, -1.82), (Vector3(0, DECK + 6.4, -1.82) + end) * 0.5 - Vector3(0, 0.15, 0), end], 0.022, 0.022, 5), dark, Vector3.ZERO)
	Kit.fin(made, [Vector3(0, DECK + 6.9, -1.82), Vector3(0, DECK + 6.75, -0.7), Vector3(0, DECK + 6.35, -1.82)], red)
	# Winch with rope on it.
	Kit.add(made, Kit.box(Vector3(1.15, 0.16, 0.7)), iron, Vector3(0, DECK + 0.08, -7.0))
	Kit.add(made, Kit.tube(0.27, 0.27, 0.7), Color(0.78, 0.66, 0.46), Vector3(0, DECK + 0.45, -7.0)).rotation.z = PI * 0.5
	for side: float in [-1.0, 1.0]:
		Kit.add(made, Kit.tube(0.38, 0.38, 0.07), iron, Vector3(0.4 * side, DECK + 0.45, -7.0)).rotation.z = PI * 0.5
	# The hearth: an iron basket on a stone slab, with a bench on either side.
	Kit.add(made, Kit.box(Vector3(1.1, 0.1, 1.1)), Color(0.42, 0.42, 0.45), Vector3(0, DECK + 0.05, HEARTH.z))
	Kit.add(made, Kit.lathe([Vector2(0.28, 0.12), Vector2(0.42, 0.5), Vector2(0.44, 0.74), Vector2(0.38, 0.74), Vector2(0.3, 0.42), Vector2(0.02, 0.36)], 12), iron, Vector3(0, DECK, HEARTH.z))
	for i in 5:
		Kit.add(made, Kit.tube(0.05, 0.06, 0.55), Color(0.3, 0.18, 0.12), Vector3(0, DECK + 0.66, HEARTH.z)).rotation = Vector3(1.1, i * 1.26, 0)
	Kit.add(made, Kit.ball(0.24), Color(1.0, 0.5, 0.15), Vector3(0, DECK + 0.6, HEARTH.z), 2.6)
	for side: float in [-1.0, 1.0]:
		Kit.add(made, Kit.box(Vector3(0.46, 0.08, 1.6)), plank.lightened(0.1), Vector3(1.48 * side, DECK + 0.45, -4.5))
		Kit.add(made, Kit.box(Vector3(0.4, 0.07, 1.4)), [red, Color(0.25, 0.5, 0.56)][int(side > 0.0)], Vector3(1.48 * side, DECK + 0.51, -4.5))
		for z: float in [-5.1, -3.9]:
			Kit.add(made, Kit.box(Vector3(0.36, 0.42, 0.1)), dark, Vector3(1.48 * side, DECK + 0.21, z))
	# Cannons, run out over the rail.
	for side: float in [-1.0, 1.0]:
		var bed: Vector3 = Vector3(2.2 * side, DECK, -2.75)
		Kit.add(made, Kit.box(Vector3(0.95, 0.22, 0.5)), red.darkened(0.25), bed + Vector3(0, 0.3, 0))
		for x: float in [-0.3, 0.3]:
			for z: float in [-0.3, 0.3]:
				Kit.add(made, Kit.tube(0.15, 0.15, 0.08), dark, bed + Vector3(x, 0.15, z)).rotation.x = PI * 0.5
		var barrel: Node3D = Node3D.new()
		made.add_child(barrel)
		barrel.position = bed + Vector3(0, 0.82, 0)
		barrel.rotation.z = -1.36 * side
		Kit.add(barrel, Kit.lathe([Vector2(0.04, -0.72), Vector2(0.1, -0.66), Vector2(0.07, -0.58), Vector2(0.25, -0.5), Vector2(0.24, 0.0), Vector2(0.18, 0.75), Vector2(0.22, 0.82), Vector2(0.22, 0.92), Vector2(0.12, 0.92), Vector2(0.11, 0.5)], 18), iron, Vector3.ZERO)
		for y: float in [-0.38, 0.1, 0.55]:
			Kit.add(barrel, Kit.ring(0.17, 0.25), brass, Vector3(0, y, 0))
		for i in 6:
			Kit.add(made, Kit.ball(0.12), iron.darkened(0.4), Vector3((1.95 + 0.24 * (i % 3)) * side, DECK + 0.12 + 0.2 * float(i / 3), -2.1))
	# The net drum, with the net on it.
	for x: float in [-1.95, -0.95]:
		Kit.add(made, Kit.box(Vector3(0.1, 0.85, 0.5)), iron, Vector3(x, DECK + 0.42, 9.45))
	Kit.add(made, Kit.tube(0.3, 0.3, 0.9), Color(0.3, 0.5, 0.45), Vector3(-1.45, DECK + 0.55, 9.45)).rotation.z = PI * 0.5
	for i in 5:
		Kit.add(made, Kit.ring(0.24, 0.35), Color(0.36, 0.58, 0.5), Vector3(-1.8 + i * 0.175, DECK + 0.55, 9.45)).rotation.z = PI * 0.5
		Kit.add(made, Kit.ball(0.12), Color(0.95, 0.45, 0.2), Vector3(-1.8 + i * 0.175, DECK + 0.88, 9.32))
	# A string of lamps from the mast to the bow.
	var string: Array = []
	for i in 9:
		var k: float = i / 8.0
		string.append(Vector3(0, DECK + 3.6 - sin(k * PI) * 0.7 - k * 1.1, lerpf(-1.82, -8.9, k)))
	Kit.add(made, Kit.hose(string, 0.015, 0.015, 5), dark, Vector3.ZERO)
	for i in range(1, 8):
		Kit.add(made, Kit.ball(0.08), [Color(1.0, 0.75, 0.4), Color(1.0, 0.5, 0.45), Color(0.5, 0.9, 0.85)][i % 3], string[i] - Vector3(0, 0.1, 0), 3.5)
	# Cargo, a coil of rope and floats.
	Kit.add(made, Kit.box(Vector3(0.9, 0.85, 0.9)), plank.lightened(0.06), Vector3(0, DECK + 0.43, 9.15))
	for y: float in [0.1, 0.76]:
		Kit.add(made, Kit.box(Vector3(0.95, 0.1, 0.95)), dark, Vector3(0, DECK + y, 9.15))
	for i in 4:
		Kit.add(made, Kit.ring(0.24, 0.36), Color(0.82, 0.7, 0.5), Vector3(-2.3, DECK + 0.05 + i * 0.09, -1.6))
	for i in 5:
		Kit.add(made, Kit.ball(0.19), [red, cream, brass][i % 3], Vector3(-2.62 + (i % 2) * 0.28, DECK + 0.18, 3.0 + i * 0.36))
	# Tyres down the sides, the way harbour boats have.
	for i in 5:
		for side: float in [-1.0, 1.0]:
			var z: float = -4.5 + i * 2.7
			var tyre: MeshInstance3D = Kit.add(made, Kit.ring(0.2, 0.42), Color(0.08, 0.08, 0.1), Vector3((half_at(z, 1.7) + 0.12) * side, 1.7, z))
			tyre.rotation.z = PI * 0.5
	# Rudder and screw.
	Kit.add(made, Kit.box(Vector3(0.12, 1.7, 0.7)), dark, Vector3(0, -0.4, LONG * 0.5 + 0.35))
	Kit.add(made, Kit.tube(0.1, 0.1, 0.5), brass, Vector3(0, -0.7, LONG * 0.5 + 0.1)).rotation.x = PI * 0.5


static func _add_hold(made: Node3D, plank: Color, dark: Color, iron: Color, cream: Color, red: Color, brass: Color) -> void:
	# Ribs and deck beams.
	for i in 10:
		var z: float = -6.6 + i * 1.62
		var rib: Array = []
		for j in 9:
			var y: float = lerpf(HOLD, DECK - 0.1, j / 8.0)
			rib.append(Vector3(half_at(z, y) - 0.13, y, z))
		Kit.add(made, Kit.hose(rib, 0.08, 0.08, 6), dark, Vector3.ZERO)
		for j in rib.size():
			rib[j] = rib[j] * Vector3(-1, 1, 1)
		Kit.add(made, Kit.hose(rib, 0.08, 0.08, 6), dark, Vector3.ZERO)
		if z < STAIR_LOW - 0.3 or z > STAIR_HIGH:
			Kit.add(made, Kit.box(Vector3(half_at(z, DECK - 0.15) * 2.0 - 0.1, 0.12, 0.14)), dark, Vector3(0, DECK - 0.13, z))
	# Walls at each end.
	for z: float in [-6.75, 8.55]:
		for i in 9:
			var y: float = HOLD + 0.13 + i * 0.26
			Kit.add(made, Kit.box(Vector3(half_at(z, y) * 2.0 - 0.1, 0.25, 0.08)), plank.darkened(0.06 * float(i % 2)), Vector3(0, y, z))
	# Bunks, two high.
	for side: float in [-1.0, 1.0]:
		for level: float in [0.35, 1.25]:
			Kit.add(made, Kit.box(Vector3(0.86, 0.1, 2.0)), dark, Vector3(1.21 * side, HOLD + level, -4.3))
			Kit.add(made, Kit.box(Vector3(0.78, 0.14, 1.9)), cream, Vector3(1.21 * side, HOLD + level + 0.12, -4.3))
			Kit.add(made, Kit.box(Vector3(0.8, 0.09, 1.25)), [red, Color(0.25, 0.5, 0.56)][int(level > 1.0)], Vector3(1.21 * side, HOLD + level + 0.19, -3.98))
			Kit.add(made, Kit.ball(0.2), cream.lightened(0.2), Vector3(1.21 * side, HOLD + level + 0.23, -5.02)).scale = Vector3(1.5, 0.5, 0.8)
		for z: float in [-5.25, -3.35]:
			Kit.add(made, Kit.box(Vector3(0.08, 1.65, 0.08)), dark, Vector3(0.8 * side, HOLD + 0.82, z))
	# Stove, with a kettle on.
	Kit.add(made, Kit.box(Vector3(0.8, 0.8, 0.8)), iron, STOVE + Vector3(-0.1, 0.55, 0))
	Kit.add(made, Kit.box(Vector3(0.06, 0.34, 0.44)), Color(1.0, 0.5, 0.15), STOVE + Vector3(0.32, 0.5, 0), 3.0)
	Kit.add(made, Kit.tube(0.09, 0.09, 1.6), iron, STOVE + Vector3(-0.2, 1.65, 0.2))
	Kit.add(made, Kit.lathe([Vector2(0.16, 0), Vector2(0.2, 0.1), Vector2(0.13, 0.22), Vector2(0.02, 0.26)], 14), brass, STOVE + Vector3(0.05, 0.96, -0.15))
	# Table, bench, mugs.
	Kit.add(made, Kit.box(Vector3(0.95, 0.08, 1.7)), plank.lightened(0.08), Vector3(1.5, HOLD + 0.76, 5.1))
	for z: float in [4.45, 5.75]:
		Kit.add(made, Kit.box(Vector3(0.7, 0.74, 0.1)), dark, Vector3(1.5, HOLD + 0.37, z))
	for i in 3:
		Kit.add(made, Kit.tube(0.07, 0.06, 0.15), [red, cream, Color(0.3, 0.6, 0.62)][i], Vector3(1.35 + (i % 2) * 0.3, HOLD + 0.88, 4.7 + i * 0.4))
	Kit.add(made, Kit.box(Vector3(0.4, 0.07, 1.9)), plank.lightened(0.08), Vector3(0.57, HOLD + 0.45, 5.15))
	for z: float in [4.4, 5.9]:
		Kit.add(made, Kit.box(Vector3(0.3, 0.42, 0.1)), dark, Vector3(0.57, HOLD + 0.21, z))
	# A plate of something, a deck of cards, and a gramophone.
	Kit.add(made, Kit.tube(0.2, 0.16, 0.03), cream, Vector3(1.6, HOLD + 0.82, 4.75))
	for i in 5:
		Kit.add(made, Kit.box(Vector3(0.09, 0.006, 0.13)), Color(0.97, 0.95, 0.9), Vector3(1.25 + i * 0.08, HOLD + 0.805 + i * 0.004, 5.35)).rotation.y = i * 0.35 - 0.6
	Kit.add(made, Kit.box(Vector3(0.42, 0.2, 0.42)), plank.darkened(0.25), Vector3(1.62, HOLD + 0.9, 5.72))
	Kit.add(made, Kit.tube(0.18, 0.18, 0.02), Color(0.08, 0.08, 0.1), Vector3(1.62, HOLD + 1.01, 5.72))
	var horn: Array = [Vector3(1.8, HOLD + 1.0, 5.86), Vector3(1.86, HOLD + 1.25, 5.8), Vector3(1.75, HOLD + 1.42, 5.62), Vector3(1.55, HOLD + 1.46, 5.42)]
	Kit.add(made, Kit.hose(horn, 0.03, 0.2, 14), brass, Vector3.ZERO)
	# Barrels.
	for i in 3:
		var at: Vector3 = Vector3([-1.85, -1.42, -1.68][i], HOLD + 0.02, [6.85, 7.15, 7.35][i])
		Kit.add(made, Kit.lathe([Vector2(0.24, 0), Vector2(0.31, 0.3), Vector2(0.31, 0.6), Vector2(0.24, 0.92), Vector2(0.02, 0.92)], 14), plank.darkened(0.1), at)
		for y: float in [0.2, 0.7]:
			Kit.add(made, Kit.ring(0.27, 0.325), iron, at + Vector3(0, y, 0))
	# Lanterns on hooks, and round windows.
	for z: float in [-3.0, 5.2]:
		Kit.add(made, Kit.tube(0.015, 0.015, 0.25), dark, Vector3(0, DECK - 0.27, z))
		Kit.add(made, Kit.tube(0.09, 0.11, 0.2), Color(1.0, 0.75, 0.4), Vector3(0, DECK - 0.48, z), 3.2)
		Kit.add(made, Kit.tube(0.03, 0.12, 0.08), brass, Vector3(0, DECK - 0.35, z))
	for i in 4:
		for side: float in [-1.0, 1.0]:
			var z: float = -5.6 + i * 3.9
			var x: float = (half_at(z, 1.95) - 0.05) * side
			Kit.add(made, Kit.ring(0.17, 0.25), brass, Vector3(x, 1.95, z)).rotation.z = PI * 0.5
			Kit.add(made, Kit.tube(0.18, 0.18, 0.3), Color(0.6, 0.85, 0.95), Vector3(x, 1.95, z), 0.7).rotation.z = PI * 0.5


static func _add_snout(ship: Node3D) -> void:
	var pink: Color = Color(1.0, 0.56, 0.66)
	var snout: MeshInstance3D = Kit.add(ship, Kit.tube(0.75, 0.9, 0.8), pink, Vector3(0, 2.9, -LONG * 0.5 - 0.15))
	snout.rotation.x = -PI * 0.5
	for side: float in [-1.0, 1.0]:
		Kit.add(ship, Kit.ball(0.18), Color(0.35, 0.1, 0.16), Vector3(0.3 * side, 2.95, -LONG * 0.5 - 0.56))
		var ear: MeshInstance3D = Kit.add(ship, Kit.tube(0.03, 0.42, 0.85), pink, Vector3(1.25 * side, DECK + 2.9, 5.2))
		ear.rotation.z = -0.35 * side


# ------------------------------------------------------------------ what the shipwrights add

## A point on the outside of the hull.
static func _skin(side: float, y: float, z: float) -> Vector3:
	return Vector3((half_at(z, y) + 0.04) * side, y, z)


## have is upgrade -> level. Everything you've paid for shows.
static func fittings(have: Dictionary) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Fittings"
	var made: Node3D = Node3D.new()
	var iron: Color = Color(0.36, 0.39, 0.45)
	var brass: Color = Color(0.95, 0.72, 0.3)
	var wood: Color = Color(0.5, 0.34, 0.22)
	var canvas: Color = Color(0.97, 0.93, 0.82)
	var red: Color = Color(0.84, 0.28, 0.2)
	var count: int = 0
	for key: String in have:
		count += int(have[key])
	if count == 0:
		return root
	# Riveted iron between the portholes, working outwards from the middle.
	var zones: Array = [[0.25], [-3.65, 4.15], [-7.3, 7.9]]
	for step in int(have.plate):
		for mid: float in zones[step]:
			for side: float in [-1.0, 1.0]:
				for part: float in [-0.62, 0.62]:
					var z: float = mid + part
					var up: Vector3 = (_skin(side, 2.2, z) - _skin(side, 1.0, z)).normalized()
					var out: Vector3 = up.cross(_skin(side, 1.6, z + 0.55) - _skin(side, 1.6, z - 0.55)).normalized()
					var plate: Node3D = Node3D.new()
					made.add_child(plate)
					plate.transform = Transform3D(Basis(out, up, out.cross(up)), _skin(side, 1.6, z))
					Kit.add(plate, Kit.box(Vector3(0.09, 1.5, 1.2)), iron.lightened(0.05 * float(part > 0.0)), Vector3.ZERO)
					for y: float in [-0.62, 0.0, 0.62]:
						for x: float in [-0.48, 0.48]:
							Kit.add(plate, Kit.ball(0.05), iron.lightened(0.3), Vector3(0.05 * signf(out.x * side), y, x))
	for side: float in [-1.0, 1.0]:
		if int(have.guns) > 0:
			var barrel: Node3D = Node3D.new()
			made.add_child(barrel)
			barrel.position = Vector3(2.2 * side, DECK + 0.82, -2.75)
			barrel.rotation.z = -1.36 * side
			barrel.scale = Vector3(1.0 + 0.22 * have.guns, 1.0 + 0.14 * have.guns, 1.0 + 0.22 * have.guns)
			Kit.add(barrel, Kit.lathe([Vector2(0.04, -0.72), Vector2(0.11, -0.66), Vector2(0.08, -0.58), Vector2(0.26, -0.5), Vector2(0.25, 0.0), Vector2(0.19, 0.75), Vector2(0.25, 0.84), Vector2(0.25, 0.96), Vector2(0.13, 0.96), Vector2(0.12, 0.5)], 18), iron.darkened(0.35) if int(have.guns) == 1 else brass.darkened(0.25), Vector3.ZERO)
			for y: float in [-0.4, -0.1, 0.25, 0.6]:
				Kit.add(barrel, Kit.ring(0.18, 0.27), brass, Vector3(0, y, 0))
		for i in int(have.loader):
			# Powder, kept a sensible distance from the fire.
			var keg: Vector3 = Vector3((2.02 - i * 0.02) * side, DECK, [-3.42, -1.55][i])
			Kit.add(made, Kit.lathe([Vector2(0.17, 0), Vector2(0.23, 0.26), Vector2(0.17, 0.52), Vector2(0.01, 0.52)], 14), wood, keg)
			for y: float in [0.12, 0.4]:
				Kit.add(made, Kit.ring(0.18, 0.225), iron, keg + Vector3(0, y, 0))
			Kit.add(made, Kit.ball(0.05), red, keg + Vector3(0, 0.55, 0))
		if int(have.trawl) > 0:
			# Booms that hold the net's mouth open.
			var foot: Vector3 = Vector3(2.0 * side, DECK + 0.5, 8.6)
			var tip: Vector3 = foot + Vector3((1.3 + 0.7 * have.trawl) * side, 1.9 + 0.5 * have.trawl, 0.5)
			Kit.add(made, Kit.hose([foot, (foot + tip) * 0.5 + Vector3(0, 0.12, 0), tip], 0.08, 0.05, 8), wood, Vector3.ZERO)
			Kit.add(made, Kit.hose([tip, tip + Vector3(-0.3 * side, -1.2, 0.5), Vector3(1.0 * side, DECK + 0.8, 9.7)], 0.025, 0.025, 5), canvas.darkened(0.25), Vector3.ZERO)
			for i in 1 + int(have.trawl):
				Kit.add(made, Kit.ball(0.17), Color(0.95, 0.45, 0.2), tip.lerp(foot, 0.16 * i) - Vector3(0, 0.22, 0))
		for i in int(have.beds):
			# Quilts first, then pillows worth bragging about.
			for y: float in [HOLD + 0.62, HOLD + 1.52]:
				if i == 0:
					for k in 6:
						Kit.add(made, Kit.box(Vector3(0.4, 0.09, 0.4)), [red, canvas, Color(0.28, 0.55, 0.62)][(k + int(side)) % 3 if side > 0.0 else k % 3], Vector3(1.21 * side + (k % 2 - 0.5) * 0.4, y + 0.02, -4.75 + int(k / 2.0) * 0.4))
				else:
					Kit.add(made, Kit.ball(0.3), brass.lightened(0.35), Vector3(1.21 * side, y + 0.08, -3.55)).scale = Vector3(1.15, 0.4, 0.7)
	if int(have.ram) > 0:
		var ram: MeshInstance3D = Kit.add(made, Kit.lathe([Vector2(0.55, 0.0), Vector2(0.5, 0.5), Vector2(0.3, 1.2), Vector2(0.24, 1.75), Vector2(0.3, 1.85), Vector2(0.26, 2.1), Vector2(0.02, 2.2)], 16), brass, Vector3(0, 0.55, -9.3))
		ram.rotation.x = -PI * 0.5 + 0.08
		for z: float in [-9.75, -10.25]:
			Kit.add(made, Kit.ring(0.42, 0.56), iron, Vector3(0, 0.58, z)).rotation.x = PI * 0.5
	if int(have.pump) > 0:
		for i in int(have.pump):
			var foot: Vector3 = Vector3(-0.15 - 0.6 * i, HOLD, 7.95)
			Kit.add(made, Kit.lathe([Vector2(0.24, 0), Vector2(0.24, 0.1), Vector2(0.17, 0.14), Vector2(0.17, 0.85), Vector2(0.21, 0.92), Vector2(0.01, 0.98)], 16), brass, foot)
			Kit.add(made, Kit.tube(0.03, 0.03, 0.9), iron, foot + Vector3(0, 1.12, -0.15)).rotation.x = 1.1
			Kit.add(made, Kit.ball(0.07), red, foot + Vector3(0, 1.32, -0.54))
		var spill: Vector3 = _skin(1.0, 2.15, 7.4)
		Kit.add(made, Kit.hose([Vector3(-0.15, HOLD + 0.6, 7.95), Vector3(0.9, HOLD + 0.8, 8.0), Vector3(spill.x - 0.3, 2.15, 7.5), spill + Vector3(0.22, 0, 0)], 0.09, 0.09, 8), iron, Vector3.ZERO)
		Kit.add(made, Kit.ring(0.09, 0.16), brass, spill + Vector3(0.1, 0, 0)).rotation.z = PI * 0.5
	# Sail: a topsail, then a jib, then the big one behind the mast.
	if int(have.sails) > 0:
		for i in 6:
			var k: float = i / 5.0 * 2.0 - 1.0
			Kit.add(made, Kit.box(Vector3(2.5 + 0.5 * (1.0 - i / 5.0), 0.36, 0.05)), red if i % 3 == 1 else canvas, Vector3(0, DECK + 5.2 - i * 0.33, -2.05 - (1.0 - k * k) * 0.45)).rotation.x = -k * 0.6
	if int(have.sails) > 1:
		Kit.fin(made, [Vector3(0, DECK + 6.2, -2.0), Vector3(0.35, DECK + 3.4, -5.4), Vector3(0, DECK + 1.7, -9.3), Vector3(0.25, DECK + 2.75, -5.4), Vector3(0, DECK + 3.9, -2.2)], canvas)
	if int(have.sails) > 2:
		Kit.fin(made, [Vector3(0, DECK + 6.3, -1.7), Vector3(0, DECK + 2.9, -1.7), Vector3(-0.3, DECK + 3.5, 1.0), Vector3(0, DECK + 4.05, 3.2), Vector3(-0.2, DECK + 5.3, 0.6)], red)
	if int(have.ice) > 0:
		var chest: Vector3 = Vector3(1.4, DECK, 9.4)
		Kit.add(made, Kit.box(Vector3(0.95, 0.55, 0.55)), Color(0.55, 0.8, 0.92), chest + Vector3(0, 0.3, 0))
		Kit.add(made, Kit.box(Vector3(1.02, 0.1, 0.62)), canvas, chest + Vector3(0, 0.62, 0))
		Kit.add(made, Kit.box(Vector3(0.14, 0.14, 0.05)), brass, chest + Vector3(0, 0.52, -0.32))
		for i in 4:
			Kit.add(made, Kit.box(Vector3(0.16, 0.16, 0.16)), Color(0.85, 0.97, 1.0), chest + Vector3(-0.3 + i * 0.2, 0.72, 0.03 * float(i % 2)), 0.3).rotation.y = i * 0.5
	if int(have.nest) > 0:
		var nest: Vector3 = Vector3(0, DECK + 5.75, -1.82)
		Kit.add(made, Kit.lathe([Vector2(0.02, 0.0), Vector2(0.4, 0.02), Vector2(0.56, 0.72), Vector2(0.5, 0.72), Vector2(0.36, 0.1)], 14), wood, nest)
		for y: float in [0.14, 0.58]:
			Kit.add(made, Kit.ring(0.42 + y * 0.2, 0.47 + y * 0.2), brass, nest + Vector3(0, y, 0))
		if int(have.nest) > 1:
			var glass: MeshInstance3D = Kit.add(made, Kit.tube(0.06, 0.1, 0.9), brass, nest + Vector3(0.3, 1.0, -0.35))
			glass.rotation.x = -1.35
			Kit.add(made, Kit.tube(0.03, 0.03, 0.5), iron, nest + Vector3(0.3, 0.78, -0.3))
	if int(have.lamp) > 0:
		Kit.add(made, Kit.tube(0.06, 0.09, 1.3), iron, Vector3(0, DECK + 0.65, -8.9))
		Kit.add(made, Kit.tube(0.3, 0.2, 0.5), brass, Vector3(0, DECK + 1.45, -9.0)).rotation.x = -PI * 0.5
		Kit.add(made, Kit.tube(0.26, 0.26, 0.04), Color(1.0, 0.95, 0.75), Vector3(0, DECK + 1.45, -9.27), 5.0).rotation.x = PI * 0.5
		var beam: SpotLight3D = SpotLight3D.new()
		beam.light_color = Color(1.0, 0.94, 0.78)
		beam.light_energy = 14.0
		beam.spot_range = 75.0
		beam.spot_angle = 24.0
		beam.spot_attenuation = 0.7
		root.add_child(beam)
		beam.position = Vector3(0, DECK + 1.45, -9.4)
		beam.rotation.x = -0.1
	Kit.add_mat(root, Kit.bake(made), null, Vector3.ZERO)
	made.free()
	return root
