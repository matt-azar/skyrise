extends Prop
## The larkspur mosaic. One of its tiles fell out and is lying somewhere else.

const PIECE := Rect2(0.53, 0.3, 0.125, 0.125)
const ID := &"subway_mosaic_tile"

var mended := false

var _tile: MeshInstance3D
var _hole: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var size := SubwayPrint.size_of("flowers")
	var middle := PIECE.get_center()
	var at := Vector3((middle.x - 0.5) * size.x, (0.5 - middle.y) * size.y, 0)
	part(SubwayPrint.quad("flowers", size), Vector3(0, 0, 0.03))
	for side: float in [-1.0, 1.0]:
		box(Vector3(size.x + 0.12, 0.06, 0.05), Vector3(0, side * (size.y / 2.0 + 0.03), 0.025), "#8a7d66 r0.7")
		box(Vector3(0.06, size.y, 0.05), Vector3(side * (size.x / 2.0 + 0.03), 0, 0.025), "#8a7d66 r0.7")
	_hole = box(Vector3(size.x * PIECE.size.x, size.y * PIECE.size.y, 0.002), at + Vector3(0, 0, 0.0315), "#3a332b r0.95")
	_tile = part(SubwayPrint.quad("flowers", size * PIECE.size, PIECE), at + Vector3(0, 0, 0.034))
	_handle = handle("Look at the hole", Vector3(0.3, 0.3, 0.12), at + Vector3(0, 0, 0.05), _on_used)
	_show()


func capture() -> Variant:
	return mended


func restore(state: Variant) -> void:
	mended = bool(state)
	_show()


func _show() -> void:
	_tile.visible = mended
	_handle.enabled = not mended
	for node: Node in get_tree().get_nodes_in_group(&"subway_mosaic_tile"):
		(node as Node).call(&"show_it", not mended)


func _on_used(player: Player) -> void:
	if not Hands.has(self, ID):
		Captions.say(self, "One tile is missing, as long as a hand. Someone chalked \"last seen going east\" beside it.")
		return
	Hands.of(player).discard()
	mended = true
	_show()
	sound("subway_tile_set", _tile.position, -3.0)
	Captions.say(self, "It fits. The flowers look at you now.")
	fact("subway_mosaic")


static func held() -> Held:
	var item := Held.new(ID, "Mosaic tile", Vector3(0.2, 0.02, 0.2))
	item.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0.2, 0)), Vector3(0.2, -0.24, -0.45))
	slab(item)
	return item


static func slab(parent: Node3D) -> void:
	var size := SubwayPrint.size_of("flowers") * PIECE.size
	var back := MeshInstance3D.new()
	back.mesh = Blocks.box_mesh(Vector3(size.x, 0.016, size.y), "#8a7d66 r0.8")
	back.position.y = 0.008
	parent.add_child(back)
	var face := MeshInstance3D.new()
	face.mesh = SubwayPrint.quad("flowers", size, PIECE)
	face.rotation.x = -PI / 2.0
	face.position.y = 0.0168
	parent.add_child(face)
