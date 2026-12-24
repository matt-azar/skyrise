extends Prop
## Two long heated rollers. Feed in a damp sheet and it comes out flat, folds
## itself over the tray and is ready to take.

const TAKES := 4.5

var running := false
var ready_sheets := 0

var _rollers: Array[Node3D] = []
var _cloth_in: MeshInstance3D
var _cloth_out: MeshInstance3D
var _stack: Node3D
var _tray: Interactable
var _switch: Interactable
var _feeding := -1.0
var _hum: AudioStreamPlayer3D
var _steam: CPUParticles3D


func _ready() -> void:
	remember()
	for i: int in 2:
		var roller := pivot(Vector3(0, 1.0 + 0.21 * i, 0))
		var shell := cylinder(0.1, 1.8, Vector3.ZERO, "#ece5d6 r0.95" if i == 1 else "#b8bcc0 r0.18 m1", roller)
		shell.rotation.z = PI / 2.0
		for side: float in [-1.0, 1.0]:
			var end := cylinder(0.06, 0.05, Vector3(side * 0.92, 0, 0), "hotel_brass", roller)
			end.rotation.z = PI / 2.0
			box(Vector3(0.012, 0.09, 0.014), Vector3(side * 0.95, 0, 0), "#1c1a18 r0.5", roller)
		_rollers.append(roller)
	_cloth_in = box(Vector3(1.3, 0.006, 0.5), Vector3(0, 1.107, 0.36), "#ece5d6 r0.95")
	_cloth_out = box(Vector3(1.3, 0.006, 0.5), Vector3(0, 1.107, -0.36), "#ece5d6 r0.95")
	_cloth_in.hide()
	_cloth_out.hide()
	_stack = pivot(Vector3(0.62, 0.832, 0.42))
	_switch = handle("", Vector3(0.18, 0.22, 0.12), Vector3(1.06, 1.27, 0.37), func(_player: Player) -> void: _run(not running))
	_steam = HotelFood.steam(self, Vector3(0, 1.2, 0), 0.4, 18, 0.3)
	_hum = loop("loop_hotel_washer", Vector3(0, 1, 0), -18.0, 9.0)
	_hum.pitch_scale = 1.5
	handle("Feed the mangle", Vector3(1.7, 0.35, 0.3), Vector3(0, 1.12, 0.2), _feed)
	_tray = handle("Take the folded sheet", Vector3(0.42, 0.24, 0.34), Vector3(0.62, 0.93, 0.44), func(player: Player) -> void:
		if ready_sheets <= 0:
			return
		ready_sheets -= 1
		Hands.of(player).take(HotelSupply.make("linen"))
		Captions.say(self, "Flat, warm and square. It goes on the shelves, or on a bed.")
		_show())
	Blocks.light_from_probes(self)
	HotelFood.rest_when_far(self)
	_show()


func capture() -> Variant:
	return {"running": running, "ready": ready_sheets}


func restore(state: Variant) -> void:
	ready_sheets = int((state as Dictionary).ready)
	_run(bool((state as Dictionary).running), true)


func _run(now: bool, quietly := false) -> void:
	running = now
	if not quietly:
		sound("breaker", Vector3(1.06, 1.28, 0.2), -12.0)
	_show()


func _show() -> void:
	_switch.prompt = "Stop the mangle" if running else "Start the mangle"
	_steam.emitting = running
	if running != _hum.playing:
		_hum.playing = running
	_tray.enabled = ready_sheets > 0
	_tray.collision_layer = Interactable.LAYER if ready_sheets > 0 else 0
	for old: Node in _stack.get_children():
		old.queue_free()
	for i: int in ready_sheets:
		HotelFood.soft(_stack, Vector3(0.38, 0.05, 0.3), 0.018, Vector3(0, 0.026 + 0.052 * i, 0), "#ece5d6 r0.95")


func _feed(player: Player) -> void:
	if _feeding >= 0.0:
		Captions.say(self, "It is still pulling the last one.")
	elif Hands.has(self, "washed"):
		Hands.of(player).discard()
		_feeding = 0.0
		sound("page", Vector3(0, 1.1, 0.3), -8.0, 0.7)
		if not running:
			_run(true)
	elif Hands.has(self, "sheet"):
		Captions.say(self, "It wants washing first.")
	elif Hands.has(self, "linen"):
		Captions.say(self, "It can't get any flatter.")
	else:
		Captions.say(self, "Hot rollers. Mind your fingers. Damp sheets go in here.")


func _process(delta: float) -> void:
	if not running:
		return
	_rollers[0].rotation.x -= delta * 2.4
	_rollers[1].rotation.x += delta * 2.4
	if _feeding < 0.0:
		return
	_feeding += delta / TAKES
	var gone := clampf(_feeding, 0.0, 1.0)
	_cloth_in.visible = gone < 0.95
	_cloth_in.scale.z = maxf(1.0 - gone, 0.02)
	_cloth_in.position.z = 0.11 + 0.25 * (1.0 - gone)
	_cloth_out.visible = gone > 0.05
	_cloth_out.scale.z = maxf(gone, 0.02)
	_cloth_out.position.z = -0.11 - 0.25 * gone
	if _feeding >= 1.0:
		_feeding = -1.0
		_cloth_in.hide()
		_cloth_out.hide()
		ready_sheets += 1
		sound("page", Vector3(0, 1.0, -0.3), -8.0, 0.8)
		_show()
