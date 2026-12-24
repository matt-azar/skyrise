extends Prop
## The last place at the bar is taken: a coaster and a small card. A drink off the house list, set down here, is
## finished while nobody is looking, and the tip goes in the jar.

const PLACE := Vector3(0.0, 0.0045, 0.03)
const UNSEEN := 12.0 # Seconds with the player's back turned.
const JAR := Vector3(-0.17, 0, -0.06)

## The drink standing there, or finished.
var served := ""
var finished := false
var tips := 0

var _glass: BarGlass
var _left: Node3D
var _coins: Node3D
var _handle: Interactable
var _card_front: Label3D
var _wait := 0.0


func _ready() -> void:
	remember()
	cylinder(0.047, 0.004, PLACE + Vector3(0, -0.0025, 0), "#efe2c6 r0.85")
	lathe([Vector2(0.039, 0.0024), Vector2(0.0375, 0.003), Vector2(0.036, 0.0024)], PLACE + Vector3(0, -0.0025, 0), "#a8322a r0.8")
	var tent := pivot(Vector3(0.115, 0.0, -0.06))
	tent.rotation.y = -0.25
	for side: float in [-1.0, 1.0]:
		var leaf := box(Vector3(0.088, 0.054, 0.0012), Vector3(0, 0.0245, side * 0.0135), "#efe2c6 r0.8", tent)
		leaf.rotation.x = side * -0.45
		var line := words("RESERVED", 0.016, Vector3(0, 0.0255, side * 0.0149), Color("7a2220"), "bold", tent)
		line.rotation = Vector3(-0.45 * side, 0.0 if side > 0.0 else PI, 0) if side > 0.0 else Vector3(-0.45, PI, 0)
		if side > 0.0:
			_card_front = line
	var jar := part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.042, 0), Vector2(0.045, 0.004), Vector2(0.045, 0.095), Vector2(0.038, 0.108), Vector2(0.041, 0.118), Vector2(0.0395, 0.118), Vector2(0.036, 0.108), Vector2(0.043, 0.094), Vector2(0.043, 0.006), Vector2(0, 0.005)]), null, 28), JAR)
	jar.material_override = BarGlass.clear_glass()
	words("TIPS", 0.022, JAR + Vector3(0, 0.055, 0.0465), Color("f3e6c8"), "hand")
	_coins = pivot(JAR)
	_left = pivot(Vector3.ZERO)
	_handle = handle("", Vector3(0.17, 0.17, 0.15), PLACE + Vector3(0, 0.08, 0), _use)
	var clock := Timer.new()
	clock.wait_time = 0.5
	clock.timeout.connect(_look_away)
	add_child(clock)
	clock.start()
	tips = 1
	_show()


func capture() -> Variant:
	return {"served": served, "finished": finished, "tips": tips, "glass": _glass.capture() if _glass != null else {}}


func restore(state: Variant) -> void:
	served = String(state.served)
	finished = bool(state.finished)
	tips = int(state.tips)
	if not (state.glass as Dictionary).is_empty():
		_set_glass(BarGlass.from_state(state.glass))
	if not served.is_empty() and not finished: # The player went to another floor.
		_finish()
	_show()


func _use(player: Player) -> void:
	if finished:
		sound("bowling_bar_clink", PLACE, -12.0, 0.8)
		sound("bowling_bar_coin", JAR, -8.0)
		_set_glass(null)
		tips += 1
		served = ""
		finished = false
		_show()
		return
	var item := Hands.of(player).item
	if served.is_empty() and item != null and String(item.id).begins_with("drink:") and String(item.id).length() > 6:
		served = String(item.id).trim_prefix("drink:")
		var glass := item.data.glass as BarGlass
		Hands.of(player).give()
		item.remove_child(glass)
		glass.transform = Transform3D.IDENTITY
		item.queue_free()
		_set_glass(glass)
		_wait = 0.0
		sound("bowling_bar_set", PLACE, -10.0)
		_show()
	elif served.is_empty():
		Captions.say(self, "Reserved. The coaster is dry." if item == null else "Not one off the card.")


func _set_glass(glass: BarGlass) -> void:
	if _glass != null:
		_glass.queue_free()
	_glass = glass
	if glass != null:
		glass.position = PLACE
		add_child(glass)


func _look_away() -> void:
	_show_prompt()
	if served.is_empty() or finished:
		return
	var camera := get_viewport().get_camera_3d()
	var watched := camera != null and camera.is_position_in_frustum(to_global(PLACE)) and camera.global_position.distance_to(global_position) < 14.0
	if not watched:
		_wait += 0.5
	if _wait >= UNSEEN:
		_finish()
		_show()


func _finish() -> void:
	finished = true
	if _glass != null:
		_glass.sip(_glass.total())
		_glass.cherries = 0
		_glass.lemons = mini(_glass.lemons, 1)
		_glass.ice = mini(_glass.ice, 1)
		_glass._dress()
	Facts.put("bowling_bar.last_stool", served)
	for stool: Node in get_tree().get_nodes_in_group(&"bowling_bar_stool"):
		if (stool as Node3D).global_position.distance_to(global_position) < 1.5 and (stool as Node3D).global_position.distance_to(global_position) > 0.0:
			if _nearest(stool as Node3D):
				stool.call(&"swivel", 0.9, 0.1)


func _nearest(stool: Node3D) -> bool:
	for other: Node in get_tree().get_nodes_in_group(&"bowling_bar_stool"):
		if (other as Node3D).global_position.distance_to(global_position) < stool.global_position.distance_to(global_position):
			return false
	return true


func _show() -> void:
	for old: Node in _left.get_children() + _coins.get_children():
		old.queue_free()
	if finished:
		cylinder(0.019, 0.0024, Vector3(0.075, 0.0012, 0.055), "#c9ccd0 r0.25 m1", _left)
		var bill := rounded(Vector3(0.078, 0.0016, 0.034), 0.0005, Vector3(0.09, 0.001, 0.02), "#7f9070 r0.85", _left)
		bill.rotation.y = 0.35
		if served == "ivys":
			_card_front.text = "TUESDAY"
	for i: int in mini(tips * 2, 26):
		var coin := cylinder(0.0115, 0.002, Vector3(cos(i * 2.4) * 0.026, 0.0075 + (i / 5) * 0.0028 + 0.0008 * (i % 5), sin(i * 2.4) * 0.026), "#c9ccd0 r0.28 m1" if i % 3 > 0 else "#b8743c r0.3 m1", _coins)
		coin.rotation = Vector3(0.15 * sin(i * 1.7), 0, 0.15 * cos(i * 2.9))
	if tips > 2:
		var fold := box(Vector3(0.045, 0.028, 0.001), Vector3(0.0, 0.034, 0.0), "#7f9070 r0.85", _coins)
		fold.rotation = Vector3(0.5, 0.6, 0.3)
	_show_prompt()


func _show_prompt() -> void:
	_handle.enabled = served.is_empty() or finished
	var item := Hands.carried(self)
	if finished:
		_handle.prompt = "Clear the glass"
	elif item != null and String(item.id).begins_with("drink:"):
		_handle.prompt = "Serve it here"
	else:
		_handle.prompt = "Look at the card"
