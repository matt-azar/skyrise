class_name RestStopThings
## What the store and the machines sell. Everything is a Held with a few bites.

const KINDS: Dictionary[String, Dictionary] = {
	"dusk": {"title": "Dusk Cola", "verb": "Drink", "sound": "glug", "paint": "#3a1420", "band": "#f0a040", "lines": ["The cola is cold.", "It is going flat.", "The can is empty."]},
	"aqua": {"title": "Can of Turquoise", "verb": "Drink", "sound": "glug", "paint": "#128a88", "band": "#f2f6f4", "lines": ["It tastes of mint.", "It is very cold.", "The can is empty."]},
	"marker": {"title": "Mile Marker Root Beer", "verb": "Drink", "sound": "glug", "paint": "#0c5a3c", "band": "#f4f4e8", "lines": ["Root beer. There is a map of the state on the can.", "It is sweet.", "The can is empty."]},
	"plain": {"title": "Can of Plain", "verb": "Drink", "sound": "glug", "paint": "#e8eae6", "band": "#222628", "lines": ["Unflavored soda water.", "It is cold.", "The can is empty."]},
	"chips": {"title": "Long Haul Chips", "verb": "Eat", "sound": "crunch", "paint": "#d8481c", "band": "#fff0c8", "lines": ["The chips are very salty.", "There are a few left.", "The bag is empty."]},
	"nuts": {"title": "Passing Lane Peanuts", "verb": "Eat", "sound": "crunch", "paint": "#e8b030", "band": "#26323a", "lines": ["Salted peanuts.", "There are a few left.", "The bag is empty."]},
	"pie": {"title": "Night Shift cherry pie", "verb": "Eat", "sound": "bite", "paint": "#8a1c2c", "band": "#f6e8d0", "lines": ["Cherry pie. It is stale at the edges.", "The filling is sweet.", "You finish the pie."]},
	"gum": {"title": "Pack of Tern gum", "verb": "Chew", "sound": "bite", "paint": "#1a9490", "band": "#ffffff", "lines": ["Wintergreen.", "You take a second piece.", "You take the last piece."]},
	"dog": {"title": "Hot dog", "verb": "Eat", "sound": "bite", "paint": "#9c4428", "band": "#e0b878", "lines": ["The hot dog is hot.", "It needs mustard.", "You finish the hot dog."]},
}

const MODELS: Dictionary[String, Array] = {
	"dusk": ["can_dusk", "Can"], "aqua": ["can_aqua", "Can"], "marker": ["can_marker", "Can"], "plain": ["can_plain", "Can"],
	"chips": ["chips", "Bag"], "nuts": ["nuts", "Bag"], "pie": ["pie", "Box"], "gum": ["gum", "Pack"], "dog": ["dog", "Dog"]}


static func make(kind: String) -> Held:
	var about: Dictionary = KINDS[kind]
	var item := Held.new(StringName("reststop_thing:" + kind), about.title, Vector3(0.09, 0.13, 0.09))
	Blocks.add_mesh(item, "Part", whole(kind), Vector3.ZERO)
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


## One of a kind, standing on its origin.
static func whole(kind: String) -> Mesh:
	return RestStopParts.mesh(MODELS[kind][0], MODELS[kind][1])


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
