class_name LullCameraPlaces
extends Prop
## Somewhere prints can hang: a row of places, each empty or holding one. The line in
## the darkroom and the wall in the studio are two of them. The prints themselves
## are kept by the album.

const LOOK := 0.3

var album: LullCameraAlbum

var _spots: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _wait := 0.0


## Where one place is, such as "line:2".
func place(i: int) -> String:
	return "%s:%d" % [_kind(), i]


func _kind() -> String:
	return "wall"


## Adds a place whose print has its middle at `at`.
func add_place(at: Vector3, size: Vector3) -> void:
	var i := _spots.size()
	_spots.append(pivot(at))
	_handles.append(handle("", size, at, func(by: Player) -> void: _on_place(by, i)))


func _enter_tree() -> void:
	FloorManager.when_complete(_begin)


func _begin() -> void:
	if not is_inside_tree():
		return
	album = LullCameraAlbum.of(self)
	if album != null:
		album.changed.connect(_show)
		_show()


func _on_place(by: Player, i: int) -> void:
	if album == null:
		return
	var here := album.at(place(i))
	var carried := album.in_hand()
	if here.is_empty() and not carried.is_empty():
		var why := _refuses(carried)
		if why.is_empty():
			album.take_from(by, place(i))
			_hung(i)
		else:
			Captions.say(self, why)
	elif not here.is_empty():
		album.give(by, here)
		_taken(i)
	else:
		Captions.say(self, _empty_words())


## Why a print can't go here yet, or "".
func _refuses(_print: Dictionary) -> String:
	return ""


func _empty_words() -> String:
	return "There is room for a print here."


func _hung(i: int) -> void:
	sound("click", _spots[i].position, -12.0, 1.4)


func _taken(i: int) -> void:
	sound("page", _spots[i].position, -10.0)


func _show() -> void:
	for i: int in _spots.size():
		for old: Node in _spots[i].get_children():
			old.queue_free()
		var print_ := album.at(place(i))
		if not print_.is_empty():
			_dress(_spots[i], print_, i)


func _dress(home: Node3D, print_: Dictionary, _i: int) -> void:
	home.add_child(LullCameraPhoto.mounted(album, print_, true) if bool(print_.folder) else LullCameraPhoto.sheet(album, print_))


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or album == null:
		return
	_wait = LOOK
	var carries := not album.in_hand().is_empty()
	for i: int in _handles.size():
		var here := not album.at(place(i)).is_empty()
		_handles[i].prompt = "Take the picture" if here else _offer(carries)


func _offer(carries: bool) -> String:
	return "Hang it here" if carries else "Look at the empty place"
