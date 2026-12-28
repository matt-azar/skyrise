class_name FreightThings
## Everything that people leave behind, as small meshes. Each stands on its
## origin with its front to +Z, and its long side along X. Their shapes are made
## by tools/assets/freight_finds.py.

const MODELS := "res://art/models/freight_finds/things.tres"
const WOOL: Array[String] = ["#2b2a2a", "#5a4636", "#3c4a58", "#6b2f2a", "#46543c", "#8a7a5c"]
const HIDE: Array[String] = ["#5b3420", "#2a2320", "#7a5230", "#3a2a2c", "#8c6a44"]
const PAINT: Array[String] = ["#a63a2c", "#2f5d7c", "#3f6b4a", "#c39a3a", "#d8d0bc", "#6b4a6e"]
const METALS: Array[String] = ["#b08a3c", "#a9abad", "#7a5a34"]
## The room each takes on a shelf. The shelves are laid out by these, and saves
## name things by their place, so a new shape keeps the numbers here.
const ROOM: Dictionary[String, AABB] = {
	"umbrella": AABB(Vector3(-0.48, 0, -0.045), Vector3(0.947579, 0.09, 0.128524)),
	"cane": AABB(Vector3(-0.455, 0.000742, -0.013), Vector3(0.893132, 0.022516, 0.130631)),
	"crutch": AABB(Vector3(-0.600719, 0, -0.1), Vector3(1.165719, 0.05, 0.2)),
	"fedora": AABB(Vector3(-0.165738, 0, -0.17), Vector3(0.331476, 0.125, 0.34)),
	"bowler": AABB(Vector3(-0.141365, 0.01, -0.145), Vector3(0.28273, 0.127, 0.29)),
	"boater": AABB(Vector3(-0.16, 0, -0.16), Vector3(0.32, 0.09, 0.32)),
	"cap": AABB(Vector3(-0.109371, -0.02, -0.12), Vector3(0.218742, 0.13, 0.310155)),
	"hat_box": AABB(Vector3(-0.176, 0, -0.176), Vector3(0.352, 0.275229, 0.352)),
	"glove": AABB(Vector3(-0.05, -0.002419, -0.060907), Vector3(0.125, 0.2086, 0.085907)),
	"scarf": AABB(Vector3(-0.15, 0, -0.1), Vector3(0.3, 0.088, 0.24)),
	"shoe": AABB(Vector3(-0.1045, 0, -0.135), Vector3(0.209, 0.103, 0.28)),
	"one_shoe": AABB(Vector3(-0.0425, 0, -0.135), Vector3(0.085, 0.103, 0.28)),
	"bowling_shoe": AABB(Vector3(-0.0425, 0, -0.145), Vector3(0.085, 0.103, 0.29)),
	"boot": AABB(Vector3(-0.128, 0, -0.135), Vector3(0.256, 0.27, 0.28)),
	"roller_skate": AABB(Vector3(-0.046, 0, -0.135), Vector3(0.092, 0.153, 0.28)),
	"handbag": AABB(Vector3(-0.14, 0, -0.045), Vector3(0.28, 0.327608, 0.09)),
	"wallet": AABB(Vector3(-0.06, 0, -0.0475), Vector3(0.12, 0.031005, 0.095)),
	"spectacles": AABB(Vector3(-0.064, 0.003585, -0.076414), Vector3(0.128, 0.052764, 0.123089)),
	"dentures": AABB(Vector3(-0.04, 0, -0.04), Vector3(0.08, 0.09, 0.08)),
	"ear_trumpet": AABB(Vector3(-0.12, -0.005, -0.07), Vector3(0.27, 0.14, 0.14)),
	"suitcase": AABB(Vector3(-0.263, -0.001, -0.089), Vector3(0.526, 0.404243, 0.178)),
	"briefcase": AABB(Vector3(-0.203, -0.001, -0.045), Vector3(0.406, 0.324242, 0.09)),
	"trunk": AABB(Vector3(-0.415, 0, -0.235), Vector3(0.83, 0.458, 0.477)),
	"violin_case": AABB(Vector3(-0.38, 0, -0.11), Vector3(0.76, 0.12, 0.237911)),
	"cello_case": AABB(Vector3(-0.24, 0.02, -0.12), Vector3(0.48, 1.25, 0.289145)),
	"carton": AABB(Vector3(-0.2105, 0, -0.171), Vector3(0.421, 0.282, 0.342)),
	"sewing_box": AABB(Vector3(-0.155, 0, -0.105), Vector3(0.31, 0.182, 0.21)),
	"books": AABB(Vector3(-0.122994, 0, -0.094069), Vector3(0.250747, 0.154, 0.188138)),
	"book": AABB(Vector3(-0.075, 0.002617, -0.034492), Vector3(0.1535, 0.222766, 0.068984)),
	"letters": AABB(Vector3(-0.113569, 0, -0.062539), Vector3(0.227138, 0.042, 0.125078)),
	"ticket": AABB(Vector3(-0.08, 0, -0.03), Vector3(0.16, 0.060165, 0.06)),
	"picture": AABB(Vector3(-0.13, 0.004897, -0.045493), Vector3(0.26, 0.318206, 0.090986)),
	"film_can": AABB(Vector3(-0.13, 0, -0.13), Vector3(0.272, 0.093, 0.26)),
	"alarm_clock": AABB(Vector3(-0.055532, -0.001047, -0.023776), Vector3(0.111064, 0.157946, 0.050776)),
	"mantel_clock": AABB(Vector3(-0.2, 0, -0.055), Vector3(0.4, 0.21, 0.124)),
	"birdcage": AABB(Vector3(-0.165738, 0, -0.17), Vector3(0.331476, 0.409236, 0.34)),
	"lamp": AABB(Vector3(-0.13649, 0, -0.14), Vector3(0.27298, 0.38, 0.28)),
	"kettle": AABB(Vector3(-0.092618, 0, -0.095), Vector3(0.252272, 0.19567, 0.19)),
	"teapot": AABB(Vector3(-0.12067, 0, -0.07312), Vector3(0.25023, 0.154, 0.14624)),
	"vase": AABB(Vector3(-0.07312, 0, -0.075), Vector3(0.14624, 0.26, 0.15)),
	"candlestick": AABB(Vector3(-0.119455, 0, -0.052), Vector3(0.23891, 0.27, 0.104)),
	"thermos": AABB(Vector3(-0.047, 0, -0.047), Vector3(0.094, 0.31, 0.094)),
	"plant": AABB(Vector3(-0.130213, 0, -0.128917), Vector3(0.258116, 0.324895, 0.259776)),
	"teacup": AABB(Vector3(-0.075, 0, -0.075), Vector3(0.15, 0.06, 0.15)),
	"typewriter": AABB(Vector3(-0.18, 0, -0.17), Vector3(0.36, 0.278163, 0.32)),
	"radio": AABB(Vector3(-0.15, 0, -0.08), Vector3(0.3, 0.23, 0.18)),
	"telephone": AABB(Vector3(-0.128, 0, -0.075), Vector3(0.256, 0.152031, 0.159)),
	"camera": AABB(Vector3(-0.103038, 0, -0.026), Vector3(0.206142, 0.095, 0.129928)),
	"binoculars": AABB(Vector3(-0.074336, 0, -0.034), Vector3(0.148672, 0.14, 0.068)),
	"opera_glasses": AABB(Vector3(-0.074336, 0, -0.034), Vector3(0.148672, 0.14, 0.068)),
	"spool": AABB(Vector3(-0.06, 0, -0.06), Vector3(0.12, 0.1, 0.12)),
	"bear": AABB(Vector3(-0.116242, 0, -0.065), Vector3(0.232484, 0.307, 0.2)),
	"doll": AABB(Vector3(-0.079361, 0, -0.075), Vector3(0.158722, 0.28, 0.15)),
	"ball": AABB(Vector3(-0.0985, 0, -0.1), Vector3(0.197, 0.2, 0.2)),
	"boat": AABB(Vector3(-0.2, 0, -0.035), Vector3(0.4, 0.36, 0.07)),
	"top": AABB(Vector3(-0.101259, 0.004, -0.08), Vector3(0.152493, 0.155049, 0.16)),
	"racket": AABB(Vector3(-0.33, -0.000364, -0.123663), Vector3(0.613663, 0.024728, 0.247326)),
	"bowling_ball": AABB(Vector3(-0.106852, 0, -0.1085), Vector3(0.213704, 0.217, 0.217)),
	"bowling_pin": AABB(Vector3(-0.058496, 0, -0.06), Vector3(0.116992, 0.381, 0.12)),
	"trophy": AABB(Vector3(-0.104096, 0, -0.065), Vector3(0.208192, 0.27, 0.13)),
	"snow_globe": AABB(Vector3(-0.045, 0, -0.045), Vector3(0.09, 0.112, 0.09)),
	"music_box": AABB(Vector3(-0.08, 0, -0.070031), Vector3(0.16, 0.165679, 0.125031)),
	"trumpet": AABB(Vector3(-0.236657, 0, -0.06), Vector3(0.536657, 0.12, 0.12)),
	"drum": AABB(Vector3(-0.169243, 0, -0.171854), Vector3(0.338486, 0.160706, 0.343708)),
	"accordion": AABB(Vector3(-0.185, 0, -0.075), Vector3(0.374, 0.28, 0.15)),
	"bell": AABB(Vector3(-0.055, 0, -0.055), Vector3(0.11, 0.17, 0.11)),
	"bone": AABB(Vector3(-0.244122, 0.004, -0.048777), Vector3(0.488244, 0.06, 0.100277)),
	"skull": AABB(Vector3(-0.10678, 0.006197, -0.1), Vector3(0.214653, 0.218779, 0.267847)),
	"shell": AABB(Vector3(-0.07, 0.009222, -0.06), Vector3(0.157569, 0.112393, 0.12)),
	"hotel_key": AABB(Vector3(-0.108, -0.000799, 0.003351), Vector3(0.208, 0.091598, 0.035649)),
	"keys": AABB(Vector3(-0.033564, 0.002, -0.095336), Vector3(0.136771, 0.008, 0.179789)),
	"brick": AABB(Vector3(-0.105, 0, -0.05), Vector3(0.21, 0.065, 0.1)),
	"nothing": AABB(Vector3(-0.12, 0, -0.08), Vector3(0.24, 0.012, 0.16)),
	"umbrella_open": AABB(Vector3(-0.5, -0.049496, -0.5), Vector3(1, 0.869496, 1)),
}

static var _made: Dictionary[String, FreightMesh] = {}
static var _meshes: Dictionary[String, ArrayMesh] = {}
static var _models: FreightModels
static var _lock := Mutex.new() # Shelves are drawn on several threads.


## Reads the shapes, which can be done on the reading thread.
static func models() -> FreightModels:
	if _models == null:
		_models = load(MODELS) as FreightModels
	return _models


static func room(kind: String) -> AABB:
	return ROOM.get(kind, ROOM["brick"])


## Shared by everything of the same kind and tint. Don't change it. The plainer
## ones are for far away.
static func build(kind: String, tint: String, plain := false) -> FreightMesh:
	var id := kind + tint + ("far" if plain else "")
	_lock.lock()
	var known: FreightMesh = _made.get(id)
	_lock.unlock()
	if known == null:
		known = models().build(kind + ("_far" if plain else ""), Color(tint))
		_lock.lock()
		_made[id] = known
		_lock.unlock()
	return known


static func mesh(kind: String, tint: String) -> ArrayMesh:
	var id := kind + tint
	if not _meshes.has(id):
		_meshes[id] = build(kind, tint).mesh()
	return _meshes[id]


static func tints(kind: String) -> Array[String]:
	match kind:
		"umbrella", "glove", "scarf", "cap", "fedora", "bear", "sewing_box":
			return WOOL
		"shoe", "boot", "suitcase", "briefcase", "handbag", "trunk", "violin_case", "cello_case", "wallet", "spectacles", "camera", "binoculars", "book", "books", "globe":
			return HIDE
		"cane", "bone", "boater", "bowler", "typewriter", "telephone", "dentures", "bowling_shoe", "ticket", "doll", "letters", "crutch", "bowling_pin", "film_can", "spool", "skull", "ear_trumpet":
			return ["#cfc2a4"]
		"hotel_key", "trophy", "alarm_clock", "candlestick", "birdcage", "bell", "trumpet", "keys", "opera_glasses":
			return METALS
	return PAINT
