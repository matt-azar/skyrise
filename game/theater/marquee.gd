class_name Marquee
extends Prop
## The letter board over the box office. The player can spell whatever they like.
##
## The board hangs above; the station is the tray of letters under it.

const ACROSS := 3.3
const TALL := 1.05
const MIDDLE := 2.62
const BULB := 0.13

var _bulbs: Array[StandardMaterial3D] = []
var _time := 0.0


func _ready() -> void:
	var tray := MarqueeLetters.new()
	tray.name = "Letters"
	tray.position = Vector3(0, 1.12, 0.16)
	add_child(tray)
	_make_bulbs()
	_lay_out_letters()
	lamp(Vector3(0, MIDDLE - 0.25, 1.1), Color(1.0, 0.86, 0.62), 0.55, 4.2)
	Blocks.light_from_probes(self)


## Three strings of bulbs take turns, so the light runs around the frame.
func _make_bulbs() -> void:
	var places: Array[Vector3] = []
	var half := Vector2(ACROSS / 2.0 + 0.11, TALL / 2.0 + 0.11)
	var wide := roundi(half.x * 2.0 / BULB)
	var high := roundi(half.y * 2.0 / BULB)
	for i: int in wide:
		places.append(Vector3(-half.x + i * half.x * 2.0 / wide, MIDDLE + half.y, 0.2))
	for i: int in high:
		places.append(Vector3(half.x, MIDDLE + half.y - i * half.y * 2.0 / high, 0.2))
	for i: int in wide:
		places.append(Vector3(half.x - i * half.x * 2.0 / wide, MIDDLE - half.y, 0.2))
	for i: int in high:
		places.append(Vector3(-half.x, MIDDLE - half.y + i * half.y * 2.0 / high, 0.2))
	for string: int in 3:
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color(1.0, 0.85, 0.6)
		glow.emission_enabled = true
		glow.emission = Color(1.0, 0.66, 0.3)
		_bulbs.append(glow)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = Shapes.sphere(Vector3.ONE * 0.042, glow, 10)
		many.instance_count = ceili((places.size() - string) / 3.0)
		for i: int in many.instance_count:
			many.set_instance_transform(i, Transform3D(Basis.IDENTITY, places[string + i * 3]))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


## Spare letters in the tray, lying as somebody left them.
func _lay_out_letters() -> void:
	const SPARE := "SEATHNKUFORYW9"
	for i: int in SPARE.length():
		var card := pivot(Vector3(-0.43 + (i % 7) * 0.143, 1.0655 + (i / 7) * 0.003, 0.1 + (i / 7) * 0.125))
		card.rotation = Vector3(-PI / 2.0, 0, sin(i * 12.9) * 0.22)
		box(Vector3(0.085, 0.115, 0.002), Vector3.ZERO, "#e9dcba r0.3", card)
		words(SPARE[i], 0.115, Vector3(0, 0, 0.0016), Color(0.05, 0.04, 0.04) if i % 5 != 2 else Color(0.6, 0.07, 0.05), "sign", card)


func _process(delta: float) -> void:
	_time += delta
	for i: int in 3:
		var lit := fmod(_time * 1.5 - i / 3.0 + 1.0, 1.0)
		_bulbs[i].emission_energy_multiplier = 0.35 + 2.4 * smoothstep(0.0, 0.12, lit) * (1.0 - smoothstep(0.34, 0.6, lit))
