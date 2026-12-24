extends HauntedAtticProp
## A rocking chair that rocks while nobody looks, and is very nearly still when
## somebody does.

var _chair: Node3D
var _swing := 0.0
var _clock := 0.0
var _creak := 0.0


func _ready() -> void:
	_chair = pivot(Vector3.ZERO)
	thing("res://art/models/Rockingchair_01/Rockingchair_01.gltf", Vector3(0, -0.09, 0), 0.0, 1.0, _chair)


func _process(delta: float) -> void:
	var at_home := house()
	if at_home == null or not is_near(12.0):
		return
	var seat := get_node_or_null(^"Seat1") as Seat
	var sat_in := seat != null and seat.sitter != null
	var wanted := 0.07 if sat_in else (0.0 if at_home.is_watched(global_position + Vector3.UP * 0.7) or at_home.is_at_peace() else 0.15)
	_swing = lerpf(_swing, wanted, 1.0 - exp(-delta * (1.3 if wanted < _swing else 3.0)))
	_clock += delta
	_chair.rotation.x = _swing * sin(_clock * 2.3)
	_creak -= delta
	if _swing > 0.05 and _creak < 0.0:
		_creak = TAU / 2.3
		sound("creak", Vector3(0, 0.1, 0), -22.0, randf_range(1.15, 1.3))
