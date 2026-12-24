class_name LullGalleryContacts
extends Prop
## Contact prints on a small light table, and a loupe to slide over them.

const TABLE := Vector2(0.4, 0.3125)
const GLASS := 0.052
const POWER := 1.5
const NAMES: Array[String] = ["Dizzy Gillespie, West 52nd", "The door at the Three Deuces", "Outside Nick's", "Outside Minton's", "Baby Dodds", "Sid Catlett", "Max Roach", "Sonny Greer",
	"Nothing. The film was wound past it.", "Sarah Vaughan", "Lena Horne", "Mister, Billie Holiday's dog"]

var spot := Vector2(-0.05, 0.11)

var _top: Node3D
var _loupe: Node3D
var _lens: ShaderMaterial
var _station: PropStation
var _shown := -1


func _ready() -> void:
	_top = pivot(Vector3(0, 0.93, 0.02))
	_top.rotation.x = deg_to_rad(-72.0)
	var sheet := load("res://art/textures/jazz_gallery/contact.webp") as Texture2D
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = sheet
	paint.roughness = 0.35
	paint.emission_enabled = true
	paint.emission = Color.BLACK
	paint.emission_texture = sheet
	paint.emission_energy_multiplier = 0.45
	var quad := QuadMesh.new()
	quad.size = TABLE
	quad.material = paint
	part(quad, Vector3(0, 0, 0.004), _top)
	_loupe = pivot(Vector3.ZERO, _top)
	var ring := PackedVector2Array([Vector2(GLASS + 0.001, 0.004), Vector2(GLASS + 0.007, 0.004), Vector2(GLASS + 0.007, 0.012), Vector2(GLASS + 0.004, 0.016),
			Vector2(GLASS + 0.004, 0.026), Vector2(GLASS + 0.007, 0.03), Vector2(GLASS + 0.005, 0.034), Vector2(GLASS - 0.001, 0.034), Vector2(GLASS - 0.001, 0.028)])
	part(Shapes.lathe(ring, Blocks.material("#c77a55 r0.3 m0.9"), 40), Vector3.ZERO, _loupe).rotation.x = PI / 2.0
	_lens = ShaderMaterial.new()
	_lens.shader = load("res://game/theater/decor_loupe.gdshader") as Shader
	_lens.set_shader_parameter(&"sheet", sheet)
	_lens.set_shader_parameter(&"across", Vector2.ONE * GLASS * 2.0 / TABLE)
	_lens.set_shader_parameter(&"power", POWER)
	part(_disc(GLASS), Vector3(0, 0, 0.029), _loupe).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_station = station("Look at the contact prints", "[WASD] or [Mouse]  Move the loupe     [Esc]  Step away", Vector3(0.56, 0.2, 0.42), Vector3(0, 0.95, 0.02),
			Vector3(0, 1.27, 0.115), Vector3(0, 0.93, 0.025))
	_station.began.connect(func() -> void:
		_shown = -1
		set_process(true))
	_station.finished.connect(func() -> void:
		set_process(false)
		Captions.hush(self))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			var by := (event as InputEventMouseMotion).screen_relative
			slide(Vector2(by.x, -by.y) * 0.00035))
	set_process(false)
	slide(Vector2.ZERO)


func slide(by: Vector2) -> void:
	spot = (spot + by).clamp(-TABLE / 2.0, TABLE / 2.0)
	_loupe.position = Vector3(spot.x, spot.y, 0)
	_lens.set_shader_parameter(&"middle", Vector2(spot.x, -spot.y) / TABLE + Vector2(0.5, 0.5))
	if _station != null and _station.in_use() and frame() != _shown:
		_shown = frame()
		Captions.say(self, "%d.  %s" % [_shown + 9, NAMES[_shown]], 4.0)


## Which of the twelve frames is under the glass, from 0.
func frame() -> int:
	var at := Vector2(spot.x, -spot.y) / TABLE + Vector2(0.5, 0.5)
	return clampi(int(at.y * 1000.0 - 24.0) / 318, 0, 2) * 4 + clampi(int(at.x * 1280.0 - 32.0) / 304, 0, 3)


func _process(delta: float) -> void:
	var way := _station.stick()
	if way != Vector2.ZERO:
		slide(Vector2(way.x, -way.y) * delta * 0.16)


func _disc(radius: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_lens)
	for i: int in 40:
		for corner: Vector2 in [Vector2.ZERO, Vector2.from_angle(-TAU * i / 40.0), Vector2.from_angle(-TAU * (i + 1) / 40.0)]:
			tool.set_normal(Vector3.BACK)
			tool.set_uv(Vector2(corner.x, -corner.y) * 0.5 + Vector2(0.5, 0.5))
			tool.add_vertex(Vector3(corner.x, corner.y, 0) * radius)
	return tool.commit()
