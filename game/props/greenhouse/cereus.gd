class_name GreenhouseCereus
extends GreenhouseLiving
## A night-blooming cactus. Its one flower opens over a minute, on every third
## visit, or for someone who stays beside it with the lights down.

const EVERY := 3
const SECONDS := 60.0
const NEAR := 3.4
const FLOWER := Vector3(0.1, 1.42, 0.3)

static var _stems: ArrayMesh
static var _blossom: ArrayMesh
static var _heart: ArrayMesh

## 0 is a bud and 1 is wide open.
var open := 0.0

var _due := false
var _smelled := false
var _last_bloom := 0 # The visit it last opened in.
var _hang: Node3D
var _petals: MeshInstance3D
var _middle: MeshInstance3D
var _husk: Node3D
var _handle: Interactable
var _light: OmniLight3D
var _patience := 0.0


## Grows what all copies share. See FloorManager._read.
func prepare() -> void:
	if _stems == null:
		_stems = _grow()
		_blossom = _bloom()
		_heart = _stamens()


func _ready() -> void:
	remember()
	prepare()
	part(_stems, Vector3.ZERO)
	_hang = pivot(FLOWER)
	_hang.rotation = Vector3(1.12, 0.12, 0)
	_petals = part(_blossom, Vector3.ZERO, _hang)
	_middle = part(_heart, Vector3.ZERO, _hang)
	_light = lamp(Vector3(0, 0.22, 0), Color("e8eeff"), 0.0, 1.8, _hang)
	_handle = handle("Look closer", Vector3(0.34, 0.34, 0.34), FLOWER + Vector3(0.02, 0.05, 0.1), _smell)
	words("Queen of the Night", 0.032, Vector3(0, 0.36, 0.292), CREAM, "serif_bold")
	words("One night only", 0.021, Vector3(0, 0.323, 0.292), CREAM, "serif")
	_due = Garden.of(self).visits % EVERY == 0
	_show()
	every(0.5, _wait)
	set_process(false)


func capture() -> Variant:
	return {"bloomed": _last_bloom}


## A flower that opened last time hangs there spent.
func restore(state: Variant) -> void:
	_last_bloom = int((state as Dictionary).get("bloomed", 0))
	if _last_bloom == 0 or Garden.of(self).visits - _last_bloom > 1 or _husk != null:
		return
	_husk = pivot(Vector3(-0.215, 1.13, 0.16))
	_husk.rotation = Vector3(2.95, 0.3, 0.1)
	spout([Vector3(-0.225, 1.19, 0.08), Vector3(-0.22, 1.2, 0.125), Vector3(-0.216, 1.17, 0.155), Vector3(-0.215, 1.12, 0.162)], 0.008, 0.014, "#7a6248 r0.8")
	var spent := part(_blossom, Vector3.ZERO, _husk)
	spent.set_instance_shader_parameter(&"open", 0.12)
	spent.set_instance_shader_parameter(&"tint", Color("8f8574"))
	spent.scale = Vector3(0.62, 0.85, 0.62)


## Lets it go on opening for a while.
func coax(seconds: float) -> void:
	_patience = seconds
	set_process(open < 1.0)


## It opens for company: a third visit needs someone near, any other visit needs
## the dark and someone who sits or stands still.
func _wait() -> void:
	if open >= 1.0 or away() > (NEAR * 1.8 if _due else NEAR):
		return
	var player := visitor()
	var still := player.seat != null or player.velocity.length() < 0.3
	if _due or (still and Garden.of(self).value(&"night", false)):
		coax(0.7)


func _process(delta: float) -> void:
	var before := open
	open = minf(open + delta / SECONDS, 1.0)
	_patience -= delta
	_show()
	if before < 0.18 and open >= 0.18:
		sound("greenhouse_queen_bloom", FLOWER, -14.0)
		_last_bloom = Garden.of(self).visits
		fact("greenhouse_cereus")
	if before < 0.72 and open >= 0.72 and away() < 4.5:
		Captions.say(self, "The air fills with vanilla, cold rain and something like a coat closet.", 6.0)
	if open >= 1.0 or _patience <= 0.0:
		set_process(false)


func _show() -> void:
	for piece: MeshInstance3D in [_petals, _middle]:
		piece.set_instance_shader_parameter(&"open", open)
		piece.set_instance_shader_parameter(&"lit", 0.06 + open * 0.22)
	_middle.scale = Vector3.ONE * lerpf(0.55, 1.0, smoothstep(0.1, 0.7, open))
	_light.light_energy = 0.35 * smoothstep(0.2, 1.0, open)
	_light.visible = open > 0.2
	_handle.prompt = "Look closer" if open < 0.15 else "Smell the flower"


func _smell(_player: Player) -> void:
	if open < 0.15:
		Captions.say(self, "A bud as long as a hand. Something is folded up in there, waiting for the dark.")
	elif open < 0.72:
		Captions.say(self, "It is opening. If you keep still you can hear it.")
	else:
		Captions.say(self, "Vanilla, and rain on warm stone. By morning it will be over." if _smelled \
				else "Sweet enough to make you sit down.")
		_smelled = true


static func _grow() -> ArrayMesh:
	var kit := GreenhouseFlesh.new(33)
	_column(kit, Vector3(0.0, 0.52, -0.05), Vector3(0.02, 1.98, -0.08), 0.03, 0.074, Color("456b50"))
	_column(kit, Vector3(-0.13, 0.52, 0.04), Vector3(-0.27, 1.55, 0.05), -0.05, 0.062, Color("4b7355"))
	_column(kit, Vector3(0.14, 0.52, -0.02), Vector3(0.29, 1.27, -0.05), 0.05, 0.058, Color("4a7050"))
	_column(kit, Vector3(0.05, 0.52, 0.11), Vector3(0.11, 0.88, 0.16), 0.02, 0.05, Color("537d58"))
	# The flower's long tube comes out of the tallest stem and turns up.
	var tube: Array[Vector3] = [Vector3(0.03, 1.3, -0.01), Vector3(0.05, 1.29, 0.09), Vector3(0.08, 1.32, 0.2), FLOWER + Vector3(0, 0.005, 0.01)]
	kit.stem(smooth(tube, 5), 0.013, 0.021, Color("6b7c4c"), 9, 0.0, Color("9a7458"))
	for i: int in 16:
		var part := (i + 1) / 17.0 * 3.0
		var at := tube[mini(int(part), 2)].lerp(tube[mini(int(part), 2) + 1], part - int(part))
		kit.leaf(Flora.aim(at, 180.0 + i * 137.0, 20.0), 0.035, 0.012, 20.0, Color("9a6a50"), Color("c08a62"), [0.8, 1.0, 0.0], 10.0, 0.0)
	for i: int in 46:
		var far := 0.23 * sqrt(kit.random.randf())
		var turn := kit.random.randf_range(0, TAU)
		var size := kit.random.randf_range(0.012, 0.024)
		kit.blob(Vector3(sin(turn) * far, 0.535, cos(turn) * far), Vector3(size, size * 0.6, size), kit.shade(Color("a89c86"), 0.25), 3, 6)
	return kit.mesh()


static func _column(kit: GreenhouseFlesh, from: Vector3, to: Vector3, bow: float, radius: float, color: Color) -> void:
	var path: Array[Vector3] = []
	var steps := maxi(roundi(from.distance_to(to) / 0.055), 6)
	for i: int in steps + 1:
		var part := float(i) / steps
		path.append(Vector3(lerpf(from.x, to.x, part * part) + bow * sin(part * PI), lerpf(from.y, to.y, part), lerpf(from.z, to.z, part)))
	var up := (path[steps] - path[steps - 1]).normalized()
	for further: float in [0.35, 0.65, 0.88, 1.0]: # A rounded top.
		path.append(path[steps] + up * radius * further)
	kit.ribbed(path, radius, 8, color, Color("e9dfbc"))


## White petals in three rings, inside thin rosy sepals.
static func _bloom() -> ArrayMesh:
	var white := Color("fbf8ef")
	return GreenhouseFlesh.petals([
		{"count": 14, "length": 0.21, "width": 0.021, "base": 0.02, "color": Color("a97a5c"), "tip": Color("dcae8c"), "shut": [9, -19], "open": [96, 62], "delay": 0.0},
		{"count": 11, "length": 0.205, "width": 0.05, "base": 0.018, "rise": 0.004, "color": Color("e4d9b4"), "tip": white, "shut": [8, -18], "open": [70, 38], "delay": 0.2, "turn": 0.4},
		{"count": 10, "length": 0.2, "width": 0.062, "base": 0.015, "rise": 0.008, "color": Color("e9e4c0"), "tip": white, "shut": [7, -15], "open": [50, 34], "delay": 0.4},
		{"count": 9, "length": 0.18, "width": 0.066, "base": 0.012, "rise": 0.012, "color": Color("e4e6b8"), "tip": white, "shut": [5, -11], "open": [31, 30], "delay": 0.6, "turn": 0.5},
	])


## A nest of threads with yellow tips, and the star of the style above them.
static func _stamens() -> ArrayMesh:
	var kit := GreenhouseFlesh.new(8)
	for i: int in 64:
		var turn := i * 2.4
		var far := 0.012 + 0.045 * sqrt(i / 64.0)
		var top := Vector3(sin(turn) * far, 0.1 - far * 0.45, cos(turn) * far)
		kit.stem([Vector3(sin(turn) * 0.008, 0.01, cos(turn) * 0.008), Vector3(top.x * 0.55, 0.055, top.z * 0.55), top], 0.0008, 0.0006, Color("f2efcf"), 3)
		kit.blob(top, Vector3(0.0021, 0.0034, 0.0021), Color("e9bf52"), 3, 4)
	kit.stem([Vector3(0, 0, 0), Vector3(0.004, 0.125, 0.01)], 0.0028, 0.002, Color("eef0c8"), 6)
	for i: int in 9:
		kit.leaf(Flora.aim(Vector3(0.004, 0.125, 0.01), i * 40.0, 35.0), 0.018, 0.004, 40.0, Color("f4f2d4"), Color("ffffff"), [0.6, 1.0, 0.4], 0.0, 0.0)
	return kit.mesh()
