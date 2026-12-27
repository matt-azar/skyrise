class_name Office80Food
extends Held
## Something to eat or drink with a few bites in it: a slice of bread, toast,
## Gene's sandwich, Ivy's pie, a can of soda.

const SHADES: Array[String] = ["#ecd9b0", "#e4c48c", "#cc9448", "#9c5f26", "#5a3214", "#1a120e"]
const TOASTED: Array[String] = ["Plain white bread.", "It is warm and still soft.", "Good toast.",
	"It is dark and very crisp.", "It tastes burnt at the edges.", "It is burnt."]
const SODA := "#b02820 r0.25 m0.3"

var _bits: Array[MeshInstance3D] = []
var _eaten := 0
var _line := ""
var _sound := "office80_chew"
## Sips, for a can, which shows no change.
var _sips := 0


static func bread(shade := 0) -> Office80Food:
	var slice := Office80Food.new(&"office80_bread", "Slice of bread" if shade == 0 else ("Toast" if shade < 5 else "Burnt toast"), Vector3(0.11, 0.016, 0.11))
	slice.data["shade"] = shade
	slice._line = TOASTED[shade]
	slice._sound = "office80_chew" if shade == 0 else "bite"
	for i: int in 4:
		var bit := MeshInstance3D.new()
		bit.mesh = slice_mesh(shade, i)
		bit.position.y = 0.007
		bit.rotation.x = -PI / 2.0
		slice.add_child(bit)
		slice._bits.append(bit)
	return slice._finish_food(Transform3D(Basis.from_euler(Vector3(0.95, 0.2, 0)), Vector3(0.15, -0.2, -0.38)))


## A quarter of a slice, or with 4 the whole of it, standing in x and y.
static func slice_mesh(shade: int, quarter := 4) -> ArrayMesh:
	var crust := Color(SHADES[shade]).darkened(0.35).to_html(false)
	var whole: Array[Vector2] = [Vector2(-0.046, -0.05), Vector2(0.046, -0.05), Vector2(0.048, 0.018), Vector2(0.055, 0.03), Vector2(0.05, 0.047), Vector2(0.028, 0.055), Vector2(0, 0.057), Vector2(-0.028, 0.055), Vector2(-0.05, 0.047), Vector2(-0.055, 0.03), Vector2(-0.048, 0.018)]
	var shape := PackedVector2Array(whole)
	if quarter < 4:
		var o := Vector2(-0.06 if quarter % 2 == 0 else 0.0, 0.0 if quarter < 2 else -0.06)
		shape = Geometry2D.intersect_polygons(shape, PackedVector2Array([o, o + Vector2(0.06, 0), o + Vector2(0.06, 0.06), o + Vector2(0, 0.06)]))[0]
	var inner := PackedVector2Array()
	for point: Vector2 in shape:
		inner.append(point * 0.9)
	return Office80Breaks.join([[Shapes.prism(shape, 0.0125, Blocks.material("#%s r0.9" % crust)), Transform3D.IDENTITY],
		[Shapes.prism(inner, 0.0136, Blocks.material(SHADES[shade] + " r0.95")), Transform3D.IDENTITY]])


static func sandwich() -> Office80Food:
	var food := Office80Food.new(&"office80_sandwich", "Gene's sandwich", Vector3(0.11, 0.04, 0.11))
	food._line = "Ham, cheese and mustard."
	for i: int in 4:
		var bit := MeshInstance3D.new()
		var way := Vector2(-0.027 if i % 2 == 0 else 0.027, -0.027 if i < 2 else 0.027)
		bit.mesh = Office80Breaks.join([
			[Blocks.rounded_mesh(Vector3(0.053, 0.012, 0.053), 0.003, "#e0c088 r0.9"), Office80Breaks.at(0, 0.006, 0)],
			[Blocks.box_mesh(Vector3(0.055, 0.005, 0.055), "#e08a88 r0.6"), Office80Breaks.at(0, 0.0145, 0, Vector3(0, 0.1, 0.03))],
			[Blocks.box_mesh(Vector3(0.056, 0.003, 0.054), "#f0b838 r0.5"), Office80Breaks.at(0, 0.0185, 0, Vector3(0, -0.12, 0))],
			[Blocks.box_mesh(Vector3(0.058, 0.002, 0.058), "#7ab048 r0.6"), Office80Breaks.at(0, 0.021, 0, Vector3(0.05, 0.2, -0.05))],
			[Blocks.rounded_mesh(Vector3(0.053, 0.012, 0.053), 0.003, "#e0c088 r0.9"), Office80Breaks.at(0, 0.028, 0)]])
		bit.position = Vector3(way.x, 0, way.y)
		food.add_child(bit)
		food._bits.append(bit)
	return food._finish_food(Transform3D(Basis.from_euler(Vector3(0.5, 0.5, 0)), Vector3(0.16, -0.21, -0.4)))


static func pie() -> Office80Food:
	var food := Office80Food.new(&"office80_pie", "Slice of pie", Vector3(0.11, 0.05, 0.13))
	food._line = "Apple pie, with cinnamon."
	var crust := LabTalksFood.wedge("apple")
	for i: int in 4: # From the point back to the crust.
		var near := 0.13 * i / 4.0
		var far := 0.13 * (i + 1) / 4.0
		var wedge := PackedVector2Array([Vector2(-near * 0.4, near), Vector2(near * 0.4 + 0.0001, near), Vector2(far * 0.4, far), Vector2(-far * 0.4, far)])
		var bit := MeshInstance3D.new()
		bit.mesh = _bitten(crust, 0.065 - far if i < 3 else -1.0, 0.065 - near if i > 0 else 1.0)
		var inside := MeshInstance3D.new()
		inside.mesh = Office80Breaks.join([
			[Shapes.prism(wedge, 0.02, Blocks.material("#c8842c r0.4")), Office80Breaks.at(0, 0.015, 0.063, Vector3(-PI / 2.0, 0, 0))],
			[Shapes.prism(wedge, 0.005, Blocks.material("#c89850 r0.9")), Office80Breaks.at(0, 0.0025, 0.063, Vector3(-PI / 2.0, 0, 0))]])
		bit.add_child(inside)
		food.add_child(bit)
		food._bits.append(bit)
	return food._finish_food(Transform3D(Basis.from_euler(Vector3(0.6, 0.6, 0)), Vector3(0.16, -0.21, -0.4)))


## The small parts of a slice of pie between two places along it, 1.27 times their size. Its long
## sides can't be bitten off, so what is inside has sides of its own.
static func _bitten(whole: Mesh, from: float, to: float) -> ArrayMesh:
	var made := ArrayMesh.new()
	for surface: int in whole.get_surface_count():
		var arrays := Shapes.arrays_of(whole, surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for i: int in points.size():
			points[i] *= Vector3(1.27, 1.0, 1.27)
		for i: int in range(0, order.size(), 3):
			var a := points[order[i]].z
			var b := points[order[i + 1]].z
			var c := points[order[i + 2]].z
			var middle := (a + b + c) / 3.0
			if middle >= from and middle < to and maxf(a, maxf(b, c)) - minf(a, minf(b, c)) < 0.035:
				kept.append_array(order.slice(i, i + 3))
		if kept.is_empty():
			continue
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_INDEX] = kept
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		made.surface_set_material(made.get_surface_count() - 1, whole.surface_get_material(surface))
	return made


static func can_mesh() -> ArrayMesh:
	var tin := Blocks.material("#c8cccc r0.3 m0.7")
	return Office80Breaks.join([
		[Shapes.lathe(PackedVector2Array([Vector2(0, 0.002), Vector2(0.025, 0.0), Vector2(0.032, 0.009)]), tin), Transform3D.IDENTITY],
		[Shapes.lathe(PackedVector2Array([Vector2(0.032, 0.009), Vector2(0.032, 0.108)]), Blocks.material(SODA)), Transform3D.IDENTITY],
		[Shapes.lathe(PackedVector2Array([Vector2(0.0323, 0.04), Vector2(0.0323, 0.062)]), Blocks.material("#f4ead0 r0.35")), Transform3D.IDENTITY],
		[Shapes.lathe(PackedVector2Array([Vector2(0.0323, 0.068), Vector2(0.0323, 0.073)]), Blocks.material("#f0b030 r0.35")), Transform3D.IDENTITY],
		[Shapes.lathe(PackedVector2Array([Vector2(0.032, 0.108), Vector2(0.027, 0.117), Vector2(0.0265, 0.121), Vector2(0.025, 0.117), Vector2(0, 0.117)]), tin), Transform3D.IDENTITY],
		[Blocks.rounded_mesh(Vector3(0.012, 0.0015, 0.022), 0.0007, "#d8dcdc r0.3 m0.7"), Office80Breaks.at(0, 0.1185, 0.004)]])


static func soda() -> Office80Food:
	var food := Office80Food.new(&"office80_soda", "Comet Cola", Vector3(0.065, 0.12, 0.065))
	var can := MeshInstance3D.new()
	can.mesh = can_mesh()
	food.add_child(can)
	var label := Label3D.new()
	label.text = "Comet"
	label.font = Office80Breaks.font("script")
	label.font_size = 64
	label.pixel_size = 0.022 / 64.0
	label.modulate = Color("b02820")
	label.outline_size = 0
	label.position = Vector3(0, 0.052, 0.0335)
	food.add_child(label)
	food._sips = 5
	food._sound = "slurp"
	food._line = "It is cold and very sweet."
	food._finish_food(Transform3D(Basis.from_euler(Vector3(0.15, -0.15, 0)), Vector3(0.16, -0.25, -0.4)))
	food.verb = "Open"
	return food


func _finish_food(new_pose: Transform3D) -> Office80Food:
	pose = new_pose
	mass = 0.15
	verb = "Eat"
	on_use = _bite
	return self


func _bite(player: Player) -> void:
	if verb == "Open":
		verb = "Drink"
		Sounds.play(player.camera, "office80_can", Vector3(0, -0.15, -0.35), -6.0)
		Hands.of(player).describe()
		return
	Sounds.play(player.camera, _sound, Vector3(0, -0.1, -0.2), -10.0, randf_range(0.92, 1.05))
	_eaten += 1
	if _eaten == 1:
		Captions.say(player, _line)
	if _sips > 0:
		if _eaten >= _sips:
			title = "Empty can"
			verb = ""
			mass = 0.02
			Hands.of(player).describe()
		return
	data["bitten"] = true
	_bits[_eaten - 1].hide()
	if _eaten >= _bits.size():
		Facts.put("office80.snacks_eaten", int(Facts.value("office80.snacks_eaten", 0)) + 1)
		Hands.of(player).discard()
