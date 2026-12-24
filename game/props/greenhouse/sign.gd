extends Prop
## An enamel sign: cream letters on green, in three forms.
##
##   greenhouse_sign_wall     The origin is on the wall, behind the sign's middle.
##   greenhouse_sign_hanging  The origin is on the ceiling. Both sides read.
##   greenhouse_sign_stake    The origin is on the ground. A label for a plant.
##
## The plate grows to fit its words. Put "\n" in `text` for more lines.

@export var text := "FERNS"
@export var small := ""
## "left", "right", "up" or "down" adds an arrow.
@export var arrow := ""
## How far a hanging sign hangs, or how tall a stake stands.
@export var length := 0.45
## Letter height in meters, or 0 for the usual one.
@export var letters := 0.0


func _ready() -> void:
	var form := Ironwork.kind_of(self).get_slice("_", 2)
	var stake := form == "stake"
	var tall := letters if letters > 0.0 else (0.021 if stake else 0.075)
	var lines := text.split("\n")
	var wide := 0.0
	for line: String in lines:
		wide = maxf(wide, _width(line, "serif_bold", tall))
	var tiny := tall * (0.62 if stake else 0.42)
	for line: String in small.split("\n"):
		wide = maxf(wide, _width(line, "serif", tiny))
	var small_lines := 0 if small.is_empty() else small.split("\n").size()
	var side := tall * 1.3 if arrow in ["left", "right"] else 0.0
	var top := tall * 1.05 if arrow in ["up", "down"] else 0.0
	var size := Vector2(maxf(wide + tall * 1.7 + side * 1.2, tall * 3.4), tall * (1.12 * lines.size() + 0.85) + tiny * 1.25 * small_lines + top)
	var plate := pivot(Vector3.ZERO)
	var deep := 0.004 if stake else 0.014
	if stake:
		plate.position = Vector3(0, length, 0.012)
		plate.rotation.x = deg_to_rad(-38)
	elif form == "hanging":
		plate.position = Vector3(0, -length - size.y / 2.0, 0)
	else:
		plate.position = Vector3(0, 0, deep / 2.0 + 0.004)
	var pieces: Array[Array] = [[Ironwork.box(Vector3(size.x, size.y, deep), deep * 0.3, Ironwork.LABEL), Vector3.ZERO]]
	var border := tall * 0.09
	for face: float in ([1.0, -1.0] if form == "hanging" else [1.0]):
		var z := face * (deep / 2.0 + 0.0002)
		for edge: float in [-1.0, 1.0]:
			pieces.append([Ironwork.box(Vector3(size.x - tall * 0.36, border, 0.0006), 0.0, Ironwork.ENAMEL), Vector3(0, edge * (size.y / 2.0 - tall * 0.2), z)])
			pieces.append([Ironwork.box(Vector3(border, size.y - tall * 0.36, 0.0006), 0.0, Ironwork.ENAMEL), Vector3(edge * (size.x / 2.0 - tall * 0.2), 0, z)])
		if not arrow.is_empty():
			pieces.append(_arrow(size, tall, z, face))
		_write(plate, lines, face, z, tall, tiny, size, side, top)
	match form:
		"stake":
			pieces.append([Ironwork.rod(Vector3(0, 0, -0.004), Vector3(0, -length / cos(deg_to_rad(38)), -0.004), 0.004, Ironwork.IRON, 6),
					Transform3D(Basis(Vector3.RIGHT, deg_to_rad(38)), Vector3.ZERO)])
		"hanging":
			for edge: float in [-1.0, 1.0]:
				var x := edge * size.x * 0.4
				pieces.append([Ironwork.rod(Vector3(x, size.y / 2.0 - 0.005, 0), Vector3(x, size.y / 2.0 + length, 0), 0.0045, Ironwork.IRON, 6), Vector3.ZERO])
				pieces.append([Shapes.sphere(Vector3(0.024, 0.018, 0.024), Blocks.material(Ironwork.IRON), 8), Vector3(x, size.y / 2.0, 0)])
				pieces.append([Ironwork.spun([Vector2(0, -0.014), Vector2(0.026, -0.01), Vector2(0.03, 0)], Ironwork.IRON, 12), Vector3(x, size.y / 2.0 + length, 0)])
		_:
			for edge: float in [-1.0, 1.0]:
				pieces.append([Shapes.sphere(Vector3(0.014, 0.014, 0.008), Blocks.material(Ironwork.BRASS), 8), Vector3(edge * (size.x / 2.0 - tall * 0.42), size.y / 2.0 - tall * 0.42, deep / 2.0)])
	part(Ironwork.join(pieces), Vector3.ZERO, plate)


func _write(plate: Node3D, lines: PackedStringArray, face: float, z: float, tall: float, tiny: float, size: Vector2, side: float, top: float) -> void:
	var turned := pivot(Vector3.ZERO, plate)
	turned.rotation.y = 0.0 if face > 0.0 else PI
	var x := 0.0
	if side > 0.0:
		x = side * 0.6 * (1.0 if arrow == "left" else -1.0) # The same end of the sign from both sides.
		x *= face
	var y := size.y / 2.0 - tall * 0.95 - (top if arrow == "up" else 0.0)
	for line: String in lines:
		words(line, tall, Vector3(x, y, absf(z) + 0.0006), Ironwork.CREAM, "serif_bold", turned).shaded = true
		y -= tall * 1.12
	y += tall * 1.12 - tall * 0.56 - tiny * 0.75
	if not small.is_empty():
		for line: String in small.split("\n"):
			words(line, tiny, Vector3(x, y, absf(z) + 0.0006), Ironwork.CREAM, "serif", turned).shaded = true
			y -= tiny * 1.25


func _arrow(size: Vector2, tall: float, z: float, face: float) -> Array:
	var way := {"left": 180.0, "right": 0.0, "up": 90.0, "down": -90.0}
	var outline := PackedVector2Array([Vector2(-0.5, -0.08), Vector2(0.05, -0.08), Vector2(0.05, -0.32), Vector2(0.5, 0), Vector2(0.05, 0.32), Vector2(0.05, 0.08), Vector2(-0.5, 0.08)])
	for i: int in outline.size():
		outline[i] *= tall * 0.95
	var at := Vector3(0, 0, z)
	match arrow:
		"left": at.x = -size.x / 2.0 + tall * 1.05
		"right": at.x = size.x / 2.0 - tall * 1.05
		"up": at.y = size.y / 2.0 - tall * 0.92
		"down": at.y = -size.y / 2.0 + tall * 0.92
	return [Shapes.prism(outline, 0.0008, Blocks.material(Ironwork.ENAMEL)), Transform3D(Basis(Vector3.BACK, deg_to_rad(way.get(arrow, 0.0))), at + Vector3(0, 0, face * 0.0002))]


static func _width(line: String, font: String, tall: float) -> float:
	return Lettering.font(font).get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x / 64.0 * tall
