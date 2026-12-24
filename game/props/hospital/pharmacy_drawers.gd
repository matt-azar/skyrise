class_name HospitalPharmacyDrawers
extends Prop
## A hundred and five drawers, in alphabetical order down the columns, and every one
## opens. Three can stand open. What medicines need can be taken from them, and one
## drawer holds something that ought not to fit.

const COLUMNS := 15
const ROWS := 7
const STEP := Vector2(0.35, 0.175)
const LOWEST := 0.115 ## The underside of the bottom row.
const FRONT := 0.235
const OUT := 0.27
const MOST_OPEN := 3

## How often the sea has been looked at, for what it washes up.
var tides := 0

var _all: Array = []
var _fronts: MultiMesh
var _labels: MultiMesh
var _handle: Interactable
var _open: Array[int] = []
var _boxes: Dictionary[int, Node3D] = {}
var _aim := -1
var _sea: AudioStreamPlayer3D
var _body: Mesh


func _ready() -> void:
	remember()
	_all = HospitalPharmacy.data().drawers
	_body = HospitalPharmacyContents.tray(Vector3(0.31, 0.125, 0.36))
	_fronts = _many(_front_mesh())
	var quad := QuadMesh.new()
	quad.size = Vector2(0.128, 0.056)
	var sheet := ShaderMaterial.new()
	sheet.shader = preload("res://game/props/hospital/pharmacy_label.gdshader")
	sheet.set_shader_parameter("sheet", preload("res://art/textures/hospital_pharmacy/drawers.png"))
	quad.material = sheet
	_labels = _many(quad, true)
	for drawer: int in _all.size():
		_place(0.0, drawer)
		_labels.set_instance_custom_data(drawer, Color(drawer % 7 / 7.0, drawer / 7 / 16.0, 0, 0))
	_handle = handle("Open the drawer", Vector3(COLUMNS * STEP.x, ROWS * STEP.y, 0.05), Vector3(0, LOWEST + ROWS * STEP.y / 2.0, FRONT + 0.02), _use)
	_handle.name = "Drawers"
	_sea = loop("loop_aquarium_sea", Vector3.ZERO, -14.0, 9.0)


func capture() -> Dictionary:
	return {"tides": tides, "open": _open}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	tides = int(saved.get("tides", 0))
	for drawer: Variant in saved.get("open", []):
		if int(drawer) < _all.size() and not int(drawer) in _open:
			open(int(drawer), false)


static func middle(drawer: int) -> Vector3:
	return Vector3((drawer / 7 - 7) * 0.35, 0.115 + (6 - drawer % 7 + 0.5) * 0.175, 0.235)


func find(name_of: String) -> int:
	for drawer: int in _all.size():
		if String(_all[drawer].name).to_lower() == name_of:
			return drawer
	return -1


func is_open(drawer: int) -> bool:
	return drawer in _open


## The drawer the player looks at, or -1.
func aimed_at(player: Player) -> int:
	var from := to_local(player.camera.global_position)
	var way := global_basis.inverse() * -player.camera.global_basis.z
	var best := -1
	for drawer: int in _open: # The one that stands out is nearer.
		var hit := _cross(from, way, FRONT + OUT + 0.01)
		var off := hit - middle(drawer)
		if absf(off.x) < STEP.x / 2.0 and absf(off.y) < STEP.y / 2.0:
			best = drawer
	if best >= 0:
		return best
	var spot := _cross(from, way, FRONT + 0.02)
	var column := floori(spot.x / STEP.x + COLUMNS / 2.0)
	var row := ROWS - 1 - floori((spot.y - LOWEST) / STEP.y)
	return column * ROWS + row if column >= 0 and column < COLUMNS and row >= 0 and row < ROWS else -1


func _cross(from: Vector3, way: Vector3, plane: float) -> Vector3:
	return from + way * ((plane - from.z) / way.z) if way.z < -0.001 else from


func _use(player: Player) -> void:
	var drawer := aimed_at(player)
	if drawer < 0:
		return
	if not is_open(drawer):
		open(drawer)
		return
	var name_of := String(_all[drawer].name)
	if _is_part(drawer):
		if HospitalPharmacyParts.gather(player, name_of.to_lower()):
			sound("hospital_pharmacy_scoop", middle(drawer), -6.0)
			Captions.say(self, "A scoop of %s." % name_of.to_lower())
			shut(drawer)
			return
	shut(drawer)


func open(drawer: int, aloud := true) -> void:
	while _open.size() >= MOST_OPEN:
		shut(_open[0], aloud)
	_open.append(drawer)
	if _boxes.has(drawer):
		_boxes[drawer].queue_free()
	var it: Dictionary = _all[drawer]
	var box := pivot(middle(drawer) + Vector3(0, -0.066, -0.19))
	part(_body, Vector3.ZERO, box)
	var inside := HospitalPharmacyContents.make(it.holds, it.color, drawer)
	box.add_child(inside)
	_boxes[drawer] = box
	if it.holds == "sea":
		if aloud:
			tides += 1
		_wash_up(inside)
		_sea.position = middle(drawer) + Vector3(0, 0, 0.2)
		if aloud:
			_sea.play()
	if not is_inside_tree() or not aloud:
		_slide(OUT, drawer)
		return
	Blocks.light_from_probes(box)
	sound("hospital_pharmacy_drawer_open", middle(drawer), -5.0, randf_range(0.95, 1.06))
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_method(_slide.bind(drawer), 0.0, OUT, 0.4)
	var line := String(it.words)
	if it.holds == "sea" and tides > 1:
		var finds: Array = HospitalPharmacy.data().sea
		line = "Something has washed up. " + String(finds[(tides - 2) % finds.size()])
	Captions.say(self, line)


func shut(drawer: int, aloud := true) -> void:
	_open.erase(drawer)
	if String(_all[drawer].holds) == "sea":
		_sea.stop()
	var box := _boxes[drawer]
	_boxes.erase(drawer)
	if not aloud:
		box.queue_free()
		_place(0.0, drawer)
		return
	sound("hospital_pharmacy_drawer_shut", middle(drawer), -5.0, randf_range(0.95, 1.06))
	var from := box.position.z - middle(drawer).z + 0.19
	var tween := create_tween().set_trans(Tween.TRANS_QUAD)
	tween.tween_method(func(out: float) -> void:
		_place(out, drawer)
		if is_instance_valid(box):
			box.position.z = middle(drawer).z - 0.19 + out, from, 0.0, 0.26)
	tween.tween_callback(func() -> void:
		if is_instance_valid(box):
			box.queue_free())


func _is_part(drawer: int) -> bool:
	var name_of := String(_all[drawer].name).to_lower()
	for id: String in Hospital.data().medicines:
		if (Hospital.medicine(id).parts as Dictionary).has(name_of):
			return true
	return false


func _slide(out: float, drawer: int) -> void:
	_place(out, drawer)
	if _boxes.has(drawer):
		_boxes[drawer].position.z = middle(drawer).z - 0.19 + out


func _place(out: float, drawer: int) -> void:
	var at := middle(drawer) + Vector3(0, 0, out)
	_fronts.set_instance_transform(drawer, Transform3D(Basis.IDENTITY, at))
	_labels.set_instance_transform(drawer, Transform3D(Basis.IDENTITY, at + Vector3(0, 0.032, 0.0165)))


## What the last tide left on the sand.
func _wash_up(inside: Node3D) -> void:
	if tides < 2:
		return
	var at := Vector3(0.07, 0.04, 0.135)
	match (tides - 2) % 7:
		0:
			part(Shapes.sphere(Vector3(0.016, 0.006, 0.014), Blocks.material("#f0d8c8 r0.4"), 9), at, inside)
		1:
			cylinder(0.006, 0.014, at + Vector3(0, 0.003, 0), "#b08a5a r0.9", inside).rotation.z = 1.4
		2:
			var bottle := cylinder(0.006, 0.026, at + Vector3(0, 0.004, 0), "#cfe6e0 r0.05 a0.5", inside)
			bottle.rotation = Vector3(0, 0.6, PI / 2.0)
			box(Vector3(0.018, 0.004, 0.005), at + Vector3(0, 0.004, 0), "#f4ecd4 r0.9", inside).rotation.y = 0.6
		3:
			box(Vector3(0.034, 0.001, 0.022), at, "#ece4cc r0.9", inside).rotation.y = 0.4
		4:
			part(Shapes.sphere(Vector3(0.006, 0.006, 0.014), Blocks.material("#5a2018 r0.5"), 8), at, inside)
		5:
			cylinder(0.007, 0.0016, at, "#b58a3e r0.32 m0.85", inside)
		6:
			rounded(Vector3(0.03, 0.007, 0.018), 0.003, at + Vector3(0, 0.003, 0), "#b9bcbc r0.28 m0.85", inside)


func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and player.target == _handle:
		var drawer := aimed_at(player)
		if drawer >= 0:
			var name_of := String(_all[drawer].name)
			if not is_open(drawer):
				_handle.prompt = "Open: " + name_of
			else:
				var dish := Hands.of(player).item as HospitalPharmacyParts
				var can := _is_part(drawer) and (dish == null or (not name_of.to_lower() in dish.parts and dish.parts.size() < HospitalPharmacyParts.MOST))
				_handle.prompt = ("Take a scoop of " if can else "Shut: ") + (name_of.to_lower() if can else name_of)
	if _sea.playing:
		for drawer: int in _open:
			if String(_all[drawer].holds) == "sea" and _boxes[drawer].get_child_count() > 1:
				var boat := _boxes[drawer].get_child(1).get_node(^"Boat") as Node3D
				var now := _sea.get_playback_position()
				boat.rotation = Vector3(sin(now * 2.2) * 0.12, 0.8 + sin(now * 0.3) * 0.4, sin(now * 1.7) * 0.2)
				boat.position.y = 0.0385 + sin(now * 2.2) * 0.0014


func _many(mesh: Mesh, custom := false) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = custom
	many.mesh = mesh
	many.instance_count = _all.size()
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	return many


## One drawer's front: a raised panel, a brass frame for the label, and a knob.
func _front_mesh() -> Mesh:
	var wood: Array = [
		[Blocks.box_mesh(Vector3(0.338, 0.163, 0.016), HospitalPharmacy.WOOD), Vector3.ZERO],
		[Shapes.prism(PackedVector2Array([Vector2(-0.158, -0.07), Vector2(0.158, -0.07), Vector2(0.158, 0.07), Vector2(-0.158, 0.07)]), 0.008, null), Vector3(0, 0, 0.011)]]
	var brass: Array = []
	for side: float in [-1.0, 1.0]:
		brass.append([Blocks.box_mesh(Vector3(0.142, 0.006, 0.006), HospitalPharmacy.BRASS), Vector3(0, 0.032 + side * 0.031, 0.017)])
		brass.append([Blocks.box_mesh(Vector3(0.006, 0.068, 0.006), HospitalPharmacy.BRASS), Vector3(side * 0.068, 0.032, 0.017)])
	brass.append([Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.013, 0), Vector2(0.007, 0.008), Vector2(0.014, 0.018), Vector2(0.01, 0.026), Vector2(0, 0.028)]), null, 10), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, -0.035, 0.014))])
	return HospitalPharmacy.joined({HospitalPharmacy.WOOD: wood, HospitalPharmacy.BRASS: brass})
