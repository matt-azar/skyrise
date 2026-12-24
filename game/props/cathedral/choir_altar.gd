class_name CathedralChoirAltar
extends Prop
## The high altar. It is bare until somebody brings what is in the vestry chest, in
## the order the verger's card gives: frontal, fair linen, candles, flowers.
## The origin is on the floor under its middle, and it faces +Z.

const GROUP := &"cathedral_choir_altar"
const ORDER: Array[String] = ["frontal", "linen", "candles", "flowers"]
const DOES: Dictionary[String, String] = {"frontal": "Hang the frontal", "linen": "Lay the fair linen", "candles": "Set out the candles", "flowers": "Set out the flowers"}
## Why something has to wait, by what is missing.
const FIRST: Dictionary[String, String] = {
	"frontal": "The frontal goes on before anything. It hangs from under the cloth.",
	"linen": "Not on bare stone. The fair linen first.",
	"candles": "Candles before flowers. The flowers are set to suit them.",
}
const TOP := 1.0

var laid := 0 ## How many of ORDER are in place.
var is_lit := false

var _parts: Dictionary[String, Node3D] = {}
var _place: Interactable
var _snuff: Interactable
var _flames: Array[MeshInstance3D] = []
var _light: OmniLight3D


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	for id: String in ORDER:
		_parts[id] = pivot(Vector3.ZERO)
		_parts[id].hide()
	_make_frontal(_parts.frontal)
	_make_linen(_parts.linen)
	for side: float in [-1.0, 1.0]:
		var stick := (load("res://art/models/cathedral/choir_candlestick.glb") as PackedScene).instantiate() as Node3D
		stick.position = Vector3(side * 0.86, TOP + 0.004, -0.14)
		_parts.candles.add_child(stick)
		var flame := part(CathedralChoirFlames.mesh(), stick.position + Vector3(0, 0.655, 0), _parts.candles)
		flame.scale = Vector3.ONE * 1.35
		flame.visibility_range_end = 0.0
		_flames.append(flame)
		var jar := (load("res://art/models/cathedral/choir_flowers.glb") as PackedScene).instantiate() as Node3D
		jar.position = Vector3(side * 0.42, TOP + 0.004, -0.2)
		jar.rotation.y = side * 1.1
		_parts.flowers.add_child(jar)
	Blocks.light_from_probes(self)
	_light = lamp(Vector3(0, 1.85, 0.1), Color("ffb56b"), 0.0, 6.0)
	_place = handle("", Vector3(2.5, 0.5, 0.86), Vector3(0, 0.86, 0.02), _bring)
	_snuff = handle("", Vector3(2.1, 0.75, 0.3), Vector3(0, TOP + 0.4, -0.12), func(_player: Player) -> void: _burn(not is_lit, true))
	_show()


func _make_frontal(home: Node3D) -> void:
	var cloth := StandardMaterial3D.new()
	cloth.albedo_texture = load("res://art/textures/cathedral_choir/frontal.webp") as Texture2D
	cloth.roughness = 0.85
	cloth.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	# Shallow folds, so that it hangs and is not a board.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across := 72
	for i: int in across + 1:
		var u := i / float(across)
		for v: float in [0.0, 1.0]:
			var fold := (0.006 * sin(u * 55.0) + 0.004 * sin(u * 23.0 + 1.0)) * (0.25 + v)
			surface.set_uv(Vector2(u, v))
			surface.set_normal(Vector3(-0.2 * cos(u * 55.0) * (0.25 + v), 0, 1).normalized())
			surface.add_vertex(Vector3((u - 0.5) * 2.5, lerpf(TOP - 0.03, 0.105, v), 0.462 + fold))
	for i: int in across:
		var k := i * 2
		for index: int in [k, k + 2, k + 1, k + 1, k + 2, k + 3]:
			surface.add_index(index)
	surface.set_material(cloth)
	part(surface.commit(), Vector3.ZERO, home).visibility_range_end = 0.0


func _make_linen(home: Node3D) -> void:
	var linen := "#dcd7ca r0.95"
	rounded(Vector3(2.68, 0.008, 0.90), 0.003, Vector3(0, TOP + 0.001, 0.02), linen, home)
	rounded(Vector3(2.68, 0.085, 0.006), 0.002, Vector3(0, TOP - 0.038, 0.476), linen, home)
	for side: float in [-1.0, 1.0]: # It falls nearly to the floor at the ends.
		rounded(Vector3(0.007, 0.78, 0.86), 0.002, Vector3(side * 1.342, TOP - 0.387, 0.02), linen, home)
		box(Vector3(0.009, 0.03, 0.86), Vector3(side * 1.342, TOP - 0.70, 0.02), "#b9b3a2 r0.95", home)
	for i: int in 27: # A worked edge
		box(Vector3(0.05, 0.022, 0.002), Vector3((i - 13) * 0.098, TOP - 0.068, 0.4798), "#b9b3a2 r0.95", home)


## Lays what the player carries, if it is its turn.
func _bring(player: Player) -> void:
	var held := Hands.of(player).item
	var id := String(held.id).get_slice(":", 1) if held != null and String(held.id).begins_with("cathedral_choir:") else ""
	if laid >= ORDER.size():
		return
	if id.is_empty():
		Captions.say(self, "Bare stone. The hangings are in the chest in the south aisle." if laid == 0 else "Next, the %s." % {"linen": "fair linen", "candles": "candles", "flowers": "flowers"}[ORDER[laid]])
		return
	if id != ORDER[laid]:
		Captions.say(self, FIRST[ORDER[laid]])
		return
	Hands.of(player).discard()
	laid += 1
	sound({"frontal": "cathedral_choir_cloth", "linen": "cathedral_choir_cloth", "candles": "cathedral_choir_brass", "flowers": "cathedral_choir_flowers"}[id], Vector3(0, TOP, 0.2))
	_show()
	var made := _parts[id]
	made.position = Vector3(0, 0.05 if id != "frontal" else 0.0, 0.0)
	if id == "frontal": # It unrolls from the top.
		made.scale = Vector3(1, 0.05, 1)
		made.position.y = TOP * 0.95
		var tween := create_tween().set_parallel()
		tween.tween_property(made, ^"scale:y", 1.0, 0.9).set_trans(Tween.TRANS_SINE)
		tween.tween_property(made, ^"position:y", 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	else:
		create_tween().tween_property(made, ^"position:y", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	if laid == ORDER.size():
		Captions.say(self, "Dressed, and in the right order. Tolliver would have moved one flower.", 4.0)
		_burn(true)
		Cathedral.keep(self, "altar")


func _show() -> void:
	for i: int in ORDER.size():
		_parts[ORDER[i]].visible = i < laid
	_place.enabled = laid < ORDER.size()
	_place.prompt = "Dress the altar" if laid == 0 else DOES.get(ORDER[mini(laid, 3)], "")
	_snuff.enabled = laid >= 3
	_burn(is_lit and laid >= 3)


func _burn(now: bool, aloud := false) -> void:
	is_lit = now
	for flame: MeshInstance3D in _flames:
		flame.visible = now
	_light.light_energy = 0.75 if now else 0.0
	_light.visible = now
	_snuff.prompt = "Put out the candles" if now else "Light the candles"
	if aloud:
		sound("cathedral_choir_light", Vector3(0, TOP + 0.5, 0), -4.0)


func capture() -> Variant:
	return {"laid": laid, "lit": is_lit}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	laid = clampi(int(saved.get("laid", 0)), 0, ORDER.size())
	is_lit = bool(saved.get("lit", false))
	_show()
