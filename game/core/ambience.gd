class_name Ambience
extends Node
## What the building sounds like where the player stands: air vents, the city
## through the windows, footsteps, and the echo of the room.

## Floors that sound soft underfoot. All others sound hard.
const SOFT_FLOORS: Array[String] = [
	"carpet", "arcade_carpet", "theater_carpet", "office80_carpet", "office80_loop",
	"casino_carpet", "casino_carpet_teal",
	"greenhouse_moss", "greenhouse_sand",
	"moby_sand", "moby_snow",
	"bowling_carpet", "bowling_lounge_carpet", "hotel_carpet", "hotel_carpet_room", "radio_carpet", "rome_grass", "rome_earth",
	"school_carpet", "lib_carpet",
	"rest_carpet",
	"reststop_carpet", "reststop_grass",
	"waiting_carpet",
	"yellow_carpet",
	"jazz_carpet",
	"airport_carpet",
	"moon_carpet",
	"suburb_carpet", "suburb_carpet_up",
	"gym_rubber", "gym_track",
]
const VENTILATION_DB := -10.0
const CITY_DB := -2.0
const HIGH_UP := 90.0 # Height in metres where only the distant city is left.
const FADE_SPEED := 1.5

@export var floors: FloorManager
@export var player: Player
@export var elevator: Elevator

## The room the player is in, from the floor's data. Empty in the elevator.
var room: Dictionary = {}

var _rooms: Array = []
var _outline := Rect2()
var _loops: Dictionary[String, AudioStreamPlayer] = {}
var _loudness: Dictionary[String, float] = {}
var _last_step := -1


func _ready() -> void:
	Sounds.set_up()
	for id: String in ["loop_ventilation", "loop_city", "loop_city_far"]:
		var loop := AudioStreamPlayer.new()
		loop.stream = Sounds.stream(id)
		loop.volume_linear = 0.0
		add_child(loop)
		loop.play()
		_loops[id] = loop
		_loudness[id] = 0.0
	floors.floor_entered.connect(_on_floor_entered)
	player.stepped.connect(_on_player_stepped)


func _process(delta: float) -> void:
	var at := player.global_position
	_find_room(at)
	# In the cab, the floor is only heard through the open doors.
	var heard := elevator.openness() if elevator.passenger_in_cab() else 1.0
	if floors.level == 0:
		heard = 0.0
	if floors.level < 0:
		_fade("loop_city", 0.0, delta)
		_fade("loop_city_far", 0.0, delta)
		_fade("loop_ventilation", 0.35 * heard * db_to_linear(VENTILATION_DB), delta)
		return
	var city := heard * _nearness_to_windows(Vector2(at.x, at.z)) * db_to_linear(CITY_DB)
	var height := clampf(at.y / HIGH_UP, 0.0, 1.0)
	_fade("loop_city", city * (1.0 - height), delta)
	_fade("loop_city_far", city * height, delta)
	_fade("loop_ventilation", lerpf(0.35, 1.0, heard) * db_to_linear(VENTILATION_DB), delta)


## How loud a loop is meant to be, from 0 to 1.
func loudness(id: String) -> float:
	return _loudness[id]


func _fade(id: String, wanted: float, delta: float) -> void:
	_loudness[id] = lerpf(_loudness[id], wanted, 1.0 - exp(-FADE_SPEED * delta))
	_loops[id].volume_linear = _loudness[id]


## 1 beside an outside wall, falling to a murmur deep in the building.
func _nearness_to_windows(at: Vector2) -> float:
	var inside := minf(
			minf(at.x - _outline.position.x, _outline.end.x - at.x),
			minf(at.y - _outline.position.y, _outline.end.y - at.y))
	return lerpf(1.0, 0.25, clampf(inside / 12.0, 0.0, 1.0))


func _find_room(at: Vector3) -> void:
	var found: Dictionary = {}
	if not elevator.passenger_in_cab():
		for candidate: Dictionary in _rooms:
			# The highest one underfoot, since storeys lie above each other.
			if _rect(candidate).has_point(Vector2(at.x, at.z)) and candidate.ground < at.y + 0.5 \
					and (found.is_empty() or candidate.ground > found.ground):
				found = candidate
	if found == room:
		return
	room = found
	if room.is_empty():
		Sounds.set_echo(0.1, 0.03)
		return
	var size := _rect(room).size
	var space := float(room.get("echo", clampf(size.x * size.y * float(room.tall) / 2500.0, 0.0, 1.0)))
	var softness := 0.35 if _is_soft() else 1.0
	Sounds.set_echo(lerpf(0.25, 0.85, space), lerpf(0.08, 0.3, space) * softness)


func _on_floor_entered(level: int) -> void:
	var data := Building.read_json("res://data/floors/%s.json" % Building.stop_at(level).floor)
	_rooms = data.rooms
	_outline = _rect(_rooms[0]) if not _rooms.is_empty() else Rect2() # The finale's land has no rooms.
	for candidate: Dictionary in _rooms:
		candidate["ground"] = Building.elevation(floors.base) + Building.lift(data.id, candidate.get("storey", 0))
		if candidate.has("slope"):
			candidate.ground -= candidate.slope.drop
		candidate["tall"] = candidate.get("height", data.height)
		_outline = _outline.merge(_rect(candidate))
	room = {"unknown": true} # So the next look sets the echo.


func _on_player_stepped(speed: float) -> void:
	# Any step but the last one, so none repeats.
	var step := randi() % 7
	if step >= _last_step and _last_step >= 0:
		step += 1
	_last_step = step
	var kind := "soft" if _is_soft() else "hard"
	var volume := remap(clampf(speed, 1.0, 5.2), 1.0, 5.2, -20.0, -7.0)
	Sounds.play(player, "step_%s_%d" % [kind, step], Vector3.ZERO, volume, randf_range(0.94, 1.06))


func _is_soft() -> bool:
	return room.get("floor", "") in SOFT_FLOORS


static func _rect(of: Dictionary) -> Rect2:
	return Rect2(of.rect[0], of.rect[1], of.rect[2] - of.rect[0], of.rect[3] - of.rect[1])
