extends Prop
## The clock in the corner. It is always a few minutes to midnight, until it is wound.

var _second := 0.0
var _check := 0.0
var _is_near := false
var _striking := false
var _voice: Voice


func _ready() -> void:
	_voice = Voice.add_to(self, Vector3(0, 1.6, 0.4))
	handle("Wind the clock", Vector3(0.6, 1.9, 0.12), Vector3(0, 1.1, 0.26), _on_wound)


func _process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = 1.0
		_is_near = MobyInnParts.player_near(self, 6.0)
	if not _is_near:
		return
	_second += delta
	if _second >= 1.0:
		_second = fmod(_second, 1.0)
		sound("moby_inn_tick", Vector3(0, 1.4, 0.1), -16.0)


func _on_wound(_player: Player) -> void:
	if _striking:
		return
	_striking = true
	for i: int in 5:
		sound("moby_inn_rattle", Vector3(0, 1.6, 0.2), -14.0, 1.5)
		await get_tree().create_timer(0.35, false).timeout
	for i: int in 12:
		sound("moby_inn_strike", Vector3(0, 1.8, 0.1), -7.0)
		await get_tree().create_timer(1.15, false).timeout
	_voice.speak("moby_inn/sunday")
	_striking = false
