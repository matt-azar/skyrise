class_name LullBandChair
extends Prop
## A chair in the band, or a place to stand, with its instrument. The audience is at +Z. The
## player takes the horn off its stand, and it plays where they hold it.

## Read with this script, while the elevator moves, so that no frame waits for them.
const MODELS: Dictionary[String, String] = {
	"trumpet": "res://art/models/jazz_band_trumpet/trumpet.glb",
	"tenor": "res://art/models/jazz_band_tenor/tenor.glb",
	"clarinet": "res://art/models/jazz_band_clarinet/clarinet.glb",
	"trombone": "res://art/models/jazz_band_trombone/trombone.glb",
	"guitar": "res://art/models/jazz_band_guitar/guitar.glb",
	"bass": "res://art/models/jazz_band_bass/bass.glb",
	"drums": "res://art/models/jazz_band_drums/drums.glb",
	"stands": "res://art/models/jazz_band_stands/stands.glb",
	"cover": "res://art/models/jazz_band_cover/cover.glb",
}
## eye and focus: the player's view. sheet: [where, turned, size]. use: [size, middle] of what can be pointed at.
## rest: the instrument on its stand. held: from the player's eyes, where -Z is ahead.
const CHAIRS: Dictionary[StringName, Dictionary] = {
	&"trumpet": {"eye": Vector3(0, 1.24, -0.06), "focus": Vector3(0.05, 0.98, 0.6), "sheet": [Vector3(0.11, 0.99, 0.5), Vector3(-28, 180, 0), 1.0], "use": [Vector3(0.8, 0.95, 0.5), Vector3(0, 0.5, 0)],
			"rest": [Vector3(-0.33, 0.44, 0.2), Vector3(-90, 20, 0)], "held": [Vector3(0.05, -0.125, -0.3), Vector3(4, -11, -6)], "stand": Vector3(-0.33, 0, 0.2), "prompt": "Sit in on trumpet"},
	&"tenor": {"eye": Vector3(0, 1.24, -0.06), "focus": Vector3(0.05, 0.98, 0.6), "sheet": [Vector3(0.11, 0.99, 0.5), Vector3(-28, 180, 0), 1.0], "use": [Vector3(0.8, 0.95, 0.5), Vector3(0, 0.5, 0)],
			"rest": [Vector3(-0.33, 0.17, 0.16), Vector3(-8, 15, 0)], "held": [Vector3(0.18, -0.77, -0.42), Vector3(-8, 160, 10)], "stand": Vector3(-0.33, 0, 0.16), "prompt": "Sit in on tenor saxophone"},
	&"clarinet": {"eye": Vector3(0, 1.24, -0.06), "focus": Vector3(0.05, 0.98, 0.6), "sheet": [Vector3(0.11, 0.99, 0.5), Vector3(-28, 180, 0), 1.0], "use": [Vector3(0.8, 0.95, 0.5), Vector3(0, 0.5, 0)],
			"rest": [Vector3(-0.33, 0.35, 0.2), Vector3(-90, 160, 0)], "held": [Vector3(0.1, -0.2, -0.36), Vector3(-12, -12, 0)], "stand": Vector3(-0.33, 0, 0.2), "prompt": "Sit in on clarinet"},
	&"trombone": {"eye": Vector3(0, 1.24, -0.06), "focus": Vector3(0.05, 0.98, 0.6), "sheet": [Vector3(0.11, 0.99, 0.5), Vector3(-28, 180, 0), 1.0], "use": [Vector3(0.8, 0.95, 0.5), Vector3(0, 0.5, 0)],
			"rest": [Vector3(-0.375, 1.09, 0.05), Vector3(90, 0, 0)], "held": [Vector3(0.085, -0.14, -0.34), Vector3(-3, -14, -14)], "stand": Vector3(-0.33, 0, -0.065), "prompt": "Sit in on trombone"},
	&"guitar": {"eye": Vector3(0, 1.2, -0.04), "focus": Vector3(0.02, 0.86, 0.6), "sheet": [Vector3(0.13, 0.98, 0.72), Vector3(-20, 180, 0), 1.2], "use": [Vector3(1.0, 1.1, 0.5), Vector3(-0.2, 0.55, 0)],
			"rest": [Vector3(-0.5, 0.235, 0.06), Vector3(-13, 0, 0)], "held": [Vector3(0.3, -0.33, -0.42), Vector3(-34, 180, -80)], "stand": Vector3(-0.5, 0, 0.02), "prompt": "Sit in on guitar"},
	&"bass": {"eye": Vector3(-0.4, 1.66, -0.42), "focus": Vector3(-0.21, 1.2, 0.5), "sheet": [Vector3(-0.46, 1.25, 0.4), Vector3(-18, 186, 0), 1.2], "use": [Vector3(0.7, 1.9, 0.45), Vector3(0, 0.95, 0)],
			"rest": [Vector3(0, 0.0, 0.04), Vector3(-7, 0, 0)], "stand": Vector3(0, 0, 0), "prompt": "Sit in on bass"},
	&"drums": {"eye": Vector3(0.05, 1.18, -0.92), "focus": Vector3(0.12, 0.7, 0.1), "sheet": [Vector3(0.72, 1.02, -0.02), Vector3(-14, 218, 0), 1.35], "use": [Vector3(1.3, 1.2, 1.1), Vector3(0, 0.6, -0.1)],
			"rest": [Vector3.ZERO, Vector3.ZERO], "prompt": "Sit in on drums"},
}
## Where a stick lands for each drum, and how far it dips.
const HITS: Dictionary[int, Vector3] = {
	38: Vector3(0.3, 0.672, -0.36), 35: Vector3(0.32, 0.672, -0.34), 37: Vector3(0.22, 0.672, -0.42), 40: Vector3(0.24, 0.672, -0.4), 39: Vector3(0.28, 0.672, -0.36), 41: Vector3(0.33, 0.672, -0.33),
	42: Vector3(0.52, 0.86, -0.46), 46: Vector3(0.5, 0.86, -0.46), 51: Vector3(-0.24, 1.0, 0.04), 53: Vector3(-0.33, 1.045, 0.13), 49: Vector3(0.4, 1.17, 0.07),
	50: Vector3(0.12, 0.9, -0.05), 47: Vector3(0.1, 0.9, -0.03), 43: Vector3(-0.45, 0.62, -0.32),
}
const OPEN_NOTES: Array[int] = [46, 53, 58, 62, 65, 70, 74, 77, 82, 86, 89] # What brass gives with nothing pressed.
const FINGERS: Array[int] = [0, 2, 1, 3, 6, 5, 7] # Valves for each semitone below, one bit each.
const HOLD := 0.35 # Seconds to take it up.

@export_enum("trumpet", "tenor", "clarinet", "trombone", "guitar", "bass", "drums") var plays := "trumpet"

var playing: LullBandPlaying
var _chair: Dictionary
var _station: PropStation
var _instrument: Node3D
var _sheet: LullBandSheet
var _front: MeshInstance3D
var _valves: Array[Node3D] = []
var _slide: Node3D
var _sticks: Array[Node3D] = []
var _stick := 0
var _head: MeshInstance3D # Of the bass drum.
var _cover: Node3D
var _cloth: PackedScene ## The cover to be. Kept, so that hiding the club reads nothing.
var _hiding := false
var _tween: Tween
var _stick_tweens: Array[Tween] = [null, null]


func _ready() -> void:
	_chair = CHAIRS[StringName(plays)]
	var use: Array = _chair.use
	_station = station(_chair.prompt, "", use[0], use[1], _chair.eye, _chair.focus)
	_station.event_name = &"item_used"
	_build_instrument()
	_sheet = LullBandSheet.new()
	var sheet := _sheet
	sheet.position = _chair.sheet[0]
	sheet.rotation_degrees = _chair.sheet[1]
	sheet.scale = Vector3.ONE * float(_chair.sheet[2])
	add_child(sheet)
	playing = LullBandPlaying.make(StringName(plays), _station, sheet)
	add_child(playing)
	playing.sounded.connect(_on_sound)
	playing.silenced.connect(_on_silence)
	_station.began.connect(_take_up)
	_station.finished.connect(_put_down)
	if plays in ["trumpet", "tenor", "clarinet", "trombone"]:
		var quad := QuadMesh.new()
		quad.size = Vector2(0.6, 0.6)
		_front = part_(quad, Vector3(0, 0.36, 0.6335))
	var club := Lull.of(self)
	if club != null:
		club.raided.connect(_on_raided)
	_on_raided(club != null and club.hiding)


func part_(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := super.part(mesh, at)
	node.visibility_range_end = 0.0
	return node


func _build_instrument() -> void:
	_instrument = (load(MODELS[plays]) as PackedScene).instantiate() as Node3D
	add_child(_instrument)
	_instrument.transform = _rest()
	for i: int in 3:
		var valve := _instrument.get_node_or_null("valve%d" % (i + 1)) as Node3D
		if valve != null:
			_valves.append(valve)
	_slide = _instrument.get_node_or_null(^"slide") as Node3D
	if plays == "drums":
		_cloth = load(MODELS["cover"])
		var stick := _instrument.get_node(^"stick") as Node3D
		for i: int in 2:
			var one := stick if i == 0 else stick.duplicate() as Node3D
			if i == 1:
				_instrument.add_child(one)
			_sticks.append(one)
			_lay_stick(i)
		_head = part_(_disc(0.297), Vector3(0, 0.335, 0.3835))
		_head.material_override = Blocks.material("jazz_band_kick")
	else:
		var stands := (load(MODELS["stands"]) as PackedScene).instantiate() as Node3D
		var stand := stands.get_node(NodePath(plays)) as Node3D
		stands.remove_child(stand)
		stands.free()
		stand.owner = null
		add_child(stand)
		stand.position = _chair.stand
	Blocks.light_from_probes(self)


static func _disc(radius: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3(0, 0, 1))
	tool.set_tangent(Plane(1, 0, 0, 1))
	for i: int in 48:
		for corner: Vector2 in [Vector2.ZERO, Vector2.from_angle(-TAU * i / 48.0), Vector2.from_angle(-TAU * (i + 1) / 48.0)]:
			tool.set_uv(Vector2(0.5 + corner.x * 0.5, 0.5 - corner.y * 0.5))
			tool.add_vertex(Vector3(corner.x * radius, corner.y * radius, 0))
	return tool.commit()


func _rest() -> Transform3D:
	var turned: Vector3 = _chair.rest[1] * (PI / 180.0)
	return Transform3D(Basis.from_euler(turned), _chair.rest[0])


## The horn comes up to the player, and keeps its place before their eyes.
func _take_up() -> void:
	if plays == "drums":
		for i: int in 2:
			_ready_stick(i)
		return
	if not _chair.has("held"):
		return
	var turned: Vector3 = _chair.held[1] * (PI / 180.0)
	var eyes := global_transform.affine_inverse() * _station.view.global_transform
	_move(eyes * Transform3D(Basis.from_euler(turned), _chair.held[0]))


func _put_down() -> void:
	if plays == "drums":
		for i: int in 2:
			_lay_stick(i)
	elif _chair.has("held"):
		_move(_rest())
	for valve: Node3D in _valves:
		valve.position.y = 0.0


func _move(to: Transform3D) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_instrument, "transform", to, HOLD)


## Beside each other on the snare.
func _lay_stick(i: int) -> void:
	if _stick_tweens[i] != null:
		_stick_tweens[i].kill()
	_sticks[i].transform = Transform3D(Basis.from_euler(Vector3(-0.087, 0.5 + i * 0.12, 0)), Vector3(0.3 + i * 0.03, 0.674, -0.36))


func _ready_stick(i: int) -> void:
	_sticks[i].transform = _stick_at(i, Vector3(0.06 if i == 0 else 0.34, 0.76, -0.33), 0.12)


## A stick whose tip is `lift` above a place on the kit, held by the hand on its side.
func _stick_at(i: int, tip: Vector3, lift: float) -> Transform3D:
	var hand := Vector3(-0.16 if i == 0 else 0.26, 0.86, -0.72)
	tip.y += lift + (0.14 if _hiding else 0.0)
	hand = tip + (hand - tip).normalized() * 0.322
	return Transform3D(Basis.looking_at(tip - hand), hand)


func _on_sound(note: int, force: float) -> void:
	match plays:
		"trumpet":
			var pressed := FINGERS[_below(note)]
			for i: int in _valves.size():
				_valves[i].position.y = -0.011 if pressed & (1 << i) else 0.0
		"trombone":
			create_tween().tween_property(_slide, "position:z", -0.072 * _below(note), 0.07)
		"drums":
			if HITS.has(note):
				_hit(note, force)


## Semitones from a note up to one that needs no fingers.
static func _below(note: int) -> int:
	for open: int in OPEN_NOTES:
		if open >= note:
			return mini(open - note, 6)
	return 0


func _on_silence(_note: int) -> void:
	for valve: Node3D in _valves:
		valve.position.y = 0.0


func _hit(note: int, force: float) -> void:
	_stick = 0 if note in [51, 53, 43] else 1 if note in [42, 46] else 1 - _stick
	var i := _stick
	if _stick_tweens[i] != null:
		_stick_tweens[i].kill()
	_sticks[i].transform = _stick_at(i, HITS[note], 0.004)
	_stick_tweens[i] = create_tween()
	_stick_tweens[i].tween_property(_sticks[i], "transform", _stick_at(i, HITS[note], 0.06 + 0.08 * force), 0.09).set_trans(Tween.TRANS_SINE)


## While the club hides, the stands say something else and the drums are under a cloth.
func _on_raided(hiding: bool) -> void:
	if _front != null:
		_front.material_override = Blocks.material("jazz_band_circle" if hiding else "jazz_band_crest")
	_hiding = hiding
	if plays == "drums":
		if hiding and _cover == null:
			_cover = _cloth.instantiate() as Node3D
			add_child(_cover)
			_fern(Vector3(0.02, 0.99, 0.04))
			Blocks.light_from_probes(_cover)
		if _cover != null:
			_cover.visible = hiding
		(_instrument.get_node(^"kit") as Node3D).visible = not hiding
		_head.visible = not hiding
		_sheet.position.y = float((_chair.sheet[0] as Vector3).y) + (0.24 if hiding else 0.0)
		for i: int in 2:
			_lay_stick(i)
	if hiding and _station.in_use():
		_station.leave()


## Nobody looks for drums under a fern.
func _fern(at: Vector3) -> void:
	lathe([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.1, 0.12), Vector2(0.108, 0.125), Vector2(0.108, 0.145), Vector2(0.095, 0.145), Vector2(0.09, 0.12), Vector2(0, 0.12)], at, "#8d4b34 r0.8", _cover)
	for i: int in 22:
		var angle := i * 2.4
		var reach := 0.13 + 0.09 * fposmod(i * 0.37, 1.0)
		var rise := 0.12 + 0.13 * fposmod(i * 0.61, 1.0)
		var out := Vector3(cos(angle), 0, sin(angle))
		var top := at + Vector3(0, 0.13, 0)
		var path: Array[Vector3] = [top, top + out * reach * 0.4 + Vector3(0, rise, 0), top + out * reach + Vector3(0, rise * 0.75, 0)]
		tube(path, 0.002, "#3e5b34 r0.8", _cover)
		for k: int in range(1, 8):
			var t := k / 8.0
			var leaf := path[0].lerp(path[1], t * 2.0) if t < 0.5 else path[1].lerp(path[2], t * 2.0 - 1.0)
			var blade := box(Vector3(0.075 * (1.1 - t), 0.002, 0.016), leaf, "#4a6e3c r0.8" if i % 2 else "#567c42 r0.8", _cover)
			blade.rotation = Vector3(0.3, -angle + PI / 2.0, 0)
