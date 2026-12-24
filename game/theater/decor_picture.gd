class_name DecorPicture
extends DecorWall
## One framed photograph, drawing or notice, with a brass plate.

## The sheet, its size on the wall, the plate, and what the player thinks of it.
const PICTURES: Dictionary[String, Array] = {
	"house": ["house", Vector2(0.75, 0.6), "Interior of a moving picture theater\n1909", "A picture house in 1909. All those seats, and nobody held still for the camera."],
	"canton": ["canton", Vector2(0.86, 0.541), "The American, Canton, New York\n1921", "The American, in Canton, New York. It cost seventy thousand dollars."],
	"patent": ["patent", Vector2(0.4, 0.587), "Projecting Kinetoscope\nPatented 1902", "W. Latham's projector. The loop in the film keeps it from tearing."],
	"rules": ["papers", Vector2(0.4, 0.6), "", ""],
}
const PARTS: Dictionary[String, Rect2] = {"rules": Rect2(0, 0, 0.5, 1)}

@export var picture := "house"
## The middle of the picture above the floor.
@export var height := 1.62
@export var scaled := 1.0
@export_enum("walnut", "brass", "black") var frame := "walnut"
@export var picture_lamp := true


func _ready() -> void:
	var about: Array = PICTURES.get(picture, PICTURES.house)
	var size: Vector2 = Vector2(about[1]) * scaled
	var middle := Vector3(0, height, 0)
	var parts := pivot(Vector3.ZERO)
	var wood: String = {"walnut": "walnut", "brass": "brass", "black": "#17100d r0.3"}[frame]
	DecorParts.frame(self, parts, middle, size, 0.032 if frame == "brass" else 0.05, wood, "brass" if frame != "brass" else "#4a0c12 r0.35")
	var edge := 0.032 if frame == "brass" else 0.05
	if picture_lamp:
		DecorParts.lamp(self, parts, middle + Vector3(0, size.y / 2.0 + edge, 0), size.x * 0.5)
	var bottom := height - size.y / 2.0 - edge
	if not String(about[2]).is_empty():
		DecorParts.plate(self, parts, Vector3(0, bottom - 0.045, 0), about[2], Vector2(0.27, 0.052))
		bottom -= 0.07
	DecorParts.merge(parts)
	var place: Dictionary = {"at": middle + Vector3(0, 0, 0.03), "size": size, "part": PARTS.get(picture, Rect2(0, 0, 1, 1))}
	part(DecorParts.pictures([place] as Array[Dictionary], DecorParts.paper(about[0], 0.42 if picture_lamp else 0.16)), Vector3.ZERO)
	var top := height + size.y / 2.0
	items = [{"at": Vector3(0, (top + bottom) / 2.0, 0.03), "size": Vector2(size.x, top - bottom), "says": about[3]}]
	make_viewer("Read the rules" if picture == "rules" else "Look closer")
	Blocks.light_from_probes(self)
