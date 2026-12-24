extends Prop
## The leaflet rack. The front ones can be read: the visitor's guide and a map.

const COVERS: Array[String] = ["green_turtle", "moon_jelly", "sand_tiger", "octopus"]


func _ready() -> void:
	words("PLEASE TAKE ONE", 0.045, Vector3(0, 1.665, -0.08), Color("f4ead0"), "deco")
	var paper := ShopPrint.paper(0.12)
	var list: Array[Array] = []
	var back := ShopMesh.new()
	for row: int in 3:
		for column: int in 4:
			if (row == 1 and column == 1) or (row == 2 and column == 2):
				continue
			var at := ShopKit.place(Vector3(-0.2625 + column * 0.175 + 0.004 * sin(row * 5.0 + column), 0.782 + row * 0.33, 0.015 - row * 0.05), Vector3(-0.22, 0, 0.03 * sin(row * 3.0 + column * 2.0)))
			for i: int in 3:
				back.add(Blocks.box_mesh(Vector3(0.104, 0.208, 0.003), "trim"), at * ShopKit.place(Vector3(0.002 * i, -0.004 * i, -0.004 - 0.006 * i)), Color("dfe4d2").darkened(0.08 * i))
			list.append([at, Vector2(0.105, 0.21), Rect2(((row + column) % 4) / 4.0, 0, 0.25, 1)])
	part(back.commit(ShopMesh.finish(0.8)), Vector3.ZERO)
	part(ShopKit.sheets(list, paper), Vector3(0, 0, 0.0004))
	ShopPrint.onto(paper, ShopPrint.page(Vector2(1024, 512), Color("e6efe4"), _draw_covers), self)
	PictureDocument.place(self, ShopKit.SHOP + "leaflet", ShopKit.place(Vector3(-0.0875, 1.115, -0.031), Vector3(-0.22, 0, 0.0)), true)
	PictureDocument.place(self, ShopKit.SHOP + "map", ShopKit.place(Vector3(0.0875, 1.455, -0.082), Vector3(-0.22, 0, 0.0)), true).scale = Vector3.ONE * 0.62


func _draw_covers(on: Control) -> void:
	for i: int in 4:
		var x := i * 256.0
		on.draw_rect(Rect2(x, 0, 256, 512), [Color("1c5a54"), Color("17324a"), Color("b0502c"), Color("d9b46a")][i])
		var ink := Color("efe8d2") if i < 3 else Color("3a2410")
		ShopPrint.write(on, ["TURTLES", "JELLIES", "SHARKS", "PROSPERA"][i], Vector2(x + 128, 26), 44, ink, "deco", true)
		SeaPictures.draw(on, COVERS[i], Rect2(x + 18, 130, 220, 240), ink)
		ShopPrint.write(on, ["and how to greet them", "and why not to", "and what they want", "and what she knows"][i], Vector2(x + 128, 420), 25, ink, "sign_light", true, 220)
