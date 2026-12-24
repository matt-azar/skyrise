class_name HauntedStudyMap
extends Prop
## The map of the block in 1927, with a glass for its small print. Built like
## the penthouse's photograph. tools/assets/haunted_study.py draws the map.

const PRINT := Vector2(1.0, 0.7)
const LENS := 0.075
const ZOOM := 4.0
## Where each find is on the map, from 0 to 1, in the order of the words.
const FINDS: Array[Vector2] = [Vector2(0.5, 0.505), Vector2(0.155, 0.195), Vector2(0.79, 0.65), Vector2(0.345, 0.8)]
const SHADER := "shader_type spatial;
render_mode unshaded;
uniform sampler2D print : source_color, filter_linear_mipmap;
uniform vec2 at;
uniform vec2 lens;
uniform float zoom;
void fragment() {
	vec2 way = UV * 2.0 - 1.0;
	float r = length(way);
	if (r > 1.0) discard;
	vec3 seen = textureLod(print, at + way * lens / zoom * (1.0 + 0.2 * r * r), 0.0).rgb;
	ALBEDO = mix(seen * vec3(0.8, 0.72, 0.56), vec3(0.03), smoothstep(0.9, 1.0, r));
}"

var _station: PropStation
var _glass: Node3D
var _look: ShaderMaterial
var _at := Vector2(0.7, 0.55)
var _on := -1
var _resting := 0.0


func _ready() -> void:
	remember()
	var plane := PlaneMesh.new()
	plane.size = PRINT
	plane.material = HauntedStudy.paint("block_map.jpg", 0.8, 0.06)
	part(plane, Vector3(0, 0.003, 0))
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]: # Lead weights, shaped like small coffins.
		var at := Vector3(corner.x * (PRINT.x / 2.0 - 0.05), 0.003, corner.y * (PRINT.y / 2.0 - 0.05))
		var weight := part(HauntedShapes.prism(PackedVector2Array([Vector2(-0.014, -0.036), Vector2(0.014, -0.036), Vector2(0.021, 0.014), Vector2(0.012, 0.036), Vector2(-0.012, 0.036), Vector2(-0.021, 0.014)]), 0.018,
				Blocks.material("#3a3c40 r0.45 m0.7")), at + Vector3(0, 0.009, 0))
		weight.rotation = Vector3(-PI / 2.0, corner.x * corner.y * 0.4, 0)
	_glass = pivot(Vector3.ZERO)
	var model := (load("res://art/models/magnifying_glass_01/magnifying_glass_01.gltf") as PackedScene).instantiate() as Node3D
	model.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3.ONE * LENS / 0.061), Vector3(0, 0.026, 0.205 * LENS / 0.061))
	_glass.add_child(model)
	Blocks.light_from_probes(model)
	for mesh: Node in model.find_children("*", "MeshInstance3D", true, false): # Its own glass would only cloud ours.
		(mesh as MeshInstance3D).set_surface_override_material(1, Blocks.material("#ffffff a0"))
	_look = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = SHADER
	_look.shader = shader
	_look.set_shader_parameter(&"print", (plane.material as StandardMaterial3D).albedo_texture)
	_look.set_shader_parameter(&"lens", Vector2(LENS, LENS) / PRINT)
	_look.set_shader_parameter(&"zoom", ZOOM)
	var lens := PlaneMesh.new()
	lens.size = Vector2.ONE * LENS * 2.0
	lens.material = _look
	part(lens, Vector3(0, 0.03, 0), _glass)
	_station = station("Read the map with the glass", "[W] [A] [S] [D]  Move the glass      [Esc]  Leave it", Vector3(PRINT.x, 0.1, PRINT.y), Vector3(0, 0.05, 0), Vector3(0, 0.62, 0.24), Vector3(0, 0.0, 0.01))
	_station.field_of_view = 62.0
	_station.began.connect(func() -> void: set_process(true))
	_station.finished.connect(func() -> void: set_process(false))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			move((event as InputEventMouseMotion).screen_relative * 0.0008))
	move(Vector2.ZERO)
	set_process(false)


func capture() -> Variant:
	return [_at.x, _at.y]


func restore(state: Variant) -> void:
	_at = Vector2(state[0], state[1])
	move(Vector2.ZERO)


func move(by: Vector2) -> void:
	_at = (_at + by).clamp(Vector2(0.04, 0.05), Vector2(0.96, 0.95))
	_glass.position = Vector3((_at.x - 0.5) * PRINT.x, 0, (_at.y - 0.5) * PRINT.y)
	_look.set_shader_parameter(&"at", _at)


func _process(delta: float) -> void:
	move(_station.stick() * delta * Vector2(0.22, 0.3))
	for i: int in FINDS.size():
		if _at.distance_to(FINDS[i]) < 0.045:
			_resting += delta
			if _resting > 0.4 and _on != i:
				_on = i
				Captions.say(self, HauntedStudy.line("map", i), 4.5)
			return
	_resting = 0.0
	_on = -1
