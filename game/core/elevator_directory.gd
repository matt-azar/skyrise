class_name ElevatorDirectory
extends Prop
## An enamel plate in the elevator with the building in section and what is on
## each floor, from data/building.json. Faces +Z. A lamp shows where the cab is.
## A floor's name appears once the player has been there.

const SIZE := Vector2(0.68, 1.24)
const BRASS := "#cfa65c r0.34 m0.5"
const FIELD := "#10231e r0.85"
const TOWER_X := -0.215
const FOOT := -0.53
const TOP := 0.455

var _lamp: MeshInstance3D
var _floors: Array[Dictionary] = [] # Lowest first. Each has id, from and to.
var _names: Label3D
var _lowest := 1
var _highest := 1


func _ready() -> void:
	var stops := Building.stops()
	_lowest = mini(1, int(stops[0].level))
	_highest = int(stops[-1].level)
	var made := ArtMesh.new()
	made.block(Vector3(0, 0, 0.004), Vector3(SIZE.x, SIZE.y, 0.008), FIELD)
	made.frame("brass", SIZE)
	made.border(SIZE / 2.0 - Vector2.ONE * 0.022, SIZE / 2.0 - Vector2.ONE * 0.019, 0.0084, 0.0084, BRASS)
	# The tower, narrower with every setback, and its mast.
	var steps: Array[Vector2] = [Vector2(0.0, 0.2), Vector2(0.38, 0.165), Vector2(0.66, 0.13), Vector2(0.86, 0.09), Vector2(1.0, 0.0)]
	for i: int in steps.size() - 1:
		var low := lerpf(FOOT, TOP, steps[i].x)
		var high := lerpf(FOOT, TOP, steps[i + 1].x) + (0.012 if i == steps.size() - 2 else 0.0)
		made.block(Vector3(TOWER_X, (low + high) / 2.0, 0.009), Vector3(steps[i].y + 0.008, high - low + 0.004, 0.002), BRASS)
		made.block(Vector3(TOWER_X, (low + high) / 2.0, 0.01), Vector3(steps[i].y, high - low - 0.002, 0.002), "#1b352e r0.4")
	made.block(Vector3(TOWER_X, TOP + 0.05, 0.009), Vector3(0.004, 0.08, 0.002), BRASS)
	made.block(Vector3(TOWER_X, _height(0.5) - 0.002, 0.0125), Vector3(0.26, 0.004, 0.002), BRASS)
	for stop: Dictionary in stops:
		if _floors.is_empty() or _floors[-1].id != stop.floor:
			_floors.append({"id": stop.floor, "from": stop, "to": stop})
		_floors[-1].to = stop
	var step := minf(0.052, (TOP - FOOT + 0.05) / maxi(_floors.size() - 1, 1))
	var lift := (FOOT + TOP) / 2.0 - step * (_floors.size() - 1) / 2.0
	var numbers := PackedStringArray()
	for i: int in _floors.size():
		var about := _floors[i]
		var low := _height(int(about.from.level) - 0.5)
		var high := _height(int(about.to.level) + 0.5)
		var middle := (low + high) / 2.0
		var wide := 0.2
		for part_step: Vector2 in steps:
			if middle >= lerpf(FOOT, TOP, part_step.x) and part_step.y > 0.0:
				wide = part_step.y
		made.block(Vector3(TOWER_X, middle, 0.0115), Vector3(wide - 0.012, maxf(high - low - 0.002, 0.007), 0.002), "#e2bd74 r0.3 m0.45")
		# A line from the band to its row in the list.
		var row := lift + i * step
		var from := Vector3(TOWER_X + wide / 2.0, middle, 0.0095)
		var elbow := Vector3(TOWER_X + 0.15, row, 0.0095)
		var along := elbow - from
		made.block((from + elbow) / 2.0, Vector3(along.length(), 0.0016, 0.001), BRASS, Basis(Vector3.BACK, atan2(along.y, along.x)))
		var first := String(about.from.label)
		numbers.insert(0, first if about.from == about.to else "%s–%s" % [first, about.to.label])
	var plate := part(made.finish(ArtMesh.material("pins", 0.25)), Vector3.ZERO)
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	words("SKYRISE", 0.056, Vector3(0.11, SIZE.y / 2.0 - 0.066, 0.0095), Color("#e2bd74"), "deco").visibility_range_end = 6.0
	var middle_row := (FOOT + TOP) / 2.0
	_column(numbers, step, Vector3(TOWER_X + 0.246, middle_row, 0.0095), HORIZONTAL_ALIGNMENT_RIGHT, Color("#e2bd74"))
	_names = _column(PackedStringArray(), step, Vector3(TOWER_X + 0.262, middle_row, 0.0095), HORIZONTAL_ALIGNMENT_LEFT, Color("#efe4cc"))
	Visited.whenever(self, _show_names)
	_lamp = part(Shapes.sphere(Vector3(0.017, 0.017, 0.008), Blocks.material("#ff9a3c g3")), Vector3(TOWER_X, FOOT, 0.0135))


## Moves the lamp to where the cab is.
func show_level(level: int) -> void:
	if _lamp != null:
		_lamp.position.y = _height(level)


func _show_names() -> void:
	var called: Dictionary = Building.data().get("directory", {})
	var names := PackedStringArray()
	for about: Dictionary in _floors:
		names.insert(0, String(called.get(about.id, about.from.name)) if Visited.has_floor(about.id) else Visited.UNKNOWN)
	_names.text = "\n".join(names)


func _height(level: float) -> float:
	return lerpf(FOOT, TOP, (level - _lowest + 0.5) / (_highest - _lowest + 1.0))


func _column(lines: PackedStringArray, step: float, at: Vector3, side: HorizontalAlignment, color: Color) -> Label3D:
	var label := words("\n".join(lines), 0.0245, at, color, "sign")
	label.horizontal_alignment = side
	label.line_spacing = step / label.pixel_size - Lettering.font("sign").get_height(label.font_size)
	label.visibility_range_end = 4.0
	return label
