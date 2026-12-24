extends HauntedProp
## An elevator car, or the inside of one. It goes a long way for something that
## is not in a shaft.

const BUTTONS: Array[String] = ["G", "13", "30", "67", "80", "—"]
const SECONDS := 11.0

var _sign: Label3D
var _hum: AudioStreamPlayer3D
var _music: AudioStreamPlayer3D
var _light: OmniLight3D
var _left := 0.0
var _goal := 67
var _shown := 67.0
var _start := 67.0


func _ready() -> void:
	_sign = words("67", 0.09, Vector3(0.92, 1.725, -0.231), Color("#ffb040"), "terminal")
	_sign.rotation.y = PI
	for i: int in BUTTONS.size():
		var at := Vector3(0.92 + (0.06 if i % 2 == 0 else -0.06), 1.5 - i / 2 * 0.13, -0.226)
		lathe([Vector2(0, 0), Vector2(0.024, 0), Vector2(0.022, 0.008), Vector2(0, 0.009)], at, "#e8e2d0 r0.4 g0.3").rotation.x = -PI / 2.0
		words(BUTTONS[i], 0.024, at + Vector3(0, 0, -0.0105), Color("#1a1a1a"), "sign").rotation.y = PI
		handle("Press %s" % ("the blank one" if i == 5 else BUTTONS[i]), Vector3(0.09, 0.09, 0.05), at, func(_player: Player) -> void: ride(i))
	_light = lamp(Vector3(0, 2.3, -1.2), Color("#fff2dc"), 1.4, 3.5)
	_hum = loop("loop_elevator", Vector3(0, 0.2, -1.2), -4.0, 8.0)
	_music = loop("loop_muzak", Vector3(0, 2.4, -1.2), -16.0, 6.0)
	Blocks.light_from_probes(self)


func is_moving() -> bool:
	return _left > 0.0


func ride(button: int) -> void:
	if is_moving():
		return
	var room := get_parent() as HauntedChangingRoom
	if room != null and room.door() != null:
		room.door().close()
	sound("button", _sign.position, -8.0)
	_goal = [1, 13, 30, 67, 80, -4][button]
	_start = _shown
	_left = SECONDS
	_hum.play()
	_music.play()


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	var share := smoothstep(0.0, 1.0, 1.0 - _left / SECONDS)
	_shown = lerpf(_start, _goal, share)
	_sign.text = str(roundi(_shown)) if roundi(_shown) > 0 else "B%d" % (1 - roundi(_shown))
	_light.light_energy = 1.4 * (0.35 if randf() < 0.02 else 1.0)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var inside := (get_parent() as HauntedChangingRoom).is_player_inside()
	player.rumble = 0.0022 * sin(PI * share) if inside else 0.0
	if _left <= 0.0 or not inside:
		_left = 0.0
		player.rumble = 0.0
		_light.light_energy = 1.4
		_hum.stop()
		_music.stop()
		sound("elevator_ding", _sign.position, -6.0)
		Captions.say(self, "Doors opening. This is the corridor." if _goal != 67 else "It went all the way round.")


func _exit_tree() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and is_moving():
		player.rumble = 0.0
