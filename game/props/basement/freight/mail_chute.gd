class_name FreightMailChute
extends Prop
## The glass mail chute from every floor above. Now and then a letter falls down
## it, though nobody is up there, and lands in the box.

const NEAR := 15.0
const TOP := 4.35
const BOX := 0.95

var fallen := 0 # So far.
var waiting := 0 # In the box.
var _next := 7.0
var _letter: Node3D
var _count: Node3D


func _ready() -> void:
	remember()
	_letter = pivot(Vector3(0, TOP, 0.1))
	var m := FreightMesh.new()
	m.look(0.0, 0.9).box(Vector3(0.11, 0.2, 0.003), Vector3.ZERO, "#e9e1c8").box(Vector3(0.02, 0.026, 0.004), Vector3(0.035, 0.16, 0), "#8f3a30")
	part(m.mesh(), Vector3.ZERO, _letter)
	_letter.visible = false
	FreightHandle.add(self, Vector3(0.6, 0.6, 0.3), Vector3(0, 0.72, 0.2), func(_player: Player) -> String:
		return "Take a letter" if waiting > 0 else "Look in the mail box", func(player: Player) -> void:
		if waiting <= 0:
			sound("freight_flap", Vector3(0, BOX, 0.1), -10.0)
			Captions.say(self, "Empty. The glass is humming a little.")
			return
		var letters: Array = Building.read_json("res://data/basement_freight/mail.json").chute
		Hands.of(player).take(FreightGoods.slip(letters[(fallen - waiting) % letters.size()], "Letter"))
		waiting -= 1
		sound("freight_flap", Vector3(0, BOX, 0.1), -10.0))


func capture() -> Variant:
	return [fallen, waiting]


func restore(state: Variant) -> void:
	fallen = int(state[0])
	waiting = int(state[1])


func _process(delta: float) -> void:
	var eyes := get_viewport().get_camera_3d()
	if eyes == null or eyes.global_position.distance_squared_to(global_position) > NEAR * NEAR:
		return
	_next -= delta
	if _next < 0.0:
		_next = randf_range(40.0, 90.0)
		drop()


func drop() -> void:
	_letter.visible = true
	_letter.position.y = TOP
	sound("freight_letter_fall", Vector3(0, 2.5, 0.1), -6.0)
	var fall := create_tween()
	fall.tween_property(_letter, "position:y", BOX, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_callback(func() -> void:
		_letter.visible = false
		fallen += 1
		waiting = mini(waiting + 1, 6)
		sound("freight_flap", Vector3(0, BOX, 0.1), -4.0))
