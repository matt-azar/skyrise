class_name LibDeskLost
extends LibDeskProp
## The lost property cupboard: two doors over a drawer. Everything in it can be taken, tried
## and put back.

## Each thing's place, on the shelves behind the doors or in the drawer.
const PLACES: Dictionary[String, Array] = {
	"umbrella_black": [Vector3(0, 0.485, -0.145), Vector3(0, PI / 2.0, 0), false], "umbrella_red": [Vector3(0, 0.485, -0.045), Vector3(0, -PI / 2.0, 0), false],
	"skate": [Vector3(0.17, 0.485, 0.11), Vector3(0, 1.25, 0), false], "hat": [Vector3(0.18, 0.998, 0.0), Vector3(0, 0.3, 0), false],
	"spectacles": [Vector3(-0.22, 0.15, 0.02), Vector3(0, 0.25, 0), true], "teeth": [Vector3(0.0, 0.15, 0.05), Vector3(0, -0.2, 0), true], "glove": [Vector3(0.22, 0.15, 0.04), Vector3(0, 0.6, 0), true],
}

var is_open := false
var is_drawn := false
var _doors: Array[Node3D] = []
var _drawer: Node3D
var _things: Dictionary[String, Node3D] = {}


func _ready() -> void:
	const WOOD := "#8a6238 r0.6"
	const PANEL := "#6b4a2c r0.55"
	const GOLD := "#b8924a r0.35 m0.55"
	for side: float in [-1.0, 1.0]:
		var hinge := pivot(Vector3(side * 0.4, 0.49, 0.222))
		part(Ironwork.join([[Ironwork.box(Vector3(0.396, 0.945, 0.022), 0.004, WOOD), Vector3(-side * 0.2, 0.475, 0)], [Ironwork.box(Vector3(0.29, 0.8, 0.01), 0.003, PANEL), Vector3(-side * 0.2, 0.475, 0.01)],
				[Shapes.sphere(Vector3.ONE * 0.028, Blocks.material(GOLD), 12), Vector3(-side * 0.365, 0.45, 0.026)]]), Vector3.ZERO, hinge)
		_doors.append(hinge)
	_drawer = pivot(Vector3(0, 0, 0))
	part(Ironwork.join([[Ironwork.box(Vector3(0.79, 0.33, 0.022), 0.004, WOOD), Vector3(0, 0.287, 0.222)], [Ironwork.box(Vector3(0.7, 0.25, 0.01), 0.003, PANEL), Vector3(0, 0.287, 0.232)], [Ironwork.box(Vector3(0.77, 0.012, 0.4), 0.0, WOOD), Vector3(0, 0.134, 0.02)],
			[Ironwork.box(Vector3(0.012, 0.18, 0.4), 0.0, WOOD), Vector3(-0.38, 0.22, 0.02)], [Ironwork.box(Vector3(0.012, 0.18, 0.4), 0.0, WOOD), Vector3(0.38, 0.22, 0.02)], [Ironwork.box(Vector3(0.12, 0.022, 0.022), 0.008, GOLD), Vector3(0, 0.29, 0.25)]]), Vector3.ZERO, _drawer)
	words("LOST PROPERTY", 0.052, Vector3(0, 1.58, 0.0185), Color("e0bd70"), "serif_bold").shaded = true
	live(func() -> String: return "Open the cupboard" if not is_open else "", Vector3(0.8, 0.94, 0.04), Vector3(0, 0.965, 0.235), func(_player: Player) -> void: show_doors(true))
	for side: float in [-1.0, 1.0]:
		live(func() -> String: return "Close the cupboard" if is_open else "", Vector3(0.04, 0.94, 0.38), Vector3(side * 0.41, 0.965, 0.42), func(_player: Player) -> void: show_doors(false))
	var front := live(func() -> String: return "Close the drawer" if is_drawn else "Open the drawer", Vector3(0.79, 0.33, 0.04), Vector3(0, 0.287, 0.235), func(_player: Player) -> void: show_drawer(not is_drawn), _drawer)
	front.name = "DrawerFront"
	for id: String in PLACES:
		_put(id)
	live(func() -> String: return "Put it back" if is_open and _carried_id() != "" and not PLACES[_carried_id()][2] else "", Vector3(0.74, 0.9, 0.05), Vector3(0, 0.96, 0.18), _give_back)
	live(func() -> String: return "Put it back" if is_drawn and _carried_id() != "" and PLACES[_carried_id()][2] else "", Vector3(0.7, 0.05, 0.36), Vector3(0, 0.27, 0.02), _give_back, _drawer)


func _carried_id() -> String:
	var held := Hands.carried(self) if is_inside_tree() else null
	var id := String(held.id).trim_prefix("lib_lost:") if held != null and String(held.id).begins_with("lib_lost:") else ""
	return id if PLACES.has(id) else ""


## Stands a thing in its place, with a tag that can be read by taking it.
func _put(id: String) -> void:
	var place: Array = PLACES[id]
	var spot := pivot(place[0], _drawer if place[2] else self as Node3D)
	var look := LibDeskLostThings.build(id)
	look.rotation = place[1]
	spot.add_child(look)
	Blocks.light_from_probes(spot)
	_things[id] = spot
	var size: Vector3 = LibDeskLostThings.grab(id)
	live(func() -> String: return "Take the %s" % LibDeskLostThings.name_of(id) if (is_drawn if place[2] else is_open) and _carried_id() == "" else "", size, Vector3(0, size.y / 2.0, 0), _take.bind(id), spot)


func _take(player: Player, id: String) -> void:
	_things[id].hide()
	for pair: Array in _live.duplicate():
		if (pair[0] as Node).get_parent() == _things[id]:
			_live.erase(pair)
	_things[id].queue_free()
	_things.erase(id)
	Hands.of(player).take(LibDeskLostThings.make(id))
	sound("lib_desk_cloth", PLACES[id][0], -9.0)
	Captions.say(self, String((LibDeskWords.all().lost as Dictionary)[id].tag), 5.0)


func _give_back(player: Player) -> void:
	var id := _carried_id()
	if id.is_empty():
		return
	Hands.of(player).discard()
	if not _things.has(id):
		_put(id)
	sound("lib_desk_cloth", PLACES[id][0], -10.0, 0.9)


func show_doors(now: bool) -> void:
	is_open = now
	sound("lib_desk_cupboard", Vector3(0, 0.9, 0.2), -8.0, 1.0 if now else 0.9)
	for i: int in 2:
		create_tween().tween_property(_doors[i], "rotation:y", (1.7 if i == 1 else -1.7) if now else 0.0, 0.45).set_trans(Tween.TRANS_SINE)
	look_again()


func show_drawer(now: bool) -> void:
	is_drawn = now
	sound("lib_desk_drawer_open" if now else "lib_desk_drawer_shut", Vector3(0, 0.3, 0.2), -4.0, 0.75)
	create_tween().tween_property(_drawer, "position:z", 0.34 if now else 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	look_again()
