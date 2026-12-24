class_name DeepCoinWell
extends Prop
## A dry-laid well with a dish of old cents on its rim. Drop one and listen. Each
## takes a different time to land. Every seventh comes back.

const FALLS: Array[float] = [1.4, 2.3, 1.1, 3.6, 0.6, 5.2]

var dropped := 0
var _coin: MeshInstance3D
var _busy := false


func _ready() -> void:
	remember()
	for i: int in 14: # Two rings of stones.
		var turn := i * TAU / 14.0
		for row: int in 3:
			var stone := rounded(Vector3(0.4, 0.24, 0.3), 0.05, Vector3(cos(turn + row * 0.22) * 0.78, 0.12 + row * 0.235, sin(turn + row * 0.22) * 0.78), "deep_dry")
			stone.rotation.y = -(turn + row * 0.22) + PI / 2.0
	cylinder(0.66, 0.02, Vector3(0, 0.34, 0), "#030404 r0.3")
	Blocks.add_shape(self, "Ring", Vector3(1.7, 0.75, 1.7), Vector3(0, 0.375, 0))
	lathe([Vector2(0, 0), Vector2(0.08, 0), Vector2(0.11, 0.03), Vector2(0.1, 0.03), Vector2(0.07, 0.012), Vector2(0, 0.012)] as Array[Vector2], Vector3(0.1, 0.73, 0.78), "#8a7547 r0.36 m0.75")
	for i: int in 9:
		cylinder(0.014, 0.004, Vector3(0.1 + cos(i * 2.4) * 0.018 * sqrt(i), 0.75 + i * 0.002, 0.78 + sin(i * 2.4) * 0.018 * sqrt(i)), "#6a3f22 r0.35 m0.8")
	_coin = cylinder(0.014, 0.004, Vector3(-0.2, 0.745, 0.72), "#a8683a r0.25 m0.9")
	_coin.visible = false
	handle("Drop a coin down the well", Vector3(1.7, 0.9, 1.7), Vector3(0, 0.55, 0), _on_used)


func _on_used(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	_coin.visible = false
	dropped += 1
	fact("deep_coin_well")
	DeepWaters.of(self).note("coins", dropped)
	sound("deep_coin", Vector3(0, 0.7, 0), -10.0, 1.2)
	if dropped % 7 == 0:
		await _wait(6.0)
		if is_inside_tree():
			sound("deep_coin", Vector3(-0.2, 0.75, 0.7), -6.0)
			_coin.visible = true
			Captions.say(self, "There is a coin on the rim. It's wet.")
	else:
		await _wait(FALLS[dropped % FALLS.size()])
		if is_inside_tree():
			var far := FALLS[dropped % FALLS.size()]
			sound("deep_plop", Vector3(0, -far, 0), -6.0 - far * 3.0, 1.1 - far * 0.08)
			if far > 5.0:
				Captions.say(self, "You had stopped listening.")
	_busy = false


func _wait(seconds: float) -> void:
	var tween := create_tween()
	tween.tween_interval(seconds)
	await tween.finished


func capture() -> Dictionary:
	return {"dropped": dropped}


func restore(state: Dictionary) -> void:
	dropped = int(state.dropped)
