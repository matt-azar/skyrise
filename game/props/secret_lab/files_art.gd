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
