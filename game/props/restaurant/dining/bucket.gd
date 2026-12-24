extends Prop
## A silver bucket on a stand, with a bottle in ice.

const AT := Vector3(0.01, 0.685, 0)

var taken := false

var _bottle: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_bottle = pivot(AT)
	_bottle.rotation = Vector3(0.12, 0.3, -0.24)
	_draw_bottle(_bottle)
	_handle = handle("", Vector3(0.24, 0.36, 0.24), Vector3(0, 0.86, 0), _use)
	Blocks.light_from_probes(self)
	_show()


func _draw_bottle(parent: Node3D) -> void:
	for piece: Array in [
			[[Vector2(0, 0), Vector2(0.038, 0), Vector2(0.04, 0.006), Vector2(0.04, 0.16), Vector2(0.032, 0.2), Vector2(0.0145, 0.24), Vector2(0.0135, 0.3), Vector2(0, 0.3)], "#1d3a24 r0.08"],
			[[Vector2(0.0406, 0.05), Vector2(0.0406, 0.12)], "#efe6cc r0.8"],
			[[Vector2(0.0145, 0.25), Vector2(0.0155, 0.302), Vector2(0, 0.304)], "#b08a45 r0.34 m0.85"]]:
		var node := MeshInstance3D.new()
		var outline: Array = piece[0]
		node.mesh = Shapes.lathe(PackedVector2Array(outline), Blocks.material(String(piece[1])), 18)
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		parent.add_child(node)
	var label := words("Personne\n1900", 0.013, Vector3(0, 0.088, 0.0415), Color("3a2418"), "script", parent)
	label.visibility_range_end = 4.0


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	if taken:
		if Hands.has(self, "dining_wine"):
			hands.discard()
			taken = false
			sound("ice_drop", AT, -8.0)
		else:
			taken = false # A house like this has another.
			sound("ice_drop", AT, -12.0)
			Captions.say(self, "Another one, just as cold.")
		_show()
		return
	var restaurant := Personne.of(self)
	var chosen: Dictionary = restaurant.memory.get("wine", {}) if restaurant != null else {}
	var held := Held.new(&"dining_wine", String(chosen.get("name", "The house white")), Vector3(0.09, 0.3, 0.09))
	held.pose = Transform3D(Basis(Vector3.BACK, 0.15), Vector3(0.2, -0.38, -0.5))
	_draw_bottle(held)
	held.verb = "Read the label"
	held.on_use = func(_player: Player) -> void:
		Captions.say(held, "%s. Bottled for M. Personne." % held.title)
	taken = true
	hands.take(held)
	sound("ice_drop", AT, -8.0, 1.1)
	_show()


func capture() -> Variant:
	return taken


func restore(state: Variant) -> void:
	taken = bool(state)
	_show()


func _show() -> void:
	_bottle.visible = not taken
	_handle.prompt = "The bucket, all ice" if taken else "Take the bottle"
