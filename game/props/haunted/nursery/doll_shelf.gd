class_name HauntedDollShelf
extends HauntedNursery
## Dolls in rows. When you come in they face the door, waiting. Each time you
## look away they turn to you, and while Pip hides they all look where she is.
## The shelves are the prop's boxes.

## Heights of the boards.
@export var boards: Array = [0.5, 1.12, 1.74]
@export var across := 5
@export var width := 2.4
@export var z := 0.0
## Which dolls these are. The same number always gives the same dolls.
@export var family := 1
## Where the door is, in plan coordinates.
@export var door_at := Vector3(12.3, 1.4, 13.4)
## The number of the first doll in data/haunted_nursery.json.
@export var first := 0

const HAIR: Array[String] = ["6a4024", "c8a050", "241a16", "8a4422", "b0502c", "4a2c1c", "d8c088"]
const DRESSES: Array[String] = ["7a2f3c", "2f4a6a", "e0d0b0", "3c5a40", "5a3a5e", "a8703a", "d8c4c4", "26262e", "8a8a5a", "b05a5a"]
const PRINTS: Array[String] = ["plain", "check", "sprig", "stripe", "plain", "sprig"]
const FACES: Array[String] = ["rose", "pale", "smile", "crack", "rose", "dark", "pale"]
const EYES: Array[String] = ["blue", "brown", "gray", "green"]
const STYLES: Array[String] = ["ringlets", "fringe", "braids", "bob", "bun", "ringlets"]

var dolls: Array[HauntedDoll] = []

var _station: PropStation
var _at := 0
var _names: Array = []
var _tick := 0.0
var _met := false
var _hidden_at := Vector3.INF
var _asleep := false


func _ready() -> void:
	_names = Building.read_json("res://data/haunted_nursery.json").get("dolls", [])
	var dice := RandomNumberGenerator.new()
	dice.seed = family * 97
	for row: int in boards.size():
		for i: int in across:
			var look := {"face": _pick(FACES, dice), "eyes": _pick(EYES, dice), "hair": _pick(STYLES, dice), "hair_color": _pick(HAIR, dice),
					"dress": _pick(DRESSES, dice), "print": _pick(PRINTS, dice), "sash": _pick(DRESSES, dice), "sits": row == 0 and dice.randf() < 0.6 or dice.randf() < 0.22,
					"size": dice.randf_range(0.9, 1.08), "arms": "lap" if dice.randf() < 0.4 else ""}
			if look.face == "dark":
				look.hair_color = "16110e"
			var roll := dice.randf()
			if roll < 0.24:
				look.bonnet = true
			elif roll < 0.6:
				look.bow = _pick(DRESSES, dice)
			elif roll < 0.72 and not look.sits:
				look.boy = true
				look.hair = "short"
				look.face = "boy"
				look.erase("bow")
			var at := Vector3((i - (across - 1) / 2.0) * width / across + dice.randf_range(-0.015, 0.015), float(boards[row]), z + (-0.02 if not look.sits else -0.05))
			dolls.append(HauntedDoll.make(self, at, look, dice.randf_range(-0.12, 0.12)))
	for doll: HauntedDoll in dolls:
		doll.look_toward(_door())
	_station = station("Look at the dolls", "A and D: the next doll", Vector3(width, float(boards[-1]) - float(boards[0]) + 0.6, 0.5), Vector3(0, (float(boards[-1]) + float(boards[0])) / 2.0 + 0.25, z), Vector3(0, 1.5, 1.2), Vector3(0, 1.4, 0))
	_station.began.connect(func() -> void:
		_at = _nearest()
		_go())
	_station.pressed.connect(func(event: InputEvent) -> void:
		var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
		var rows := int(event.is_action_pressed(&"forward")) - int(event.is_action_pressed(&"back"))
		if step != 0 or rows != 0:
			_at = posmod(_at + step + rows * across, dolls.size())
			_go())
	FloorManager.when_complete(_listen)


func _listen() -> void:
	var there := house()
	if there == null:
		return
	there.news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"pip_hides" and about.get("room") == "dolls":
			for node: Node in get_tree().get_nodes_in_group(HauntedHideaway.GROUP):
				if (node as HauntedHideaway).spot == about.spot:
					_hidden_at = (node as Node3D).global_position + Vector3.UP * 0.3
		elif what == &"pip_found":
			_hidden_at = Vector3.INF)


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.2
	var there := house()
	if there == null:
		return
	var far := away()
	if far > 14.0:
		_met = false # They go back to watching the door.
		for doll: HauntedDoll in dolls:
			doll.look_toward(_door())
		_tick = 1.0
		return
	if there.is_at_peace():
		if not _asleep:
			_asleep = true
			for doll: HauntedDoll in dolls:
				doll.turn_head(0.0, -0.3)
				doll.close_eyes(1.0)
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var goal := _hidden_at if _hidden_at != Vector3.INF else camera.global_position
	var seen := 0
	for doll: HauntedDoll in dolls:
		if camera.is_position_in_frustum(doll.eyes_at()) and there.is_watched(doll.eyes_at()):
			seen += 1
		elif _met or _hidden_at != Vector3.INF:
			doll.look_toward(goal)
	if seen > 2 and there.player_place() == "dolls":
		_met = true # You have been seen seeing them.


func _go() -> void:
	var doll := dolls[_at]
	var face := doll.eyes_at()
	var out := global_basis * Vector3(0, 0.02, 0.42)
	_station.aim(Transform3D(Basis.looking_at(-out + Vector3(0, -0.02, 0)), face + out))
	if not _names.is_empty():
		var one: Array = _names[(first + _at) % _names.size()]
		_station.say_hint("%s. %s" % [one[0], one[1]])
	if _may_wink():
		doll.close_eyes(1.0)
		if await pause(0.5):
			doll.close_eyes(0.0)


func _may_wink() -> bool:
	return (_at * 5 + family) % 7 == 3


func _nearest() -> int:
	var eye := get_viewport().get_camera_3d()
	var best := 0
	var least := INF
	for i: int in dolls.size():
		var way := dolls[i].eyes_at() - eye.global_position
		var off := way.normalized().angle_to(-eye.global_basis.z)
		if off < least:
			least = off
			best = i
	return best


func _door() -> Vector3:
	return (get_parent() as Node3D).to_global(Vector3(door_at.x, position.y + door_at.y, door_at.z)) if get_parent() is Node3D else to_global(Vector3(0, 1, 3))


func _pick(from: Array[String], dice: RandomNumberGenerator) -> String:
	return from[dice.randi_range(0, from.size() - 1)]
