extends HauntedProp
## Something breathing at the back of the pantry. It is only a bag of flour.
## It holds its breath when anybody comes close.

var _bag: MeshInstance3D
var _breath: AudioStreamPlayer3D
var _amount := 1.0
var _time := 0.0
var _touched := 0


func _ready() -> void:
	_bag = lathe([Vector2(0, 0), Vector2(0.2, 0), Vector2(0.25, 0.05), Vector2(0.27, 0.3), Vector2(0.235, 0.58), Vector2(0.12, 0.72), Vector2(0.07, 0.75), Vector2(0.11, 0.84), Vector2(0.075, 0.82), Vector2(0, 0.76)], Vector3.ZERO, "#6e6450 r1")
	tube([Vector3(0.075, 0.745, 0), Vector3(0, 0.75, 0.075), Vector3(-0.075, 0.745, 0), Vector3(0, 0.75, -0.075), Vector3(0.075, 0.745, 0)], 0.008, "#5a4a30 r1")
	words("FLOUR", 0.1, Vector3(0, 0.38, 0.272), Color("3a2a22"), "serif_bold")
	_breath = loop("loop_haunted_table_breath", Vector3(0, 0.6, 0), -9.0, 7.0)
	handle("Touch it", Vector3(0.56, 0.84, 0.56), Vector3(0, 0.42, 0), func(_by: Player) -> void:
		_touched += 1
		sound("hotel_wipe", Vector3(0, 0.5, 0), -16.0, 0.7)
		Captions.say(self, ["Only a bag of flour.", "Still only a bag of flour. It is warm.", "A bag of flour. You decide not to check again."][mini(_touched - 1, 2)]))


func _process(delta: float) -> void:
	var house := HauntedHouse.of(self)
	if house == null:
		return
	var away := house.distance(global_position)
	if away > 8.0:
		if _breath.playing:
			_breath.stop()
		return
	if not _breath.playing:
		_breath.play()
	var holds := away < 1.7 and house.is_watched(to_global(Vector3(0, 0.5, 0)))
	_amount = move_toward(_amount, 0.0 if holds else 1.0, delta * (2.5 if holds else 0.35))
	_breath.volume_db = linear_to_db(maxf(_amount, 0.001)) - 9.0
	_time += delta
	var swell := maxf(sin(_time * TAU / 4.0), -0.4) * 0.035 * _amount
	_bag.scale = Vector3(1.0 + swell, 1.0 + swell * 0.6, 1.0 + swell)
