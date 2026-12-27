class_name CathedralChoirStalls
extends Prop
## One side of the choir: eight seats that tip up, and a bench for the children before
## the desk. The origin is on the floor against the back, and the singers face +Z.
##
## Under each seat is a misericord: a carved ledge that somebody who had to stand
## through the long offices could lean on. Tip a seat up to look at it.

const GROUP := &"cathedral_choir_stalls"
const PITCH := 0.66
const STEP := 0.12 # The back row stands on this.
const HINGE := Vector3(0, STEP + 0.44, 0.075)
const DEPTH := 0.37
const MODELS := "res://art/models/cathedral/choir_%s.glb"
const CARVINGS := "res://art/models/cathedral_choir_carvings/cathedral_choir_carvings.gltf"
const SPEAKER := Vector3(1.65, STEP + 1.352, 0.055) ## The first one's foot. The second is as far to the other side.
const NAMES: Dictionary[String, String] = {
	"pelican": "A pelican, a sign of Christ, who gave his life for others.",
	"dove": "The dove that came back to Noah. Genesis 8:11.",
	"raven": "The raven that fed Elijah. 1 Kings 17:6.",
	"whale": "The great fish that swallowed Jonah. Jonah 1:17.",
	"hart": "A hart. “As the hart panteth after the water brooks.” Psalm 42:1.",
	"david": "King David, who wrote psalms.",
	"baptist": "John the Baptist.",
	"fish": "A fish from the full net at Galilee. Luke 5:6.",
	"angel": "An angel, the sign of Saint Matthew.",
	"lion": "A lion, the sign of Saint Mark.",
	"ox": "An ox, the sign of Saint Luke.",
	"eagle": "An eagle, the sign of Saint John.",
	"elephant": "An elephant, carved by somebody who had seen one.",
	"cherub": "A cherub.",
	"cherub_wings": "A cherub with raised wings.",
	"leaves": "A vine and its leaves.",
}

## The misericords from the sitters' right to their left, with commas between.
@export var carvings := "pelican,dove,raven,whale,hart,david,baptist,fish"
## Whose loudspeakers stand on the back: the row's, then the bench's.
@export var back_part := "bass"
@export var bench_part := "alto"

var tipped: Array[bool] = []

var _seats: Array[Node3D] = []
var _sits: Array[Seat] = []
var _tips: Array[Interactable] = []
var _tweens: Array[Tween] = []
var _names: PackedStringArray
var _station: PropStation
var _looking := 0
var _lamp: OmniLight3D
var _meters: Dictionary[String, Array] = {} # Four small lights on each loudspeaker.
var _carved: Array[Node3D] = []


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_names = carvings.split(",")
	var plank := Blocks.rounded_mesh(Vector3(0.575, 0.035, DEPTH), 0.012, "cathedral_choir_seat")
	var ledge := load(MODELS % "ledge") as PackedScene
	var all := (load(CARVINGS) as PackedScene).instantiate()
	for i: int in _names.size():
		var x := (i - (_names.size() - 1) / 2.0) * PITCH
		var hinge := pivot(HINGE + Vector3(x, 0, 0))
		part(plank, Vector3(0, 0, DEPTH / 2.0), hinge)
		# Both hang under the seat, so they are drawn only when it is up.
		var under := Node3D.new()
		under.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, -0.017, 0.185))
		hinge.add_child(under)
		under.add_child(ledge.instantiate())
		var carving := all.get_node(NodePath(_names[i])) as Node3D
		all.remove_child(carving)
		carving.owner = null
		carving.transform = Transform3D(Basis.IDENTITY, Vector3(0, -0.012, 0))
		under.add_child(carving)
		for mesh: Node in under.find_children("*", "MeshInstance3D", true, false):
			(mesh as MeshInstance3D).visibility_range_end = 8.0
			(mesh as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		under.hide()
		_carved.append(under)
		_seats.append(hinge)
		tipped.append(false)
		_tweens.append(null)
		var seat := Seat.new()
		seat.position = HINGE + Vector3(x, 0.03, 0.24)
		seat.size = Vector3(0.56, 1.1, 0.5)
		add_child(seat)
		seat.used.connect(func(_player: Player) -> void: _tip(i, false))
		_sits.append(seat)
		_tips.append(handle("Tip the seat up", Vector3(0.36, 0.09, 0.09), HINGE + Vector3(x, 0.0, DEPTH + 0.02), func(player: Player) -> void: _look(i, player)))
	all.free()
	_station = station("Look at the carving", "", Vector3(0.1, 0.1, 0.1), Vector3(0, 1.0, 1.95), Vector3(0, STEP + 0.98, 0.84), Vector3(0, STEP + 0.635, 0.12))
	_station.collision_layer = 0 # It is started by a seat.
	_station.field_of_view = 29.0
	_station.pressed.connect(_on_pressed)
	# A candle held close and to one side, so that the carving stands out. Only while somebody looks.
	_lamp = lamp(Vector3.ZERO, Color("ffd9a8"), 0.9, 1.3)
	_lamp.visible = false
	_station.finished.connect(func() -> void: _lamp.visible = false)
	_make_lights()
	_make_books()
	FloorManager.when_complete(_find_desk)


## Candles along the desk, each in a glass, and the loudspeakers on the back.
func _make_lights() -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = CathedralChoirFlames.mesh()
	many.instance_count = 8
	for i: int in 8:
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3((i - 3.5) * 0.68, STEP + 1.072, 1.385)))
	var flames := MultiMeshInstance3D.new()
	flames.multimesh = many
	flames.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flames)
	var is_south := back_part == "tenor" # The row's loudspeaker is the one nearer the desk.
	for who: String in [back_part, bench_part]:
		var side := 1.0 if (who == back_part) != is_south else -1.0
		var case := pivot(Vector3(side * SPEAKER.x, SPEAKER.y, SPEAKER.z))
		case.scale = Vector3.ONE * 0.86
		case.add_child((load(MODELS % "speaker") as PackedScene).instantiate())
		box(Vector3(0.13, 0.026, 0.003), Vector3(0, 0.068, 0.091), "#b18f4a r0.35 m0.8", case)
		words(CathedralChoirDesk.NAMES[who], 0.017, Vector3(0, 0.068, 0.0935), Color("2c221c"), "serif_bold", case).visibility_range_end = 7.0
		var lights: Array[Node3D] = []
		for k: int in 4:
			var at := Vector3((k - 1.5) * 0.024, 0.098, 0.0905)
			for on: bool in [false, true]:
				var dot := cylinder(0.005, 0.003, at + Vector3(0, 0, 0.001 if on else 0.0), "#ffb347 g2.5" if on else "#2a2118 r0.5", case)
				dot.rotation.x = PI / 2.0
				if on:
					dot.hide()
					lights.append(dot)
		_meters[who] = lights


## Open books on the desk, for those who are there.
func _make_books() -> void:
	var sheet := StandardMaterial3D.new()
	sheet.albedo_texture = load("res://art/textures/cathedral_choir/page.webp") as Texture2D
	sheet.roughness = 0.9
	var quad := QuadMesh.new()
	quad.size = Vector2(0.34, 0.24)
	quad.material = sheet
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = quad
	many.instance_count = 6
	for i: int in 6:
		var lean := Basis(Vector3.UP, PI + 0.09 * sin(i * 2.7)) * Basis(Vector3.RIGHT, deg_to_rad(-78.0))
		many.set_instance_transform(i, Transform3D(lean, Vector3([-2.3, -1.66, -0.98, 0.35, 1.0, 1.72][i], STEP + 0.975, 1.23)))
	var books := MultiMeshInstance3D.new()
	books.multimesh = many
	books.visibility_range_end = 9.0
	books.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(books)


func _find_desk() -> void:
	var desk := get_tree().get_first_node_in_group(CathedralChoirDesk.GROUP) as CathedralChoirDesk
	if desk != null:
		desk.raised.connect(_on_raised)


## The lights on a loudspeaker show how strongly its part will sing.
func _on_raised(who: String, level: float) -> void:
	if _meters.has(who):
		for k: int in 4:
			(_meters[who][k] as Node3D).visible = level > k * 0.25 + 0.01


func _tip(i: int, up: bool, instant := false) -> void:
	if tipped[i] == up and not instant:
		return
	tipped[i] = up
	_tips[i].prompt = "Look at the carving" if up else "Tip the seat up"
	_tips[i].position = _seats[i].position + (Vector3(0, 0.18, 0.06) if up else Vector3(0, 0, DEPTH + 0.02))
	var turn := deg_to_rad(-86.0) if up else 0.0
	if _tweens[i] != null:
		_tweens[i].kill()
	_carved[i].visible = true
	if instant:
		_seats[i].rotation.x = turn
		_carved[i].visible = up
		return
	sound("cathedral_choir_seat_up" if up else "cathedral_choir_seat_down", _seats[i].position, -6.0 if up else -2.0, randf_range(0.93, 1.08))
	_tweens[i] = create_tween()
	_tweens[i].tween_property(_seats[i], ^"rotation:x", turn, 0.32 if up else 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if up else Tween.EASE_IN)
	if not up:
		_tweens[i].tween_callback(_carved[i].hide)


func _look(i: int, player: Player) -> void:
	_show(i)
	_station.use(player)


func _show(i: int) -> void:
	_looking = i
	var x := _seats[i].position.x
	_station.view.position = Vector3(x, STEP + 0.98, 0.84) - _station.position
	_lamp.position = Vector3(x - 0.24, STEP + 0.93, 0.32)
	_lamp.visible = true
	_tip(i, true)
	_station.say_hint("[A] [D]  Next seat      [Space]  Drop the seat")
	Captions.say(self, NAMES[_names[i]], 5.0)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"left"):
		_show(posmod(_looking - 1, _seats.size()))
	elif event.is_action_pressed(&"right"):
		_show(posmod(_looking + 1, _seats.size()))
	elif event.is_action_pressed(&"fire"):
		if tipped[_looking]:
			_tip(_looking, false)
		else:
			_show(_looking)


func capture() -> Variant:
	return tipped


func restore(state: Variant) -> void:
	var saved := state as Array
	for i: int in mini(saved.size(), tipped.size()):
		_tip(i, bool(saved[i]), true)
