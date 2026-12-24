extends Prop
## The key rack. Every key can be taken and hung up again.

var gone: Array = []

var _keys: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	var board := BowlingAssembly.new()
	board.text("KEYS", 0.03, Vector3(-0.22, 0.6425, 0.031), GymClub.WHITE, "round")
	board.text("ASK FIRST", 0.018, Vector3(0.22, 0.6425, 0.031), GymClub.YELLOW, "bold")
	var all: Array = GymReception.data().keys
	for i: int in all.size():
		var at := _at(i)
		board.tube([at + Vector3(0, 0.02, 0), at + Vector3(0, 0.014, 0.022), at + Vector3(0, 0.024, 0.03)], 0.003, GymReception.CHROME)
		board.rounded(Vector3(0.134, 0.022, 0.003), 0.001, at + Vector3(0, 0.055, 0.0015), GymClub.WHITE)
		board.text(all[i][0], 0.0135, at + Vector3(0, 0.055, 0.0035), GymClub.INK, "bold")
		var key := pivot(at + Vector3(0, 0.012, 0.02))
		part(_key_mesh(i), Vector3.ZERO, key)
		_keys.append(key)
		_handles.append(handle("", Vector3(0.12, 0.2, 0.06), at + Vector3(0, -0.02, 0.03), func(player: Player) -> void: _use(i, player)))
	part(board.build(), Vector3.ZERO)
	_show()


func capture() -> Variant:
	return gone


func restore(state: Variant) -> void:
	gone = (state as Array).map(func(i: Variant) -> int: return int(i))
	_show()


func _at(i: int) -> Vector3:
	return Vector3(-0.225 + (i % 4) * 0.15, 0.48 - (i / 4) * 0.3, 0.02)


func _title(i: int) -> String:
	var name_: String = GymReception.data().keys[i][0]
	return name_.capitalize().replace("Otis S", "Otis's")


func _show() -> void:
	for i: int in _keys.size():
		_keys[i].visible = i not in gone
		_handles[i].prompt = ("Hang up the key" if i in gone else "Take the key: ") + ("" if i in gone else _title(i).to_lower().replace("otis", "Otis"))


func _use(i: int, player: Player) -> void:
	if i in gone:
		if Hands.has(self, "gym_key:%d" % i):
			Hands.of(player).discard()
		elif Hands.has(self, "gym_key"):
			Captions.say(self, "Wrong hook.")
			return
		gone.erase(i) # Or somebody else brought it back.
	else:
		gone.append(i)
		var key := Held.new(StringName("gym_key:%d" % i), "Key: " + _title(i).to_lower().replace("otis", "Otis"), Vector3(0.05, 0.02, 0.1))
		key.pose = Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.14, -0.1, -0.34))
		part(_key_mesh(i), Vector3(0, 0.05, 0), key)
		key.verb = "Read the tag"
		var says: String = GymReception.data().keys[i][1]
		key.on_use = func(by: Player) -> void: Captions.say(by, says)
		Hands.of(player).take(key)
	sound("gym_reception_keys", _at(i), -8.0, randf_range(0.95, 1.05))
	_show()


## A brass-free club: steel keys on colored plastic tags.
func _key_mesh(i: int) -> Mesh:
	var made := BowlingAssembly.new()
	var color: String = [GymClub.COBALT, GymClub.ORANGE, GymClub.YELLOW, GymClub.GREEN][i % 4]
	made.tube([Vector3(0, 0, 0), Vector3(0.007, -0.01, 0), Vector3(0, -0.02, 0), Vector3(-0.007, -0.01, 0), Vector3(0, 0, 0)], 0.0011, GymReception.CHROME, 6)
	made.rounded(Vector3(0.03, 0.05, 0.004), 0.0018, Vector3(0.006, -0.046, 0.004), color)
	made.cylinder(0.0125, 0.003, Vector3(-0.011, -0.032, 0.0), GymReception.CHROME, Vector3(90, 0, 0))
	made.box(Vector3(0.005, 0.044, 0.0024), Vector3(-0.013, -0.064, 0.0), GymReception.CHROME, Vector3(0, 0, -5))
	for tooth: int in 3:
		made.box(Vector3(0.006 - tooth % 2 * 0.002, 0.005, 0.0022), Vector3(-0.0185, -0.066 - tooth * 0.007, 0.0), GymReception.CHROME)
	made.text(str(i + 1), 0.024, Vector3(0.006, -0.046, 0.0064), GymClub.WHITE if i % 4 != 2 else GymClub.INK, "bold")
	return made.build()
