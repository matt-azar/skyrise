class_name RestFoyerPerfume
extends Prop
## Six flasks with silk bulbs. Each spray has something to say, and the scent stays on
## until another is tried.

const SCENTS: Array[Dictionary] = [
	{"name": "Violets at Nine", "glass": "#7a4a9a r0.05 a0.7", "bulb": "#4b2440 r0.7", "line": "Violets. Somebody has just left the room, and was happy."},
	{"name": "The Last Train", "glass": "#3a4a5a r0.05 a0.75", "bulb": "#2a2622 r0.7", "line": "Coal smoke, wet wool and an orange. You had nearly stayed."},
	{"name": "Aunt", "glass": "#d8b0b0 r0.05 a0.7", "bulb": "#a84a5a r0.7", "line": "Powder and peppermint. You stand up straighter."},
	{"name": "Peacock", "glass": "#1b7a7e r0.05 a0.75", "bulb": "#c79a4a r0.6", "line": "It enters before you do, and turns round to look at itself."},
	{"name": "Butter", "glass": "#e0b84a r0.05 a0.7", "bulb": "#8a5a24 r0.7", "line": "It is only butter. Several people would follow you anywhere."},
	{"name": "Personne", "glass": "#e4efe8 r0.03 a0.35", "bulb": "#e4d8bb r0.7", "line": "You smell nothing at all. It is very well made."},
]

## The scent the player wears, or -1.
var worn := -1

var _bulbs: Array[Node3D] = []


func _ready() -> void:
	remember()
	for i: int in SCENTS.size():
		var at := Vector3(-0.42 + i * 0.168, 0.784, 0.1 - 0.035 * (i % 2))
		_flask(i, at)
		handle("Spray \"%s\"" % SCENTS[i].name, Vector3(0.14, 0.22, 0.13), at + Vector3(0.01, 0.09, 0), func(_player: Player) -> void: spray(i))
	Blocks.light_from_probes(self)


func _flask(i: int, at: Vector3) -> void:
	var gilt := "#b99a55 r0.28 m0.9"
	var shapes: Array[Array] = [
		[Vector2(0, 0), Vector2(0.03, 0), Vector2(0.042, 0.03), Vector2(0.03, 0.07), Vector2(0.011, 0.09), Vector2(0.011, 0.1)],
		[Vector2(0, 0), Vector2(0.028, 0), Vector2(0.028, 0.08), Vector2(0.02, 0.092), Vector2(0.011, 0.094), Vector2(0.011, 0.105)],
		[Vector2(0, 0), Vector2(0.02, 0), Vector2(0.044, 0.024), Vector2(0.044, 0.04), Vector2(0.016, 0.062), Vector2(0.011, 0.08)],
		[Vector2(0, 0), Vector2(0.034, 0), Vector2(0.022, 0.03), Vector2(0.036, 0.075), Vector2(0.013, 0.12), Vector2(0.011, 0.13)],
		[Vector2(0, 0), Vector2(0.036, 0), Vector2(0.038, 0.03), Vector2(0.032, 0.05), Vector2(0.011, 0.062), Vector2(0.011, 0.075)],
		[Vector2(0, 0), Vector2(0.022, 0), Vector2(0.032, 0.05), Vector2(0.022, 0.11), Vector2(0.011, 0.125), Vector2(0.011, 0.135)],
	]
	var root := pivot(at)
	root.rotation.y = -0.25 + 0.1 * i
	var outline: Array[Vector2] = []
	outline.assign(shapes[i])
	lathe(outline, Vector3.ZERO, SCENTS[i].glass, root)
	var top := outline[-1].y
	cylinder(0.014, 0.012, Vector3(0, top + 0.004, 0), gilt, root)
	tube([Vector3(0, top + 0.01, 0), Vector3(0, top + 0.024, 0), Vector3(0, top + 0.026, 0.022)], 0.004, gilt, root)
	tube([Vector3(0, top + 0.016, 0), Vector3(0.03, top + 0.018, 0), Vector3(0.045, top - 0.005, 0.01), Vector3(0.05, top - 0.03, 0.014)], 0.003, SCENTS[i].bulb, root)
	var bulb := pivot(Vector3(0.05, top - 0.042, 0.014), root)
	part(Shapes.sphere(Vector3(0.032, 0.036, 0.032), Blocks.material(SCENTS[i].bulb), 14), Vector3.ZERO, bulb)
	for k: int in 5:
		cylinder(0.0014, 0.028, Vector3(cos(k * 1.26) * 0.005, -0.03, sin(k * 1.26) * 0.005), SCENTS[i].bulb, bulb)
	_bulbs.append(bulb)
	var label := words(SCENTS[i].name, 0.0088, Vector3(0, 0.032, [0.0425, 0.0285, 0.0445, 0.026, 0.0385, 0.0295][i]), Color("f4e8c8") if i < 4 else Color("4a3a20"), "script", root)
	label.visibility_range_end = 3.0


func capture() -> Variant:
	return worn


func restore(state: Variant) -> void:
	worn = int(state)


func spray(i: int) -> void:
	var squeeze := create_tween()
	squeeze.tween_property(_bulbs[i], "scale", Vector3(1.12, 0.55, 1.12), 0.08)
	squeeze.tween_property(_bulbs[i], "scale", Vector3.ONE, 0.3)
	var from := _bulbs[i].global_position + Vector3.UP * 0.07
	sound("penthouse_bedroom_spritz", to_local(from), -8.0, randf_range(0.95, 1.1))
	for k: int in 9: # A little cloud, toward whoever is squeezing.
		var puff := part(Shapes.sphere(Vector3.ONE * 0.03, Blocks.material("#f4f0ff r1 a0.12"), 8), to_local(from))
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var drift := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		drift.tween_property(puff, "position", puff.position + Vector3(randf_range(-0.09, 0.09), randf_range(0.0, 0.13), randf_range(0.12, 0.34)), 1.1)
		drift.tween_property(puff, "scale", Vector3.ONE * randf_range(2.0, 3.6), 0.8)
		drift.tween_property(puff, "transparency", 1.0, 1.1)
		drift.chain().tween_callback(puff.queue_free)
	var again := worn == i
	var over := worn >= 0 and not again
	worn = i
	var line := String(SCENTS[i].line)
	if again:
		line = "More of the same. That was enough before."
	elif over and i != 5:
		line += " It is arguing with the last one."
	Captions.say(self, line, 4.5)
