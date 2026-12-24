class_name HotelLeafletRack
extends Prop
## Leaflets for places nobody has been, and a row of postcards. On a wall, with
## the origin on the floor.

## Document, front title, paper, ink.
const LEAFLETS: Array[Array] = [
	["welcome", "THE\nEVENHOLM", "#1d2a2c r0.5", "e0b860"],
	["swans", "Swan\nBoats", "#cfe0dc r0.5", "a03c30"],
	["lighthouse", "Gannet\nLight", "#22384c r0.5", "f0b860"],
	["gardens", "Marlow\nGardens", "#dde0b8 r0.5", "3c6428"],
	["observatory", "Pell Hill\nObservatory", "#2c2038 r0.5", "e8d9a0"],
]
const POSTCARDS: Array[Array] = [["postcard_1", "Greetings", "#c86c40 r0.4"], ["postcard_2", "The Grand Stair", "#7c2430 r0.4"], ["postcard_3", "The Ballroom", "#3c6c70 r0.4"]]


func _ready() -> void:
	for i: int in LEAFLETS.size():
		var leaflet: Array = LEAFLETS[i]
		var root := pivot(Vector3((i - 2) * 0.155, 1.5, 0.085))
		root.rotation.x = -0.12
		for copy: int in 3:
			box(Vector3(0.105, 0.22, 0.002), Vector3(0.002 * copy, 0.004 * copy, -0.006 * copy), leaflet[2], root)
		var name_ := words(leaflet[1], 0.024, Vector3(0, 0.055, 0.0025), Color(String(leaflet[3])), "deco", root)
		name_.line_spacing = -10.0
		for ray: int in 5: # A little sun on each.
			var bar := box(Vector3(0.003, 0.035, 0.001), Vector3.ZERO, "#%s r0.5" % leaflet[3], root)
			bar.rotation.z = (ray - 2) * 0.4
			bar.position = Vector3(-sin(bar.rotation.z) * 0.03, -0.055 + cos(bar.rotation.z) * 0.03, 0.002)
		HotelPaper.merge(root)
		_add(root, "Read the leaflet", leaflet[0], Vector3(0.14, 0.24, 0.05))
	for i: int in POSTCARDS.size():
		var root := pivot(Vector3((i - 1) * 0.25, 1.17, 0.095))
		root.rotation.x = -0.12
		for copy: int in 4:
			box(Vector3(0.16, 0.11, 0.0015), Vector3(0.002 * copy, 0.002 * copy, -0.005 * copy), "#efe6d0 r0.6", root)
		box(Vector3(0.148, 0.098, 0.001), Vector3(0, 0, 0.001), POSTCARDS[i][2], root)
		words(POSTCARDS[i][1], 0.022, Vector3(0, 0.01, 0.003), Color("f4e6c0"), "script", root)
		HotelPaper.merge(root)
		_add(root, "Read the postcard", POSTCARDS[i][0], Vector3(0.2, 0.15, 0.05))


func _add(root: Node3D, prompt: String, text: String, size: Vector3) -> void:
	handle(prompt, size, Vector3(0, 0, 0.02), func(player: Player) -> void:
		HotelPaper.show(player, root, "hotel_hall/" + text, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, 0.01))), root)
