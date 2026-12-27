class_name HauntedStudyCase
extends Prop
## A case of books. Some can be read. Now and then one is found standing out
## from the shelf. Its frame comes from data.

const Shelves := preload("res://game/props/penthouse/library_shelves.gd")
const OUT := 0.085

@export var number := 1
## Books that can stand out from the shelf: [title, row, middle, color].
@export var slips: Array = []
## Books to read: [document, title, row, middle, color].
@export var reads: Array = []
## Room left for other things: [row, middle, width].
@export var gaps: Array = []

var _wait := 0.0
var _books: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _home: Array[float] = []


func _ready() -> void:
	var taken := gaps.duplicate()
	for book: Array in slips:
		taken.append([book[1], book[2], 0.045])
	for book: Array in reads:
		taken.append([book[2], book[3], 0.05])
	Shelves.fill(self, number, range(Shelves.ROWS.size()), taken).multimesh.mesh = BoundBooks.shelved()
	for book: Array in reads:
		var reader := HauntedStudyReader.new()
		reader.text = book[0]
		reader.spine = book[1]
		reader.cloth = book[4]
		reader.standing = true
		reader.position = Vector3(book[3], Shelves.ROWS[int(book[2])], Shelves.FRONT + 0.012)
		add_child(reader)
	for i: int in slips.size():
		_add_slip(slips[i], i)
	_wait = randf_range(200.0, 900.0)
	set_process(not _books.is_empty())


func _add_slip(book: Array, i: int) -> void:
	var size := Vector3(0.04, 0.235 + 0.012 * (i % 3), 0.17)
	var root := Shelves.single(self, book[0], book[3], size, Vector3(book[2], Shelves.ROWS[int(book[1])], Shelves.FRONT + 0.006))
	(root.get_child(0) as MeshInstance3D).mesh = BoundBooks.shelved()
	_books.append(root)
	_home.append(root.position.z)
	_handles.append(handle("Tilt \"%s\"" % book[0], Vector3(size.x + 0.01, size.y, 0.07), Vector3(0, size.y / 2.0, 0), func(_player: Player) -> void: _touch(i), root))


func is_out(i: int) -> bool:
	return _books[i].position.z > _home[i] + 0.01


## Stands a book out from the shelf, or puts it back.
func slip(i: int, out: bool) -> void:
	if is_out(i) == out:
		return
	if not out:
		Sounds.play(_books[i], "haunted_study_slide", Vector3.ZERO, -14.0, randf_range(0.85, 1.1))
	create_tween().tween_property(_books[i], ^"position:z", _home[i] + (OUT if out else 0.0), 1.3 if out else 0.35).set_trans(Tween.TRANS_SINE)
	_handles[i].prompt = ("Push \"%s\" back" if out else "Tilt \"%s\"") % slips[i][0]


func _touch(i: int) -> void:
	var book := _books[i]
	if is_out(i):
		slip(i, false)
		return
	if not is_zero_approx(book.rotation.x):
		return
	Sounds.play(book, "penthouse_library_tilt", Vector3.ZERO, -8.0, randf_range(0.95, 1.1))
	var tween := book.create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(book, ^"rotation:x", deg_to_rad(24.0), 0.25)
	tween.tween_interval(0.25)
	tween.tween_property(book, ^"rotation:x", 0.0, 0.3)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 5.0
	if HauntedStudy.may_startle(self) and not HauntedStudy.is_watched(self, global_position + Vector3.UP * 1.2):
		_wait = randf_range(400.0, 1200.0)
		slip(randi() % _books.size(), true)
