class_name RestStopThings
## What the store and the machines sell. Everything is a Held with a few bites.

const KINDS: Dictionary[String, Dictionary] = {
	"dusk": {"title": "Dusk Cola", "verb": "Drink", "sound": "glug", "paint": "#3a1420", "band": "#f0a040", "lines": ["Cola, and something like evening.", "Flat in a comfortable way.", "You could drive all night on this."]},
	"aqua": {"title": "Can of Turquoise", "verb": "Drink", "sound": "glug", "paint": "#128a88", "band": "#f2f6f4", "lines": ["It tastes turquoise.", "Colder than the fridge was.", "Yes. Turquoise."]},
	"marker": {"title": "Mile Marker Root Beer", "verb": "Drink", "sound": "glug", "paint": "#0c5a3c", "band": "#f4f4e8", "lines": ["Root beer. The can says 72.", "They all say 72.", "The bottom says turn around."]},
	"plain": {"title": "Can of Plain", "verb": "Drink", "sound": "glug", "paint": "#e8eae6", "band": "#222628", "lines": ["Plain.", "Plain.", "Surprisingly good."]},
	"chips": {"title": "Long Haul Chips", "verb": "Eat", "sound": "crunch", "paint": "#d8481c", "band": "#fff0c8", "lines": ["Salt and road.", "The bag is mostly air. The air is fine.", "Crumbs."]},
	"nuts": {"title": "Passing Lane Peanuts", "verb": "Eat", "sound": "crunch", "paint": "#e8b030", "band": "#26323a", "lines": ["Peanuts.", "One of them is a cashew.", "More peanuts."]},
	"pie": {"title": "Night Shift cherry pie", "verb": "Eat", "sound": "bite", "paint": "#8a1c2c", "band": "#f6e8d0", "lines": ["It has been cherry for a long time.", "Sweet enough to keep you awake.", "Good, actually."]},
	"gum": {"title": "Pack of Tern gum", "verb": "Chew", "sound": "bite", "paint": "#1a9490", "band": "#ffffff", "lines": ["Wintergreen.", "Still wintergreen.", "And there it goes."]},
	"dog": {"title": "Hot dog", "verb": "Eat", "sound": "bite", "paint": "#9c4428", "band": "#e0b878", "lines": ["It has been going round since before you came.", "Snap.", "You would have another."]},
}


static func make(kind: String) -> Held:
	var about: Dictionary = KINDS[kind]
	var item := Held.new(StringName("reststop_thing:" + kind), about.title, Vector3(0.09, 0.13, 0.09))
	for piece: Array in parts(kind):
		var node := Blocks.add_mesh(item, "Part", piece[0], (piece[1] as Transform3D).origin)
		node.transform = piece[1]
	item.verb = about.verb
	item.data["left"] = 3
	item.pose = Transform3D(Basis.from_euler(Vector3(0.1, 0.35, 0)), Vector3(0.19, -0.26, -0.42))
	item.on_use = _use.bind(item, about)
	return item


static func _use(player: Player, item: Held, about: Dictionary) -> void:
	var left: int = item.data["left"]
	if left == 3 and about.verb == "Drink":
		Sounds.play(player.camera, "can_open", Vector3(0, -0.2, -0.4), -10.0)
	Sounds.play(player.camera, about.sound, Vector3(0, -0.15, -0.2), -8.0, randf_range(0.94, 1.06))
	Captions.say(player, about.lines[3 - left])
	item.data["left"] = left - 1
	if left <= 1:
		Hands.of(player).discard()


## [mesh, place] of every piece, standing on the origin.
static func parts(kind: String) -> Array[Array]:
	var about: Dictionary = KINDS[kind]
	var paint: String = about.paint + " r0.35"
	var band: String = about.band + " r0.45"
	match kind:
		"dusk", "aqua", "marker", "plain":
			return [
				[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.032, 0.008), Vector2(0.032, 0.112), Vector2(0.026, 0.12), Vector2(0, 0.12)]), Blocks.material(about.paint + " r0.25 m0.4"), 14), Transform3D.IDENTITY],
				[Blocks.cylinder_mesh(Vector3(0.0652, 0.03, 0.0652), band), Transform3D(Basis.IDENTITY, Vector3(0, 0.066, 0))]]
		"dog":
			var bun := Shapes.sphere(Vector3(0.055, 0.05, 0.16), Blocks.material("#d8a860 r0.8"), 12)
			var meat := Shapes.sphere(Vector3(0.03, 0.03, 0.175), Blocks.material("#a04a2c r0.35"), 12)
			return [[bun, Transform3D(Basis.IDENTITY, Vector3(0, 0.025, 0))], [meat, Transform3D(Basis.IDENTITY, Vector3(0, 0.046, 0))],
				[Blocks.box_mesh(Vector3(0.006, 0.004, 0.13), "#e0a818 r0.4"), Transform3D(Basis.IDENTITY, Vector3(0, 0.062, 0))]]
		"gum":
			return [[Blocks.box_mesh(Vector3(0.075, 0.022, 0.012), paint), Transform3D(Basis.IDENTITY, Vector3(0, 0.011, 0))], [Blocks.box_mesh(Vector3(0.05, 0.01, 0.0124), band), Transform3D(Basis.IDENTITY, Vector3(0, 0.011, 0))]]
		"pie":
			return [[Blocks.rounded_mesh(Vector3(0.12, 0.1, 0.035), 0.008, paint), Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0))], [Blocks.box_mesh(Vector3(0.121, 0.035, 0.036), band), Transform3D(Basis.IDENTITY, Vector3(0, 0.055, 0))]]
	return [[Blocks.rounded_mesh(Vector3(0.12, 0.15, 0.045), 0.02, paint), Transform3D(Basis.IDENTITY, Vector3(0, 0.088, 0))],
		[Blocks.box_mesh(Vector3(0.118, 0.17, 0.004), about.paint + " r0.3 m0.2"), Transform3D(Basis.IDENTITY, Vector3(0, 0.087, 0))],
		[Blocks.rounded_mesh(Vector3(0.09, 0.05, 0.047), 0.02, band), Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0))]]


## All the pieces of a kind as one mesh, for rows of them.
static func whole(kind: String) -> ArrayMesh:
	var made := ArrayMesh.new()
	for piece: Array in parts(kind):
		var tool := SurfaceTool.new()
		tool.append_from(piece[0], 0, piece[1])
		tool.set_material((piece[0] as Mesh).surface_get_material(0))
		tool.commit(made)
	return made


## Rows of one kind, drawn at once.
static func row(kind: String, places: Array[Transform3D]) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = whole(kind)
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = many
	shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.visibility_range_end = 22.0
	return shown
