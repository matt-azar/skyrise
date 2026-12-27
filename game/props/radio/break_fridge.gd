extends "res://game/props/hinged.gd"
## The staff refrigerator. The labeled lunches can be taken and eaten.

## Name on the label, where it stands, color, and what eating it is like.
const LUNCHES: Array[Dictionary] = [
	{"name": "TILLEY", "at": Vector3(-0.13, 1.06, 0.02), "size": Vector3(0.13, 0.2, 0.09), "color": "#a8845a r0.9", "bites": ["A cheese and pickle sandwich.", "The other half of the sandwich.", "An apple."]},
	{"name": "DEL", "at": Vector3(0.13, 1.06, 0.0), "size": Vector3(0.2, 0.08, 0.14), "color": "#1f6a6c r0.3", "bites": ["Cold lasagna.", "There is some left.", "The dish is empty."]},
	{"name": "FENN", "at": Vector3(-0.1, 0.72, 0.02), "size": Vector3(0.18, 0.09, 0.15), "color": "#d8a13a r0.3", "bites": ["Rice and beans.", "There is some left.", "The dish is empty."]},
	{"name": "THURSDAY", "at": Vector3(0.14, 0.72, 0.0), "size": Vector3(0.12, 0.13, 0.12), "color": "#e8dcc0 r0.3", "bites": ["Cold pea soup.", "There is some left.", "The jar is empty."]},
]

var _eaten: Array = []
var _places: Array[Node3D] = []
var _picks: Array[Interactable] = []


func _ready() -> void:
	door = Vector3(0.72, 1.6, 0.05)
	at = Vector3(0, 0.92, 0.305)
	material = "#b8532a r0.25"
	title = "the refrigerator"
	angle = 115.0
	super()
	dress_door("chrome", 0.04)
	var face := door.z / 2.0 + 0.008
	var across := -(1.0 if right else -1.0) * door.x / 2.0
	rounded(Vector3(door.x - 0.08, 0.022, 0.014), 0.006, Vector3(across, 1.1 - at.y, face), "chrome", _hinge)
	rounded(Vector3(0.16, 0.045, 0.008), 0.003, Vector3(across, 1.45 - at.y, face), "#efe6d2 r0.3", _hinge)
	rounded(Vector3(0.11, 0.014, 0.004), 0.002, Vector3(across, 1.45 - at.y, face + 0.005), "chrome", _hinge)
	for i: int in LUNCHES.size():
		_eaten.append(false)
		var place := pivot(LUNCHES[i].at)
		place.add_child(_lunch(LUNCHES[i]))
		Blocks.light_from_probes(place)
		_places.append(place)
		var size: Vector3 = LUNCHES[i].size
		_picks.append(handle("Take the lunch marked " + LUNCHES[i].name, size + Vector3.ONE * 0.02, Vector3(0, size.y / 2.0, 0), _on_pick.bind(i), place))
	_show_lunches()


func capture() -> Variant:
	return {"open": is_open, "eaten": _eaten}


func restore(state: Variant) -> void:
	_eaten = (state.eaten as Array).duplicate()
	super(state.open)
	_show_lunches()


func _swing(now: bool, instant := false) -> void:
	super(now, instant)
	_show_lunches()


func _show_lunches() -> void:
	for i: int in _places.size():
		_places[i].visible = not _eaten[i]
		_picks[i].enabled = is_open and not _eaten[i]


func _on_pick(player: Player, which: int) -> void:
	var lunch: Dictionary = LUNCHES[which]
	_eaten[which] = true
	_show_lunches()
	var held := Held.new(&"lunch", "Lunch marked " + String(lunch.name), lunch.size)
	held.add_child(_lunch(lunch))
	held.verb = "Eat"
	held.data = {"bites": 0, "owner": lunch.name}
	held.on_use = func(eater: Player) -> void:
		var bite: int = held.data.bites
		held.data.bites = bite + 1
		Sounds.play(eater.camera, "bite", Vector3(0, -0.1, -0.3), -10.0, 0.85)
		Captions.say(eater, lunch.bites[mini(bite, 2)])
		if bite >= 2:
			Hands.of(eater).discard()
	Hands.of(player).take(held)
	sound("radio_card", lunch.at, -6.0, 0.6)


static func _lunch(lunch: Dictionary) -> Node3D:
	var size: Vector3 = lunch.size
	var node := Node3D.new()
	var body := MeshInstance3D.new()
	body.mesh = Blocks.rounded_mesh(size, 0.012, lunch.color)
	body.position.y = size.y / 2.0
	node.add_child(body)
	if lunch.name == "TILLEY": # A bag, folded over at the top.
		var fold := MeshInstance3D.new()
		fold.mesh = Blocks.rounded_mesh(Vector3(size.x * 1.02, 0.035, size.z * 0.5), 0.008, lunch.color)
		fold.position.y = size.y
		node.add_child(fold)
	else:
		var lid := MeshInstance3D.new()
		lid.mesh = Blocks.rounded_mesh(Vector3(size.x * 1.05, 0.016, size.z * 1.05), 0.006, "#efe6d2 r0.4")
		lid.position.y = size.y
		node.add_child(lid)
	var tag := MeshInstance3D.new()
	tag.mesh = Blocks.box_mesh(Vector3(size.x * 0.8, 0.036, 0.001), "#f4eedc r0.8")
	tag.position = Vector3(0, size.y * 0.52, size.z / 2.0 + 0.001)
	node.add_child(tag)
	var label := Label3D.new()
	label.text = lunch.name
	label.font = Lettering.font("hand")
	label.font_size = 48
	label.pixel_size = minf(0.0007, size.x * 0.72 / (String(lunch.name).length() * 22.0))
	label.outline_size = 0
	label.modulate = Color("25356b")
	label.position = tag.position + Vector3(0, 0, 0.002)
	node.add_child(label)
	return node
