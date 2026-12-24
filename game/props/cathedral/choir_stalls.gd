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
const NAMES: Dictionary[String, String] = {
	"boat": "A boat under sail. The whole ledge leans with it.",
	"gull": "A gull, just landed or about to go.",
	"cat": "The cathedral cat, asleep. Somebody has rubbed its back for five hundred years.",
	"cook": "The cook, tasting. Nobody else is supposed to know.",
	"bell": "A bell with its rope let go.",
	"lamp": "The harbor lamp, and more light than a lamp that size gives.",
	"fish": "Three herring. One of them is going the wrong way.",
	"owl": "An owl, seen from behind. It kept awake for all of it.",
	"snail": "A snail. This was the slowest tenor’s seat.",
	"loaves": "A basket of loaves, one for each verse.",
	"sleeper": "A chorister asleep on the psalms.",
	"mouse": "A mouse with a stolen candle end.",
	"shoes": "The organist’s shoes, and two notes that got away.",
	"seal": "A seal, listening. They used to come in close for the bells.",
	"knot": "A bell rope tied out of a child’s reach.",
	"empty": "A boat with nobody in it. The ledge is worn deeper here than anywhere.",
}

## The misericords from the sitters' right to their left, with commas between.
@export var carvings := "boat,gull,cat,cook,bell,lamp,fish,owl"
## Who sings here: the back row, then the bench.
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
var _flames: Array[MeshInstance3D] = []


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_names = carvings.split(",")
	var plank := Blocks.rounded_mesh(Vector3(0.575, 0.035, DEPTH), 0.012, "cathedral_choir_seat")
	var ledge := load(MODELS % "ledge") as PackedScene
	for i: int in _names.size():
		var x := (i - (_names.size() - 1) / 2.0) * PITCH
		var hinge := pivot(HINGE + Vector3(x, 0, 0))
		part(plank, Vector3(0, 0, DEPTH / 2.0), hinge)
		for model: PackedScene in [ledge, load(MODELS % ("mis_" + _names[i])) as PackedScene]:
			var carving := model.instantiate() as Node3D
			carving.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, -0.017, 0.185))
			for mesh: Node in carving.find_children("*", "MeshInstance3D", true, false):
				(mesh as MeshInstance3D).visibility_range_end = 8.0
				(mesh as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			hinge.add_child(carving)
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


## Candles along the desk, each in a glass. They burn up as their part sings.
func _make_lights() -> void:
	var flame := CathedralChoirFlames.mesh()
	for i: int in 8:
		var part_of := part(flame, Vector3((i - 3.5) * 0.68, STEP + 1.072, 1.385))
		part_of.scale = Vector3.ONE * 0.8
		part_of.visibility_range_end = 0.0
		_flames.append(part_of)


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


func _on_raised(who: String, level: float) -> void:
	for i: int in _flames.size():
		if who == (back_part if i % 2 == 0 else bench_part):
			create_tween().tween_property(_flames[i], ^"scale", Vector3(0.8 + level * 0.35, 0.8 + level * 0.95, 0.8 + level * 0.35), 0.5)


func _tip(i: int, up: bool, instant := false) -> void:
	if tipped[i] == up and not instant:
		return
	tipped[i] = up
	_tips[i].prompt = "Look at the carving" if up else "Tip the seat up"
	_tips[i].position = _seats[i].position + (Vector3(0, 0.18, 0.06) if up else Vector3(0, 0, DEPTH + 0.02))
	var turn := deg_to_rad(-86.0) if up else 0.0
	if _tweens[i] != null:
		_tweens[i].kill()
	if instant:
		_seats[i].rotation.x = turn
		return
	sound("cathedral_choir_seat_up" if up else "cathedral_choir_seat_down", _seats[i].position, -6.0 if up else -2.0, randf_range(0.93, 1.08))
	_tweens[i] = create_tween()
	_tweens[i].tween_property(_seats[i], ^"rotation:x", turn, 0.32 if up else 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if up else Tween.EASE_IN)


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
	_station.say_hint("[A] [D]  Next seat      [Space]  Let it fall")
	Captions.say(self, NAMES[_names[i]], 5.0)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"left"):
		_show(posmod(_looking - 1, _seats.size()))
	elif event.is_action_pressed(&"right"):
		_show(posmod(_looking + 1, _seats.size()))
	elif event.is_action_pressed(&"fire"):
		if tipped[_looking]:
			_tip(_looking, false)
			Captions.say(self, "It goes off like a gun. Every chorister has done it once.", 3.0)
		else:
			_show(_looking)


## Everyone gets up. It is heard, but a seat only moves while nobody can see it.
func rise() -> void:
	var here := Cathedral.of(self)
	if here == null:
		return
	for i: int in _seats.size():
		if not tipped[i] and _sits[i].sitter == null:
			get_tree().create_timer(randf_range(0.1, 0.9), false).timeout.connect(func() -> void:
				if tipped[i]:
					return
				sound("cathedral_choir_seat_up", _seats[i].position, -14.0, randf_range(0.9, 1.12))
				here.when_unseen(self, _seats[i].position + Vector3(0, 0.2, 0.2), func() -> void:
					if _sits[i].sitter == null and not _station.in_use():
						_tip_quietly(i)))


func _tip_quietly(i: int) -> void:
	tipped[i] = false # So that it is set whichever way it is.
	_tip(i, true, true)


func capture() -> Variant:
	return tipped


func restore(state: Variant) -> void:
	var saved := state as Array
	for i: int in mini(saved.size(), tipped.size()):
		_tip(i, bool(saved[i]), true)
