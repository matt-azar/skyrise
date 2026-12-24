class_name MobyHoldBilge
extends Prop
## The bilge under its grating by the mainmast. Now and then, when nobody has looked for a
## while, something white is down there with an eye open. It goes the same way it came.

const RARE := 0.22 ## The chance each time the player has been away from it.

@export var size := Vector2(1.8, 0.9)

var white := false

var _water: ShaderMaterial
var _was_near := false
var _unseen := 0.0


func _ready() -> void:
	_water = ShaderMaterial.new()
	_water.shader = preload("res://game/props/moby/hold_bilge.gdshader")
	_water.set_shader_parameter(&"size", size)
	var flat := PlaneMesh.new()
	flat.size = size
	flat.material = _water
	var surface := part(flat, Vector3(0, 0.006, 0))
	surface.visibility_range_end = 16.0
	var clock := Timer.new()
	clock.wait_time = 0.5
	clock.autostart = true
	clock.timeout.connect(_look)
	add_child(clock)


func _look() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or player.global_position.distance_to(global_position) > 14.0:
		return
	var ship := Pequod.of(self)
	if ship != null and ship.is_any_watched([global_position, to_global(Vector3(size.x / 2, 0, 0)), to_global(Vector3(-size.x / 2, 0, 0))]):
		_unseen = 0.0
		if white and player.global_position.distance_to(global_position) < 3.0:
			_was_near = true
		return
	_unseen += 0.5
	if white and _was_near:
		change(false)
	elif not white and _unseen > 12.0:
		_unseen = 0.0
		if randf() < RARE:
			change(true)


func change(now: bool) -> void:
	white = now
	_was_near = false
	_water.set_shader_parameter(&"white", 1.0 if now else 0.0)
	_water.set_shader_parameter(&"where", Vector2(randf_range(-0.35, 0.35), randf_range(-0.08, 0.1)))
