extends Prop
## A plan chest: a harbor chart on top, and four drawers of drawings.

const LABELS: Array[String] = ["THE WELL", "SPECIMENS", "PIPES", "BELOW"]

var _drawers: Array[ShopDrawer] = []


func _ready() -> void:
	remember()
	PictureDocument.place(self, ShopKit.SHOP + "chart_harbor", ShopKit.place(Vector3(-0.08, 0.907, 0.1), Vector3(0, 0.07, 0)))
	for i: int in 4:
		var drawer := ShopDrawer.new(self, Vector3(1.2, 0.17, 0.66), Vector3(0, 0.77 - i * 0.183, 0.385), 0.46, "#3a2a1c r0.8", LABELS[i], "drawer" if i < 3 else "bottom drawer")
		match i:
			0:
				PictureDocument.place(drawer.tray, ShopKit.SHOP + "chart_well", ShopKit.place(Vector3(0.05, 0.004, 0.06), Vector3(0, PI / 2.0 - 0.06, 0)))
			1:
				PictureDocument.place(drawer.tray, ShopKit.SHOP + "ledger", ShopKit.place(Vector3(-0.2, 0.004, 0.1), Vector3(0, 0.1, 0)))
				var loose := ShopMesh.new()
				for j: int in 4:
					loose.block(Vector3(0.3, 0.001, 0.4), Vector3(0.28 + 0.01 * j, 0.003 + j * 0.0012, 0.06), Color("e6dcc0").darkened(0.05 * j), Vector3(0, 0.05 * j - 0.08, 0))
				part(loose.commit(ShopMesh.finish(0.85)), Vector3.ZERO, drawer.tray)
			2:
				var rolls := ShopMesh.new()
				for j: int in 5:
					rolls.rod([Vector3(-0.5, 0.03, -0.14 + j * 0.09), Vector3(0.42 - 0.07 * (j % 3), 0.03, -0.13 + j * 0.092)], 0.024, [Color("e2d6b4"), Color("4a6f94"), Color("d8cba0")][j % 3], 12)
				part(rolls.commit(ShopMesh.finish(0.85)), Vector3.ZERO, drawer.tray)
			3: # Dark all the way down.
				var hole := box(Vector3(1.12, 0.002, 0.6), Vector3(0, 0.002, 0), "#000000 r1.0", drawer.tray)
				hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				handle("Reach in", Vector3(1.1, 0.1, 0.5), Vector3(0, 0.05, 0.05), func(_player: Player) -> void:
					Captions.say(self, "You cannot find the bottom.")
					sound("aquarium_drip", Vector3(0, -2, 0.4), -10.0, 0.6), drawer.tray)
		drawer.slide(false, true)
		_drawers.append(drawer)
	ShopKit.hide_far(self)


func capture() -> Variant:
	return _drawers.map(func(drawer: ShopDrawer) -> bool: return drawer.is_open)


func restore(state: Variant) -> void:
	var open: Array = state
	for i: int in mini(open.size(), _drawers.size()):
		_drawers[i].slide(bool(open[i]), true)
