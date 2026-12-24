class_name RestCartsDishDuck
## Pressed duck: rosy slices in a fan under their sauce, two puffed potatoes and some cress,
## and a card with the duck's number.

const SAUCE_THIN := Color("8c3b26")
const SAUCE_RIGHT := Color("3c150b")
const SAUCE_BURNT := Color("160a06")


static func draw(root: Node3D, data: Dictionary) -> void:
	var left := clampf(float(data.get("left", 1.0)), 0.0, 1.0)
	slices(root, ceili(6.0 * left), Vector3(0, 0.014, 0.012))
	pool(root, float(data.get("sauce", 1.0)), left)
	for i: int in ceili(3.0 * left):
		var potato := MeshInstance3D.new()
		potato.mesh = RestCartsKit.cached("potato", func() -> Mesh: return RestCartsKit.orb(Vector3(0.042, 0.022, 0.026), RestCartsKit.food("potato"), 14))
		potato.transform = RestCartsKit.set_at(Vector3(0.052 - i * 0.021, 0.025 + 0.006 * (i % 2), -0.062 - 0.012 * (i % 2)), Vector3(8, i * 50 + 10, 6))
		root.add_child(potato)
	if left > 0.4:
		var cress := MeshInstance3D.new()
		cress.mesh = RestCartsKit.cached("cress", RestCartsKit.sprig.bind(11, 0.024))
		cress.position = Vector3(-0.045, 0.016, -0.062)
		root.add_child(cress)
	var number := int(data.get("number", 0))
	if number > 0:
		card(root, number, RestCartsKit.set_at(Vector3(0.088, 0.02, -0.055), Vector3(-20, -28, 0)), 0.05)


## The duck's own card, `wide` across, standing on its lower edge.
static func card(root: Node3D, number: int, at: Transform3D, wide: float) -> Node3D:
	var made := Node3D.new()
	made.transform = at
	root.add_child(made)
	var sheet := MeshInstance3D.new()
	sheet.mesh = Blocks.box_mesh(Vector3(wide, wide * 0.6, 0.0012), "#f3ead2 r0.8")
	sheet.position.y = wide * 0.3
	made.add_child(sheet)
	for line: Array in [["No.", 0.44, 0.11, "script"], [written(number), 0.24, 0.24, "deco"]]:
		var label := Label3D.new()
		label.text = line[0]
		label.font = Lettering.font(line[3])
		label.font_size = 64
		label.pixel_size = wide * float(line[2]) / 64.0
		label.modulate = Color("14565c")
		label.outline_size = 0
		label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		label.position = Vector3(0, wide * float(line[1]), 0.0012)
		made.add_child(label)
	return made


## 20417 as "20,417".
static func written(number: int) -> String:
	var text := str(number)
	return text if number < 1000 else text.left(-3) + "," + text.right(3)


## A fan of slices of breast.
static func slices(root: Node3D, count: int, at: Vector3) -> void:
	var one := RestCartsKit.cached("duck slice", _slice)
	for i: int in count:
		var node := MeshInstance3D.new()
		node.mesh = one
		var way := lerpf(-30.0, 30.0, i / 5.0) # Each leans on the one before it, along a curve.
		node.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-way * 0.7)) * Basis(Vector3.BACK, deg_to_rad(28.0)) * Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(sin(deg_to_rad(way)) * 0.092, 0.0085, 0.052 - cos(deg_to_rad(way)) * 0.05 + 0.012))
		root.add_child(node)


## An oval of breast, rosy inside, with its dark skin along one edge.
static func _slice() -> Mesh:
	var pink := PackedVector2Array()
	var rind := PackedVector2Array()
	for i: int in 20:
		pink.append(Vector2(cos(TAU * i / 20.0) * 0.034, sin(TAU * i / 20.0) * 0.0205))
	for i: int in 9:
		var angle := lerpf(0.12, 0.88, i / 8.0) * PI
		rind.append(Vector2(cos(angle) * 0.0365, sin(angle) * 0.0232))
	for i: int in range(8, -1, -1):
		var angle := lerpf(0.12, 0.88, i / 8.0) * PI
		rind.append(Vector2(cos(angle) * 0.0335, sin(angle) * 0.0185))
	return RestCartsKit.gather([[Shapes.prism(pink, 0.0062, RestCartsKit.food("rosy")), Vector3.ZERO], [Shapes.prism(rind, 0.0068, RestCartsKit.food("skin")), Vector3.ZERO]])


## The sauce where it was spooned: over the slices and round them. `made` is how far it was
## reduced, where 1 is right.
static func pool(root: Node3D, made: float, left := 1.0) -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = shade(made)
	paint.roughness = lerpf(0.2, 0.08, clampf(made, 0.0, 1.0))
	paint.metallic_specular = 0.7
	var thin := clampf(1.2 - made, 0.0, 1.0)
	var spots: Array[Vector4] = [Vector4(0, 0.052, 0.13, 0.05), Vector4(-0.045, 0.048, 0.06, 0.045), Vector4(0.05, 0.045, 0.055, 0.04), Vector4(0.075, 0.018, 0.02, 0.016), Vector4(-0.078, 0.014, 0.014, 0.012)]
	for i: int in spots.size():
		if float(i) / spots.size() >= left + 0.2:
			break
		var node := MeshInstance3D.new()
		node.mesh = RestCartsKit.orb(Vector3(spots[i].z * (1.0 + 0.3 * thin), 0.0075, spots[i].w * (1.0 + 0.45 * thin)), paint, 20)
		node.position = Vector3(spots[i].x, 0.0145, spots[i].y)
		root.add_child(node)
	if left > 0.3: # And a ribbon across the meat.
		var path: Array[Vector3] = [Vector3(-0.058, 0.0315, 0.034), Vector3(-0.03, 0.036, 0.024), Vector3(0.0, 0.0365, 0.022), Vector3(0.03, 0.036, 0.024), Vector3(0.058, 0.034, 0.034)]
		var ribbon := MeshInstance3D.new()
		ribbon.mesh = Shapes.tube(RestCartsKit.bend(path, 4), 0.0065, paint, 8)
		root.add_child(ribbon)


## The color of the sauce, from thin and red, through the brown it should be, to black.
static func shade(made: float) -> Color:
	return SAUCE_THIN.lerp(SAUCE_RIGHT, smoothstep(0.0, 1.0, made)).lerp(SAUCE_BURNT, smoothstep(1.15, 1.8, made))


static func taste(data: Dictionary) -> String:
	var made := float(data.get("sauce", 1.0))
	var spirit := int(data.get("cognac", 1))
	if made < 0.6:
		return "The duck is perfect. The sauce is still on its way."
	if made > 1.45:
		return "Dark, bitter and very firm. The duck forgives it."
	if spirit == 0:
		return "Deep and rosy. Something is missing, and it was cognac."
	if spirit > 2:
		return "There is some duck in this cognac."
	if float(data.get("quality", 1.0)) > 0.85:
		return "Iron, pepper, smoke and butter. You have not had better."
	return "Rich and dark. A little sooner, or a little later."
