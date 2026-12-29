extends RefCounted
## Everything an angler can look like. A look is a list of numbers, one for each row of FIELDS:
## which choice is picked in that row. It is small enough to send to the whole crew.

const Kit := preload("res://scripts/kit.gd")

const COAT: int = 0
const COLOR: int = 1
const TRIM: int = 2
const BOOTS: int = 3
const SKIN: int = 4
const HAIR: int = 5
const DYE: int = 6
const BEARD: int = 7
const EYES: int = 8
const EXTRA: int = 9
const CAP: int = 10
const BUILD: int = 11

## title, choices (names or colours), whether it's about the face
const FIELDS: Array = [
	["Outfit", ["Raincoat", "Striped jumper", "Dungarees", "Life vest", "Captain's coat", "Woolly sweater"], false],
	["Colour", [Color(0, 0, 0, 0), Color(1.0, 0.76, 0.2), Color(0.95, 0.4, 0.32), Color(0.22, 0.62, 0.78), Color(0.6, 0.46, 0.85), Color(0.25, 0.55, 0.36), Color(0.2, 0.3, 0.55), Color(0.96, 0.56, 0.7), Color(0.94, 0.92, 0.86), Color(0.26, 0.28, 0.33), Color(0.5, 0.86, 0.74), Color(0.56, 0.16, 0.24)], false],
	["Trim", [Color(1.0, 0.9, 0.6), Color(0.97, 0.97, 0.97), Color(0.9, 0.28, 0.26), Color(1.0, 0.6, 0.2), Color(0.3, 0.78, 0.7), Color(0.25, 0.45, 0.85), Color(0.72, 0.5, 0.92), Color(0.95, 0.5, 0.68), Color(0.35, 0.65, 0.35), Color(0.14, 0.16, 0.22)], false],
	["Boots", [Color(0.95, 0.78, 0.25), Color(0.85, 0.3, 0.26), Color(0.24, 0.55, 0.42), Color(0.25, 0.42, 0.75), Color(0.93, 0.55, 0.7), Color(0.45, 0.29, 0.19), Color(0.16, 0.17, 0.22), Color(0.94, 0.94, 0.92)], false],
	["Skin", [Color(1.0, 0.8, 0.64), Color(1.0, 0.88, 0.78), Color(0.93, 0.7, 0.52), Color(0.82, 0.58, 0.4), Color(0.67, 0.44, 0.29), Color(0.5, 0.32, 0.21), Color(0.35, 0.22, 0.16), Color(0.55, 0.8, 0.68)], true],
	["Hair", ["None", "Short", "Bob", "Long", "Ponytail", "Braids", "Curls", "Mohawk", "Bun", "Spikes"], true],
	["Hair colour", [Color(0.36, 0.22, 0.14), Color(0.1, 0.09, 0.11), Color(0.6, 0.38, 0.2), Color(0.95, 0.78, 0.42), Color(0.85, 0.4, 0.16), Color(0.75, 0.76, 0.8), Color(0.97, 0.96, 0.94), Color(0.95, 0.45, 0.68), Color(0.25, 0.6, 0.9), Color(0.35, 0.78, 0.5)], true],
	["Beard", ["None", "Moustache", "Goatee", "Full beard", "Old sea dog", "Sideburns"], true],
	["Eyes", ["Round", "Sleepy", "Wide awake", "Cheerful", "Stern", "Lashes"], true],
	["Extra", ["None", "Freckles", "Glasses", "Sunglasses", "Eyepatch", "Scar", "Scarf", "Gold earring", "Pipe"], true],
	["Hat", ["Sou'wester", "No hat", "Beanie", "Bandana", "Bucket hat", "Flat cap"], true],
	["Build", ["Regular", "Small", "Tall", "Stout", "Lanky"], false],
]
const FRAMES: Array[Vector3] = [Vector3(1, 1, 1), Vector3(0.9, 0.86, 0.9), Vector3(0.97, 1.1, 0.97), Vector3(1.15, 0.96, 1.15), Vector3(0.86, 1.05, 0.86)]
## The outline of the body: radius at each height.
const SHAPE: Array[Vector2] = [Vector2(0.47, 0.38), Vector2(0.45, 0.5), Vector2(0.38, 0.8), Vector2(0.33, 1.08), Vector2(0.24, 1.24), Vector2(0.02, 1.28)]
const NAVY: Color = Color(0.22, 0.26, 0.36)
const GOLD: Color = Color(1.0, 0.8, 0.35)


static func plain() -> Array:
	var look: Array = []
	look.resize(FIELDS.size())
	look.fill(0)
	return look


## Whatever arrives from a file or another computer, made safe to use.
static func clean(raw: Variant) -> Array:
	var look: Array = plain()
	if raw is Array:
		for i in mini(raw.size(), look.size()):
			if raw[i] is int:
				look[i] = clampi(raw[i], 0, FIELDS[i][1].size() - 1)
	return look


static func surprise_me() -> Array:
	var look: Array = plain()
	for i in look.size():
		look[i] = randi() % int(FIELDS[i][1].size())
	# The first colour just means "whatever the crew gives me", and green skin is for people who ask for it.
	look[COLOR] = 1 + randi() % (int(FIELDS[COLOR][1].size()) - 1)
	look[SKIN] = randi() % (int(FIELDS[SKIN][1].size()) - 1)
	if randf() < 0.5:
		look[BEARD] = 0
	return look


static func shade(look: Array, field: int) -> Color:
	return FIELDS[field][1][int(look[field])]


## The colour of someone's coat: their own pick, or the one the crew gave them.
static func coat_of(look: Array, crew_color: Color) -> Color:
	return shade(look, COLOR) if int(look[COLOR]) > 0 else crew_color


static func _radius(y: float) -> float:
	for i in range(1, SHAPE.size()):
		if y <= SHAPE[i].y:
			return lerpf(SHAPE[i - 1].x, SHAPE[i].x, inverse_lerp(SHAPE[i - 1].y, SHAPE[i].y, y))
	return SHAPE[SHAPE.size() - 1].x


## A strip of cloth lying on the body between two heights.
static func _band(parent: Node3D, low: float, high: float, color: Color, proud: float = 0.008) -> MeshInstance3D:
	var profile: Array = [Vector2(_radius(low) - 0.01, low), Vector2(_radius(low) + proud, low + 0.004)]
	for point: Vector2 in SHAPE:
		if point.y > low + 0.02 and point.y < high - 0.02:
			profile.append(Vector2(point.x + proud, point.y))
	profile.append(Vector2(_radius(high) + proud, high - 0.004))
	profile.append(Vector2(_radius(high) - 0.01, high))
	return Kit.add(parent, Kit.lathe(profile), color, Vector3.ZERO)


## A point on the front of the body, at an angle to either side.
static func _on_front(y: float, angle: float, proud: float = 0.0) -> Vector3:
	var r: float = _radius(y) + proud
	return Vector3(sin(angle) * r, y, -cos(angle) * r)


# ------------------------------------------------------------------ clothes

static func add_outfit(body: Node3D, look: Array, coat: Color) -> void:
	var trim: Color = shade(look, TRIM)
	match int(look[COAT]):
		1:
			Kit.add(body, Kit.lathe(SHAPE), coat, Vector3.ZERO)
			_band(body, 0.38, 0.6, NAVY)
			for i in 4:
				_band(body, 0.68 + i * 0.13, 0.74 + i * 0.13, trim)
			Kit.add(body, Kit.ring(0.16, 0.27), trim, Vector3(0, 1.22, 0))
		2:
			# The shirt takes the trim, and the dungarees take the main colour.
			Kit.add(body, Kit.lathe(SHAPE), trim, Vector3.ZERO)
			_band(body, 0.38, 0.84, coat, 0.014)
			var bib: MeshInstance3D = Kit.add(body, Kit.box(Vector3(0.38, 0.28, 0.05)), coat, Vector3(0, 0.94, -0.36))
			bib.rotation.x = 0.17
			var pocket: MeshInstance3D = Kit.add(body, Kit.box(Vector3(0.19, 0.13, 0.02)), coat.darkened(0.18), Vector3(0, 0.93, -0.395))
			pocket.rotation.x = 0.17
			for side: float in [-1.0, 1.0]:
				# Straps run up from the bib, over the shoulder and down the back.
				for way: float in [-1.0, 1.0]:
					var first: int = 3 if way < 0.0 else 0
					for k in range(first, 7):
						var y: float = 0.86 + k * 0.06
						var r: float = _radius(y)
						var patch: MeshInstance3D = Kit.add(body, Kit.box(Vector3(0.07, 0.075, 0.03)), coat, Vector3(0.16 * side, y, (sqrt(maxf(r * r - 0.0256, 0.0)) + 0.006) * way))
						patch.rotation.x = -(0.2 + maxf(k - 4, 0) * 0.25) * way
				Kit.add(body, Kit.box(Vector3(0.07, 0.03, 0.36)), coat, Vector3(0.16 * side, 1.255, 0))
				Kit.add(body, Kit.ball(0.035), GOLD, Vector3(0.16 * side, 1.05, -0.35), 0.2)
			Kit.add(body, Kit.ring(0.15, 0.26), trim.darkened(0.15), Vector3(0, 1.22, 0))
		3:
			_raincoat(body, coat, trim)
			_band(body, 0.66, 1.13, trim, 0.055)
			for y: float in [0.76, 0.98]:
				_band(body, y, y + 0.05, trim.darkened(0.45), 0.062)
				Kit.add(body, Kit.box(Vector3(0.09, 0.07, 0.04)), Color(0.15, 0.16, 0.2), _on_front(y + 0.025, 0.0, 0.065))
			for side: float in [-1.0, 1.0]:
				Kit.add(body, Kit.box(Vector3(0.012, 0.4, 0.03)), trim.darkened(0.35), _on_front(0.9, 0.05 * side, 0.052)).rotation.x = 0.17
		4:
			Kit.add(body, Kit.lathe(SHAPE), coat, Vector3.ZERO)
			Kit.add(body, Kit.ring(0.4, 0.5), trim, Vector3(0, 0.42, 0))
			_band(body, 0.62, 0.69, NAVY.darkened(0.4), 0.014)
			Kit.add(body, Kit.box(Vector3(0.12, 0.09, 0.03)), GOLD, _on_front(0.655, 0.0, 0.02), 0.2)
			Kit.add(body, Kit.ring(0.15, 0.29), trim, Vector3(0, 1.22, 0))
			for side: float in [-1.0, 1.0]:
				for i in 4:
					Kit.add(body, Kit.ball(0.032), GOLD, _on_front(0.52 + i * 0.17, 0.34 * side, 0.005), 0.25)
				# Epaulettes, with a fringe.
				Kit.add(body, Kit.ball(0.13), trim, Vector3(0.34 * side, 1.18, 0)).scale = Vector3(1.0, 0.35, 0.9)
				for i in 5:
					Kit.add(body, Kit.ball(0.028), GOLD, Vector3((0.43 - absf(i - 2) * 0.02) * side, 1.14, (i - 2) * 0.05), 0.2)
		5:
			Kit.add(body, Kit.lathe(SHAPE), coat, Vector3.ZERO)
			_band(body, 0.38, 0.54, NAVY)
			Kit.add(body, Kit.ring(0.38, 0.5), coat.darkened(0.18), Vector3(0, 0.56, 0))
			# A zigzag somebody's aunt was proud of.
			for i in 28:
				var a: float = TAU * i / 28.0
				var y: float = 0.86 + (0.045 if i % 2 == 0 else -0.045)
				Kit.add(body, Kit.ball(0.032), trim, Vector3(sin(a) * (_radius(y) + 0.004), y, cos(a) * (_radius(y) + 0.004)))
			for y: float in [0.74, 0.98]:
				_band(body, y, y + 0.025, trim)
			for i in 2:
				Kit.add(body, Kit.ring(0.14, 0.29), coat.lightened(0.12), Vector3(0, 1.21 + i * 0.06, 0))
		_:
			_raincoat(body, coat, trim)


static func _raincoat(body: Node3D, coat: Color, trim: Color) -> void:
	Kit.add(body, Kit.lathe(SHAPE), coat, Vector3.ZERO)
	Kit.add(body, Kit.ring(0.4, 0.5), coat.darkened(0.25), Vector3(0, 0.42, 0))
	Kit.add(body, Kit.ring(0.15, 0.29), coat.lightened(0.2), Vector3(0, 1.22, 0))
	for i in 3:
		Kit.add(body, Kit.ball(0.035), trim, Vector3(0, 0.62 + i * 0.2, -0.43 + i * 0.045))


static func add_arm(limb: Node3D, look: Array, coat: Color) -> void:
	var trim: Color = shade(look, TRIM)
	var sleeve: Color = trim if int(look[COAT]) == 2 else coat
	var cloth: CapsuleMesh = CapsuleMesh.new()
	cloth.radius = 0.1
	cloth.height = 0.5
	Kit.add(limb, cloth, sleeve.darkened(0.08), Vector3(0, -0.21, 0))
	match int(look[COAT]):
		1:
			for i in 3:
				Kit.add(limb, Kit.tube(0.105, 0.105, 0.045), trim, Vector3(0, -0.12 - i * 0.11, 0))
		4:
			Kit.add(limb, Kit.tube(0.115, 0.12, 0.09), trim, Vector3(0, -0.38, 0))
		5:
			Kit.add(limb, Kit.tube(0.115, 0.11, 0.08), coat.darkened(0.18), Vector3(0, -0.4, 0))
	Kit.add(limb, Kit.ball(0.095), shade(look, SKIN), Vector3(0, -0.49, 0))


static func add_leg(limb: Node3D, look: Array, coat: Color) -> void:
	var boot: Color = shade(look, BOOTS)
	var cloth: CapsuleMesh = CapsuleMesh.new()
	cloth.radius = 0.1
	cloth.height = 0.36
	Kit.add(limb, cloth, coat if int(look[COAT]) == 2 else NAVY, Vector3(0, -0.36 * 0.42, 0))
	var foot: MeshInstance3D = Kit.add(limb, Kit.ball(0.13), boot, Vector3(0, -0.36, -0.05))
	foot.scale = Vector3(0.9, 0.7, 1.35)
	Kit.add(limb, Kit.tube(0.125, 0.12, 0.2), boot, Vector3(0, -0.26, 0))


# ------------------------------------------------------------------ the head

## Builds the face and returns the two eyes, which blink by themselves.
static func add_face(head: Node3D, look: Array) -> Array[Node3D]:
	var skin: Color = shade(look, SKIN)
	var hair: Color = shade(look, DYE)
	Kit.add(head, Kit.ball(0.3), skin, Vector3(0, 0.2, 0))
	Kit.add(head, Kit.ball(0.06), skin.darkened(0.12), Vector3(0, 0.17, -0.3))
	var eyes: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		var eye: Node3D = Node3D.new()
		head.add_child(eye)
		eye.position = Vector3(0.115 * side, 0.25, -0.265)
		_add_eye(eye, int(look[EYES]), side, skin, hair)
		eyes.append(eye)
		var cheek: MeshInstance3D = Kit.add(head, Kit.ball(0.05), skin.lerp(Color(1.0, 0.4, 0.38), 0.45), Vector3(0.19 * side, 0.16, -0.22))
		cheek.scale = Vector3(1, 0.7, 0.4)
	_add_beard(head, int(look[BEARD]), hair)
	_add_extra(head, int(look[EXTRA]), skin, shade(look, TRIM))
	return eyes


static func _add_eye(eye: Node3D, kind: int, side: float, skin: Color, hair: Color) -> void:
	var ink: Color = Color(0.06, 0.05, 0.09)
	match kind:
		2:
			Kit.add(eye, Kit.ball(0.075), Color(0.98, 0.98, 1.0), Vector3(0, 0.005, 0.012), 0.1)
			Kit.add(eye, Kit.ball(0.035), ink, Vector3(-0.008 * side, 0.0, -0.05))
			Kit.add(eye, Kit.ball(0.012), Color.WHITE, Vector3(0.008, 0.015, -0.082), 0.5)
		3:
			# Two little hills.
			for i in 5:
				var a: float = lerpf(-1.0, 1.0, i / 4.0)
				Kit.add(eye, Kit.ball(0.017), ink, Vector3(a * 0.05, 0.022 - a * a * 0.034, -0.03 + absf(a) * 0.008))
		_:
			Kit.add(eye, Kit.ball(0.05), ink, Vector3.ZERO)
			Kit.add(eye, Kit.ball(0.016), Color.WHITE, Vector3(0.015, 0.02 if kind != 1 else 0.0, -0.043), 0.5)
	match kind:
		1:
			var lid: MeshInstance3D = Kit.add(eye, Kit.ball(0.06), skin.darkened(0.1), Vector3(0, 0.036, -0.002))
			lid.scale = Vector3(1.05, 0.7, 1.0)
		4:
			var brow: MeshInstance3D = Kit.add(eye, Kit.box(Vector3(0.13, 0.03, 0.035)), hair.darkened(0.15), Vector3(0, 0.072, -0.02))
			brow.rotation.z = 0.32 * side
		5:
			for i in 3:
				var lash: MeshInstance3D = Kit.add(eye, Kit.box(Vector3(0.045, 0.012, 0.012)), ink, Vector3((0.034 + i * 0.012) * side, 0.045 - i * 0.022, -0.02))
				lash.rotation.z = (0.95 - i * 0.4) * side


static func _add_beard(head: Node3D, kind: int, color: Color) -> void:
	if kind == 1 or kind == 3 or kind == 4:
		for side: float in [-1.0, 1.0]:
			var half: MeshInstance3D = Kit.add(head, Kit.ball(0.065), color, Vector3(0.062 * side, 0.108, -0.292))
			half.scale = Vector3(1.35, 0.6, 0.6)
			half.rotation.z = -0.28 * side
	match kind:
		2:
			Kit.add(head, Kit.ball(0.085), color, Vector3(0, -0.005, -0.235)).scale = Vector3(0.9, 1.05, 0.9)
		3, 4:
			for i in 9:
				var a: float = lerpf(-1.45, 1.45, i / 8.0)
				Kit.add(head, Kit.ball(0.1), color, Vector3(sin(a) * 0.235, -0.01 + a * a * 0.05, -cos(a) * 0.215))
		5:
			for side: float in [-1.0, 1.0]:
				for i in 3:
					Kit.add(head, Kit.ball(0.062 - i * 0.004), color, Vector3((0.275 - i * 0.02) * side, 0.21 - i * 0.075, -0.09 - i * 0.035))
	if kind == 4:
		for i in 5:
			var f: float = i / 4.0
			for side: float in [-1.0, 0.0, 1.0]:
				Kit.add(head, Kit.ball(0.095 - f * 0.055), color, Vector3(0.09 * side * (1.0 - f), -0.08 - i * 0.075, -0.27 - f * 0.12))


static func _add_extra(head: Node3D, kind: int, skin: Color, trim: Color) -> void:
	var dark: Color = Color(0.08, 0.08, 0.11)
	match kind:
		1:
			for side: float in [-1.0, 1.0]:
				for spot: Vector2 in [Vector2(0.09, 0.165), Vector2(0.13, 0.185), Vector2(0.15, 0.15), Vector2(0.115, 0.135)]:
					var out: float = sqrt(maxf(0.09 - spot.x * spot.x - (spot.y - 0.2) * (spot.y - 0.2), 0.0))
					Kit.add(head, Kit.ball(0.011), skin.darkened(0.38), Vector3(spot.x * side, spot.y, -out - 0.002))
		2, 3:
			for side: float in [-1.0, 1.0]:
				var hoop: MeshInstance3D = Kit.add(head, Kit.ring(0.068, 0.084), dark if kind == 3 else trim.darkened(0.2), Vector3(0.115 * side, 0.25, -0.325))
				hoop.rotation = Vector3(PI * 0.5, -0.25 * side, 0)
				if kind == 3:
					var lens: MeshInstance3D = Kit.add(head, Kit.tube(0.072, 0.072, 0.014), Color(0.05, 0.06, 0.09), Vector3(0.115 * side, 0.25, -0.325), 0.05)
					lens.rotation = Vector3(PI * 0.5, -0.25 * side, 0)
				Kit.add(head, Kit.box(Vector3(0.014, 0.014, 0.26)), dark if kind == 3 else trim.darkened(0.2), Vector3(0.247 * side, 0.255, -0.185)).rotation.y = 0.36 * side
			Kit.add(head, Kit.box(Vector3(0.08, 0.014, 0.014)), dark if kind == 3 else trim.darkened(0.2), Vector3(0, 0.26, -0.335))
		4:
			var patch: MeshInstance3D = Kit.add(head, Kit.ball(0.085), dark, Vector3(-0.115, 0.25, -0.275))
			patch.scale = Vector3(1.0, 0.95, 0.65)
			var cord: MeshInstance3D = Kit.add(head, Kit.ring(0.294, 0.31), dark, Vector3(0, 0.26, 0))
			cord.rotation.z = 0.22
		5:
			for i in 4:
				Kit.add(head, Kit.box(Vector3(0.012, 0.045, 0.012)), skin.lerp(Color(0.8, 0.2, 0.25), 0.5), Vector3(0.15 + i * 0.011, 0.33 - i * 0.06, -0.24 - i * 0.008)).rotation.z = 0.2
			Kit.add(head, Kit.box(Vector3(0.05, 0.01, 0.012)), skin.lerp(Color(0.8, 0.2, 0.25), 0.5), Vector3(0.178, 0.19, -0.238))
		6:
			for i in 2:
				Kit.add(head, Kit.ring(0.13, 0.33 - i * 0.03), trim.darkened(0.08 * i), Vector3(0, -0.07 + i * 0.07, 0))
			for i in 4:
				Kit.add(head, Kit.box(Vector3(0.13, 0.13, 0.05)), trim if i % 2 == 0 else trim.darkened(0.25), Vector3(0.14, -0.17 - i * 0.11, -0.32 - i * 0.022))
		7:
			var hoop2: MeshInstance3D = Kit.add(head, Kit.ring(0.03, 0.048), GOLD, Vector3(0.302, 0.1, 0.0), 0.4)
			hoop2.rotation.z = PI * 0.5
		8:
			Kit.add(head, Kit.tube(0.014, 0.018, 0.17), Color(0.2, 0.13, 0.1), Vector3(0.09, 0.06, -0.36)).rotation.x = -1.25
			Kit.add(head, Kit.tube(0.05, 0.038, 0.09), Color(0.42, 0.25, 0.15), Vector3(0.09, 0.06, -0.46))
			Kit.add(head, Kit.ball(0.032), Color(1.0, 0.45, 0.2), Vector3(0.09, 0.1, -0.46), 1.6)


## Hair in two parts: "low" always shows, and "top" only when nothing is on it.
static func add_hair(low: Node3D, top: Node3D, look: Array) -> void:
	var kind: int = look[HAIR]
	var color: Color = shade(look, DYE)
	if kind == 0:
		return
	var shaved: bool = kind == 7
	if not shaved:
		# Sits a little back, so the hairline stays above the eyebrows.
		Kit.add(top, Kit.ball(0.32), color, Vector3(0, 0.27, 0.06))
		Kit.add(low, Kit.ball(0.306), color, Vector3(0, 0.19, 0.035))
	match kind:
		2, 3:
			for i in 11:
				var a: float = lerpf(1.35, TAU - 1.35, i / 10.0)
				Kit.add(low, Kit.ball(0.115), color, Vector3(sin(a) * 0.235, 0.09, -cos(a) * 0.235))
				Kit.add(low, Kit.ball(0.095), color.darkened(0.06), Vector3(sin(a) * 0.245, -0.02, -cos(a) * 0.245))
			if kind == 3:
				for i in 5:
					for side: float in [-1.0, 0.0, 1.0]:
						Kit.add(low, Kit.ball(0.12 - i * 0.012), color.darkened(0.03 * i), Vector3(0.14 * side * (1.0 - i * 0.08), -0.08 - i * 0.075, 0.22 + 0.015 * i))
		4:
			Kit.add(low, Kit.ring(0.045, 0.085), shade(look, TRIM), Vector3(0, 0.3, 0.36)).rotation.x = 1.2
			for i in 7:
				var f: float = i / 6.0
				Kit.add(low, Kit.ball(0.06 + sin(f * PI) * 0.05), color, Vector3(0, 0.32 - f * f * 0.42, 0.4 + sin(f * 2.4) * 0.13))
		5:
			for side: float in [-1.0, 1.0]:
				for i in 6:
					Kit.add(low, Kit.ball(0.062 - i * 0.004), color if i % 2 == 0 else color.darkened(0.14), Vector3((0.29 + i * 0.008) * side, 0.1 - i * 0.075, -0.04 - i * 0.02))
				Kit.add(low, Kit.ball(0.042), shade(look, TRIM), Vector3(0.335 * side, -0.35, -0.145))
				Kit.add(low, Kit.ball(0.04), color, Vector3(0.338 * side, -0.4, -0.15))
		6:
			for i in 30:
				# Spread evenly over the back and top of the head.
				var y: float = lerpf(1.0, -0.35, i / 29.0)
				var a: float = i * 2.39996
				var out: float = sqrt(1.0 - y * y)
				var way: Vector3 = Vector3(sin(a) * out, y, cos(a) * out)
				if way.z < -0.45 and way.y < 0.62:
					continue
				Kit.add(top if way.y > 0.15 else low, Kit.ball(0.1), color.lightened(0.05 * (i % 2)), Vector3(0, 0.23, 0.04) + way * 0.31)
		7:
			for i in 9:
				var a: float = lerpf(-0.75, 2.1, i / 8.0)
				var spike: MeshInstance3D = Kit.add(top, Kit.tube(0.012, 0.075, 0.27), color if i % 2 == 0 else color.lightened(0.12), Vector3(0, 0.2 + cos(a) * 0.38, sin(a) * 0.38))
				spike.rotation.x = a
				spike.scale.x = 0.55
		8:
			Kit.add(top, Kit.ball(0.14), color, Vector3(0, 0.63, 0.1))
			Kit.add(top, Kit.ring(0.09, 0.14), shade(look, TRIM), Vector3(0, 0.55, 0.09)).rotation.x = 0.15
		9:
			for i in 16:
				var y: float = lerpf(0.98, 0.12, i / 15.0)
				var a: float = i * 2.39996
				var out: float = sqrt(1.0 - y * y)
				var way: Vector3 = Vector3(sin(a) * out, y, cos(a) * out + 0.12).normalized()
				if way.z < -0.5 and way.y < 0.5:
					continue
				var tuft: MeshInstance3D = Kit.add(top, Kit.tube(0.0, 0.085, 0.24), color, Vector3(0, 0.27, 0.06) + way * 0.36)
				tuft.quaternion = Quaternion(Vector3.UP, way) if way.y < 0.999 else Quaternion.IDENTITY


## The hat you turn up in. Hats from the store go on top of this choice.
static func make_cap(look: Array, coat: Color) -> Node3D:
	var cap: Node3D = Node3D.new()
	var trim: Color = shade(look, TRIM)
	match int(look[CAP]):
		1:
			pass
		2:
			Kit.add(cap, Kit.lathe([Vector2(0.33, -0.06), Vector2(0.335, 0.06), Vector2(0.27, 0.2), Vector2(0.14, 0.28), Vector2(0.01, 0.3)]), trim, Vector3(0, 0.05, 0.03))
			Kit.add(cap, Kit.ring(0.27, 0.37), trim.darkened(0.2), Vector3(0, 0.03, 0.03)).scale = Vector3(1.0, 1.5, 1.0)
			Kit.add(cap, Kit.ball(0.09), trim.lightened(0.35), Vector3(0, 0.39, 0.03))
		3:
			Kit.add(cap, Kit.lathe([Vector2(0.322, -0.05), Vector2(0.315, 0.05), Vector2(0.23, 0.17), Vector2(0.01, 0.22)]), trim, Vector3(0, -0.01, 0.02))
			Kit.add(cap, Kit.ring(0.29, 0.345), trim.darkened(0.2), Vector3(0, -0.05, 0.02))
			Kit.add(cap, Kit.ball(0.06), trim.darkened(0.1), Vector3(0.05, -0.05, 0.36))
			for side: float in [0.0, 1.0]:
				Kit.fin(cap, [Vector3(0.05, -0.05, 0.36), Vector3(0.02 + 0.16 * side, -0.2, 0.44), Vector3(-0.06 + 0.16 * side, -0.26, 0.42)], trim)
			for i in 9:
				var a: float = i * 2.39996
				Kit.add(cap, Kit.ball(0.02), Color(1, 1, 1), Vector3(sin(a) * (0.12 + i * 0.022), 0.19 - i * 0.016, cos(a) * (0.12 + i * 0.022) + 0.02))
		4:
			Kit.add(cap, Kit.lathe([Vector2(0.31, 0.03), Vector2(0.5, -0.12), Vector2(0.505, -0.09), Vector2(0.31, 0.07)], 28), coat.lightened(0.06), Vector3(0, 0.06, 0.02))
			Kit.add(cap, Kit.lathe([Vector2(0.32, 0.0), Vector2(0.27, 0.2), Vector2(0.24, 0.22), Vector2(0.01, 0.23)]), coat, Vector3(0, 0.07, 0.02))
			Kit.add(cap, Kit.ring(0.27, 0.33), trim, Vector3(0, 0.13, 0.02))
			# A spare lure, for emergencies.
			Kit.add(cap, Kit.ball(0.035), Color(0.95, 0.3, 0.25), Vector3(0.2, 0.16, -0.24), 0.2)
			Kit.add(cap, Kit.ball(0.02), Color(1.0, 0.95, 0.8), Vector3(0.24, 0.12, -0.22))
		5:
			Kit.add(cap, Kit.ball(0.37), coat.darkened(0.15), Vector3(0, 0.05, 0.03)).scale = Vector3(1.0, 0.45, 1.08)
			Kit.add(cap, Kit.ball(0.25), coat.darkened(0.3), Vector3(0, 0.0, -0.24)).scale = Vector3(1.0, 0.16, 0.8)
			Kit.add(cap, Kit.ball(0.03), trim, Vector3(0, 0.215, 0.03))
		_:
			cap.free()
			return Kit.make_hat(0, coat)
	return cap
