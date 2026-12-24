class_name MoonLanderPad
extends Prop
## A place to land: a ring of cloth, a number, and eight lamps that can be found from the sky.
## The home pad has a switch that brings Katydid back. The others have a visitors' book.

const POST := Vector3(7.6, 0, -6.4) # From the middle, on the side toward the station.
const BOOKS: Dictionary = {
	"far_pad": ["FAR PAD. PLEASE SIGN.", "T. Lamb. 41 landings. I. Calloway. One landing, 60 pounds of rocks.", "E. Pokorny. Fixed the lamp. L. Brandywine. Admired the lamp.", "Ivy. No date."],
	"rim_pad": ["RIM PAD. PLEASE SIGN.", "S. Achterberg. From here the station looks like something left out on a table.", "P. Sorrell. Good reception. Nobody on.", "Ivy. No date."],
}

@export var pad := "home_pad"

var visits := 0

var _lever: Node3D
var _page := 0
var _lamp_look: ShaderMaterial


func _ready() -> void:
	var skin := MoonLander.skin()
	var scene := (load("res://art/models/moon_lander/pads.glb") as PackedScene).instantiate()
	var number := MoonLander.PADS.find(pad) + 1
	_show(scene, "Ring", Vector3.ZERO, 0.0, skin)
	_show(scene, "N%d" % number, Vector3.ZERO, 0.0, skin)
	var facing := atan2(POST.x, POST.z) # The post's front looks away from the pad.
	_show(scene, "Post", POST, facing, skin)
	var post := pivot(POST)
	post.rotation.y = facing
	Blocks.add_shape(self, "Post", Vector3(0.3, 1.3, 0.3), POST + Vector3(0, 0.65, 0))
	_letter({"home_pad": "KATYDID", "far_pad": "FAR PAD", "rim_pad": "RIM PAD"}[pad], 0.06, Vector3(0, 1.20, 0.083), post)
	if pad == MoonLander.HOME:
		_show(scene, "Cart", Vector3(-9.6, 0, 3.2), 0.5, skin)
		Blocks.add_shape(self, "Cart", Vector3(2.0, 1.3, 1.8), Vector3(-9.6, 0.65, 3.2))
		_show(scene, "Sock", Vector3(10.2, 0, -3.0), 0.35, skin)
		handle("Read the tag", Vector3(0.4, 0.5, 0.4), Vector3(10.2, 1.45, -3.0), func(_who: Player) -> void:
			Captions.say(self, "THEO'S WINDSOCK. Up since 1966. Wind so far: none."))
		handle("Read the gauge", Vector3(0.7, 0.7, 0.7), Vector3(-9.2, 1.35, 3.0), func(_who: Player) -> void:
			Captions.say(self, "Full. A tag: SHE FILLS HERSELF WHILE SHE STANDS. DON'T HELP. E.P."))
		_letter("CALL HER HOME", 0.034, Vector3(0, 1.10, 0.083), post)
		_lever = pivot(Vector3(0.13, 1.06, 0.08), post)
		cylinder(0.009, 0.09, Vector3(0, 0.045, 0), "#aab0b2 r0.4 m0.6", _lever)
		ball(0.02, Vector3(0, 0.095, 0), "#d2571e r0.5", _lever)
		_lever.rotation.x = 0.5
		handle("Call Katydid home", Vector3(0.54, 0.44, 0.54), POST + Vector3(0, 1.14, 0), _call_her)
	else:
		_letter("VISITORS' BOOK", 0.034, Vector3(0, 1.10, 0.083), post)
		handle("Read the visitors' book", Vector3(0.54, 0.44, 0.54), POST + Vector3(0, 1.14, 0), _read)
	scene.free()
	_make_halos()
	remember()
	MoonBase.outdoors(self)


func _show(scene: Node, id: String, at: Vector3, turned: float, look: ShaderMaterial) -> void:
	var shown := part((scene.find_child(id) as MeshInstance3D).mesh, at)
	shown.rotation.y = turned
	shown.material_override = look
	shown.visibility_range_end = 0.0


func _letter(text: String, height: float, at: Vector3, to: Node3D) -> void:
	var label := words(text, height, at, Color("23282a"), "sign", to)
	label.visibility_range_end = 20.0


func _make_halos() -> void:
	_lamp_look = ShaderMaterial.new()
	_lamp_look.shader = load("res://game/props/moon/lander_halo.gdshader")
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = QuadMesh.new()
	many.instance_count = 8
	for i: int in 8:
		var turned := TAU * (i + 0.5) / 8.0
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(sin(turned) * 9.2, 0.5, cos(turned) * 9.2)))
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = many
	shown.material_override = _lamp_look
	shown.custom_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 10, 40))
	add_child(shown)


func _call_her(_who: Player) -> void:
	sound("click", POST + Vector3(0, 1.1, 0))
	var tween := create_tween()
	tween.tween_property(_lever, ^"rotation:x", -0.5, 0.15)
	tween.tween_interval(0.8)
	tween.tween_property(_lever, ^"rotation:x", 0.5, 0.3)
	var ship := get_tree().get_first_node_in_group(MoonLander.GROUP) as MoonLander
	if ship == null:
		return
	if ship.come_home():
		Captions.say(self, "A light comes on. Look up. She is on her way.")
	elif ship.is_home():
		Captions.say(self, "She's right there.")
	else:
		Captions.say(self, "She's coming.")


func _read(_who: Player) -> void:
	var lines: Array = BOOKS[pad]
	if _page == lines.size():
		visits += 1
		Captions.say(self, "You sign." if visits == 1 else "You sign again. The last hand is still yours.")
		_page = 0
		return
	Captions.say(self, lines[_page])
	_page += 1


func capture() -> Dictionary:
	return {"visits": visits}


func restore(saved: Dictionary) -> void:
	visits = int(saved.get("visits", 0))
