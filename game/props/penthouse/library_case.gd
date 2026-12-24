extends Prop
## A bookcase. Its frame comes from data, and its books are set out here from
## `number`, always the same way. Some can be tilted and some can be read.

const Shelves := preload("res://game/props/penthouse/library_shelves.gd")
const Reader := preload("res://game/props/penthouse/library_reader.gd")
const TILT := deg_to_rad(24.0)

@export var number := 1
## Books that only tilt: [title, row, middle, color].
@export var tilts: Array = []
## Books to read: [document, title, row, middle, color].
@export var reads: Array = []
## Room left for other things: [row, middle, width].
@export var gaps: Array = []


func _ready() -> void:
	var taken := gaps.duplicate()
	for book: Array in tilts:
		taken.append([book[1], book[2], 0.045])
	for book: Array in reads:
		taken.append([book[2], book[3], 0.05])
	Shelves.fill(self, number, range(Shelves.ROWS.size()), taken)
	for i: int in tilts.size():
		add_tilting(self, tilts[i], i)
	for book: Array in reads:
		var reader := Reader.new()
		reader.text = book[0]
		reader.spine = book[1]
		reader.cloth = book[4]
		reader.standing = true
		reader.position = Vector3(book[3], Shelves.ROWS[int(book[2])], Shelves.FRONT + 0.012)
		add_child(reader)


## A book that leans out when pulled, and falls back.
static func add_tilting(parent: Node3D, book: Array, i: int) -> void:
	var size := Vector3(0.04, 0.235 + 0.012 * (i % 3), 0.17)
	var root := Shelves.single(parent, book[0], book[3], size, Vector3(book[2], Shelves.ROWS[int(book[1])], Shelves.FRONT + 0.006))
	var made := Interactable.new()
	made.prompt = "Tilt \"%s\"" % book[0]
	made.position = Vector3(0, size.y / 2.0, 0)
	root.add_child(made)
	Blocks.add_shape(made, "Shape", Vector3(size.x + 0.01, size.y, 0.07), Vector3.ZERO)
	made.used.connect(func(_player: Player) -> void:
		if not is_zero_approx(root.rotation.x):
			return
		Sounds.play(root, "penthouse_library_tilt", Vector3.ZERO, -8.0, randf_range(0.95, 1.1))
		var tween := root.create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(root, "rotation:x", TILT, 0.25)
		tween.tween_interval(0.25)
		tween.tween_property(root, "rotation:x", 0.0, 0.3))
