class_name LibWallsKit
## What the scripts between the library's walls share.

const PAGE_FONT := "serif"


## Rows of books that cannot be taken down, drawn as one. Each row is
## [height of the shelf, from, to, where the spines stand, tallest, depth].
static func fill(parent: Node3D, rows: Array, number: int, cloths: Array[String]) -> MultiMeshInstance3D:
	var dice := RandomNumberGenerator.new()
	dice.seed = number * 6421 + 5
	var places: Array[Transform3D] = []
	var paints: Array[Color] = []
	for row: Array in rows:
		var x := float(row[1])
		while x < float(row[2]) - 0.02:
			var thick := dice.randf_range(0.02, 0.048)
			var tall := float(row[4]) * dice.randf_range(0.72, 1.0)
			var many := dice.randi_range(2, 7) if dice.randf() < 0.5 else 1
			var cloth := Color(cloths[dice.randi() % cloths.size()]).darkened(dice.randf() * 0.25)
			for i: int in many:
				if x + thick > float(row[2]):
					break
				places.append(Transform3D(Basis.from_scale(Vector3(thick * 0.96, tall, float(row[5]))), Vector3(x + thick / 2.0, row[0], float(row[3]) - dice.randf_range(0.0, 0.012))))
				paints.append(cloth.srgb_to_linear())
				x += thick
			if dice.randf() < 0.12:
				x += dice.randf_range(0.02, 0.1)
	var books := MultiMesh.new()
	books.transform_format = MultiMesh.TRANSFORM_3D
	books.use_colors = true
	books.use_custom_data = true
	books.mesh = LibCase._mesh()
	books.instance_count = places.size()
	for i: int in places.size():
		books.set_instance_transform(i, places[i])
		books.set_instance_color(i, paints[i])
		books.set_instance_custom_data(i, Color((dice.randi() % 32 + 0.5) / 32.0, dice.randf(), 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = books
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 12.0
	parent.add_child(node)
	return node


## A book standing at `at` with its back toward +Z. `tilt` its node to pull it out by the head.
static func stand(parent: Node3D, about: Dictionary, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	var body := LibVolume.build(about)
	body.transform = LibVolume.on_shelf(LibBooks.size(about))
	node.add_child(body)
	for mesh: Node in body.find_children("*", "GeometryInstance3D", true, false):
		(mesh as GeometryInstance3D).visibility_range_end = 9.0
	return node


## What the walls remember, or an empty Dictionary that nobody keeps.
static func memory(from: Node) -> Dictionary:
	var library := Lanthorn.of(from)
	return library.memory if library != null else {}


## Calls `action` now or once saved state is back.
static func when_restored(from: Node, action: Callable) -> void:
	var library := Lanthorn.of(from)
	if library == null:
		return
	library.restored.connect(action)
	if library.is_restored:
		action.call()


static func player_near(from: Node3D, reach: float) -> bool:
	var player := from.get_tree().get_first_node_in_group(&"player") as Node3D
	return player != null and player.global_position.distance_to(from.global_position) < reach


static func picture(path: String, glow := 0.0) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(path) as Texture2D
	paint.roughness = 0.75
	if glow > 0.0:
		paint.emission_enabled = true
		paint.emission_texture = paint.albedo_texture
		paint.emission_energy_multiplier = glow
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return paint


## "December 24, 1911", `ahead` days from today.
static func date(ahead := 0) -> String:
	const MONTHS: Array[String] = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
	var day := Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_datetime_dict(Time.get_datetime_dict_from_system())) + ahead * 86400)
	return "%s %d, %d" % [MONTHS[int(day.month) - 1], day.day, day.year]
