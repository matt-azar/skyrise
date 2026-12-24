class_name HauntedMoths
extends HauntedAtticProp
## A case of forty pinned moths. They come off their pins for a light, and
## follow the lantern about the attic. Green light sends them back.

const COLUMNS := 8
const ROWS := 5
const FLYING := 16
const LOOSE_REACH := 8.5
const SHADER := "res://game/props/haunted/attic/flutter.gdshader"

## How many are off their pins, from 0 to 1.
var loose := 0.0

var _pinned: MultiMesh
var _flying: MultiMesh
var _places: Array[Vector3] = []
var _at: Array[Vector3] = []
var _sound_wait := 2.0
var _clock := 0.0
var _said := false


func _ready() -> void:
	_pinned = _swarm(COLUMNS * ROWS, 0.074)
	_flying = _swarm(FLYING, 0.085)
	(get_child(get_child_count() - 1) as MultiMeshInstance3D).top_level = true
	for i: int in COLUMNS * ROWS:
		# The case leans: the prop's data gives it the same slope.
		var spot := Vector3(-0.49 + (i % COLUMNS) * 0.14, 0.965, 0.0) + Basis(Vector3.RIGHT, 0.42) * Vector3(0, 0.02, -0.25 + (i / COLUMNS) * 0.125)
		_places.append(spot)
		_pinned.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, 0.42), spot))
		_pinned.set_instance_custom_data(i, Color(0, 0, 0))
		cylinder(0.0012, 0.03, spot + Vector3(0, 0.008, 0), "haunted_silver").rotation.x = 0.42
	for i: int in FLYING:
		_at.append(to_global(_places[i * 2]))
		_flying.set_instance_custom_data(i, Color(i / float(FLYING), 1.0, 0))
	_flying.visible_instance_count = 0
	remark("Count the moths", Vector3(1.24, 0.4, 0.72), Vector3(0, 1.02, 0), ["Forty pins. Forty moths. The light bothers them.", "Forty pins. You make it rather fewer moths."], "haunted_attic_flutter")


func _swarm(count: int, wide: float) -> MultiMesh:
	var material := ShaderMaterial.new()
	material.shader = load(SHADER) as Shader
	material.set_shader_parameter(&"picture", load(ART + "moth.png"))
	var plane := PlaneMesh.new()
	plane.size = Vector2(wide, wide)
	plane.subdivide_width = 3
	plane.material = material
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = plane
	many.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.custom_aabb = AABB(Vector3(-30, -10, -30), Vector3(60, 20, 60))
	add_child(node)
	return many


## The nearest lit lantern on this storey, or null. Shuttered to green, it does not count.
func _light() -> HauntedLantern:
	for node: Node in get_tree().get_nodes_in_group(HauntedLantern.ID):
		var lantern := node as HauntedLantern
		if lantern.is_inside_tree() and not lantern.is_spirit and absf(lantern.global_position.y - global_position.y) < 2.6 and lantern.global_position.distance_to(global_position) < LOOSE_REACH:
			return lantern
	return null


func _process(delta: float) -> void:
	if not is_near(18.0):
		return
	_clock += delta
	var lantern := _light()
	loose = move_toward(loose, 1.0 if lantern != null else 0.0, delta * (0.22 if lantern != null else 0.35))
	var out := roundi(loose * FLYING)
	if out == 0 and _flying.visible_instance_count == 0:
		return
	if out > 0 and not _said and house() != null and house().distance(global_position) < 5.0:
		_said = true
		Captions.say(self, "The moths are coming off their pins.")
	_flying.visible_instance_count = out
	for i: int in FLYING:
		var pin := i * 2
		_pinned.set_instance_transform(pin, Transform3D(Basis(Vector3.RIGHT, 0.42), _places[pin] if i >= out else Vector3(0, -50, 0)))
		if i >= out:
			_at[i] = to_global(_places[pin])
			continue
		var own := _clock * (1.6 + 0.09 * i) + i * 2.4
		var goal := to_global(_places[pin])
		if lantern != null:
			goal = lantern.global_position + Vector3(cos(own) * (0.28 + 0.03 * (i % 6)), 0.25 + sin(own * 1.7) * 0.22, sin(own) * (0.28 + 0.03 * (i % 5)))
		var before := _at[i]
		_at[i] = before.lerp(goal, 1.0 - exp(-delta * (1.6 + 0.12 * (i % 7))))
		var way := _at[i] - before
		var facing := atan2(-way.x, -way.z) if way.length() > 0.0005 else own
		_flying.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(0.5, facing, 0)), _at[i]))
	_sound_wait -= delta
	if _sound_wait < 0.0 and out > 0:
		_sound_wait = randf_range(1.2, 3.2)
		sound("haunted_attic_flutter", to_local(_at[randi() % out]), -22.0, randf_range(0.9, 1.3))
