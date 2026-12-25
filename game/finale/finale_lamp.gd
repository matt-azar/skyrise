class_name FinaleLamp
extends Node3D
## The hand lamp from the dark wood, at the lower left of the player's view. Its flame
## leans toward whatever matters next, so nobody has to be told. It weakens with every
## circle of the Inferno and goes out in the garden at the top of Purgatorio.

const AT := Vector3(-0.34, -0.3, -0.62)
const LEAN := 0.75 # Radians at most.
const CIRCLES := 9

var is_going_out := false
## How much air the flame has. An act can take it away for a while.
var air := 1.0

var _flame := Node3D.new()
var _light := OmniLight3D.new()
var _strength := 1.0
var _time := 0.0
var _turn := Quaternion.IDENTITY # Of the flame, away from upright.


func _ready() -> void:
	position = AT
	for part: Array in [[Vector3(0.09, 0.015, 0.09), Vector3(0, -0.07, 0), "hotel_gold"], [Vector3(0.07, 0.012, 0.07), Vector3(0, 0.1, 0), "hotel_gold"],
			[Vector3(0.018, 0.03, 0.018), Vector3(0, -0.05, 0), "metal_dark"]]:
		_add(Blocks.cylinder_mesh(part[0], part[2]), part[1], self)
	for i: int in 4:
		var turn := TAU * (i + 0.5) / 4.0
		_add(Blocks.cylinder_mesh(Vector3(0.005, 0.17, 0.005), "hotel_gold"), Vector3(cos(turn) * 0.036, 0.015, sin(turn) * 0.036), self)
	_flame.position = Vector3(0, -0.035, 0)
	add_child(_flame)
	_add(Shapes.sphere(Vector3(0.02, 0.066, 0.02), Blocks.material("#ffb860 g5")), Vector3(0, 0.032, 0), _flame)
	_light.light_color = Color(1.0, 0.72, 0.42)
	_light.position = Vector3(0, 0.05, 0)
	_light.light_specular = 0.2
	add_child(_light)
	_shine(_strength)


## How far along the player is, as the place of the level in the finale.
func weaken(step: int) -> void:
	_strength = lerpf(1.0, 0.42, clampf(step / float(CIRCLES - 1), 0.0, 1.0))
	_shine(_strength)


func go_out() -> void:
	is_going_out = true
	Sounds.play(self, "finale_lamp_out", Vector3.ZERO, -10.0)
	var tween := create_tween()
	tween.tween_method(_shine, _strength, 0.0, 5.0).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "position:y", AT.y - 0.5, 1.5)
	tween.tween_callback(queue_free)


func _process(delta: float) -> void:
	_time += delta
	var focus := Finale.of(self).focus()
	var lean := Vector3.ZERO
	if focus != Vector3.INF:
		lean = (focus - (get_parent() as Node3D).global_position).normalized()
	# The lamp hangs upright, whichever way the player looks.
	global_basis = Basis(Vector3.UP, global_basis.get_euler().y)
	var up := (Vector3.UP * 1.1 + lean * LEAN + Vector3(sin(_time * 5.1), 0, cos(_time * 4.3)) * 0.03).normalized()
	var turn := Quaternion(Vector3.UP, up)
	_turn = _turn.slerp(turn, 1.0 - exp(-4.0 * delta))
	_flame.global_basis = Basis(_turn).scaled(Vector3.ONE * maxf(_light.light_energy / 1.6, 0.01))
	if not is_going_out:
		_light.light_energy = air * _strength * (1.6 + sin(_time * 9.0) * 0.05 + sin(_time * 23.0) * 0.03)


func _shine(strength: float) -> void:
	_light.light_energy = 1.6 * strength
	_light.omni_range = 4.0 + 7.0 * strength


func _add(mesh: Mesh, at: Vector3, parent: Node3D) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
