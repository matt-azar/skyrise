class_name MobyDeepLine
extends Prop
## Whale-line, out of its tub and away over the sand into the dark. Hauled on,
## it hauls back: there is still somebody at the other end. The origin is the
## plan's.

const TUB := Vector3(-1.25, 0, 6.35)
const END := Vector3(7.62, 0.36, 14.2)

## It was hauled on.
signal hauled(times: int)

var times := 0

var _rope: ShaderMaterial
var _tween: Tween
var _busy := false


func _ready() -> void:
	_rope = MobyDeep.water("thing")
	MobyDeep.add(self, "tub", null, TUB)
	MobyDeep.add(self, "line", _rope)
	handle("Feel the line", Vector3(0.7, 0.35, 0.7), TUB + Vector3(0, 0.38, 0), func(_player: Player) -> void:
		sound("moby_deep_rope", TUB + Vector3.UP * 0.4, -10.0)
		Captions.say(self, "It runs away over the sand. It isn't slack.", 4.0))
	handle("Haul in the line", Vector3(0.7, 0.8, 0.8), END, _haul)
	remember()


func _haul(player: Player) -> void:
	if _busy:
		return
	_busy = true
	times += 1
	sound("moby_deep_rope", END)
	_shake(0.02, 0.8)
	await get_tree().create_timer(1.4).timeout
	if not is_inside_tree():
		return
	sound("moby_deep_tug", END, 2.0)
	_shake(0.07, 1.6)
	player.rumble = maxf(player.rumble, 0.006)
	create_tween().tween_property(player, ^"rumble", 0.0, 1.2)
	hauled.emit(times)
	var ship := Pequod.of(self)
	if ship != null:
		ship.tell(&"line_hauled", {"times": times})
	if times == 1:
		Captions.say(self, "Something hauled back.", 3.5)
	await get_tree().create_timer(1.6).timeout
	_busy = false


func _shake(amount: float, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(func(now: float) -> void: _rope.set_shader_parameter(&"jerk", now), amount, 0.0, seconds)


func capture() -> Dictionary:
	return {"times": times}


func restore(state: Dictionary) -> void:
	times = int(state.get("times", 0))
