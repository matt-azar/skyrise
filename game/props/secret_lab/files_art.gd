class_name LabFilesArt
extends BowlingAssembly
## An assembly whose lettering is drawn as labels, since small print cut from triangles
## costs more than the thing it is on. `LabFilesKit.letters` puts the labels on.

var _lines: Array[Array] = []


func text(line: String, height: float, at: Vector3, material: String, font := "sign", turn := Vector3.ZERO) -> void:
	_lines.append([line, height, at, Color(material.get_slice(" ", 0)), font, turn])


func build() -> ArrayMesh:
	var made := super()
	if not _lines.is_empty():
		made.set_meta(&"lines", _lines)
	return made


# Small parts are plainer than they are asked to be, which nobody can see.


func rounded(size: Vector3, radius: float, at: Vector3, material: String, turn := Vector3.ZERO) -> void:
	if radius <= 0.006:
		box(size, at, material, turn)
	else:
		super(size, radius, at, material, turn)


func cylinder(radius: float, height: float, at: Vector3, material: String, turn := Vector3.ZERO, sides := 20) -> void:
	super(radius, height, at, material, turn, _enough(radius, sides))


func ball(size: Vector3, at: Vector3, material: String, turn := Vector3.ZERO, sides := 14) -> void:
	super(size, at, material, turn, _enough(size[size.max_axis_index()] / 2.0, sides))


func lathe(outline: Array[Vector2], at: Vector3, material: String, turn := Vector3.ZERO, sides := 18) -> void:
	var wide := 0.0
	for point: Vector2 in outline:
		wide = maxf(wide, point.x)
	super(outline, at, material, turn, _enough(wide, sides))


func tube(path: Array[Vector3], radius: float, material: String, sides := 8) -> void:
	super(path, radius, material, mini(sides, 5 if radius < 0.006 else 8))


static func _enough(radius: float, sides: int) -> int:
	return mini(sides, 6 if radius < 0.007 else 10 if radius < 0.018 else 14 if radius < 0.04 else 20 if radius < 0.08 else 28)
