extends Prop
## A dumbwaiter to the workrooms below. Whatever it is sent for, it brings back
## something slightly different.

const LOADS: Array[String] = ["nothing", "tea", "biscuits", "crate"]
const TRIP := 5.0

var load_now := 1
var trips := 0
var is_open := false

var _hatch: Node3D
var _car: Node3D
var _things: Node3D
var _door_handle: Interactable
var _busy := false
var _lamp: MeshInstance3D


func _ready() -> void:
	remember()
	_car = pivot(Vector3(0, 0.98, 0.02))
	box(Vector3(0.62, 0.02, 0.5), Vector3.ZERO, "#8c7a5c r0.8", _car)
	box(Vector3(0.62, 0.62, 0.015), Vector3(0, 0.32, -0.24), "#5c4a35 r0.8", _car)
	_things = pivot(Vector3(0, 0.01, 0), _car)
	_hatch = pivot(Vector3(0, 1.3, 0.31))
	rounded(Vector3(0.68, 0.66, 0.025), 0.006, Vector3.ZERO, "museum_walnut", _hatch)
	rounded(Vector3(0.2, 0.025, 0.03), 0.008, Vector3(0, -0.24, 0.025), "museum_brass", _hatch)
	_door_handle = handle("", Vector3(0.66, 0.64, 0.06), Vector3.ZERO, func(_player: Player) -> void: _slide(not is_open), _hatch)
	box(Vector3(0.09, 0.16, 0.012), Vector3(0.42, 1.3, 0.33), "museum_brass")
	cylinder(0.02, 0.02, Vector3(0.42, 1.27, 0.34), "#7a2a22 r0.4").rotation.x = PI / 2.0
	_lamp = cylinder(0.011, 0.012, Vector3(0.42, 1.345, 0.34), "#3a2414 r0.3")
	_lamp.rotation.x = PI / 2.0
	handle("Ring for the workroom", Vector3(0.1, 0.17, 0.05), Vector3(0.42, 1.3, 0.35), func(_player: Player) -> void: send())
	_fill()
	_slide(false, true)


func capture() -> Dictionary:
	return {"load": load_now, "trips": trips, "open": is_open}


func restore(state: Dictionary) -> void:
	load_now = clampi(int(state.get("load", 1)), 0, LOADS.size() - 1)
	trips = int(state.get("trips", 0))
	_fill()
	_slide(bool(state.get("open", false)), true)


func send() -> void:
	if _busy:
		return
	_busy = true
	sound("museum_off_bell", Vector3(0.3, 1.3, 0.3), -8.0)
	_lamp.mesh = Blocks.cylinder_mesh(Vector3(0.022, 0.012, 0.022), "neon_amber")
	if is_open:
		_slide(false)
		await get_tree().create_timer(0.6, false).timeout
	_door_handle.enabled = false
	var motor := loop("loop_museum_off_lift", Vector3(0, 1.2, 0), -6.0)
	motor.play()
	var home := _car.position.y
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_car, "position:y", home - 0.9, TRIP / 2.0)
	tween.tween_callback(func() -> void:
		trips += 1
		load_now = 1 + trips % 3
		_fill())
	tween.tween_property(_car, "position:y", home, TRIP / 2.0)
	await tween.finished
	motor.queue_free()
	sound("museum_off_thud", Vector3(0, 1, 0), -10.0, 1.3)
	_lamp.mesh = Blocks.cylinder_mesh(Vector3(0.022, 0.012, 0.022), "#3a2414 r0.3")
	_door_handle.enabled = true
	_busy = false


func _slide(open: bool, instant := false) -> void:
	is_open = open
	_door_handle.prompt = "Close hatch" if open else "Open hatch"
	var height := 1.9 if open else 1.3
	if instant:
		_hatch.position.y = height
		return
	sound("museum_off_drawer", Vector3(0, 1.3, 0.3), -8.0, 0.8)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_hatch, "position:y", height, 0.4)


func _fill() -> void:
	for old: Node in _things.get_children():
		old.queue_free()
	match LOADS[load_now]:
		"tea":
			box(Vector3(0.4, 0.012, 0.28), Vector3(0, 0.006, 0), "museum_brass", _things)
			_cup(pivot(Vector3(0, 0.012, 0), _things))
			handle("Take the tea", Vector3(0.2, 0.16, 0.2), Vector3(0, 0.08, 0), _take_tea, _things)
		"biscuits":
			cylinder(0.09, 0.09, Vector3(0, 0.045, 0), "#7a2a22 r0.35", _things)
			cylinder(0.092, 0.02, Vector3(0, 0.095, 0), "museum_brass", _things)
			handle("Take a cookie", Vector3(0.22, 0.16, 0.22), Vector3(0, 0.08, 0), _take_cookie, _things)
		"crate":
			box(Vector3(0.42, 0.24, 0.3), Vector3(0, 0.12, 0), "#8d7448 r0.9", _things)
			words("HALL OF\nTHE PRESENT", 0.045, Vector3(0, 0.12, 0.153), Color("2a2622"), "typed", _things)
			handle("Look in the crate", Vector3(0.42, 0.26, 0.3), Vector3(0, 0.13, 0), func(_player: Player) -> void:
				Captions.say(self, "Forty blank labels, beautifully lettered with a single word: \"Here.\""), _things)


func _take_tea(player: Player) -> void:
	var tea := Held.new(&"tea", "Cup of tea", Vector3(0.12, 0.08, 0.12))
	_cup(tea)
	tea.verb = "Drink"
	tea.on_use = func(by: Player) -> void:
		Sounds.play(by.camera, "slurp", Vector3(0, -0.1, -0.2), -14.0)
		Captions.say(by, "Still hot. Two sugars, which is how you take it.")
		Hands.of(by).discard()
	Hands.of(player).take(tea)
	load_now = 0
	_fill()


func _take_cookie(player: Player) -> void:
	var cookie := Held.new(&"cookie", "Ammonite cookie", Vector3(0.07, 0.02, 0.07))
	cylinder(0.034, 0.012, Vector3(0, 0.006, 0), "#b98a4e r0.9", cookie)
	var spiral: Array[Vector3] = []
	for i: int in 22:
		var angle := i * 0.62
		spiral.append(Vector3(cos(angle), 0, sin(angle)) * (0.004 + i * 0.0012) + Vector3(0, 0.013, 0))
	tube(spiral, 0.002, "#8a5f30 r0.9", cookie)
	cookie.verb = "Eat"
	cookie.on_use = func(by: Player) -> void:
		Sounds.play(by.camera, "bite", Vector3(0, -0.1, -0.2), -12.0)
		Captions.say(by, "Ginger. Pressed in the shape of an ammonite.")
		Hands.of(by).discard()
	Hands.of(player).take(cookie)


func _cup(parent: Node3D) -> void:
	lathe([Vector2(0, 0.004), Vector2(0.03, 0.004), Vector2(0.062, 0.014), Vector2(0.064, 0.017), Vector2(0.03, 0.008), Vector2(0, 0.008)], Vector3.ZERO, "#efe9da r0.2", parent)
	lathe([Vector2(0.018, 0.008), Vector2(0.03, 0.02), Vector2(0.04, 0.062), Vector2(0.037, 0.062), Vector2(0.028, 0.024), Vector2(0, 0.022)], Vector3.ZERO, "#efe9da r0.2", parent)
	cylinder(0.0355, 0.002, Vector3(0, 0.054, 0), "#5a2f14 r0.1", parent)
	tube([Vector3(0.037, 0.052, 0), Vector3(0.058, 0.048, 0), Vector3(0.056, 0.03, 0), Vector3(0.034, 0.026, 0)], 0.0035, "#efe9da r0.2", parent)
