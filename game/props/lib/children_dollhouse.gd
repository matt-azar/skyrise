class_name LibChildrenDollhouse
extends Prop
## The library again, small: its front opens, each room has a lamp to switch on, and in
## its children's room stands a dollhouse. The wooden figure inside stands where the
## player stood about a minute ago. It never moves while anybody could see it.
##
## The rooms and their furniture are boxes from tools/floors/lib_children.py, which uses
## the same ROOMS. The origin is on the floor, and the front faces +Z.

const LATE := 60.0 ## Seconds the figure is behind.
const EVERY := 2.0
const BASE := 0.62 ## The height of the ground floor above the real one.
const FLOOR := 0.37 ## One storey.
const BACK := -0.2
const FRONT := 0.17
## In the house: from x, to x, storey. In the building: the rect of the room, storey.
const ROOMS: Array[Dictionary] = [
	{"id": "stacks", "name": "the stacks", "x": [-0.72, -0.44], "up": 0, "rect": [-20, -15, -8, 1.3]},
	{"id": "stacks_high", "name": "the upper stacks", "x": [-0.72, -0.44], "up": 1, "rect": [-20, -15, -8, 1.3]},
	{"id": "hall", "name": "the Reading Room", "x": [-0.42, 0.12], "up": 0, "rect": [-20, 1.3, 20, 15]},
	{"id": "bindery", "name": "the bindery", "x": [0.14, 0.42], "up": 0, "rect": [-8, -15, 8, -5]},
	{"id": "maps", "name": "the map room", "x": [0.14, 0.42], "up": 1, "rect": [-8, -15, 8, -5]},
	{"id": "children", "name": "the children's room", "x": [0.44, 0.72], "up": 0, "rect": [8, -15, 20, -5]},
	{"id": "rare", "name": "the rare book room", "x": [0.44, 0.72], "up": 1, "rect": [8, -15, 20, -5]},
]

var is_open := false
var lit: Dictionary = {}
var room := "children" ## Where the figure is.

var _doors: Array[Node3D] = []
var _swing := 0.0
var _hold: Interactable
var _switches: Dictionary[String, Interactable] = {}
var _bulbs: Dictionary[String, MeshInstance3D] = {}
var _lamps: Dictionary[String, OmniLight3D] = {}
var _figure: Node3D
var _place := Vector3(0.52, 0, 0.0)
var _faces := 0.0
var _trail: Array[Dictionary] = []
var _next := 0.0


func _ready() -> void:
	remember()
	_make_front()
	for one: Dictionary in ROOMS:
		_make_lamp(one)
	_figure = pivot(Vector3.ZERO)
	_figure.name = "Figure"
	lathe([Vector2(0.017, 0), Vector2(0.018, 0.004), Vector2(0.013, 0.01), Vector2(0.016, 0.03), Vector2(0.011, 0.062), Vector2(0.005, 0.07), Vector2(0, 0.071)], Vector3.ZERO, "#2b4270 r0.45", _figure)
	ball(0.012, Vector3(0, 0.081, 0), "#d9b98c r0.5", _figure)
	box(Vector3(0.012, 0.009, 0.003), Vector3(0, 0.045, 0.0155), "#e4d9bd r0.9", _figure) # It holds a book.
	_put()
	_hold = handle("Open the dollhouse", Vector3(1.4, 0.75, 0.05), Vector3(0, BASE + 0.4, FRONT + 0.06), func(_p: Player) -> void: open(not is_open))
	_set_doors()


func _make_front() -> void:
	for side: float in [-1.0, 1.0]:
		var door := pivot(Vector3(side * 0.74, BASE, FRONT + 0.02))
		_doors.append(door)
		var mid := -side * 0.37
		var pieces: Array[Array] = [[Ironwork.box(Vector3(0.735, 0.76, 0.016), 0.0, "lib_stone_loose"), Vector3(mid, 0.38, 0)],
			[Ironwork.box(Vector3(0.74, 0.02, 0.03), 0.0, "#b9ac8e r0.8"), Vector3(mid, 0.745, 0.004)], [Ironwork.box(Vector3(0.74, 0.03, 0.028), 0.0, "#8f8570 r0.85"), Vector3(mid, 0.015, 0.004)], [Ironwork.box(Vector3(0.74, 0.01, 0.024), 0.0, "#b9ac8e r0.8"), Vector3(mid, 0.375, 0.002)]]
		for i: int in 5:
			var x := -side * (0.09 + i * 0.14)
			for y: float in [0.12, 0.46]:
				pieces.append([Ironwork.box(Vector3(0.082, 0.2, 0.006), 0.0, "#26304a r0.25"), Vector3(x, y + 0.1, 0.008)])
				pieces.append([Ironwork.box(Vector3(0.09, 0.012, 0.014), 0.0, "#b9ac8e r0.8"), Vector3(x, y - 0.004, 0.012)])
				for bar: float in [-0.02, 0.02]:
					pieces.append([Ironwork.box(Vector3(0.004, 0.2, 0.004), 0.0, "#c39a4a r0.4 m0.7"), Vector3(x + bar, y + 0.1, 0.012)])
				pieces.append([Ironwork.box(Vector3(0.082, 0.004, 0.004), 0.0, "#c39a4a r0.4 m0.7"), Vector3(x, y + 0.13, 0.012)])
			pieces.append([Ironwork.box(Vector3(0.016, 0.7, 0.012), 0.0, "#cfc4a8 r0.8"), Vector3(x + side * 0.07, 0.385, 0.012)])
		pieces.append([Ironwork.box(Vector3(0.012, 0.05, 0.02), 0.0, "lib_brass_loose"), Vector3(-side * 0.725, 0.4, 0.016)])
		part(Ironwork.join(pieces, "lib_children_doll_%d" % int(side)), Vector3.ZERO, door)


func _make_lamp(one: Dictionary) -> void:
	var id := String(one.id)
	var middle := Vector3((float(one.x[0]) + float(one.x[1])) / 2.0, BASE + FLOOR * int(one.up) + (0.6 if id == "hall" else 0.27), -0.02)
	tube([middle + Vector3(0, 0.02, 0), middle + Vector3(0, 0.1, 0)], 0.0015, "#c39a4a r0.4 m0.8")
	_bulbs[id] = ball(0.017, middle, "#8d8676 r0.4")
	var light := lamp(middle + Vector3(0, -0.02, 0.03), Color("ffc985"), 0.42 if id != "hall" else 0.6, 0.46 if id != "hall" else 0.75)
	light.distance_fade_begin = 5.0
	light.distance_fade_length = 1.0
	light.visible = false
	_lamps[id] = light
	_switches[id] = handle("Turn on the light in %s" % one.name, Vector3(float(one.x[1]) - float(one.x[0]) - 0.02, 0.34 if id != "hall" else 0.7, 0.05), Vector3(middle.x, BASE + FLOOR * int(one.up) + (0.18 if id != "hall" else 0.36), FRONT - 0.04), func(_p: Player) -> void: light_up(id, not lit.get(id, false)))


func light_up(id: String, on: bool, quietly := false) -> void:
	lit[id] = on
	_lamps[id].visible = on
	_bulbs[id].mesh.surface_set_material(0, Blocks.material("#ffd694 r0.4 g3.5" if on else "#8d8676 r0.4"))
	for one: Dictionary in ROOMS:
		if one.id == id:
			_switches[id].prompt = ("Turn off the light in %s" if on else "Turn on the light in %s") % one.name
	if not quietly:
		sound("lib_children_click", _bulbs[id].position, -12.0, 1.7)


func open(on: bool, quietly := false) -> void:
	is_open = on
	_hold.prompt = "Close the dollhouse" if on else "Open the dollhouse"
	if quietly:
		_swing = 1.0 if on else 0.0
	else:
		sound("lib_children_drawer", Vector3(0, BASE + 0.4, 0.2), -9.0, 1.3)
	_set_doors()


func _set_doors() -> void:
	var turn := smoothstep(0.0, 1.0, _swing) * 2.05
	_doors[0].rotation.y = -turn
	_doors[1].rotation.y = turn
	# While open, the handle is the front's edge, out of the way of the rooms.
	var at := _hold.get_child(0) as CollisionShape3D
	(at.shape as BoxShape3D).size = Vector3(1.4, 0.75, 0.05) if not is_open else Vector3(1.5, 0.12, 0.3)
	at.position = Vector3.ZERO if not is_open else Vector3(0, -0.47, -0.05)
	for id: String in _switches:
		_switches[id].enabled = is_open
		_switches[id].collision_layer = Interactable.LAYER if is_open else 0


func _process(delta: float) -> void:
	var goal := 1.0 if is_open else 0.0
	if _swing != goal:
		_swing = move_toward(_swing, goal, delta * 1.1)
		_set_doors()
	_next -= delta
	if _next > 0.0:
		return
	_next = EVERY
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	note(player.global_position, player.yaw)
	while _trail.size() > 1 and float(_trail[1].left) <= 0.0:
		_trail.pop_front()
	for was: Dictionary in _trail:
		was.left = float(was.left) - EVERY
	if float(_trail[0].left) <= 0.0:
		follow(_trail[0])


## Remembers where the player is now.
func note(at: Vector3, yaw: float) -> void:
	_trail.append({"at": at, "yaw": yaw, "left": LATE})


## Moves the figure to a place in the building, unless somebody could see it go.
func follow(was: Dictionary) -> void:
	var found := find(was.at)
	if found.is_empty() or (found.at as Vector3).distance_to(_place) < 0.012 and found.id == room:
		return
	var library := Lanthorn.of(self)
	if is_open and library != null and (library.is_watched(_figure.global_position + Vector3.UP * 0.05) or library.is_watched(to_global((found.at as Vector3) + Vector3.UP * 0.05))):
		return
	room = found.id
	_place = found.at
	_faces = float(was.yaw) + PI
	_put()


## The place in the house for one in the building: {"id", "at"}, or nothing for the
## stairs, the elevator and the city.
func find(at: Vector3) -> Dictionary:
	var up := 1 if at.y > Building.elevation(28) + 4.0 else 0
	for one: Dictionary in ROOMS:
		var rect: Array = one.rect
		var is_hall: bool = one.id == "hall"
		if (up != int(one.up) and not is_hall) or at.x < rect[0] or at.x > rect[2] or at.z < rect[1] or at.z > rect[3]:
			continue
		var across: float = (at.x - rect[0]) / (rect[2] - rect[0])
		var deep: float = (at.z - rect[1]) / (rect[3] - rect[1])
		if is_hall: # The building's back wall is the north. In the Reading Room that is the way in.
			deep = clampf(deep, 0.0, 0.12) if up == 1 else deep
		return {"id": one.id, "at": Vector3(lerpf(float(one.x[0]) + 0.03, float(one.x[1]) - 0.03, across), BASE + 0.006 + FLOOR * maxi(int(one.up), up if is_hall else 0), lerpf(BACK + 0.04, FRONT - 0.05, deep))}
	return {}


func _put() -> void:
	if _place.y < 0.1: # Before the player has been anywhere
		_place = Vector3(0.56, BASE + 0.006, 0.05)
	_figure.position = _place
	_figure.rotation.y = _faces


func capture() -> Variant:
	return {"open": is_open, "lit": lit, "room": room, "at": [_place.x, _place.y, _place.z], "faces": _faces}


func restore(state: Variant) -> void:
	var saved: Dictionary = state
	for id: String in saved.get("lit", {}):
		if _lamps.has(id):
			light_up(id, bool(saved.lit[id]), true)
	open(bool(saved.get("open", false)), true)
	room = String(saved.get("room", room))
	var at: Array = saved.get("at", [0.56, BASE + 0.006, 0.05])
	_place = Vector3(at[0], at[1], at[2])
	_faces = float(saved.get("faces", 0.0))
	_put()
