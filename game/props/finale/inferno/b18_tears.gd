class_name B18Tears
extends Prop
## Friar Alberigo, thrown back in the ice. "Lift from mine eyes the rigid veils." The ice breaks off, his tears
## run, and after a while they have frozen again.

const FREEZING := 30.0 # Seconds.

var is_clear := false

var _visor: MeshInstance3D
var _handle: Interactable
var _drops: Array[MeshInstance3D] = []
var _bits: Array[MeshInstance3D] = []


func _ready() -> void:
	var skin := FinaleFigures.stone(Color("#8d8f98"), 0.55, 0.0, 0.3)
	skin.set_shader_parameter(&"rim", 0.5)
	add_child(FinaleFigures.one("b18_reversed", skin))
	var ice := B18Lake.freeze(B18Lake.paint("tear"))
	_visor = FinaleFigures.one("b18_visor", ice)
	add_child(_visor)
	_handle = handle("Break the ice from his eyes", Vector3(0.5, 0.5, 0.7), Vector3(0, 0.25, -0.25), _break)
	var ball_ := SphereMesh.new()
	ball_.radius = 0.006
	ball_.height = 0.012
	for i: int in 4:
		var drop := part(ball_, Vector3.ZERO)
		drop.material_override = ice
		drop.visible = false
		_drops.append(drop)
	var chip := PrismMesh.new()
	chip.size = Vector3(0.035, 0.03, 0.012)
	for i: int in 7:
		var bit := part(chip, Vector3.ZERO)
		bit.material_override = ice
		bit.visible = false
		_bits.append(bit)


func _break(_player: Player) -> void:
	if is_clear:
		return
	is_clear = true
	_handle.enabled = false
	_visor.visible = false
	sound("b18_ice_break", Vector3(0, 0.3, -0.3), -4.0)
	for i: int in _bits.size():
		var bit := _bits[i]
		var side := -1.0 if i % 2 == 0 else 1.0
		var from := Vector3(side * randf_range(0.01, 0.05), 0.35, -0.32 + randf_range(-0.03, 0.03))
		var to := Vector3(side * randf_range(0.14, 0.42), 0.075, -0.3 + randf_range(-0.3, 0.3))
		bit.visible = true
		bit.position = from
		bit.rotation = Vector3(randf() * 6.0, randf() * 6.0, 0)
		var fall := create_tween().set_parallel()
		fall.tween_property(bit, "position:x", to.x, 0.45)
		fall.tween_property(bit, "position:z", to.z, 0.45)
		fall.tween_property(bit, "position:y", to.y, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_property(bit, "rotation", bit.rotation + Vector3(4, 2, 1), 0.45)
	for i: int in _drops.size():
		var drop := _drops[i]
		var side := -1.0 if i % 2 == 0 else 1.0
		var run := create_tween()
		run.tween_interval(0.9 + i * 1.3)
		run.tween_callback(func() -> void: drop.visible = true)
		run.tween_property(drop, "position", Vector3(side * 0.083, 0.27, -0.315), 2.6).from(Vector3(side * 0.045, 0.335, -0.325)).set_trans(Tween.TRANS_SINE)
	var again := create_tween()
	again.tween_interval(FREEZING)
	again.tween_callback(_freeze)


func _freeze() -> void:
	is_clear = false
	_handle.enabled = true
	_visor.visible = true
	(_visor.material_override as ShaderMaterial).set_shader_parameter(&"grown", 0.0)
	create_tween().tween_method(func(to: float) -> void: (_visor.material_override as ShaderMaterial).set_shader_parameter(&"grown", to), 0.0, 1.0, 5.0)
	for drop: MeshInstance3D in _drops:
		drop.visible = false
	for bit: MeshInstance3D in _bits:
		bit.visible = false
