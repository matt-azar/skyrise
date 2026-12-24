class_name CathedralTranseptPendulum
extends Prop
## A Foucault pendulum, 13 m from the vault to the ring. The player draws the bob to the
## post, ties it with thread and burns the thread, so that it starts with no push at all.
## Its line then turns as it does in New York, and it fells a ring of pins.
##
## `elapsed` is the pendulum's own time, which can run 60 times faster than ours. It goes
## on while the player is away.

enum { STILL, HELD, TIED, SWINGING }

const TOP := 0.5 # The ring's height.
const HANG := 13.42
const LENGTH := 12.71
const REACH := 1.26 # How far out the bob is tied, in meters.
const RING := 1.16
const PINS := 36 # On each side. One for every 5 degrees.
const RATE := 9.8 / 3600.0 # Degrees in a second at New York's latitude: 15 times the sine of 40.7.
const FAST := 60.0
const FADE := 840000.0 # Seconds until the swing has shrunk to a third.
const POST := 1.58
const BURN_SECONDS := 2.2

var state := STILL
var fast := true
var swing := 0.0 ## How far out it was let go.
var drift := 0.0 ## The sideways push it got from a hand.
var elapsed_before := 0.0
var since := 0.0 ## When `elapsed_before` was right.
var pins_from := 0.0 ## Degrees turned when the pins were last stood up.
var drawn := 0.0 ## 0 to 1, while held.

var _bob: Node3D
var _pins: MultiMesh
var _shown := Vector2i(-1, -1)
var _station: PropStation
var _thread: MeshInstance3D
var _candle: Node3D
var _light: OmniLight3D
var _lever: Node3D
var _clock := 0.0
var _burnt := 0.0
var _side := 0.0


func _ready() -> void:
	remember()
	part(CathedralTransept.disc(1.45, CathedralTransept.picture("dais", 0.04)), Vector3(0, TOP + 0.002, 0)).rotation.x = -PI / 2.0
	_build_bob()
	_build_pins()
	_build_post()
	_station = station("Take hold of the bob", "", Vector3(0.7, 0.7, 0.35), Vector3(0, 0.95, POST - 0.05), Vector3(0.42, 1.66, 2.75), Vector3(0, 0.62, 0.35))
	_station.field_of_view = 62.0
	_station.began.connect(_take)
	_station.finished.connect(_let_go)
	_station.pressed.connect(_on_pressed)
	_show_pins()
	CathedralTransept.watch(self, 34.0, func(near: bool) -> void:
		set_process(near or _station.in_use())
		if near:
			_show_pins())
	set_process(false)


func _build_bob() -> void:
	_bob = pivot(Vector3(0, HANG, 0))
	tube([Vector3.ZERO, Vector3(0, -LENGTH + 0.17, 0)], 0.0045, "#8d8f92 r0.35 m0.9", _bob)
	var middle := Vector3(0, -LENGTH, 0)
	var ball_ := PackedVector2Array([Vector2(0, -0.19), Vector2(0.006, -0.186), Vector2(0.012, -0.155), Vector2(0.03, -0.145)])
	for i: int in 13:
		var angle := lerpf(-1.32, 1.3, i / 12.0)
		ball_.append(Vector2(cos(angle), sin(angle)) * 0.145)
	ball_.append_array([Vector2(0.03, 0.15), Vector2(0.022, 0.175), Vector2(0.01, 0.19), Vector2(0, 0.2)])
	part(Shapes.lathe(ball_, Blocks.material(CathedralTransept.BRASS), 36), middle, _bob)
	part(Shapes.lathe(PackedVector2Array([Vector2(0.144, -0.012), Vector2(0.149, -0.008), Vector2(0.149, 0.008), Vector2(0.144, 0.012)]), Blocks.material(CathedralTransept.GILT), 36), middle, _bob)
	for node: Node in _bob.get_children():
		(node as GeometryInstance3D).visibility_range_end = 0.0


func _build_pins() -> void:
	var pin := Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.012, 0.006), Vector2(0.005, 0.012), Vector2(0.004, 0.082), Vector2(0.009, 0.088), Vector2(0.009, 0.1), Vector2(0, 0.106)]), Blocks.material(CathedralTransept.BRASS), 8)
	_pins = CathedralTransept.many(pin, PINS * 2, self)
	handle("Stand the pins up", Vector3(0.6, 0.35, 0.9), Vector3(-1.25, TOP + 0.12, 0), func(_player: Player) -> void:
		pins_from = turned()
		sound("cathedral_transept_pins", Vector3(-1.1, TOP, 0), -6.0)
		_show_pins())
	_lever = pivot(Vector3(1.38, TOP + 0.02, 0))
	cylinder(0.05, 0.02, Vector3.ZERO, CathedralTransept.BRASS, _lever.get_parent() as Node3D).position = _lever.position
	cylinder(0.008, 0.17, Vector3(0, 0.085, 0), CathedralTransept.IRON, _lever)
	ball(0.02, Vector3(0, 0.18, 0), "cathedral_transept_blue", _lever)
	var switch := handle("", Vector3(0.3, 0.4, 0.4), Vector3(1.38, TOP + 0.12, 0), func(_player: Player) -> void: set_fast(not fast))
	switch.name = "Lever"
	_show_lever()


func _build_post() -> void:
	lathe([Vector2(0, 0.3), Vector2(0.03, 0.3), Vector2(0.03, 0.4), Vector2(0.016, 0.43), Vector2(0.016, 0.8), Vector2(0.026, 0.82), Vector2(0.026, 0.85), Vector2(0.012, 0.88), Vector2(0.018, 0.9), Vector2(0, 0.925)], Vector3(0, 0, POST), CathedralTransept.BRASS)
	tube([Vector3(0, 0.36, POST), Vector3(0, 0.36, 1.45)], 0.014, CathedralTransept.BRASS)
	_thread = tube([Vector3.ZERO, Vector3(0, 0.03, 0.075), Vector3(0, 0.03, 0.15)], 0.0022, "#c9bfa4 r1")
	_thread.position = Vector3(0, 0.755, REACH + 0.13)
	_thread.hide()
	_candle = pivot(_candle_home())
	lathe([Vector2(0, 0), Vector2(0.032, 0), Vector2(0.036, 0.012), Vector2(0.014, 0.014), Vector2(0.014, 0.03), Vector2(0.011, 0.03), Vector2(0.011, 0.15), Vector2(0, 0.152)], Vector3.ZERO, CathedralTransept.WAX, _candle)
	part(Shapes.sphere(Vector3(0.014, 0.042, 0.014), Blocks.material(CathedralTransept.FLAME), 10), Vector3(0, 0.177, 0), _candle)
	_light = lamp(Vector3(0, 0.2, 0.05), Color("ffb56b"), 0.5, 2.6, _candle)
	_light.hide()


func _candle_home() -> Vector3:
	return Vector3(0.36, TOP, 1.37)


## Seconds of the pendulum's own time since it was let go.
func elapsed() -> float:
	return elapsed_before + maxf(Time.get_unix_time_from_system() - since, 0.0) * (FAST if fast else 1.0) if state == SWINGING else 0.0


## Degrees the floor has turned under it.
func turned() -> float:
	return elapsed() * RATE


func reach_now() -> float:
	return swing * exp(-elapsed() / FADE)


## The pins that are down on each side: the first, counted from where it was let go, and how many.
func fallen() -> Vector2i:
	if state != SWINGING or swing <= RING:
		return Vector2i.ZERO
	var last := log(swing / RING) * FADE * RATE # After this it no longer reaches them.
	var first := ceili(pins_from / 5.0)
	return Vector2i(first, clampi(floori(minf(turned(), last) / 5.0) - first, 0, PINS))


## Lets the bob go. Only a burnt thread gives it no push.
func release(true_start: bool) -> void:
	state = SWINGING
	swing = REACH if true_start else drawn * 1.05
	drift = 0.0 if true_start else 0.16 * drawn
	elapsed_before = 0.0
	since = Time.get_unix_time_from_system()
	pins_from = 0.0
	drawn = 0.0
	_clock = 0.0
	_thread.hide()
	_show_pins()
	set_process(true)
	if true_start:
		Cathedral.keep(self, "pendulum")
		fact("cathedral_pendulum")


func set_fast(now: bool) -> void:
	elapsed_before = elapsed()
	since = Time.get_unix_time_from_system()
	fast = now
	sound("cathedral_transept_tie", _lever.position, -8.0, 0.7)
	_show_lever()
	Captions.say(self, "An hour goes by in a minute." if fast else "It keeps true time. A pin falls every half hour.", 4.0)


func _show_lever() -> void:
	_lever.rotation.z = 0.5 if fast else -0.5
	(get_node(^"Lever") as Interactable).prompt = "Set the ring to true time" if fast else "Let an hour go by in a minute"


func _take() -> void:
	set_process(true)
	_burnt = 0.0
	if state != TIED:
		var at := _place()
		state = HELD
		drawn = clampf(at.y / REACH, 0.0, 0.6)
		_side = at.x
		sound("cathedral_transept_catch", Vector3(0, 0.7, 0.4), -6.0)
		_show_pins()
	_show_hint()


func _let_go() -> void:
	_candle.position = _candle_home()
	_light.hide()
	if state != HELD or not is_inside_tree():
		return
	if drawn < 0.12:
		state = STILL
		drawn = 0.0
		_bob.basis = Basis.IDENTITY
		return
	release(false)
	Captions.say(self, "You let it go by hand. It wanders, just a little, in a long thin loop.", 5.0)


func _show_hint() -> void:
	match state:
		HELD:
			_station.say_hint("[S]  Draw it back      [W]  Ease it in      [Space]  Tie it to the post      [Esc]  Let go" if drawn > 0.97 else "[S]  Draw it back to the post      [W]  Ease it in      [Esc]  Let go")
		TIED:
			_station.say_hint("Hold [Space]  Burn the thread      [Esc]  Leave it tied")
		_:
			_station.say_hint("[Esc]  Step away")


func _on_pressed(event: InputEvent) -> void:
	if state == HELD:
		if event is InputEventMouseMotion:
			_draw((event as InputEventMouseMotion).screen_relative.y * 0.0016)
		elif event.is_action_pressed(&"fire") and drawn > 0.97:
			tie()


func tie() -> void:
	state = TIED
	drawn = 1.0
	_thread.show()
	_burnt = -0.25 # The key that tied it must not light the candle too.
	sound("cathedral_transept_tie", Vector3(0, 0.8, POST), -4.0)
	_show_hint()


func _draw(by: float) -> void:
	var was := drawn > 0.97
	drawn = clampf(drawn + by, 0.0, 1.0)
	if was != (drawn > 0.97):
		_show_hint()


func _process(delta: float) -> void:
	_clock += delta
	if state == HELD and _station.in_use():
		_draw(_station.stick().y * delta * 0.45)
		_side = lerpf(_side, 0.0, 1.0 - exp(-4.0 * delta))
	if state == TIED and _station.in_use():
		_burn(delta)
	_hang(_place())
	if state == SWINGING:
		var beat := _clock / _period()
		if absf(fmod(beat, 0.5) - 0.25) < delta / _period() * 0.5 and CathedralTransept.is_near(self, 5.0):
			sound("cathedral_transept_pass", Vector3(0, 0.7, 0), -14.0, randf_range(0.95, 1.05))
		if fallen() != _shown:
			var more := fallen().y > _shown.y
			_show_pins()
			if more:
				var angle := _line()
				sound("cathedral_transept_pin", Vector3(cos(angle), 0, sin(angle)) * RING + Vector3.UP * TOP, -2.0, randf_range(0.94, 1.06))


func _burn(delta: float) -> void:
	var held := _station.is_held() and _burnt >= 0.0
	if _burnt < 0.0:
		_burnt = minf(_burnt + delta, 0.0)
	_light.visible = true
	var goal := Vector3(0.0, 0.56, REACH + 0.215) if held else _candle_home()
	if held and _candle.position.distance_to(goal) < 0.03:
		if _burnt <= 0.0:
			sound("cathedral_transept_singe", goal, -6.0)
		_burnt += delta
	_candle.position = _candle.position.lerp(goal, 1.0 - exp(-7.0 * delta))
	if _burnt > BURN_SECONDS:
		sound("cathedral_transept_snap", goal, -4.0)
		release(true)
		_station.say_hint("[Esc]  Step away")
		_candle.position = _candle_home()
		_light.hide()


func _period() -> float:
	return TAU * sqrt(LENGTH / 9.81)


## The way it swings, turned clockwise as seen from above, from where it was let go.
func _line() -> float:
	return PI / 2.0 + deg_to_rad(turned())


## Where the bob is, [x, z] from the middle of the ring.
func _place() -> Vector2:
	match state:
		HELD:
			return Vector2(_side, drawn * REACH)
		TIED:
			return Vector2(0, REACH)
		SWINGING:
			var out := reach_now()
			var turn := TAU * _clock / _period()
			var along := Vector2.from_angle(_line())
			return along * cos(turn) * out + along.orthogonal() * sin(turn) * drift * out / maxf(swing, 0.01)
	return Vector2.ZERO


func _hang(at: Vector2) -> void:
	var way := Vector3(at.x, -sqrt(LENGTH * LENGTH - at.length_squared()), at.y) / LENGTH
	_bob.quaternion = Quaternion(Vector3.DOWN, way)


func _show_pins() -> void:
	_shown = fallen()
	for i: int in PINS * 2:
		var angle := PI / 2.0 + deg_to_rad(5.0 * (i % PINS) + 2.5) + (PI if i >= PINS else 0.0)
		var out := Vector3(cos(angle), 0, sin(angle))
		var at := Transform3D(Basis.IDENTITY, out * RING + Vector3.UP * (TOP + 0.003))
		if posmod(i % PINS - _shown.x, PINS) < _shown.y:
			var lying := Basis(Vector3.UP, sin(i * 7.3) * 0.6) * Basis(Vector3(out.z, 0, -out.x), PI / 2.0)
			at = Transform3D(lying, out * (RING + 0.05 + 0.012 * sin(i * 3.1)) + Vector3.UP * (TOP + 0.013))
		_pins.set_instance_transform(i, at)


func capture() -> Dictionary:
	return {"state": STILL if state == HELD else state, "fast": fast, "swing": swing, "drift": drift, "elapsed": elapsed_before, "since": since, "pins": pins_from}


func restore(saved: Dictionary) -> void:
	state = int(saved.get("state", STILL))
	fast = bool(saved.get("fast", true))
	swing = float(saved.get("swing", 0.0))
	drift = float(saved.get("drift", 0.0))
	elapsed_before = float(saved.get("elapsed", 0.0))
	since = float(saved.get("since", 0.0))
	pins_from = float(saved.get("pins", 0.0))
	drawn = 1.0 if state == TIED else 0.0
	_thread.visible = state == TIED
	_show_lever()
	_show_pins()
	_hang(_place())
