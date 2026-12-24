extends Prop
## Base for plants that open and glow while the greenhouse has its night.
## Subclasses override `_grow`, and may add what happens on a touch.

const SECONDS := 5.0

## The same number always grows the same plant.
@export var plant_seed := 1
@export var size := 1.0
## Whether it lights what is around it. Turn it off where plants stand close.
@export var light := true

## 0 by day, 1 by night.
var openness := 0.0

var _blooms: Array[MeshInstance3D] = []
var _lamp: OmniLight3D
var _light_energy := 0.55
var _tween: Tween
var _handle: Interactable


func _ready() -> void:
	await _grow()
	var garden := Garden.of(self)
	GreenhouseClimate.of(self)
	garden.changed.connect(func(key: StringName) -> void:
		if key == &"night":
			_change(1.0 if garden.value(key, false) else 0.0))
	_set_open(1.0 if garden.value(&"night", false) else 0.0)


## Override to add the plant. Give what opens to `_add_bloom`.
func _grow() -> void:
	await FloorManager.breathe(self)


func _add_bloom(mesh: Mesh, at := Vector3.ZERO, parent: Node3D = self) -> MeshInstance3D:
	var node := part(mesh, at, parent)
	_blooms.append(node)
	return node


func _add_light(at: Vector3, reach: float) -> void:
	if light:
		_lamp = lamp(at, GreenhouseParts.MOON, 0.0, reach)


func _change(wanted: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(randf_range(0.6, 1.8) if wanted > 0.0 else 0.0)
	_tween.tween_method(_set_open, openness, wanted, SECONDS * (1.0 if wanted > 0.0 else 0.6))


func _set_open(amount: float) -> void:
	openness = amount
	for bloom: MeshInstance3D in _blooms:
		bloom.set_instance_shader_parameter(&"open", amount)
		bloom.set_instance_shader_parameter(&"glow", amount)
	if _lamp != null:
		_lamp.light_energy = _light_energy * amount
		_lamp.visible = amount > 0.01


## Sends a ring of brightness out from a point, for a touch.
func _pulse(at: Vector3, reach: float) -> void:
	create_tween().tween_method(func(away: float) -> void:
		for bloom: MeshInstance3D in _blooms:
			var from := bloom.transform.affine_inverse() * at
			bloom.set_instance_shader_parameter(&"pulse", Vector4(from.x, from.y, from.z, away if away < reach else 0.0)), 0.01, reach, 1.5)


## Where the player's look meets a flat height, from the prop's origin.
func _touched(player: Player, height: float) -> Vector3:
	var hit: Variant = Plane(Vector3.UP, height).intersects_ray(to_local(player.camera.global_position),
			global_basis.inverse() * -player.camera.global_basis.z)
	return hit if hit != null else Vector3(0, height, 0)
