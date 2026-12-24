class_name DinerYardSafe
extends Prop
## Mel's safe. It opens with the day the place did: May 17, 1951, or 5, 17, 51. A
## drawer, the plans and the payroll all know it.

const NUMBERS: Array[int] = [5, 17, 51]
const MARKS := 60
const DOOR := Vector3(0, 0.44, 0.27)
const HINT := "[A] [D]  Turn the dial      [E]  Set a number      [Esc]  Step back"

var number := 0
var chosen: Array[int] = []
var is_unlocked := false
var is_open := false

var _door: Node3D
var _dial: Node3D
var _wheel: Node3D
var _station: PropStation
var _pull: Interactable
var _inside: Array[Interactable] = []
var _shown := 0.0
var _held := 0.0
var _next := 0.0


func _ready() -> void:
	remember()
	_door = pivot(DOOR + Vector3(-0.27, 0, 0))
	var made := BowlingAssembly.new()
	const PAINT := "#2f5f5c r0.35 m0.35"
	made.rounded(Vector3(0.53, 0.6, 0.06), 0.014, Vector3(0.27, 0, 0), PAINT)
	made.rounded(Vector3(0.45, 0.52, 0.012), 0.005, Vector3(0.27, 0, 0.032), PAINT)
	for side: float in [-1.0, 1.0]:
		made.box(Vector3(0.41, 0.003, 0.002), Vector3(0.27, side * 0.24, 0.039), "#d8b25a r0.4 m0.7")
		made.box(Vector3(0.003, 0.48, 0.002), Vector3(0.27 + side * 0.205, 0, 0.039), "#d8b25a r0.4 m0.7")
		made.cylinder(0.015, 0.1, Vector3(-0.004, side * 0.2, 0.022), "chrome", Vector3.ZERO, 14)
		made.cylinder(0.015, 0.05, Vector3(0.545, side * 0.16, -0.008), "chrome", Vector3(0, 0, 90), 14)
	made.prism(PackedVector2Array([Vector2(-0.008, 0.014), Vector2(0.008, 0.014), Vector2(0, -0.004)]), 0.003, Vector3(0.27, 0.182, 0.04), "#f2e6c4 r0.5")
	part(made.build(), Vector3.ZERO, _door)
	words("STEADFAST  No. 4", 0.022, Vector3(0.27, 0.212, 0.0405), Color("e2c274"), "deco", _door)
	_dial = pivot(Vector3(0.27, 0.075, 0.04), _door)
	var sheet := ManagerSheet.new(Vector2i(512, 512), _paint_dial)
	add_child(sheet)
	var turned := BowlingAssembly.new()
	turned.cylinder(0.094, 0.01, Vector3.ZERO, "#111315 r0.3", Vector3(90, 0, 0), 40)
	turned.lathe([Vector2(0.036, 0.004), Vector2(0.032, 0.03), Vector2(0.026, 0.035), Vector2(0, 0.035)], Vector3.ZERO, "chrome", Vector3(90, 0, 0), 24)
	part(turned.build(), Vector3.ZERO, _dial)
	part(ManagerParts.disc(0.09, sheet.material(0.35, 0.1)), Vector3(0, 0, 0.0062), _dial)
	_wheel = pivot(Vector3(0.27, -0.12, 0.05), _door)
	var spokes := BowlingAssembly.new()
	for i: int in 4:
		var way := Vector3(sin(TAU * i / 4.0), cos(TAU * i / 4.0), 0)
		spokes.tube([Vector3.ZERO, way * 0.07], 0.006, "chrome", 8)
		spokes.ball(Vector3.ONE * 0.022, way * 0.072, "#c4202b r0.3")
	spokes.cylinder(0.018, 0.03, Vector3.ZERO, "chrome", Vector3(90, 0, 0), 18)
	part(spokes.build(), Vector3.ZERO, _wheel)
	_pull = handle("", Vector3(0.54, 0.6, 0.1), Vector3(0.27, 0, 0), func(_by: Player) -> void: swing(not is_open), _door)
	_pull.name = "Door"
	_station = station("Try the safe", HINT, Vector3(0.52, 0.58, 0.1), DOOR + Vector3(0, 0, 0.04), DOOR + Vector3(0, 0.42, 0.62), DOOR + Vector3(0, 0.03, 0))
	_station.field_of_view = 45.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		chosen.clear()
		set_process(true))
	_station.finished.connect(func() -> void: set_process(false))
	_fill()
	_apply()
	set_process(false)
	Blocks.light_from_probes(self)


func _paint_dial(on: Control) -> void:
	var middle := on.size / 2.0
	var ink := Color(0.95, 0.92, 0.82)
	on.draw_rect(Rect2(Vector2.ZERO, on.size), Color(0.055, 0.06, 0.065))
	for i: int in MARKS:
		var way := Vector2.UP.rotated(TAU * i / MARKS)
		on.draw_line(middle + way * 250.0, middle + way * (212.0 if i % 5 == 0 else 228.0), ink, 5.0 if i % 5 == 0 else 3.0, true)
		if i % 5 == 0:
			on.draw_set_transform(middle, TAU * i / MARKS)
			ManagerSheet.text(on, str(i), Vector2(0, -164), "sign", 46, ink, HORIZONTAL_ALIGNMENT_CENTER, 90.0)
			on.draw_set_transform(Vector2.ZERO)


## What Mel locks up: Friday's pay, a pie account, and a small can of paint.
func _fill() -> void:
	var pay := BowlingAssembly.new()
	for i: int in 4:
		pay.rounded(Vector3(0.15, 0.012, 0.09), 0.003, Vector3(-0.1 + 0.012 * i, 0.215 + 0.013 * i, 0.06), "#c9a56a r0.85", Vector3(0, 6.0 * i - 8.0, 0))
	pay.box(Vector3(0.46, 0.012, 0.36), Vector3(0, 0.45, 0.03), "#6d7577 r0.5")
	pay.rounded(Vector3(0.2, 0.09, 0.15), 0.01, Vector3(-0.1, 0.501, 0.04), "#8d9599 r0.4 m0.6")
	part(pay.build(), Vector3.ZERO)
	var envelopes := handle("Look at the pay envelopes", Vector3(0.2, 0.08, 0.14), Vector3(-0.09, 0.235, 0.07), func(_by: Player) -> void:
		Captions.say(self, "Dot, Skip, June, Walter. Friday's pay, four envelopes. Each has a silver dollar extra."))
	var cash := handle("Look in the cash box", Vector3(0.22, 0.12, 0.17), Vector3(-0.1, 0.51, 0.05), func(_by: Player) -> void:
		var diner := Diner.of(self)
		Captions.say(self, "Tonight's tips so far: %s. Mel counts them twice and rounds up." % Diner.money(diner.tips() if diner != null else 0)))
	var pies := Document.new()
	pies.name = "Pies"
	pies.text = "diner_yard/pie_account"
	pies.position = Vector3(0.12, 0.215, 0.05)
	pies.rotation.y = -0.1
	add_child(pies)
	var can := handle("Look at the little can", Vector3(0.1, 0.12, 0.1), Vector3(0.12, 0.51, 0.08), func(_by: Player) -> void:
		Captions.say(self, "Star white, the last of it. On the lid: for whatever that is. If it stays."))
	var tin := BowlingAssembly.new()
	tin.lathe([Vector2(0, -0.045), Vector2(0.036, -0.045), Vector2(0.036, 0.03), Vector2(0.039, 0.032), Vector2(0.039, 0.037), Vector2(0.03, 0.037), Vector2(0.028, 0.033), Vector2(0, 0.033)], Vector3.ZERO, "#c2c7c9 r0.3 m0.85", Vector3.ZERO, 22)
	tin.cylinder(0.0365, 0.045, Vector3(0, -0.01, 0), "#1c2b4a r0.6", Vector3.ZERO, 22)
	part(tin.build(), Vector3.ZERO, can)
	_inside = [envelopes, cash, can, pies]


func tick(by: int) -> void:
	number = posmod(number + by, MARKS)
	sound("click", DOOR, -20.0, randf_range(1.5, 1.7))


## Sets the number under the arrow. After three, the safe knows.
func choose() -> bool:
	chosen.append(number)
	sound("switch", DOOR, -13.0, 0.6)
	if chosen.size() < NUMBERS.size():
		Captions.say(self, "  ".join(chosen.map(func(one: int) -> String: return str(one)) as Array[String]) + "  ...")
		return false
	if chosen == NUMBERS:
		is_unlocked = true
		fact("diner_safe")
		sound("diner_yard_breaker", DOOR, -6.0, 0.7)
		create_tween().tween_property(_wheel, ^"rotation:z", -TAU * 0.5, 0.6).set_trans(Tween.TRANS_CUBIC)
		_station.leave()
		swing(true)
		return true
	chosen.clear()
	Captions.say(self, "It stays shut.")
	return false


func swing(open: bool, at_once := false) -> void:
	is_open = open
	_apply()
	var to := deg_to_rad(-112) if open else 0.0
	if at_once:
		_door.rotation.y = to
		return
	sound("creak" if open else "breaker", DOOR, -14.0, 0.7)
	create_tween().tween_property(_door, ^"rotation:y", to, 0.9).set_trans(Tween.TRANS_SINE)


func _apply() -> void:
	DinerYard.allow(_station, not is_unlocked)
	DinerYard.allow(_pull, is_unlocked)
	_pull.prompt = "Close the safe" if is_open else "Open the safe"
	for thing: Interactable in _inside:
		DinerYard.allow(thing, is_open)


func _on_pressed(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"left"):
		tick(1)
	elif event.is_action_pressed(&"right"):
		tick(-1)
	elif event.is_action_pressed(&"interact"):
		choose()
	elif event is InputEventMouseButton and event.is_pressed():
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_WHEEL_UP:
				tick(1)
			MOUSE_BUTTON_WHEEL_DOWN:
				tick(-1)


func _process(delta: float) -> void:
	_shown += angle_difference(_shown, TAU * number / MARKS) * (1.0 - exp(-22.0 * delta))
	_dial.rotation.z = _shown
	var push := _station.stick().x
	if absf(push) < 0.5:
		_held = 0.0
		return
	_held += delta
	_next -= delta
	if _held > 0.4 and _next <= 0.0:
		_next = 0.07
		tick(-1 if push > 0.0 else 1)


func capture() -> Variant:
	return {"unlocked": is_unlocked, "open": is_open}


func restore(state: Variant) -> void:
	is_unlocked = bool(state.get("unlocked", false))
	swing(bool(state.get("open", false)), true)
