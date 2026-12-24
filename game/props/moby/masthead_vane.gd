class_name MobyMastheadVane
extends Prop
## A whale weathercock waiting for a steeple. Spin it, and it comes to rest pointing at
## where the next whale will rise, as seen from the masthead.

var spin := 0.0

var _vane: Node3D
var _goal := 0.0
var _settling := false


func _ready() -> void:
	var gilt := "#8f7440 r0.5 m0.7"
	_vane = pivot(Vector3(0, 1.62, 0))
	var art := BowlingAssembly.new()
	var whale := PackedVector2Array([Vector2(0.44, 0.02), Vector2(0.43, 0.14), Vector2(0.36, 0.2), Vector2(0.16, 0.21), Vector2(0.03, 0.17), Vector2(-0.05, 0.175), Vector2(-0.18, 0.11), Vector2(-0.29, 0.1), Vector2(-0.4, 0.2), Vector2(-0.44, 0.17), Vector2(-0.4, 0.09), Vector2(-0.45, 0.02), Vector2(-0.4, -0.01), Vector2(-0.3, 0.045), Vector2(-0.15, 0.03), Vector2(0.0, -0.02), Vector2(0.12, -0.035), Vector2(0.3, 0.025)])
	whale.reverse()
	art.prism(whale, 0.022, Vector3.ZERO, gilt)
	art.prism(PackedVector2Array([Vector2(0.44, -0.025), Vector2(0.42, -0.005), Vector2(0.17, -0.02), Vector2(0.16, -0.045)]), 0.02, Vector3.ZERO, gilt)
	art.ball(Vector3(0.018, 0.018, 0.034), Vector3(0.24, 0.085, 0), "#15130f r0.5")
	art.lathe([Vector2(0, 0), Vector2(0.016, 0), Vector2(0.016, 0.09), Vector2(0, 0.09)], Vector3(0.02, -0.09, 0), gilt, Vector3.ZERO, 10)
	part(art.build(), Vector3.ZERO, _vane)
	handle("Spin the weathercock", Vector3(0.7, 0.5, 0.5), Vector3(0, 1.68, 0), func(_player: Player) -> void:
		spin = 11.0
		_settling = true
		sound("moby_masthead_vane", Vector3(0, 1.6, 0), -8.0)
		fact("moby_vane")
		set_process(true))
	set_process(false)
	FloorManager.when_complete(rest)


## The way it should point, as an angle about the upright.
func bearing() -> float:
	var whales := MobyMastheadWhales.of(self)
	var way := (whales.spot if whales != null else Vector3(-1500, 0, 1200)) * Vector3(1, 0, 1)
	way = (way - Vector3(0.6, 0, 9.4)).normalized()
	return atan2(-way.z, way.x) - global_rotation.y # Its nose is along +X.


func rest() -> void:
	if is_inside_tree():
		_vane.rotation.y = bearing()


func _process(delta: float) -> void:
	if spin > 1.2:
		spin *= exp(-1.05 * delta)
		_vane.rotation.y += spin * delta
		_goal = bearing()
		return
	_vane.rotation.y = lerp_angle(_vane.rotation.y, _goal, 1.0 - exp(-2.2 * delta))
	if absf(angle_difference(_vane.rotation.y, _goal)) < 0.01:
		spin = 0.0
		_settling = false
		set_process(false)
