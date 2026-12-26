class_name ElevatorDirectory
extends Prop
## An enamel plate in the elevator with the building in section and what is on
## each floor, from data/building.json. Faces +Z. A lamp shows where the cab is.
## A floor is dim until the player has been there, and then its name appears. The
## three parts of the finale are floors here.

const SIZE := Vector2(0.68, 1.24)
const BRASS := "#cfa65c r0.34 m0.5"
const FIELD := "#10231e r0.85"
const BAND := "#e2bd74 r0.3 m0.45"
const DIM_BAND := "#5f5a3e r0.6"
const NUMBER := Color("#e2bd74")
const NAME := Color("#efe4cc")
const DIM := Color("#7d7a5c")
const TOWER_X := -0.215
const FOOT := -0.53
const TOP := 0.455
const SHAFT := 0.11 # In proportion: the tower is 40 m wide and about 325 m tall.
const BLANK := " " # An empty row would have no height.
const CELLARS := 0.18 # The basement is wider than the tower, but not drawn to scale.

var _lamp: MeshInstance3D
var _floors: Array[Dictionary] = [] # Lowest first. Each has id, from and to.
var _bands: MeshInstance3D
var _columns: Array[Label3D] = [] # Numbers, names, and both again for floors not visited.
var _lowest := 1
var _highest := 1


func _ready() -> void:
	var stops := Building.levels()
	_lowest = mini(1, int(stops[0].level))
	_highest = int(stops[-1].level)
	var made := ArtMesh.new()
	made.block(Vector3(0, 0, 0.004), Vector3(SIZE.x, SIZE.y, 0.008), FIELD)
	made.frame("brass", SIZE)
	made.border(SIZE / 2.0 - Vector2.ONE * 0.022, SIZE / 2.0 - Vector2.ONE * 0.019, 0.0084, 0.0084, BRASS)
	# The tower runs straight up from the street. Its crown steps in to the mast.
	var street := _height(0.5) if _lowest < 1 else FOOT
	if _lowest < 1:
		_outline(made, CELLARS, FOOT, street)
	_outline(made, SHAFT, street, TOP + 0.006)
	_outline(made, SHAFT * 0.68, TOP + 0.01, TOP + 0.024)
	_outline(made, SHAFT * 0.36, TOP + 0.028, TOP + 0.042)
	made.block(Vector3(TOWER_X, TOP + 0.08, 0.009), Vector3(0.004, 0.076, 0.002), BRASS)
	made.block(Vector3(TOWER_X, street - 0.002, 0.0125), Vector3(CELLARS + 0.02, 0.004, 0.002), BRASS)
	for stop: Dictionary in stops:
		var realm := Finale.realm_of(int(stop.level)) if Building.with_finale else ""
		var id := realm if realm != "" else String(stop.floor)
		if _floors.is_empty() or _floors[-1].id != id:
			_floors.append({"id": id, "from": stop, "to": stop, "name": realm.capitalize()})
		_floors[-1].to = stop
	var step := minf(0.052, (TOP - FOOT + 0.05) / maxi(_floors.size() - 1, 1))
	var lift := (FOOT + TOP) / 2.0 - step * (_floors.size() - 1) / 2.0
	for i: int in _floors.size():
		var about := _floors[i]
		var low := _height(int(about.from.level) - 0.5)
		var high := _height(int(about.to.level) + 0.5)
		var middle := (low + high) / 2.0
		var wide := SHAFT if middle > street else CELLARS
		about["at"] = Vector3(TOWER_X, middle, 0.0115)
		about["size"] = Vector3(wide - 0.012, maxf(high - low - 0.002, 0.007), 0.002)
		# A line from the band to its row in the list.
		var row := lift + i * step
		var from := Vector3(TOWER_X + wide / 2.0, middle, 0.0095)
		var elbow := Vector3(TOWER_X + 0.15, row, 0.0095)
		var along := elbow - from
		made.block((from + elbow) / 2.0, Vector3(along.length(), 0.0016, 0.001), BRASS, Basis(Vector3.BACK, atan2(along.y, along.x)))
		var first := String(about.from.label)
		about["numbers"] = first if about.from == about.to else "%s–%s" % [first, about.to.label]
	var plate := part(made.finish(ArtMesh.material("pins", 0.25)), Vector3.ZERO)
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	words("SKYRISE", 0.056, Vector3(0.11, SIZE.y / 2.0 - 0.066, 0.0095), Color("#e2bd74"), "deco").visibility_range_end = 6.0
	var middle_row := (FOOT + TOP) / 2.0
	for dim: bool in [false, true]:
		_columns.append(_column(step, Vector3(TOWER_X + 0.246, middle_row, 0.0095), HORIZONTAL_ALIGNMENT_RIGHT, DIM if dim else NUMBER))
		_columns.append(_column(step, Vector3(TOWER_X + 0.262, middle_row, 0.0095), HORIZONTAL_ALIGNMENT_LEFT, DIM if dim else NAME))
	_bands = part(null, Vector3.ZERO)
	_bands.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Visited.whenever(self, _show_names)
	_lamp = part(Shapes.sphere(Vector3(0.017, 0.017, 0.008), Blocks.material("#ff9a3c g3")), Vector3(TOWER_X, FOOT, 0.0135))


## Moves the lamp to where the cab is.
func show_level(level: int) -> void:
	if _lamp != null:
		_lamp.position.y = _height(level)


func _show_names() -> void:
	var called: Dictionary = Building.data().get("directory", {})
	var lines: Array[PackedStringArray] = [[], [], [], []]
	var made := ArtMesh.new()
	for about: Dictionary in _floors:
		var known := _is_visited(about)
		var title := String(about.name) if about.name != "" else String(called.get(about.id, about.from.name))
		made.block(about.at, about.size, BAND if known else DIM_BAND)
		lines[0].insert(0, about.numbers if known else BLANK)
		lines[1].insert(0, title if known else BLANK)
		lines[2].insert(0, BLANK if known else about.numbers)
		lines[3].insert(0, BLANK if known else Visited.UNKNOWN)
	for i: int in 4:
		_columns[i].text = "\n".join(lines[i])
	_bands.mesh = made.finish(ArtMesh.material("pins", 0.25))


func _is_visited(about: Dictionary) -> bool:
	return range(int(about.from.level), int(about.to.level) + 1).any(Visited.has)


## A part of the tower: its field with a brass edge.
func _outline(made: ArtMesh, wide: float, low: float, high: float) -> void:
	var middle := (low + high) / 2.0
	made.block(Vector3(TOWER_X, middle, 0.009), Vector3(wide + 0.008, high - low + 0.004, 0.002), BRASS)
	made.block(Vector3(TOWER_X, middle, 0.01), Vector3(wide, high - low - 0.002, 0.002), "#1b352e r0.4")


func _height(level: float) -> float:
	return lerpf(FOOT, TOP, (level - _lowest + 0.5) / (_highest - _lowest + 1.0))


func _column(step: float, at: Vector3, side: HorizontalAlignment, color: Color) -> Label3D:
	var label := words("", minf(0.0245, step * 0.95), at, color, "sign")
	label.horizontal_alignment = side
	label.line_spacing = step / label.pixel_size - Lettering.font("sign").get_height(label.font_size)
	label.autowrap_trim_flags = 0 # Otherwise it leaves out the rows that are blank.
	label.visibility_range_end = 4.0
	return label
