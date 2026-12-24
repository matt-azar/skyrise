class_name FreightDockDoor
extends Prop
## A roll-up door on the dock, facing +Z, with its button on the right. What
## happens depends on `kind`:
##   jam    rises a hand's width, sticks, and drops
##   truck  opens on a truck that has been backed up to it, and starts open
##   brick  stays shut until the shipping order is filled

const WIDE := 2.6
const TALL := 2.7
const SLATS := 18

@export_enum("jam", "truck", "brick") var kind := "jam"
@export var number := 1

var is_open := false

var _curtain: Node3D
var _wall: StaticBody3D
var _light: OmniLight3D
var _lamp: MeshInstance3D
var _busy := false


func _ready() -> void:
	add_to_group(&"freight_dock_doors")
	remember()
	_wall = StaticBody3D.new()
	add_child(_wall)
	Blocks.add_shape(_wall, "Curtain", Vector3(WIDE, TALL, 0.08), Vector3(0, TALL / 2.0, 0))
	_curtain = pivot(Vector3.ZERO)
	var m := FreightMesh.new()
	m.look(0.3, 0.55)
	for i: int in SLATS:
		m.box(Vector3(WIDE, TALL / SLATS - 0.006, 0.03), Vector3(0, i * TALL / SLATS + 0.02, 0), "#66735f" if i % 6 else "#5d6957", Vector3(4, 0, 0))
	m.box(Vector3(WIDE, 0.07, 0.06), Vector3.ZERO, "#c2862a")
	part(m.mesh(), Vector3.ZERO, _curtain)
	words(str(number), 0.7, Vector3(0, 1.75, 0.03), Color("d8cfb0"), "bold", _curtain)
	if kind == "jam": # Something pale lies under it.
		_light = lamp(Vector3(0, 0.1, -0.12), Color("a9c4d8"), 0.0, 3.0)
	var plate := pivot(Vector3(WIDE / 2.0 + 0.45, 1.3, -0.12))
	rounded(Vector3(0.14, 0.26, 0.07), 0.012, Vector3.ZERO, "#c2862a r0.5 m0.1", plate)
	_lamp = ball(0.022, Vector3(0, 0.085, 0.036), "#5a2018 r0.3", plate)
	cylinder(0.026, 0.03, Vector3(0, -0.02, 0.04), "#1e1c1b r0.4", plate).rotation.x = PI / 2.0
	handle("Press the door button", Vector3(0.26, 0.36, 0.2), Vector3(0, 0, 0.06), func(_player: Player) -> void: press(), plate)
	if kind == "truck":
		_put_door(true, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_put_door(bool(state), true)


func press() -> void:
	sound("freight_relay", Vector3(1.7, 1.3, 0), -8.0)
	if _busy or not Basement.of(self).power():
		return
	match kind:
		"jam":
			_jam()
		"truck":
			_put_door(not is_open, false)
		"brick":
			if is_open:
				_put_door(false, false)
			else:
				sound("freight_buzz", Vector3(1.7, 1.3, 0), -8.0)
				Captions.say(self, "Dock 3 opens when the order is filled.")


## The order was filled.
func release() -> void:
	if not is_open:
		_put_door(true, false)


func _jam() -> void:
	_busy = true
	sound("freight_door_roll", Vector3(0, TALL, 0), -4.0)
	var move := create_tween()
	move.tween_property(_curtain, "position:y", 0.24, 0.7)
	move.parallel().tween_property(_light, "light_energy", 1.6, 0.7)
	move.tween_callback(func() -> void: sound("freight_bump", Vector3(0, 0.3, 0), -2.0))
	move.tween_property(_curtain, "position:y", 0.2, 0.08)
	move.tween_interval(3.4)
	move.tween_callback(func() -> void: sound("freight_wind_under", Vector3(0, 0.1, 0), -6.0))
	move.tween_interval(2.2)
	move.tween_property(_curtain, "position:y", 0.0, 0.16).set_ease(Tween.EASE_IN)
	move.parallel().tween_property(_light, "light_energy", 0.0, 0.16)
	move.tween_callback(func() -> void:
		sound("freight_door_slam", Vector3(0, 0.1, 0), -2.0)
		_busy = false)


func _put_door(open: bool, instant: bool) -> void:
	if instant:
		is_open = open
		_curtain.position.y = TALL - 0.12 if open else 0.0
		_curtain.scale.y = 0.13 if open else 1.0
		_wall.collision_layer = 0 if open else 1
		_show()
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if not open and player != null and absf(to_local(player.global_position).z) < 0.6 and absf(to_local(player.global_position).x) < WIDE:
		sound("freight_buzz", Vector3(1.7, 1.3, 0), -8.0)
		return
	_busy = true
	is_open = open
	_wall.collision_layer = 0 if open else 1
	sound("freight_door_roll", Vector3(0, TALL, 0), -3.0)
	var move := create_tween().set_parallel()
	move.tween_property(_curtain, "position:y", TALL - 0.12 if open else 0.0, 2.2).set_trans(Tween.TRANS_SINE)
	move.tween_property(_curtain, "scale:y", 0.13 if open else 1.0, 2.2).set_trans(Tween.TRANS_SINE)
	move.chain().tween_callback(func() -> void:
		_busy = false
		sound("freight_door_slam", Vector3(0, 0.2 if not open else TALL, 0), -6.0)
		_show())


func _show() -> void:
	_lamp.material_override = Blocks.material("#7dff8a r0.3 g2" if is_open else "#ff5a3a r0.3 g1.4")
