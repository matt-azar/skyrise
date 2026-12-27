class_name FinaleLamp
extends Node3D
## The hand lamp from the dark wood, at the lower left of the player's view. Its flame
## leans toward whatever matters next, so nobody has to be told. It weakens with every
## circle of the Inferno and goes out in the garden at the top of Purgatorio.
##
## Q sets it down when the hands carry nothing else, and it can be picked up again. Finale gives
## it back by itself on the next level.

const AT := Vector3(-0.34, -0.3, -0.62)
const LEAN := 0.75 # Radians at most.
const CIRCLES := 9
const FOOT := 0.077 ## From its middle down to where it stands.
const DROP := 3.0 ## Meters below the hand that it can be set down.
const REMINDER := "Lamp     [Q]  Put down"
const REMINDS_FOR := 8.0 ## Seconds, for somebody who has put it down before.
const PUT_DOWN := "finale:lamp_put_down" ## The fact that they have.

var is_going_out := false
## How much air the flame has. An act can take it away for a while.
var air := 1.0

var _flame := Node3D.new()
var _light := OmniLight3D.new()
var _strength := 1.0
var _time := 0.0
var _turn := Quaternion.IDENTITY # Of the flame, away from upright.
var _touch: Interactable # Only where it stands by itself.
var _in_hand_for := 0.0
var _reminds := false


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
	_remind(false)
	Sounds.play(self, "finale_lamp_out", Vector3.ZERO, -10.0)
	var tween := create_tween()
	tween.tween_method(_shine, _strength, 0.0, 5.0).set_trans(Tween.TRANS_SINE)
	if is_down(): # It stays where it stands, cold.
		_touch.queue_free()
		return
	tween.tween_property(self, "position:y", AT.y - 0.5, 1.5)
	tween.tween_callback(queue_free)


## Whether it stands somewhere instead of being carried.
func is_down() -> bool:
	return _touch != null


## Sets it down on what the player looks at, or on the ground before them. False where there is nothing to stand on.
func put_down() -> bool:
	var camera := get_parent() as Node3D
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var space := get_world_3d().direct_space_state
	var ahead := -camera.global_basis.z
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position + ahead * Player.REACH, 1, [player.get_rid()])
	var hit := space.intersect_ray(query)
	if hit.is_empty() or (hit.normal as Vector3).y < 0.8:
		var before := Vector3(ahead.x, 0, ahead.z).normalized() * 0.55
		query.to = camera.global_position + before
		hit = space.intersect_ray(query)
		query.from = camera.global_position + before * (1.0 if hit.is_empty() else 0.0) # Not into a wall.
		query.to = query.from + Vector3.DOWN * DROP
		hit = space.intersect_ray(query)
		if hit.is_empty() or (hit.normal as Vector3).y < 0.5:
			return false
	_remind(false)
	Facts.put(PUT_DOWN, true, ["finale"])
	# Under what it stands on, so that a boat takes it along.
	reparent(hit.collider as Node)
	_light.position.y = 0.16
	var to := (hit.position as Vector3) + Vector3.UP * FOOT
	var tween := create_tween()
	tween.tween_property(self, "position", (get_parent() as Node3D).to_local(to), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: Sounds.play(self, "land_metal", Vector3.ZERO, -20.0, 1.2))
	_touch = Interactable.new()
	_touch.name = "PickUp"
	_touch.prompt = "Pick up the lamp"
	Blocks.add_shape(_touch, "Shape", Vector3(0.2, 0.26, 0.2), Vector3(0, 0.03, 0))
	_touch.used.connect(func(_by: Player) -> void: Finale.of(self).bring_lamp())
	add_child(_touch)
	return true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra") and _may_be_put_down():
		put_down()


## Q belongs to what the hands carry first, and on 81 to the eyes.
func _may_be_put_down() -> bool:
	if is_down() or is_going_out or P81Eyes.of(self) != null or Hands.carried(self) != null:
		return false
	var player := get_tree().get_first_node_in_group(&"player") as Player
	return player.station == null and not player.frozen and not player.swimming


## Call before freeing it, to take its reminder off the screen.
func forget() -> void:
	_remind(false)


func _remind(wanted: bool) -> void:
	if wanted == _reminds:
		return
	_reminds = wanted
	if wanted:
		Captions.carry(self, REMINDER)
	elif Hands.carried(self) == null: # Otherwise the words there are about that by now.
		Captions.carry(self, "")


func _process(delta: float) -> void:
	_time += delta
	_in_hand_for += delta
	_remind(_may_be_put_down() and (_in_hand_for < REMINDS_FOR or not Facts.has(PUT_DOWN)))
	var focus := Finale.of(self).focus()
	var lean := Vector3.ZERO
	if focus != Vector3.INF:
		lean = (focus - (global_position if is_down() else (get_parent() as Node3D).global_position)).normalized()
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
