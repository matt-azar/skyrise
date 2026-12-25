class_name CasinoBackPaper
## Printed things from the sheets that tools/casino/back_cards.py draws.

const FOLDER := "res://art/textures/casino_back/"


## One picture of a sheet, on a flat card that faces +Z.
static func picture(sheet: String, across: int, down: int, index: int, size: Vector2) -> QuadMesh:
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = load(FOLDER + sheet + ".jpg") as Texture2D
	paper.roughness = 0.75
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.uv1_scale = Vector3(1.0 / across, 1.0 / down, 1.0)
	paper.uv1_offset = Vector3(float(index % across) / across, float(index / across) / down, 0.0)
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	paper.emission_enabled = true # Small print stays readable in a dim room.
	paper.emission_texture = paper.albedo_texture
	paper.emission_energy_multiplier = 0.16
	var card := QuadMesh.new()
	card.size = size
	card.material = paper
	return card


## Turns something usable on or off, so that it doesn't stop the player's aim while off.
static func allow(thing: Interactable, now: bool) -> void:
	thing.enabled = now
	thing.collision_layer = Interactable.LAYER if now else 0


## A leather bag of coin, standing on its underside.
static func bag(color: String, tag: String) -> ArrayMesh:
	var art := BowlingAssembly.new()
	art.lathe([Vector2(0.075, 0), Vector2(0.105, 0.03), Vector2(0.1, 0.1), Vector2(0.034, 0.165), Vector2(0.03, 0.172), Vector2(0.055, 0.205), Vector2(0, 0.198)], Vector3.ZERO, color, Vector3.ZERO, 14)
	art.cylinder(0.036, 0.016, Vector3(0, 0.17, 0), "#d9b36a r0.7", Vector3.ZERO, 12)
	art.rounded(Vector3(0.075, 0.05, 0.004), 0.002, Vector3(0, 0.082, 0.108), "#ecdcb6 r0.7", Vector3(-6, 0, 0))
	art.text(tag, 0.026, Vector3(0, 0.082, 0.1112), "#2a211a r0.7", "typed", Vector3(-6, 0, 0))
	return art.build()
