class_name LibWallsBook
extends Prop
## The Lanthorn Book, overdue since 1931. It is blank but for its first line and
## what other hands have added. The player may add one line and carry it down to
## the desk. A clean place in the dust is left where it was.
##
## Lanthorn.memory.lanthorn_book is {"line", "date", "where"}, where being "study",
## "out" or "returned".

const KEY := "lanthorn_book"
const FIRST := "This book belongs to the readers of the Lanthorn Library."
const HANDS: Array = [["I came in out of the rain and read until four.", "T. Bell, March 1912", "2a2622"], ["The streetcars had stopped. Thank you for the chair.", "R. Osei, November 1918", "3a2a5a"],
	["I read here after my shift.", "M. Dunne, 1931", "1f3a30"], ["I finished Middlemarch tonight.", "Seat 14, 1977", "25356b"]]
const LAST := "I brought this back to the desk."
const CLOTH := "#22355c"
const LONGEST := 64
const SIZE := Vector3(0.17, 0.235, 0.036)

var _body: Node3D
var _clean: MeshInstance3D
var _open: Interactable
var _reading: LibWallsReading


func _ready() -> void:
	_body = pivot(Vector3.ZERO)
	_body.rotation.y = 0.06
	_body.add_child(_volume())
	_clean = box(Vector3(SIZE.x + 0.004, 0.0008, SIZE.y + 0.004), Vector3(0, 0.0004, 0), "#2d4674 r0.45")
	_open = handle("Open The Lanthorn Book", Vector3(0.2, 0.06, 0.26), Vector3(0, 0.03, 0), func(player: Player) -> void: open_book(player))
	LibWallsKit.when_restored(self, _come_home)
	var library := Lanthorn.of(self)
	if library != null:
		library.news.connect(func(what: StringName, about: Dictionary) -> void:
			if what == &"returned" and String(about.get("id", "")) == KEY:
				_state()["where"] = "returned"
				_show())
	_show()


static func _volume() -> Node3D:
	return LibVolume.build({"title": "The Lanthorn Book", "mark": "1", "cloth": CLOTH, "size": [SIZE.x, SIZE.y, SIZE.z]})


func _state() -> Dictionary:
	return LibWallsKit.memory(self).get_or_add(KEY, {"line": "", "date": "", "where": "study"})


## Nobody loses it: a copy that was put down somewhere is back here on the next visit.
func _come_home() -> void:
	if LibWallsKit.memory(self).get("overdue_back", false): # The desk has it.
		_state()["where"] = "returned"
	elif String(_state().get("where", "study")) == "out" and not Hands.has(self, KEY):
		_state()["where"] = "study"
	_show()


func _show() -> void:
	var where := String(_state().get("where", "study"))
	_body.visible = where == "study"
	_clean.visible = where != "study"
	_open.enabled = _body.visible
	_open.collision_layer = Interactable.LAYER if _body.visible else 0


## Opens it before the eyes. Also what F does with the book in the hand.
func open_book(player: Player) -> void:
	_reading = LibWallsLanthornReading.new()
	add_child(_reading)
	(_reading as LibWallsLanthornReading).read(player, _state(), not Hands.has(self, KEY))
	(_reading as LibWallsLanthornReading).wanted.connect(func() -> void: take(player))


func reading() -> LibWallsLanthornReading:
	return _reading as LibWallsLanthornReading if is_instance_valid(_reading) else null


func take(player: Player) -> void:
	_state()["where"] = "out"
	Hands.of(player).take(make_held())
	Lanthorn.stamp(self, "overdue")
	sound("moby_library_shelve", Vector3.ZERO, -9.0)
	_show()


func make_held() -> Held:
	var held := Held.new(StringName(KEY), "The Lanthorn Book", Vector3(SIZE.x, SIZE.z, SIZE.y))
	held.verb = "Read"
	held.mass = 0.7
	held.pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(52), deg_to_rad(-12), 0)), Vector3(0.2, -0.27, -0.48))
	held.data = _state()
	held.add_child(_volume())
	held.on_use = func(player: Player) -> void:
		var library := Lanthorn.of(player)
		var made := LibWallsLanthornReading.new()
		(library.get_parent() if library != null else player.get_parent()).add_child(made)
		made.read(player, held.data, false)
	return held
