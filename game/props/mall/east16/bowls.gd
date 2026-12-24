extends Prop
## Food bowls and a bin of kibble. A full bowl stays full while it is watched.

const Stock := preload("res://game/props/mall/east16/stock.gd")

@export var bowls: Array = [[-0.45, 0.0, 0.5], [0.0, 0.0, 0.55], [0.45, 0.0, 0.5]]
@export var bin := Vector3(0, 0.55, 0)

var full: Array[bool] = []
var emptied := 0

var _food: Array[MeshInstance3D] = []
var _waits: Array[float] = []


func _ready() -> void:
	handle("Take a scoop", Vector3(0.4, 0.3, 0.4), bin, _scoop)
	for i: int in bowls.size():
		var at := Vector3(bowls[i][0], bowls[i][1], bowls[i][2])
		_food.append(part(Shapes.sphere(Vector3(0.17, 0.06, 0.17), Blocks.material("#8a5a34 r1"), 14), at + Vector3(0, 0.045, 0)))
		_food[i].visible = false
		full.append(false)
		_waits.append(0.0)
		handle("Fill the bowl", Vector3(0.26, 0.2, 0.26), at + Vector3(0, 0.06, 0), func(player: Player) -> void: _fill(player, i))


func _scoop(player: Player) -> void:
	sound("mall_kibble", bin, -8.0)
	var held := Held.new(&"kibble", "Scoop of kibble", Vector3(0.1, 0.06, 0.18))
	rounded(Vector3(0.09, 0.05, 0.11), 0.015, Vector3(0, 0.025, -0.03), "#d86c9c r0.4", held)
	part(Shapes.sphere(Vector3(0.08, 0.04, 0.1), Blocks.material("#8a5a34 r1"), 10), Vector3(0, 0.05, -0.03), held)
	tube([Vector3(0, 0.035, 0.02), Vector3(0, 0.045, 0.11)], 0.01, "#d86c9c r0.4", held)
	held.verb = "Try one"
	held.on_use = func(by: Player) -> void:
		Sounds.play(by.camera, "crunch", Vector3(0, -0.1, -0.2), -12.0)
		Captions.say(by, "Beef, in the sense that beef was mentioned.")
	Hands.of(player).take(held)


func _fill(player: Player, i: int) -> void:
	if full[i]:
		Captions.say(self, "Full. Nobody is going to touch it with you standing there.")
	elif not Hands.has(self, "kibble"):
		Captions.say(self, "Licked clean. The kibble is in the bin.")
	else:
		Hands.of(player).discard()
		sound("mall_kibble", _food[i].position, -4.0)
		full[i] = true
		_food[i].visible = true
		_waits[i] = 2.5


func _process(delta: float) -> void:
	for i: int in full.size():
		if not full[i]:
			continue
		if Stock.watched(self, _food[i].global_position, 42.0, 12.0):
			_waits[i] = 2.5
			continue
		_waits[i] -= delta
		if _waits[i] < 0.0:
			full[i] = false
			_food[i].visible = false
			emptied += 1
			for bite: int in 3:
				sound("crunch", _food[i].position, -11.0, randf_range(0.8, 1.0))
				await get_tree().create_timer(0.5, false).timeout
			return
