extends Prop
## One of the hosts' frames. Each holds a poster that suits the show. The
## picture lamp over Del's is the only one still lit.

const PICTURES := "res://art/pictures/radio_lobby/%s.webp"
const ROOM := Vector2(0.52, 0.78)

@export_multiline var says := ""
@export var prompt := "Look at the nameplate"
@export var plate := ""
@export var shining := false
@export var picture := ""


func _ready() -> void:
	handle(prompt, Vector3(0.66, 0.98, 0.1), Vector3(0, 0.5, 0.05), func(_player: Player) -> void: Captions.say(self, says, 5.0))
	words(plate, 0.02, Vector3(0, -0.053, 0.0145), Color("2a1810"), "sign")
	if shining:
		rounded(Vector3(0.26, 0.012, 0.03), 0.005, Vector3(0, 1.052, 0.142), "#ffd9a0 r0.4 g2.4")
		lamp(Vector3(0, 0.98, 0.32), Color("ffc888"), 0.75, 2.6)
	if picture != "":
		_hang()


## The poster keeps its own proportions, with the mount showing around it.
func _hang() -> void:
	var poster := load(PICTURES % picture) as Texture2D
	var shape := poster.get_size()
	var quad := QuadMesh.new()
	quad.size = shape * minf(ROOM.x / shape.x, ROOM.y / shape.y)
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = poster
	paper.roughness = 0.6
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	quad.material = paper
	part(quad, Vector3(0, 0.46, 0.0185))
