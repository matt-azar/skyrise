class_name P82Angel
extends Prop
## "Here is the passage up." The angel of peace beside the stair, who shows the way without being asked.
## Once the way is open its light comes, and with it "a motion as of wings, and fanning in the face".

const SIZE := 1.28
const FAN := 4.2 ## How near the player feels the wings.

var _light: OmniLight3D
var _stone: ShaderMaterial
var _fanned := false


func _ready() -> void:
	_stone = P82People.marble()
	_stone.set_shader_parameter(&"color", Color("#e6d8bd"))
	var angel := FinaleFigures.one("p82_angel", _stone)
	angel.scale = Vector3.ONE * SIZE
	angel.position.y = 0.42
	add_child(angel)
	var outline: Array[Vector2] = [Vector2(0.0, -0.3), Vector2(0.74, -0.3), Vector2(0.74, 0.06), Vector2(0.66, 0.12), Vector2(0.62, 0.30), Vector2(0.70, 0.37), Vector2(0.70, 0.42), Vector2(0.0, 0.42)]
	var foot := part(Shapes.lathe(PackedVector2Array(outline), null, 48), Vector3.ZERO)
	foot.material_override = _stone
	var solid := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.7
	shape.height = 2.8
	solid.shape = shape
	solid.position.y = 1.4
	add_child(solid)
	_light = lamp(Vector3(0.5, 3.0, 1.0), Color(1.0, 0.9, 0.7), 0.0, 7.0)
	P82Smoke.of(self).cover(self)
	Finale.of(self).news.connect(func(what: StringName) -> void:
		if what == &"act_done":
			_shine(true))
	if Finale.act_is_done(82):
		_shine(false)


func _shine(slowly: bool) -> void:
	var glow := func(amount: float) -> void:
		_light.light_energy = 1.6 * amount
		_stone.set_shader_parameter(&"glow", Color(0.50, 0.37, 0.19) * amount)
	if slowly:
		create_tween().tween_method(glow, 0.0, 1.0, 5.0)
	else:
		glow.call(1.0)


func _physics_process(_delta: float) -> void:
	if _fanned or not Finale.act_is_done(82):
		return
	var who := get_tree().get_first_node_in_group(&"player") as Player
	if who == null or to_local(who.global_position).length() > FAN:
		return
	_fanned = true
	sound("haunted_attic_wings", Vector3(0, 2.4, 0.4), -8.0, 0.6)
	var tween := create_tween()
	tween.tween_property(_light, "light_energy", 4.0, 0.35)
	tween.tween_property(_light, "light_energy", 1.6, 1.6)
