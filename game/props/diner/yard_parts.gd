class_name DinerYard
## Paints and small helpers that the parts of the yard, the office and the store room share.

const TURQUOISE := "#3fb5ac r0.4"
const CREAM := "#e9dcc0 r0.55"
const CHERRY := "#bd2f2c r0.42"
const BUTTER := "#e8c258 r0.45"
const STEEL := "#aeb4b7 r0.32 m0.85"
const WORN := "#8d9290 r0.55 m0.6" # Where hands and shoes have been for years.
const RUST := "#7a4a30 r0.9"
const IRON := "#5c6264 r0.5 m0.6"
const INK := Color("23262c")


## A page drawn by `paint`, lying or standing on a prop. Returns the sheet, to draw it again.
static func page(prop: Prop, pixels: Vector2i, size: Vector2, at: Vector3, tilt: Vector3, paint: Callable, glow := 0.12) -> ManagerSheet:
	var sheet := ManagerSheet.new(pixels, paint)
	prop.add_child(sheet)
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = sheet.material(0.8, glow)
	var shown := prop.part(quad, at)
	shown.rotation = tilt * PI / 180.0
	shown.visibility_range_end = 0.0
	return sheet


static func write(on: Control, words: String, at: Vector2, points: int, ink := INK, font := "hand",
		align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	ManagerSheet.text(on, words, at, font, points, ink, align, width)


static func player_of(node: Node) -> Player:
	return node.get_tree().get_first_node_in_group(&"player") as Player


## Turns something off so that it also isn't in the way of what is behind it.
static func allow(thing: Interactable, on: bool) -> void:
	thing.enabled = on
	thing.collision_layer = Interactable.LAYER if on else 0
