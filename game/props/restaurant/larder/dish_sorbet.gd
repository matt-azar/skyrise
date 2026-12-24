extends RefCounted
## Sorbet in a dish of carved ice: the shape the player cut, made small. See RestDish.

const SCALE := 0.5
const COLORS: Dictionary[String, String] = {"pear": "#e9e4b8 r0.75", "lemon": "#f3e58e r0.75", "cassis": "#7d2a55 r0.7", "absinthe": "#bcd9a0 r0.75"}


static func draw(root: Node3D, data: Dictionary) -> void:
	var across := RestLarderIce.COLUMNS / 2
	var up := RestLarderIce.ROWS / 2
	var field := PackedFloat32Array()
	if data.has("field"):
		field = RestLarderIce.unpack(String(data.field), across * up)
	if field.size() != across * up:
		field = RestLarderIce.smaller(RestLarderIce.pattern("lily"))
	var ice := RestLarderIce.new(across, up, RestLarderIce.TALL)
	ice.show_shape(field)
	ice.set_hollow(1.0)
	ice.scale = Vector3.ONE * SCALE
	ice.position.y = 0.012
	root.add_child(ice)
	var left := float(data.get("left", 1.0))
	if left > 0.0:
		scoop(root, String(data.get("flavor", "pear")), Vector3(0, 0.012 + RestLarderIce.TALL * SCALE * 0.6, 0), 0.028 * (0.55 + 0.45 * left))


static func taste(data: Dictionary) -> String:
	var words: String = {
		"pear": "Pear, and cold enough to hear.", "lemon": "Lemon. It clears the mouth, and most of the head.",
		"cassis": "Black currant, dark as the harbor.", "absinthe": "Absinthe. It tastes green, and a little of somebody else's evening."
	}.get(String(data.get("flavor", "pear")), "Cold.")
	if float(data.get("quality", 0.5)) < 0.45:
		words += " The dish is mostly a block. An honest block."
	return words


## A scoop, rough where the spoon tore it.
static func scoop(root: Node3D, flavor: String, at: Vector3, radius: float) -> Node3D:
	var node := MeshInstance3D.new()
	var mold := RestLarderMold.new()
	mold.grid(11, 21, Transform3D.IDENTITY, func(i: int, j: int) -> Vector3:
			var up := PI * (0.5 - i / 10.0)
			var a := TAU * (j % 20) / 20.0
			var r := radius * (1.0 + 0.035 * sin(a * 3.0 + up * 9.0) + 0.05 * fposmod(sin((j % 20) * 12.9 + i * 78.2) * 437.5, 1.0) * cos(up))
			return Vector3(sin(a) * cos(up) * r, sin(up) * r, cos(a) * cos(up) * r), func(_i: int, _j: int) -> Color: return Color.WHITE)
	node.mesh = mold.mesh(Blocks.material(COLORS.get(flavor, COLORS.pear)))
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(node)
	return node
