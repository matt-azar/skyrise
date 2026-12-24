class_name SubwaySignals
extends Prop
## The lever frame in the signal tower: nine levers that hold each other.
##
## A pulled signal lever shows green. The crossover (2) can move only while it is
## unlocked (3), and it can only be unlocked while both signals over it (4 and 7)
## are red. Nothing here can strand the train: when it has waited at a red signal
## for a while, the levers set themselves.

signal changed(lever: int)

const NAMES: Array[String] = ["Starter, Larkspur Place", "Crossover", "Crossover lock", "Junction, eastbound", "Tallow Street", "Harbor End, home",
	"Junction, westbound", "Lamps, Tallow Street", "No name"]
## Where each signal stands along track 1, and which way it counts. The others are 0.
const PLACES: Array[Vector2] = [Vector2(80, 1), Vector2.ZERO, Vector2.ZERO, Vector2(97, 1), Vector2(214, 1), Vector2(301, 1), Vector2(124, -1), Vector2.ZERO, Vector2.ZERO]
const COLORS: Array[String] = ["#8f2018 r0.35", "#1c1a18 r0.35", "#2b4a86 r0.35", "#8f2018 r0.35", "#8f2018 r0.35", "#8f2018 r0.35", "#8f2018 r0.35", "#3a6a48 r0.35", "#e6dfcc r0.35"]
const AT_REST: Array[bool] = [true, false, true, true, true, true, true, false, false]
const GAP := 0.27
const PULLED := 0.62
const PATIENCE := 7.0

static var current: SubwaySignals

var pulled: Array[bool] = AT_REST.duplicate()
var chosen := 0

var _arms: Array[Node3D] = []
var _station: PropStation
var _waited := 0.0
var _keyed := -1 # A red signal the driver has stopped at and may pass.
var _basement: Basement


func _ready() -> void:
	current = self
	remember()
	_basement = Basement.of(self)
	for i: int in NAMES.size():
		var x := (i - 4) * GAP
		var arm := pivot(Vector3(x, 0.42, 0))
		box(Vector3(0.03, 1.0, 0.045), Vector3(0, 0.5, 0), COLORS[i], arm)
		cylinder(0.017, 0.26, Vector3(0, 1.12, 0), "#b9b4a8 r0.22 m0.9", arm)
		box(Vector3(0.014, 0.2, 0.02), Vector3(0, 0.93, 0.05), "#b9b4a8 r0.3 m0.8", arm)
		_arms.append(arm)
		var plate := pivot(Vector3(x, 0.435, 0.335))
		plate.rotation.x = -0.5
		box(Vector3(0.2, 0.09, 0.008), Vector3.ZERO, "brass", plate)
		words(str(i + 1), 0.06, Vector3(0, 0, 0.006), Color("231a12"), "bold", plate)
		handle("Pull lever %d" % (i + 1), Vector3(0.2, 0.85, 0.3), Vector3(x, 1.18, 0.05), func(_player: Player) -> void: move(i))
	_station = station("Work the levers", "", Vector3(2.5, 0.3, 0.3), Vector3(0, 0.2, 0.32), Vector3(0, 1.72, 1.15), Vector3(0, 1.05, -0.4))
	_station.began.connect(func() -> void: _choose(chosen))
	_station.pressed.connect(_on_key)
	_show(true)


func _exit_tree() -> void:
	if current == self:
		current = null


func capture() -> Variant:
	return pulled.duplicate()


func restore(state: Variant) -> void:
	for i: int in pulled.size():
		pulled[i] = bool(state[i])
	_show(true)


## Why a lever can't move, or "".
func held(lever: int) -> String:
	match lever:
		1:
			if pulled[2]:
				return "Lever 3 locks it."
		2:
			if pulled[3] or pulled[6]:
				return "Held by lever %d." % (4 if pulled[3] else 7)
		3, 6:
			if not pulled[lever]:
				if not pulled[2]:
					return "Lever 3 must lock the crossover first."
				if pulled[1]:
					return "The crossover is set for the siding."
	return ""


func move(lever: int) -> bool:
	var reason := held(lever)
	if not reason.is_empty():
		sound("subway_lever_stuck", Vector3((lever - 4) * GAP, 1.0, 0), -4.0)
		Captions.say(self, reason)
		return false
	pulled[lever] = not pulled[lever]
	sound("subway_lever", Vector3((lever - 4) * GAP, 0.8, 0), -2.0, randf_range(0.95, 1.05))
	_show(false)
	changed.emit(lever)
	fact("subway_lever_%d" % (lever + 1))
	if lever == 8 and pulled[8]:
		_nobody_knows()
	return true


## Green if a signal's lever is pulled and no car is just beyond it.
func is_clear(lever: int) -> bool:
	if not pulled[lever]:
		return false
	var train := SubwayTrain.current
	if train == null:
		return true
	var beyond := (train.s - PLACES[lever].x) * PLACES[lever].y
	return beyond < -SubwayTrain.HALF or beyond > 60.0


## Meters from the front of a train to the next signal at red.
static func stops(front: float, way: float) -> float:
	var nearest := INF
	if current != null:
		for i: int in PLACES.size():
			if PLACES[i].y == way and not current.pulled[i]:
				var left := (PLACES[i].x - front) * way
				if left > -0.5:
					nearest = minf(nearest, maxf(left, 0.0))
	return nearest


## Called while the train waits. After a time the levers move, whoever is there.
static func waiting(delta: float, _front: float, way: float) -> void:
	if current == null:
		return
	current._waited += delta
	if current._waited > PATIENCE:
		current._waited = 0.0
		current._set_right(way)


## True while a driver has just run past a red signal and has yet to stop for it.
static func tripped(front: float, way: float, pace: float) -> bool:
	if current == null:
		return false
	for i: int in PLACES.size():
		if PLACES[i].y != way or current.pulled[i]:
			continue
		var past := (front - PLACES[i].x) * way
		if past > 0.0 and past < 14.0 and current._keyed != i:
			if pace < 0.05:
				current._keyed = i
			return pace >= 0.05
	if pace > 0.0 and current._keyed >= 0:
		var gone := (front - PLACES[current._keyed].x) * way
		if gone < 0.0 or gone > 16.0:
			current._keyed = -1
	return false


## One lever after another, with nobody at the frame.
func _set_right(_way: float) -> void:
	for lever: int in [1, 2, 0, 3, 4, 5, 6]:
		if pulled[lever] == AT_REST[lever]:
			continue
		if lever == 1 and pulled[2]: # Unlock it first.
			for signal_lever: int in [3, 6]:
				if pulled[signal_lever]:
					move(signal_lever)
			move(2)
			await get_tree().create_timer(0.7).timeout
		move(lever)
		await get_tree().create_timer(0.7).timeout
		if not is_inside_tree():
			return


func _nobody_knows() -> void:
	await get_tree().create_timer(2.6).timeout
	if not is_inside_tree():
		return
	sound("subway_cord", Vector3(1.1, 1.6, 0), -14.0, 0.7)
	Captions.say(self, "Somewhere down the line, a bell answers.")
	await get_tree().create_timer(4.0).timeout
	if is_inside_tree() and pulled[8]:
		move(8)


func _show(at_once: bool) -> void:
	for i: int in _arms.size():
		var lean := PULLED if pulled[i] else -0.24
		if at_once:
			_arms[i].rotation.x = lean
		else:
			create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_arms[i], ^"rotation:x", lean, 0.42)


func _choose(lever: int) -> void:
	chosen = wrapi(lever, 0, NAMES.size())
	var state := ("pulled" if pulled[chosen] else "back") if PLACES[chosen].y == 0.0 else ("green" if pulled[chosen] else "red")
	_station.say_hint("%d  %s: %s      [A] [D]  Choose     [Space]  Pull     [Esc]  Leave" % [chosen + 1, NAMES[chosen], state])
	var x := (chosen - 4) * GAP
	_station.aim(global_transform * Transform3D(Basis.IDENTITY, Vector3(x * 0.75, 1.72, 1.15)).looking_at(Vector3(x, 1.12, -0.4)))


func _on_key(event: InputEvent) -> void:
	if event.is_action_pressed(&"left"):
		_choose(chosen - 1)
	elif event.is_action_pressed(&"right"):
		_choose(chosen + 1)
	elif event.is_action_pressed(&"fire") and _station.is_held():
		move(chosen)
		_choose(chosen)
