extends Prop
## A mall fountain. A wish costs a coin, and there is always one more coin.

const ANSWERS: Array[String] = ["Plink.", "The ripples take a moment too long to stop.", "It lands on the others.", "Heads.", "Tails.", "You do not hear it land.", "Something at the bottom moves over to make room."]

var coins := 0

var _coins: Node3D
var _water: MeshInstance3D
var _clock := 0.0


func _ready() -> void:
	remember()
	_coins = pivot(Vector3(0, 0.13, 0))
	_water = cylinder(1.21, 0.01, Vector3(0, 0.4, 0), "#2f8f94 r0.04 a0.55")
	for i: int in 5:
		var angle := TAU * i / 5.0
		var out := Vector3(cos(angle), 0, sin(angle))
		tube([out * 0.1 + Vector3.UP * 1.02, out * 0.28 + Vector3.UP * 1.16, out * 0.5 + Vector3.UP * 1.02, out * 0.64 + Vector3.UP * 0.72, out * 0.7 + Vector3.UP * 0.4], 0.012, "#d8f4f8 r0.05 a0.45")
	loop("loop_water_tap", Vector3(0, 0.5, 0), -15.0, 16.0).autoplay = true
	FloorManager.when_complete((get_child(get_child_count() - 1) as AudioStreamPlayer3D).play)
	lamp(Vector3(0, 0.75, 0), Color("60e0d8"), 1.3, 4.0)
	for side: float in [1.0, -1.0]:
		handle("Toss a coin", Vector3(2.0, 0.5, 0.5), Vector3(0, 0.55, side * 1.35), _toss)
		handle("Toss a coin", Vector3(0.5, 0.5, 2.0), Vector3(side * 1.35, 0.55, 0), _toss)
	for i: int in 26:
		_add_coin(i)


func capture() -> Variant:
	return coins


func restore(state: Variant) -> void:
	for i: int in range(coins, mini(int(state), 120)):
		_add_coin(26 + i)
	coins = int(state)


func _add_coin(i: int) -> Node3D:
	var out := 0.42 + 0.72 * fposmod(i * 0.618, 1.0)
	return cylinder(0.012, 0.003, Vector3(cos(i * 2.4) * out, 0, sin(i * 2.4) * out), ["#c88848 r0.3 m0.8", "#c8c8c0 r0.3 m0.8"][i % 2], _coins)


func _toss(player: Player) -> void:
	coins += 1
	var number := coins
	var coin := _add_coin(26 + number)
	var end := coin.position
	var from := _coins.to_local(player.camera.global_position + Vector3.DOWN * 0.2)
	coin.position = from
	var fly := func(part_done: float) -> void:
		coin.position = from.lerp(end + Vector3.UP * 0.27, part_done) + Vector3.UP * sin(part_done * PI) * 0.5
		coin.rotation.x = part_done * 25.0
	var tween := create_tween()
	tween.tween_method(fly, 0.0, 1.0, 0.7)
	tween.tween_callback(func() -> void:
		sound("ice_drop", end, -12.0, 0.6)
		coin.rotation = Vector3.ZERO)
	tween.tween_property(coin, "position", end, 0.6)
	tween.tween_callback(func() -> void:
		Captions.say(self, "That makes 57." if number == 57 else ANSWERS[number % ANSWERS.size()]))


func _process(delta: float) -> void:
	_clock += delta
	_water.position.y = 0.4 + sin(_clock * 1.7) * 0.004
