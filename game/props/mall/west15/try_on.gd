extends Prop
## Shoes to walk about in. Each pair sounds like itself for as long as it is
## worn, on any level of the mall. The player's own wait on the shelf meanwhile.

const Stock := preload("res://game/props/mall/west15/stock.gd")
## Model, name, what the shelf card says, sound, loudness, and pitch.
const PAIRS: Array[Array] = [
	["tap", "tap shoes", "They know what they want.", "tap", 3.0, 1.0],
	["pump_red", "red pumps", "Alarm red. People will turn around, if there are people.", "heel", 4.0, 1.0],
	["clog", "clogs", "Carved from a single excuse.", "clog", 4.0, 1.0],
	["rubber", "rubber boots", "There is still some water in the left one.", "wet", 1.0, 1.0],
	["sneaker_pink", "Gallop sneakers", "New soles. Everyone will know.", "squeak", -3.0, 1.0],
	["slipper", "bedroom slippers", "You are no longer a customer. You live here.", "soft", 1.0, 1.0],
	["brogue_tan", "secondhand brogues", "One careful owner, not far behind.", "stairs", 3.0, 0.95],
]
const STEP := 0.62
const SHELF := 1.06

var _shoes: Array[MeshInstance3D] = []
var _handles: Array[Interactable] = []
var _player: Player
var _last := 0


func _ready() -> void:
	for i: int in PAIRS.size():
		var x := (i - (PAIRS.size() - 1) / 2.0) * STEP
		_shoes.append(Stock.model("pair_" + String(PAIRS[i][0]), self, Vector3(x, SHELF, 0.2), 14.0))
		_handles.append(handle("", Vector3(0.44, 0.36, 0.34), Vector3(x, SHELF + 0.14, 0.22), _wear.bind(i)))
		var label := words(String(PAIRS[i][1]).to_upper(), 0.034, Vector3(x, SHELF - 0.045, 0.385), Color("f4ead8"), "sign")
		label.visibility_range_end = 8.0
	_show()


func _exit_tree() -> void:
	Stock.worn = "" # The shop keeps its shoes.


func _wear(player: Player, i: int) -> void:
	var id := String(PAIRS[i][0])
	if _player == null:
		_player = player
		player.stepped.connect(_on_stepped)
	sound("mall_w15_box", Vector3(_handles[i].position.x, SHELF, 0.2), -10.0, 1.2)
	if Stock.worn == id:
		Stock.worn = ""
		Captions.say(self, "Your own shoes. They feel smaller now.")
	else:
		Stock.worn = id
		Captions.say(self, "You put on the %s. %s" % [PAIRS[i][1], PAIRS[i][2]], 6.0)
		fact("shoes_" + id)
	_show()


func _show() -> void:
	for i: int in PAIRS.size():
		var on := Stock.worn == String(PAIRS[i][0])
		_shoes[i].mesh = Stock.mesh("pair_loafer_brown" if on else "pair_" + String(PAIRS[i][0]))
		_handles[i].prompt = "Put your own shoes back on" if on else "Try the " + String(PAIRS[i][1])


func _on_stepped(speed: float) -> void:
	for info: Array in PAIRS:
		if info[0] == Stock.worn:
			_last = (_last + 1 + randi() % 2) % 3
			var volume := remap(clampf(speed, 1.0, 5.2), 1.0, 5.2, -16.0, -7.0) + float(info[4])
			var at := Vector3.ZERO
			if info[3] == "stairs": # A little behind, and a little late.
				var back := _player.velocity.normalized() * -1.9
				await get_tree().create_timer(0.43, false).timeout
				if not is_inside_tree():
					return
				at = back
			Sounds.play(_player, "mall_w15_step_%s_%d" % [info[3], _last], at, volume, float(info[5]) * randf_range(0.95, 1.05))
			return
