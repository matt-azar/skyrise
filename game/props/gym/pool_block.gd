extends Prop
## A starting block. The loudspeaker calls the start, and a racing dive follows.

@export var lane := 0

var _station: PropStation
var _dive: GymPoolDive
var _beep_in := -1.0
var _gone := false


func _ready() -> void:
	for z: float in [0.222]:
		words(str(lane + 1), 0.36, Vector3(0, 0.36, z), Color("1f57b8"), "bold")
	var front := words(str(lane + 1), 0.36, Vector3(0, 0.33, -0.184), Color("1f57b8"), "bold")
	front.rotation.y = PI
	_station = station("Step onto the block", "[Space]  Dive     [Esc]  Step down", Vector3(0.55, 0.9, 0.8), Vector3(0, 0.45, 0.05),
			Vector3(0, 2.28, -0.12), Vector3(0, 0.9, -5.0))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_on_began)
	_dive = GymPoolDive.new()
	_dive.pool = GymPool.of(self)
	add_child(_dive)
	set_process(false)


func _on_began() -> void:
	_gone = false
	_beep_in = 3.2
	set_process(true)
	GymPool.of(self).announce("marks")


func _process(delta: float) -> void:
	if not _station.in_use():
		set_process(false)
		return
	_beep_in -= delta
	if _beep_in <= 0.0:
		set_process(false)
		if not _gone:
			sound("gym_pool_beep", Vector3(0, 2, 0), -3.0)
			GymPool.of(self).laps.start(lane)


func _on_pressed(event: InputEvent) -> void:
	if _gone or not event.is_action_pressed(&"fire") or not _station.is_processing():
		return
	_gone = true
	set_process(false)
	var pool := GymPool.of(self)
	if _beep_in > 0.0:
		pool.laps.start(lane)
		Captions.say(self, "A false start. Nobody minds.", 2.0)
	sound("gym_pool_thunk", Vector3(0, 0.6, 0), -8.0)
	_dive.begin(_station, pool.to_local(_station.view.global_position), Vector3(0, 1.5, 4.6), PI, "racing")
