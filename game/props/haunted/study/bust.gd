class_name HauntedStudyBust
extends HauntedProp
## A bust that turns on its stand and clicks when it looks at what suits it.
## When all four are suited, the bookcase opens.

const GROUP := &"haunted_study_busts"
const STEPS := 8
const TOP := 1.09
const MODEL := "res://art/models/marble_bust_01/marble_bust_01.gltf"

@export var who := "Seneca"
@export var motto := ""
## What it likes to look at, on the plan.
@export var target: Array = [0.0, 0.0]
@export var start := 0
## Paint for the head, or empty for the model's own marble.
@export var stone := ""
@export var helmet := false

var step := 0

var _head: Node3D
var _tween: Tween


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	_head = pivot(Vector3(0, TOP, 0))
	var model := (load(MODEL) as PackedScene).instantiate() as Node3D
	_head.add_child(model)
	for mesh: Node in model.find_children("*", "MeshInstance3D", true, false):
		if not stone.is_empty():
			(mesh as MeshInstance3D).material_override = Blocks.material(stone)
	if helmet:
		_add_helmet()
	Blocks.light_from_probes(_head)
	lathe([Vector2(0.13, 0), Vector2(0.135, 0.008), Vector2(0.12, 0.014), Vector2(0.09, 0.03), Vector2(0.0, 0.03)], Vector3(0, -0.03, 0), "haunted_brass", _head)
	rounded(Vector3(0.3, 0.13, 0.008), 0.003, Vector3(0, 0.86, 0.168), "haunted_brass")
	words(who.to_upper(), 0.034, Vector3(0, 0.892, 0.174), Color("1c1208"), "serif_bold")
	var small := words(motto, 0.0165, Vector3(0, 0.842, 0.174), Color("1c1208"), "serif")
	small.width = 0.27 / small.pixel_size
	small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	small.line_spacing = -14
	handle("Turn " + who, Vector3(0.34, 0.62, 0.34), Vector3(0, TOP + 0.26, 0), func(_player: Player) -> void: turn())
	step = start
	_head.rotation.y = step * TAU / STEPS


func _add_helmet() -> void:
	var bronze := "#5c4a2c r0.35 m0.85"
	lathe([Vector2(0.104, 0.0), Vector2(0.106, 0.02), Vector2(0.104, 0.07), Vector2(0.085, 0.12), Vector2(0.05, 0.15), Vector2(0, 0.16)], Vector3(0.005, 0.37, 0.0), bronze, _head).scale = Vector3(0.95, 1, 1.12)
	var crest := part(HauntedShapes.prism(PackedVector2Array([Vector2(-0.16, 0.02), Vector2(-0.12, 0.14), Vector2(-0.02, 0.2), Vector2(0.09, 0.17), Vector2(0.13, 0.08),
			Vector2(0.1, 0.09), Vector2(0.04, 0.125), Vector2(-0.03, 0.13), Vector2(-0.09, 0.09), Vector2(-0.12, 0.0)]), 0.028, Blocks.material("#6a1f2c r0.8")), Vector3(0.005, 0.4, -0.005), _head)
	crest.rotation.y = -PI / 2.0


func capture() -> Variant:
	return step


func restore(state: Variant) -> void:
	step = int(state)
	_head.rotation.y = step * TAU / STEPS


## The step at which it faces its target best.
func wanted() -> int:
	var way := basis.inverse() * Vector3(float(target[0]) - position.x, 0, float(target[1]) - position.z)
	return posmod(roundi(atan2(way.x, way.z) / (TAU / STEPS)), STEPS)


func is_suited() -> bool:
	return step == wanted()


func turn() -> void:
	step = posmod(step + 1, STEPS)
	sound("haunted_study_turn", Vector3(0, TOP, 0), -8.0, randf_range(0.92, 1.05))
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	var to := _head.rotation.y + wrapf(step * TAU / STEPS - _head.rotation.y, 0.0, TAU)
	_tween.tween_property(_head, ^"rotation:y", to, 0.6).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(_settled)


func _settled() -> void:
	_head.rotation.y = step * TAU / STEPS
	if not is_suited():
		return
	sound("haunted_study_suited", Vector3(0, TOP, 0), -4.0)
	var suited := 0
	for other: Node in get_tree().get_nodes_in_group(GROUP):
		suited += 1 if (other as HauntedStudyBust).is_suited() else 0
	if suited < 4:
		Captions.say(self, "%s is suited. %s" % [who, ["", "Three to go.", "Two to go.", "One to go."][suited]])
		return
	fact("haunted_study_busts")
	for door: Node in get_tree().get_nodes_in_group(HauntedStudyBookcase.GROUP):
		if not (door as HauntedStudyBookcase).is_open:
			(door as HauntedStudyBookcase).open()
