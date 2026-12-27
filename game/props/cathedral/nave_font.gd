class_name CathedralNaveFont
extends Prop
## The font. Its oak cover hangs on a chain over two pulleys, with a lead dove at the other end that
## makes it light enough for one hand. The bowl and the cover are made by tools/cathedral/nave_stone.py.

const DOVE := "res://art/models/cathedral_nave_dove/cathedral_nave_dove.gltf"
const CARVINGS := "res://art/models/cathedral_choir_carvings/cathedral_choir_carvings.gltf"
const EVANGELISTS: Array[StringName] = [&"angel", &"lion", &"ox", &"eagle"] ## Matthew, Mark, Luke and John.
const SHUT := 1.17 ## The underside of the cover, on the rim.
const LIFT := 1.0
const PULLEY := 4.21
const WEIGHT := Vector3(-1.50, 2.35, 0) ## With the cover down.
const WATER := 1.085

var is_open := false
var touches := 0

var _cover: Node3D
var _weight: Node3D
var _chain: MeshInstance3D
var _other_chain: MeshInstance3D
var _water: ShaderMaterial
var _pull: Interactable
var _dip: Interactable
var _part := 0.0
var _clock := 100.0
var _tween: Tween


func _ready() -> void:
	remember()
	_water = ShaderMaterial.new()
	_water.shader = load("res://game/props/cathedral/nave_water.gdshader") as Shader
	part(Shapes.lathe(PackedVector2Array([Vector2(0.356, 0), Vector2(0, 0.0001)]), _water, 28), Vector3(0, WATER, 0))
	for i: int in EVANGELISTS.size():
		var turn := TAU * i / 4.0
		var carved := (load(CARVINGS) as PackedScene).instantiate() as Node3D
		for one: Node in carved.find_children("*", "MeshInstance3D", true, false):
			if one.name == EVANGELISTS[i]:
				var shown := part((one as MeshInstance3D).mesh, Vector3(sin(turn), 0, cos(turn)) * 0.444 + Vector3(0, 0.952, 0))
				shown.rotation.y = turn
				shown.scale = Vector3.ONE * 0.95
				shown.material_override = load("res://art/materials/cathedral_carved.tres") as Material
		carved.free()
	_cover = pivot(Vector3(0, SHUT, 0))
	part(LibThings.mesh("cathedral_nave_stone", "cover", "cathedral_nave_stone"), Vector3.ZERO, _cover)
	_weight = pivot(WEIGHT)
	_add_dove()
	_chain = _link()
	_other_chain = _link()
	_pull = handle("", Vector3(0.24, 0.85, 0.24), Vector3(0, -0.40, 0), func(_player: Player) -> void: move(not is_open), _weight)
	handle("Lift the cover", Vector3(0.7, 0.5, 0.7), Vector3(0, 0.27, 0), func(_player: Player) -> void:
		if not is_open:
			sound("cathedral_nave_cover", Vector3(0, SHUT, 0), -10.0, 1.3)
			Captions.say(self, "The cover is too heavy to lift by hand. Pull down the dove by the wall.", 4.0), _cover)
	_dip = handle("Touch the water", Vector3(0.62, 0.10, 0.62), Vector3(0, 1.13, 0), _touch)
	_carry(0.0)
	_name_things()
	set_process(false)


## A white dove on a lead weight, in an iron stirrup, with a rope to pull it by.
func _add_dove() -> void:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, -0.40), Vector2(0.050, -0.40), Vector2(0.066, -0.385), Vector2(0.066, -0.305), Vector2(0.058, -0.292), Vector2(0.058, -0.284), Vector2(0.070, -0.276), Vector2(0.070, -0.266), Vector2(0, -0.264)], Vector3.ZERO, "#5b6068 r0.45 m0.6", Vector3.ZERO, 20)
	for side: float in [-1.0, 1.0]:
		made.tube([Vector3(side * 0.062, -0.29, 0), Vector3(side * 0.082, -0.24, 0), Vector3(side * 0.082, -0.09, 0), Vector3(side * 0.058, -0.030, 0), Vector3(0, 0.0, 0)], 0.0045, "#25272a r0.55 m0.7", 6)
	made.lathe([Vector2(0.004, -0.012), Vector2(0.012, -0.008), Vector2(0.012, 0.010), Vector2(0.004, 0.014)], Vector3.ZERO, "#25272a r0.55 m0.7", Vector3.ZERO, 10)
	made.tube([Vector3(0, -0.40, 0), Vector3(0, -0.70, 0)], 0.007, "#27468f r0.9", 6)
	made.lathe([Vector2(0, -0.80), Vector2(0.022, -0.795), Vector2(0.017, -0.725), Vector2(0.021, -0.715), Vector2(0.021, -0.700), Vector2(0.010, -0.690), Vector2(0, -0.690)], Vector3.ZERO, "#27468f r0.95", Vector3.ZERO, 12)
	part(made.build(), Vector3.ZERO, _weight)
	var dove := (load(DOVE) as PackedScene).instantiate() as Node3D
	dove.position = Vector3(0, -0.266, 0)
	_weight.add_child(dove)
	for shown: Node in dove.find_children("*", "GeometryInstance3D", true, false):
		(shown as GeometryInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC


func _link() -> MeshInstance3D:
	return tube([Vector3(0, 0, 0), Vector3(0, 1, 0)], 0.007, "#25272a r0.55 m0.7")


func _carry(now: float) -> void:
	_part = now
	_cover.position.y = SHUT + now * LIFT
	_weight.position.y = WEIGHT.y - now * LIFT
	var top := _cover.position.y + 1.40
	_chain.position = Vector3(0, top, 0)
	_chain.scale.y = PULLEY + 0.08 - top
	_other_chain.position = Vector3(WEIGHT.x, _weight.position.y, 0)
	_other_chain.scale.y = PULLEY + 0.08 - _weight.position.y


func move(up: bool) -> void:
	is_open = up
	_name_things()
	if _tween != null:
		_tween.kill()
	sound("cathedral_nave_chain", Vector3(WEIGHT.x, 2.0, 0), -4.0, 1.0 if up else 0.94)
	_tween = create_tween()
	_tween.tween_method(_carry, _part, 1.0 if up else 0.0, 2.6).set_trans(Tween.TRANS_SINE)
	if not up:
		_tween.tween_callback(sound.bind("cathedral_nave_cover", Vector3(0, SHUT, 0), -6.0))


func _touch(player: Player) -> void:
	touches += 1
	var ahead := to_local(player.camera.global_position)
	var at := Vector2(ahead.x, ahead.z).limit_length(0.16)
	_water.set_shader_parameter(&"at", at)
	_clock = 0.0
	_water.set_shader_parameter(&"touched", 0.0)
	set_process(true)
	sound("cathedral_nave_drop", Vector3(at.x, WATER, at.y), -2.0, randf_range(0.93, 1.07))


func _process(delta: float) -> void:
	_clock += delta
	_water.set_shader_parameter(&"clock", _clock)
	if _clock > 6.0:
		set_process(false)


func _name_things() -> void:
	_pull.prompt = "Let the cover down" if is_open else "Pull the dove down"
	_dip.enabled = is_open
	_dip.collision_layer = Interactable.LAYER if is_open else 0


func capture() -> Variant:
	return {"open": is_open, "touches": touches}


func restore(state: Variant) -> void:
	is_open = bool((state as Dictionary).get("open", false))
	touches = int((state as Dictionary).get("touches", 0))
	_carry(1.0 if is_open else 0.0)
	_name_things()
