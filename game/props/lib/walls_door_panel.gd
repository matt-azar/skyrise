@tool
class_name LibWallsPanelDoor
extends LibWallsDoor
## The Reading Room's hidden door: a piece of the paneling with a narrow case of
## books nobody asks for. The one with worn gilding opens it. So does the panel
## that sounds hollow, for anybody who raps on them all.

const HINGE := Vector3(-0.468, 0, 0.13)
const SWUNG := deg_to_rad(-104.0)
## Title, row, middle, cloth, and what tilting it earns. The first opens the door.
const DULL: Array = [
	["Proceedings of the Twine Committee", 2, 0.14, "#3a3f2e", ""],
	["Drainage in Theory", 0, -0.27, "#54402c", "It is about drainage. In theory."],
	["Statistics of Gravel, 1881 to 1889", 1, 0.3, "#4a4640", "1884 was the good year."],
	["Notes Toward an Index of Indexes", 2, -0.24, "#2f3d36", "Notes. No index."],
	["The Care of Blotters", 3, 0.05, "#5a2a1f", "Blot them. Then do not."],
	["Sermons on Punctuality, Volume IV", 3, -0.31, "#1f2c47", "Volumes I to III are late."],
	["A Short History of the Long Report", 1, -0.1, "#3c2f2a", "Pages 9 to 400 are the introduction."],
]
const ROWS: Array[float] = [0.86, 1.16, 1.46, 1.76]
const DULL_CLOTHS: Array[String] = ["4a4236", "54483a", "3c3a34", "5a4c3a", "46402f", "3a3026", "4c443c", "62543e"]
## Panels to rap on: middle and size. The last is on the leaf.
const PANELS: Array = [[Vector3(-0.575, 0.61, 0.2), Vector3(0.14, 0.82, 0.05)], [Vector3(-0.575, 1.55, 0.2), Vector3(0.14, 0.7, 0.05)], [Vector3(0.575, 0.61, 0.2), Vector3(0.14, 0.82, 0.05)], [Vector3(0.575, 1.4, 0.2), Vector3(0.14, 0.2, 0.05)], [Vector3(0, 2.47, 0.2), Vector3(1.16, 0.32, 0.05)]]
const SOLID: Array[String] = ["Solid.", "Solid. Somebody else has knocked here.", "Oak, then stone.", "Solid as a trustee."]

var has_rapped := false

var _knock: Interactable
var _pull: Interactable
var _close: Interactable
var _raps := 0


func _build() -> void:
	_hinge.position = HINGE
	Blocks.add_shape(_hinge, "LeafShape", Vector3(0.93, 2.07, 0.2), Vector3(0, 1.045, 0.01) - HINGE)
	var leaf := _add_leaf("lib_walls_panel_leaf", -HINGE)
	var rows: Array = []
	for row: int in ROWS.size():
		var from := -0.425
		var gaps := DULL.filter(func(book: Array) -> bool: return int(book[1]) == row)
		gaps.sort_custom(func(a: Array, b: Array) -> bool: return float(a[2]) < float(b[2]))
		for book: Array in gaps:
			rows.append([ROWS[row], from, float(book[2]) - 0.026, 0.085, 0.24, 0.15])
			from = float(book[2]) + 0.026
		rows.append([ROWS[row], from, 0.425, 0.085, 0.24, 0.15])
	LibWallsKit.fill(leaf, rows, 28, DULL_CLOTHS)
	for i: int in DULL.size():
		var book: Array = DULL[i]
		var about := {"title": book[0], "mark": "", "cloth": book[3], "size": [0.14, 0.235 if i == 0 else 0.215 + 0.006 * (i % 3), 0.044]}
		var node := LibWallsKit.stand(leaf, about, Vector3(book[2], ROWS[int(book[1])], 0.1 if i == 0 else 0.09))
		if i == 0: # Fingers have had the gilt off its head.
			Blocks.add_mesh(node, "Worn", Blocks.rounded_mesh(Vector3(0.036, 0.034, 0.006), 0.003, "#b99a68 r0.9"), Vector3(0, 0.206, 0.001))
		if not Engine.is_editor_hint():
			var hold := _make_handle("Tilt \"%s\"" % book[0], Vector3(0.05, 0.235, 0.07), Vector3(0, 0.118, 0), node)
			hold.used.disconnect(_on_used)
			hold.used.connect(func(by: Player) -> void: _tilt(node, i, by))


func _equip() -> void:
	for panel: Array in PANELS:
		var knock := _make_handle("Rap on the panel", panel[1], panel[0], self)
		knock.used.disconnect(_on_used)
		knock.used.connect(func(_by: Player) -> void: _rap(panel[0]))
	_knock = _make_handle("Rap on the panel", Vector3(0.8, 0.56, 0.05), Vector3(0, 0.44, 0.15) - HINGE, _hinge)
	_knock.used.disconnect(_on_used)
	_knock.used.connect(_rap_hollow)
	_pull = _make_handle("Push the wall", Vector3(0.86, 1.3, 0.12), Vector3(0, 1.1, -0.13) - HINGE, _hinge)
	_close = _make_handle("Push the paneling shut", Vector3(0.9, 0.6, 0.3), Vector3(0, 0.44, 0.0) - HINGE, _hinge)


func _tilt(node: Node3D, which: int, by: Player) -> void:
	Sounds.play(node, "penthouse_library_tilt", Vector3.ZERO, -8.0, 1.0 + 0.05 * (which % 3))
	var tilt := create_tween()
	tilt.tween_property(node, ^"rotation:x", 0.42, 0.3).set_trans(Tween.TRANS_SINE)
	tilt.tween_interval(0.45)
	tilt.tween_property(node, ^"rotation:x", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	if which > 0:
		Captions.say(self, String(DULL[which][4]), 2.6)
	elif not is_open:
		_on_used(by)


func _rap(at: Vector3) -> void:
	Sounds.play(self, "lib_walls_knock", at, -5.0, randf_range(0.94, 1.06))
	Captions.say(self, SOLID[_raps % SOLID.size()], 1.8)
	_raps += 1


func _rap_hollow(by: Player) -> void:
	if has_rapped:
		_on_used(by)
		return
	has_rapped = true
	Sounds.play(self, "lib_walls_knock_hollow", Vector3(0, 0.45, 0.15), -3.0)
	Captions.say(self, "Hollow.", 1.8)
	_show()


func capture() -> Variant:
	return {"open": is_open, "rapped": has_rapped}


func restore(state: Variant) -> void:
	has_rapped = bool((state as Dictionary).get("rapped", false))
	var opened := bool((state as Dictionary).get("open", false))
	_swing(opened, 1.0 if opened else 0.0, true)


func _move(to: float) -> void:
	_hinge.rotation.y = SWUNG * to


func _blocked() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return false
	var at := _hinge.to_local(player.global_position)
	return at.z > -0.6 and at.z < 0.4 and at.x > -0.36 and at.x < 1.3 and absf(at.y) < 2.0


func _show() -> void:
	if _close == null:
		return
	_knock.prompt = "Push the hollow panel" if has_rapped else "Rap on the panel"
	_switch(_knock, not is_open)
	_switch(_pull, not is_open)
	_switch(_close, is_open)
