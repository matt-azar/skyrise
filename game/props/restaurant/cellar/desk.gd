class_name RestCellarDesk
extends Prop
## Odile's roll-top desk: the tambour goes up, six drawers slide, and the house telephone on
## top reaches the kitchen. After the third star there is a letter that nobody delivered.

const SLATS := 17
const STEP := 0.0395
const WRITE := 0.76 ## The height of the writing surface.
const DRAWERS: Array[String] = [
	"Ribbon, sealing wax, and a fork somebody dropped to see who would come.",
	"Bills, all paid. By whom isn't written down.",
	"Forty-one thermometers, and a note: “All of them lie.”",
	"Recipe cards. The one for the soufflé only says “Quietly.”",
	"One gray glove. The label says “Anselme insists.”",
	"A bell with no clapper, wrapped in a napkin.",
]

var open := false
var pulled: Array[bool] = [false, false, false, false, false, false]

var _slats: MultiMeshInstance3D
var _path: PackedVector2Array = PackedVector2Array()
var _up := 0.0
var _lid: Interactable
var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _memo: Document
var _letter: Document
var _voice: Voice


func _ready() -> void:
	remember()
	for i: int in 13: # Over the curve, along the top and down behind the pigeonholes.
		var angle := i / 12.0 * PI / 2.0
		_path.append(Vector2(-0.1 + 0.42 * cos(angle), WRITE + 0.02 + 0.4 * sin(angle)))
	_path.append(Vector2(-0.3, WRITE + 0.42))
	_path.append(Vector2(-0.315, WRITE - 0.35))
	_slats = MultiMeshInstance3D.new()
	_slats.multimesh = MultiMesh.new()
	_slats.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_slats.multimesh.mesh = Blocks.rounded_mesh(Vector3(1.3, STEP * 0.96, 0.014), 0.005, "rest_wood_loose")
	_slats.multimesh.instance_count = SLATS
	_slats.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(_slats)
	_lid = handle("", Vector3(1.3, 0.12, 0.12), Vector3.ZERO, func(_player: Player) -> void: _roll(not open))
	for i: int in 6:
		var side := -1.0 if i < 3 else 1.0
		var at := Vector3(side * 0.5, 0.57 - (i % 3) * 0.2, 0.0)
		var drawer := pivot(at)
		rounded(Vector3(0.33, 0.175, 0.02), 0.006, Vector3(0, 0, 0.325), "rest_wood_loose", drawer)
		for wall: Array in [[Vector3(0.3, 0.008, 0.5), Vector3(0, -0.07, 0.07)], [Vector3(0.008, 0.12, 0.5), Vector3(-0.15, -0.01, 0.07)], [Vector3(0.008, 0.12, 0.5), Vector3(0.15, -0.01, 0.07)]]:
			box(wall[0], wall[1], "#8a6a44 r0.8", drawer)
		tube([Vector3(-0.045, 0.012, 0.336), Vector3(-0.03, -0.008, 0.352), Vector3(0.03, -0.008, 0.352), Vector3(0.045, 0.012, 0.336)] as Array[Vector3], 0.004, "#b08a45 r0.34 m0.85", drawer)
		box(Vector3(0.2, 0.012, 0.14), Vector3(0.02, -0.055, 0.2), ["#8e1f3a r0.7", "#e8e0c8 r0.9", "#c9c8c2 r0.3 m0.8", "#efe6cf r0.9", "#77787a r0.95", "#f3efe4 r0.95"][i], drawer).rotation.y = 0.2 - i * 0.07
		_drawers.append(drawer)
		_handles.append(handle("Open the drawer", Vector3(0.33, 0.175, 0.05), Vector3(0, 0, 0.33), func(_player: Player) -> void: _pull(i), drawer))
	await FloorManager.breathe(self)
	_memo = _paper("desk_memo", Vector3(-0.18, WRITE + 0.012, 0.12), 0.15)
	_letter = _paper("star_letter", Vector3(0.14, WRITE + 0.013, 0.1), -0.1)
	_draw_telephone(pivot(Vector3(-0.48, WRITE + 0.46, -0.16)))
	_voice = Voice.add_to(self, Vector3(-0.48, 1.4, 0.0))
	handle("Call the kitchen", Vector3(0.2, 0.34, 0.2), Vector3(-0.48, 1.38, -0.12), func(_player: Player) -> void:
		if _voice.is_speaking():
			return
		sound("airport_handset", Vector3(-0.48, 1.35, 0), -10.0)
		var home := Personne.of(self)
		_voice.speak("restaurant_cellar/" + ("odile_star" if home != null and home.has_star() else "odile_phone")))
	_roll(false, true)
	var floor_node := Personne.of(self)
	if floor_node != null:
		floor_node.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"star":
				_show_papers())
	FloorManager.when_complete(_show_papers)


func _paper(id: String, at: Vector3, turn: float) -> Document:
	var made := Document.new()
	made.name = id.to_pascal_case()
	made.text = "restaurant_cellar/" + id
	made.position = at
	made.rotation.y = turn
	add_child(made)
	return made


func _draw_telephone(root: Node3D) -> void:
	var black := "#161616 r0.3"
	RestCellarThings.turned(root, [Vector2(0, 0), Vector2(0.06, 0), Vector2(0.062, 0.012), Vector2(0.02, 0.03), Vector2(0.013, 0.05), Vector2(0.012, 0.2), Vector2(0.018, 0.22), Vector2(0, 0.225)], black)
	var horn := RestCellarThings.turned(root, [Vector2(0.01, 0), Vector2(0.013, 0.03), Vector2(0.032, 0.055), Vector2(0.03, 0.056), Vector2(0.0, 0.03)], black, Vector3(0, 0.22, 0.01))
	horn.rotation.x = 1.25
	tube([Vector3(0.0, 0.17, 0), Vector3(0.05, 0.172, 0), Vector3(0.056, 0.185, 0)] as Array[Vector3], 0.004, "#b08a45 r0.34 m0.85", root)
	RestCellarThings.turned(root, [Vector2(0, 0), Vector2(0.021, 0), Vector2(0.022, 0.012), Vector2(0.01, 0.03), Vector2(0.009, 0.1), Vector2(0, 0.102)], black, Vector3(0.052, 0.09, 0))


func _show_papers() -> void:
	var home := Personne.of(self)
	var starred := home != null and home.has_star()
	for paper: Document in [_memo, _letter]:
		var there := open and (paper == _memo or starred)
		paper.visible = there
		paper.collision_layer = Interactable.LAYER if there else 0


func _roll(now: bool, instant := false) -> void:
	open = now
	_lid.prompt = "Pull down the top" if now else "Roll up the top"
	_show_papers()
	if instant:
		_slide(1.0 if now else 0.0)
		return
	sound("restaurant_cellar_tambour", Vector3(0, 1.0, 0.1), -4.0, 1.0 if now else 0.92)
	create_tween().tween_method(_slide, _up, 1.0 if now else 0.0, 0.9).set_trans(Tween.TRANS_SINE)


## From 0, shut, to 1, with the slats behind the pigeonholes.
func _slide(up: float) -> void:
	_up = up
	for i: int in SLATS:
		var along := 0.02 + i * STEP + up * 0.6
		var here := _on_path(along)
		var ahead := _on_path(along + 0.01) - here
		_slats.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, atan2(ahead.x, ahead.y)), Vector3(0, here.y, here.x)))
	var edge := _on_path(0.03 + up * 0.6)
	_lid.position = Vector3(0, edge.y, edge.x + 0.02)


func _on_path(along: float) -> Vector2:
	for i: int in _path.size() - 1:
		var long := _path[i].distance_to(_path[i + 1])
		if along <= long:
			return _path[i].lerp(_path[i + 1], along / long)
		along -= long
	return _path[-1]


func _pull(which: int, instant := false) -> void:
	if not instant:
		pulled[which] = not pulled[which]
		sound("office80_desk_drawer_open", _drawers[which].position, -8.0, 1.0 if pulled[which] else 0.9)
		if pulled[which]:
			Captions.say(self, DRAWERS[which])
	_handles[which].prompt = "Shut the drawer" if pulled[which] else "Open the drawer"
	var out := 0.24 if pulled[which] else 0.0
	if instant:
		_drawers[which].position.z = out
	else:
		create_tween().tween_property(_drawers[which], ^"position:z", out, 0.35).set_trans(Tween.TRANS_SINE)


func capture() -> Dictionary:
	return {"open": open, "pulled": pulled}


func restore(state: Dictionary) -> void:
	var were: Array = state.get("pulled", pulled)
	for i: int in 6:
		pulled[i] = bool(were[i])
		_pull(i, true)
	_roll(bool(state.get("open", false)), true)
