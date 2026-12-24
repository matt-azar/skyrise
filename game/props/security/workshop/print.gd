extends Prop
## One picture from a sheet, in a thin frame or pinned up as it is.

const GRID := 2 # Pictures across the sheet, and down.

@export_file("*.png") var sheet := "res://art/textures/security/workshop_cards.png"
@export var index := 0
@export var width := 0.6
@export var height := 0.45
@export var framed := true
## What a closer look says. Empty for a picture that is only looked at.
@export_multiline var remark := ""


func _ready() -> void:
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = load(sheet) as Texture2D
	paper.roughness = 0.75
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	paper.uv1_scale = Vector3(1.0 / GRID, 1.0 / GRID, 1.0)
	paper.uv1_offset = Vector3(float(index % GRID) / GRID, float(index / GRID) / GRID, 0)
	var quad := QuadMesh.new()
	quad.size = Vector2(width, height)
	quad.material = paper
	part(quad, Vector3(0, 0, 0.013))
	if framed:
		rounded(Vector3(width + 0.04, height + 0.04, 0.012), 0.004, Vector3(0, 0, 0.006), "security_iron")
	else:
		box(Vector3(width, height, 0.002), Vector3(0, 0, 0.011), "#c9c0a4 r0.8")
		for side: float in [-1.0, 1.0]:
			ball(0.007, Vector3(side * (width / 2.0 - 0.02), height / 2.0 - 0.02, 0.016), "#a03a2a r0.4")
	if not remark.is_empty():
		handle("Look closer", Vector3(width, height, 0.04), Vector3(0, 0, 0.02), func(_player: Player) -> void:
			Captions.say(self, remark))
