class_name GreenhouseBotany
## What can be grown in the propagation room: eight kinds of plant, each with a
## look for every stage, and for every kind of light it was raised in.
##
##   part(GreenhouseBotany.plant("slow_bell", GreenhouseBotany.FLOWERING, "red"), at)
##   Hands.of(player).take(GreenhouseBotany.packet("slow_bell"))

enum { SEED, SPROUT, YOUNG, BUDDING, FLOWERING, SEED_HEAD }

const STAGES: Array[String] = ["just sown", "sprouting", "young", "budding", "in flower", "gone to seed"]
## The lamp settings, which are also the forms a plant can take.
const FORMS: Array[String] = ["white", "red", "blue", "off"]
const FORM_WORDS: Dictionary[String, String] = {"white": "Daylight", "red": "Red lamp", "blue": "Blue lamp", "off": "No light"}
## How many times one packet can be sown.
const SOWINGS := 4
const VARIETIES := 3

const KINDS: Dictionary[String, Dictionary] = {
	"nightglass_poppy": {"title": "Nightglass poppy", "leaf": "56745a", "petal": "1a1848", "second": "524eae", "heart": "e2dc9a",
			"packet": "20263f", "gloss": 0.8, "sow": "Scatter. Do not cover. They like to see.",
			"note": "The petals are cold, and you can almost see through them."},
	"paper_lantern": {"title": "Paper lantern", "leaf": "4f7a38", "petal": "d9622a", "second": "f2a650", "heart": "f4ecd0",
			"packet": "7a2f1c", "gloss": 0.3, "sow": "Sow in pairs. One is always lonely.",
			"note": "The lanterns are empty. They rustle like someone folding a letter."},
	"slow_bell": {"title": "Slow bell", "leaf": "4a7a5c", "petal": "7f8fd6", "second": "c9cff4", "heart": "f0e6b0",
			"packet": "38527a", "gloss": 0.45, "sow": "Sow shallow. Rings about once a year.",
			"note": "One of the bells is still moving."},
	"widows_marigold": {"title": "Widow's marigold", "leaf": "47632f", "petal": "1d0710", "second": "a84c1c", "heart": "6a2418",
			"packet": "3a1520", "gloss": 0.35, "sow": "Sow after dark. Keep near a window.",
			"note": "It smells of oranges and a blown-out match."},
	"moon_bean": {"title": "Moon bean", "leaf": "3f6e4a", "petal": "dfe6f4", "second": "ffffff", "heart": "c4d870",
			"packet": "28444c", "gloss": 0.4, "sow": "One to a pot. Give it something to climb.",
			"note": "It has gone once around the cane since you looked."},
	"tin_rose": {"title": "Tin rose", "leaf": "6f8781", "petal": "9aa4ac", "second": "dce4e8", "heart": "b08a58",
			"packet": "59656b", "gloss": 0.85, "sow": "Plant deep. Will not rust.",
			"note": "Flick a petal and it rings."},
	"sleeping_fern": {"title": "Sleeping fern", "leaf": "4c8a4e", "petal": "b79ade", "second": "e4d6fa", "heart": "f6eecb",
			"packet": "2b4a33", "gloss": 0.35, "sow": "Dust it on the soil. Speak quietly.",
			"note": "The tips curl in when you come close. Ferns do not flower. This one does."},
	"nameless": {"title": "Unnamed plant", "leaf": "2f5a54", "petal": "f3efe4", "second": "ffffff", "heart": "120c10",
			"packet": "e6dfca", "gloss": 0.55, "sow": "",
			"note": "It was facing the other way a moment ago."},
}

static var _meshes: Dictionary[String, ArrayMesh] = {}
static var _pale: ShaderMaterial
static var _print: StandardMaterial3D

var _flora: Flora
var _stage := FLOWERING
var _form := "white"
var _tall := 1.0
var _wilt := 0.0
var _leaf: Color
var _petal: Color
var _second: Color
var _heart: Color


static func title(kind: String) -> String:
	return KINDS[kind].title


## A growing plant with its foot at the origin. The mesh is shared by every
## plant that looks the same.
static func plant(kind: String, stage: int, form := "white", variety := 0, dry := false) -> ArrayMesh:
	var key := "%s %d %s %d %s" % [kind, stage, form, variety % VARIETIES, dry]
	if not _meshes.has(key):
		var made := GreenhouseBotany.new(kind, stage, form, variety % VARIETIES, dry)
		made.call(StringName("_grow_" + kind))
		_meshes[key] = made._flora.mesh(_skin(kind, form if stage > SEED else "white"))
	return _meshes[key]


## A cut flower on its stem, with the cut end at the origin.
static func cutting(kind: String, form := "white") -> ArrayMesh:
	var key := "cut %s %s" % [kind, form]
	if not _meshes.has(key):
		var made := GreenhouseBotany.new(kind, FLOWERING, form, 0, false)
		made._cut(kind)
		_meshes[key] = made._flora.mesh(_skin(kind, form))
	return _meshes[key]


## A plant pressed flat, as printed on packets and cards. It stands on the
## origin in x and y, fits inside `room`, and faces +Z.
static func picture(kind: String, form: String, room: Vector2) -> ArrayMesh:
	var key := "print %s %s %s" % [kind, form, room]
	if _meshes.has(key):
		return _meshes[key]
	var arrays := plant(kind, FLOWERING, form).surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var bounds := AABB(points[0], Vector3.ZERO)
	for point: Vector3 in points:
		bounds = bounds.expand(point)
	var fit := minf(room.x / bounds.size.x, room.y / bounds.size.y)
	for i: int in points.size():
		var at := points[i] - Vector3(bounds.get_center().x, bounds.position.y, bounds.position.z)
		points[i] = Vector3(at.x * fit, at.y * fit, at.z / bounds.size.z * 0.0015)
		# Printed shading, like watercolor.
		var light := clampf(0.72 + 0.4 * normals[i].dot(Vector3(-0.4, 0.8, 0.45)), 0.5, 1.12)
		var paint := colors[i]
		colors[i] = Color(paint.r * light, paint.g * light, paint.b * light)
		normals[i] = Vector3(0, 0, 1)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	made.surface_set_material(0, _ink())
	_meshes[key] = made
	return made


## A packet of seeds to hold. F reads the back.
static func packet(kind: String, seeds := SOWINGS) -> Held:
	var about := KINDS[kind]
	var named := kind != "nameless"
	var held := Held.new(StringName("greenhouse_seed:" + kind), "%s seeds" % about.title if named else "Unmarked seeds", Vector3(0.085, 0.12, 0.012))
	held.data = {"seeds": seeds}
	held.add_child(packet_model(kind))
	held.pose = Transform3D(Basis.from_euler(Vector3(-0.25, -0.25, 0.06)), Vector3(0.19, -0.24, -0.42))
	held.verb = "Read"
	held.mass = 0.05
	held.on_use = func(player: Player) -> void:
		Sounds.play(player.camera, "page", Vector3(0, -0.1, -0.3), -12.0, 1.3)
		Captions.say(player, about.sow if named else "Nothing is printed on it. The seeds move a little.")
	return held


## A standing seed packet, 12 cm tall, facing +Z.
static func packet_model(kind: String) -> Node3D:
	var about := KINDS[kind]
	var root := Node3D.new()
	var ground := "#%s r0.8" % about.packet
	_piece(root, Blocks.rounded_mesh(Vector3(0.085, 0.12, 0.008), 0.003, ground), Vector3(0, 0.06, 0))
	_piece(root, Blocks.box_mesh(Vector3(0.087, 0.012, 0.0086), "#d8cfb4 r0.85"), Vector3(0, 0.1145, 0))
	if kind == "nameless":
		return root
	_piece(root, Blocks.box_mesh(Vector3(0.073, 0.07, 0.0004), "#efe7cf r0.85"), Vector3(0, 0.069, 0.0042))
	_piece(root, picture(kind, "white", Vector2(0.066, 0.062)), Vector3(0, 0.036, 0.0046))
	_line(root, about.title, 0.0092, Vector3(0, 0.0245, 0.0045), Color("efe7cf"), "serif_bold")
	_line(root, "VERDIGRIS BOTANICAL SOCIETY", 0.0036, Vector3(0, 0.0105, 0.0045), Color("d8c48c"), "serif")
	return root


## A cut flower to hold.
static func flower(kind: String, form: String) -> Held:
	var held := Held.new(StringName("greenhouse_flower:%s:%s" % [kind, form]), title(kind) if kind != "nameless" else "Unnamed flower", Vector3(0.1, 0.26, 0.1))
	held.data = {"kind": kind, "form": form}
	_piece(held, cutting(kind, form), Vector3.ZERO)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.35, 0.3, 0.12)), Vector3(0.18, -0.39, -0.46))
	held.verb = "Smell"
	held.mass = 0.03
	held.on_use = func(player: Player) -> void:
		Captions.say(player, _scent(kind, form))
	return held


static func _scent(kind: String, form: String) -> String:
	if form == "off":
		return "It smells of nothing at all. It is a little warm."
	return {
		"nightglass_poppy": "Cold water, and something sweet a long way off.",
		"paper_lantern": "Old books.",
		"slow_bell": "Rain on a stone step.",
		"widows_marigold": "Oranges and a blown-out match.",
		"moon_bean": "Clean sheets.",
		"tin_rose": "Coins. Then, just for a moment, roses.",
		"sleeping_fern": "It makes you yawn.",
		"nameless": "Your own house.",
	}[kind]


static func _piece(parent: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node


static func _line(parent: Node3D, text: String, height: float, at: Vector3, color: Color, font: String) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = Lettering.font(font)
	label.font_size = 64
	label.pixel_size = height / 64.0
	label.outline_size = 0
	label.modulate = color
	label.position = at
	label.shaded = true
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	parent.add_child(label)
	return label


static func _skin(kind: String, form: String) -> Material:
	if form != "off":
		return Flora.material(KINDS[kind].gloss)
	if _pale == null:
		_pale = ShaderMaterial.new()
		_pale.shader = load("res://game/props/greenhouse/pale.gdshader") as Shader
	return _pale


static func _ink() -> StandardMaterial3D:
	if _print == null:
		_print = StandardMaterial3D.new()
		_print.vertex_color_use_as_albedo = true
		_print.vertex_color_is_srgb = true
		_print.roughness = 0.9
		_print.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _print


func _init(kind: String, stage: int, form: String, variety: int, dry: bool) -> void:
	var about := KINDS[kind]
	_flora = Flora.new(kind.hash() % 1000 + variety * 17)
	_stage = stage
	_form = form
	_tall = {"white": 1.0, "red": 1.3, "blue": 0.66, "off": 1.08}[form]
	_wilt = 1.0 if dry else 0.0
	_leaf = Color(about.leaf)
	_petal = Color(about.petal)
	_second = Color(about.second)
	_heart = Color(about.heart)
	match form:
		"red": # Stretched toward the lamp, thin and a little yellow.
			_leaf = _leaf.lerp(Color("8a9a48"), 0.35)
			_petal = _petal.lerp(Color("c03848"), 0.18)
		"blue":
			_leaf = _leaf.lerp(Color("1f4a48"), 0.45)
			_petal = _petal.lerp(Color("4058b8"), 0.12)
		"off":
			_leaf = _leaf.lerp(Color("dfeee6"), 0.84)
			_petal = _petal.lerp(Color("eef2fa"), 0.76)
			_second = _second.lerp(Color("ffffff"), 0.8)
			_heart = _heart.lerp(Color("f4f0dc"), 0.6)
	if dry:
		_leaf = _leaf.lerp(Color("8a8258"), 0.3)


func _is_double() -> bool:
	return _form == "blue"


func _stem_color() -> Color:
	return _leaf.lerp(Color("a04a48"), 0.35) if _form == "red" else _leaf.darkened(0.12)


## A stem that leaves `from` toward `heading`, leaning by `lean` degrees at its
## end. `nod` bends the last part over. Returns a pose whose +Y runs on along it.
func _stalk(from: Vector3, heading: float, height: float, lean: float, thick := 0.003, nod := 0.0) -> Transform3D:
	var way := Basis(Vector3.UP, deg_to_rad(heading)) * Vector3.FORWARD
	var side := way.cross(Vector3.UP)
	var path: Array[Vector3] = [from]
	var at := from
	var tilt := 0.0
	const STEPS := 8
	for i: int in STEPS:
		var part := float(i + 1) / STEPS
		tilt = lean * part + (nod + _wilt * 70.0) * pow(part, 5.0)
		at += (Vector3.UP.rotated(side, -deg_to_rad(tilt))) * height / STEPS
		path.append(at)
	_flora.stem(path, thick, thick * 0.6, _stem_color(), 5, 0.5)
	var up := Vector3.UP.rotated(side, -deg_to_rad(tilt))
	return Transform3D(Basis(side, up, side.cross(up)).orthonormalized(), at)


## Leaves around one point.
func _rosette(at: Vector3, count: int, length: float, width: float, rise: float, droop: float, profile: Array[float], fold := 12.0, turn := 0.0) -> void:
	for i: int in count:
		var heading := turn + i * 137.5
		_flora.leaf(Flora.aim(at, heading, _flora.vary(rise, 7.0) - _wilt * 25.0), _flora.vary(length, length * 0.12), width,
				droop + _wilt * 45.0, _flora.shade(_leaf), Color(0, 0, 0, 0), profile, fold)


## The first two leaves of a seedling.
func _seed_leaves(height: float, count: int, length: float, width: float, profile: Array[float], color := Color(0, 0, 0, 0)) -> void:
	var top := _stalk(Vector3.ZERO, 20.0, height * _tall, 6.0, 0.0016)
	for i: int in count:
		_flora.leaf(Flora.aim(top.origin, i * 360.0 / count + 15.0, 24.0 - _wilt * 60.0), length, width, 28.0, color if color.a > 0.0 else _leaf.lightened(0.12), Color(0, 0, 0, 0), profile)


## Petals around a pose's +Y. `rise` is degrees above flat, `curl` how far each
## one bends back down.
func _petals(at: Transform3D, count: int, length: float, width: float, rise: float, curl: float, from: Color, to: Color,
		profile: Array[float] = [0.4, 0.9, 1.0, 0.75, 0.0], turn := 0.0, fold := 14.0) -> void:
	for i: int in count:
		var pose := at * Transform3D(Basis(Vector3.UP, TAU * i / count + deg_to_rad(turn)) * Basis(Vector3.RIGHT, deg_to_rad(rise)), Vector3.ZERO)
		_flora.leaf(pose, length, width, curl, from, to, profile, fold, 0.5)


# Nightglass poppy

func _grow_nightglass_poppy() -> void:
	const JAGGED: Array[float] = [0.18, 0.8, 0.45, 1.0, 0.5, 0.85, 0.3, 0.0]
	match _stage:
		SEED:
			for i: int in 14:
				_flora.blob(_scatter(0.045), Vector3.ONE * 0.0022, Color("28305c"), 3, 5)
		SPROUT:
			_seed_leaves(0.02, 2, 0.022, 0.004, [0.6, 1.0, 0.8, 0.0])
		_:
			var spread := 0.105 if _stage > YOUNG else 0.085
			_rosette(Vector3(0, 0.004, 0), 9, spread, 0.034, 38.0, 60.0, JAGGED)
			if _stage == YOUNG:
				return
			for i: int in 3:
				var heading := i * 120.0 + 30.0
				var height := (0.17 if _stage == BUDDING else 0.24) * _tall * (1.0 - i * 0.14)
				var top := _stalk(Vector3.ZERO, heading, height, 16.0, 0.0024, 110.0 if _stage == BUDDING else -4.0)
				_poppy_head(top)


func _poppy_head(at: Transform3D) -> void:
	match _stage:
		BUDDING:
			_petals(at, 2, 0.03, 0.026, 80.0, -30.0, _leaf, _petal, [0.5, 1.0, 0.8, 0.0], 0.0, 40.0)
			_flora.blob(at * Vector3(0, 0.012, 0), Vector3(0.0085, 0.012, 0.0085), _leaf)
		FLOWERING:
			const CUP: Array[float] = [0.3, 0.85, 1.0, 0.9, 0.35]
			_petals(at, 3, 0.052, 0.062, 30.0, -34.0, _petal, _second, CUP, 60.0)
			_petals(at, 3, 0.05, 0.056, 44.0, -34.0, _petal.darkened(0.1), _second, CUP)
			if _is_double():
				_petals(at, 6, 0.036, 0.03, 58.0, -20.0, _petal.lightened(0.1), _second, CUP, 30.0)
			_petals(at, 12, 0.017, 0.0025, 50.0, 10.0, _heart, _heart.lightened(0.3), [1.0, 0.5, 1.8])
			_flora.blob(at * Vector3(0, 0.008, 0), Vector3(0.006, 0.008, 0.006), _leaf.lightened(0.25))
		SEED_HEAD:
			_flora.blob(at * Vector3(0, 0.014, 0), Vector3(0.012, 0.015, 0.012), Color("8f9a78").lerp(_leaf, 0.3), 5, 8)
			_petals(at * Transform3D(Basis.IDENTITY, Vector3(0, 0.028, 0)), 9, 0.013, 0.007, 12.0, 24.0, Color("6a6048"), Color("a89868"), [0.7, 1.0, 0.4])


# Paper lantern

func _grow_paper_lantern() -> void:
	const HEART: Array[float] = [0.3, 0.95, 1.0, 0.72, 0.35, 0.0]
	match _stage:
		SEED:
			for i: int in 6:
				_flora.blob(_scatter(0.035), Vector3(0.005, 0.0015, 0.004), Color("d8a850"), 3, 6)
			return
		SPROUT:
			_seed_leaves(0.03, 2, 0.026, 0.016, HEART)
			return
	var height := ([0.0, 0.0, 0.14, 0.23, 0.29, 0.29][_stage] as float) * _tall
	var steps := 4 if _stage == YOUNG else 7
	for branch: int in (1 if _stage == YOUNG else 3):
		var heading := branch * 120.0 + 15.0
		var way := Basis(Vector3.UP, deg_to_rad(heading)) * Vector3.FORWARD
		var reach := 0.0 if _stage == YOUNG else 0.055
		var tall := height * (1.0 - branch * 0.16)
		var path: Array[Vector3] = []
		for i: int in steps + 1:
			var part := float(i) / steps
			path.append(Vector3(0, tall * part, 0) + way * reach * part + Vector3(sin(i * 2.6), 0, cos(i * 2.6)) * 0.003)
		_flora.stem(path, 0.0034, 0.0016, _stem_color(), 5, 0.4)
		for i: int in range(1, steps + 1):
			var at := path[i]
			var turn := heading + i * 137.5
			var size := lerpf(0.066, 0.034, float(i) / steps)
			var gone := _stage == SEED_HEAD
			if not gone or i % 3 == 0:
				_flora.leaf(Flora.aim(at, turn, 22.0 - _wilt * 50.0), size, size * 0.72, 46.0 + _wilt * 40.0,
						_flora.shade(_leaf.lerp(Color("a89050"), 0.7) if gone else _leaf), Color(0, 0, 0, 0), HEART)
			if _stage >= BUDDING and i >= 2 and i % 2 == branch % 2:
				var out := Basis(Vector3.UP, deg_to_rad(turn + 150.0)) * Vector3(0, 0, -0.02)
				_flora.stem([at, at + out + Vector3.UP * 0.006, at + out * 1.4 - Vector3.UP * 0.006], 0.001, 0.0008, _stem_color(), 4, 0.4)
				_lantern(at + out * 1.4 - Vector3.UP * 0.006, 1.0 - 0.06 * i)


func _lantern(at: Vector3, size: float) -> void:
	var down := Transform3D(Basis(Vector3.RIGHT, PI), at)
	match _stage:
		BUDDING:
			_petals(down, 5, 0.018 * size, 0.012, 48.0, -62.0, _leaf.lightened(0.2), _petal.lerp(_leaf, 0.5), [0.3, 1.0, 0.8, 0.0])
		FLOWERING:
			_petals(down, 6, 0.058 * size, 0.034 * size, 8.0, -164.0, _petal, _second, [0.25, 0.9, 1.0, 0.7, 0.0], 0.0, 20.0)
			if _is_double():
				_petals(Transform3D(down.basis, at - Vector3(0, 0.03 * size, 0)), 6, 0.034 * size, 0.018 * size, 10.0, -100.0, _second, _petal, [0.3, 0.9, 1.0, 0.7, 0.0], 30.0, 20.0)
		SEED_HEAD: # Only the veins are left, and the berry inside.
			_petals(down, 10, 0.058 * size, 0.0022, 8.0, -164.0, Color("b89c70"), Color("dcc8a0"), [1.0, 1.0, 1.0, 1.0, 0.6])
			_flora.blob(at - Vector3(0, 0.02 * size, 0), Vector3.ONE * 0.008, _petal, 5, 8)


# Slow bell

func _grow_slow_bell() -> void:
	const STRAP: Array[float] = [0.6, 0.9, 1.0, 0.7, 0.0]
	match _stage:
		SEED:
			for i: int in 9:
				_flora.leaf(Flora.aim(_scatter(0.035), i * 77.0, 4.0), 0.007, 0.002, 0.0, Color("b8b8b0"), Color("8a8a84"), [0.4, 1.0, 0.0])
			return
		SPROUT:
			for i: int in 3:
				_flora.leaf(Flora.aim(_scatter(0.008), i * 120.0, 78.0 - _wilt * 50.0), 0.045 * _tall, 0.005, 20.0 + _wilt * 60.0, _leaf.lightened(0.1), Color(0, 0, 0, 0), STRAP, 30.0)
			return
	_rosette(Vector3.ZERO, 10, 0.13 if _stage > YOUNG else 0.1, 0.017, 66.0, 74.0, STRAP, 28.0)
	if _stage == YOUNG:
		return
	for branch: int in 2:
		var way := Basis(Vector3.UP, deg_to_rad(branch * 170.0 + 100.0)) * Vector3.FORWARD
		var height := (0.21 if _stage == BUDDING else 0.29) * _tall * (1.0 - branch * 0.2)
		var path: Array[Vector3] = []
		for i: int in 11:
			var part := i / 10.0
			path.append(way * 0.13 * part * part + Vector3.UP * height * (sin(part * PI * 0.62) - _wilt * 0.3 * part * part))
		_flora.stem(path, 0.0028, 0.0012, _stem_color(), 5, 0.6)
		for i: int in range(4, 11):
			var out := way.cross(Vector3.UP) * (0.012 if i % 2 == 0 else -0.012) + way * 0.004
			var tip := path[i] + out - Vector3.UP * 0.008
			_flora.stem([path[i], path[i] + out * 0.7 + Vector3.UP * 0.003, tip], 0.0009, 0.0007, _stem_color(), 4, 0.6)
			_bell(tip, lerpf(1.1, 0.5, (i - 4) / 6.0))


func _bell(at: Vector3, size: float) -> void:
	var down := Transform3D(Basis(Vector3.RIGHT, PI), at)
	match _stage:
		BUDDING:
			_flora.blob(at - Vector3(0, 0.006 * size, 0), Vector3(0.0042, 0.009, 0.0042) * size, _petal.lerp(_leaf, 0.35))
		FLOWERING:
			var shape: Array[float] = [0.45, 0.8, 0.9, 1.0, 0.0]
			_petals(down, 5, 0.033 * size, 0.022 * size, 58.0, -34.0, _petal, _petal, shape, 0.0, 8.0)
			_petals(Transform3D(down.basis, at - Vector3(0, 0.021 * size, 0)), 5, 0.017 * size, 0.012 * size, 56.0, 60.0, _petal, _second, [0.9, 1.0, 0.0], 0.0, 8.0)
			if _is_double():
				_petals(down, 5, 0.043 * size, 0.013 * size, 76.0, 10.0, _second, _petal, shape, 36.0, 8.0)
			_flora.stem([at, at - Vector3(0, 0.034 * size, 0)], 0.0008, 0.0016, _heart, 4, 0.5)
		SEED_HEAD:
			_petals(down, 5, 0.018 * size, 0.011 * size, 62.0, -60.0, Color("a08a60"), Color("c8b488"), [0.5, 1.0, 0.7, 0.0])


# Widow's marigold

func _grow_widows_marigold() -> void:
	match _stage:
		SEED:
			for i: int in 10:
				_flora.leaf(Flora.aim(_scatter(0.04), i * 63.0, 6.0), 0.012, 0.0016, 0.0, Color("120c0c"), Color("d8c8a0"), [0.8, 1.0, 0.4])
			return
		SPROUT:
			_seed_leaves(0.022, 2, 0.02, 0.006, [0.4, 0.8, 1.0, 0.0])
			_seed_leaves(0.034, 4, 0.016, 0.003, [0.6, 1.0, 0.0])
			return
	var height := ([0.0, 0.0, 0.08, 0.14, 0.2, 0.2][_stage] as float) * _tall
	var dying := _leaf.lerp(Color("8a7a40"), 0.6) if _stage == SEED_HEAD else _leaf
	for i: int in (6 if _stage == YOUNG else 9):
		var from := Vector3(0, height * (0.1 + 0.075 * i), 0)
		_flora.frond(Flora.aim(from, i * 137.5, 34.0 - _wilt * 40.0), 0.082, 40.0 + _wilt * 40.0, 5, 0.026, 0.008, dying, 50.0, 20.0, 0.0016)
	var stems := 1 if _stage == YOUNG else 4
	for i: int in stems:
		var top := _stalk(Vector3.ZERO, i * 137.5 + 40.0, height * (1.0 - i * 0.12), 8.0 + i * 13.0, 0.003)
		if _stage > YOUNG:
			_pompon(top, 1.0 - i * 0.07)


func _pompon(at: Transform3D, size: float) -> void:
	const RUFFLE: Array[float] = [0.4, 1.0, 0.75]
	match _stage:
		BUDDING:
			_petals(at, 7, 0.02 * size, 0.009, 78.0, -40.0, _leaf, _leaf.lightened(0.1), [0.8, 1.0, 0.0])
			_flora.blob(at * Vector3(0, 0.015, 0), Vector3(0.006, 0.008, 0.006), _second.lerp(_petal, 0.5))
		FLOWERING:
			var layers := 5 if _is_double() else 4
			for layer: int in layers:
				var part := float(layer) / (layers - 1)
				var lift := Transform3D(at.basis, at * Vector3(0, 0.006 + part * 0.008, 0))
				_petals(lift, 12 - layer * 2, lerpf(0.036, 0.015, part) * size, 0.017 * size, lerpf(4.0, 74.0, part), lerpf(16.0, -10.0, part), _petal, _second, RUFFLE, layer * 17.0)
			_flora.blob(at * Vector3(0, 0.002, 0), Vector3(0.008, 0.008, 0.008) * size, _leaf)
		SEED_HEAD:
			_flora.blob(at * Vector3(0, 0.006, 0), Vector3(0.008, 0.011, 0.008), Color("8a7448"))
			_petals(at * Transform3D(Basis.IDENTITY, Vector3(0, 0.01, 0)), 14, 0.017, 0.0018, 70.0, 20.0, Color("1c1210"), Color("c8b080"), [0.8, 1.0, 0.5])


# Moon bean

func _grow_moon_bean() -> void:
	const HEART: Array[float] = [0.5, 1.0, 0.85, 0.45, 0.0]
	match _stage:
		SEED:
			_flora.blob(Vector3(0, 0.004, 0), Vector3(0.011, 0.006, 0.007), Color("eef0f6"), 6, 10)
			_flora.blob(Vector3(0, 0.0055, 0.0055), Vector3(0.003, 0.0025, 0.0025), Color("40485c"))
			return
		SPROUT:
			var top := _stalk(Vector3.ZERO, 0.0, 0.05 * _tall, 10.0, 0.0028, 60.0)
			_petals(top, 2, 0.026, 0.02, 40.0, 10.0, _leaf.lightened(0.15), _leaf.lightened(0.2), HEART)
			return
	var cane := 0.31 * _tall + 0.015
	_flora.stem([Vector3.ZERO, Vector3(0, cane, 0)], 0.0036, 0.003, Color("8a6a40"), 6)
	var height := ([0.0, 0.0, 0.14, 0.24, 0.3, 0.3][_stage] as float) * _tall
	var turns := 3.2
	var steps := 26
	var path: Array[Vector3] = [Vector3(0.012, 0, 0.004)]
	for i: int in range(1, steps + 1):
		var part := float(i) / steps
		var angle := part * turns * TAU * height / 0.3 / maxf(_tall, 0.8)
		path.append(Vector3(cos(angle) * 0.0075, height * part, sin(angle) * 0.0075))
	_flora.stem(path, 0.0024, 0.0013, _stem_color(), 5)
	var node := 0
	for i: int in range(3, steps + 1, 4):
		node += 1
		var heading := node * 137.5
		var way := Basis(Vector3.UP, deg_to_rad(heading)) * Vector3.FORWARD
		var hub := path[i] + way * 0.026 + Vector3.UP * (0.012 - _wilt * 0.02)
		_flora.stem([path[i], hub], 0.0012, 0.0009, _stem_color(), 4)
		for leaflet: int in 3:
			_flora.leaf(Flora.aim(hub, heading + (leaflet - 1) * 78.0, 12.0 - _wilt * 50.0), 0.044, 0.032, 42.0 + _wilt * 30.0, _flora.shade(_leaf), Color(0, 0, 0, 0), HEART)
		if _stage >= BUDDING and node >= 2:
			var out := Basis(Vector3.UP, deg_to_rad(heading + 180.0))
			var tip := path[i] + out * Vector3(0, 0.01, -0.03)
			_flora.stem([path[i], tip], 0.0011, 0.0009, _stem_color(), 4)
			_moon(Transform3D(out * Basis(Vector3.RIGHT, deg_to_rad(-68.0)), tip), 1.0 - 0.07 * node)


func _moon(at: Transform3D, size: float) -> void:
	match _stage:
		BUDDING:
			_petals(at, 5, 0.03 * size, 0.009, 84.0, -12.0, _petal.lerp(_leaf, 0.3), _petal, [0.5, 0.8, 1.0, 0.0], 0.0, 30.0)
		FLOWERING:
			_petals(at, 6, 0.034 * size, 0.04 * size, 12.0, 14.0, _petal, _second, [0.2, 0.7, 1.0, 1.0, 0.55])
			if _is_double():
				_petals(at, 6, 0.022 * size, 0.022 * size, 40.0, 10.0, _petal, _second, [0.3, 0.9, 1.0, 0.4], 30.0)
			_petals(at * Transform3D(Basis.IDENTITY, Vector3(0, 0.0045, 0)), 6, 0.013 * size, 0.003, 8.0, 8.0, _heart, _petal, [1.0, 0.8, 0.0])
			_flora.blob(at * Vector3(0, 0.003, 0), Vector3.ONE * 0.0035, _heart)
		SEED_HEAD: # Pods like thin moons.
			for side: float in [-1.0, 1.0]:
				var path: Array[Vector3] = []
				for i: int in 7:
					var angle := side * i / 6.0 * 1.35
					path.append(at.origin + Vector3(0, -0.036, 0) + at.basis.x * sin(angle) * 0.028 + Vector3(0, 0.028 - cos(angle) * 0.028, 0) + at.basis.y * 0.004)
				_flora.stem(path, 0.0052 * size, 0.0006, Color("d8dcc8").lerp(_petal, 0.4), 6)


# Tin rose

func _grow_tin_rose() -> void:
	const OVAL: Array[float] = [0.3, 0.95, 1.0, 0.6, 0.0]
	match _stage:
		SEED:
			_flora.blob(Vector3(0, 0.004, 0), Vector3.ONE * 0.005, Color("c8d0d4"), 6, 10)
			return
		SPROUT:
			_seed_leaves(0.024, 2, 0.017, 0.012, OVAL)
			return
	var height := ([0.0, 0.0, 0.12, 0.2, 0.25, 0.25][_stage] as float) * _tall
	for branch: int in (2 if _stage == YOUNG else 3):
		var heading := branch * 125.0 + 20.0
		var lean := 8.0 + branch * 11.0
		var tall := height * (1.0 - branch * 0.17)
		var top := _stalk(Vector3.ZERO, heading, tall, lean, 0.0038)
		for i: int in 5:
			# Follow the stem as `_stalk` bends it.
			var part := 0.24 + i * 0.16
			var foot := Transform3D.IDENTITY.looking_at(Basis(Vector3.UP, deg_to_rad(heading)) * Vector3.FORWARD).basis * Vector3(0, tall * part, -tall * tan(deg_to_rad(lean)) * part * part * 0.5)
			var turn := i * 137.5 + branch * 40.0
			_flora.leaf(Flora.aim(foot, turn + 60.0, 20.0), 0.007, 0.003, 20.0, Color("8a5a50"), Color("c0a090"), [1.0, 0.4, 0.0])
			var pose := Flora.aim(foot, turn, 24.0 - _wilt * 45.0)
			var tip := pose * Vector3(0, 0, -0.03)
			_flora.stem([foot, tip], 0.0011, 0.0009, _stem_color(), 4)
			for leaflet: int in 3:
				_flora.leaf(Flora.aim(tip, turn + (leaflet - 1) * 72.0, 12.0 - _wilt * 40.0), 0.031, 0.02, 34.0, _flora.shade(_leaf), _leaf.lightened(0.25), OVAL, 20.0)
		if _stage > YOUNG:
			_rose(top, 1.0 - branch * 0.1)


func _rose(at: Transform3D, size: float) -> void:
	match _stage:
		BUDDING:
			_petals(at, 3, 0.024 * size, 0.018, 84.0, -14.0, _petal, _second, [0.5, 1.0, 0.7, 0.0], 0.0, 34.0)
			_petals(at, 5, 0.018 * size, 0.005, 76.0, 20.0, _leaf, _leaf.lightened(0.1), [1.0, 0.8, 0.0])
		FLOWERING:
			var count := 24 if _is_double() else 16
			for i: int in count:
				var part := float(i) / (count - 1)
				var turn := at * Transform3D(Basis(Vector3.UP, i * 2.399) * Basis(Vector3.RIGHT, deg_to_rad(lerpf(86.0, 16.0, part))), Vector3(0, 0.006 * (1.0 - part), 0))
				_flora.leaf(turn, lerpf(0.02, 0.036, part) * size, lerpf(0.015, 0.038, part) * size, lerpf(-24.0, 26.0, part),
						_petal.darkened(0.45 * (1.0 - part)), _second, [0.5, 0.95, 1.0, 0.55], 14.0, 0.2)
			_petals(at, 5, 0.022, 0.006, 8.0, 40.0, _leaf, _leaf, [1.0, 0.8, 0.0])
		SEED_HEAD:
			_flora.blob(at * Vector3(0, 0.01, 0), Vector3(0.0095, 0.011, 0.0095), Color("8fa0b4").lerp(_petal, 0.3), 6, 10)
			_petals(at * Transform3D(Basis.IDENTITY, Vector3(0, 0.019, 0)), 5, 0.014, 0.003, 40.0, 40.0, _heart, _heart.lightened(0.2), [1.0, 0.8, 0.0])


# Sleeping fern

func _grow_sleeping_fern() -> void:
	match _stage:
		SEED:
			for i: int in 40:
				_flora.blob(_scatter(0.045), Vector3(0.002, 0.0008, 0.002), Color("8a6838"), 2, 4)
		SPROUT:
			for i: int in 3:
				_crozier(i * 120.0, 0.028 * _tall, 0.005, 0.0016)
		YOUNG:
			for i: int in 6:
				_crozier(i * 60.0, _flora.vary(0.085, 0.02) * _tall, 0.012, 0.0024)
		_:
			var count := 7
			for i: int in count:
				var rise := 74.0 - (i % 2) * 16.0
				var droop := 62.0
				var length := 0.2 * _tall
				var pairs := 10
				var paint := _leaf
				if _stage == BUDDING:
					length = 0.15 * _tall
					droop = 200.0 # The tips are still rolled up.
				elif _stage == SEED_HEAD: # Asleep, with gold dust under the leaves.
					droop = 128.0
					paint = _leaf.lerp(Color("a8843c"), 0.55)
				var pose := Flora.aim(Vector3.ZERO, i * 360.0 / count, rise - _wilt * 25.0)
				_flora.frond(pose, length, droop + _wilt * 40.0, pairs, 0.032, 0.0095, paint, 62.0, 24.0, 0.0018)
				if _stage == FLOWERING:
					_fern_bells(pose, length, droop + _wilt * 40.0, pairs)


## A young frond still rolled up like the end of a violin.
func _crozier(heading: float, height: float, curl: float, thick: float) -> void:
	var way := Basis(Vector3.UP, deg_to_rad(heading)) * Vector3.FORWARD
	var path: Array[Vector3] = []
	for i: int in 6:
		var part := i / 6.0
		path.append(way * height * 0.35 * part * part + Vector3.UP * height * part * (1.0 - _wilt * 0.35))
	var top := path[-1] - way * curl
	for i: int in 15:
		var part := i / 14.0
		var angle := part * TAU * 1.6
		var size := curl * (1.0 - part * 0.8)
		path.append(top + way * cos(angle) * size + Vector3.UP * sin(angle) * size + Vector3.UP * height * 0.1)
	_flora.stem(path, thick, thick * 0.7, _leaf.lerp(Color("8a6a40"), 0.2), 5, 0.3, _leaf.lightened(0.2))


func _fern_bells(start: Transform3D, length: float, droop: float, pairs: int) -> void:
	var pose := start
	for i: int in pairs:
		pose = pose * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-droop / pairs)), Vector3(0, 0, -length / pairs))
		if i >= 4 and i % (1 if _is_double() else 2) == 0:
			var at := pose.origin - Vector3.UP * 0.009
			_flora.stem([pose.origin, at], 0.0006, 0.0006, _heart, 3, 0.6)
			_petals(Transform3D(Basis(Vector3.RIGHT, PI), at), 4, 0.015, 0.0095, 58.0, 10.0, _petal, _second, [0.5, 1.0, 0.0])


# The one with no name. Everything about it is exact.

func _grow_nameless() -> void:
	const BLADE: Array[float] = [0.25, 0.8, 1.0, 0.8, 0.0]
	match _stage:
		SEED: # A single black bead, never quite where it was put.
			_flora.blob(Vector3(0.004, 0.005, 0.002), Vector3.ONE * 0.006, Color("0e0a10"), 8, 14)
			return
		SPROUT: # One leaf, straight up.
			_flora.leaf(Flora.aim(Vector3.ZERO, 180.0, 90.0 - _wilt * 40.0), 0.045 * _tall, 0.012, 0.0, _leaf, _leaf, BLADE, 30.0)
			return
	var height := ([0.0, 0.0, 0.12, 0.22, 0.29, 0.29][_stage] as float) * _tall
	var bend := _wilt * 0.03
	var path: Array[Vector3] = []
	for i: int in 9:
		path.append(Vector3(0, height * i / 8.0, bend * pow(i / 8.0, 3.0)))
	_flora.stem(path, 0.0036, 0.0026, Color("241c26") if _form != "off" else _leaf, 6, 0.1)
	for ring: int in (3 if _stage == YOUNG else 4):
		for i: int in 3:
			_flora.leaf(Flora.aim(Vector3(0, height * (0.12 + ring * 0.19), 0), i * 120.0 + ring * 60.0, 22.0 - _wilt * 40.0),
					0.078 - ring * 0.013, 0.021 - ring * 0.003, 30.0 + _wilt * 40.0, _leaf, _leaf.lightened(0.1), BLADE, 18.0, 0.2)
	if _stage > YOUNG:
		_eye(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(72.0)), path[-1]))


func _eye(at: Transform3D) -> void:
	match _stage:
		BUDDING:
			_petals(at, 2, 0.034, 0.03, 66.0, -50.0, _leaf, Color("241c26"), [0.4, 1.0, 0.7, 0.0], 90.0, 30.0)
		FLOWERING:
			_petals(at, 13, 0.056, 0.012, 14.0, 22.0, _petal, _second, [0.5, 0.9, 1.0, 0.7, 0.0], 0.0, 22.0)
			if _is_double():
				_petals(at, 13, 0.038, 0.01, 34.0, 20.0, _petal, _second, [0.5, 0.9, 1.0, 0.7, 0.0], 13.8, 22.0)
			_flora.blob(at * Vector3(0, 0.004, 0), Vector3(0.012, 0.012, 0.0075), _heart, 7, 14)
			_flora.blob(at * Vector3(0, 0.0125, 0), Vector3.ONE * 0.0026, Color("c02838") if _form != "off" else Color("ffffff"), 5, 8)
		SEED_HEAD: # Shut.
			_flora.blob(at * Vector3(0, 0.006, 0), Vector3(0.017, 0.017, 0.012), Color("1a141c"), 8, 14)
			_flora.stem([at * Vector3(-0.016, 0.0225, 0), at * Vector3(0, 0.0238, 0), at * Vector3(0.016, 0.0225, 0)], 0.0008, 0.0008, Color("8a7a50"), 4)


func _cut(kind: String) -> void:
	const LENGTH := 0.27
	match kind:
		"nightglass_poppy":
			_poppy_head(_stalk(Vector3.ZERO, 200.0, LENGTH, 10.0, 0.0024))
		"widows_marigold":
			_pompon(_stalk(Vector3.ZERO, 200.0, LENGTH, 10.0, 0.003), 1.15)
			_flora.frond(Flora.aim(Vector3(0, 0.1, 0.002), 60.0, 40.0), 0.06, 40.0, 5, 0.022, 0.007, _leaf, 50.0, 20.0, 0.0014)
		"tin_rose":
			_rose(_stalk(Vector3.ZERO, 200.0, LENGTH, 8.0, 0.0034), 1.15)
			for i: int in 3:
				_flora.leaf(Flora.aim(Vector3(0.002, 0.13 + i * 0.03, 0.005), i * 137.5, 30.0), 0.04, 0.024, 34.0, _leaf, _leaf.lightened(0.25), [0.3, 0.95, 1.0, 0.6, 0.0], 20.0)
		"paper_lantern", "slow_bell", "moon_bean":
			var path: Array[Vector3] = []
			for i: int in 9:
				var part := i / 8.0
				path.append(Vector3(0, LENGTH * 1.15 * sin(part * PI * 0.56), 0.075 * part * part))
			_flora.stem(path, 0.0026, 0.0012, _stem_color(), 5, 0.4)
			for i: int in 4:
				var on := path[4 + i]
				var side := Vector3(0.014 if i % 2 == 0 else -0.014, 0.002, 0.004)
				_flora.stem([on, on + side], 0.0009, 0.0008, _stem_color(), 4)
				match kind:
					"paper_lantern":
						_lantern(on + side, 0.85 - i * 0.08)
					"slow_bell":
						_bell(on + side, 1.1 - i * 0.14)
					"moon_bean":
						_moon(Transform3D(Basis(Vector3.UP, side.x * 40.0) * Basis(Vector3.RIGHT, 1.1), on + side), 0.95 - i * 0.1)
			if kind != "slow_bell":
				_rosette(path[3], 3, 0.045, 0.03, 20.0, 40.0, [0.4, 1.0, 0.85, 0.45, 0.0])
		"sleeping_fern":
			var pose := Flora.aim(Vector3.ZERO, 180.0, 86.0)
			_flora.frond(pose, LENGTH * 1.2, 70.0, 12, 0.034, 0.01, _leaf, 62.0, 24.0, 0.002)
			_fern_bells(pose, LENGTH * 1.2, 70.0, 12)
		"nameless":
			_flora.stem([Vector3.ZERO, Vector3(0, LENGTH, 0)], 0.0034, 0.0026, Color("241c26") if _form != "off" else _leaf, 6)
			for i: int in 3:
				_flora.leaf(Flora.aim(Vector3(0, LENGTH * 0.5, 0), i * 120.0, 24.0), 0.05, 0.015, 30.0, _leaf, _leaf.lightened(0.1), [0.25, 0.8, 1.0, 0.8, 0.0], 18.0)
			_eye(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(66.0)), Vector3(0, LENGTH, 0)))


func _scatter(reach: float) -> Vector3:
	var angle := _flora.random.randf() * TAU
	var far := sqrt(_flora.random.randf()) * reach
	return Vector3(cos(angle) * far, 0.001, sin(angle) * far)
