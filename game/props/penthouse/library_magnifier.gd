extends Prop
## A big photograph of the city with a glass to look at it through. Four of its
## windows have something in them.

const City := preload("res://game/props/penthouse/library_city.gd")
const PRINT := Vector2(0.62, 0.4)
const LENS := 0.061
const ZOOM := 5.0
## Where each find is on the print, from 0 to 1, and what to say of it.
const FINDS: Array[Array] = [
	[Vector2(0.225, 0.62), "A table, set for two."], [Vector2(0.52, 0.41), "A telescope, pointed this way."],
	[Vector2(0.785, 0.7), "A clock. Nine-forty."], [Vector2(0.905, 0.33), "A sign in a window. COUNT ME."],
]
const SHADER := "shader_type spatial;
render_mode unshaded;
uniform sampler2D print : source_color, filter_linear_mipmap;
uniform sampler2D finds : source_color, filter_linear;
uniform vec2 at;
uniform vec2 lens;
uniform float zoom;
uniform vec4 spots[4];
void fragment() {
	vec2 way = UV * 2.0 - 1.0;
	float r = length(way);
	if (r > 1.0) discard;
	vec2 here = at + way * lens / zoom * (1.0 + 0.25 * r * r);
	vec3 seen = texture(print, here).rgb;
	for (int i = 0; i < 4; i++) {
		vec2 inside = (here - spots[i].xy) / spots[i].zw + 0.5;
		if (inside.x > 0.0 && inside.x < 1.0 && inside.y > 0.0 && inside.y < 1.0)
			seen = texture(finds, vec2((inside.x + float(i)) / 4.0, inside.y)).rgb;
	}
	ALBEDO = mix(seen * vec3(1.0, 0.86, 0.62), vec3(0.03), smoothstep(0.9, 1.0, r));
}"

var _station: PropStation
var _glass: Node3D
var _look: ShaderMaterial
var _at := Vector2(0.4, 0.5)
var _found: Dictionary[int, bool] = {}
var _resting := 0.0


func _ready() -> void:
	remember()
	var print_texture := ImageTexture.create_from_image(_print())
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = print_texture
	paper.roughness = 0.3
	paper.emission_enabled = true
	paper.emission_texture = print_texture
	paper.emission_energy_multiplier = 0.25
	var plane := PlaneMesh.new()
	plane.size = PRINT
	plane.material = paper
	part(plane, Vector3(0, 0.0125, 0))
	_glass = pivot(Vector3.ZERO)
	var model := (load("res://art/models/magnifying_glass_01/magnifying_glass_01.gltf") as PackedScene).instantiate() as Node3D
	# The model stands on its handle. Lay it flat with the lens at the middle.
	model.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.026, 0.205))
	_glass.add_child(model)
	Blocks.light_from_probes(model)
	for mesh: Node in model.find_children("*", "MeshInstance3D", true, false): # Its own glass would only cloud ours.
		(mesh as MeshInstance3D).set_surface_override_material(1, Blocks.material("#ffffff a0"))
	_look = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = SHADER
	_look.shader = shader
	_look.set_shader_parameter(&"print", print_texture)
	_look.set_shader_parameter(&"finds", _draw_finds())
	_look.set_shader_parameter(&"lens", Vector2(LENS, LENS) / PRINT)
	_look.set_shader_parameter(&"zoom", ZOOM)
	var spots := PackedVector4Array()
	for find: Array in FINDS:
		spots.append(Vector4((find[0] as Vector2).x, (find[0] as Vector2).y, 0.0105, 0.0215))
	_look.set_shader_parameter(&"spots", spots)
	var lens := PlaneMesh.new()
	lens.size = Vector2.ONE * LENS * 2.0
	lens.material = _look
	part(lens, Vector3(0, 0.03, 0), _glass)
	_station = station("Look through the glass", "[W] [A] [S] [D]  Move the glass      [Esc]  Leave it", Vector3(0.66, 0.08, 0.44), Vector3(0, 0.04, 0), Vector3(0, 0.42, 0.13), Vector3(0, 0.02, 0.01))
	_station.field_of_view = 52.0
	_station.began.connect(func() -> void: set_process(true))
	_station.finished.connect(func() -> void: set_process(false))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			move((event as InputEventMouseMotion).screen_relative * 0.0009))
	move(Vector2.ZERO)
	set_process(false)


func capture() -> Variant:
	return [_at.x, _at.y]


func restore(state: Variant) -> void:
	_at = Vector2(state[0], state[1])
	move(Vector2.ZERO)


func move(by: Vector2) -> void:
	_at = (_at + by).clamp(Vector2(0.03, 0.05), Vector2(0.97, 0.95))
	_glass.position = Vector3((_at.x - 0.5) * PRINT.x, 0, (_at.y - 0.5) * PRINT.y)
	_look.set_shader_parameter(&"at", _at)


func _process(delta: float) -> void:
	move(_station.stick() * delta * Vector2(0.2, 0.3))
	for i: int in FINDS.size():
		if _at.distance_to(FINDS[i][0]) < 0.02:
			_resting += delta
			if _resting > 0.5 and not _found.has(i):
				_found[i] = true
				Captions.say(self, FINDS[i][1], 4.0)
			return
	_resting = 0.0


func _print() -> Image:
	var image := City.picture(Vector2i(1240, 800), 58, 0.3, 0.55)
	for find: Array in FINDS: # Slightly larger, brighter windows.
		var spot := (find[0] as Vector2) * Vector2(image.get_size())
		image.fill_rect(Rect2i(Vector2i(spot) - Vector2i(6, 8), Vector2i(12, 16)), Color("fff0c4"))
	image.generate_mipmaps()
	return image


## Four small pictures side by side, sharp enough for the glass.
func _draw_finds() -> ImageTexture:
	var ink := Color("2a2018")
	var strip := Image.create_empty(512, 128, false, Image.FORMAT_RGB8)
	strip.fill(Color("ecc987"))
	for i: int in 4:
		strip.fill_rect(Rect2i(i * 128, 0, 4, 128), ink)
		strip.fill_rect(Rect2i(i * 128 + 124, 0, 4, 128), ink)
		strip.fill_rect(Rect2i(i * 128, 0, 128, 5), ink)
		strip.fill_rect(Rect2i(i * 128, 123, 128, 5), ink)
	for block: Rect2i in [Rect2i(36, 74, 56, 4), Rect2i(62, 78, 4, 30), Rect2i(18, 56, 4, 52), Rect2i(18, 80, 16, 4), Rect2i(30, 84, 4, 24),
			Rect2i(106, 56, 4, 52), Rect2i(94, 80, 16, 4), Rect2i(94, 84, 4, 24), Rect2i(63, 56, 2, 18), Rect2i(44, 70, 10, 4), Rect2i(74, 70, 10, 4)]:
		strip.fill_rect(block, ink)
	strip.fill_rect(Rect2i(61, 50, 6, 6), Color.WHITE)
	for i: int in 60: # The telescope's tube and legs.
		strip.fill_rect(Rect2i(128 + 30 + i, 46 + i / 3, 4, 13), ink)
		if i < 46:
			strip.fill_rect(Rect2i(128 + 66 - i / 3, 64 + i, 4, 1), ink)
			strip.fill_rect(Rect2i(128 + 66 + i / 3, 64 + i, 4, 1), ink)
	strip.fill_rect(Rect2i(128 + 26, 45, 6, 16), Color("88a4ac"))
	for turn: int in 120:
		var way := Vector2.from_angle(turn * TAU / 120.0)
		for thick: int in 4:
			strip.set_pixelv(Vector2i(Vector2(320, 62) + way * (42 - thick * 0.6)), ink)
	for step: int in 34:
		if step < 22: # Nine-forty: the short hand toward ten, the long one at eight.
			strip.fill_rect(Rect2i(Vector2i(Vector2(320, 62) + Vector2.from_angle(deg_to_rad(200)) * step), Vector2i(4, 4)), ink)
		strip.fill_rect(Rect2i(Vector2i(Vector2(320, 62) + Vector2.from_angle(deg_to_rad(150)) * step), Vector2i(3, 3)), ink)
	strip.fill_rect(Rect2i(400, 34, 96, 60), Color("f8f2e0"))
	var letters: Dictionary[String, Array] = {
		"C": ["111", "100", "100", "100", "111"], "O": ["111", "101", "101", "101", "111"], "U": ["101", "101", "101", "101", "111"], "N": ["1001", "1101", "1011", "1001", "1001"],
		"T": ["111", "010", "010", "010", "010"], "M": ["10001", "11011", "10101", "10001", "10001"], "E": ["111", "100", "110", "100", "111"],
	}
	for line: Array in [["COUNT", Vector2i(406, 40)], ["ME", Vector2i(432, 68)]]:
		var x: int = (line[1] as Vector2i).x
		for letter: String in line[0]:
			var rows: Array = letters[letter]
			for r: int in 5:
				for c: int in String(rows[r]).length():
					if String(rows[r])[c] == "1":
						strip.fill_rect(Rect2i(x + c * 4, (line[1] as Vector2i).y + r * 4, 4, 4), Color("8a2f22"))
			x += String(rows[0]).length() * 4 + 5
	return ImageTexture.create_from_image(strip)
