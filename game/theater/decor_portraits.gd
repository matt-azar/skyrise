class_name DecorPortraits
extends DecorWall
## Oval studio portraits in a row. On a staircase each hangs higher than the last.

## In the order they lie on the sheet, with the names the Library of Congress gives.
const FACES: Array[String] = ["Viola Dana", "Valentino", "Lillian Gish"]
const OVAL := Vector2(0.33, 0.44)

@export var faces: PackedStringArray = ["Viola Dana", "Valentino", "Lillian Gish"]
## The middle of the first one, which is on the left.
@export var height := 1.65
@export var apart := 0.56
## How much higher each hangs than the one to its left. Below 0 goes down.
@export var rise := 0.0


func _ready() -> void:
	var parts := pivot(Vector3.ZERO)
	for i: int in faces.size():
		var which := maxi(FACES.find(faces[i]), 0)
		var at := Vector3((i - (faces.size() - 1) / 2.0) * apart, height + rise * i, 0)
		_oval_frame(at, parts)
		DecorParts.plate(self, parts, at + Vector3(0, -OVAL.y / 2.0 - 0.085, 0), FACES[which], Vector2(0.23, 0.034))
		items.append({"at": at + Vector3(0, 0, 0.02), "size": OVAL, "oval": true,
				"part": Rect2(which / 3.0, 0, 1.0 / 3.0, 1)})
	DecorParts.merge(parts)
	part(DecorParts.pictures(items, DecorParts.paper("portraits", 0.3)), Vector3.ZERO)
	for item: Dictionary in items: # The plate should be in view too.
		item.at += Vector3(0, -0.04, 0)
		item.size += Vector2(0, 0.12)
	make_viewer("Look at the portraits")
	Blocks.light_from_probes(self)


func _oval_frame(at: Vector3, parts: Node3D) -> void:
	_ring([Vector2(1.17, 0), Vector2(1.17, 0.018), Vector2(1.1, 0.034), Vector2(1.03, 0.027), Vector2(0.985, 0.025), Vector2(0.985, 0.009)], at, "walnut", parts)
	_ring([Vector2(1.035, 0.025), Vector2(1.03, 0.033), Vector2(1.0, 0.034), Vector2(0.975, 0.025)], at, "brass", parts)
	for step: int in 3: # A small brass crest.
		box(Vector3(0.1 - step * 0.03, 0.02, 0.02), at + Vector3(0, OVAL.y * 0.585 + step * 0.018, 0.015), "brass", parts)


## An outline of parts of the oval's radius and meters from the wall.
func _ring(outline: Array[Vector2], at: Vector3, material: String, parts: Node3D) -> void:
	var points := PackedVector2Array()
	for point: Vector2 in outline:
		points.append(Vector2(point.x * OVAL.x / 2.0, point.y))
	part(Shapes.lathe(points, Blocks.material(material), 40, Vector2(1, OVAL.y / OVAL.x)), at, parts).rotation.x = PI / 2.0
