extends Node3D
## Island, lake, scenery and weather. Purely visual apart from the solid shapes and is_water().

const Goods := preload("res://scripts/goods.gd")
const Kit := preload("res://scripts/kit.gd")
const Angler := preload("res://scripts/angler.gd")
const Heron := preload("res://scripts/heron.gd")
const Undertow := preload("res://scripts/undertow.gd")
const Sleeper := preload("res://scripts/sleeper.gd")
const Ocean := preload("res://scripts/ocean.gd")
const Ship := preload("res://scripts/ship.gd")
const Reef := preload("res://scripts/reef.gd")
const Piggy := preload("res://scripts/piggy.gd")

const GROUND_Y: float = 0.6
const DOCK_END: float = 25.0
const DOCK_HALF: float = 1.3
const COOLER_RADIUS: float = 2.6
const BOLT_RADIUS: float = 2.4
const HOOK_RADIUS: float = 1.8
const SLAM_RADIUS: float = 2.7
const COIN_RADIUS: float = 2.3
const BEAK_RADIUS: float = 2.4
const QUILL_RADIUS: float = 1.7

## One look per day. Colours blend from one to the next.
const LOOKS: Array = [
	{"top": Color(0.2, 0.42, 0.75), "horizon": Color(1.0, 0.72, 0.5), "lit": Color(1.0, 0.9, 0.8), "dark": Color(0.7, 0.5, 0.62), "orb": Color(1.0, 0.82, 0.55), "disc": 0.035, "cover": 0.42, "stars": 0.0, "sun": 1.5, "high": -38.0, "low": -9.0, "fog": 0.0025, "mist": 0.004, "swell": 1.0, "ambient": 0.8, "deep": Color(0.02, 0.17, 0.25), "wind": 1.0},
	{"top": Color(0.5, 0.62, 0.68), "horizon": Color(0.78, 0.85, 0.85), "lit": Color(0.92, 0.96, 0.96), "dark": Color(0.6, 0.68, 0.72), "orb": Color(1.0, 0.97, 0.88), "disc": 0.03, "cover": 0.7, "stars": 0.0, "sun": 0.75, "high": -20.0, "low": -40.0, "fog": 0.016, "mist": 0.03, "swell": 0.45, "ambient": 0.9, "deep": Color(0.06, 0.2, 0.24), "wind": 0.4},
	{"top": Color(0.1, 0.14, 0.22), "horizon": Color(0.32, 0.4, 0.46), "lit": Color(0.42, 0.47, 0.55), "dark": Color(0.1, 0.12, 0.18), "orb": Color(0.6, 0.7, 0.85), "disc": 0.01, "cover": 0.95, "stars": 0.0, "sun": 0.5, "high": -50.0, "low": -40.0, "fog": 0.007, "mist": 0.012, "swell": 2.4, "ambient": 0.75, "deep": Color(0.02, 0.1, 0.15), "wind": 3.0},
	{"top": Color(0.07, 0.03, 0.12), "horizon": Color(0.6, 0.16, 0.2), "lit": Color(0.7, 0.25, 0.28), "dark": Color(0.2, 0.05, 0.12), "orb": Color(1.0, 0.35, 0.25), "disc": 0.09, "cover": 0.35, "stars": 0.8, "sun": 0.8, "high": -24.0, "low": -34.0, "fog": 0.005, "mist": 0.01, "swell": 1.2, "ambient": 0.8, "deep": Color(0.12, 0.03, 0.09), "wind": 1.2},
	{"top": Color(0.02, 0.04, 0.13), "horizon": Color(0.12, 0.26, 0.4), "lit": Color(0.25, 0.32, 0.5), "dark": Color(0.05, 0.07, 0.15), "orb": Color(0.8, 0.9, 1.0), "disc": 0.05, "cover": 0.4, "stars": 1.0, "sun": 0.7, "high": -45.0, "low": -30.0, "fog": 0.004, "mist": 0.012, "swell": 1.7, "ambient": 0.9, "deep": Color(0.01, 0.07, 0.15), "wind": 2.0},
	{"top": Color(0.03, 0.12, 0.14), "horizon": Color(0.35, 0.6, 0.48), "lit": Color(0.45, 0.65, 0.55), "dark": Color(0.06, 0.14, 0.15), "orb": Color(0.75, 1.0, 0.8), "disc": 0.05, "cover": 0.7, "stars": 0.3, "sun": 0.8, "high": -30.0, "low": -16.0, "fog": 0.006, "mist": 0.014, "swell": 1.8, "ambient": 0.9, "deep": Color(0.0, 0.08, 0.09), "wind": 1.8},
	{"top": Color(0.05, 0.07, 0.2), "horizon": Color(0.5, 0.55, 0.78), "lit": Color(0.68, 0.73, 0.92), "dark": Color(0.12, 0.13, 0.28), "orb": Color(0.95, 0.97, 1.0), "disc": 0.06, "cover": 0.5, "stars": 1.0, "sun": 0.85, "high": -34.0, "low": -20.0, "fog": 0.004, "mist": 0.009, "swell": 0.9, "ambient": 0.95, "deep": Color(0.03, 0.06, 0.17), "wind": 0.8},
]

var map_index: int = 0  # set before the world enters the tree
var isles: Array[Dictionary] = []  # name, kind, pos
var rocks: Array[Vector3] = []  # x, radius, z of everything a boat can hit
var angler: Node3D
var undertow: Node3D
var heron: Node3D
var piggy: Node3D
var sleeper: Node3D  # best left alone
var sea: int = 0  # the number the endless ocean grows from, set before the world enters the tree
var clock: float = 0.0  # what the waves run on; kept in step for the whole crew
var rough: float = 0.1  # how high the big waves are, in metres
var _rough_goal: float = 0.1
var weather: String = "calm"
var sheltered: bool = false  # the player on this screen has a roof overhead
var _lees: Array[Vector3] = []  # x, radius, z of land that keeps the water round it quiet
var _lee_t: float = 0.0
var ocean: Node3D  # the endless part, past the home waters
var into: Node3D  # where new pieces go: this world, or one far-off island
var tree_sort: String = ""  # the only kind of tree to plant, or nothing for this map's own
var tuft: ArrayMesh  # one tuft of grass
var _tree_kinds: Dictionary = {}
var _rock: ArrayMesh
var _water: MeshInstance3D
var _bump_maps: Dictionary = {}
var reef: Node3D  # everything under the deep sea, or null on the lakes
var deep: bool = false  # the deep sea has a floor worth visiting
var clear: float = 1.0  # how much of the fog a lantern leaves
var brink: float = 124.0  # how far out anyone can go
var trench: Vector3 = Vector3.ZERO
var chest_pos: Vector3 = Vector3(0, -99, 0)
var _map: Dictionary = {}
var _boats: Array[Node3D] = []
var _loot: Dictionary = {}
var _pots: Dictionary = {}
var stores: Array[Vector3] = []  # where a customer stands at each counter
var _keepers: Array[Node3D] = []
var _cheer: Array[float] = []  # seconds of celebrating left for each shopkeeper
var _greeted: Array[float] = []  # how pleased each one is to see you, 0 to 1
var _lid: Node3D  # the cooler's
var _lid_t: float = 0.0
var hungry: bool = false  # somebody nearby is about to throw something
var _gape: float = 0.0
var _boat_yaw: Array[float] = []
var _boat_tilt: Array[float] = []
var _boat_rock: Array[float] = []
var _crabs: Array[Dictionary] = []
var _pod: Array[Node3D] = []  # dolphins
var _pod_t: float = 14.0
var _pod_from: Vector3 = Vector3.ZERO
var _pod_way: Vector3 = Vector3.FORWARD
var _wanted_pic: Sprite3D
var _wanted_text: Label3D
var _snow: GPUParticles3D
var detail: int = 2  # 0 is quick, 1 is in between, 2 is everything
var under: bool = false  # the camera is below the surface

var _look: Dictionary = {}
var _goal: Dictionary = {}
var _progress: float = 0.0
var _sun: DirectionalLight3D
var _bolt_light: DirectionalLight3D
var _env: Environment
var _sky_mat: ShaderMaterial
var _water_mat: ShaderMaterial
var _grass_mat: ShaderMaterial
var _leaf_mats: Array[ShaderMaterial] = []
var _cloud_mat: ShaderMaterial
var _clouds: Node3D
var _grass: MultiMeshInstance3D
var _rain: GPUParticles3D
var _flies: GPUParticles3D
var _fire: OmniLight3D
var _flames: GPUParticles3D
var _sparks: GPUParticles3D
var _fuel: float = 1.0
var _logs: Dictionary = {}
var _beam: Node3D
var _lamp_glass: MeshInstance3D
var shark: Node3D
var _shark_goal: Vector3 = Vector3(33, 0, 0)
var _thieves: Array[Dictionary] = []
var _hotspot: Node3D
var _birds: Array[Node3D] = []
var _swimmers: Array[Dictionary] = []
var _noise: FastNoiseLite = FastNoiseLite.new()
var _patches: FastNoiseLite = FastNoiseLite.new()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _t: float = 0.0
var _storm_t: float = 4.0
var _leap_t: float = 3.0
var _day: int = 0


func _ready() -> void:
	into = self
	_noise.seed = 11
	_noise.frequency = 0.12
	_patches.seed = 5
	_patches.frequency = 0.03
	_rng.seed = 7
	_map = Kit.MAPS[map_index]
	for row: Array in _map.isles:
		isles.append({"name": row[0], "kind": row[1], "pos": Vector3(sin(row[2]) * float(row[3]), 0, cos(row[2]) * float(row[3]))})
	deep = map_index == Kit.DEEP_MAP
	if deep:
		# There is no edge. This is only where the arithmetic starts to wobble.
		brink = 60000.0
		for isle in isles:
			if int(isle.kind) == 3:
				trench = isle.pos
	_goal = _tinted(LOOKS[0])
	_look = _goal.duplicate()
	_build_sky()
	_build_water()
	_build_island()
	_build_docks()
	_build_landmarks()
	_build_plants()
	_build_isles()
	_build_rocks()
	_build_clouds()
	_build_life()
	angler = Angler.new()
	add_child(angler)
	undertow = Undertow.new()
	add_child(undertow)
	heron = Heron.new()
	heron.ground = height
	heron.on_step = _heron_step
	add_child(heron)
	piggy = Piggy.new()
	add_child(piggy)
	if deep:
		ocean = Ocean.new()
		ocean.world = self
		add_child(ocean)
		ocean.start(sea)
		reef = Reef.new()
		reef.world = self
		add_child(reef)
		sleeper = Sleeper.new()
		add_child(sleeper)
	_tidy_up()
	_apply_look()


## Thousands of planks and pebbles that never move become a few dozen models.
func _tidy_up() -> void:
	var book: Dictionary = _in_use()
	for part: Node3D in [reef, sleeper]:
		if part != null:
			Kit.tidy(part, book)
	Kit.tidy(self, book)


## Everything that some script means to move, hide or repaint.
func _in_use() -> Dictionary:
	var book: Dictionary = {}
	Kit.hold_all(book, self)
	if get_parent() != null:
		Kit.hold_all(book, get_parent())
	for node: Node in find_children("*", "", true, false):
		if node.get_script() != null:
			Kit.hold_all(book, node)
	return book


# ------------------------------------------------------------------ rules the game asks about

func height(x: float, z: float) -> float:
	var far: float = maxf(absf(x), absf(z))
	if deep and far > 230.0:
		return maxf(sea_bed(x, z), ocean.land(x, z))
	var h: float = _home_height(x, z)
	if deep:
		h = maxf(h, sea_bed(x, z))
	for isle in isles:
		if int(isle.kind) != 3:
			h = maxf(h, _isle_height(x, z, isle.pos))
	return h


## The open sea floor: a shelf round the islands, a long slope, and one very deep hole.
func sea_bed(x: float, z: float) -> float:
	var far: float = Vector2(x, z).length()
	var hole: float = Vector2(x - trench.x, z - trench.z).length()
	var down: float = 12.0 + 26.0 * smoothstep(35.0, 130.0, far) + 26.0 * (1.0 - smoothstep(10.0, 30.0, hole))
	var wild: float = smoothstep(190.0, 290.0, far)
	if wild >= 1.0:
		return ocean.bed(x, z)
	if wild > 0.0:
		return lerpf(_home_bed(x, z, down), ocean.bed(x, z), wild)
	return _home_bed(x, z, down)


## What the sea floor looks like at a depth, the same for islands and open floor so that no edge shows.
func sea_tint(x: float, z: float, h: float) -> Color:
	var sand: Color = _map.sand
	var weed: float = smoothstep(0.0, 0.35, _patches.get_noise_2d(x, z))
	var tint: Color = sand.darkened(0.22).lerp(Color(0.2, 0.34, 0.3), weed * 0.6)
	return tint.lerp(Color(0.13, 0.16, 0.26), clampf((-h - 14.0) / 34.0, 0.0, 0.85))


func _home_bed(x: float, z: float, down: float) -> float:
	return -down + _noise.get_noise_2d(x * 0.22, z * 0.22) * 2.6 + _noise.get_noise_2d(x * 0.9, z * 0.9) * 0.5


func _isle_height(x: float, z: float, mid: Vector3) -> float:
	var r: float = Vector2(x - mid.x, z - mid.z).length()
	if r > (62.0 if deep else 30.0):
		return -90.0 if deep else -7.0
	var bumps: float = _noise.get_noise_2d(x, z)
	r += _noise.get_noise_2d(x * 0.7, z * 0.7 + 40.0) * 1.3 * smoothstep(3.0, 6.0, r)
	if deep and r > 16.0:
		return GROUND_Y + 0.1 + bumps * 0.4 - 3.99 - (r - 16.0) * 1.1
	return maxf(GROUND_Y + 0.1 + bumps * 0.15 - maxf(r - 6.5, 0.0) * 0.42, -6.8)


## Which outlying place this is: 1, 2 or 3 in the map's list, or 0 for none.
func area_at(p: Vector3) -> int:
	for i in isles.size():
		var mid: Vector3 = isles[i].pos
		if Vector2(p.x - mid.x, p.z - mid.z).length() < 21.0:
			return i + 1
	return 0


## The kind of place this is, or 0 for open lake.
func area_kind(p: Vector3) -> int:
	var which: int = area_at(p)
	if which == 0 and deep:
		return ocean.kind_at(p)
	return int(isles[which - 1].kind) if which > 0 else 0


func near_brazier(p: Vector3) -> bool:
	for isle in isles:
		var mid: Vector3 = isle.pos
		if (int(isle.kind) == 2 or int(isle.kind) == 4) and Vector2(p.x - mid.x, p.z - mid.z).length() < 4.5:
			return true
	if deep and p.y > -1.0:
		var wild: Dictionary = ocean.isle_at(p)
		if not wild.is_empty() and [2, 4, 7].has(int(wild.kind)):
			if Vector2(p.x - wild.pos.x, p.z - wild.pos.z).length() < (float(wild.size) if int(wild.kind) == 7 else 4.5):
				return true
		if not wild.is_empty() and wild.lived_in and Vector2(p.x - wild.camp.x, p.z - wild.camp.z).length() < 5.5:
			return true
	return false


func in_spring(p: Vector3) -> bool:
	return area_kind(p) == 4 and near_brazier(p)


func near_chest(p: Vector3) -> bool:
	if deep:
		return false
	return Vector2(p.x - chest_pos.x, p.z - chest_pos.z).length() < 2.3 and p.y < 20.0


## The vault is its own little world, so weather stays outside.
func set_vault(on: bool) -> void:
	piggy.set_open(on)
	_rain.visible = not on
	_snow.visible = not on
	_flies.visible = not on
	_clouds.visible = not on
	_sun.shadow_enabled = not on


func near_shrine(p: Vector3) -> bool:
	for isle in isles:
		var mid: Vector3 = isle.pos
		if int(isle.kind) == 5 and Vector2(p.x - mid.x, p.z - mid.z).length() < 3.2:
			return true
	if deep:
		var wild: Dictionary = ocean.isle_at(p)
		return not wild.is_empty() and int(wild.kind) == 5 and Vector2(p.x - wild.pos.x, p.z - wild.pos.z).length() < 3.2
	return false


const SHIP_EDGE: Array[Vector3] = [Vector3(0, 0, -9.8), Vector3(-1.6, 0, -7.5), Vector3(1.6, 0, -7.5), Vector3(-2.8, 0, -3.5), Vector3(2.8, 0, -3.5), Vector3(-3.0, 0, 1.0), Vector3(3.0, 0, 1.0), Vector3(-2.7, 0, 5.5), Vector3(2.7, 0, 5.5), Vector3(-2.3, 0, 9.8), Vector3(2.3, 0, 9.8)]


func boat_blocked(at: Vector3, yaw: float, big: float = 1.0, climb: float = -0.45, ship: bool = false) -> bool:
	if Vector2(at.x, at.z).length() > brink - 2.0:
		return true
	var edge: Array = SHIP_EDGE if ship else [Vector3(0, 0, -2.0), Vector3(0, 0, 1.9), Vector3(-0.8, 0, 0), Vector3(0.8, 0, 0), Vector3(-0.5, 0, -1.3), Vector3(0.5, 0, -1.3)]
	if ship:
		big = 1.0
	for corner: Vector3 in edge:
		var q: Vector3 = at + corner.rotated(Vector3.UP, yaw) * big
		if on_dock(q) or height(q.x, q.z) > climb:
			return true
		for rock in rocks:
			if Vector2(q.x - rock.x, q.z - rock.z).length() < rock.y:
				return true
	return false


## Somewhere dry beside a boat if there is one, otherwise the water next to it.
func landing_spot(at: Vector3) -> Vector3:
	for reach: float in [2.2, 3.2, 4.4, 5.6]:
		for i in 16:
			var q: Vector3 = at + Vector3(sin(TAU * i / 16.0), 0, cos(TAU * i / 16.0)) * reach
			if on_dock(q):
				return Vector3(q.x, GROUND_Y + 0.4, q.z)
			var h: float = height(q.x, q.z)
			if h > -0.25:
				return Vector3(q.x, h + 0.3, q.z)
	return at + Vector3(1.9, 0.2, 0)


func _home_height(x: float, z: float) -> float:
	var r: float = Vector2(x, z).length()
	var bumps: float = _noise.get_noise_2d(x, z)
	r += _noise.get_noise_2d(x * 0.7 + 90.0, z * 0.7) * 1.2 * smoothstep(10.0, 13.0, r)
	var h: float = GROUND_Y + bumps * 0.16 * smoothstep(3.0, 6.0, r)
	if r > 12.5:
		h -= (r - 12.5) * lerpf(0.2, 0.46, smoothstep(12.5, 17.0, r))
	if deep:
		return h - maxf(r - 20.0, 0.0) * 0.45
	return maxf(h, -6.5 + bumps * 0.8)


func fire_pos() -> Vector3:
	return _polar(PI * 1.25, 7.6)


## fuel is 0 (cold ashes) to 1 (roaring).
func set_fire(fuel: float) -> void:
	_fuel = fuel
	_flames.emitting = fuel > 0.0
	_sparks.emitting = fuel > 0.15
	_flames.amount_ratio = clampf(0.25 + fuel * 0.75, 0.0, 1.0)


## Driftwood on the beach: id -> position.
func set_wood(pieces: Dictionary) -> void:
	for wid: int in _logs.keys():
		if not pieces.has(wid):
			_whisk(_logs[wid])
			_logs.erase(wid)
	for wid: int in pieces:
		if _logs.has(wid):
			continue
		var pile: Node3D = Node3D.new()
		add_child(pile)
		pile.position = pieces[wid]
		pile.rotation.y = wid * 1.7
		for i in 3:
			var stick: MeshInstance3D = Kit.add(pile, Kit.tube(0.06, 0.09, 1.0 - i * 0.15), Color(0.72, 0.62, 0.5).darkened(i * 0.08), Vector3(0, 0.1 + i * 0.09, (i - 1) * 0.12))
			stick.rotation = Vector3(0, i * 0.5, PI * 0.5)
		var halo: MeshInstance3D = Kit.add(pile, Kit.ring(0.6, 0.66), Color(1.0, 0.7, 0.35), Vector3(0, 0.08, 0), 1.6)
		Kit.no_shadow(halo)
		_logs[wid] = pile


## The height something small would stand or float at.
func floor_at(p: Vector3) -> float:
	if p.y > 100.0:
		return Piggy.FLOOR_Y + 0.06
	if on_dock(p) and Vector2(p.x, p.z).length() > 11.0:
		return GROUND_Y + 0.05
	return maxf(height(p.x, p.z), -0.04)


func on_dock(p: Vector3) -> bool:
	if absf(p.x) < DOCK_HALF + 0.2 and absf(p.z) < DOCK_END + 0.2:
		return true
	return absf(p.z) < DOCK_HALF + 0.2 and absf(p.x) < DOCK_END + 0.2


## True where a bobber can land.
func is_water(p: Vector3) -> bool:
	return height(p.x, p.z) < -0.3 and not (on_dock(p) and Vector2(p.x, p.z).length() > 10.0)


# ------------------------------------------------------------------ waves

## Three long swells: which way each one runs, how tight, how fast, and its share of the height.
## shaders/water.gdshader draws exactly the same ones.
const SWELLS: Array = [[Vector2(0.8, 0.6), 0.131, 1.13, 0.5], [Vector2(0.35, 0.937), 0.203, 1.41, 0.3], [Vector2(0.98, -0.2), 0.33, 1.8, 0.2]]
const LEE: float = 34.0  # how far from land it takes for the waves to reach their full height


## How high the sea is standing at one spot.
func level_at(x: float, z: float) -> float:
	if rough < 0.02:
		return 0.0
	var share: float = 1.0
	for lee in _lees:
		share = minf(share, smoothstep(lee.y, lee.y + LEE, Vector2(x - lee.x, z - lee.z).length()))
	if share <= 0.0:
		return 0.0
	var h: float = 0.0
	for row: Array in SWELLS:
		h += sin((x * row[0].x + z * row[0].y) * float(row[1]) + clock * float(row[2])) * float(row[3])
	return h * rough * share


## Keeps this screen's waves in time with everybody else's.
func keep_time(shared: float) -> void:
	if absf(shared - clock) > 0.35:
		clock = shared


func _find_lees(at: Vector3) -> void:
	var found: Array[Vector3] = []
	for isle in isles:
		found.append(Vector3(isle.pos.x, 9.0 if int(isle.kind) == 3 else 17.0, isle.pos.z))
	if deep:
		for wild: Dictionary in ocean.isles_near(at, 420.0):
			found.append(Vector3(wild.pos.x, float(wild.size) + 7.0, wild.pos.z))
	found.sort_custom(func(a: Vector3, b: Vector3) -> bool: return Vector2(a.x - at.x, a.z - at.z).length() - a.y < Vector2(b.x - at.x, b.z - at.z).length() - b.y)
	# Home always counts, wherever you've got to: people and boats may still be there.
	_lees = found.slice(0, 13)
	_lees.append(Vector3(0, 30.0, 0))
	var packed: PackedVector3Array = PackedVector3Array(_lees)
	while packed.size() < 14:
		packed.append(Vector3(0, -99.0, 9.0e7))
	_water_mat.set_shader_parameter("lees", packed)


## Tells the water where the boats are, so it leaves the inside of them dry.
func _bail_out() -> void:
	var frames: PackedVector3Array = PackedVector3Array()
	var sizes: PackedVector3Array = PackedVector3Array()
	var rims: PackedFloat32Array = PackedFloat32Array()
	for i in 8:
		var hull: Array = _boats[i].get_meta("hull", []) if i < _boats.size() else []
		if hull.is_empty():
			frames.append_array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
			sizes.append(Vector3.ZERO)
			rims.append(0.0)
			continue
		var at: Transform3D = _boats[i].global_transform.orthonormalized()
		frames.append_array([at.basis.x, at.basis.y, at.basis.z, at.origin])
		sizes.append(Vector3(hull[0], hull[1], hull[2]))
		rims.append(hull[3])
	_water_mat.set_shader_parameter("hull_frames", frames)
	_water_mat.set_shader_parameter("hull_sizes", sizes)
	_water_mat.set_shader_parameter("hull_rims", rims)


# ------------------------------------------------------------------ look and weather

## What each kind of weather does: wave height, wind, rain, clouds, extra fog, gloom, and whether there's lightning or snow.
const WEATHERS: Dictionary = {
	"calm": [0.08, 0.6, 0.0, 0.0, 0.0, 0.0, false, false],
	"breeze": [0.38, 1.2, 0.0, 0.0, 0.0, 0.0, false, false],
	"swell": [1.15, 0.9, 0.0, 0.0, 0.0, 0.0, false, false],
	"rain": [0.5, 1.5, 0.45, 0.8, 0.002, 0.35, false, false],
	"fog": [0.15, 0.3, 0.0, 0.6, 0.013, 0.12, false, false],
	"squall": [1.0, 2.5, 1.0, 0.95, 0.004, 0.55, true, false],
	"gale": [1.7, 3.4, 0.85, 1.0, 0.005, 0.62, true, false],
	"snow": [0.5, 1.3, 0.0, 0.85, 0.006, 0.18, false, true],
}


func set_weather(kind: String) -> void:
	weather = kind
	# There isn't room on a lake for the really big ones.
	_rough_goal = float(WEATHERS[kind][0]) * (1.0 if deep else 0.42)
	set_look(_day)


func _weathered(look: Dictionary) -> Dictionary:
	var row: Array = WEATHERS[weather]
	var gloom: float = row[5]
	var gray: Color = Color(0.34, 0.39, 0.45)
	look.wind = maxf(float(row[1]), float(look.wind) * 0.7)
	look.swell = maxf(float(look.swell) * 0.8, 0.5 + float(row[0]) * 0.9)
	look.cover = maxf(float(look.cover), float(row[3]))
	look.fog = float(look.fog) + float(row[4])
	look.mist = float(look.mist) + float(row[4]) * 1.4
	look.sun = float(look.sun) * (1.0 - gloom * 0.75)
	look.ambient = float(look.ambient) * (1.0 - gloom * 0.25)
	for key: String in ["top", "horizon", "lit", "dark"]:
		look[key] = Color(look[key]).lerp(gray.darkened(0.3) if key == "dark" or key == "top" else gray.lightened(0.15), gloom)
	look.deep = Color(look.deep).lerp(Color(0.03, 0.12, 0.15), gloom)
	return look


func set_look(day: int) -> void:
	_day = clampi(day, 0, LOOKS.size() - 1)
	_goal = _weathered(_tinted(LOOKS[_day]))
	var wet_air: float = maxf(float(WEATHERS[weather][2]), 0.8 if _day == 2 else 0.0)
	_rain.emitting = wet_air > 0.0
	_rain.amount_ratio = clampf(wet_air, 0.05, 1.0)
	_flies.emitting = wet_air <= 0.0 and rough < 0.7 and map_index != 1
	_snow.emitting = map_index == 1 or bool(WEATHERS[weather][7])
	for bird in _birds:
		bird.visible = _day == 0


func _tinted(base: Dictionary) -> Dictionary:
	var out: Dictionary = base.duplicate()
	var mix_in: float = _map.mix
	var tint: Color = _map.tint
	var shade: Color = _map.water
	for key: String in ["top", "horizon"]:
		var c: Color = out[key]
		# Keep how dark the day is, borrow the map's hue.
		out[key] = c.lerp(tint * maxf(c.get_luminance() * 1.3, 0.04), mix_in)
	var d: Color = out.deep
	out.deep = d.lerp(shade, mix_in * 1.4)
	return out


func set_progress(k: float) -> void:
	_progress = clampf(k, 0.0, 1.0)


## The lighthouse stays dark until the story lights it.
func set_lamp(lit: bool) -> void:
	_beam.visible = lit
	var glass: StandardMaterial3D = _lamp_glass.material_override
	glass.emission_energy_multiplier = 3.0 if lit else 0.0
	glass.albedo_color = Color(1.0, 0.85, 0.5) if lit else Color(0.2, 0.24, 0.3)


func set_quality(level: int) -> void:
	detail = level
	_env.ssao_enabled = level > 0
	_env.volumetric_fog_enabled = level > 1
	_env.glow_enabled = level > 0
	_grass.multimesh.visible_instance_count = [2500, 5500, -1][level]
	get_viewport().msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][level]
	_sun.directional_shadow_mode = [DirectionalLight3D.SHADOW_ORTHOGONAL, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS][level]
	_sun.directional_shadow_max_distance = [40.0, 55.0, 70.0][level]
	# Coarser shadows need more room, or walls end up speckled with their own.
	_sun.shadow_bias = [0.2, 0.15, 0.12][level]
	_sun.shadow_normal_bias = [4.0, 3.2, 2.8][level]
	_sun.light_angular_distance = [0.0, 0.0, 0.6][level]
	_sun.shadow_blur = [0.8, 1.0, 1.5][level]
	_fire.shadow_enabled = level > 0
	RenderingServer.directional_shadow_atlas_set_size([2048, 3072, 4096][level], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][level])
	if ocean != null:
		ocean.thin_grass()


func _apply_look() -> void:
	_sky_mat.set_shader_parameter("top", _look.top)
	_sky_mat.set_shader_parameter("horizon", _look.horizon)
	_sky_mat.set_shader_parameter("cloud_lit", _look.lit)
	_sky_mat.set_shader_parameter("cloud_dark", _look.dark)
	_sky_mat.set_shader_parameter("orb", _look.orb)
	_sky_mat.set_shader_parameter("orb_size", _look.disc)
	_sky_mat.set_shader_parameter("cover", _look.cover)
	_sky_mat.set_shader_parameter("stars", _look.stars)
	_water_mat.set_shader_parameter("deep", _look.deep)
	_water_mat.set_shader_parameter("swell", _look.swell)
	_grass_mat.set_shader_parameter("wind", _look.wind)
	for mat in _leaf_mats:
		mat.set_shader_parameter("wind", _look.wind)
	_cloud_mat.set_shader_parameter("color", _look.lit)
	_sun.light_color = _look.orb
	_sun.light_energy = _look.sun
	_env.ambient_light_energy = _look.ambient
	_env.fog_density = float(_look.fog) * clear
	_env.volumetric_fog_density = float(_look.mist) * clear
	var haze: Color = _look.horizon
	_env.fog_light_color = haze.lerp(_look.top, 0.3)
	_env.volumetric_fog_albedo = haze.lerp(Color.WHITE, 0.4)


## Below the surface the light goes blue, then goes.
func _apply_depth(cam_pos: Vector3) -> void:
	var down: float = level_at(cam_pos.x, cam_pos.z) - cam_pos.y
	var wet: bool = down > 0.05
	if wet != under:
		under = wet
		_water_mat.set_shader_parameter("under", 1.0 if wet else 0.0)
		_env.fog_sky_affect = 1.0 if wet else 0.15
		_env.volumetric_fog_enabled = detail > 1 and not wet
		_rain.visible = not wet
		_flies.visible = not wet
	if not wet:
		return
	var k: float = smoothstep(0.0, 1.0, clampf(down / 58.0, 0.0, 1.0))
	var day_light: float = clampf(float(_look.sun) / 1.4, 0.45, 1.0)
	var blue: Color = Color(0.1, 0.46, 0.58).lerp(Color(0.012, 0.05, 0.12), k) * day_light
	_env.fog_light_color = Color(blue.r, blue.g, blue.b)
	_env.fog_density = lerpf(0.02, 0.034, k)
	if cam_pos.y < -150.0:
		# Somebody else's dream, in somebody else's colours.
		_env.fog_light_color = Color(0.03, 0.13, 0.12)
		_env.fog_density = 0.013
		_env.ambient_light_energy = 0.75
		_sun.light_energy = 0.3
		return
	_water_mat.set_shader_parameter("under_tint", Color(blue.r, blue.g, blue.b).lightened(0.25))
	_sun.light_energy *= exp(-down / 17.0)
	_env.ambient_light_energy = lerpf(0.95, 0.4, k)


func tick(delta: float, cam_pos: Vector3) -> void:
	var t9: int = Time.get_ticks_usec()
	tick_x(delta, cam_pos)
	if Time.get_ticks_usec() - t9 > 6000:
		print('TICKS world.gd tick ', Time.get_ticks_usec() - t9, ' at ', Engine.get_process_frames())

func tick_x(delta: float, cam_pos: Vector3) -> void:
	_t += delta
	clock += delta
	rough = move_toward(rough, _rough_goal, delta * 0.07)
	_lee_t -= delta
	if _lee_t <= 0.0:
		_lee_t = 0.5
		_find_lees(cam_pos)
	_water_mat.set_shader_parameter("clock", clock)
	_water_mat.set_shader_parameter("rough", rough)
	_bail_out()
	for key: String in _goal:
		_look[key] = lerp(_look[key], _goal[key], clampf(delta * 0.8, 0.0, 1.0))
	_apply_look()
	if deep:
		_apply_depth(cam_pos)
		# The sea and the sky come along with you. The waves are worked out from where they are, so nobody can tell.
		_water.position = Vector3(snappedf(cam_pos.x, 3.1), 0.0, snappedf(cam_pos.z, 3.1))
		_clouds.position = Vector3(cam_pos.x, 0.0, cam_pos.z)
		if Vector2(cam_pos.x, cam_pos.z).length() > 60.0:
			_flies.position = Vector3(cam_pos.x, 1.6, cam_pos.z)
		ocean.tick(delta, cam_pos)
	_sun.rotation_degrees = Vector3(lerpf(_look.high, _look.low, _progress), -35.0, 0.0)
	_bolt_light.light_energy = maxf(_bolt_light.light_energy - delta * 9.0, 0.0)
	_rain.global_position = Vector3(cam_pos.x, cam_pos.y + 11.0, cam_pos.z)
	_fire.light_energy = (2.6 + sin(_t * 13.0) * 0.3 + sin(_t * 31.0) * 0.25) * smoothstep(0.0, 0.5, _fuel)
	_beam.rotation.y += delta * 0.6
	_snow.global_position = Vector3(cam_pos.x, cam_pos.y + 7.0, cam_pos.z)
	_clouds.rotation.y += delta * 0.004
	if _hotspot.visible:
		_hotspot.rotation.y += delta * 0.8
	for i in _birds.size():
		var a: float = _t * 0.16 + i * 0.35
		var bird: Node3D = _birds[i]
		bird.position = Vector3(cos(a) * (30.0 + i * 3.0), 15.0 + sin(_t * 0.5 + i) * 1.5, sin(a) * (30.0 + i * 3.0))
		bird.rotation.y = -a + PI
		var flap: float = sin(_t * 7.0 + i * 2.0) * 0.5
		bird.get_child(0).rotation.z = flap
		bird.get_child(1).rotation.z = -flap
	_swim(delta)
	for i in _keepers.size():
		_tend(i, delta, cam_pos)
	_sway(delta)
	piggy.tick(delta)
	_move_shark(delta)
	_move_thieves(delta)
	_rain.visible = not under and not sheltered
	_snow.visible = not under and not sheltered
	if _day == 2 or bool(WEATHERS[weather][6]):
		_storm_t -= delta
		if _storm_t <= 0.0:
			_storm_t = randf_range(5.0, 11.0)
			_bolt_light.light_energy = 1.2


## A shopkeeper leans over to look at you, waves you in, and dances when something sells.
func _tend(i: int, delta: float, eye: Vector3) -> void:
	var k: Node3D = _keepers[i]
	var store: Node3D = k.get_parent()
	var you: Vector3 = store.to_local(eye)
	var near: bool = Vector2(you.x, you.z).length() < 10.5 and you.z > 0.0 and eye.y < 20.0
	_greeted[i] = move_toward(_greeted[i], 1.0 if near else 0.0, delta * (0.45 if near else 0.6))
	_cheer[i] = maxf(_cheer[i] - delta, 0.0)
	var glad: float = clampf(_cheer[i] * 2.0, 0.0, 1.0)
	var paws: Array[Node3D] = k.get_meta("paws")
	var turn: float = sin(_t * 0.7 + i * 2.0) * 0.35
	if near:
		turn = clampf(atan2(you.x, you.z), -0.9, 0.9)
	k.rotation.y = lerp_angle(k.rotation.y, turn + sin(_t * 13.0) * 0.4 * glad, clampf(delta * 5.0, 0.0, 1.0))
	k.position.y = 0.1 + absf(sin(_t * 1.8 + i)) * 0.05 + absf(sin(_t * 9.0)) * 0.3 * glad
	k.rotation.x = lerpf(k.rotation.x, 0.12 if near else 0.0, clampf(delta * 4.0, 0.0, 1.0))
	k.rotation.z = sin(_t * 1.1 + i) * 0.03
	# The wave lasts from noticing you until it's sure you've noticed back.
	var wave: float = smoothstep(0.08, 0.2, _greeted[i]) * (1.0 - smoothstep(0.75, 0.95, _greeted[i])) if near else 0.0
	paws[1].rotation.x = lerpf(paws[1].rotation.x, -2.3 * maxf(wave, glad), clampf(delta * 9.0, 0.0, 1.0))
	paws[1].rotation.z = sin(_t * 12.0) * 0.5 * maxf(wave, glad)
	paws[0].rotation.x = lerpf(paws[0].rotation.x, -2.3 * glad + sin(_t * 2.1 + i) * 0.12, clampf(delta * 9.0, 0.0, 1.0))


## Something sold: the nearest shopkeeper is delighted.
func cheer_keeper(at: Vector3) -> void:
	var best: int = -1
	var least: float = 7.0
	for i in _keepers.size():
		var far: float = _keepers[i].global_position.distance_to(at)
		if far < least:
			least = far
			best = i
	if best >= 0:
		_cheer[best] = 1.6


## The cooler claps its lid when it's fed.
func clap_lid() -> void:
	_lid_t = 1.0


## The small things that never quite keep still.
func _sway(delta: float) -> void:
	_lid_t = maxf(_lid_t - delta * 1.4, 0.0)
	_gape = lerpf(_gape, 0.55 if hungry else 0.0, clampf(delta * 6.0, 0.0, 1.0))
	_lid.rotation.x = 1.0 + _gape + sin(_lid_t * PI * 3.0) * 0.75 * _lid_t + sin(_t * 0.8) * 0.015
	for id: int in _pots:
		var float_node: Node3D = _pots[id]
		float_node.position.y = sin(_t * 1.6 + id) * 0.07
		float_node.rotation.x = sin(_t * 1.2 + id * 2.0) * 0.12
		float_node.rotation.z = cos(_t * 1.0 + id) * 0.12
	_scuttle(delta)
	if deep:
		_leap_pod(delta)


## Crabs on the beach. They go sideways, stop to think, and run from big feet.
func _build_crabs() -> void:
	for i in 7:
		var crab: Node3D = Node3D.new()
		add_child(crab)
		var red: Color = Color(0.95, 0.42, 0.26).lightened(_rng.randf() * 0.15)
		Kit.add(crab, Kit.ball(0.15), red, Vector3(0, 0.13, 0)).scale = Vector3(1.25, 0.65, 0.95)
		var claws: Array[Node3D] = []
		for side: float in [-1.0, 1.0]:
			Kit.add(crab, Kit.tube(0.012, 0.012, 0.09), red, Vector3(0.05 * side, 0.24, -0.08))
			Kit.add(crab, Kit.ball(0.03), Color(0.05, 0.04, 0.06), Vector3(0.05 * side, 0.29, -0.08))
			var claw: Node3D = Node3D.new()
			crab.add_child(claw)
			claw.position = Vector3(0.16 * side, 0.15, -0.08)
			Kit.add(claw, Kit.ball(0.07), red.darkened(0.08), Vector3(0.05 * side, 0.03, -0.07)).scale = Vector3(0.8, 0.8, 1.3)
			claws.append(claw)
			for k in 3:
				Kit.add(crab, Kit.tube(0.01, 0.02, 0.17), red.darkened(0.15), Vector3(0.18 * side, 0.07, -0.05 + k * 0.07)).rotation.z = 0.9 * side
		_crabs.append({"node": crab, "claws": claws, "a": _rng.randf() * TAU, "goal": _rng.randf() * TAU, "rest": _rng.randf() * 4.0, "r": _rng.randf_range(12.6, 13.5)})


func _scuttle(delta: float) -> void:
	var viewer: Camera3D = get_viewport().get_camera_3d()
	var eye: Vector3 = viewer.global_position if viewer != null else Vector3(0, 99, 0)
	for crab in _crabs:
		var node: Node3D = crab.node
		crab.rest = float(crab.rest) - delta
		var scared: bool = Vector2(eye.x - node.position.x, eye.z - node.position.z).length() < 5.5 and eye.y < 9.0
		if float(crab.rest) <= 0.0 or (scared and float(crab.rest) < 90.0):
			var gap: float = wrapf(float(crab.a) - atan2(eye.x, eye.z), -PI, PI)
			crab.goal = float(crab.a) + ((0.5 if gap > 0.0 else -0.5) if scared else randf_range(-0.45, 0.45))
			crab.rest = 100.0
		if float(crab.rest) > 50.0:
			var left: float = float(crab.goal) - float(crab.a)
			var step: float = (0.22 if scared else 0.07) * delta
			crab.a = float(crab.a) + clampf(left, -step, step)
			if absf(left) < 0.005:
				crab.rest = randf_range(1.5, 6.0)
		var moving: bool = float(crab.rest) > 50.0
		var x: float = sin(float(crab.a)) * float(crab.r)
		var z: float = cos(float(crab.a)) * float(crab.r)
		node.position = Vector3(x, floor_at(Vector3(x, 1.0, z)) + (absf(sin(_t * 26.0)) * 0.03 if moving else 0.0), z)
		# Facing out to sea, so going round the beach is going sideways.
		node.rotation.y = float(crab.a) + PI
		node.rotation.z = sin(_t * 26.0) * 0.08 if moving else 0.0
		var snip: float = maxf(sin(_t * 2.3 + float(crab.r) * 9.0), 0.0) * (0.9 if scared else 0.45)
		crab.claws[0].rotation.x = snip
		crab.claws[1].rotation.x = snip


## Dolphins, now and then, on their way somewhere.
func _build_pod() -> void:
	var gray: Color = Color(0.4, 0.5, 0.62)
	for i in 4:
		var one: Node3D = Node3D.new()
		add_child(one)
		var skin: StandardMaterial3D = Kit.material(Color.WHITE, 0.0, 0.3)
		skin.vertex_color_use_as_albedo = true
		skin.vertex_color_is_srgb = true
		Kit.add_mat(one, Kit.fish_body([0.02, 0.07, 0.1, 0.27, 0.36, 0.38, 0.33, 0.24, 0.13, 0.07], 2.6, 0.9, gray, gray, 1.0, 0.0), skin, Vector3.ZERO)
		Kit.fin(one, [Vector3(0, 0.3, 0.0), Vector3(0, 0.75, 0.42), Vector3(0, 0.3, 0.5)], gray.darkened(0.12))
		for side: float in [-1.0, 1.0]:
			Kit.fin(one, [Vector3(0, 0, 1.2), Vector3(0.55 * side, 0, 1.6), Vector3(0, 0, 1.45)], gray.darkened(0.12))
			Kit.fin(one, [Vector3(0.28 * side, -0.12, -0.35), Vector3(0.75 * side, -0.35, 0.05), Vector3(0.28 * side, -0.15, 0.0)], gray.darkened(0.12))
			Kit.add(one, Kit.ball(0.035), Color(0.04, 0.04, 0.06), Vector3(0.22 * side, 0.08, -0.72))
		one.visible = false
		_pod.append(one)


func _leap_pod(delta: float) -> void:
	_pod_t -= delta
	if _pod_t < -13.0:
		_pod_t = randf_range(18.0, 40.0)
		for one in _pod:
			one.visible = false
	if _pod_t > 0.0:
		return
	if not _pod[0].visible:
		var viewer: Camera3D = get_viewport().get_camera_3d()
		var eye: Vector3 = viewer.global_position if viewer != null else Vector3.ZERO
		var a: float = randf() * TAU
		_pod_way = Vector3(sin(a + PI * 0.5), 0, cos(a + PI * 0.5))
		_pod_from = Vector3(eye.x, 0, eye.z) + Vector3(sin(a), 0, cos(a)) * 27.0 - _pod_way * 45.0
	for i in _pod.size():
		var gone: float = -_pod_t - i * 0.35
		var at: Vector3 = _pod_from + _pod_way * (gone * 8.0) + Vector3(_pod_way.z, 0, -_pod_way.x) * (i - 1.5) * 2.4
		var leap: float = gone * 2.1
		at.y = sin(leap) * 1.9 - 0.7
		var clear_water: bool = gone > 0.0 and height(at.x, at.z) < -3.0
		# A splash on the way out and another on the way in.
		if clear_water and _pod[i].visible and (_pod[i].position.y < -0.1) != (at.y < -0.1):
			splash(at, 1.3)
		_pod[i].visible = clear_water or i == 0
		_pod[i].position = at if clear_water else Vector3(at.x, -60.0, at.z)
		_pod[i].rotation = Vector3(cos(leap) * 0.62, atan2(-_pod_way.x, -_pod_way.z), 0)


## A little puff of sand or grass under a landing.
func dust(at: Vector3, amount: int) -> void:
	if at.y > 100.0 or under:
		return
	var p: GPUParticles3D = Kit.particles(amount, 0.6, Color(0.93, 0.86, 0.7, 0.55), 0.24, Vector3(0.22, 0.02, 0.22), Vector2(0.5, 1.3), Vector3(0, -0.8, 0), 0.0)
	p.one_shot = true
	p.explosiveness = 0.95
	add_child(p)
	p.position = at + Vector3(0, 0.08, 0)
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)


## Whatever was picked up jumps, spins and is gone.
func _whisk(node: Node3D) -> void:
	var tw: Tween = node.create_tween()
	tw.set_parallel(true)
	tw.tween_property(node, "position:y", node.position.y + 1.3, 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(node, "rotation:y", node.rotation.y + 4.0, 0.32)
	tw.tween_property(node, "scale", Vector3.ONE * 0.02, 0.32).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tw.chain().tween_callback(node.queue_free)


func _swim(delta: float) -> void:
	for f: Dictionary in _swimmers:
		f.a += delta * f.speed
		var node: Node3D = f.node
		node.position = Vector3(cos(f.a) * f.r, f.depth + sin(_t + f.r) * 0.1, sin(f.a) * f.r)
		node.rotation.y = -f.a + (PI if f.speed > 0.0 else 0.0)
		node.rotation.z = 0.0
	_leap_t -= delta
	if _leap_t <= 0.0:
		_leap_t = randf_range(2.5, 6.0)
		_leap()


## A fish jumps somewhere out on the lake.
func _leap() -> void:
	var a: float = randf() * TAU
	var r: float = randf_range(22.0, 42.0)
	var from: Vector3 = Vector3(cos(a) * r, -0.4, sin(a) * r)
	if not is_water(from):
		return
	var f: Node3D = Kit.make_fish(randi_range(1, 8))
	add_child(f)
	f.position = from
	var heading: float = randf() * TAU
	var along: Vector3 = Vector3(-sin(heading), 0, -cos(heading))
	f.rotation.y = heading
	splash(from, 0.6)
	var tw: Tween = create_tween()
	tw.tween_method(_leap_step.bind(f, from, along), 0.0, 1.0, 0.85)
	tw.tween_callback(_leap_done.bind(f))


func _leap_step(k: float, f: Node3D, from: Vector3, along: Vector3) -> void:
	f.position = from + along * k * 2.6 + Vector3(0, sin(k * PI) * 1.7, 0)
	f.rotation.x = cos(k * PI)


func _leap_done(f: Node3D) -> void:
	splash(f.position, 0.8)
	f.queue_free()


func bolt(at: Vector3) -> void:
	_bolt_light.light_energy = 3.5
	var root: Node3D = Node3D.new()
	add_child(root)
	var from: Vector3 = at
	for i in 9:
		var to: Vector3 = Vector3(at.x + randf_range(-1.6, 1.6), at.y + (i + 1) * 4.0, at.z + randf_range(-1.6, 1.6))
		var seg: MeshInstance3D = Kit.add(root, Kit.tube(0.09, 0.07, from.distance_to(to)), Color(0.75, 0.88, 1.0), (from + to) * 0.5, 9.0)
		Kit.no_shadow(seg)
		seg.quaternion = Quaternion(Vector3.UP, (to - from).normalized())
		from = to
	var tw: Tween = create_tween()
	tw.tween_interval(0.16)
	tw.tween_callback(root.queue_free)


func ripple(at: Vector3, size: float) -> void:
	var mat: StandardMaterial3D = Kit.material(Color(1, 1, 1, 0.55), 0.3)
	var mi: MeshInstance3D = Kit.add_mat(self, Kit.ring(0.9, 1.0), mat, Vector3(at.x, 0.12 + level_at(at.x, at.z), at.z))
	Kit.no_shadow(mi)
	mi.scale = Vector3(0.15, 0.1, 0.15)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(size, 0.1, size), 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(mat, "albedo_color:a", 0.0, 1.1)
	tw.chain().tween_callback(mi.queue_free)


func splash(at: Vector3, size: float) -> void:
	ripple(at, size * 1.6)
	var p: GPUParticles3D = Kit.particles(int(24 * size) + 8, 0.8, Color(0.92, 0.98, 1.0, 0.85), 0.16 * size + 0.05, Vector3(0.15, 0.02, 0.15) * size, Vector2(2.5, 5.0) * sqrt(size), Vector3(0, -11, 0), 0.0)
	p.one_shot = true
	p.explosiveness = 0.95
	add_child(p)
	p.position = Vector3(at.x, 0.1, at.z)
	p.emitting = true
	get_tree().create_timer(1.6).timeout.connect(p.queue_free)


## A warning circle that fills up, then something lands in it.
## type: 0 lightning, 1 falling hook, 2 tentacle, 3 giant coin, 4 beak, 5 falling quill
func add_mark(at: Vector3, seconds: float, type: int) -> void:
	var root: Node3D = Node3D.new()
	add_child(root)
	var floor_y: float = GROUND_Y if on_dock(at) else maxf(height(at.x, at.z), 0.1)
	if at.y > 100.0:
		floor_y = Piggy.FLOOR_Y
	root.position = Vector3(at.x, floor_y + 0.22, at.z)
	var radius: float = strike_radius(type)
	var color: Color = [Color(1.0, 0.95, 0.35), Color(1.0, 0.2, 0.15), Color(0.3, 1.0, 0.75), Color(1.0, 0.7, 0.15), Color(0.85, 0.92, 1.0), Color(0.6, 0.55, 1.0)][type]
	var edge: MeshInstance3D = Kit.add(root, Kit.ring(radius - 0.1, radius), color, Vector3.ZERO, 3.0)
	Kit.no_shadow(edge)
	var disc: MeshInstance3D = Kit.add(root, Kit.tube(radius, radius, 0.03), Color(color.r, color.g, color.b, 0.3), Vector3.ZERO, 0.8)
	Kit.no_shadow(disc)
	disc.scale = Vector3(0.05, 1, 0.05)
	var tw: Tween = create_tween()
	tw.tween_property(disc, "scale", Vector3.ONE, seconds)
	if type == 3:
		var coin: MeshInstance3D = Kit.add(root, Kit.tube(radius, radius, 0.45), Color(1.0, 0.8, 0.25), Vector3(0, 30, 0), 0.5)
		Kit.add(coin, Kit.ring(radius * 0.72, radius * 0.84), Color(0.85, 0.6, 0.12), Vector3(0, -0.2, 0))
		tw.parallel().tween_property(coin, "position:y", 0.2, seconds).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUART)
		tw.tween_interval(0.7)
		tw.tween_property(coin, "position:y", -1.2, 0.5)
	elif type == 2:
		_swing_tentacle(at, seconds)
	elif type == 4:
		# The heron does the rest.
		tw.tween_callback(splash.bind(at, 1.6))
	elif type == 5:
		var quill: Node3D = Node3D.new()
		root.add_child(quill)
		quill.position.y = 34.0
		Kit.add(quill, Kit.tube(0.05, 0.01, 4.4), Color(0.9, 0.92, 1.0), Vector3(0, 2.0, 0))
		Kit.fin(quill, [Vector3(0, 0.9, 0), Vector3(0.55, 2.0, 0), Vector3(0.4, 3.9, 0), Vector3(0, 4.4, 0), Vector3(-0.4, 3.9, 0), Vector3(-0.55, 2.0, 0)], Color(0.2, 0.24, 0.45))
		tw.parallel().tween_property(quill, "position:y", -0.2, seconds).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
		tw.tween_interval(1.2)
		tw.tween_property(quill, "scale", Vector3.ONE * 0.01, 0.3)
	elif type == 1:
		var line: MeshInstance3D = Kit.add(root, Kit.tube(0.04, 0.04, 40.0), Color(1.0, 0.25, 0.2), Vector3(0, 60, 0), 2.0)
		Kit.no_shadow(line)
		var claw: MeshInstance3D = Kit.add(line, Kit.ring(0.45, 0.65), Color(0.85, 0.88, 0.95), Vector3(0, -20.4, 0), 0.4)
		claw.rotation.x = PI * 0.5
		tw.parallel().tween_property(line, "position:y", 21.0, seconds).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(line, "position:y", 60.0, 0.5)
	else:
		tw.tween_callback(bolt.bind(at))
	tw.tween_callback(root.queue_free)


func strike_radius(type: int) -> float:
	return [BOLT_RADIUS, HOOK_RADIUS, SLAM_RADIUS, COIN_RADIUS, BEAK_RADIUS, QUILL_RADIUS][type]


## Rises out of the water on the far side, then falls across the mark.
func _swing_tentacle(at: Vector3, seconds: float) -> void:
	var away: Vector3 = undertow.position - at
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else Vector3.FORWARD
	var arm: Node3D = Node3D.new()
	add_child(arm)
	var root_spot: Vector3 = at + away * 8.0
	arm.position = Vector3(root_spot.x, -10.0, root_spot.z)
	arm.rotation.y = atan2(away.x, away.z)
	var skin: StandardMaterial3D = Kit.material(Color(0.1, 0.36, 0.37), 0.12, 0.25)
	Kit.add_mat(arm, Kit.lathe([Vector2(1.0, 0), Vector2(0.95, 3.0), Vector2(0.75, 6.0), Vector2(0.45, 8.6), Vector2(0.05, 10.4)], 18), skin, Vector3.ZERO)
	for i in 9:
		var sucker: MeshInstance3D = Kit.add(arm, Kit.ball(0.34 - i * 0.025), Color(0.95, 0.75, 0.72), Vector3(0, 1.4 + i * 0.95, -0.85 + i * 0.075))
		sucker.scale = Vector3(1, 1, 0.5)
	var tw: Tween = create_tween()
	tw.tween_property(arm, "position:y", -0.6, seconds * 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(arm, "rotation:x", 0.35, seconds * 0.55)
	tw.tween_property(arm, "rotation:x", -1.45, seconds * 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_callback(splash.bind(at, 2.6))
	tw.tween_interval(0.35)
	tw.tween_property(arm, "position:y", -13.0, 0.8).set_ease(Tween.EASE_IN)
	tw.tween_callback(arm.queue_free)


func _heron_step(at: Vector3) -> void:
	if is_water(at):
		ripple(at, 3.2)


func set_shark(at: Vector3, on: bool) -> void:
	if on and not shark.visible:
		shark.position = at
	shark.visible = on
	_shark_goal = at


func _move_shark(delta: float) -> void:
	if not shark.visible:
		return
	var before: Vector3 = shark.position
	var goal: Vector3 = _shark_goal + Vector3(0, level_at(_shark_goal.x, _shark_goal.z) if _shark_goal.y > -1.0 else 0.0, 0)
	shark.position = shark.position.lerp(goal, clampf(delta * 6.0, 0.0, 1.0))
	var moved: Vector3 = shark.position - before
	if moved.length() > 0.002:
		shark.rotation.y = lerp_angle(shark.rotation.y, atan2(-moved.x, -moved.z), clampf(delta * 5.0, 0.0, 1.0))
	shark.rotation.z = sin(_t * 3.0) * 0.08


## A gull that dives at someone's bag. It arrives after the given seconds.
func send_thief(target: Node3D, seconds: float) -> void:
	var bird: Node3D = _make_bird()
	bird.scale = Vector3.ONE * 1.5
	_thieves.append({"node": bird, "target": target, "left": seconds, "total": seconds, "turn": randf() * TAU})


func _move_thieves(delta: float) -> void:
	for i in range(_thieves.size() - 1, -1, -1):
		var g: Dictionary = _thieves[i]
		var bird: Node3D = g.node
		g.left -= delta
		if g.left < -1.6 or not is_instance_valid(g.target):
			bird.queue_free()
			_thieves.remove_at(i)
			continue
		var k: float = g.left / g.total
		var out: Vector3 = Vector3(sin(g.turn), 0, cos(g.turn))
		var away: Vector3 = out * 15.0 * k + Vector3(0, 13.0 * absf(k), 0)
		bird.global_position = g.target.global_position + Vector3(0, 1.9, 0) + away
		bird.rotation.y = g.turn
		var flap: float = sin(_t * 14.0) * 0.6
		bird.get_child(0).rotation.z = flap
		bird.get_child(1).rotation.z = -flap


## Where the bubbles are, or nowhere.
func bubbling() -> Vector3:
	return _hotspot.position if _hotspot.visible else Vector3.INF


func set_hotspot(at: Vector3, on: bool) -> void:
	_hotspot.visible = on
	_hotspot.position = Vector3(at.x, 0.12, at.z)


# ------------------------------------------------------------------ building

func _solid(shape: Shape3D, pos: Vector3, turn: float = 0.0) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs: CollisionShape3D = CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	into.add_child(body)
	body.position = pos
	body.rotation.y = turn


func _drum(radius: float, tall: float) -> CylinderShape3D:
	var c: CylinderShape3D = CylinderShape3D.new()
	c.radius = radius
	c.height = tall
	return c


func _crate(size: Vector3) -> BoxShape3D:
	var b: BoxShape3D = BoxShape3D.new()
	b.size = size
	return b


func _polar(angle: float, r: float) -> Vector3:
	var x: float = sin(angle) * r
	var z: float = cos(angle) * r
	return Vector3(x, height(x, z), z)


func _build_sky() -> void:
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = preload("res://shaders/sky.gdshader")
	var sky: Sky = Sky.new()
	sky.sky_material = _sky_mat
	# What the sky lights and reflects is worked out a little each frame. It changes far too slowly to tell.
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.tonemap_exposure = 1.1
	_env.tonemap_white = 6.0
	_env.glow_enabled = true
	_env.glow_intensity = 0.7
	_env.glow_bloom = 0.06
	_env.ssao_enabled = true
	_env.ssao_radius = 1.2
	_env.ssao_intensity = 2.0
	_env.fog_enabled = true
	_env.fog_sky_affect = 0.15
	_env.volumetric_fog_enabled = true
	_env.volumetric_fog_length = 70.0
	_env.volumetric_fog_sky_affect = 0.2
	_env.adjustment_enabled = true
	_env.adjustment_saturation = 1.14
	_env.adjustment_contrast = 1.04
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.shadow_blur = 1.5
	_sun.light_angular_distance = 0.6
	_sun.directional_shadow_max_distance = 70.0
	add_child(_sun)
	_bolt_light = DirectionalLight3D.new()
	_bolt_light.light_color = Color(0.75, 0.85, 1.0)
	_bolt_light.light_energy = 0.0
	_bolt_light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_bolt_light.rotation_degrees = Vector3(-65, 80, 0)
	add_child(_bolt_light)


func _noise_map(freq: float, bump: float) -> NoiseTexture2D:
	var key: Vector2 = Vector2(freq, bump)
	if _bump_maps.has(key):
		return _bump_maps[key]
	var n: FastNoiseLite = FastNoiseLite.new()
	n.frequency = freq
	n.fractal_octaves = 4
	var t: NoiseTexture2D = NoiseTexture2D.new()
	t.noise = n
	t.seamless = true
	t.as_normal_map = true
	t.bump_strength = bump
	t.width = 256
	t.height = 256
	_bump_maps[key] = t
	return t


func _build_water() -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(620, 620) if deep else Vector2(360, 360)
	plane.subdivide_width = 200
	plane.subdivide_depth = 200
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = preload("res://shaders/water.gdshader")
	_water_mat.set_shader_parameter("ripple_tex", _noise_map(0.02, 6.0))
	_water = Kit.add_mat(self, plane, _water_mat, Vector3.ZERO)
	Kit.no_shadow(_water)


func _build_island() -> void:
	var radii: Array[float] = []
	var r: float = 0.05
	while r < (38.0 if deep else 60.0):
		radii.append(r)
		r += 0.6 if r < 24.0 else 4.0
	if not deep:
		radii.append(170.0)
	_build_ground(Vector3.ZERO, radii, 120, 11.6, true)

	# The cooler. Fish go in from outside the gold ring, by air.
	var top: float = GROUND_Y
	Kit.add(self, Kit.box(Vector3(1.9, 0.85, 1.2)), Color(0.85, 0.24, 0.2), Vector3(0, top + 0.45, 0))
	Kit.add(self, Kit.box(Vector3(1.94, 0.1, 1.24)), Color(1.0, 0.96, 0.88), Vector3(0, top + 0.72, 0))
	_lid = Node3D.new()
	add_child(_lid)
	_lid.position = Vector3(0, top + 0.76, -0.24)
	_lid.rotation.x = 1.0
	Kit.add(_lid, Kit.box(Vector3(2.0, 0.14, 1.3)), Color(1.0, 0.96, 0.88), Vector3(0, 0, -0.65))
	Kit.add(self, Kit.box(Vector3(1.75, 0.1, 1.05)), Color(0.75, 0.93, 1.0), Vector3(0, top + 0.88, 0), 0.5)
	for i in 5:
		var f: Node3D = Kit.make_fish([2, 3, 6, 4, 2][i])
		add_child(f)
		f.scale *= 0.75
		f.position = Vector3(-0.65 + i * 0.32, top + 0.98, 0.1)
		f.rotation = Vector3(0.5, _rng.randf_range(-0.5, 0.5), 0.6)
	Kit.no_shadow(Kit.add(self, Kit.ring(COOLER_RADIUS - 0.08, COOLER_RADIUS), Color(1.0, 0.82, 0.3), Vector3(0, top + 0.05, 0), 2.0))


## A round patch of land. green is how far the grass reaches.
func _build_ground(mid: Vector3, radii: Array[float], columns: int, green_reach: float, home: bool) -> void:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sand: Color = _map.sand
	var grass: Color = _map.grass
	for ring_r in radii:
		for j in columns:
			var a: float = TAU * j / columns
			var x: float = mid.x + sin(a) * ring_r
			var z: float = mid.z + cos(a) * ring_r
			var h: float = _home_height(x, z) if home else _isle_height(x, z, mid)
			var patch: float = _noise.get_noise_2d(x * 2.5, z * 2.5)
			var tint: Color = sand.lightened(patch * 0.15)
			if h < 0.12:
				tint = sand.darkened(0.3)
			if h < -0.4:
				tint = sand.darkened(0.42).lerp(Color(0.1, 0.24, 0.26), clampf(-h / 6.0, 0.0, 1.0))
				if deep:
					tint = sand.darkened(0.3).lerp(sea_tint(x, z, h), clampf((-h - 0.4) / 2.5, 0.0, 1.0))
			var green: float = 1.0 - smoothstep(green_reach - 0.6, green_reach + 0.6, ring_r + patch * 3.0)
			if home:
				green *= smoothstep(2.6, 4.2, ring_r + patch * 2.0)
			st.set_color(tint.lerp(grass.lightened(clampf(patch * 0.2 + 0.05, 0.0, 1.0)), green))
			st.add_vertex(Vector3(x, h, z))
	for i in radii.size() - 1:
		for j in columns:
			var a0: int = i * columns + j
			var b0: int = i * columns + (j + 1) % columns
			var c0: int = a0 + columns
			var d0: int = b0 + columns
			for index: int in [a0, d0, c0, a0, b0, d0]:
				st.add_index(index)
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.95
	mat.normal_enabled = true
	mat.normal_texture = _noise_map(0.05, 5.0)
	mat.normal_scale = 0.7
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.35, 0.35, 0.35)
	Kit.add_mat(self, mesh, mat, Vector3.ZERO)
	var ground: ConcavePolygonShape3D = mesh.create_trimesh_shape()
	ground.backface_collision = true
	_solid(ground, Vector3.ZERO)


func _build_docks() -> void:
	var wood: Color = Color(0.5, 0.34, 0.22)
	for i in 4:
		var a: float = i * PI * 0.5
		var out: Vector3 = Vector3(sin(a), 0, cos(a)).round()
		var side: Vector3 = Vector3(out.z, 0, -out.x)
		var length: float = DOCK_END - 12.0
		var shape: BoxShape3D = _crate(Vector3(DOCK_HALF * 2.0, 0.3, length))
		_solid(shape, out * (12.0 + length * 0.5) + Vector3(0, GROUND_Y - 0.1, 0), a)
		for p in 34:
			var d: float = 12.0 + (p + 0.5) * length / 34.0
			var plank: MeshInstance3D = Kit.add(self, Kit.box(Vector3(DOCK_HALF * 2.0 + _rng.randf_range(-0.1, 0.14), 0.1, length / 34.0 - 0.04)), wood.lightened(_rng.randf() * 0.16).darkened(_rng.randf() * 0.12), out * d + Vector3(0, GROUND_Y, 0))
			plank.rotation = Vector3(0, a + _rng.randf_range(-0.015, 0.015), _rng.randf_range(-0.01, 0.01))
		var before: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
		for n in 4:
			var d2: float = 14.0 + n * 3.6
			for s in 2:
				var sign_s: float = -1.0 if s == 0 else 1.0
				var foot: Vector3 = out * d2 + side * (DOCK_HALF + 0.05) * sign_s
				Kit.add(self, Kit.lathe([Vector2(0.15, -5.0), Vector2(0.13, 1.7), Vector2(0.15, 1.72), Vector2(0.02, 1.85)], 10), wood.darkened(0.35), foot)
				var cap: Vector3 = foot + Vector3(0, 1.6, 0)
				if n > 0:
					_rope(before[s], cap)
				before[s] = cap
		# Lantern at the end.
		var post: Vector3 = out * (DOCK_END - 0.2) - side * (DOCK_HALF - 0.1)
		Kit.add(self, Kit.tube(0.05, 0.08, 2.6), wood.darkened(0.4), post + Vector3(0, 1.8, 0))
		Kit.add(self, Kit.tube(0.02, 0.2, 0.16), Color(0.15, 0.15, 0.2), post + Vector3(0, 3.4, 0))
		Kit.no_shadow(Kit.add(self, Kit.ball(0.17), Color(1.0, 0.72, 0.35), post + Vector3(0, 3.2, 0), 5.0))
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.7, 0.38)
		lamp.light_energy = 2.2
		lamp.omni_range = 11.0
		add_child(lamp)
		lamp.position = post + Vector3(0, 3.1, 0)
		# Dockside clutter.
		var barrel: Vector3 = out * 13.4 + side * 0.95 + Vector3(0, GROUND_Y + 0.05, 0)
		Kit.add(self, Kit.lathe([Vector2(0.26, 0), Vector2(0.34, 0.4), Vector2(0.26, 0.8), Vector2(0.01, 0.8)], 16), Color(0.45, 0.28, 0.17), barrel)
		Kit.add(self, Kit.ring(0.3, 0.35), Color(0.25, 0.26, 0.3), barrel + Vector3(0, 0.55, 0))
		Kit.add(self, Kit.ring(0.3, 0.35), Color(0.25, 0.26, 0.3), barrel + Vector3(0, 0.25, 0))


## A drooping rope made of little links.
func _rope(from: Vector3, to: Vector3) -> void:
	var last: Vector3 = from
	for i in range(1, 9):
		var k: float = i / 8.0
		var p: Vector3 = from.lerp(to, k) - Vector3(0, sin(k * PI) * 0.35, 0)
		var seg: MeshInstance3D = Kit.add(self, Kit.tube(0.03, 0.03, last.distance_to(p) + 0.02), Color(0.78, 0.66, 0.46), (last + p) * 0.5)
		seg.quaternion = Quaternion(Vector3.UP, (p - last).normalized())
		last = p


func _build_landmarks() -> void:
	# Lighthouse.
	var lh: Vector3 = _polar(0.45, 10.7)
	var tower: Node3D = Node3D.new()
	add_child(tower)
	tower.position = lh
	for i in 6:
		var r0: float = 1.5 - i * 0.13
		Kit.add(tower, Kit.tube(r0 - 0.13, r0, 1.3), Color(0.96, 0.93, 0.88) if i % 2 == 0 else Color(0.83, 0.2, 0.18), Vector3(0, 0.55 + i * 1.3, 0))
	Kit.add(tower, Kit.tube(1.15, 1.0, 0.18), Color(0.2, 0.22, 0.28), Vector3(0, 7.8, 0))
	_lamp_glass = Kit.add(tower, Kit.tube(0.6, 0.6, 1.0), Color(1.0, 0.85, 0.5), Vector3(0, 8.4, 0), 3.0)
	Kit.no_shadow(_lamp_glass)
	Kit.add(tower, Kit.lathe([Vector2(1.0, 0), Vector2(0.7, 0.35), Vector2(0.12, 0.8), Vector2(0.05, 1.2)]), Color(0.83, 0.2, 0.18), Vector3(0, 8.9, 0))
	Kit.add(tower, Kit.box(Vector3(0.8, 1.5, 0.2)), Color(0.35, 0.22, 0.15), Vector3(-0.98, 0.7, -0.98)).rotation.y = PI * 0.25
	_solid(_drum(1.5, 8.0), lh + Vector3(0, 4, 0))
	_beam = Node3D.new()
	tower.add_child(_beam)
	_beam.position.y = 8.4
	var spot: SpotLight3D = SpotLight3D.new()
	spot.light_color = Color(1.0, 0.88, 0.6)
	spot.light_energy = 9.0
	spot.light_volumetric_fog_energy = 4.0
	spot.spot_range = 60.0
	spot.spot_angle = 11.0
	spot.rotation.x = -0.12
	_beam.add_child(spot)

	_build_stores()

	# Campfire.
	var cf: Vector3 = fire_pos()
	for i in 9:
		var a: float = TAU * i / 9.0
		var stone: MeshInstance3D = Kit.add(self, Kit.ball(0.2), Color(0.45, 0.44, 0.47), cf + Vector3(sin(a) * 0.7, 0.06, cos(a) * 0.7))
		stone.scale = Vector3(1.2, 0.8, 1.0)
	for i in 5:
		var log_mi: MeshInstance3D = Kit.add(self, Kit.tube(0.07, 0.09, 0.9), Color(0.25, 0.15, 0.1), cf + Vector3(0, 0.25, 0))
		log_mi.rotation = Vector3(0.9, TAU * i / 5.0, 0)
	for i in 2:
		var seat: Vector3 = cf + Vector3(1.9 if i == 0 else -0.3, 0.2, 0.2 if i == 0 else 1.9)
		var bench: MeshInstance3D = Kit.add(self, Kit.tube(0.24, 0.26, 1.7), Color(0.42, 0.28, 0.18), seat)
		bench.rotation = Vector3(PI * 0.5, 0.0 if i == 0 else PI * 0.5, 0)
	var flames: GPUParticles3D = Kit.particles(36, 0.8, Color(1.0, 0.45, 0.12, 0.8), 0.5, Vector3(0.18, 0.02, 0.18), Vector2(0.9, 1.7), Vector3(0, 1.2, 0), 2.6)
	add_child(flames)
	flames.position = cf + Vector3(0, 0.2, 0)
	_flames = flames
	var sparks: GPUParticles3D = Kit.particles(16, 2.2, Color(1.0, 0.6, 0.2, 1.0), 0.05, Vector3(0.2, 0.05, 0.2), Vector2(1.0, 2.4), Vector3(0.2, 0.3, 0), 6.0)
	add_child(sparks)
	sparks.position = cf + Vector3(0, 0.4, 0)
	_sparks = sparks
	_fire = OmniLight3D.new()
	_fire.light_color = Color(1.0, 0.5, 0.2)
	_fire.omni_range = 9.0
	_fire.shadow_enabled = true
	_fire.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	add_child(_fire)
	_fire.position = cf + Vector3(0, 0.9, 0)


func _build_plants() -> void:
	for c: Color in _map.leaves:
		var lm: ShaderMaterial = ShaderMaterial.new()
		lm.shader = preload("res://shaders/leaf.gdshader")
		lm.set_shader_parameter("color", c)
		_leaf_mats.append(lm)
	# Pines and round trees near the shore, clear of docks and landmarks.
	var spots: Array = [0.18, 0.68, 2.32, 5.46]
	for i in spots.size():
		var at: Vector3 = _polar(spots[i], _rng.randf_range(11.0, 11.5))
		if deep and _in_store(at):
			continue
		var tall: float = _rng.randf_range(0.85, 1.35)
		_tree(at, tall, i)
	# Rocks along the waterline.
	for i in 34:
		var at2: Vector3 = _polar(_rng.randf() * TAU, _rng.randf_range(13.0, 18.0))
		if on_dock(at2):
			continue
		var rock: MeshInstance3D = Kit.add_mat(self, Kit.ball(0.5), Kit.material(Color(_map.rock).lightened(_rng.randf() * 0.15), 0.0, 0.95), at2)
		rock.scale = Vector3(_rng.randf_range(0.5, 1.5), _rng.randf_range(0.4, 0.9), _rng.randf_range(0.5, 1.3))
		rock.rotation.y = _rng.randf() * TAU
	# Reeds and lily pads.
	for i in 90:
		var at3: Vector3 = _polar(_rng.randf() * TAU, _rng.randf_range(15.0, 17.0))
		if on_dock(at3):
			continue
		var tall2: float = _rng.randf_range(1.2, 2.0)
		var reed: MeshInstance3D = Kit.add(self, Kit.tube(0.012, 0.03, tall2), Color(0.45, 0.58, 0.28), at3 + Vector3(0, tall2 * 0.5, 0))
		reed.rotation.z = _rng.randf_range(-0.12, 0.12)
		if i % 3 == 0:
			Kit.add(reed, Kit.tube(0.05, 0.05, 0.24), Color(0.36, 0.21, 0.12), Vector3(0, tall2 * 0.42, 0))
	for i in 26:
		var a4: float = _rng.randf() * TAU
		var r4: float = _rng.randf_range(16.5, 20.0)
		var pad: Vector3 = Vector3(sin(a4) * r4, 0.1, cos(a4) * r4)
		if on_dock(pad):
			continue
		var size: float = _rng.randf_range(0.25, 0.5)
		Kit.add(self, Kit.tube(size, size, 0.03), Color(0.25, 0.52, 0.3), pad)
		if i % 4 == 0:
			Kit.add(self, Kit.lathe([Vector2(0.03, 0), Vector2(0.17, 0.12), Vector2(0.1, 0.2)], 12, 0.4), Color(1.0, 0.65, 0.78), pad + Vector3(0, 0.02, 0))
	_build_grass()
	for i in 60:
		var at5: Vector3 = _polar(_rng.randf() * TAU, _rng.randf_range(4.5, 11.0))
		if _in_store(at5):
			continue
		var tint: Color = [Color(1, 0.55, 0.65), Color(1, 0.88, 0.45), Color(0.75, 0.7, 1), Color(1, 1, 1)][i % 4]
		Kit.add(self, Kit.tube(0.01, 0.012, 0.3), Color(0.3, 0.5, 0.2), at5 + Vector3(0, 0.15, 0))
		Kit.add(self, Kit.lathe([Vector2(0.01, 0), Vector2(0.09, 0.05), Vector2(0.02, 0.06)], 10, 0.35), tint, at5 + Vector3(0, 0.29, 0))


func _tree(at: Vector3, tall: float, pick: int) -> void:
	_solid(_drum(0.28, 4.0), at + Vector3(0, 2, 0))
	var sort: String = tree_sort if tree_sort != "" else "palm" if map_index == 2 else ("round" if pick % 3 == 2 and map_index != 1 else "pine")
	var tree: MeshInstance3D = Kit.add_mat(into, tree_mesh(sort), null, at)
	tree.scale = Vector3.ONE * tall
	tree.rotation.y = _rng.randf() * TAU


## One welded model for each kind of tree, made the first time it's needed.
func tree_mesh(sort: String) -> ArrayMesh:
	if not _tree_kinds.has(sort):
		var made: Node3D = Node3D.new()
		match sort:
			"palm":
				_grow_palm(made)
			"round":
				_grow_round(made, _leaf_mats[1], _leaf_mats[2])
			"autumn":
				_grow_round(made, _leaf(Color(0.9, 0.42, 0.16)), _leaf(Color(0.98, 0.66, 0.22)))
			"frost":
				_grow_pine(made, _leaf(Color(0.5, 0.66, 0.68)), _leaf(Color(0.9, 0.95, 1.0)))
			"mushroom":
				_grow_mushroom(made)
			"dead":
				_grow_dead(made)
			_:
				_grow_pine(made, _leaf_mats[0], _leaf_mats[1])
		_tree_kinds[sort] = Kit.bake(made)
		_tree_kinds[sort].set_meta("shared", true)
		made.free()
	return _tree_kinds[sort]


func _leaf(color: Color) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = preload("res://shaders/leaf.gdshader")
	mat.set_shader_parameter("color", color)
	_leaf_mats.append(mat)
	return mat


func _grow_pine(made: Node3D, low: Material, high: Material) -> void:
	Kit.add(made, Kit.lathe([Vector2(0.3, -0.5), Vector2(0.19, 0.5), Vector2(0.05, 4.4)], 12), Color(0.36, 0.25, 0.19), Vector3.ZERO)
	for k in 6:
		var w: float = 1.72 - k * 0.26
		var tier: MeshInstance3D = Kit.add_mat(made, Kit.lathe([Vector2(w * 0.3, 0.2), Vector2(w, 0.0), Vector2(w * 0.86, 0.14), Vector2(w * 0.45, 0.6), Vector2(0.02, 1.2)], 20, 0.13), low if k % 2 == 0 else high, Vector3(0, 0.95 + k * 0.62, 0))
		tier.rotation.y = k * 0.9


func _grow_round(made: Node3D, low: Material, high: Material) -> void:
	Kit.add(made, Kit.lathe([Vector2(0.32, -0.5), Vector2(0.18, 0.5), Vector2(0.13, 2.7)], 12), Color(0.42, 0.3, 0.22), Vector3.ZERO)
	Kit.add_mat(made, _bough(1.2), low, Vector3(0, 3.05, 0))
	for k in 6:
		var a: float = k * 2.4
		Kit.add_mat(made, _bough(0.72 + 0.1 * float(k % 3)), high if k % 2 == 0 else low, Vector3(cos(a) * 0.85, 2.65 + (k % 3) * 0.5, sin(a) * 0.85))
	Kit.add_mat(made, _bough(0.75), high, Vector3(0.1, 3.95, 0.05))


func _bough(r: float) -> SphereMesh:
	var mesh: SphereMesh = Kit.ball(r)
	mesh.radial_segments = 20
	mesh.rings = 10
	return mesh


func _grow_palm(made: Node3D) -> void:
	# A single bent trunk rather than a stack of tubes.
	var spine: Array[Vector3] = []
	for k in 10:
		var up: float = k / 9.0
		spine.append(Vector3(up * up * 1.35, up * 5.0 - 0.4, 0))
	Kit.add(made, Kit.hose(spine, 0.2, 0.1, 10, 0.12), Color(0.58, 0.44, 0.3), Vector3.ZERO)
	var top: Vector3 = spine[9]
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = preload("res://shaders/frond.gdshader")
	mat.set_shader_parameter("color", _map.leaves[1])
	for k in 11:
		var leaf: MeshInstance3D = Kit.add_mat(made, Kit.frond(2.5 + 0.25 * float(k % 3), 0.62), mat, top)
		leaf.rotation = Vector3(-0.12 + 0.2 * float(k % 2), TAU * k / 11.0, 0)
	for k in 3:
		Kit.add(made, Kit.ball(0.15), Color(0.42, 0.27, 0.16), top + Vector3(sin(k * 2.1) * 0.2, -0.17, cos(k * 2.1) * 0.2))


func _grow_mushroom(made: Node3D) -> void:
	for k in 3:
		var at: Vector3 = Vector3([0.0, 0.85, -0.7][k], 0, [0.0, 0.4, 0.55][k])
		var tall: float = [3.4, 1.7, 1.15][k]
		var wide: float = [1.55, 0.8, 0.6][k]
		var cap: Color = [Color(0.42, 0.3, 0.66), Color(0.25, 0.55, 0.62), Color(0.62, 0.32, 0.6)][k]
		Kit.add(made, Kit.lathe([Vector2(wide * 0.2, -0.4), Vector2(wide * 0.13, tall * 0.5), Vector2(wide * 0.17, tall)], 14), Color(0.86, 0.84, 0.8), at)
		Kit.add(made, Kit.lathe([Vector2(wide * 0.15, 0.02), Vector2(wide * 0.92, -0.1), Vector2(wide, 0.02), Vector2(wide * 0.86, wide * 0.36), Vector2(wide * 0.45, wide * 0.6), Vector2(0.01, wide * 0.66)], 22), cap, at + Vector3(0, tall, 0))
		Kit.add(made, Kit.ring(wide * 0.5, wide * 0.86), Color(0.45, 1.0, 0.85), at + Vector3(0, tall - 0.1, 0), 1.5).scale.y = 0.18
		for i in 6:
			var a: float = i * 1.9 + k
			Kit.add(made, Kit.ball(wide * 0.09), Color(0.75, 1.0, 0.95), at + Vector3(sin(a) * wide * 0.62, tall + wide * 0.47, cos(a) * wide * 0.62), 0.9)


func _grow_dead(made: Node3D) -> void:
	var char_wood: Color = Color(0.2, 0.17, 0.17)
	Kit.add(made, Kit.hose([Vector3(0, -0.4, 0), Vector3(0.1, 0.9, 0), Vector3(-0.1, 2.0, 0.1), Vector3(0.15, 3.1, 0)], 0.2, 0.05, 8), char_wood, Vector3.ZERO)
	for k in 4:
		var a: float = k * 1.9
		var from: Vector3 = Vector3(0, 1.2 + k * 0.42, 0)
		Kit.add(made, Kit.hose([from, from + Vector3(cos(a) * 0.5, 0.25, sin(a) * 0.5), from + Vector3(cos(a) * 0.95, 0.75, sin(a) * 0.95)], 0.07, 0.02, 6), char_wood, Vector3.ZERO)


## A boulder with flat sides, used wherever a rock is wanted.
func rock_mesh() -> ArrayMesh:
	if _rock == null:
		_rock = Kit.crag(1.0, -0.5, 0.75, 4, Color.WHITE).mesh
		_rock.set_meta("shared", true)
	return _rock


func _build_grass() -> void:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Three blades to a tuft. UV.y is 1 at the root and 0 at the tip.
	for b in 3:
		var a: float = b * 2.1
		var side: Vector3 = Vector3(cos(a), 0, sin(a)) * 0.03
		var base: Vector3 = Vector3(sin(a * 1.7), 0, cos(a * 2.3)) * 0.07
		var lean: Vector3 = Vector3(sin(a), 0, cos(a)) * 0.08
		var mid: Vector3 = base + lean * 0.35 + Vector3(0, 0.2, 0)
		var tip: Vector3 = base + lean + Vector3(0, 0.38, 0)
		var corners: Array = [[base - side, 1.0], [base + side, 1.0], [mid + side * 0.7, 0.45], [base - side, 1.0], [mid + side * 0.7, 0.45], [mid - side * 0.7, 0.45], [mid - side * 0.7, 0.45], [mid + side * 0.7, 0.45], [tip, 0.0]]
		for c: Array in corners:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0.5, c[1]))
			st.add_vertex(c[0])
	_grass_mat = ShaderMaterial.new()
	_grass_mat.shader = preload("res://shaders/grass.gdshader")
	_grass_mat.set_shader_parameter("root", _map.root)
	_grass_mat.set_shader_parameter("tip", _map.tip)
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	tuft = st.commit()
	mm.mesh = tuft
	mm.instance_count = 9000
	var hidden: Transform3D = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3(0, -8, 0))
	for i in mm.instance_count:
		var angle: float = _rng.randf() * TAU
		var r: float = sqrt(_rng.randf_range(9.0, 146.0))
		var at: Vector3 = _polar(angle, r)
		var patch: float = _noise.get_noise_2d(at.x * 2.5, at.z * 2.5)
		if r + patch * 3.0 > 11.8 or r + patch * 2.0 < 3.2 or (on_dock(at) and r > 11.2) or at.distance_to(fire_pos()) < 1.4 or _in_store(at):
			mm.set_instance_transform(i, hidden)
			continue
		var s: float = _rng.randf_range(0.6, 1.25)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s, s)), at - Vector3(0, 0.03, 0)))
	_grass = MultiMeshInstance3D.new()
	_grass.multimesh = mm
	_grass.material_override = _grass_mat
	Kit.no_shadow(_grass)
	add_child(_grass)


func _build_clouds() -> void:
	_clouds = Node3D.new()
	add_child(_clouds)
	_cloud_mat = ShaderMaterial.new()
	_cloud_mat.shader = preload("res://shaders/cloud.gdshader")
	var mesh: SphereMesh = Kit.ball(1.0)
	mesh.radial_segments = 22
	mesh.rings = 11
	mesh.material = _cloud_mat
	var puffs: MultiMesh = MultiMesh.new()
	puffs.transform_format = MultiMesh.TRANSFORM_3D
	puffs.mesh = mesh
	puffs.instance_count = 75
	var sky: MultiMeshInstance3D = MultiMeshInstance3D.new()
	sky.multimesh = puffs
	Kit.no_shadow(sky)
	_clouds.add_child(sky)
	for i in 15:
		var a: float = _rng.randf() * TAU
		var r: float = sqrt(_rng.randf()) * 75.0 + 8.0
		var mid: Vector3 = Vector3(sin(a) * r, _rng.randf_range(30.0, 36.0), cos(a) * r)
		for k in 5:
			var at: Vector3 = mid + Vector3(_rng.randf_range(-7, 7), _rng.randf_range(-0.8, 1.4), _rng.randf_range(-4, 4))
			var size: Vector3 = Vector3(_rng.randf_range(3.5, 7), _rng.randf_range(1.5, 3), _rng.randf_range(3, 6))
			puffs.set_instance_transform(i * 5 + k, Transform3D(Basis.IDENTITY.scaled(size), at))
	# Hills all round, so the horizon has a shape.
	for i in 0 if deep else 30:
		var a2: float = i * TAU / 30.0 + _rng.randf() * 0.15
		var far: float = _rng.randf_range(130.0, 165.0)
		var wide: float = _rng.randf_range(16, 30)
		var tall: float = _rng.randf_range(12, 34)
		var hill: MeshInstance3D = Kit.add(self, Kit.lathe([Vector2(1.0, 0), Vector2(0.7, 0.35), Vector2(0.35, 0.75), Vector2(0.02, 1.0)], 9, 0.12), Color(0.2, 0.33, 0.38).lightened(_rng.randf() * 0.12), Vector3(sin(a2) * far, -3.0, cos(a2) * far))
		hill.scale = Vector3(wide, tall, wide)
		hill.rotation.y = _rng.randf() * TAU
		Kit.no_shadow(hill)


func _build_life() -> void:
	_rain = Kit.particles(2200, 0.9, Color(0.75, 0.85, 1.0, 0.4), 0.1, Vector3(20, 1, 20), Vector2(0.0, 0.0), Vector3(-3, -40, 0), 0.0)
	var pm: ParticleProcessMaterial = _rain.process_material
	pm.color_ramp = null
	var drop: BoxMesh = Kit.box(Vector3(0.014, 0.65, 0.014))
	drop.material = Kit.material(Color(0.8, 0.9, 1.0, 0.38), 0.3)
	_rain.draw_pass_1 = drop
	_rain.emitting = false
	add_child(_rain)
	_flies = Kit.particles(70, 5.0, Color(1.0, 0.9, 0.45, 0.9), 0.07, Vector3(14, 1.2, 14), Vector2(0.1, 0.35), Vector3(0, 0.02, 0), 4.0)
	add_child(_flies)
	_flies.position.y = 1.6
	_snow = Kit.particles(900, 6.0, Color(1.0, 1.0, 1.0, 0.85), 0.09, Vector3(18, 2, 18), Vector2(0.0, 0.3), Vector3(0.25, -0.75, 0.1), 1.0)
	_snow.emitting = map_index == 1
	add_child(_snow)
	for i in 5:
		_birds.append(_make_bird())
	_build_crabs()
	if deep:
		_build_pod()
	_build_shark()
	for i in 14:
		var f: Node3D = Kit.make_fish(1 + i % 8)
		add_child(f)
		_swimmers.append({"node": f, "a": _rng.randf() * TAU, "r": _rng.randf_range(18.5, 32.0), "speed": _rng.randf_range(0.04, 0.1) * (1.0 if i % 2 == 0 else -1.0), "depth": _rng.randf_range(-1.6, -0.7)})
	_hotspot = Node3D.new()
	add_child(_hotspot)
	for i in 3:
		var loop: MeshInstance3D = Kit.add(_hotspot, Kit.ring(0.94 + i * 1.1, 1.0 + i * 1.1), Color(0.5, 1.0, 0.85, 0.6), Vector3.ZERO, 1.6)
		Kit.no_shadow(loop)
	var bubbles: GPUParticles3D = Kit.particles(40, 1.6, Color(0.7, 1.0, 0.92, 0.9), 0.16, Vector3(2.4, 0.02, 2.4), Vector2(0.4, 1.3), Vector3(0, -0.3, 0), 1.8)
	_hotspot.add_child(bubbles)
	_hotspot.visible = false


func _make_bird() -> Node3D:
	var bird: Node3D = Node3D.new()
	add_child(bird)
	for side: float in [-1.0, 1.0]:
		var wing: Node3D = Node3D.new()
		bird.add_child(wing)
		Kit.fin(wing, [Vector3(0, 0, -0.15), Vector3(0.9 * side, 0.05, 0.05), Vector3(0, 0, 0.2)], Color(0.96, 0.96, 0.98))
	var trunk: MeshInstance3D = Kit.add(bird, Kit.ball(0.12), Color(1, 1, 1), Vector3.ZERO)
	trunk.scale = Vector3(0.8, 0.8, 2.4)
	var beak: MeshInstance3D = Kit.add(bird, Kit.tube(0.0, 0.04, 0.16), Color(1.0, 0.65, 0.2), Vector3(0, 0, -0.34))
	beak.rotation.x = -PI * 0.5
	return bird


func _build_shark() -> void:
	shark = Node3D.new()
	add_child(shark)
	var slate: Color = Color(0.25, 0.32, 0.4)
	var skin: StandardMaterial3D = Kit.material(Color.WHITE, 0.0, 0.4)
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	var radii: Array = [0.02, 0.24, 0.4, 0.5, 0.52, 0.46, 0.34, 0.2, 0.1, 0.06]
	Kit.add_mat(shark, Kit.fish_body(radii, 4.2, 0.9, slate, slate, 1.0, 0.0), skin, Vector3(0, -0.55, 0))
	Kit.fin(shark, [Vector3(0, -0.15, -0.5), Vector3(0, 0.85, 0.35), Vector3(0, 0.55, 0.45), Vector3(0, -0.15, 0.6)], slate.darkened(0.15))
	Kit.fin(shark, [Vector3(0, -0.55, 1.95), Vector3(0, 0.35, 2.7), Vector3(0, -0.45, 2.4), Vector3(0, -1.1, 2.6)], slate.darkened(0.15))
	for side: float in [-1.0, 1.0]:
		Kit.fin(shark, [Vector3(0.35 * side, -0.7, -0.5), Vector3(1.3 * side, -0.95, 0.3), Vector3(0.35 * side, -0.75, 0.2)], slate)
	shark.visible = false


# ------------------------------------------------------------------ the outlying places

func _build_isles() -> void:
	for isle in isles:
		var mid: Vector3 = isle.pos
		var label: Label3D = Label3D.new()
		label.text = isle.name
		label.font_size = 96
		label.outline_size = 24
		label.pixel_size = 0.02
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = Color(1.0, 0.92, 0.75)
		add_child(label)
		label.position = mid + Vector3(0, 11.0, 0)
		if int(isle.kind) != 3:
			var radii: Array[float] = []
			for i in 34:
				radii.append(0.05 + i * 0.85)
			_build_ground(mid, radii, 72, 5.2, false)
		match int(isle.kind):
			1:
				_build_wreck(mid)
			2:
				_build_grove(mid)
			3:
				_build_deep(mid)
			4:
				_build_spring(mid)
			5:
				_build_shrine(mid)
			6:
				_build_treasure(mid)


func _on_isle(mid: Vector3, angle: float, r: float) -> Vector3:
	var x: float = mid.x + sin(angle) * r
	var z: float = mid.z + cos(angle) * r
	return Vector3(x, height(x, z), z)


func _build_wreck(mid: Vector3) -> void:
	var ship: Node3D = Node3D.new()
	into.add_child(ship)
	ship.position = mid + Vector3(0, 1.1, 0)
	ship.rotation = Vector3(0.14, 0.6, 0.38)
	var wood: Color = Color(0.4, 0.29, 0.21) if map_index != 1 else Color(0.5, 0.52, 0.56)
	ship.add_child(Kit.hull(1.9, 9.4, 1.4, 0.9, wood))
	Kit.add(ship, Kit.rail(1.9, 9.4, 1.4, 0.9, 0.09), wood.lightened(0.25), Vector3.ZERO)
	ship.add_child(Kit.deck(1.9, 9.4, 1.4, 0.9, 0.35, wood.lightened(0.12), 0.08, 1.0, 5))
	Kit.add(ship, Kit.tube(0.1, 0.17, 6.5), wood.darkened(0.2), Vector3(0, 3.2, -0.6))
	Kit.add(ship, Kit.tube(0.06, 0.06, 3.4), wood.darkened(0.2), Vector3(0, 5.0, -0.6)).rotation.z = PI * 0.5
	Kit.fin(ship, [Vector3(-1.6, 5.0, -0.55), Vector3(1.6, 5.0, -0.55), Vector3(1.2, 3.3, -0.3), Vector3(0.4, 2.5, -0.45), Vector3(-0.3, 3.4, -0.35), Vector3(-1.3, 2.2, -0.3)], Color(0.85, 0.8, 0.68))
	_solid(_crate(Vector3(2.6, 3.0, 6.6)), mid + Vector3(0, 1.2, 0), 0.6)
	for i in 5:
		var rib: MeshInstance3D = Kit.add(into, Kit.tube(0.05, 0.12, 1.9), wood.darkened(0.15), _on_isle(mid, 3.9 + i * 0.14, 6.6) + Vector3(0, 0.7, 0))
		rib.rotation = Vector3(0.3, 0, 0.25)


func _build_grove(mid: Vector3) -> void:
	for i in 6:
		_tree(_on_isle(mid, TAU * i / 6.0 + 0.3, 5.6), _rng.randf_range(0.7, 1.05), i)
	_build_brazier(mid)


func _build_brazier(mid: Vector3) -> void:
	var base: Vector3 = _on_isle(mid, 0.0, 0.1)
	Kit.add(into, Kit.lathe([Vector2(0.5, 0), Vector2(0.28, 0.3), Vector2(0.3, 0.75), Vector2(0.62, 1.0), Vector2(0.5, 1.02)], 14), Color(0.4, 0.4, 0.45), base)
	_solid(_drum(0.45, 1.0), base + Vector3(0, 0.5, 0))
	var flames: GPUParticles3D = Kit.particles(26, 0.8, Color(1.0, 0.5, 0.15, 0.8), 0.45, Vector3(0.22, 0.02, 0.22), Vector2(0.8, 1.5), Vector3(0, 1.1, 0), 2.6)
	into.add_child(flames)
	flames.position = base + Vector3(0, 1.05, 0)
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.55, 0.25)
	lamp.light_energy = 2.4
	lamp.omni_range = 10.0
	into.add_child(lamp)
	lamp.position = base + Vector3(0, 1.8, 0)


func _build_deep(mid: Vector3) -> void:
	for i in 9:
		var a: float = TAU * i / 9.0
		var buoy: Vector3 = mid + Vector3(sin(a) * 17.0, 0, cos(a) * 17.0)
		Kit.add(self, Kit.lathe([Vector2(0.05, -0.5), Vector2(0.45, -0.2), Vector2(0.45, 0.25), Vector2(0.12, 0.55), Vector2(0.1, 1.3)], 16), Color(0.9, 0.3, 0.22) if i % 2 == 0 else Color(0.95, 0.93, 0.88), buoy)
		Kit.no_shadow(Kit.add(self, Kit.ball(0.14), Color(0.4, 1.0, 0.85), buoy + Vector3(0, 1.4, 0), 5.0))
	var glow: OmniLight3D = OmniLight3D.new()
	glow.light_color = Color(0.25, 0.9, 0.85)
	glow.light_energy = 3.0
	glow.omni_range = 18.0
	add_child(glow)
	glow.position = mid + Vector3(0, 3.0, 0)
	var motes: GPUParticles3D = Kit.particles(60, 4.0, Color(0.4, 1.0, 0.85, 0.8), 0.12, Vector3(13, 0.1, 13), Vector2(0.2, 0.6), Vector3(0, 0.05, 0), 2.6)
	add_child(motes)
	motes.position = mid + Vector3(0, 0.2, 0)


## Rocks, icebergs or coral heads out on the lake.
func _build_rocks() -> void:
	var color: Color = _map.rock
	if deep:
		_build_stacks(color)
		return
	for i in 26:
		var a: float = _rng.randf() * TAU
		var r: float = _rng.randf_range(42.0, 112.0)
		var at: Vector3 = Vector3(sin(a) * r, 0, cos(a) * r)
		if area_at(at) != 0:
			continue
		var size: float = _rng.randf_range(1.2, 2.8)
		rocks.append(Vector3(at.x, size + 0.3, at.z))
		if map_index == 1:
			var berg: MeshInstance3D = Kit.add(self, Kit.lathe([Vector2(1.0, -1.2), Vector2(1.05, 0.1), Vector2(0.75, 0.6), Vector2(0.5, 1.5), Vector2(0.03, 1.9)], 7, 0.18), color.lightened(0.35), at, 0.12)
			berg.scale = Vector3(size, size * _rng.randf_range(0.7, 1.3), size)
			berg.rotation.y = a * 5.0
		else:
			for k in 3:
				var lump: MeshInstance3D = Kit.add_mat(self, Kit.ball(1.0), Kit.material(color.lightened(k * 0.08), 0.0, 0.95), at + Vector3(sin(k * 2.1 + a) * size * 0.4, 0, cos(k * 2.1 + a) * size * 0.4))
				lump.scale = Vector3(size * 0.7, size * _rng.randf_range(0.45, 1.0), size * 0.65)
		_solid(_drum(size * 0.9, 4.0), at)


## Out here a rock is the top of something very tall.
func _build_stacks(color: Color) -> void:
	for i in 30:
		var a: float = _rng.randf() * TAU
		var r: float = _rng.randf_range(46.0, 172.0)
		var at: Vector3 = Vector3(sin(a) * r, 0, cos(a) * r)
		if area_at(at) != 0:
			continue
		var size: float = _rng.randf_range(1.4, 3.0)
		var foot: float = height(at.x, at.z) - 1.0
		var top: float = size * _rng.randf_range(0.6, 1.5)
		rocks.append(Vector3(at.x, size + 0.4, at.z))
		var stack: MeshInstance3D = Kit.crag(size, foot, top, i + 1, color.lightened(_rng.randf() * 0.1))
		add_child(stack)
		stack.position = at
		_solid(_drum(size * 1.2, top - foot), at + Vector3(0, (top + foot) * 0.5, 0))


## Crates at the wreck and berry bushes in the grove: id -> [kind, position].
func set_loot(pieces: Dictionary) -> void:
	for lid: int in _loot.keys():
		if not pieces.has(lid):
			_whisk(_loot[lid])
			_loot.erase(lid)
	for lid: int in pieces:
		if _loot.has(lid):
			continue
		var row: Array = pieces[lid]
		var node: Node3D = Node3D.new()
		add_child(node)
		node.position = row[1]
		node.rotation.y = lid * 1.3
		match int(row[0]):
			0:
				Kit.add(node, Kit.box(Vector3(0.8, 0.6, 0.6)), Color(0.55, 0.38, 0.23), Vector3(0, 0.3, 0))
				for x: float in [-0.3, 0.3]:
					Kit.add(node, Kit.box(Vector3(0.09, 0.64, 0.64)), Color(0.85, 0.68, 0.35), Vector3(x, 0.3, 0), 0.3)
			1:
				var bush: MeshInstance3D = Kit.add_mat(node, Kit.ball(0.55), _leaf_mats[0], Vector3(0, 0.4, 0))
				bush.scale = Vector3(1.1, 0.85, 1.1)
				for i in 11:
					var a: float = i * 2.4
					Kit.add(node, Kit.ball(0.07), Color(0.9, 0.15, 0.35), Vector3(cos(a) * 0.56, 0.35 + 0.05 * i, sin(a) * 0.56), 0.7)
			3:
				var star: Node3D = Node3D.new()
				node.add_child(star)
				for k in 5:
					var arm: MeshInstance3D = Kit.add(star, Kit.tube(0.0, 0.13, 0.42), Color(1.0, 0.95, 0.55), Vector3(sin(TAU * k / 5.0) * 0.2, cos(TAU * k / 5.0) * 0.2, 0), 3.0)
					arm.rotation.z = -TAU * k / 5.0
				Kit.add(star, Kit.ball(0.17), Color(1.0, 0.95, 0.55), Vector3.ZERO, 3.0)
				star.position = Vector3(5.0, 26.0, 3.0)
				var fall: Tween = node.create_tween()
				fall.tween_property(star, "position", Vector3(0, 0.55, 0), 0.9 + 0.12 * float(lid % 6)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
				var spin: Tween = node.create_tween().set_loops()
				spin.tween_property(star, "rotation:y", TAU, 2.0).from(0.0)
			4:
				var drop: Node3D = Kit.make_fish(int(row[2]))
				node.add_child(drop)
				drop.position = Vector3(0, 24.0, 0)
				drop.rotation.z = PI * 0.5
				var land: Tween = node.create_tween()
				land.tween_property(drop, "position:y", 0.2, 0.8 + 0.1 * float(lid % 7)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
				var flop: Tween = node.create_tween().set_loops()
				flop.tween_property(drop, "rotation:x", 0.35, 0.16)
				flop.tween_property(drop, "rotation:x", -0.35, 0.16)
				flop.tween_interval(0.25)
			8:
				# Somebody's aim was off.
				var lost: Node3D = Kit.hand_model(int(row[2]))
				node.add_child(lost)
				lost.position.y = 0.2
				lost.rotation.z = PI * 0.5
				var wriggle: Tween = node.create_tween().set_loops()
				wriggle.tween_property(lost, "position:y", 0.45, 0.12)
				wriggle.parallel().tween_property(lost, "rotation:x", 0.4, 0.12)
				wriggle.tween_property(lost, "position:y", 0.2, 0.14)
				wriggle.parallel().tween_property(lost, "rotation:x", -0.3, 0.14)
				wriggle.tween_interval(0.5)
			5:
				# An oyster, open just enough.
				for lip: float in [-1.0, 1.0]:
					var shell: MeshInstance3D = Kit.add(node, Kit.lathe([Vector2(0.02, 0), Vector2(0.34, 0.08), Vector2(0.42, 0.2)], 14, 0.12), Color(0.55, 0.5, 0.58), Vector3(0, 0.16 + 0.12 * lip, 0.1))
					shell.rotation.x = -0.15 if lip < 0.0 else PI - 0.5
				Kit.no_shadow(Kit.add(node, Kit.ball(0.13), Color(1.0, 0.96, 0.98), Vector3(0, 0.24, -0.08), 1.4))
			6:
				Kit.add(node, Kit.box(Vector3(1.1, 0.6, 0.7)), Color(0.42, 0.27, 0.17), Vector3(0, 0.3, 0))
				Kit.add(node, Kit.tube(0.35, 0.35, 1.1), Color(0.48, 0.31, 0.19), Vector3(0, 0.6, 0)).rotation.z = PI * 0.5
				for x: float in [-0.42, 0.0, 0.42]:
					Kit.add(node, Kit.tube(0.37, 0.37, 0.1), Color(1.0, 0.8, 0.3), Vector3(x, 0.6, 0), 0.5).rotation.z = PI * 0.5
			7:
				_build_relic(node, int(row[2]))
			_:
				# X marks the spot.
				for turn: float in [-0.78, 0.78]:
					var bar: MeshInstance3D = Kit.add(node, Kit.box(Vector3(1.1, 0.05, 0.2)), Color(0.85, 0.16, 0.14), Vector3(0, 0.08, 0), 0.4)
					bar.rotation.y = turn
		var halo: MeshInstance3D = Kit.add(node, Kit.ring(0.75, 0.82), Color(1.0, 0.85, 0.4), Vector3(0, 0.08, 0), 1.6)
		Kit.no_shadow(halo)
		Kit.tidy(node, {}, true)
		_loot[lid] = node


## The three things people lost down there.
func _build_relic(node: Node3D, which: int) -> void:
	var gold: Color = Color(1.0, 0.8, 0.35)
	match which:
		0:
			Kit.add(node, Kit.tube(0.3, 0.3, 0.12), gold, Vector3(0, 0.5, 0), 0.5)
			Kit.add(node, Kit.tube(0.25, 0.25, 0.14), Color(0.95, 0.95, 0.9), Vector3(0, 0.5, 0), 0.3)
			Kit.add(node, Kit.box(Vector3(0.05, 0.16, 0.4)), Color(0.9, 0.2, 0.2), Vector3(0, 0.5, 0), 0.8).rotation.y = 0.6
		1:
			Kit.add(node, Kit.lathe([Vector2(0.45, 0.0), Vector2(0.34, 0.2), Vector2(0.27, 0.55), Vector2(0.12, 0.75), Vector2(0.02, 0.78)], 20), gold, Vector3(0, 0.3, 0), 0.4)
			Kit.add(node, Kit.ball(0.1), gold.darkened(0.4), Vector3(0, 0.28, 0))
		_:
			var stone: MeshInstance3D = Kit.add(node, Kit.ball(0.32), Color(0.5, 0.62, 0.6), Vector3(0, 0.6, 0), 0.25)
			stone.scale = Vector3(0.7, 0.8, 1.4)
			Kit.fin(node, [Vector3(0, 0.6, 0.35), Vector3(0, 0.95, 0.75), Vector3(0, 0.25, 0.75)], Color(0.45, 0.56, 0.55))
			Kit.add(node, Kit.box(Vector3(0.6, 0.24, 0.6)), Color(0.42, 0.44, 0.46), Vector3(0, 0.12, 0))
			for side: float in [-1.0, 1.0]:
				Kit.add(node, Kit.ball(0.06), gold, Vector3(0.18 * side, 0.68, -0.25), 1.5)
	var shine: OmniLight3D = OmniLight3D.new()
	shine.light_color = gold
	shine.light_energy = 2.5
	shine.omni_range = 9.0
	node.add_child(shine)
	shine.position.y = 1.4


## Crab pots: id -> [position, crabs inside].
func set_pots(data: Dictionary) -> void:
	for pid: int in _pots.keys():
		if not data.has(pid):
			_pots[pid].queue_free()
			_pots.erase(pid)
	for pid: int in data:
		var row: Array = data[pid]
		if not _pots.has(pid):
			var node: Node3D = Node3D.new()
			add_child(node)
			node.position = row[0]
			var cage: MeshInstance3D = Kit.add(node, Kit.box(Vector3(0.9, 0.5, 0.9)), Color(0.5, 0.36, 0.24, 0.8), Vector3(0, -0.9, 0))
			Kit.no_shadow(cage)
			Kit.add(node, Kit.lathe([Vector2(0.03, -0.3), Vector2(0.24, -0.1), Vector2(0.24, 0.12), Vector2(0.05, 0.3), Vector2(0.03, 1.1)], 16), Color(1.0, 0.45, 0.2), Vector3.ZERO, 0.2)
			var flag: MeshInstance3D = Kit.fin(node, [Vector3(0, 0, 0), Vector3(0.5, -0.12, 0), Vector3(0, -0.28, 0)], Color(1.0, 0.85, 0.35))
			flag.position = Vector3(0, 1.1, 0)
			var tag: Label3D = Label3D.new()
			tag.name = "Tag"
			tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			tag.font_size = 48
			tag.outline_size = 12
			tag.pixel_size = 0.008
			node.add_child(tag)
			tag.position.y = 1.55
			_pots[pid] = node
		var words: Label3D = _pots[pid].get_node("Tag")
		if words.text != "" and words.text != "%d / 5" % int(row[1]):
			# Something just climbed in.
			var bump: Tween = _pots[pid].create_tween()
			bump.tween_property(_pots[pid], "scale", Vector3(1.25, 0.8, 1.25), 0.1)
			bump.tween_property(_pots[pid], "scale", Vector3.ONE, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
		words.text = "%d / 5" % int(row[1])
		words.modulate = Color(1.0, 0.85, 0.35) if int(row[1]) > 0 else Color(0.7, 0.78, 0.86)


## A friend's "look over here" marker.
func ping(at: Vector3, color: Color, words: String) -> void:
	var root: Node3D = Node3D.new()
	add_child(root)
	root.position = at
	var beam: MeshInstance3D = Kit.add(root, Kit.tube(0.05, 0.05, 9.0), Color(color.r, color.g, color.b, 0.6), Vector3(0, 4.5, 0), 2.5)
	Kit.no_shadow(beam)
	var hoop: MeshInstance3D = Kit.add(root, Kit.ring(0.85, 1.0), color, Vector3(0, 0.15, 0), 2.5)
	Kit.no_shadow(hoop)
	var tag: Label3D = Label3D.new()
	tag.text = words
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.font_size = 64
	tag.outline_size = 18
	tag.pixel_size = 0.014
	tag.modulate = color.lightened(0.4)
	root.add_child(tag)
	tag.position.y = 9.6
	var tw: Tween = root.create_tween()
	for i in 4:
		tw.tween_property(hoop, "scale", Vector3(1.8, 1.0, 1.8), 0.9).from(Vector3(0.3, 1.0, 0.3))
	tw.tween_callback(root.queue_free)


# ------------------------------------------------------------------ boats

func set_boats(types: Array) -> void:
	for old in _boats:
		old.queue_free()
	_boats.clear()
	_boat_yaw.clear()
	_boat_tilt.clear()
	_boat_rock.clear()
	for type: int in types:
		var boat: Node3D = make_boat(type, true)
		add_child(boat)
		Kit.tidy(boat, {}, true)
		_boats.append(boat)
		_boat_yaw.append(0.0)
		_boat_tilt.append(0.0)
		_boat_rock.append(0.0)
		var spray: GPUParticles3D = Kit.particles(26, 0.6, Color(0.95, 1.0, 1.0, 0.7), 0.3, Vector3(0.7, 0.05, 0.2), Vector2(1.5, 3.2), Vector3(0, -8.0, 0), 0.0)
		spray.name = "Spray"
		boat.add_child(spray)
		spray.position = Vector3(0, 0.15, -2.1 if not Ship.is_ship(type) else -8.8)
		if Ship.is_ship(type):
			spray.scale = Vector3.ONE * 2.6
		boat.set_meta("ship", Ship.is_ship(type))
		# Width, length, depth and rim of the part that has to stay dry. The hovercraft hasn't got one.
		var shape: Vector3 = {1: Vector3(1.0, 1.1, 2.1), 2: Vector3(0.88, 0.9, 2.5)}.get(type, Vector3(0.95, 1.0, 2.25))
		boat.set_meta("hull", [Ship.BEAM, Ship.LONG, Ship.DRAFT, Ship.RIM] if Ship.is_ship(type) else ([] if type == 4 else [0.95 * shape.x, 1.94 * shape.z, 0.35 * shape.y, 0.43 * shape.y]))
		spray.emitting = false


func place_boat(index: int, at: Vector3, yaw: float, speed: float, hover: bool) -> void:
	if index >= _boats.size():
		return
	var boat: Node3D = _boats[index]
	var bob: float = float(_look.swell)
	var ride: float = maxf(height(at.x, at.z), 0.0) + 0.12 if hover else 0.04
	var ship: bool = boat.get_meta("ship", false)
	boat.position = Vector3(at.x, ride + sin(_t * (0.7 if ship else 1.2) + index) * 0.05 * bob, at.z)
	# Leans into turns, lifts its nose at speed, and rocks when somebody jumps in.
	var delta: float = get_process_delta_time()
	var turned: float = wrapf(yaw - _boat_yaw[index], -PI, PI) / maxf(delta, 0.001)
	_boat_yaw[index] = yaw
	_boat_tilt[index] = lerpf(_boat_tilt[index], clampf(turned * speed * 0.022, -0.26, 0.26), clampf(delta * 5.0, 0.0, 1.0))
	_boat_rock[index] = maxf(_boat_rock[index] - delta * 0.7, 0.0)
	var rock: float = sin(_boat_rock[index] * 17.0) * _boat_rock[index]
	boat.rotation = Vector3(speed * 0.011 + sin(_t * 0.9 + index) * 0.025 * bob + rock * 0.05, yaw, sin(_t * 1.1 + index) * 0.035 * bob + _boat_tilt[index] + rock * 0.13)
	if ship:
		# Something this size only nods. Much more and the sea would come in below deck.
		boat.rotation = Vector3(speed * 0.0012 + sin(_t * 0.6 + index) * 0.005 * bob, yaw, clampf(sin(_t * 0.7 + index) * 0.007 * bob + _boat_tilt[index] * 0.14, -0.045, 0.045))
	# And it goes up and over whatever the sea is doing under it.
	var long: float = 8.5 if ship else 1.8
	var side: float = 2.6 if ship else 0.8
	var ahead: Vector3 = Vector3(-sin(yaw), 0, -cos(yaw))
	var right: Vector3 = Vector3(cos(yaw), 0, -sin(yaw))
	var bow: float = level_at(at.x + ahead.x * long, at.z + ahead.z * long)
	var stern: float = level_at(at.x - ahead.x * long, at.z - ahead.z * long)
	var star: float = level_at(at.x + right.x * side, at.z + right.z * side)
	var port: float = level_at(at.x - right.x * side, at.z - right.z * side)
	boat.position.y += (bow + stern + star + port) * 0.25
	boat.rotation.x += atan2(bow - stern, long * 2.0)
	boat.rotation.z += atan2(star - port, side * 2.0) * (0.8 if ship else 1.0)
	var spray: GPUParticles3D = boat.get_node("Spray")
	spray.emitting = absf(speed) > 5.0 and height(at.x, at.z) < 0.0
	for prop: Node3D in boat.get_meta("props", []):
		prop.rotation.z += speed * delta * 5.0


## Where a boat is standing right now, nodding included.
func boat_frame(index: int) -> Transform3D:
	return _boats[index].global_transform if index < _boats.size() else Transform3D.IDENTITY


func rock_boat(index: int, hard: float) -> void:
	if index < _boat_rock.size():
		_boat_rock[index] = hard


## lit = false makes the little model that stands on the boatyard counter.
func make_boat(type: int, lit: bool) -> Node3D:
	var boat: Node3D
	match type:
		1:
			boat = _make_swan()
		2:
			boat = _make_rocket()
		3:
			return Ship.build(false, lit)
		4:
			boat = _make_hover()
		5:
			return Ship.build(true, lit)
		_:
			boat = _make_dinghy()
	if lit:
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.75, 0.42)
		lamp.light_energy = 2.0
		lamp.omni_range = 12.0
		boat.add_child(lamp)
		lamp.position = Vector3(0, 1.5, -1.9)
	return boat


## The open shell every boat but the hovercraft starts from.
func _hull(paint: Color, trim: Color, stretch: Vector3) -> Node3D:
	var boat: Node3D = Node3D.new()
	var beam: float = 0.95 * stretch.x
	var long: float = 1.94 * stretch.z
	var deep_in: float = 0.35 * stretch.y
	var rim: float = 0.43 * stretch.y
	boat.add_child(Kit.hull(beam, long, deep_in, rim, paint))
	Kit.add(boat, Kit.rail(beam, long, deep_in, rim, 0.055), trim, Vector3.ZERO)
	# A floor above the waterline hides the lake inside the hull.
	boat.add_child(Kit.deck(beam, long, deep_in, rim, 0.16 * stretch.y, Color(0.5, 0.35, 0.24)))
	return boat


func _outboard(boat: Node3D, at: Vector3, paint: Color) -> void:
	Kit.add(boat, Kit.box(Vector3(0.32, 0.42, 0.34)), Color(0.18, 0.2, 0.26), at)
	Kit.add(boat, Kit.box(Vector3(0.33, 0.08, 0.35)), paint, at + Vector3(0, 0.05, 0))
	Kit.add(boat, Kit.tube(0.06, 0.06, 1.0), Color(0.25, 0.27, 0.32), at + Vector3(0, -0.65, 0.05))
	var prop: Node3D = Node3D.new()
	boat.add_child(prop)
	prop.position = at + Vector3(0, -1.12, 0.16)
	Kit.add(prop, Kit.ball(0.06), Color(0.85, 0.65, 0.3), Vector3.ZERO)
	for i in 3:
		var blade: MeshInstance3D = Kit.add(prop, Kit.box(Vector3(0.09, 0.22, 0.02)), Color(0.85, 0.65, 0.3), Vector3(0, 0.13, 0).rotated(Vector3.BACK, TAU * i / 3.0))
		blade.rotation.z = TAU * i / 3.0
	var props: Array = boat.get_meta("props", [])
	props.append(prop)
	boat.set_meta("props", props)


func _make_dinghy() -> Node3D:
	var boat: Node3D = _hull(Color(0.2, 0.45, 0.5), Color(0.95, 0.9, 0.8), Vector3(0.95, 1.0, 2.25))
	for z: float in [-1.0, 0.1, 1.15]:
		Kit.add(boat, Kit.box(Vector3(1.4, 0.07, 0.34)), Color(0.66, 0.47, 0.31), Vector3(0, 0.36, z))
	_outboard(boat, Vector3(0, 0.75, 2.2), Color(0.95, 0.75, 0.25))
	Kit.add(boat, Kit.tube(0.03, 0.04, 0.8), Color(0.3, 0.22, 0.16), Vector3(0, 0.8, -1.8))
	Kit.no_shadow(Kit.add(boat, Kit.ball(0.13), Color(1.0, 0.75, 0.4), Vector3(0, 1.28, -1.8), 4.0))
	return boat


func _make_swan() -> Node3D:
	var white: Color = Color(0.97, 0.97, 1.0)
	var boat: Node3D = _hull(white, Color(1.0, 0.72, 0.8), Vector3(1.0, 1.1, 2.1))
	Kit.add(boat, Kit.box(Vector3(1.3, 0.1, 0.5)), Color(0.9, 0.4, 0.5), Vector3(0, 0.4, 1.2))
	Kit.add(boat, Kit.box(Vector3(1.3, 0.1, 0.5)), Color(0.9, 0.4, 0.5), Vector3(0, 0.4, -0.75))
	# Neck, head and beak.
	var neck: Array = []
	for i in 15:
		var k: float = i / 14.0
		neck.append(Vector3(0, 0.35 + k * 2.1, -1.62 - sin(k * PI * 1.1) * 0.45))
	Kit.add(boat, Kit.hose(neck, 0.29, 0.17, 14), white, Vector3.ZERO)
	Kit.add(boat, Kit.ball(0.27), white, Vector3(0, 2.5, -1.75))
	var beak: MeshInstance3D = Kit.add(boat, Kit.tube(0.02, 0.13, 0.42), Color(1.0, 0.55, 0.15), Vector3(0, 2.44, -2.12))
	beak.rotation.x = -PI * 0.5
	for side: float in [-1.0, 1.0]:
		Kit.add(boat, Kit.ball(0.05), Color(0.05, 0.05, 0.08), Vector3(0.2 * side, 2.56, -1.9))
		for i in 3:
			var feather: MeshInstance3D = Kit.add(boat, Kit.ball(0.5), white.darkened(i * 0.05), Vector3((1.0 + i * 0.05) * side, 0.5 + i * 0.12, 0.1 + i * 0.4))
			feather.scale = Vector3(0.22, 0.6, 1.5)
			feather.rotation.x = 0.3
	return boat


func _make_rocket() -> Node3D:
	var boat: Node3D = _hull(Color(0.88, 0.16, 0.14), Color(1.0, 1.0, 1.0), Vector3(0.88, 0.9, 2.5))
	var nose: MeshInstance3D = Kit.add(boat, Kit.ball(0.75), Color(0.88, 0.16, 0.14), Vector3(0, 0.32, -1.5))
	nose.scale = Vector3(0.95, 0.35, 1.3)
	var stripe: MeshInstance3D = Kit.add(boat, Kit.ball(0.76), Color(1, 1, 1), Vector3(0, 0.33, -1.5))
	stripe.scale = Vector3(0.22, 0.355, 1.31)
	var glass: MeshInstance3D = Kit.add(boat, Kit.box(Vector3(1.15, 0.45, 0.05)), Color(0.6, 0.85, 1.0, 0.45), Vector3(0, 0.72, -1.35))
	glass.rotation.x = -0.5
	for z: float in [-0.8, 1.25]:
		Kit.add(boat, Kit.box(Vector3(0.9, 0.12, 0.45)), Color(0.98, 0.95, 0.9), Vector3(0, 0.34, z))
		Kit.add(boat, Kit.box(Vector3(0.9, 0.5, 0.1)), Color(0.98, 0.95, 0.9), Vector3(0, 0.55, z + 0.3))
	for side: float in [-1.0, 1.0]:
		_outboard(boat, Vector3(0.32 * side, 0.7, 2.4), Color(0.88, 0.16, 0.14))
	return boat


func _make_hover() -> Node3D:
	var boat: Node3D = Node3D.new()
	var skirt: MeshInstance3D = Kit.add(boat, Kit.ring(0.55, 1.0), Color(0.1, 0.1, 0.13), Vector3(0, 0.12, 0))
	skirt.scale = Vector3(1.1, 1.3, 2.15)
	var deck: MeshInstance3D = Kit.add(boat, Kit.tube(0.92, 0.95, 0.14), Color(1.0, 0.74, 0.16), Vector3(0, 0.36, 0))
	deck.scale = Vector3(1.05, 1.0, 2.1)
	for z: float in [-0.9, 0.2, 1.2]:
		Kit.add(boat, Kit.box(Vector3(1.1, 0.14, 0.34)), Color(0.2, 0.24, 0.32), Vector3(0, 0.55, z))
	var hoop: MeshInstance3D = Kit.add(boat, Kit.ring(0.68, 0.8), Color(0.25, 0.28, 0.36), Vector3(0, 1.2, 1.85))
	hoop.rotation.x = PI * 0.5
	for i in 4:
		var blade: MeshInstance3D = Kit.add(boat, Kit.box(Vector3(1.3, 0.14, 0.04)), Color(0.85, 0.88, 0.95), Vector3(0, 1.2, 1.85))
		blade.rotation.z = i * PI * 0.25
	Kit.add(boat, Kit.ball(0.14), Color(0.9, 0.3, 0.2), Vector3(0, 1.2, 1.8))
	return boat


# ------------------------------------------------------------------ stores

func _in_store(p: Vector3) -> bool:
	for row: Array in Kit.STORES:
		var mid: Vector3 = Vector3(sin(row[2]) * Kit.STORE_RADIUS, 0, cos(row[2]) * Kit.STORE_RADIUS)
		if Vector2(p.x - mid.x, p.z - mid.z).length() < 2.9:
			return true
	if deep:
		# Keep the way to the pier clear.
		var out: Vector3 = _polar(Kit.DIVE_SHOP[2], 1.0)
		var along: float = p.x * out.x + p.z * out.z
		return along > 8.6 and absf(p.x * out.z - p.z * out.x) < 3.6
	return false


func _build_stores() -> void:
	for i in Kit.STORES.size():
		_build_store(Kit.STORES[i], i)
	if deep:
		_build_store(Kit.DIVE_SHOP, Kit.STORES.size())
		_build_pier()


## A platform over the water for the Dive Shop to stand on.
func _build_pier() -> void:
	var angle: float = Kit.DIVE_SHOP[2]
	var mid: Vector3 = _polar(angle, 16.0)
	_solid(_crate(Vector3(7.0, 0.3, 9.0)), mid + Vector3(0, GROUND_Y - 0.1, 0), angle)
	rocks.append(Vector3(_polar(angle, 17.0).x, 4.6, _polar(angle, 17.0).z))
	var pier: Node3D = Node3D.new()
	add_child(pier)
	pier.position = mid
	pier.rotation.y = angle
	var wood: Color = Color(0.5, 0.36, 0.25)
	for i in 22:
		Kit.add(pier, Kit.box(Vector3(7.0, 0.1, 0.37)), wood.lightened(_rng.randf() * 0.14), Vector3(0, GROUND_Y, -4.3 + i * 0.41))
	for x: float in [-3.3, 3.3]:
		for z: float in [-1.0, 1.6, 4.2]:
			Kit.add(pier, Kit.tube(0.16, 0.2, 7.5), wood.darkened(0.35), Vector3(x, -2.0, z))
	# A diving helmet to say what's sold here.
	for x: float in [-3.0, 3.0]:
		Kit.add(pier, Kit.ball(0.42), Color(0.85, 0.6, 0.3), Vector3(x, GROUND_Y + 0.55, -3.6), 0.1)
		Kit.add(pier, Kit.tube(0.4, 0.48, 0.22), Color(0.75, 0.5, 0.25), Vector3(x, GROUND_Y + 0.15, -3.6))
		var glass: MeshInstance3D = Kit.add(pier, Kit.tube(0.2, 0.2, 0.1), Color(0.5, 0.85, 0.95), Vector3(x, GROUND_Y + 0.6, -4.0), 0.4)
		glass.rotation.x = PI * 0.5


func _build_store(row: Array, index: int) -> void:
	var angle: float = row[2]
	var awning: Color = row[3]
	var store: Node3D = Node3D.new()
	add_child(store)
	var out: float = row[5] if row.size() > 5 else Kit.STORE_RADIUS
	store.position = Vector3(sin(angle) * out, GROUND_Y, cos(angle) * out)
	store.rotation.y = angle + PI
	var wood: Color = Color(0.5, 0.35, 0.24)
	var wall: Color = awning.lerp(Color(0.95, 0.9, 0.8), 0.55)
	Kit.add(store, Kit.box(Vector3(5.4, 0.24, 3.3)), wood.lightened(0.1), Vector3(0, 0.0, 0))
	for k in 9:
		Kit.add(store, Kit.box(Vector3(5.2, 0.27, 0.12)), wall.darkened(0.05 * float(k % 2)), Vector3(0, 0.25 + k * 0.28, -1.5))
		for side: float in [-1.0, 1.0]:
			Kit.add(store, Kit.box(Vector3(0.12, 0.27, 2.0)), wall.darkened(0.05 * float(k % 2)), Vector3(2.55 * side, 0.25 + k * 0.28, -0.5))
	for x: float in [-2.55, 2.55]:
		Kit.add(store, Kit.box(Vector3(0.16, 2.7, 0.16)), wood, Vector3(x, 1.35, 1.5))
	var roof: PrismMesh = PrismMesh.new()
	roof.size = Vector3(6.0, 1.3, 2.7)
	Kit.add(store, roof, awning.darkened(0.35), Vector3(0, 3.35, -0.45))
	# Striped awning over the counter.
	for k in 10:
		var strip: MeshInstance3D = Kit.add(store, Kit.box(Vector3(0.56, 0.06, 1.35)), awning if k % 2 == 0 else Color(0.98, 0.95, 0.88), Vector3(-2.52 + k * 0.56, 2.62, 1.35))
		strip.rotation.x = 0.32
	# Counter.
	Kit.add(store, Kit.box(Vector3(5.0, 0.95, 0.6)), wood, Vector3(0, 0.55, 1.2))
	for k in 8:
		Kit.add(store, Kit.box(Vector3(0.05, 0.85, 0.04)), wood.darkened(0.3), Vector3(-2.2 + k * 0.63, 0.55, 1.51))
	Kit.add(store, Kit.box(Vector3(5.2, 0.09, 0.8)), wood.lightened(0.3), Vector3(0, 1.06, 1.2))
	# One tidy shelf behind the keeper, with a few of the things they sell.
	Kit.add(store, Kit.box(Vector3(4.6, 0.06, 0.4)), wood.lightened(0.12), Vector3(0, 1.75, -1.22))
	var goods: Array = row[4]
	for k in mini(goods.size(), 5):
		if goods[k][0] == "sell" or goods[k][0] == "call":
			continue
		var sample: Node3D = Goods.make(goods[k][0], goods[k][1], self)
		store.add_child(sample)
		sample.position = Vector3((k - (mini(goods.size(), 5) - 1) * 0.5) * 0.92, 1.79, -1.2)
		sample.scale = Vector3.ONE * 0.52
	# A bell to ring, and a mat that says where to stand.
	Kit.add(store, Kit.lathe([Vector2(0.17, 0.0), Vector2(0.16, 0.05), Vector2(0.1, 0.13), Vector2(0.01, 0.15)]), Color(0.95, 0.75, 0.35), Vector3(1.9 if index != 0 else 2.35, 1.11, 1.3), 0.15)
	Kit.add(store, Kit.box(Vector3(2.0, 0.04, 0.9)), awning.darkened(0.25), Vector3(0, 0.06, 2.2))
	Kit.add(store, Kit.box(Vector3(1.8, 0.045, 0.7)), awning.lightened(0.25), Vector3(0, 0.062, 2.2))
	# Sign.
	Kit.add(store, Kit.box(Vector3(3.9, 0.72, 0.12)), wood.darkened(0.15), Vector3(0, 3.35, 1.05))
	var words: Label3D = Label3D.new()
	words.text = row[0]
	words.font_size = 64
	words.outline_size = 14
	words.pixel_size = 0.0068
	words.modulate = Color(1.0, 0.92, 0.72)
	store.add_child(words)
	words.position = Vector3(0.3, 3.35, 1.13)
	_picture(store, row[1], Vector3(-1.55, 3.4, 1.16), 0.0055)
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.76, 0.45)
	lamp.light_energy = 1.7
	lamp.omni_range = 5.5
	store.add_child(lamp)
	lamp.position = Vector3(0, 2.3, 0.7)
	Kit.no_shadow(Kit.add(store, Kit.ball(0.12), Color(1.0, 0.75, 0.4), Vector3(0, 2.4, 0.7), 4.0))
	_make_keeper(store, index, awning)
	var turn: float = store.rotation.y
	_solid(_crate(Vector3(5.3, 3.0, 2.1)), store.position + Vector3(0, 1.5, -0.55).rotated(Vector3.UP, turn), turn)
	_solid(_crate(Vector3(5.1, 1.2, 0.7)), store.position + Vector3(0, 0.6, 1.2).rotated(Vector3.UP, turn), turn)
	if index == 0:
		var ice: Node3D = Node3D.new()
		store.add_child(ice)
		ice.position = Vector3(0, 1.12, 1.2)
		_build_fish_counter(ice)
	Kit.settle(store)
	stores.append(store.to_global(Vector3(0, 0, 2.3)))


func _picture(parent: Node3D, key: String, at: Vector3, size: float) -> Sprite3D:
	var pic: Sprite3D = Sprite3D.new()
	pic.texture = Kit.art(key)
	pic.pixel_size = size
	pic.shaded = false
	parent.add_child(pic)
	pic.position = at
	return pic


## Each store has its own animal behind the counter.
func _make_keeper(store: Node3D, index: int, apron: Color) -> void:
	var k: Node3D = make_keeper(index, apron)
	store.add_child(k)
	k.position = Vector3(0, 0.1, 0.35)
	_keepers.append(k)
	_cheer.append(0.0)
	_greeted.append(0.0)


## Builds one without giving them a job. The shop screen has its own copy.
func make_keeper(index: int, apron: Color) -> Node3D:
	var furs: Array = [Color(0.95, 0.95, 0.97), Color(0.45, 0.68, 0.35), Color(0.5, 0.35, 0.24), Color(0.92, 0.55, 0.25), Color(0.55, 0.58, 0.66), Color(0.86, 0.8, 0.76), Color(0.55, 0.58, 0.66), Color(0.95, 0.95, 0.97), Color(0.45, 0.29, 0.19)]
	var fur: Color = furs[index % furs.size()]
	var k: Node3D = Node3D.new()
	Kit.add(k, Kit.lathe([Vector2(0.4, 0), Vector2(0.48, 0.35), Vector2(0.4, 0.9), Vector2(0.24, 1.2), Vector2(0.02, 1.25)]), fur, Vector3.ZERO)
	var bib: MeshInstance3D = Kit.add(k, Kit.lathe([Vector2(0.42, 0), Vector2(0.5, 0.35), Vector2(0.43, 0.85)]), apron, Vector3(0, 0, 0.02))
	bib.scale = Vector3(0.94, 1.0, 1.0)
	Kit.add(k, Kit.ball(0.36), fur, Vector3(0, 1.48, 0))
	var snout: MeshInstance3D = Kit.add(k, Kit.ball(0.17), fur.lerp(Color.WHITE, 0.5), Vector3(0, 1.38, 0.29))
	snout.scale = Vector3(1.2, 0.8, 1.0)
	Kit.add(k, Kit.ball(0.05), Color(0.12, 0.08, 0.1), Vector3(0, 1.44, 0.45))
	var paws: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		Kit.add(k, Kit.ball(0.045), Color(0.05, 0.04, 0.07), Vector3(0.14 * side, 1.56, 0.31))
		var paw: Node3D = Node3D.new()
		k.add_child(paw)
		paw.position = Vector3(0.36 * side, 1.08, 0.08)
		Kit.add(paw, Kit.tube(0.075, 0.09, 0.3), fur, Vector3(0.05 * side, -0.1, 0.1)).rotation.x = -0.6
		Kit.add(paw, Kit.ball(0.1), fur, Vector3(0.08 * side, -0.16, 0.2))
		paws.append(paw)
		match index:
			0:  # pelican
				Kit.fin(k, [Vector3(0, 1.45, 0.3), Vector3(0.13 * side, 1.42, 0.35), Vector3(0, 1.3, 0.95)], Color(1.0, 0.65, 0.2))
			1:  # frog
				Kit.add(k, Kit.ball(0.14), fur, Vector3(0.2 * side, 1.78, 0.1))
				Kit.add(k, Kit.ball(0.07), Color(0.05, 0.04, 0.07), Vector3(0.2 * side, 1.8, 0.2))
			2:  # bear
				Kit.add(k, Kit.ball(0.12), fur, Vector3(0.26 * side, 1.78, 0))
			3:  # fox
				Kit.add(k, Kit.tube(0.0, 0.13, 0.34), fur, Vector3(0.2 * side, 1.86, 0))
			6:  # raccoon
				Kit.add(k, Kit.ball(0.11), fur, Vector3(0.24 * side, 1.79, 0))
				Kit.add(k, Kit.ball(0.1), Color(0.16, 0.16, 0.2), Vector3(0.14 * side, 1.55, 0.25)).scale = Vector3(1.3, 0.8, 0.8)
			8:  # beaver
				Kit.add(k, Kit.ball(0.1), fur, Vector3(0.24 * side, 1.77, 0.02))
				Kit.add(k, Kit.box(Vector3(0.075, 0.15, 0.03)), Color(1.0, 0.97, 0.85), Vector3(0.042 * side, 1.23, 0.42))
				Kit.add(k, Kit.ball(0.3), fur.darkened(0.35), Vector3(0.1 * side, 0.3, -0.62)).scale = Vector3(0.9, 0.2, 1.4)
			5:  # rabbit
				var ear: MeshInstance3D = Kit.add(k, Kit.ball(0.1), fur, Vector3(0.16 * side, 2.0, 0.02))
				ear.scale = Vector3(0.8, 3.0, 0.6)
				ear.rotation.z = -0.15 * side
			_:  # walrus
				Kit.add(k, Kit.tube(0.05, 0.01, 0.34), Color(1.0, 0.97, 0.88), Vector3(0.09 * side, 1.18, 0.4))
	Kit.add(k, Kit.tube(0.2, 0.24, 0.16), apron.darkened(0.2), Vector3(0, 1.85, -0.03))
	k.set_meta("paws", paws)
	return k


## Fish on ice, scales, and a board with today's wanted fish.
func _build_fish_counter(node: Node3D) -> void:
	Kit.add(node, Kit.box(Vector3(2.4, 0.12, 0.6)), Color(0.78, 0.92, 1.0), Vector3(-1.1, 0.04, 0), 0.3)
	for i in 6:
		var f: Node3D = Kit.make_fish([2, 3, 6, 4, 8, 2][i])
		node.add_child(f)
		f.scale *= 0.6
		f.position = Vector3(-2.05 + i * 0.38, 0.17, 0)
		f.rotation = Vector3(0.2, 0.2 * (i % 3), PI * 0.5)
	Kit.add(node, Kit.box(Vector3(0.34, 0.3, 0.3)), Color(0.85, 0.3, 0.25), Vector3(0.45, 0.15, 0))
	Kit.add(node, Kit.tube(0.26, 0.2, 0.05), Color(0.9, 0.92, 0.96), Vector3(0.45, 0.36, 0))
	Kit.add(node, Kit.box(Vector3(1.15, 0.95, 0.07)), Color(0.13, 0.2, 0.18), Vector3(1.65, 0.52, -0.1))
	_wanted_pic = _picture(node, "fish_1", Vector3(1.65, 0.62, -0.04), 0.0026)
	_wanted_text = Label3D.new()
	_wanted_text.font_size = 34
	_wanted_text.outline_size = 6
	_wanted_text.pixel_size = 0.0036
	node.add_child(_wanted_text)
	_wanted_text.position = Vector3(1.65, 0.3, -0.04)


func set_wanted(fish: int, rate: float) -> void:
	_wanted_pic.texture = Kit.art("fish_%d" % fish)
	_wanted_text.text = "WANTED: %s\npays double, all else %d%%" % [Kit.FISH[fish][0], int(round(rate * 100.0))]


# ------------------------------------------------------------------ hot spring, shrine and treasure beach

func _build_spring(mid: Vector3) -> void:
	var pool: Vector3 = _on_isle(mid, 0.0, 0.05)
	var steam_mat: StandardMaterial3D = Kit.material(Color(0.35, 0.85, 0.85, 0.85), 0.35, 0.1)
	Kit.add_mat(into, Kit.tube(3.2, 3.2, 0.06), steam_mat, pool + Vector3(0, 0.12, 0))
	for i in 20:
		var a: float = TAU * i / 20.0
		var stone: MeshInstance3D = Kit.add_mat(into, Kit.ball(0.5), Kit.material(Color(_map.rock).darkened(_rng.randf() * 0.2), 0.0, 0.95), _on_isle(mid, a, 3.4))
		stone.scale = Vector3(_rng.randf_range(0.8, 1.3), _rng.randf_range(0.5, 0.9), _rng.randf_range(0.7, 1.1))
	var steam: GPUParticles3D = Kit.particles(34, 4.0, Color(1, 1, 1, 0.2), 1.8, Vector3(2.6, 0.05, 2.6), Vector2(0.3, 0.8), Vector3(0.1, 0.15, 0), 0.0)
	into.add_child(steam)
	steam.position = pool + Vector3(0, 0.3, 0)
	for i in 4:
		_tree(_on_isle(mid, TAU * i / 4.0 + 0.6, 5.7), _rng.randf_range(0.7, 0.95), i)
	for i in 3:
		var post: Vector3 = _on_isle(mid, TAU * i / 3.0, 4.3)
		Kit.add(into, Kit.tube(0.05, 0.07, 1.5), Color(0.4, 0.28, 0.2), post + Vector3(0, 0.75, 0))
		Kit.no_shadow(Kit.add(into, Kit.ball(0.2), Color(1.0, 0.5, 0.35), post + Vector3(0, 1.6, 0), 2.8))


func _build_shrine(mid: Vector3) -> void:
	var gray: Color = Color(_map.rock).lerp(Color(0.5, 0.52, 0.55), 0.6)
	for i in 7:
		var a: float = TAU * i / 7.0
		var at: Vector3 = _on_isle(mid, a, 4.4)
		var tall: float = _rng.randf_range(1.6, 2.7)
		var slab: MeshInstance3D = Kit.add_mat(into, Kit.box(Vector3(0.9, tall, 0.5)), Kit.material(gray.darkened(_rng.randf() * 0.15), 0.0, 0.95), at + Vector3(0, tall * 0.45, 0))
		slab.rotation = Vector3(_rng.randf_range(-0.08, 0.08), a, _rng.randf_range(-0.08, 0.08))
		_solid(_crate(Vector3(0.9, tall, 0.5)), at + Vector3(0, tall * 0.45, 0), a)
		# A carved face on each stone, eyes glowing inward.
		var inward: Vector3 = Vector3(-sin(a), 0, -cos(a)) * 0.27
		for side: float in [-1.0, 1.0]:
			Kit.no_shadow(Kit.add(into, Kit.ball(0.07), Color(0.45, 1.0, 0.8), at + inward + Vector3(cos(a) * 0.2 * side, tall * 0.68, -sin(a) * 0.2 * side), 4.0))
	var base: Vector3 = _on_isle(mid, 0.0, 0.05)
	Kit.add(into, Kit.lathe([Vector2(1.1, 0), Vector2(1.0, 0.25), Vector2(0.6, 0.3), Vector2(0.55, 0.8), Vector2(0.8, 0.95), Vector2(0.02, 0.96)], 8), gray, base)
	_solid(_drum(0.8, 1.0), base + Vector3(0, 0.5, 0))
	var idol: Node3D = Kit.make_fish(8)
	into.add_child(idol)
	idol.position = base + Vector3(0, 1.5, 0)
	idol.rotation.x = 0.4
	var glow: OmniLight3D = OmniLight3D.new()
	glow.light_color = Color(0.45, 1.0, 0.8)
	glow.light_energy = 2.6
	glow.omni_range = 10.0
	into.add_child(glow)
	glow.position = base + Vector3(0, 2.0, 0)


func _build_treasure(mid: Vector3) -> void:
	for i in 3:
		_tree(_on_isle(mid, 1.0 + i * 0.5, 5.4), _rng.randf_range(0.8, 1.0), i)
	# A flag, an open chest and a scatter of coins.
	var pole: Vector3 = _on_isle(mid, 0.0, 0.05)
	Kit.add(into, Kit.tube(0.05, 0.08, 4.4), Color(0.4, 0.28, 0.2), pole + Vector3(0, 2.2, 0))
	var flag: MeshInstance3D = Kit.fin(into, [Vector3(0, 0, 0), Vector3(1.5, -0.15, 0.15), Vector3(1.35, -0.95, 0.1), Vector3(0, -0.95, 0)], Color(0.1, 0.1, 0.13))
	flag.position = pole + Vector3(0, 4.3, 0)
	Kit.add(into, Kit.ball(0.2), Color(0.98, 0.96, 0.9), pole + Vector3(0.65, 3.88, 0.1)).scale = Vector3(1, 1, 0.45)
	if deep:
		return  # that chest belongs to another story
	var chest: Vector3 = _on_isle(mid, 3.6, 1.6)
	chest_pos = chest
	Kit.add(into, Kit.box(Vector3(1.0, 0.5, 0.65)), Color(0.5, 0.3, 0.17), chest + Vector3(0, 0.25, 0))
	var lid: MeshInstance3D = Kit.add(into, Kit.box(Vector3(1.0, 0.12, 0.65)), Color(0.58, 0.36, 0.2), chest + Vector3(0, 0.75, -0.4))
	lid.rotation.x = 1.2
	for i in 22:
		var at: Vector3 = _on_isle(mid, 3.6 + _rng.randf_range(-0.7, 0.7), 1.6 + _rng.randf_range(-0.6, 0.9))
		var coin: MeshInstance3D = Kit.add(into, Kit.tube(0.09, 0.09, 0.03), Color(1.0, 0.8, 0.28), at + Vector3(0, 0.05, 0), 0.5)
		coin.rotation.x = _rng.randf_range(-0.5, 0.5)
	for i in 5:
		var bone: MeshInstance3D = Kit.add(into, Kit.tube(0.06, 0.12, 1.5), Color(0.95, 0.92, 0.82), _on_isle(mid, 5.0 + i * 0.13, 4.0) + Vector3(0, 0.5, 0))
		bone.rotation = Vector3(0.5, 0, 0.2)
