class_name LullAlleyPuddle
extends Prop
## A puddle that gives back the lamps and the sign over it, and takes rings from the rain.

const GROUP := &"jazz_alley_wet"

@export var across := 1.4
## Depth as a share of its width.
@export var deep := 0.72
## Rings from the rain at the end of the lane reach this one.
@export var rained_on := false

var _water: ShaderMaterial


func _ready() -> void:
	_water = water(self)
	_water.set_shader_parameter(&"seed", fposmod(position.x * 3.7 + position.z * 1.9, 40.0))
	var plane := PlaneMesh.new()
	plane.size = Vector2(across, across * deep)
	plane.material = _water
	var node := part(plane, Vector3(0, 0.004, 0))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 24.0


## A wet surface for a prop, which joins the group that hears about lamps and rain.
static func water(prop: Prop) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load("res://game/props/jazz_club/alley/puddle.gdshader")
	made.set_shader_parameter(&"sign_picture", load("res://art/textures/jazz_alley/on_wet.png"))
	made.set_meta(&"rained_on", prop.get(&"rained_on") == true)
	prop.set_meta(&"water", made)
	prop.add_to_group(GROUP)
	return made


## Tells everything wet about a lamp: "power", "stars" or "rain".
static func tell(from: Node, what: StringName, value: Variant) -> void:
	for prop: Node in from.get_tree().get_nodes_in_group(GROUP):
		var wet := prop.get_meta(&"water") as ShaderMaterial
		if what != &"rain" or bool(wet.get_meta(&"rained_on")):
			wet.set_shader_parameter(what, value)
