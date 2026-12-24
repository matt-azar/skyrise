class_name GymClimber
extends Prop
## A stair climber that counts the floors of this building, from the one it stands
## on. It knows their names. It does not stop at the top.

const STEPS_A_FLOOR := 11
const EYE := Vector3(0, 1.92, 0.02)
const FROM := 20
## What it says above the last floor there is.
const BEYOND: Array[String] = ["ROOF", "MORE STAIRS", "STILL STAIRS", "A LIGHT ON", "WET COAT ON A HOOK", "SHE IS ONE AHEAD", "MIND THE STEP", "KEEP LEFT", "ALMOST"]

## Steps climbed since it was last cleared.
var steps := 0

var _station: PropStation
var _board: GymBulbs
var _treads: Array[Node3D] = []
var _rate := 0.0
var _phase := 0.0
var _roll := 0.0
var _top := 0
var _shown_level := 0
var _tick := 0.0


func _ready() -> void:
	remember()
	for stop: Dictionary in Building.stops():
		_top = maxi(_top, int(stop.level))
	for side: float in [-1.0, 1.0]:
		var tread := pivot(Vector3(side * 0.15, 0.4, 0.05))
		var made := BowlingAssembly.new()
		made.rounded(Vector3(0.21, 0.035, 0.38), 0.012, Vector3.ZERO, "#1d1f24 r0.85")
		for i: int in 6:
			made.box(Vector3(0.18, 0.004, 0.012), Vector3(0, 0.0185, -0.13 + i * 0.052), "#f2b632 r0.6")
		made.box(Vector3(0.05, 0.03, 0.5), Vector3(0, -0.03, -0.24), "#cfd2d6 r0.26 m0.5")
		part(made.build(), Vector3.ZERO, tread)
		_treads.append(tread)
	_board = GymBulbs.new(Vector2i(44, 18), 0.42)
	_board.position = Vector3(0, 1.462, -0.475)
	_board.rotation.x = -0.42
	add_child(_board)
	_station = station("Climb", "Hold [W]  Climb      [R]  Back to level 20      [Esc]  Step down",
			Vector3(0.6, 1.2, 0.7), Vector3(0, 0.95, 0.0), EYE, EYE + Vector3(0, -0.28, -1))
	_station.began.connect(func() -> void:
		_shown_level = level()
		set_process(true)
		fact("gym_climber"))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventKey and event.is_pressed() and (event as InputEventKey).physical_keycode == KEY_R:
			steps = 0
			_shown_level = FROM
			_show())
	_place()
	_show()
	set_process(false)


func capture() -> Variant:
	return steps


func restore(state: Variant) -> void:
	steps = int(state)
	_show()


func level() -> int:
	return FROM + steps / STEPS_A_FLOOR


## What the building calls a level, or what the machine thinks is up there.
func name_of(which: int) -> String:
	if which > _top:
		return BEYOND[mini(which - _top - 1, BEYOND.size() - 1)]
	var stop := Building.stop_at(which)
	if stop.is_empty():
		return "NO STOP HERE"
	return String(stop.name).to_upper() if Visited.has(which) else "NOT VISITED"


func _process(delta: float) -> void:
	var push := maxf(-_station.stick().y, 0.0)
	_rate = move_toward(_rate, push * 4.6, delta * (1.1 if push > 0.0 else 6.0))
	var before := floori(_phase)
	_phase += _rate * delta
	if floori(_phase) > before:
		steps += 1
		sound("gym_training_step", Vector3(0, 0.4, 0), -11.0, 0.94 if steps % 2 == 0 else 1.04)
		if level() != _shown_level:
			_shown_level = level()
			_roll = 0.0
			sound("gym_training_split", _board.position, -18.0, 0.9 if level() <= _top else 0.7)
			if level() == _top + 1:
				Captions.say(self, "That is the roof. The stairs go on.")
	_place()
	if _station.in_use():
		var bob := sin(_phase * PI) if Settings.head_bob else 0.0
		_station.aim(global_transform * Transform3D(Basis.from_euler(Vector3(-0.28, 0, bob * 0.008)), EYE + Vector3(bob * 0.03, absf(bob) * 0.03, 0)))
	elif _rate <= 0.0:
		_roll = 0.0
		_show()
		set_process(false)
		return
	_roll += delta
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.09
		_show()


func _place() -> void:
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var down := -cos(_phase * PI) * side
		_treads[i].position.y = 0.4 + down * 0.1
		_treads[i].rotation.x = -down * 0.16


## The level in the middle, and its name going by underneath if it is long.
func _show() -> void:
	_board.clear()
	var here := level()
	_board.write("LEVEL %d" % here, 1, GymBulbs.AMBER if here <= _top else GymBulbs.RED)
	var line := name_of(here)
	var wide := int(PixelFont.width(line))
	if wide <= 42:
		_board.write(line, 10, GymBulbs.SKY)
	else:
		var shift := int(_roll * 16.0) % (wide + 20)
		PixelFont.stamp(_board.dots, line, Vector2i(1 - maxi(shift - 6, 0), 10), GymBulbs.SKY)
	_board.show_now()
