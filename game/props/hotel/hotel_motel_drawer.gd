class_name HotelMotelDrawer
extends Prop
## A bedside table whose drawer slides out. One of them has a book in it.

@export var document := ""

var is_open := false

var _slide: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_slide = pivot(Vector3(0, 0.46, 0.02))
	rounded(Vector3(0.4, 0.15, 0.02), 0.006, Vector3(0, 0, 0.17), "#8a5a30 r0.35", _slide)
	box(Vector3(0.38, 0.01, 0.32), Vector3(0, -0.055, 0), "#c8a878 r0.8", _slide)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.01, 0.1, 0.32), Vector3(side * 0.185, -0.01, 0), "#c8a878 r0.8", _slide)
	part(Shapes.sphere(Vector3.ONE * 0.028, Blocks.material("hotel_brass"), 12), Vector3(0, 0, 0.19), _slide)
	_handle = handle("", Vector3(0.42, 0.17, 0.06), Vector3(0, 0, 0.18), func(_by: Player) -> void:
		is_open = not is_open
		sound("door_open" if is_open else "door_close", _slide.position, -18.0, 1.5)
		create_tween().tween_method(_put, _slide.position.z, 0.28 if is_open else 0.02, 0.35).set_trans(Tween.TRANS_SINE)
		_name(), _slide)
	_name()
	if not document.is_empty():
		var book := Document.new()
		book.text = document
		book.position = Vector3(0, -0.012, 0.02)
		_slide.add_child(book)
		rounded(Vector3(0.15, 0.028, 0.21), 0.005, Vector3(0, -0.034, 0.02), "#7a2016 r0.5", _slide)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	is_open = bool(state)
	_put(0.28 if is_open else 0.02)
	_name()


func _put(z: float) -> void:
	_slide.position.z = z


func _name() -> void:
	_handle.prompt = "Close the drawer" if is_open else "Open the drawer"
