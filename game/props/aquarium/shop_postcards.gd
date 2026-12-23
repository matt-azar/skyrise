extends Prop
## A postcard rack that turns. Four of the cards can be taken out and read, and
## one of those has been written already.

const CARDS: Array[String] = ["card_tower", "card_whale", "card_octopus", "card_ocean", "card_reef", "card_well"]
const TIERS := 4
## Readable cards: which side, which tier, which card.
const LOOSE: Array[Array] = [[0, 2, "card_octopus"], [1, 2, "card_whale"], [2, 2, "card_tower"], [3, 2, "card_well"]]

var _drum: Node3D
var _turn := 0


func _ready() -> void:
	_drum = pivot(Vector3(0, 0.6, 0))
	var mesh := ShopMesh.new()
	var brass := Color("c8924a")
	mesh.turned([Vector2(0.018, 0), Vector2(0.018, 1.13), Vector2(0.03, 1.15), Vector2(0.03, 1.17), Vector2(0.012, 1.2), Vector2(0, 1.205)], Vector3.ZERO, brass, 14)
	var paper := ShopPrint.paper(0.12)
	var list: Array[Array] = []
	for side: int in 4:
		var out := Basis(Vector3.UP, side * PI / 2.0)
		for tier: int in TIERS:
			var y := 0.1 + tier * 0.265
			for column: int in 2:
				var at := Transform3D(out, out * Vector3((column - 0.5) * 0.168, y + 0.055, 0.17)) * ShopKit.place(Vector3.ZERO, Vector3(-0.14, 0, 0))
				var middle := at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0))
				# A wire pocket.
				for wire: Array in [[Vector3(-0.078, -0.03, 0.012), Vector3(0.078, -0.03, 0.012)], [Vector3(-0.078, -0.055, 0.012), Vector3(0.078, -0.055, 0.012)], [Vector3(-0.078, 0.02, -0.006), Vector3(-0.078, -0.055, -0.006)], [Vector3(0.078, 0.02, -0.006), Vector3(0.078, -0.055, -0.006)]]:
					mesh.rod([middle * (wire[0] as Vector3), middle * (wire[1] as Vector3)], 0.0022, brass, 4)
				var is_loose := LOOSE.any(func(card: Array) -> bool: return card[0] == side and card[1] == tier and column == 0)
				if is_loose:
					continue
				var card := (side * 3 + tier * 2 + column) % CARDS.size()
				list.append([middle, Vector2(0.15, 0.1), Rect2((card % 3) / 3.0, (card / 3) / 2.0, 1 / 3.0, 0.5)])
			mesh.rod([out * Vector3(-0.16, y - 0.012, 0.16), out * Vector3(0.16, y - 0.012, 0.16)], 0.004, brass, 5)
			mesh.rod([Vector3(0, y - 0.012, 0), out * Vector3(0, y - 0.012, 0.16)], 0.004, brass, 5)
	part(mesh.commit(ShopMesh.finish(0.3, 1.0)), Vector3.ZERO, _drum)
	part(ShopKit.sheets(list, paper), Vector3.ZERO, _drum)
	ShopPrint.onto(paper, ShopPrint.page(Vector2(1440, 640), Color.WHITE, func(on: Control) -> void:
		for i: int in CARDS.size():
			ShopScenes.draw(on, CARDS[i], Rect2((i % 3) * 480, (i / 3) * 320, 480, 320))), self)
	for card: Array in LOOSE:
		var out := Basis(Vector3.UP, int(card[0]) * PI / 2.0)
		PictureDocument.place(_drum, ShopKit.SHOP + card[2], Transform3D(out, out * Vector3(-0.084, 0.1 + int(card[1]) * 0.265 + 0.055, 0.172)) * ShopKit.place(Vector3.ZERO, Vector3(-0.14, 0, 0)), true)
	handle("Turn the rack", Vector3(0.12, 0.16, 0.12), Vector3(0, 1.77, 0), _spin)
	handle("Turn the rack", Vector3(0.36, 0.5, 0.36), Vector3(0, 0.85, 0), _spin)
	handle("Turn the rack", Vector3(0.36, 0.22, 0.36), Vector3(0, 1.56, 0), _spin)


func _spin(_player: Player) -> void:
	_turn += 1
	sound("aquarium_wind", Vector3(0, 1.0, 0), -20.0, 0.5)
	create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(_drum, "rotation:y", -_turn * PI / 2.0, 0.9)
