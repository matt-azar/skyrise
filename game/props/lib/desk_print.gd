extends Prop
## A real print or bookplate pinned to the notice board. Its facts are in
## data/grand_library/desk_prints.json.

const FILE := "res://data/grand_library/desk_prints.json"

@export var print := ""


func _ready() -> void:
	var about: Dictionary = Building.read_json(FILE)[print]
	var size := Vector2(about.size[0], about.size[1])
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://art/grand_library/desk/%s.webp" % print) as Texture2D
	paint.roughness = 0.85
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var mesh := QuadMesh.new()
	mesh.size = size
	mesh.material = paint
	part(mesh, Vector3(0, 0, 0.0025))
	var pins: Array[Array] = []
	for side: float in [-1.0, 1.0]:
		pins.append([Shapes.sphere(Vector3.ONE * 0.012, Blocks.material("#c39a4a r0.3 m0.9"), 8), Vector3(side * (size.x / 2.0 - 0.012), size.y / 2.0 - 0.012, 0.004)])
	part(Ironwork.join(pins), Vector3.ZERO)
	var look := station("Look at the %s" % String(about.get("what", "print")), "[Esc]  Step away", Vector3(size.x, size.y, 0.03), Vector3(0, 0, 0.01), Vector3(0, 0, maxf(size.y, size.x / 1.6) * 0.62 / tan(deg_to_rad(22.0))), Vector3.ZERO)
	look.field_of_view = 48.0
	look.began.connect(func() -> void: Captions.say(self, String(about.caption), 6.5))
