class_name B10Circle
extends Prop
## Four poets stand and talk on the lawn, in a ring with a place left open. For whoever stands
## there the light grows, until they step out again. Others of their company are about.

const PLACES: Array[Array] = [["b10_homer", 90.0], ["b10_poet_a", 30.0], ["b10_poet_b", 150.0], ["b10_poet_a", 205.0]] # Degrees round the ring.
const OPEN_AT := 270.0
const RING := 1.75

var _light: OmniLight3D
var _stones: Array[ShaderMaterial] = []
var _amount := 0.0
var _tone: AudioStreamPlayer3D


func _ready() -> void:
	for place: Array in PLACES:
		var stone := FinaleFigures.stone(Color("#8f958a"), 0.62, 0.0, 0.3)
		stone.set_shader_parameter(&"rim", 0.1)
		_stones.append(stone)
		var figure := FinaleFigures.one(place[0], stone)
		figure.position = spot(place[1])
		figure.rotation.y = atan2(-figure.position.x, -figure.position.z)
		if place[1] == 205.0: # The same man may not stand here twice.
			figure.mesh = FinaleFigures.mesh("b10_alone")
			figure.scale = Vector3.ONE * 0.96
		add_child(figure)
		_block(figure.position)
		if place[0] == "b10_homer":
			_arm(figure, stone)
	_light = lamp(Vector3(0, 3.4, 0), Color("#dcffe0"), 0.0, 6.0)
	_light.distance_fade_begin = 40.0
	_tone = loop("loop_b10_company", Vector3(0, 1.6, 0), -60.0, 12.0)


func spot(degrees: float) -> Vector3:
	var a := deg_to_rad(degrees)
	return Vector3(cos(a), 0, sin(a)) * RING


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return
	var here := to_local(player.global_position)
	if here.length() > 14.0 and _amount <= 0.0:
		return
	var joined := absf(here.y) < 1.0 and here.distance_to(spot(OPEN_AT)) < 0.75
	_amount = move_toward(_amount, 1.0 if joined else 0.0, delta * (0.3 if joined else 0.45))
	_light.light_energy = 2.2 * _amount
	for stone: ShaderMaterial in _stones:
		stone.set_shader_parameter(&"glow", Color("#d6ecce") * 0.22 * _amount)
	if _amount > 0.0 and not _tone.playing:
		_tone.play()
	elif _amount <= 0.0 and _tone.playing:
		_tone.stop()
	_tone.volume_db = lerpf(-40.0, -6.0, sqrt(_amount))


## How far the light has grown for whoever stands in the open place.
func joined() -> float:
	return _amount


## "Him who with falchion in his hand."
func _arm(figure: Node3D, stone: Material) -> void:
	var sword := pivot(Vector3(-0.23, 0.86, 0.42), figure)
	sword.rotation = Vector3(0.5, 0.2, 0.12)
	for piece: Array in [[Vector3(0.05, 0.92, 0.014), Vector3(0, -0.5, 0)], [Vector3(0.24, 0.035, 0.035), Vector3(0, -0.03, 0)], [Vector3(0.03, 0.17, 0.03), Vector3(0, 0.06, 0)], [Vector3(0.055, 0.055, 0.045), Vector3(0, 0.16, 0)]]:
		part(Blocks.rounded_mesh(piece[0], 0.007, "stone"), piece[1], sword).material_override = stone


func _block(at: Vector3) -> void:
	var solid := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.36
	shape.height = 1.8
	solid.shape = shape
	solid.position = at + Vector3.UP * 0.9
	add_child(solid)
