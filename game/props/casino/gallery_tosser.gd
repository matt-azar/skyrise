class_name CasinoGalleryTosser
extends Prop
## A brass chute on the gallery's rail. It lets five dollar chips go over the well, onto
## the turning table below. A ring of light marks where a chip will come down, and the
## dishes will have moved on by then.
##
## The origin is on the gallery's floor, and the well is toward -Z.

const COST := 5
const MOUNT := Vector3(0, 1.24, -0.2) ## What the chute turns on.
const LONG := 0.42
const SPEED := 2.4
const TILT := Vector2(-80.0, 12.0) ## Lowest and highest, in degrees.
const SWING := 48.0
const MOUSE := 0.0011
const STICK := 0.55
const EYE := Vector3(-0.34, 1.86, -0.34)

## Where the chute points: round, and down.
var way := Vector2(0.1, -0.7)
var run := 0
var best := 0
var up := 0 ## What the player has won or lost here since they stepped up.

var _station: PropStation
var _chute: Node3D
var _spot: MeshInstance3D
var _tally: Label3D
var _wait := 0.0
var _waiting := 0 # Chips still in the air.


func _ready() -> void:
	remember()
	var made := BowlingAssembly.new()
	var brass := "#c79a52 r0.3 m0.6"
	for side: float in [-1.0, 1.0]: # The fork that holds it.
		made.tube([Vector3(side * 0.02, 1.04, -0.2), Vector3(side * 0.066, 1.09, -0.2), Vector3(side * 0.07, 1.24, -0.2)], 0.011, brass, 10)
		made.ball(Vector3(0.022, 0.036, 0.036), Vector3(side * 0.078, 1.24, -0.2), "#c8452f r0.35")
	made.lathe([Vector2(0.05, 0.985), Vector2(0.05, 1.0), Vector2(0.026, 1.015), Vector2(0.022, 1.05), Vector2(0, 1.055)], Vector3(0, 0, -0.2), brass, Vector3.ZERO, 24)
	part(made.build(), Vector3.ZERO)
	_chute = pivot(MOUNT)
	part(_chute_mesh(), Vector3.ZERO, _chute)
	_tally = words("", 0.036, Vector3(0, 0.735, 0.1005), Color("ffe2a4"), "sign")
	_tally.shaded = true
	_spot = MeshInstance3D.new()
	_spot.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.085, 0), Vector2(0.085, 0.003), Vector2(0.066, 0.003), Vector2(0.066, 0)]), Blocks.material("#ff8a4a g3"), 28)
	_spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spot.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_spot.top_level = true
	_spot.hide()
	add_child(_spot)
	lamp(Vector3(0.1, 1.75, 0.25), Color("ffd09a"), 0.7, 2.2).distance_fade_begin = 8.0
	_station = station("Toss chips to the table below", "", Vector3(0.4, 0.9, 0.44), Vector3(0, 0.98, 0.0), EYE, Vector3(0.08, -3.0, -2.35))
	_station.field_of_view = 36.0
	_station.began.connect(_begin)
	_station.finished.connect(func() -> void:
		_spot.hide()
		set_process(false))
	_station.pressed.connect(_on_pressed)
	_point()
	_show_tally()
	set_process(false)
	FloorManager.when_complete(func() -> void:
		var table := CasinoGalleryOrbit.of(self)
		if table != null:
			table.landed.connect(_on_landed))


func capture() -> Dictionary:
	return {"best": best}


func restore(state: Dictionary) -> void:
	best = int(state.get("best", 0))
	_show_tally()


## Lets one chip go.
func toss() -> void:
	if _wait > 0.0 or Casino.chips(self) < COST:
		return
	_wait = 0.4
	Casino.pay(self, -COST)
	up -= COST
	_waiting += 1
	var table := CasinoGalleryOrbit.of(self)
	table.drop(_muzzle(), _heading() * SPEED)
	sound("casino_slots_coin", MOUNT, -8.0, 1.2)
	sound("casino_pool_push", MOUNT, -18.0, 1.6)
	_chute.position = MOUNT - _chute.basis.z * -0.018
	create_tween().tween_property(_chute, "position", MOUNT, 0.18)
	_say()


## Where a chip let go now would meet the height of the table, in the world, and after how long.
func aim() -> Array:
	var table := CasinoGalleryOrbit.of(self)
	var from := _muzzle()
	var speed := _heading() * SPEED
	var deep := from.y - (table.global_position.y + CasinoGalleryOrbit.TOP)
	var seconds := (speed.y + sqrt(speed.y * speed.y + 2.0 * CasinoGalleryOrbit.GRAVITY * deep)) / CasinoGalleryOrbit.GRAVITY
	return [Vector3(from.x + speed.x * seconds, from.y - deep, from.z + speed.z * seconds), seconds]


func _begin() -> void:
	if Casino.stake(self):
		sound("casino_slots_payout", Vector3.UP, -12.0)
	up = 0
	run = 0
	set_process(true)
	_say()


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_turn((event as InputEventMouseMotion).screen_relative * MOUSE * Settings.mouse_sensitivity)
	elif event.is_action_pressed(&"fire") and not event.is_echo():
		if Casino.stake(self):
			_say()
		toss()


func _turn(by: Vector2) -> void:
	way.x = clampf(way.x - by.x, -deg_to_rad(SWING), deg_to_rad(SWING))
	way.y = clampf(way.y - by.y, deg_to_rad(TILT.x), deg_to_rad(TILT.y))
	_point()


func _process(delta: float) -> void:
	_wait = maxf(_wait - delta, 0.0)
	var stick := _station.stick()
	if stick != Vector2.ZERO:
		_turn(stick * STICK * delta)
	var spot: Vector3 = aim()[0]
	var table := CasinoGalleryOrbit.of(self)
	var is_on := Vector2(spot.x - table.global_position.x, spot.z - table.global_position.z).length() < CasinoGalleryOrbit.RADIUS
	_spot.show()
	_spot.global_position = spot + Vector3.UP * 0.006 if is_on else Vector3(spot.x, table.global_position.y + 0.012, spot.z)


func _heading() -> Vector3:
	return (-_chute.global_basis.z).normalized()


func _muzzle() -> Vector3:
	return to_global(MOUNT) + _heading() * LONG


func _point() -> void:
	_chute.basis = Basis(Vector3.UP, way.x) * Basis(Vector3.RIGHT, way.y)


func _on_landed(pays: int) -> void:
	if _waiting <= 0:
		return
	_waiting -= 1
	if pays == 0:
		run = 0
	else:
		run += 1
		up += pays
		Casino.pay(self, pays)
		Casino.win(self, "orbit", pays - COST)
		if run > best:
			best = run
			_show_tally()
	_say("%d chips" % pays if pays > 0 else "")


func _say(news := "") -> void:
	var words_now := "[A] [D] [W] [S] or mouse  Aim     [Space]  Toss a 5 chip     Chips: %d" % Casino.chips(self)
	if run > 1:
		words_now += "     In a row: %d" % run
	if not news.is_empty():
		words_now = "Won %s     " % news + words_now
	_station.say_hint(words_now)


func _show_tally() -> void:
	_tally.text = "BEST RUN  %d" % best


## The chute itself, along -Z from what it turns on: a funnel at the back, a tube cut open on top with chips in it, and a flared mouth.
static func _chute_mesh() -> Mesh:
	var made := BowlingAssembly.new()
	var brass := "#c79a52 r0.3 m0.6"
	var trough := PackedVector2Array()
	for i: int in 13: # A half pipe.
		var turn := PI + PI * i / 12.0
		trough.append(Vector2(cos(turn), sin(turn)) * 0.041)
	for i: int in 13:
		var turn := TAU - PI * i / 12.0
		trough.append(Vector2(cos(turn), sin(turn)) * 0.0365)
	made.prism(trough, 0.44, Vector3(0, 0, -0.1), brass)
	for z: float in [0.11, -0.05, -0.24]:
		made.lathe([Vector2(0.0465, 0), Vector2(0.0465, 0.014), Vector2(0.037, 0.014), Vector2(0.037, 0), Vector2(0.0465, 0)], Vector3(0, 0, z), brass, Vector3(90, 0, 0), 28)
	made.lathe([Vector2(0.041, 0), Vector2(0.044, 0.04), Vector2(0.056, 0.085), Vector2(0.066, 0.1), Vector2(0.063, 0.101), Vector2(0.052, 0.085), Vector2(0.0385, 0.04), Vector2(0.0365, 0)], Vector3(0, 0, -0.32), brass, Vector3(-90, 0, 0), 32)
	for i: int in 11: # Chips on edge, waiting.
		made.cylinder(0.0315, 0.0058, Vector3(0, -0.003, 0.095 - i * 0.0068), "#b8232c r0.45" if i % 3 != 1 else "#f2ead2 r0.45", Vector3(90, 0, 0), 24)
	made.cylinder(0.034, 0.02, Vector3(0, 0, 0.115), "#c8452f r0.35", Vector3(90, 0, 0), 24)
	made.cylinder(0.006, 0.09, Vector3(0, 0, 0.16), brass, Vector3(90, 0, 0), 12)
	made.ball(Vector3.ONE * 0.036, Vector3(0, 0, 0.21), "#c8452f r0.35", Vector3.ZERO, 16)
	return made.build()
