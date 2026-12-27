class_name MoonRoverCharger
extends Prop
## The post beside the rover's parking place, with the cable that charges her, and the metal planks she
## stands on. The cable comes off by itself when she drives away.

const REACH := 4.0 # Meters from the post to the socket on the rover.
const SOCKET := Vector3(-0.66, 0.445, 0.36) # On the rover's right side.
const OUTLET := Vector3(0.13, 0.78, 0.0) # Under the case.
const NEEDLE := Vector3(-0.055, 1.115, 0.131)
const CABLE := "#c4501d r0.55"

var is_plugged := false

var _hose: MeshInstance3D
var _plug: MeshInstance3D
var _cable: MeshInstance3D
var _needle: Node3D
var _lamp: StandardMaterial3D
var _handle: Interactable
var _rover: MoonRover


func _ready() -> void:
	remember()
	var model := (load(MoonRoverCourse.MODEL) as PackedScene).instantiate()
	var mesh_of := func(id: String) -> Mesh: return (model.get_node(id) as MeshInstance3D).mesh
	part(mesh_of.call("Charger"), Vector3.ZERO)
	_hose = part(mesh_of.call("Hose"), Vector3.ZERO)
	_plug = part(mesh_of.call("Plugged"), Vector3.ZERO)
	_plug.visible = false
	_lay_mats(mesh_of.call("Mat"))
	model.free()
	words("ROVER POWER", 0.034, Vector3(0, 0.936, 0.1295), Color("e9e6da"), "sign")
	words("AMPERES", 0.012, Vector3(-0.055, 1.098, 0.1275), Color("15181a"), "sign")
	_needle = pivot(NEEDLE)
	box(Vector3(0.0022, 0.052, 0.001), Vector3(0, 0.020, 0), "#c4501d r0.5", _needle)
	_needle.rotation.z = deg_to_rad(60.0)
	_lamp = StandardMaterial3D.new()
	_lamp.albedo_color = Color("20362a")
	_lamp.emission = Color("7dffa6")
	ball(0.014, Vector3(0.085, 1.17, 0.130), "#20362a r0.4").material_override = _lamp
	_handle = handle("Connect the charging cable", Vector3(0.36, 0.60, 0.30), Vector3(0.24, 0.85, 0.05), _on_used)
	MoonBase.outdoors(self)
	FloorManager.when_complete(_start)


func _start() -> void:
	if not is_inside_tree():
		return
	_rover = get_parent().get_node_or_null(^"RoverBuggy") as MoonRover
	var base := MoonBase.of(self)
	if base != null:
		base.news.connect(func(what: StringName, about: Dictionary) -> void:
			if what == &"rover" and about.get("driving", false):
				_plug_in(false))
	if is_plugged:
		is_plugged = false
		_plug_in(_can_reach())


## Two planks side by side under the wheels of each side, and as many behind them.
func _lay_mats(mesh: Mesh) -> void:
	var mats := MultiMesh.new()
	mats.transform_format = MultiMesh.TRANSFORM_3D
	mats.mesh = mesh
	mats.instance_count = 8
	var park := MoonGround.place("rover_park")
	for i: int in 8:
		var at := park + Vector3((0.92 if i % 2 == 0 else -0.92) + (0.206 if (i / 2) % 2 == 0 else -0.206), 0, 1.51 if i < 4 else -1.51)
		at.y = MoonGround.height(at) - 0.012
		mats.set_instance_transform(i, global_transform.affine_inverse() * Transform3D(Basis.IDENTITY, at))
	var shown := MultiMeshInstance3D.new()
	shown.name = "Mats"
	shown.multimesh = mats
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shown)


func _can_reach() -> bool:
	return _rover != null and (_rover.global_transform * SOCKET).distance_to(global_transform * OUTLET) < REACH and _rover.global_basis.y.y > 0.8


func _on_used(_who: Player) -> void:
	if not is_plugged and not _can_reach():
		Captions.say(self, "The rover is too far away for the cable.")
		return
	sound("click", OUTLET)
	_plug_in(not is_plugged)


func _plug_in(on: bool) -> void:
	if on == is_plugged:
		return
	is_plugged = on
	_hose.visible = not on
	_plug.visible = on
	_lamp.emission_enabled = on
	_lamp.emission_energy_multiplier = 3.0
	_handle.prompt = "Put the charging cable back" if on else "Connect the charging cable"
	create_tween().tween_property(_needle, ^"rotation:z", deg_to_rad(-22.0 if on else 60.0), 0.6).set_trans(Tween.TRANS_BACK)
	if _cable != null:
		_cable.queue_free()
		_cable = null
	if not on:
		return
	# Down from the post, over the dust in a slack bend, and up into her side.
	var socket := global_transform.affine_inverse() * (_rover.global_transform * SOCKET)
	var out := (global_basis.inverse() * -_rover.global_basis.x).normalized()
	_plug.transform = Transform3D(Basis(Quaternion(Vector3.UP, -out)), socket)
	var tail := socket + out * 0.155
	var line: Array[Vector3] = [OUTLET, OUTLET + Vector3(0, -0.35, 0.01), OUTLET + Vector3(0.05, -0.68, 0.10)]
	for i: int in 5:
		var t := (i + 1) / 6.0
		var at := (OUTLET + Vector3(0.05, 0, 0.15)).lerp(tail + out * 0.22, t) + Vector3(sin(t * PI * 1.5) * 0.30, 0, 0)
		var ground := to_global(at)
		ground.y = MoonGround.height(ground) + 0.014
		line.append(to_local(ground))
	line.append(tail + out * 0.12 + Vector3(0, -0.20, 0))
	line.append(tail)
	var curve := Curve3D.new()
	for i: int in line.size():
		var lean := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]) / 5.0
		curve.add_point(line[i], -lean, lean)
	var round_it: Array[Vector3] = []
	round_it.assign(Array(curve.tessellate(4, 6.0)))
	_cable = tube(round_it, 0.013, CABLE)
	_cable.layers = City.OUTDOORS
	_cable.gi_mode = GeometryInstance3D.GI_MODE_DISABLED


func capture() -> Variant:
	return {"plugged": is_plugged}


func restore(state: Variant) -> void:
	is_plugged = bool(state.get("plugged", false))
