extends Prop
## A row of candles in tins, lit one at a time.

@export var count := 5

var lit: Array = []

var _flames: Array[MeshInstance3D] = []
var _light: OmniLight3D


func _ready() -> void:
	remember()
	for i: int in count:
		var x := (i - (count - 1) / 2.0) * 0.16
		cylinder(0.03, 0.05, Vector3(x, 0.025, 0), "#8d9270 r0.45 m0.4")
		cylinder(0.014, 0.07 + 0.02 * ((i * 3) % 4), Vector3(x, 0.07, 0), "#ece2c4 r0.6")
	BarMesh.merge(self)
	for i: int in count:
		var x := (i - (count - 1) / 2.0) * 0.16
		var top := 0.108 + 0.01 * ((i * 3) % 4)
		var flame := lathe([Vector2(0, 0), Vector2(0.006, 0.01), Vector2(0.004, 0.022), Vector2(0, 0.034)], Vector3(x, top, 0), "#ffd070 r0.5 g5")
		_flames.append(flame)
		handle("Light a candle", Vector3(0.12, 0.2, 0.14), Vector3(x, 0.09, 0), func(_player: Player) -> void:
			if i in lit:
				lit.erase(i)
				sound("hotel_snuff", Vector3(x, 0.1, 0), -10.0)
			else:
				lit.append(i)
				sound("hotel_match", Vector3(x, 0.1, 0), -10.0)
			if lit.size() == count:
				Captions.say(self, "All of them. It feels like company.")
			_show()).name = "Candle%d" % i
	_light = lamp(Vector3(0, 0.3, 0.25), Color("ffb45a"), 0.0, 4.5)
	_show()


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	lit = (state as Array).map(func(value: Variant) -> int: return int(value))
	_show()


func _process(_delta: float) -> void:
	if not lit.is_empty():
		_light.light_energy = 0.28 * lit.size() * (1.0 + 0.08 * sin(Time.get_ticks_msec() / 90.0) * sin(Time.get_ticks_msec() / 237.0))


func _show() -> void:
	_light.visible = not lit.is_empty()
	for i: int in count:
		_flames[i].visible = i in lit
		(get_node("Candle%d" % i) as Interactable).prompt = "Put it out" if i in lit else "Light a candle"
