extends Prop
## The canteen's refrigerator: milk, gelatin, and two things with other people's names on.

const SIZE := Vector3(0.74, 1.62, 0.66)
const STOCK: Array[Array] = [["milk", Vector3(-0.2, 1.06, 0.12)], ["milk", Vector3(-0.09, 1.06, 0.14)], ["milk", Vector3(0.02, 1.06, 0.12)], ["jelly", Vector3(-0.17, 0.78, 0.12)], ["jelly", Vector3(-0.03, 0.78, 0.14)], ["jelly", Vector3(0.11, 0.78, 0.12)]]

var is_open := false
var gone: Array = []
var looked := false

var _door: Node3D
var _items: Array[MeshInstance3D] = []
var _handles: Array[Interactable] = []
var _pull: Interactable
var _light: MeshInstance3D
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	var enamel := "#e9e4d3 r0.25"
	var half := SIZE / 2.0
	var parts: Array = [
		[LabTalksKit.box(Vector3(0.05, SIZE.y - 0.1, SIZE.z - 0.06), enamel), Vector3(-half.x + 0.025, 0.1 + (SIZE.y - 0.1) / 2.0, -0.03)], [LabTalksKit.box(Vector3(0.05, SIZE.y - 0.1, SIZE.z - 0.06), enamel), Vector3(half.x - 0.025, 0.1 + (SIZE.y - 0.1) / 2.0, -0.03)],
		[LabTalksKit.box(Vector3(SIZE.x, SIZE.y - 0.1, 0.05), enamel), Vector3(0, 0.1 + (SIZE.y - 0.1) / 2.0, -half.z + 0.025)], [LabTalksKit.soft(Vector3(SIZE.x, 0.09, SIZE.z - 0.04), 0.03, enamel), Vector3(0, SIZE.y - 0.045, -0.02)],
		[LabTalksKit.box(Vector3(SIZE.x, 0.44, SIZE.z - 0.06), enamel), Vector3(0, 0.32, -0.03)], [LabTalksKit.box(Vector3(SIZE.x - 0.08, 0.1, SIZE.z - 0.12), LabTalksKit.DARK), Vector3(0, 0.05, -0.03)]]
	for y: float in [0.56, 0.77, 1.05, 1.3]:
		parts.append([LabTalksKit.box(Vector3(SIZE.x - 0.1, 0.006, 0.5), "#c9d2d0 r0.3 m0.5"), Vector3(0, y, 0.0)])
	# What nobody else may eat.
	parts.append([LabTalksKit.soft(Vector3(0.18, 0.09, 0.13), 0.012, "#5d7a86 r0.4 m0.3"), Vector3(0.2, 1.1, 0.08)])
	parts.append([LabTalksKit.soft(Vector3(0.3, 0.07, 0.2), 0.012, "#d5dcd4 r0.4"), Vector3(0.05, 1.345, 0.06)])
	parts.append([LabTalksKit.lathe([[0, 0], [0.05, 0], [0.052, 0.09], [0.04, 0.1], [0.04, 0.12], [0, 0.122]], "#8b8f58 r0.2", 16), Vector3(0.24, 0.563, 0.1)])
	parts.append([LabTalksKit.lathe([[0, 0], [0.045, 0], [0.047, 0.08], [0.036, 0.09], [0.036, 0.105], [0, 0.107]], "#a34a34 r0.2", 16), Vector3(0.13, 0.563, 0.12)])
	part(LabTalksKit.join(parts), Vector3.ZERO)
	words("DELL'S.\nNOT A TEST.", 0.018, Vector3(0.2, 1.105, 0.147), Color("f1ead4"), "hand")
	words("For Specimen 9.\nIt likes the crust.", 0.02, Vector3(0.05, 1.35, 0.162), Color("28365e"), "hand")
	_light = part(LabTalksKit.box(Vector3(0.3, 0.02, 0.05), "#fff6dc g2"), Vector3(0, 1.505, 0.1))
	for i: int in STOCK.size():
		var at: Vector3 = STOCK[i][1]
		_items.append(part(LabTalksFood.shape(STOCK[i][0], 1.0), at))
		_handles.append(handle("Take the " + ("milk" if STOCK[i][0] == "milk" else "gelatin"), Vector3(0.1, 0.17, 0.12), at + Vector3(0, 0.07, 0), _take.bind(i)))
	_handles.append(handle("Look at the lunch box", Vector3(0.18, 0.12, 0.14), Vector3(0.2, 1.11, 0.1), func(_player: Player) -> void:
		sound("lab_talks_lid", Vector3(0.2, 1.1, 0.1), -14.0, 1.3)
		Captions.say(self, "Half a sandwich, and a note. \"I knew it.\"" if not looked else "Still half a sandwich.", 3.5)
		looked = true))
	_handles.append(handle("Take some crust", Vector3(0.3, 0.12, 0.2), Vector3(0.05, 1.37, 0.08), func(player: Player) -> void:
		sound("lab_talks_card", Vector3(0, 1.3, 0.1), -10.0, 0.6)
		var crust := LabTalksFood.new("toast", 0.9)
		crust.title = "Pie crust, for somebody"
		player_takes(player, crust)))
	_door = pivot(Vector3(-half.x, 0.56, half.z - 0.06))
	var middle := Vector3(half.x, 0.5, 0.035)
	part(LabTalksKit.join([[LabTalksKit.soft(Vector3(SIZE.x, 1.03, 0.07), 0.028, enamel), middle], [LabTalksKit.box(Vector3(SIZE.x - 0.05, 0.96, 0.004), "#d6d2c4 r0.4"), middle + Vector3(0, 0, -0.036)],
		[LabTalksKit.soft(Vector3(0.03, 0.2, 0.04), 0.01, "chrome"), middle + Vector3(half.x - 0.07, 0.1, 0.05)], [LabTalksKit.soft(Vector3(0.16, 0.03, 0.006), 0.003, "chrome"), middle + Vector3(-0.2, 0.4, 0.037)]]), Vector3.ZERO, _door)
	words("Polar Bureau", 0.018, middle + Vector3(-0.2, 0.4, 0.0412), Color("26241f"), "script", _door)
	_pull = handle("", Vector3(SIZE.x, 1.03, 0.09), middle + Vector3(0, 0, 0.01), func(_player: Player) -> void: _swing(not is_open), _door)
	_hum = loop("loop_lab_talks_fridge", Vector3(0, 0.3, 0), -24.0, 6.0)
	_hum.autoplay = true
	_show()


func capture() -> Variant:
	return {"open": is_open, "gone": gone, "looked": looked}


func restore(state: Variant) -> void:
	is_open = bool(state.get("open", false))
	gone = (state.get("gone", []) as Array).map(func(one: Variant) -> int: return int(one))
	looked = bool(state.get("looked", false))
	_show()


func player_takes(player: Player, food: LabTalksFood) -> void:
	LabTalksFood.serve(player, food)


func _take(player: Player, which: int) -> void:
	gone.append(which)
	sound("lab_talks_cup", _items[which].position, -8.0)
	LabTalksFood.serve(player, LabTalksFood.new(STOCK[which][0]))
	_show()


func _swing(now: bool) -> void:
	is_open = now
	if now and gone.size() == STOCK.size(): # Filled again, as refrigerators in offices are not.
		gone = []
	sound("lab_talks_fridge_open" if now else "lab_talks_fridge_shut", Vector3(0, 1.1, 0.3), -5.0)
	var turn := _door.rotation.y
	_show()
	_door.rotation.y = turn
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_door, "rotation:y", -1.9 if now else 0.0, 0.5)


func _show() -> void:
	_door.rotation.y = -1.9 if is_open else 0.0
	_light.visible = is_open
	_pull.prompt = "Shut the refrigerator" if is_open else "Open the refrigerator"
	for i: int in _handles.size():
		var there := is_open and not i in gone
		_handles[i].enabled = there
		_handles[i].collision_layer = Interactable.LAYER if there else 0
		if i < _items.size():
			_items[i].visible = not i in gone
