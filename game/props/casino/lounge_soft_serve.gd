class_name CasinoLoungeSoftServe
extends Prop
## The soft-serve machine. Hold to let it run and keep the cone under it: it wanders, and the
## cone has to follow. What lands off center makes the whole thing lean.

const NOZZLE := Vector3(0, 0.36, 0.13)
const RISE := 0.0125 # Metres a turn.
const MOST := 11.0
const RATE := 1.35 # Turns a second.
const LEAN := 0.034 # How far off the top may be.

var best := 0.0
var turns := 0.0

var _station: PropStation
var _cone: Node3D
var _swirl: Node3D
var _lever: Node3D
var _stream: MeshInstance3D
var _run: AudioStreamPlayer3D
var _x := 0.0 # Of the cone.
var _center := 0.0 # Where the top of the swirl is, from the cone.
var _drift := 0.0
var _pushed := 0.0
var _done := false


func _ready() -> void:
	remember()
	_cone = pivot(Vector3(0, 0.06, NOZZLE.z))
	_draw_cone(_cone)
	_swirl = pivot(Vector3(0, 0.105, 0), _cone)
	_lever = pivot(Vector3(0, 0.5, 0.12))
	tube([Vector3.ZERO, Vector3(0, 0.02, 0.05), Vector3(0, 0.1, 0.07)], 0.006, "chrome", _lever)
	ball(0.018, Vector3(0, 0.11, 0.072), "#c8452f r0.3", _lever)
	_stream = cylinder(0.009, 1.0, Vector3.ZERO, "#fff4e0 r0.6")
	_stream.hide()
	_station = station("Pull a soft-serve", "", Vector3(0.36, 0.6, 0.3), Vector3(0, 0.32, 0.12), Vector3(0, 0.42, 0.72), Vector3(0, 0.2, 0.13))
	_station.field_of_view = 45.0
	_station.began.connect(_start)
	_station.finished.connect(func() -> void:
		set_process(false)
		_run.stop()
		_clear())
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"extra"):
			if turns >= 1.0:
				finish()
			else:
				_station.leave())
	_run = loop("loop_casino_lounge_soft_serve", NOZZLE, -10.0, 8.0)
	set_process(false)
	_clear()


func capture() -> Variant:
	return {"best": best}


func restore(state: Variant) -> void:
	best = float(state.get("best", 0.0))


static func _draw_cone(to: Node3D) -> void:
	HotelFood.turned(to, [0.0, 0.0, 0.012, 0.0, 0.026, 0.085, 0.033, 0.088, 0.034, 0.105, 0.0, 0.105], Vector3.ZERO, "#d49a52 r0.9", 16)


static func draw_swirl(to: Node3D, count: float, leaning: float) -> void:
	for old: Node in to.get_children():
		old.queue_free()
	var path := PackedVector3Array()
	var steps := maxi(int(count * 9.0), 2)
	for i: int in steps:
		var turn := i / 9.0
		var up := turn / MOST
		var wide := lerpf(0.026, 0.004, minf(turn / maxf(count, 3.0), 1.0))
		path.append(Vector3(cos(turn * TAU) * wide + leaning * up * up * 1.4, 0.006 + turn * RISE, sin(turn * TAU) * wide))
	HotelFood.mesh(to, Shapes.tube(path, 0.0105, Blocks.material("#fff2dc r0.55"), 7))


func _start() -> void:
	_clear()
	_done = false
	set_process(true)
	_station.say_hint("Hold [Space] to let it run   [A] [D]  Follow it   [Q]  Take the cone")


func _clear() -> void:
	turns = 0.0
	_x = 0.0
	_center = 0.0
	_drift = 0.0
	_pushed = randf() * TAU
	_cone.position.x = 0.0
	_lever.rotation.x = 0.0
	_stream.hide()
	for old: Node in _swirl.get_children():
		old.queue_free()


func _process(delta: float) -> void:
	run(delta, _station.is_held(), _station.stick().x)


## One moment at the machine.
func run(delta: float, held: bool, push: float) -> void:
	if _done:
		return
	_x = clampf(_x + push * delta * 0.085, -0.09, 0.09)
	_cone.position.x = _x
	_lever.rotation.x = move_toward(_lever.rotation.x, 0.7 if held else 0.0, delta * 5.0)
	_stream.visible = held
	if held != _run.playing:
		if held:
			_run.play()
		else:
			_run.stop()
	if not held:
		return
	_pushed += delta
	_drift = 0.036 * sin(_pushed * 0.9) + 0.022 * sin(_pushed * 1.7 + 1.0)
	turns += RATE * delta
	_center = lerpf(_center, _drift - _x, 1.0 - exp(-1.4 * delta))
	var top := 0.165 + turns * RISE
	_stream.position = Vector3(_drift, (NOZZLE.y + top) / 2.0, NOZZLE.z)
	_stream.scale.y = maxf(NOZZLE.y - top, 0.01)
	draw_swirl(_swirl, turns, _center)
	if absf(_center) > LEAN and turns > 1.5:
		_done = true
		sound("casino_lounge_topple", NOZZLE, -10.0, 1.4)
		Captions.say(self, "It leaves the cone at %d turns, sideways." % int(turns))
		_run.stop()
		_stream.hide()
		get_tree().create_timer(1.6, false).timeout.connect(_start)
	elif turns >= MOST:
		finish()


func finish() -> void:
	var made := floorf(turns)
	var player := _station.player
	_done = true
	var line := "%d turns." % int(made)
	if made > best:
		best = made
		line += " Your best." if made < MOST - 1.0 else " It touches the nozzle. Nobody has ever needed more."
	var leaning := _center
	_station.leave()
	Captions.say(self, line)
	if player != null:
		give(player, made, leaning)


static func give(player: Player, count: float, leaning: float) -> Held:
	var held := Held.new(&"soft_serve", "Soft-serve, %d turns" % int(count), Vector3(0.08, 0.2, 0.08))
	_draw_cone(held)
	var top := Node3D.new()
	top.position.y = 0.105
	held.add_child(top)
	draw_swirl(top, count, leaning)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.1, 0, 0.08)), Vector3(0.18, -0.3, -0.42))
	held.verb = "Lick"
	held.data = {"left": count}
	held.on_use = func(by: Player) -> void:
		held.data.left = float(held.data.left) - 2.0
		if float(held.data.left) <= 0.0:
			Sounds.play(by.camera, "crunch", Vector3(0, -0.1, -0.3), -12.0)
			Captions.say(by, "Then the cone. Vanilla, all the way to the point.")
			Hands.of(by).discard()
			return
		Sounds.play(by.camera, "slurp", Vector3(0, -0.1, -0.3), -14.0, 1.2)
		draw_swirl(top, float(held.data.left), leaning)
	Hands.of(player).take(held)
	return held
