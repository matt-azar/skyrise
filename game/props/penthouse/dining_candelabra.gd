extends PenthouseKitchenProp
## Tall candles on a silver stand. They burn down a little while they are lit,
## and stand tall again another day.

const TALL := 0.24

@export var arms := 5

var lit := false
## How much is left of the candles, from 1 to 0.
var left := 1.0

var _candles: Array[MeshInstance3D] = []
var _flames: Array[MeshInstance3D] = []
var _tops: Array[Vector3] = []
var _light: OmniLight3D
var _handle: Interactable
var _smoke: CPUParticles3D
var _time := randf() * 9.0
var _busy := false


func _ready() -> void:
	remember()
	for i: int in arms:
		var out := i - (arms - 1) / 2.0
		_tops.append(Vector3(out * 0.115, 0.36 - absf(out) * 0.06, 0))
	show_mesh(PenthouseLarder.cached("candelabra %d" % arms, _stand))
	for top: Vector3 in _tops:
		_candles.append(show_mesh(PenthouseLarder.cached("candle", func() -> Mesh: return PenthouseLarder.gather([
			[PenthouseLarder.turned([Vector2(0.0115, 0), Vector2(0.0105, 0.9), Vector2(0.0085, 0.985), Vector2(0, 1.0)], "#efe6cf r0.45", 14), Vector3.ZERO]])), top))
		var flame := show_mesh(PenthouseLarder.cached("flame", PenthouseLarder.flame_mesh), top)
		flame.hide()
		_flames.append(flame)
	_light = lamp(Vector3(0, 0.72, 0), Color("ffae58"), 1.1, 5.0)
	_light.hide()
	_smoke = PenthouseLarder.steam(self, _tops[arms / 2] + Vector3(0, TALL, 0), Color(0.6, 0.6, 0.6, 0.12))
	_smoke.one_shot = true
	_handle = handle("", Vector3(0.16 + arms * 0.1, 0.62, 0.14), Vector3(0, 0.33, 0), _use)
	set_process(false)
	_show()
	keep_fresh()


func capture() -> Variant:
	return {"lit": lit, "left": left}


func restore(state: Variant) -> void:
	lit = bool(state.lit)
	left = float(state.left)
	if left < 0.3 and not lit:
		left = 1.0
	for flame: MeshInstance3D in _flames:
		flame.visible = lit
	_show()


func _refresh() -> void:
	_handle.enabled = not _busy
	_handle.prompt = "Blow out the candles" if lit else ("Light the candles" if left > 0.05 else "Look at the stubs")


func _use(player: Player) -> void:
	if left <= 0.05:
		Captions.say(self, "The candles have burned down.")
		return
	_busy = true
	if lit:
		sound("penthouse_kitchen_blow", Vector3(0, 0.6, 0), -8.0)
		for flame: MeshInstance3D in _flames:
			flame.hide()
			await pause(0.09)
			if not is_inside_tree():
				return
		lit = false
		_smoke.restart()
	else:
		if Hands.of(player).item == null or Hands.of(player).item.get_node_or_null(^"Match") == null:
			sound("penthouse_kitchen_match", Vector3(0, 0.6, 0), -8.0)
			await pause(0.5)
		lit = true
		for flame: MeshInstance3D in _flames:
			if not is_inside_tree():
				return
			flame.show()
			_show()
			await pause(0.3)
		if not is_inside_tree():
			return
	_busy = false
	_show()
	_refresh()


func _process(delta: float) -> void:
	left = maxf(left - delta / 1500.0, 0.0)
	if left <= 0.04:
		lit = false
		for flame: MeshInstance3D in _flames:
			flame.hide()
		_show()
		return
	if away() > 16.0:
		return
	_time += delta
	_light.light_energy = 1.1 + 0.1 * sin(_time * 7.3) * sin(_time * 3.1)
	for i: int in _flames.size():
		var sway := sin(_time * 5.0 + i * 1.7) * sin(_time * 2.3 + i)
		_flames[i].scale = Vector3(1, 1.0 + 0.14 * sway, 1)
		_flames[i].rotation.z = 0.07 * sway


func _show() -> void:
	var tall := TALL * maxf(left, 0.06)
	for i: int in _candles.size():
		var own := tall * (1.0 - 0.05 * ((i * 3) % 4))
		_candles[i].scale.y = own
		_flames[i].position.y = _tops[i].y + own
	_light.visible = lit
	_light.position.y = 0.42 + tall
	set_process(lit)
	_refresh()


## A stepped foot, a fluted stem and arms that rise like a fan.
func _stand() -> Mesh:
	var silver := PenthouseLarder.SILVER
	var middle := arms / 2
	var parts: Array = [
		[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.085, 0), Vector2(0.085, 0.012), Vector2(0.066, 0.012), Vector2(0.066, 0.024), Vector2(0.047, 0.024), Vector2(0.047, 0.036), Vector2(0.018, 0.042), Vector2(0.012, 0.07), Vector2(0.012, 0.13), Vector2(0.024, 0.14), Vector2(0.024, 0.158), Vector2(0.011, 0.168), Vector2(0.011, 0.33), Vector2(0, 0.33)], silver, 32), Vector3.ZERO]]
	for i: int in arms:
		var top := _tops[i]
		parts.append([PenthouseLarder.turned([Vector2(0, -0.03), Vector2(0.008, -0.03), Vector2(0.016, -0.02), Vector2(0.03, -0.014), Vector2(0.03, -0.01), Vector2(0.016, -0.01), Vector2(0.016, 0.014), Vector2(0.012, 0.014), Vector2(0.012, 0.0), Vector2(0, 0)], silver, 20), top])
		if i != middle:
			var low := 0.15 + 0.02 * absf(i - middle)
			parts.append([PenthouseLarder.bent([Vector3(0, low, 0), Vector3(top.x * 0.4, low - 0.012, 0), Vector3(top.x * 0.78, low + 0.01, 0), Vector3(top.x * 0.96, low + 0.05, 0), Vector3(top.x, top.y - 0.025, 0)], 0.006, silver), Vector3.ZERO])
	return PenthouseLarder.gather(parts)
