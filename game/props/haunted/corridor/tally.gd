extends Prop
## Pencil on the wallpaper: eleven days and the best scores. The spirit lantern
## shows that the counting did not stop there.


func _ready() -> void:
	_sheet("tallies", Vector2(0.81, 0.63), Vector3(0, 0, 0.004), 1.0)
	var more := pivot(Vector3(-0.1, 0.0, 0.006))
	_sheet("more_tallies", Vector2(2.3, 1.15), Vector3(0, 0.05, 0), 1.6, more)
	words("still here. still winning.", 0.07, Vector3(0, -0.62, 0), Color("#b8ffd8"), "hand", more)
	HauntedVeil.over(more)
	handle("Read the wall", Vector3(0.8, 0.62, 0.04), Vector3(0, 0, 0.02), func(_player: Player) -> void: Captions.say(self, "Eleven days. The rent was for seven."))


func _sheet(id: String, size: Vector2, at: Vector3, glow: float, parent: Node3D = self) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://art/textures/haunted_corridor/%s.webp" % id) as Texture2D
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.roughness = 0.9
	if glow > 1.0:
		paint.emission_enabled = true
		paint.emission = Color("#b8ffd8")
		paint.emission_energy_multiplier = 0.6
	quad.material = paint
	part(quad, at, parent)
