class_name B12Feast
extends Prop
## What is left of a table in the mud, carved of one stone with all that was on it (tools/finale/b12_feast.py). The cup is loose. Set upright, it
## fills with rain, slowly, and can be poured out again.

const FILLS := 50.0 ## Seconds.
const CUP := Vector3(-0.02, 0.0, 0.12)
const DEEP := 0.085

var full := 0.0

var _cup: Node3D
var _water: MeshInstance3D
var _handle: Interactable
var _stands := false
var _pouring := false


func _ready() -> void:
	var field := B12Field.of()
	position.y += field.height(position.x, position.z) + 0.44
	rotation += Vector3(0.09, 0, -0.05)
	var scene := (load("res://art/models/finale_rock/b12_feast.glb") as PackedScene).instantiate()
	var table := part((scene.get_node(^"part") as MeshInstance3D).mesh, Vector3.ZERO)
	scene.free()
	var stone := B12Weather.stone(Color("#8f8163"), position.y + FloorManager.containing(self).global_position.y - 0.45, 0.5)
	stone.set_shader_parameter(&"gloss", 1.5)
	stone.set_shader_parameter(&"seen", Vector2(0.7, 0.9))
	table.material_override = stone
	for half: Array in [[Vector3(1.86, 0.8, 1.2), Vector3(-0.57, -0.4, 0), 0.0], [Vector3(1.14, 0.8, 1.2), Vector3(0.93, -0.46, 0), -0.115]]:
		var solid := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = half[0]
		solid.shape = shape
		solid.position = half[1]
		solid.rotation.z = half[2]
		add_child(solid)
	_cup = pivot(CUP)
	var pewter := B12Weather.stone(Color("#77726a"), -100.0, 0.0)
	pewter.set_shader_parameter(&"rim", 0.3)
	pewter.set_shader_parameter(&"gloss", 1.6)
	var side: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.046, 0.008), Vector2(0.014, 0.02), Vector2(0.011, 0.05), Vector2(0.018, 0.058), Vector2(0.012, 0.066), Vector2(0.03, 0.08),
			Vector2(0.047, 0.105), Vector2(0.052, 0.14), Vector2(0.056, 0.172), Vector2(0.052, 0.172), Vector2(0.047, 0.14), Vector2(0.042, 0.108), Vector2(0.0, 0.086)]
	lathe(side, Vector3.ZERO, "#777777", _cup).material_override = pewter
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.001
	_water = part(disc, Vector3.ZERO, _cup)
	var wine := B12Weather.stone(Color("#1a120c"), -100.0, 0.0)
	wine.set_shader_parameter(&"gloss", 3.0)
	_water.material_override = wine
	_handle = handle("Set the cup upright", Vector3(0.24, 0.24, 0.24), CUP + Vector3(0, 0.09, 0), _use)
	_topple()
	_fill()


func _process(delta: float) -> void:
	if not _stands or _pouring:
		return
	full = minf(1.0, full + delta / FILLS)
	_fill()
	_handle.prompt = "Pour out the water" if full > 0.12 else "Lay the cup down"


func _use(_player: Player) -> void:
	if _pouring:
		return
	_pouring = true
	var turn := create_tween()
	if _stands:
		if full > 0.12:
			sound("finale_b12_pour", CUP, -6.0)
		else:
			sound("finale_b12_cup", CUP, -10.0)
		turn.tween_property(_cup, "rotation:z", -1.75, 0.7).set_trans(Tween.TRANS_SINE)
		turn.parallel().tween_property(self, "full", 0.0, 0.7)
		turn.parallel().tween_property(_cup, "position:y", CUP.y + 0.055, 0.7)
		turn.tween_callback(func() -> void:
			_stands = false
			_handle.prompt = "Set the cup upright")
	else:
		sound("finale_b12_cup", CUP, -8.0)
		turn.tween_property(_cup, "rotation:z", 0.13, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		turn.parallel().tween_property(_cup, "position:y", CUP.y, 0.5)
		turn.tween_callback(func() -> void: _stands = true)
	turn.tween_callback(func() -> void:
		_pouring = false
		_fill())


func _topple() -> void:
	_cup.rotation = Vector3(0, 0.6, -1.75)
	_cup.position.y = CUP.y + 0.055


func _fill() -> void:
	_water.visible = full > 0.02
	_water.position.y = 0.088 + DEEP * 0.93 * full
	var wide := lerpf(0.02, 0.0505, sqrt(full))
	_water.scale = Vector3(wide, 1.0, wide)
