class_name LullCameraAlbum
extends Prop
## Everything the camera girl's camera has taken: plates in the bag, negatives on
## file and prints, wherever they hang. The prop is the wire basket of loose prints.
##
## A plate is {"id", "place", "low", "high"}. Its picture is a small file beside the save.
## A print is {"id", "place", "low", "high", "number", "dark", "pale", "stain", "fog", "wet",
## "trimmed", "folder", "where"}. `where` is "basket", "hand", or a peg, a hook or the
## press, such as "line:2". A print that is lost turns up in the basket.

signal changed

const GROUP := &"lull_camera_album"
const BAG := 6 ## Plates the camera takes along.
const FILED := 10 ## Negatives kept.
const PRINTS := 12
const SIZE := Vector2i(480, 384)
const BATH := 9.0 ## Seconds that plates spend in the tank.

var plates: Array = []
var negatives: Array = []
var prints: Array = []
var bathing: Array = []
var bath := 0.0
var taken := 0 ## Pictures ever taken.
var peopled := 0 ## How many of them could have had somebody in them.

var _next := 1
var _shown: Dictionary[String, Texture2D] = {}
var _pile: Node3D
var _handle: Interactable


static func of(node: Node) -> LullCameraAlbum:
	return node.get_tree().get_first_node_in_group(GROUP) as LullCameraAlbum if node.is_inside_tree() else null


static func folder() -> String:
	return Save.directory.path_join("jazz_camera")


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	_pile = pivot(Vector3(0, 0.022, 0))
	_handle = handle("Look through the prints", Vector3(0.34, 0.12, 0.28), Vector3(0, 0.06, 0), _take_top)
	changed.connect(_lay_pile)
	set_process(false)
	_lay_pile()


func capture() -> Variant:
	return {"plates": plates, "negatives": negatives, "prints": prints, "bathing": bathing, "bath": bath, "taken": taken, "peopled": peopled, "next": _next}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	plates = saved.get("plates", [])
	negatives = saved.get("negatives", [])
	prints = saved.get("prints", [])
	bathing = saved.get("bathing", [])
	bath = float(saved.get("bath", 0.0))
	taken = int(saved.get("taken", 0))
	peopled = int(saved.get("peopled", 0))
	_next = int(saved.get("next", 1))
	_shown.clear()
	for list: Array in [plates, negatives, prints, bathing]: # A file may be gone.
		list.assign(list.filter(func(entry: Dictionary) -> bool: return FileAccess.file_exists(_path(entry.id))))
	for print_: Dictionary in prints:
		if print_.where in ["hand", "table"]:
			print_.where = "basket"
	set_process(not bathing.is_empty())
	changed.emit()


# --- Plates


func left_in_bag() -> int:
	return BAG - plates.size()


## Keeps a new picture. The levels say what counts as black and as white in it.
func add_plate(picture: Image, place: String) -> Dictionary:
	taken += 1
	var id := "p%d" % _next
	_next += 1
	var levels := _levels(picture)
	var plate := {"id": id, "place": place, "low": levels.x, "high": levels.y}
	DirAccess.make_dir_recursive_absolute(folder())
	picture.save_webp(_path(id), true, 0.86)
	plates.append(plate)
	changed.emit()
	return plate


## Puts the bag's plates in the tank. In white light they are ruined. Returns how many there were.
func bathe(is_dark: bool) -> int:
	var count := plates.size()
	if is_dark:
		bathing.append_array(plates)
		bath = BATH
		set_process(true)
	plates = []
	_tidy()
	changed.emit()
	return count


## White light got in. Returns how many plates it ruined.
func spoil() -> int:
	var count := bathing.size()
	bathing = []
	set_process(false)
	if count > 0:
		_tidy()
		changed.emit()
	return count


func _process(delta: float) -> void:
	bath -= delta
	if bath > 0.0:
		return
	set_process(false)
	negatives.append_array(bathing)
	bathing = []
	while negatives.size() > FILED:
		negatives.pop_front()
	_tidy()
	changed.emit()


# --- Prints


## Makes a print from a negative. `look` holds "dark", "pale", "stain" and "fog".
func add_print(plate: Dictionary, look: Dictionary) -> Dictionary:
	var number := 1
	for other: Dictionary in prints:
		number = maxi(number, int(other.number) + 1)
	var made := {"id": plate.id, "place": plate.place, "low": plate.low, "high": plate.high, "number": number, "dark": look.get("dark", 0.0), "pale": look.get("pale", 0.0),
			"stain": look.get("stain", 0.0), "fog": look.get("fog", 0.0), "wet": true, "trimmed": false, "folder": false, "where": "hand"}
	while prints.size() >= PRINTS: # The oldest loose one goes.
		var loose := prints.filter(func(entry: Dictionary) -> bool: return entry.where == "basket")
		prints.erase(loose[0] if not loose.is_empty() else prints[0])
	prints.append(made)
	_tidy()
	changed.emit()
	return made


func move(print_: Dictionary, where: String) -> void:
	print_.where = where
	changed.emit()


## The print that hangs at a place, or an empty one.
func at(where: String) -> Dictionary:
	for print_: Dictionary in prints:
		if print_.where == where:
			return print_
	return {}


## The print the player is carrying, or an empty one.
func in_hand() -> Dictionary:
	var held := Hands.carried(self)
	return held.data.print if held != null and held.id == LullCameraPhoto.ID else {}


## Hands the player a print from wherever it was.
func give(by: Player, print_: Dictionary) -> void:
	var held := LullCameraPhoto.held(self, print_)
	print_.where = "hand"
	held.tree_exited.connect(func() -> void: _lost.call_deferred(held, print_))
	Hands.of(by).take(held)
	changed.emit()


## Takes the print out of the player's hands and hangs it somewhere.
func take_from(by: Player, where: String) -> Dictionary:
	var print_ := in_hand()
	if print_.is_empty():
		return {}
	print_.where = where # First, or it would count as lost.
	Hands.of(by).discard()
	changed.emit()
	return print_


func texture(id: String) -> Texture2D:
	if not _shown.has(id):
		var picture := Image.load_from_file(_path(id)) if FileAccess.file_exists(_path(id)) else null
		if picture == null:
			picture = Image.create_empty(8, 8, false, Image.FORMAT_RGB8)
		picture.generate_mipmaps()
		_shown[id] = ImageTexture.create_from_image(picture)
	return _shown[id]


func _lost(held: Held, print_: Dictionary) -> void:
	if is_inside_tree() and print_.where == "hand" and (not is_instance_valid(held) or held.is_queued_for_deletion()):
		move(print_, "basket")


func _take_top(by: Player) -> void:
	if not in_hand().is_empty():
		take_from(by, "basket")
		sound("page", Vector3(0, 0.05, 0), -10.0, 1.1)
		return
	var loose := prints.filter(func(entry: Dictionary) -> bool: return entry.where == "basket")
	if loose.is_empty():
		Captions.say(self, "Empty. Loose prints end up here.")
		return
	prints.erase(loose[0]) # To the back of the pile, for next time.
	prints.append(loose[0])
	sound("page", Vector3(0, 0.05, 0), -10.0)
	give(by, loose[0])


func _lay_pile() -> void:
	for old: Node in _pile.get_children():
		old.queue_free()
	var i := 0
	for print_: Dictionary in prints:
		if print_.where == "basket":
			var sheet := LullCameraPhoto.sheet(self, print_)
			sheet.transform = Transform3D(Basis.from_euler(Vector3(-PI / 2.0, 0.0, sin(i * 2.1) * 0.06)), Vector3(sin(i * 1.7) * 0.008, i * 0.0025, cos(i * 2.9) * 0.008))
			_pile.add_child(sheet)
			i += 1


# --- Files


static func _path(id: String) -> String:
	return folder().path_join(id + ".webp")


## Throws away pictures that no plate, negative or print needs any more.
func _tidy() -> void:
	var needed := {}
	for list: Array in [plates, negatives, prints, bathing]:
		for entry: Dictionary in list:
			needed[String(entry.id)] = true
	for file: String in DirAccess.get_files_at(folder()) if DirAccess.dir_exists_absolute(folder()) else PackedStringArray():
		if not needed.has(file.get_basename()):
			DirAccess.remove_absolute(folder().path_join(file))
	for id: String in _shown.keys():
		if not needed.has(id):
			_shown.erase(id)


## The brightness of the darkest and the brightest few hundredths of a picture, from 0 to 1.
static func _levels(picture: Image) -> Vector2:
	var small := picture.duplicate() as Image
	small.convert(Image.FORMAT_L8)
	small.resize(60, 48, Image.INTERPOLATE_BILINEAR)
	var dots := Array(small.get_data())
	dots.sort()
	var low: float = dots[int(dots.size() * 0.03)] / 255.0
	var high: float = dots[int(dots.size() * 0.985)] / 255.0
	return Vector2(minf(low, 0.3), clampf(high, low + 0.22, 1.0))
