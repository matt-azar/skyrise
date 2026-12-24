extends KitchenProp
## Cold on the left, hot on the right, and paper cups on the side.

const TAPS: Array[Vector3] = [Vector3(-0.07, 0.93, 0.185), Vector3(0.07, 0.93, 0.185)]
const FILL_SPEED := 0.45

var running := -1

var _taps: Array[Interactable] = []
var _levers: Array[Node3D] = []
var _stream: MeshInstance3D
var _hiss: AudioStreamPlayer3D
var _cup: KitchenCup
var _left := 0.0


func _ready() -> void:
	watch(2.8)
	for i: int in 2:
		var lever := pivot(TAPS[i] + Vector3(0, 0.03, 0))
		box(Vector3(0.026, 0.012, 0.05), Vector3(0, 0, 0.012), "#3c6f96 r0.4" if i == 0 else "#d88a28 r0.4", lever)
		_levers.append(lever)
		_taps.append(handle("", Vector3(0.11, 0.2, 0.12), TAPS[i] + Vector3(0, -0.05, 0.01), func(player: Player) -> void: pour(i, player)))
	_stream = cylinder(0.0035, 0.13, Vector3.ZERO, "#d8ecf4 r0.05 a0.55")
	_stream.hide()
	_hiss = loop("loop_water_tap", TAPS[0], -16.0, 8.0)
	handle("Take a paper cup", Vector3(0.09, 0.36, 0.09), Vector3(0.205, 0.92, 0.04), func(player: Player) -> void:
		Hands.of(player).take(Kitchen.make("paper_cup"))
		sound("rustle", Vector3(0.2, 0.8, 0.04), -14.0, 1.4))


func _busy() -> bool:
	return running >= 0


func pour(which: int, player: Player) -> void:
	if running >= 0:
		return
	running = which
	_left = 2.0
	var hands := Hands.of(player)
	if hands.item is KitchenCup and not (hands.item as KitchenCup).is_full():
		_cup = hands.give() as KitchenCup
		add_child(_cup)
		_cup.position = TAPS[which] + Vector3(0, -0.15, 0)
		Blocks.light_from_probes(_cup)
		_left = 1.0 / FILL_SPEED + 0.5
	else:
		_left = 0.6
	_levers[which].rotation.x = 0.5
	_stream.position = TAPS[which] + Vector3(0, -0.075, 0)
	_stream.show()
	_hiss.play()
	_bubble()
	wake()


func _process(delta: float) -> void:
	var held := Hands.carried(self)
	for i: int in 2:
		var kind := "cold" if i == 0 else "hot"
		_taps[i].enabled = running < 0
		_taps[i].prompt = "Fill with %s water" % kind if held is KitchenCup and not (held as KitchenCup).is_full() else "Press the %s tap" % kind
	if running < 0:
		return
	_left -= delta
	if _cup != null and not _cup.is_full():
		_cup.pour("Water", Color("c8dfe6"), delta * FILL_SPEED, running == 1)
		if _cup.is_full():
			_left = 0.0
	if _left <= 0.0:
		_stop()


func _stop() -> void:
	_levers[running].rotation.x = 0.0
	running = -1
	_stream.hide()
	_hiss.stop()
	if _cup != null:
		remove_child(_cup)
		Hands.of(Kitchen.player_near(self)).take(_cup)
		_cup = null
	wake()


## Air goes up as water comes down.
func _bubble() -> void:
	await get_tree().create_timer(0.7, false).timeout
	if not is_inside_tree():
		return
	sound("glug", Vector3(0, 1.3, 0), -8.0, randf_range(0.9, 1.1))
	for i: int in 5:
		var size := randf_range(0.012, 0.026)
		var bubble := ball(size, Vector3(randf_range(-0.05, 0.05), 1.1, randf_range(-0.05, 0.05)), "#f4fbff r0.05 a0.5")
		var rise := create_tween()
		rise.tween_interval(i * 0.09)
		rise.tween_property(bubble, "position:y", 1.4, 0.55).set_trans(Tween.TRANS_SINE)
		rise.tween_callback(bubble.queue_free)
