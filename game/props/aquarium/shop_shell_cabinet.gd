extends Prop
## A cabinet of shells under glass, over six drawers.

const LABELS: Array[String] = ["TEETH", "SEA GLASS", "STARS", "BUTTONS", "SAND", "EMPTY"]

var _drawers: Array[ShopDrawer] = []


func _ready() -> void:
	remember()
	_lay_out_shells()
	var glass := part(Shapes.prism(PackedVector2Array([Vector2(-0.69, 0), Vector2(0.69, 0), Vector2(0.69, 0.495), Vector2(-0.69, 0.495)]), 0.004, Blocks.material("#dcefe8 r0.02 a0.12")), Vector3(0, 0.99, 0.245))
	glass.rotation.x = -PI / 2.0 + 0.17
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i: int in 6:
		var at := Vector3((i % 2 - 0.5) * 0.67, 0.782 - (i / 2) * 0.28, 0.235)
		var drawer := ShopDrawer.new(self, Vector3(0.64, 0.252, 0.4), at, 0.32, "#1d4a44 r0.95" if i != 4 else "#cbb688 r0.95", LABELS[i])
		_fill(i, drawer.tray)
		drawer.slide(false, true)
		_drawers.append(drawer)
	ShopKit.hide_far(self)


func _lay_out_shells() -> void:
	for kind: int in 4:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = (load("res://game/props/aquarium/shop_shelf.gd") as GDScript).call(&"shell", kind) as Mesh
		many.instance_count = 10
		for i: int in 10:
			var size := 0.62 + 0.05 * i
			many.set_instance_transform(i, ShopKit.place(Vector3(-0.6 + (i % 5) * 0.066 + (kind % 2) * 0.68 + 0.03, 0.962, -0.17 + (i / 5) * 0.095 + (kind / 2) * 0.2), Vector3(-PI / 2.0 if kind == 2 else 0.0, 0.0 if kind == 2 else i * 0.4, 0), size * ([0.62, 0.62, 0.74, 1.0][kind] as float)))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		add_child(node)
	var cards := ShopMesh.new()
	for kind: int in 4:
		cards.block(Vector3(0.12, 0.002, 0.026), Vector3(-0.43 + (kind % 2) * 0.68, 0.96, -0.005 + (kind / 2) * 0.2), Color("efe8d2"))
	part(cards.commit(ShopMesh.finish(0.8)), Vector3.ZERO)
	for kind: int in 4:
		words(["WHELKS", "MOON SNAILS", "SCALLOPS", "COWRIES"][kind], 0.012, Vector3(-0.43 + (kind % 2) * 0.68, 0.9615, -0.005 + (kind / 2) * 0.2), Color("2a1a08"), "typed").rotation.x = -PI / 2.0


func _fill(i: int, tray: Node3D) -> void:
	var mesh := ShopMesh.rough(0.55)
	match i:
		0:
			for j: int in 18:
				var size := 0.6 + 0.09 * j / 2.0
				mesh.cut(PackedVector2Array([Vector2(-0.014, 0), Vector2(0.014, 0), Vector2(0.006, 0.012), Vector2(0.001, 0.034), Vector2(-0.006, 0.012)]), 0.005, ShopKit.place(Vector3(-0.25 + (j % 6) * 0.1, 0.004, -0.1 + (j / 6) * 0.095), Vector3(-PI / 2.0, 0, 0.1 * sin(j)), size), Color("e6dcc0").darkened(0.05 * (j % 4)))
		1:
			for j: int in 42:
				mesh.ball(Vector3(0.03, 0.012, 0.022) * (0.7 + 0.4 * fmod(j * 0.31, 1.0)), Vector3(-0.27 + fmod(j * 0.618, 1.0) * 0.54, 0.008, -0.15 + fmod(j * 0.377, 1.0) * 0.3), [Color("6fb8a0"), Color("9fd0d8"), Color("e9efe4"), Color("3f7a5a"), Color("8a5a2c"), Color("3a5fa0")][j % 6], Vector3(0, j * 1.1, 0), 8)
		2:
			var stars: Array[Transform3D] = []
			var tints: Array[Color] = []
			for j: int in 8:
				var at := Vector3(-0.22 + (j % 4) * 0.147, 0.006, -0.08 + (j / 4) * 0.16)
				if j == 6: # This one has an arm too many.
					for arm: int in 6:
						var way := Vector3(sin(TAU * arm / 6.0 + j), 0, cos(TAU * arm / 6.0 + j))
						mesh.limb([at, at + way * 0.028, at + way * 0.056], [Vector2(0.012, 0.007), Vector2(0.009, 0.005), Vector2(0.002, 0.002)] as Array[Vector2], Color("b67e58"), 6, Vector3(way.z, 0, -way.x))
					continue
				stars.append(ShopKit.place(at + Vector3(0, 0.004, 0), Vector3(-PI / 2.0, j * 1.7, 0), 0.72 + 0.02 * (j % 3)))
				tints.append(Color.WHITE.lerp(Color("d08a80"), fmod(j * 0.37, 1.0)))
			tray.add_child(Sculpted.crowd("aquarium_sea_things", "sea_star", stars, tints))
		3:
			for j: int in 34:
				var at := Vector3(-0.27 + fmod(j * 0.618, 1.0) * 0.54, 0.003 + 0.002 * (j % 3), -0.15 + fmod(j * 0.437, 1.0) * 0.3)
				mesh.turned([Vector2(0.009, 0), Vector2(0.011, 0.002), Vector2(0.009, 0.004), Vector2(0.005, 0.003), Vector2(0, 0.003)], at, [Color("e9e2ce"), Color("c8924a"), Color("2a2622"), Color("5f8a94")][j % 4], 10)
		4: # Sand with two small footprints.
			for step: Array in [[Vector3(-0.1, 0.003, 0.05), 0.1], [Vector3(0.09, 0.003, -0.05), -0.05]]:
				var at: Vector3 = step[0]
				mesh.ball(Vector3(0.05, 0.004, 0.06), at + Vector3(0, 0, 0.035), Color("9c8862"), Vector3.ZERO, 12)
				mesh.ball(Vector3(0.062, 0.004, 0.062), at + Vector3(0, 0, -0.032), Color("9c8862"), Vector3.ZERO, 12)
				for toe: int in 5:
					mesh.ball(Vector3(0.015, 0.004, 0.017), at + Vector3(-0.028 + toe * 0.0145, 0, -0.076 + absf(toe - 1.2) * 0.005), Color("9c8862"), Vector3.ZERO, 8)
		5: # Nothing yet, and a card.
			mesh.block(Vector3(0.16, 0.002, 0.08), Vector3(0, 0.003, 0), Color("efe8d2"), Vector3(0, 0.12, 0))
			var card := words("Leave it here", 0.022, Vector3(0, 0.0048, 0), Color("25356b"), "hand", tray)
			card.rotation = Vector3(-PI / 2.0, 0.12, 0)
			var give := handle("Leave something", Vector3(0.56, 0.1, 0.34), Vector3(0, 0.05, 0), _leave, tray)
			give.name = "Leave"
	part(mesh.commit(ShopMesh.finish(0.35 if i in [1, 3] else 0.75)), Vector3.ZERO, tray)


## Whatever is left in the last drawer stays there until it is taken again.
func _leave(player: Player) -> void:
	var tray := _drawers[5].tray
	var kept := tray.get_node_or_null(^"Kept") as Node3D
	var hands := Hands.of(player)
	if kept != null:
		var back := kept.get_child(0) as Held
		kept.remove_child(back)
		kept.name = "Gone"
		kept.queue_free()
		hands.take(back)
		return
	if hands.item == null:
		Captions.say(self, "The drawer is empty.")
		return
	var held := hands.give()
	kept = pivot(Vector3(0.0, 0.006, 0.0), tray)
	kept.name = "Kept"
	kept.add_child(held)
	held.transform = Transform3D(Basis(Vector3.UP, 0.4), Vector3.ZERO)
	Captions.say(self, "You put it in the drawer.")
	sound("page", Vector3(0, 0.3, 0.4), -14.0, 0.7)


func capture() -> Variant:
	return _drawers.map(func(drawer: ShopDrawer) -> bool: return drawer.is_open)


func restore(state: Variant) -> void:
	var open: Array = state
	for i: int in mini(open.size(), _drawers.size()):
		_drawers[i].slide(bool(open[i]), true)
