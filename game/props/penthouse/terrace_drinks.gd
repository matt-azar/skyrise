extends PenthouseTerraceProp
## Two coupes on a low table. One is half drunk and still cold; the other waits.

const PLACES: Array[Vector3] = [Vector3(-0.13, 0.46, 0.05), Vector3(0.14, 0.46, -0.06)]

var _taken := [false, false]
var _glasses: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	for i: int in 2:
		var stand := pivot(PLACES[i])
		stand.add_child(_coupe(0.4 if i == 0 else 0.9))
		_glasses.append(stand)
		_handles.append(handle("Take the glass", Vector3(0.12, 0.2, 0.12), PLACES[i] + Vector3(0, 0.08, 0), func(player: Player) -> void: _touch(player, i)))


func _touch(player: Player, which: int) -> void:
	if _taken[which]:
		var held := Hands.carried(self)
		if held != null and held.id == &"coupe":
			Hands.of(player).discard()
			_taken[which] = false
			_glasses[which].show()
			_handles[which].prompt = "Take the glass"
			sound("ice_drop", PLACES[which], -18.0, 1.6)
		return
	_taken[which] = true
	_glasses[which].hide()
	_handles[which].prompt = "Put the glass back"
	var glass := Held.new(&"coupe", "Coupe", Vector3(0.1, 0.15, 0.1))
	var body := _coupe(0.4 if which == 0 else 0.9)
	glass.add_child(body)
	glass.verb = "Sip"
	glass.data = {"sips": 2 if which == 0 else 4}
	glass.on_use = func(by: Player) -> void:
		if glass.data.sips <= 0:
			Captions.say(self, "Empty.")
			return
		glass.data.sips -= 1
		var drink := body.get_node(^"Drink") as Node3D
		drink.visible = glass.data.sips > 0
		drink.scale = Vector3(0.8, 1, 0.8) * (0.6 + 0.12 * glass.data.sips)
		Sounds.play(by.camera, "slurp", Vector3(0, -0.1, -0.3), -16.0, 1.5)
		if glass.data.sips == 0:
			glass.verb = ""
			Hands.of(by).describe()
			if which == 1:
				Captions.say(self, "That one was Ivy's.")
	Hands.of(player).take(glass)


func _coupe(full: float) -> Node3D:
	var root := Node3D.new()
	var clear := "#e8f0ee r0.04 a0.24"
	lathe([Vector2(0.034, 0), Vector2(0.034, 0.003), Vector2(0.005, 0.008), Vector2(0.004, 0.09), Vector2(0.012, 0.097), Vector2(0.045, 0.115), Vector2(0.052, 0.14), Vector2(0.05, 0.14), Vector2(0.043, 0.118), Vector2(0, 0.1)], Vector3.ZERO, clear, root)
	var drink := cylinder(0.044 * (0.7 + 0.3 * full), 0.002, Vector3(0, 0.106 + 0.022 * full, 0), "#c89a4a r0.1 a0.8", root)
	drink.name = "Drink"
	return root
