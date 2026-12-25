extends Prop
## Sculpted things that only stand there, such as the toys on a stall's shelves.

## The file they are in, under art/models.
@export var file := ""
## Each is [name, [x, y, z], [turn x, y, z], scale, color]. The scale can be [x, y, z] too.
## The color, if any, is laid over the thing's own.
@export var things: Array = []
## How far off they are still drawn, in meters.
@export var reach := 30.0


func _ready() -> void:
	var places: Dictionary[String, Array] = {}
	var tints: Dictionary[String, Array] = {}
	for thing: Array in things:
		var id := String(thing[0])
		if not places.has(id):
			places[id] = []
			tints[id] = []
		var turn := Vector3(thing[2][0], thing[2][1], thing[2][2]) * (PI / 180.0)
		var size := Vector3(thing[3][0], thing[3][1], thing[3][2]) if thing[3] is Array else Vector3.ONE * float(thing[3])
		places[id].append(Transform3D(Basis.from_euler(turn).scaled_local(size), Vector3(thing[1][0], thing[1][1], thing[1][2])))
		tints[id].append(Color(String(thing[4])) if thing.size() > 4 else Color.WHITE)
	for id: String in places:
		var where: Array[Transform3D] = []
		where.assign(places[id])
		var colors: Array[Color] = []
		colors.assign(tints[id])
		var made := Sculpted.crowd(file, id, where, colors)
		made.visibility_range_end = reach
		add_child(made)
