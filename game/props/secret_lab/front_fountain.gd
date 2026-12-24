extends Prop
## A drinking fountain. It runs while the button is held in, about three seconds,
## and fills whatever can be filled.

const SPOUT := Vector3(-0.1, 0.97, 0.05)

var drinks := 0

var _arc: MeshInstance3D
var _hiss: AudioStreamPlayer3D
var _button: MeshInstance3D
var _turn := 0


func _ready() -> void:
	var path := PackedVector3Array()
	for i: int in 9:
		var t := i / 8.0
		path.append(SPOUT + Vector3(0.19 * t, 0.26 * t - 0.36 * t * t, 0.03 * t))
	_arc = part(Shapes.tube(path, 0.006, Blocks.material("#d8ecf4 r0.05 a0.5"), 7), Vector3.ZERO)
	_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arc.hide()
	_hiss = loop("loop_water_tap", SPOUT, -16.0, 8.0)
	_button = cylinder(0.02, 0.02, Vector3(0.12, 0.86, 0.205), "chrome")
	_button.rotation.x = PI / 2.0
	handle("Drink", Vector3(0.44, 0.34, 0.42), Vector3(0, 0.93, 0.02), _drink)


func _drink(player: Player) -> void:
	_turn += 1
	var mine := _turn
	drinks += 1
	var held := Hands.of(player).item
	if held != null and held.data.has("water"):
		held.data["water"] = 1.0
		held.data["filled"] = true
		Hands.of(player).describe()
		Captions.say(self, "Filled to the top.")
	else:
		Captions.say(self, "Cold. It tastes slightly of pennies." if drinks % 3 == 1 else ("Still cold." if drinks % 3 == 2 else "You were thirsty. That will go in the report."))
	_button.position.z = 0.198
	_arc.show()
	_hiss.play()
	await get_tree().create_timer(2.8, false).timeout
	if mine != _turn:
		return
	_arc.hide()
	_hiss.stop()
	_button.position.z = 0.205
	sound("ice_drop", SPOUT, -20.0, 0.6)
