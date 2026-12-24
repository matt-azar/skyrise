class_name CasinoLoungeDishPit
extends Prop
## The dish pit: a rack of dirty plates and a sprayer on a spring. Sweep it over them until
## they shine. Plates left here by the player join the rack.
##
## The origin is on the floor, and the dishwasher stands at +Z.

const TOP := 0.9
const PLATES := 8
const RADIUS := 0.105 # What the water covers.
const SCRUB := 1.9 # Dirt it takes off in a second.

var dirt: Array[float] = []
var washed := 0

var _station: PropStation
var _grime: Array[Node3D] = []
var _head: Node3D
var _jet: MeshInstance3D
var _spray: AudioStreamPlayer3D
var _hose: MeshInstance3D
var _at := Vector2(0, 0)
var _down := false


func _ready() -> void:
	remember()
	for i: int in PLATES:
		dirt.append(1.0)
		var plate := pivot(_place(i))
		plate.rotation.x = PI / 2.0 - 0.3
		HotelFood.turned(plate, [0.0, 0.0, 0.08, 0.0, 0.085, 0.004, 0.118, 0.014, 0.12, 0.017, 0.115, 0.017, 0.086, 0.01, 0.0, 0.01], Vector3.ZERO, "#ecdcb6 r0.15", 20)
		CasinoLoungeJoin.join(plate)
		var muck := pivot(Vector3(0, 0.0105, 0), plate)
		for k: int in 5:
			HotelFood.ball(muck, Vector3(0.03 + 0.012 * (k % 3), 0.004, 0.024 + 0.01 * (k % 2)), Vector3(cos(k * 2.4 + i) * 0.045 * (k % 3) / 1.4, 0, sin(k * 2.4 + i) * 0.045 * (k % 3) / 1.4), ["#7a4a22 r0.5", "#a02a14 r0.4", "#e88a1c r0.5"][(k + i) % 3], 9)
		CasinoLoungeJoin.join(muck, 9.0)
		_grime.append(muck)
	_head = pivot(Vector3(0, 1.45, 0.24))
	tube([Vector3(0, 0.1, 0.02), Vector3(0, 0.03, 0.0), Vector3(0, -0.03, -0.03)], 0.014, "#17130f r0.4", _head)
	lathe([Vector2(0, 0), Vector2(0.028, 0), Vector2(0.02, 0.035), Vector2(0, 0.036)], Vector3(0, -0.06, -0.035), "chrome", _head)
	_jet = part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.012, 1.0), Vector2(0, 1.0)]), Blocks.material("#dff2f6 r0.1 a0.35"), 10), Vector3.ZERO, _head)
	_jet.visibility_range_end = 0.0
	_jet.hide()
	_station = station("Wash the dishes", "", Vector3(1.0, 0.7, 0.4), Vector3(0, 1.15, 0.15), Vector3(0, 1.72, 0.78), Vector3(0, 1.08, -0.05))
	_station.wants_mouse = true
	_station.field_of_view = 58.0
	_station.began.connect(_start)
	_station.finished.connect(func() -> void:
		set_process(false)
		_down = false
		_water(false)
		_head.position = Vector3(0, 1.45, 0.24))
	_station.pressed.connect(_on_pressed)
	_spray = loop("loop_casino_lounge_spray", Vector3(0, 1.2, 0), -10.0, 10.0)
	set_process(false)
	_show()
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return {"dirt": dirt, "washed": washed}


func restore(state: Variant) -> void:
	washed = int(state.get("washed", 0))
	var old: Array = state.get("dirt", dirt)
	for i: int in PLATES:
		dirt[i] = float(old[i])
	_show()


static func _place(i: int) -> Vector3:
	return Vector3(-0.42 + (i % 4) * 0.28, TOP + 0.13 + 0.25 * (i / 4), 0.02 - 0.17 * (i / 4))


func _start() -> void:
	var player := _station.player
	if CasinoLoungePlate.in_hand(player) != null:
		Hands.of(player).discard()
		var cleanest := 0
		for i: int in PLATES:
			if dirt[i] < dirt[cleanest]:
				cleanest = i
		dirt[cleanest] = 1.0
		sound("hotel_china", _place(cleanest), -6.0)
	elif dirt.max() <= 0.0: # Somebody brings more.
		dirt.fill(1.0)
		sound("hotel_china", Vector3(0, TOP, 0), -6.0)
	_show()
	_station.say_hint("Aim with the mouse or WASD, and hold to spray   [Q]  Dry your hands")
	set_process(true)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var camera := get_viewport().get_camera_3d()
		var from := to_local(camera.project_ray_origin((event as InputEventMouseMotion).position))
		var way := global_basis.inverse() * camera.project_ray_normal((event as InputEventMouseMotion).position)
		var hit: Variant = Plane(Vector3(0, 0.45, 0.89).normalized(), Vector3(0, TOP + 0.25, -0.06)).intersects_ray(from, way)
		if hit != null:
			_at = Vector2((hit as Vector3).x, (hit as Vector3).y - TOP - 0.25)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_down = (event as InputEventMouseButton).pressed
	elif event.is_action_pressed(&"extra"):
		_station.leave()


func _process(delta: float) -> void:
	var stick := _station.stick()
	aim(_at + Vector2(stick.x, -stick.y) * delta * 0.7, delta, _down or _station.is_held())


## Points the sprayer, counted from the middle of the rack, and lets it run.
func aim(to: Vector2, delta: float, running: bool) -> void:
	_at = to.clamp(Vector2(-0.55, -0.24), Vector2(0.55, 0.24))
	var target := Vector3(_at.x, TOP + 0.25 + _at.y, -0.06 - 0.35 * _at.y)
	_head.position = Vector3(_at.x * 0.75, 1.52, 0.34)
	var nozzle := Vector3(0, -0.06, -0.035)
	var way := target - _head.position - nozzle
	_jet.position = nozzle + way
	_jet.basis = Basis(Quaternion(Vector3.UP, -way.normalized())) * Basis.from_scale(Vector3(1, way.length(), 1))
	_water(running)
	if not running:
		return
	var before := dirt.max() as float
	for i: int in PLATES:
		if dirt[i] > 0.0 and target.distance_to(_place(i)) < RADIUS + 0.05:
			dirt[i] = maxf(dirt[i] - SCRUB * delta, 0.0)
			if dirt[i] <= 0.0:
				washed += 1
				sound("hotel_clink", _place(i), -8.0, 1.2 + 0.05 * i)
	_show()
	if before > 0.0 and dirt.max() <= 0.0:
		Casino.pay(self, 2)
		Captions.say(self, "Eight plates, eight moons. Two chips from the till.")


func _water(running: bool) -> void:
	_jet.visible = running
	if running != _spray.playing:
		if running:
			_spray.play()
		else:
			_spray.stop()


func _show() -> void:
	for i: int in PLATES:
		_grime[i].visible = dirt[i] > 0.0
		_grime[i].scale = Vector3.ONE * lerpf(0.4, 1.0, dirt[i])
