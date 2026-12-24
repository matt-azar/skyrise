extends RefCounted
## What Marlowe's and The Other Shoe share: their models, pictures and hats.
## tools/mall/west15_models.py makes the models.

const MODELS := "res://art/models/mall_west15/"
const PICTURES := "res://art/textures/mall_west15/"
## The mannequins listen here.
const FOLK := &"mall_w15_folk"
## Cameras other than the player's, whose view also counts as looking.
const EYES := &"mall_w15_eyes"
## Id, what it is called, and what the mirror brings to mind.
const HATS: Array[Array] = [
	["fedora", "Gray fedora", "You look like you have a case."],
	["boater", "Straw boater", "Ready to be punted somewhere."],
	["bowler", "Bowler hat", "Several of you could stand in a field."],
	["top", "Top hat", "The rabbit is not included."],
	["beret", "Red beret", "It has opinions about the film."],
	["cloche", "Pink cloche", "It is suddenly quite late in the evening."],
	["sun", "Sun hat", "Shade for one, and for the chair beside."],
	["bobble", "Bobble hat", "Somebody's grandmother is satisfied."],
	["rain", "Rain hat", "The weather has been warned."],
	["party", "Party hat", "It is the only one left from the pack."],
]

## The shoes the player has on, or empty for their own.
static var worn := ""

static var _meshes: Dictionary[String, Mesh] = {}
static var _pictures: Dictionary[String, StandardMaterial3D] = {}


static func mesh(id: String) -> Mesh:
	if not _meshes.has(id):
		var scene := (load(MODELS + id + ".glb") as PackedScene).instantiate()
		_meshes[id] = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		scene.free()
	return _meshes[id]


static func model(id: String, parent: Node3D, at := Vector3.ZERO, yaw := 0.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh(id)
	node.position = at
	node.rotation.y = deg_to_rad(yaw)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node


static func picture(id: String, glow := 0.0) -> StandardMaterial3D:
	var key := "%s %s" % [id, glow]
	if not _pictures.has(key):
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = load(PICTURES + id + ".webp") as Texture2D
		paint.roughness = 0.45
		paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if glow > 0.0:
			paint.emission_enabled = true
			paint.emission_texture = paint.albedo_texture
			paint.emission_energy_multiplier = glow
		_pictures[key] = paint
	return _pictures[key]


static func hat_info(id: String) -> Array:
	for info: Array in HATS:
		if info[0] == id:
			return info
	return HATS[0]


## A hat to carry, and to wear.
static func hat(id: String) -> Held:
	var info := hat_info(id)
	var held := Held.new(StringName("hat:" + id), info[1], Vector3(0.26, 0.13, 0.26))
	held.mass = 0.1
	model("hat_" + id, held)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.25, PI - 0.4, 0)), Vector3(0.2, -0.28, -0.55))
	held.verb = "Wear"
	held.data = {"hat": id, "worn": false}
	held.on_use = _wear.bind(held)
	return held


static func _wear(player: Player, held: Held) -> void:
	var on: bool = not held.data.worn
	held.data.worn = on
	held.verb = "Take off" if on else "Wear"
	held.pose = Transform3D(Basis.from_euler(Vector3(0.06, PI, 0)), Vector3(0, 0.082, 0.015)) if on \
			else Transform3D(Basis.from_euler(Vector3(0.25, PI - 0.4, 0)), Vector3(0.2, -0.28, -0.55))
	held.transform = held.pose
	Hands.of(player).describe()
	Sounds.play(player, "museum_cloth", Vector3(0, 1.6, 0), -14.0, 1.2)
