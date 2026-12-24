class_name RomeCaesarHouse
extends Object
## What the rooms of Caesar's house share.

const ART := "res://art/textures/rome_caesar/"
const SHADERS := "res://game/props/rome/caesar_"


## What the house remembers beyond its own things: "dreams", "readings", "heart" and "went",
## which is "forth" or "home". Null on nothing: a prop tested alone gets a dictionary of its own.
static func memory(node: Node) -> Dictionary:
	var rome := Rome.of(node)
	return rome.memory.get_or_add("caesar", {}) if rome != null else {}


static func painted(shader: String) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load(SHADERS + shader + ".gdshader") as Shader
	return made


static func picture(id: String) -> Texture2D:
	return load(ART + id + (".png" if id == "birds" else ".jpg")) as Texture2D


## The mesh inside a model with only one.
static func mesh_of(model: String) -> Mesh:
	var scene := (load("res://art/models/%s/%s.glb" % [model, model]) as PackedScene).instantiate()
	var found := (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	scene.free()
	return found


## A hanging cloth with folds, `wide` by `tall`, held at the top. Its points are shaded for caesar_cloth.
static func curtain(wide: float, tall: float, folds: int, deep := 0.05) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across := folds * 6
	var down := 14
	for y: int in down + 1:
		for x: int in across + 1:
			var u := float(x) / across
			var v := float(y) / down
			var wave := sin(u * folds * TAU + sin(v * 3.0) * 0.4)
			var shade := 0.72 + 0.2 * wave
			tool.set_color(Color(shade, shade, shade))
			tool.set_uv(Vector2(u, v))
			tool.add_vertex(Vector3((u - 0.5) * wide * (1.0 - 0.06 * sin(v * PI)), tall * (1.0 - v), deep * wave * (0.6 + 0.4 * v)))
	for y: int in down:
		for x: int in across:
			var i := y * (across + 1) + x
			for step: int in [0, 1, across + 1, 1, across + 2, across + 1]:
				tool.add_index(i + step)
	tool.generate_normals()
	return tool.commit()


## The first of these lines goes up, then the next, each once the last has been read.
static func recite(from: Node, lines: Array[String], seconds := 3.6) -> void:
	for text: String in lines:
		if not is_instance_valid(from) or not from.is_inside_tree():
			return
		Captions.say(from, text, seconds)
		await from.get_tree().create_timer(seconds, false).timeout


## Something the gods said, for the augurers' board.
static func omen(from: Node, id: String, words: String) -> void:
	var kept := memory(from)
	var omens: Dictionary = kept.get_or_add("omens", {})
	omens[id] = words
	var rome := Rome.of(from)
	if rome != null:
		rome.tell(&"caesar_omen", {"id": id})


## Clay's heart is back in the beast.
static func has_heart(from: Node) -> bool:
	return bool(memory(from).get("heart", false))
