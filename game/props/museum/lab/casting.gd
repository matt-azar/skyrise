extends Prop
## A place to cast a tooth: mix plaster, pour it, wait, open the mold. The cast
## can be painted from the pots and left on the drying rack.

enum Stage { EMPTY, MIXED, SETTING, SET, OPEN }

const SETTING_SECONDS := 14.0
const TOOTH := "res://art/models/museum_lab_shark/museum_lab_shark.gltf"
const PLASTER := "#ece6d8"
const PAINTS: Array[Array] = [["Bone", "#d8c39a"], ["Umber", "#5c4030"], ["Slate", "#4d565e"], ["Ocher", "#b07a2c"], ["Oxide red", "#8e3a28"]]
const RACK := 6

var stage := Stage.EMPTY
var racked: Array[String] = []

var _handle: Interactable
var _lid: Node3D
var _fill: MeshInstance3D
var _tooth: Node3D
var _slurry: MeshInstance3D
var _stick: Node3D
var _timer := 0.0
var _busy := false
var _rack_nodes: Array[Node3D] = []


func _ready() -> void:
	remember()
	_slurry = cylinder(0.085, 0.01, Vector3(-0.42, 0.95, 0.05), PLASTER + " r0.4")
	_stick = pivot(Vector3(-0.42, 0.93, 0.05))
	tube([Vector3(0.02, 0, 0), Vector3(0.07, 0.2, 0.02)], 0.007, "museum_walnut", _stick)
	var mold := pivot(Vector3(0.02, 0.86, 0.05))
	rounded(Vector3(0.26, 0.05, 0.24), 0.012, Vector3(0, 0.025, 0), "#b4574a r0.6", mold)
	_fill = rounded(Vector3(0.13, 0.004, 0.15), 0.002, Vector3(0, 0.051, 0), PLASTER + " r0.5", mold)
	_tooth = _make_tooth(PLASTER)
	mold.add_child(_tooth)
	_tooth.position = Vector3(0, 0.035, 0)
	_lid = pivot(Vector3(0, 0.05, -0.12), mold)
	rounded(Vector3(0.26, 0.05, 0.24), 0.012, Vector3(0, 0.027, 0.12), "#b4574a r0.6", _lid)
	cylinder(0.02, 0.03, Vector3(0, 0.06, 0.18), "#8f4238 r0.6", _lid)
	_handle = handle("", Vector3(0.95, 0.3, 0.42), Vector3(-0.2, 0.98, 0.06), _next)
	for i: int in PAINTS.size():
		var at := Vector3(0.33 + i * 0.085, 0.86, 0.16)
		cylinder(0.032, 0.05, at + Vector3(0, 0.025, 0), "#dcd8cc r0.3")
		cylinder(0.027, 0.004, at + Vector3(0, 0.05, 0), String(PAINTS[i][1]) + " r0.25")
		var paint := PAINTS[i]
		var pot := handle("", Vector3(0.08, 0.1, 0.1), at + Vector3(0, 0.05, 0), func(_player: Player) -> void: _paint(paint))
		pot.name = "Paint%d" % i
		pot.prompt = String(paint[0]) + " paint"
	handle("Drying rack", Vector3(0.5, 0.14, 0.16), Vector3(0.5, 0.95, -0.14), _use_rack)
	_show()
	set_process(false)


func capture() -> Dictionary:
	return {"racked": racked, "stage": Stage.SET if stage == Stage.SETTING else stage}


func restore(state: Dictionary) -> void:
	racked.assign(state.get("racked", []))
	stage = int(state.get("stage", 0)) as Stage
	_show()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		stage = Stage.SET
		sound("order_bell", Vector3(0, 1, 0), -16.0, 1.4)
		_show()
		set_process(false)


func _next(player: Player) -> void:
	if _busy:
		return
	match stage:
		Stage.EMPTY:
			_busy = true
			_slurry.show()
			sound("museum_lab_stir", _slurry.position, -8.0)
			var tween := create_tween()
			tween.tween_property(_stick, "rotation:y", TAU * 4.0, 2.4).from(0.0)
			await tween.finished
			_busy = false
			stage = Stage.MIXED
		Stage.MIXED:
			_busy = true
			sound("museum_lab_pour", Vector3(0, 0.95, 0.05), -10.0)
			await get_tree().create_timer(1.2, false).timeout
			_busy = false
			stage = Stage.SETTING
			_timer = SETTING_SECONDS
			set_process(true)
		Stage.SETTING:
			Captions.say(self, "Still setting. The plaster is warm.")
		Stage.SET:
			stage = Stage.OPEN
			sound("museum_lab_stone", Vector3(0, 0.95, 0.05), -14.0, 1.5)
		Stage.OPEN:
			stage = Stage.EMPTY
			Hands.of(player).take(_cast(PLASTER))
			fact("museum/cast_tooth")
	_show()


func _show() -> void:
	_slurry.visible = stage == Stage.MIXED
	_fill.visible = stage == Stage.SETTING or stage == Stage.SET
	_tooth.visible = stage == Stage.OPEN
	_handle.prompt = ["Mix plaster", "Pour the plaster", "Mold (setting)", "Open the mold", "Take the cast"][stage]
	var turn := deg_to_rad(-105.0) if stage in [Stage.OPEN, Stage.EMPTY, Stage.MIXED] else 0.0
	if is_inside_tree() and absf(_lid.rotation.x - turn) > 0.01:
		create_tween().tween_property(_lid, "rotation:x", turn, 0.5).set_trans(Tween.TRANS_SINE)
	for old: Node3D in _rack_nodes:
		old.queue_free()
	_rack_nodes.clear()
	for i: int in racked.size():
		var tooth := _make_tooth(racked[i])
		add_child(tooth)
		tooth.position = Vector3(0.3 + 0.08 * i, 0.93, -0.12)
		tooth.rotation_degrees = Vector3(62, 0, 0)
		tooth.scale = Vector3.ONE * 0.62
		_rack_nodes.append(tooth)


func _paint(paint: Array) -> void:
	var held := Hands.carried(self)
	if held == null or held.id != &"cast_tooth":
		Captions.say(self, "%s paint. It needs something to go on." % paint[0])
		return
	sound("museum_lab_stir", Vector3(0.4, 0.95, 0.16), -16.0, 1.5)
	held.data["color"] = paint[1]
	_tint(held, paint[1])
	held.title = "Painted cast tooth"
	Hands.of(get_tree().get_first_node_in_group(&"player") as Player).describe()


func _use_rack(player: Player) -> void:
	var held := Hands.carried(self)
	if held != null and held.id == &"cast_tooth":
		if racked.size() >= RACK:
			Captions.say(self, "The rack is full.")
			return
		racked.append(String(held.data["color"]))
		Hands.of(player).discard()
		sound("click", Vector3(0.5, 0.95, -0.12), -14.0)
	elif not racked.is_empty() and held == null:
		Hands.of(player).take(_cast(racked.pop_back()))
	else:
		Captions.say(self, "A rack for casts to dry on.")
	_show()


func _cast(color: String) -> Held:
	var held := Held.new(&"cast_tooth", "Cast tooth", Vector3(0.12, 0.05, 0.14))
	held.add_child(_make_tooth(color))
	held.data["color"] = color
	held.verb = "Look closer"
	held.on_use = func(_by: Player) -> void:
		Captions.say(self, "Megalodon. The real one is safe in a drawer. The edge is still sharp enough to notice.")
	held.pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(65), 0.3, 0)), Vector3(0.17, -0.2, -0.45))
	return held


func _make_tooth(color: String) -> Node3D:
	var tooth := (load(TOOTH) as PackedScene).instantiate() as Node3D
	_tint(tooth, color)
	return tooth


func _tint(root: Node, color: String) -> void:
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var drawn := node as MeshInstance3D
		var made := (drawn.mesh.surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
		made.albedo_texture = null
		made.albedo_color = Color(color)
		made.roughness = 0.7
		drawn.material_override = made
		drawn.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
