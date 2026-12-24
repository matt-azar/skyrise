class_name HotelCandles
extends HotelStory
## Dinner for two in the suite, by candlelight. The candles can be blown out.
## They do not stay out.

const FLAMES: Array[Vector3] = [Vector3(-0.1, 1.13, 0), Vector3(0, 1.17, 0), Vector3(0.1, 1.13, 0)]

var lit := true

var _flames: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _handle: Interactable
var _clock := 0.0


func _ready() -> void:
	for at: Vector3 in FLAMES:
		var flame := part(HotelCandles.flame_mesh(), at)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flames.append(flame)
	_light = lamp(Vector3(0, 1.3, 0), Color("ffb060"), 1.7, 4.0)
	_handle = handle("", Vector3(0.3, 0.42, 0.14), Vector3(0, 1.0, 0), func(_by: Player) -> void: _set_lit(not lit))
	var foods: Array[Array] = [
		["Lift the cover", Vector3(-0.42, 0.86, 0), "Nothing. The plate is warm."],
		["Lift the other cover", Vector3(0.42, 0.86, 0), "A folded card. It says: Start without me."],
	]
	for i: int in 2:
		var line: String = foods[i][2]
		var dome := pivot(foods[i][1] + Vector3(0, -0.085, 0))
		lathe([Vector2(0.115, 0), Vector2(0.112, 0.035), Vector2(0.085, 0.075), Vector2(0.03, 0.095), Vector2(0, 0.097)] as Array[Vector2], Vector3.ZERO, "chrome", dome)
		ball(0.013, Vector3(0, 0.107, 0), "hotel_gold", dome)
		handle(foods[i][0], Vector3(0.23, 0.13, 0.23), Vector3(0, 0.06, 0), func(_by: Player) -> void:
			if dome.position.y > foods[i][1].y - 0.08:
				return
			var home := dome.position
			sound("hotel_rings", home, -20.0, 0.8)
			Captions.say(self, line)
			var tween := create_tween().set_trans(Tween.TRANS_SINE)
			tween.tween_property(dome, "position", home + Vector3(0, 0.22, 0), 0.5)
			tween.tween_interval(2.4)
			tween.tween_property(dome, "position", home, 0.5)
			tween.tween_callback(sound.bind("hotel_rings", home, -24.0, 0.7)), dome)
	begin_story()
	_set_lit(true, true)


static func flame_mesh() -> Mesh:
	return Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.0065, 0.008), Vector2(0.006, 0.018), Vector2(0.002, 0.036), Vector2(0, 0.042)]), Blocks.material("#ffc860 g3"), 10)


func _set_lit(now: bool, instant := false) -> void:
	lit = now
	_handle.prompt = "Blow out the candles" if now else "Light the candles"
	for flame: MeshInstance3D in _flames:
		flame.visible = now
	_light.visible = now
	set_process(now and inside)
	if not instant:
		sound("hotel_sheet" if not now else "switch", Vector3(0, 1.1, 0), -26.0, 2.4)


func _entered(_visit: bool) -> void:
	_set_lit(true, true)


func _left() -> void:
	set_process(false)


func _process(delta: float) -> void:
	_clock += delta
	_light.light_energy = 1.7 + 0.16 * sin(_clock * 7.3) + 0.12 * sin(_clock * 12.7)
	for i: int in _flames.size():
		_flames[i].rotation.z = 0.12 * sin(_clock * 3.1 + i * 2.0)
		_flames[i].scale.y = 1.0 + 0.12 * sin(_clock * 9.0 + i)
