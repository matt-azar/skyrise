extends Prop
## An old diving dress on a stand. The helmet can be knocked on.

const HEAD := Vector3(0, 1.79, 0)


## A limb of canvas with creases: more rings than it was given, swelling and
## pinching where the cloth gathers, at `folds` (shares of the way along).
static func _creased(cloth: ShopMesh, path: Array[Vector3], radii: Array[Vector2], color: Color, sides: int,
		side: Vector3, seam: Color, folds: Array[float]) -> void:
	const PIECES := 5
	var points: Array[Vector3] = []
	var rings: Array[Vector2] = []
	var steps := (path.size() - 1) * PIECES
	for i: int in steps + 1:
		var k := mini(i / PIECES, path.size() - 2)
		var t := float(i - k * PIECES) / PIECES
		var share := float(i) / steps
		var swell := 1.0
		for fold: float in folds:
			var near := (share - fold) / 0.075
			if absf(near) < 1.0:
				swell += 0.11 * sin(near * TAU) * (1.0 - absf(near))
		points.append(path[k].lerp(path[k + 1], t))
		rings.append(radii[k].lerp(radii[k + 1], t) * swell)
	cloth.limb(points, rings, color, sides, side, seam)


func _ready() -> void:
	var cloth := ShopMesh.new()
	var tan := Color("ffffff")
	var worn := Color("c4b49a")
	_creased(cloth, [Vector3(0, 0.88, 0), Vector3(0, 0.98, 0), Vector3(0, 1.1, 0.005), Vector3(0, 1.28, 0.012), Vector3(0, 1.45, 0.0), Vector3(0, 1.56, -0.005)], [Vector2(0.17, 0.13), Vector2(0.21, 0.155), Vector2(0.2, 0.15), Vector2(0.235, 0.165), Vector2(0.225, 0.15), Vector2(0.14, 0.12)], worn, 18, Vector3.RIGHT, tan, [0.3, 0.44, 0.56])
	for side: float in [-1.0, 1.0]:
		var leg: Array[Vector3] = [Vector3(side * 0.09, 0.95, 0), Vector3(side * 0.115, 0.8, 0.01), Vector3(side * 0.13, 0.62, 0.025), Vector3(side * 0.135, 0.55, 0.03), Vector3(side * 0.14, 0.38, 0.01), Vector3(side * 0.145, 0.27, 0.0)]
		_creased(cloth, leg, [Vector2(0.105, 0.12), Vector2(0.122, 0.13), Vector2(0.1, 0.105), Vector2(0.114, 0.12), Vector2(0.108, 0.115), Vector2(0.078, 0.084)], tan, 13, Vector3.RIGHT, worn, [0.2, 0.4, 0.52, 0.86])
		var arm: Array[Vector3] = [Vector3(side * 0.19, 1.47, 0), Vector3(side * 0.28, 1.36, 0.01), Vector3(side * 0.33, 1.2, 0.035), Vector3(side * 0.34, 1.12, 0.055), Vector3(side * 0.34, 0.98, 0.1), Vector3(side * 0.335, 0.92, 0.12)]
		_creased(cloth, arm, [Vector2(0.08, 0.09), Vector2(0.078, 0.085), Vector2(0.066, 0.07), Vector2(0.072, 0.074), Vector2(0.06, 0.062), Vector2(0.046, 0.048)], tan, 12, Vector3(0, 0, 1), worn, [0.18, 0.46, 0.6, 0.84])
		for y: float in [0.6, 0.42]: # Creases.
			cloth.limb([Vector3(side * 0.05, y + 0.02, 0.09), Vector3(side * 0.13, y, 0.122), Vector3(side * 0.21, y + 0.02, 0.07)], [Vector2(0.004, 0.004), Vector2(0.013, 0.012), Vector2(0.004, 0.004)] as Array[Vector2], worn, 6)
	part(cloth.commit(Blocks.material("aq_shop_canvas")), Vector3.ZERO)
	var soft := ShopMesh.new()
	var rubber := Color("3a2a20")
	for side: float in [-1.0, 1.0]:
		var hand := Vector3(side * 0.332, 0.9, 0.128)
		soft.limb([hand + Vector3(0, 0.03, -0.01), hand, hand + Vector3(0, -0.05, 0.015), hand + Vector3(0, -0.09, 0.025)], [Vector2(0.05, 0.052), Vector2(0.044, 0.046), Vector2(0.046, 0.03), Vector2(0.03, 0.02)] as Array[Vector2], rubber, 10, Vector3(0, 0, 1))
		for i: int in 3:
			soft.limb([hand + Vector3(0, -0.075, -0.01 + i * 0.024), hand + Vector3(side * -0.008, -0.12, -0.004 + i * 0.026), hand + Vector3(side * -0.022, -0.15, 0.002 + i * 0.024)], [Vector2.ONE * 0.016, Vector2.ONE * 0.0145, Vector2.ONE * 0.009] as Array[Vector2], rubber, 7)
		soft.limb([hand + Vector3(side * -0.01, -0.03, 0.04), hand + Vector3(side * -0.03, -0.07, 0.065), hand + Vector3(side * -0.035, -0.09, 0.066)], [Vector2.ONE * 0.017, Vector2.ONE * 0.014, Vector2.ONE * 0.008] as Array[Vector2], rubber, 7)
		# Boots: leather, brass caps, lead soles.
		soft.limb([Vector3(side * 0.145, 0.32, -0.005), Vector3(side * 0.147, 0.22, -0.01), Vector3(side * 0.15, 0.19, 0.0)], [Vector2(0.078, 0.082), Vector2(0.072, 0.08), Vector2(0.07, 0.1)] as Array[Vector2], Color("4a2c1a"), 12, Vector3.RIGHT)
		soft.limb([Vector3(side * 0.15, 0.185, -0.1), Vector3(side * 0.15, 0.195, -0.06), Vector3(side * 0.153, 0.195, 0.06), Vector3(side * 0.158, 0.18, 0.15), Vector3(side * 0.16, 0.172, 0.19)], [Vector2(0.05, 0.03), Vector2(0.07, 0.05), Vector2(0.072, 0.05), Vector2(0.07, 0.036), Vector2(0.03, 0.02)] as Array[Vector2], Color("4a2c1a"), 12, Vector3.RIGHT)
		soft.add(Blocks.rounded_mesh(Vector3(0.155, 0.035, 0.32), 0.012, "trim"), ShopKit.place(Vector3(side * 0.153, 0.138, 0.045), Vector3(0, side * 0.03, 0)), Color("6a6a66"))
		for y: float in [0.235, 0.3]:
			soft.block(Vector3(0.165, 0.018, 0.17), Vector3(side * 0.147, y, -0.007), Color("2a1810"))
	soft.limb([Vector3(0, 1.0, 0), Vector3(0, 1.045, 0)], [Vector2(0.222, 0.165), Vector2(0.222, 0.165)] as Array[Vector2], Color("4a2c1a"), 20, Vector3.RIGHT)
	for i: int in 5: # Lead weights on the belt.
		var angle := (i - 2) * 0.52
		soft.add(Blocks.rounded_mesh(Vector3(0.082, 0.1, 0.035), 0.012, "trim"), ShopKit.place(Vector3(sin(angle) * 0.228, 1.0, cos(angle) * 0.172), Vector3(0, angle, 0)), Color("77776f"))
	soft.ball(Vector3(0.2, 0.22, 0.2), HEAD + Vector3(0, 0.0, 0.0), Color("060a0c"), Vector3.ZERO, 12) # Dark behind the glass.
	soft.rod([HEAD + Vector3(-0.1, 0.05, -0.13), HEAD + Vector3(-0.2, 0.06, -0.24), HEAD + Vector3(-0.3, -0.25, -0.22), HEAD + Vector3(-0.34, -0.9, -0.12), HEAD + Vector3(-0.32, -1.5, -0.08), HEAD + Vector3(-0.18, -1.66, -0.22), HEAD + Vector3(0.1, -1.66, -0.28), HEAD + Vector3(0.28, -1.655, -0.12)], 0.016, Color("5a2a1c"), 8)
	part(soft.commit(ShopMesh.finish(0.5)), Vector3.ZERO)
	_build_helmet()
	handle("Knock on the helmet", Vector3(0.36, 0.42, 0.36), HEAD, _knock)


func _build_helmet() -> void:
	var metal := ShopMesh.new()
	var copper := Color("c07a4a")
	var brass := Color("d9a45a")
	metal.turned([Vector2(0.115, -0.13), Vector2(0.135, -0.1), Vector2(0.15, -0.05), Vector2(0.155, 0.0), Vector2(0.148, 0.055), Vector2(0.125, 0.105), Vector2(0.085, 0.142), Vector2(0.04, 0.16), Vector2(0, 0.164)], HEAD, copper, 30)
	metal.turned([Vector2(0.128, -0.15), Vector2(0.142, -0.145), Vector2(0.142, -0.115), Vector2(0.13, -0.11)], HEAD, brass, 30)
	# Breastplate, wider than it is deep, with bolts.
	var plate: Array[Vector2] = [Vector2(0.235, -0.3), Vector2(0.24, -0.285), Vector2(0.232, -0.26), Vector2(0.19, -0.205), Vector2(0.135, -0.17), Vector2(0.128, -0.14)]
	metal.add(Shapes.lathe(PackedVector2Array(plate), null, 30, Vector2(1.0, 0.8)), Transform3D(Basis.IDENTITY, HEAD), copper)
	for i: int in 12:
		var angle := TAU * (i + 0.5) / 12.0
		metal.turned([Vector2(0.011, 0), Vector2(0.011, 0.012), Vector2(0.005, 0.014), Vector2(0.005, 0.024), Vector2(0, 0.026)], HEAD + Vector3(sin(angle) * 0.215, -0.262, cos(angle) * 0.172), brass, 6)
	# Three windows, each with a grille.
	for window: Array in [[0.0, 0.0, 0.062], [1.42, 0.02, 0.05], [-1.42, 0.02, 0.05]]:
		var out := Basis(Vector3.UP, float(window[0])) * Basis(Vector3.RIGHT, -0.05)
		var size := float(window[2])
		var at := HEAD + out * Vector3(0, float(window[1]), 0.146)
		var frame := Transform3D(out * Basis(Vector3.RIGHT, PI / 2.0), at)
		metal.add(Shapes.lathe(PackedVector2Array([Vector2(size * 1.25, 0), Vector2(size * 1.25, 0.03), Vector2(size * 1.16, 0.038), Vector2(size, 0.036), Vector2(size, 0.012)]), null, 24), frame, brass)
		metal.add(Shapes.lathe(PackedVector2Array([Vector2(size, 0.014), Vector2(0, 0.02)]), null, 20), frame, Color("0a1416"))
		for i: int in 3:
			var x := (i - 1) * size * 0.55
			var tall := sqrt(maxf(size * size - x * x, 0.0))
			metal.rod([at + out * Vector3(x, -tall, 0.034), at + out * Vector3(x, 0, 0.044), at + out * Vector3(x, tall, 0.034)], 0.0035, brass, 5)
		metal.rod([at + out * Vector3(-size, 0, 0.034), at + out * Vector3(0, 0, 0.046), at + out * Vector3(size, 0, 0.034)], 0.0035, brass, 5)
	metal.turned([Vector2(0.022, 0), Vector2(0.022, 0.03), Vector2(0.03, 0.03), Vector2(0.03, 0.045), Vector2(0, 0.05)], HEAD + Vector3(0.1, 0.06, -0.09), brass, 12, Vector3(-0.9, 0.8, 0))
	metal.turned([Vector2(0.02, 0), Vector2(0.02, 0.03), Vector2(0.026, 0.03), Vector2(0.026, 0.045), Vector2(0, 0.05)], HEAD + Vector3(-0.09, 0.05, -0.1), brass, 12, Vector3(-1.2, -0.6, 0))
	metal.rod([HEAD + Vector3(0, 0.155, -0.04), HEAD + Vector3(0, 0.185, -0.03), HEAD + Vector3(0, 0.185, 0.03), HEAD + Vector3(0, 0.155, 0.04)], 0.007, brass, 7)
	part(metal.commit(ShopMesh.finish(0.3, 1.0)), Vector3.ZERO)


func _knock(_player: Player) -> void:
	sound("aquarium_helmet_knock", HEAD, -3.0)
