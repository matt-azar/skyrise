extends Prop
## His coat and hat, which he went home without.

var _coat: Node3D
var _hat: Node3D
var _is_on := false
var _hat_use: Interactable


func _ready() -> void:
	_coat = pivot(Vector3(0.12, 1.6, 0.1))
	var art := BowlingAssembly.new()
	var wool := "#5a5a48 r0.95"
	art.tube([Vector3(0, 0.02, 0), Vector3(0.0, -0.1, 0.02), Vector3(0.01, -0.55, 0.03), Vector3(0.0, -1.0, 0.02)], 0.12, wool, 14)
	art.tube([Vector3(-0.1, -0.08, 0.0), Vector3(-0.17, -0.3, 0.02), Vector3(-0.165, -0.62, 0.05)], 0.05, wool, 10)
	art.tube([Vector3(0.1, -0.08, 0.0), Vector3(0.17, -0.3, 0.02), Vector3(0.165, -0.62, 0.05)], 0.05, wool, 10)
	art.box(Vector3(0.008, 0.8, 0.012), Vector3(0.0, -0.55, 0.146), "#46463a r0.95")
	for i: int in 4:
		art.ball(Vector3(0.022, 0.022, 0.008), Vector3(0.035, -0.25 - i * 0.14, 0.15), "#b08d4a r0.35 m0.8", Vector3.ZERO, 10)
	art.box(Vector3(0.09, 0.035, 0.012), Vector3(-0.07, -0.62, 0.142), "#4e4e3e r0.95")
	art.box(Vector3(0.06, 0.012, 0.03), Vector3(-0.12, -0.07, 0.03), "#c9b26a r0.5") # Shoulder bars
	art.box(Vector3(0.06, 0.012, 0.03), Vector3(0.12, -0.07, 0.03), "#c9b26a r0.5")
	part(art.build(), Vector3.ZERO, _coat)
	_hat = pivot(Vector3(-0.06, 1.79, 0.0))
	part(_shape().build(), Vector3.ZERO, _hat)
	handle("Look in the pocket", Vector3(0.36, 0.9, 0.3), Vector3(0.12, 1.05, 0.12), func(_player: Player) -> void:
		sound("page", Vector3(0.1, 1, 0.1), -14.0, 0.7)
		create_tween().tween_property(_coat, "rotation:z", 0.0, 0.9).from(0.06).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		Captions.say(self, "A bus ticket to New York, dated July 20, 1947. It has been punched. It isn't his.")).name = "Pocket"
	_hat_use = handle("Take the hat", Vector3(0.32, 0.16, 0.32), Vector3(-0.06, 1.85, 0), func(player: Player) -> void:
		if Hands.has(self, "lab_files_hat"):
			Hands.of(player).discard()
			_wear(false)
		elif not _is_on:
			var held := LabFilesKit.held(&"lab_files_hat", "The colonel's hat", _shape(), Vector3(0.3, 0.13, 0.3), "Try it on")
			held.on_use = func(by: Player) -> void:
				sound("page", Vector3.ZERO, -16.0, 0.5)
				Captions.say(by, "It fits. It would fit anybody.")
			Hands.of(player).take(held)
			_wear(true)
		else:
			_wear(false) # Another, on the next peg down
			Captions.say(self, "He had two, both the same."))
	_hat_use.name = "Hat"
	Blocks.light_from_probes(self)


func _wear(on: bool) -> void:
	_is_on = on
	_hat.visible = not on
	_hat_use.prompt = "Hang up the hat" if on else "Take the hat"


static func _shape() -> BowlingAssembly:
	var art := BowlingAssembly.new()
	art.lathe([Vector2(0.15, 0.006), Vector2(0.153, 0.01), Vector2(0.095, 0.014), Vector2(0.092, 0.085), Vector2(0.075, 0.108), Vector2(0.0, 0.098)], Vector3.ZERO, "#6a6552 r0.95", Vector3.ZERO, 32)
	art.lathe([Vector2(0.096, 0.014), Vector2(0.096, 0.04), Vector2(0.094, 0.042)], Vector3.ZERO, "#3a382c r0.8", Vector3.ZERO, 32)
	return art
