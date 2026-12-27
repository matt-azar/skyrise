class_name CathedralTreasuryCase
extends Prop
## Church treasures behind glass, each with its card. The player can step up to one and turn it.
## The case is the prop's own boxes. Each of `pieces` has
##   "model"   a folder of art/models, without "cathedral_treasury_"
##   "at"      where it stands, and "yaw", "tip" (degrees about x) and "scale"
##   "name"    what the prompt calls it, "title" and "text" for its card
##   "card"    where the card lies, "wide" its width, "upright" if it stands on a wall
##   "size"    the piece's width and height, which say how near the player looks

const MODELS := "res://art/models/cathedral_treasury_%s/cathedral_treasury_%s.gltf"
const INK := Color("241f1a")
const DEEP := 0.052 ## How far the part to aim at stands out from the glass.

@export var pieces: Array = []
## Where the glass is toward the visitor.
@export var front := 0.33
## A small lamp under the lid, at this height. 0 for none.
@export var lit := 0.0

var _stations: Array[PropStation] = []
var _turning: Array[Node3D] = []
var _eyes: Array[Vector3] = []
var _focus: Array[Vector3] = []
var _near: Array[float] = []
var _in_use := -1


func _ready() -> void:
	for i: int in pieces.size():
		_place(i, pieces[i])
	if lit > 0.0:
		lamp(Vector3(0, lit, front * 0.4), Color("ffdcae"), 0.7, 2.6)
	set_process(false)


func _vector(from: Array) -> Vector3:
	return Vector3(from[0], from[1], from[2])


func _place(i: int, piece: Dictionary) -> void:
	var at := _vector(piece.at)
	var stand := pivot(at)
	var path: String = MODELS % [piece.model, piece.model]
	var scan := (load(path) as PackedScene).instantiate() as Node3D
	scan.scale = Vector3.ONE * float(piece.get("scale", 1.0))
	scan.rotation_degrees = Vector3(piece.get("tip", 0.0), piece.get("yaw", 0.0), piece.get("roll", 0.0))
	scan.position = _vector(piece.get("shift", [0.0, 0.0, 0.0]))
	stand.add_child(scan)
	for each: Node in scan.find_children("*", "GeometryInstance3D", true, false):
		(each as GeometryInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		(each as GeometryInstance3D).visibility_range_end = 26.0
	_turning.append(stand)
	var size: Array = piece.size
	var tall := float(size[1])
	var middle := at + Vector3(0, tall / 2.0, 0)
	var reach := maxf(maxf(tall, float(size[0])) * 1.25, 0.28)
	var eye := Vector3(at.x, middle.y + reach * 0.28, maxf(front + 0.04, at.z + reach))
	var spot := station("Look at the " + String(piece.name), "[A] [D]  Turn it      [Space]  Closer",
			Vector3(maxf(float(size[0]), 0.12) + 0.04, maxf(tall, 0.16) + 0.06, 0.06), Vector3(at.x, middle.y, front + DEEP - 0.03), eye, middle - Vector3(0, tall * 0.08, 0))
	spot.name = "Look%d" % i
	spot.field_of_view = 48.0
	spot.began.connect(_begin.bind(i))
	spot.finished.connect(_end)
	_stations.append(spot)
	_eyes.append(eye)
	_focus.append(middle - Vector3(0, tall * 0.08, 0))
	_near.append(0.0)
	if piece.has("card"):
		_write(piece)


func _write(piece: Dictionary) -> void:
	var wide := float(piece.get("wide", 0.26))
	var high := float(piece.get("high", 0.105))
	var card := pivot(_vector(piece.card))
	card.rotation.x = 0.0 if piece.get("upright", false) else -0.85
	box(Vector3(wide, high, 0.003), Vector3.ZERO, "#e9e1cc r0.9", card)
	var title := words(piece.title, 0.019, Vector3(0, high / 2.0 - 0.02, 0.0022), INK, "serif_bold", card)
	var text := words(piece.text, 0.0145, Vector3(0, high / 2.0 - 0.037, 0.0022), INK, "serif", card)
	text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	text.autowrap_mode = TextServer.AUTOWRAP_WORD
	text.width = (wide - 0.014) / text.pixel_size
	text.line_spacing = -6.0
	for label: Label3D in [title, text]:
		label.visibility_range_end = 5.0


func _begin(i: int) -> void:
	_in_use = i
	set_process(true)


func _end() -> void:
	var stand := _turning[_in_use]
	_near[_in_use] = 0.0
	_in_use = -1
	set_process(false)
	stand.rotation.y = wrapf(stand.rotation.y, -PI, PI)
	create_tween().tween_property(stand, ^"rotation:y", 0.0, 0.8).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	var spot := _stations[_in_use]
	_turning[_in_use].rotation.y += spot.stick().x * delta * 1.7
	_near[_in_use] = move_toward(_near[_in_use], 1.0 if spot.is_held() else 0.0, delta * 2.0)
	var eye := _eyes[_in_use].lerp(_focus[_in_use], 0.42 * smoothstep(0.0, 1.0, _near[_in_use]))
	spot.aim(global_transform * Transform3D(Basis.looking_at(_focus[_in_use] - _eyes[_in_use]), eye))
