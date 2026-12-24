extends RefCounted
## Six oysters on crushed ice, with lemon and a small sauce. See RestDish.


static func draw(root: Node3D, data: Dictionary) -> void:
	var oysters: Array = data.get("oysters", [[1, 0.0], [2, 0.0], [3, 0.0], [4, 0.0], [5, 0.0], [6, 0.0]])
	var solid := RestLarderMold.new()
	var wet := RestLarderMold.new()
	var liquor := RestLarderMold.new()
	bed(solid, 0.112)
	var left := ceili(float(data.get("left", 1.0)) * oysters.size() - 0.01)
	for i: int in oysters.size():
		var kind := int(oysters[i][0])
		var place := spot(i)
		RestLarderOyster.cup(solid, kind, place, 19)
		if i < left:
			RestLarderOyster.meat(wet, kind, place, 17)
			if float(oysters[i][1]) < 0.75:
				_liquor(liquor, kind, place * Transform3D(Basis.IDENTITY, Vector3(0, -0.0035 - 0.004 * float(oysters[i][1]), 0)))
	if bool(data.get("lemon", false)):
		for i: int in 3:
			lemon(solid, Transform3D(Basis(Vector3.UP, i * 2.1 + 0.4), Vector3(0.021, 0, 0).rotated(Vector3.UP, i * 2.1 + 0.4) + Vector3(0, 0.05, 0)))
	if bool(data.get("sauce", false)):
		solid.add(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.019, 0.014), Vector2(0.017, 0.014), Vector2(0.011, 0.004), Vector2(0, 0.004)]), null, 14), Transform3D(Basis.IDENTITY, Vector3(0, 0.054, 0)), Color("efeadd"))
		wet.add(Shapes.lathe(PackedVector2Array([Vector2(0.0145, 0), Vector2(0, 0.0004)]), null, 12), Transform3D(Basis.IDENTITY, Vector3(0, 0.063, 0)), Color("7a2036"))
	_place(root, solid.mesh(RestLarderMold.paint(0.42)))
	if not wet.is_empty():
		_place(root, wet.mesh(RestLarderMold.paint(0.12)))
	if not liquor.is_empty():
		_place(root, liquor.mesh(Blocks.material("#c4cfc6 r0.03 a0.22")))


static func taste(data: Dictionary) -> String:
	var quality := float(data.get("quality", 0.5))
	if quality > 0.85:
		return "Cold, salt, and all its water still in it. The sea, with manners."
	return "Very good. A little of the sea was lost on the way." if quality > 0.5 else "There is some shell in it. Sailors have eaten worse, and said so."


## Where the oyster with this number lies. Hinges point out.
static func spot(i: int) -> Transform3D:
	var a := TAU * i / 6.0
	return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, 0.14) * Basis.from_scale(Vector3.ONE * 0.8), Vector3(0.071, 0, 0).rotated(Vector3.UP, a) + Vector3(0, 0.054, 0))


## A low heap of crushed ice.
static func bed(mold: RestLarderMold, radius: float) -> void:
	mold.grid(8, 33, Transform3D(Basis.IDENTITY, Vector3(0, 0.012, 0)), func(i: int, j: int) -> Vector3:
			var t := 1.0 - i / 7.0
			var a := TAU * (j % 32) / 32.0
			var rough := fposmod(sin((j % 32) * 12.9 + i * 78.2) * 437.5, 1.0) if i < 7 else 0.5
			return Vector3(cos(a) * radius * t, 0.03 * (1.0 - pow(t, 4.0)) + rough * 0.009, sin(a) * radius * t),
		func(i: int, j: int) -> Color:
			return Color("d3e4ea").lerp(Color("f6fbfd"), fposmod(sin((j % 32) * 4.9 + i * 38.2) * 91.5, 1.0)))
	for i: int in 26: # Loose lumps on it.
		var a := i * 2.4
		var r := radius * sqrt((i + 1) / 28.0)
		var size := 0.009 + 0.006 * fposmod(i * 0.618, 1.0)
		mold.add(Shapes.sphere(Vector3.ONE * size, null, 4), Transform3D(Basis.from_euler(Vector3(i, i * 1.7, i * 0.6)), Vector3(cos(a) * r, 0.044 - 0.02 * pow(r / radius, 3.0), sin(a) * r)), Color("e6f2f6"))
	for i: int in 5: # Seaweed round the edge.
		var path := PackedVector3Array()
		for k: int in 5:
			var a := i * 1.26 + k * 0.16
			path.append(Vector3(cos(a) * radius * 0.98, 0.022 + 0.004 * sin(k * 2.0 + i), sin(a) * radius * 0.98))
		mold.add(Shapes.tube(path, 0.0045, null, 4), Transform3D.IDENTITY, Color("3c4a26"))


## A wedge of lemon, lying on its peel.
static func lemon(mold: RestLarderMold, place: Transform3D) -> void:
	mold.grid(5, 7, place, func(i: int, j: int) -> Vector3:
			var along := j / 6.0 * PI
			var turn := (i / 4.0 - 0.5) * 1.3
			var fat := sin(along) * 0.013 + 0.0004
			return Vector3(-cos(along) * 0.019, 0.013 - cos(turn) * fat, -sin(turn) * fat), func(_i: int, _j: int) -> Color: return Color("e9c630"))
	for side: float in [-1.0, 1.0]:
		var rows := [0, 1] if side < 0.0 else [1, 0]
		mold.grid(2, 7, place, func(i: int, j: int) -> Vector3:
				var along := j / 6.0 * PI
				var fat := (sin(along) * 0.0128 + 0.0004) * float(rows[i])
				return Vector3(-cos(along) * 0.0185, 0.013 - cos(0.65) * fat, side * sin(0.65) * fat), func(i: int, _j: int) -> Color:
				return Color("f3e07a") if rows[i] == 0 else Color("f6efc4"))


static func _liquor(mold: RestLarderMold, kind: int, place: Transform3D) -> void:
	mold.grid(2, 19, place, func(i: int, j: int) -> Vector3:
			var edge := RestLarderOyster.rim(kind, TAU * j / 18.0) * (0.86 if i == 0 else 0.0)
			return Vector3(edge.x, 0, edge.y), func(_i: int, _j: int) -> Color: return Color.WHITE)


static func _place(root: Node3D, mesh: Mesh) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(node)
