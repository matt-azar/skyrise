extends Prop
## Two glass pots on their plates, and a stack of cups.

const POT := Vector3(-0.13, 0.2, 0.06)

var _pot: Node3D
var _busy := false
var _pour: Interactable


func _ready() -> void:
	for i: int in 2:
		var pot := pivot(POT + Vector3(i * 0.26, 0, 0))
		part(RestStopParts.mesh("coffee", "JugBlack" if i == 0 else "JugOrange"), Vector3.ZERO, pot)
		if i == 0:
			_pot = pot
	part(RestStopParts.mesh("cup", "Stack"), Vector3(0.36, 0.0, 0.08))
	handle("Take a cup", Vector3(0.12, 0.26, 0.14), Vector3(0.36, 0.12, 0.08), func(player: Player) -> void:
		sound("office80_cup_lip", Vector3(0.36, 0.15, 0.08), -12.0)
		Hands.of(player).take(cup()))
	_pour = handle("Pour coffee", Vector3(0.5, 0.34, 0.3), Vector3(0, 0.26, 0.1), _fill)
	loop("loop_coffee", Vector3(0, 0.2, 0), -24.0, 5.0).play()


static func cup() -> Held:
	var made := Held.new(&"reststop_cup", "Paper cup", Vector3(0.08, 0.09, 0.08))
	Blocks.add_mesh(made, "Cup", RestStopParts.mesh("cup", "Cup"), Vector3.ZERO)
	var coffee := Blocks.add_mesh(made, "Coffee", RestStopParts.mesh("cup", "Coffee"), Vector3(0, 0.07, 0))
	coffee.hide()
	made.data["left"] = 0
	made.pose = Transform3D(Basis.IDENTITY, Vector3(0.18, -0.25, -0.42))
	return made


func _fill(player: Player) -> void:
	var held := Hands.carried(self)
	if held == null or held.id != &"reststop_cup":
		Captions.say(self, "Take a cup first.")
		return
	if _busy or int(held.data["left"]) > 0:
		return
	_busy = true
	var home := _pot.transform
	var move := create_tween()
	move.tween_property(_pot, "transform", Transform3D(Basis(Vector3.BACK, 0.9), home.origin + Vector3(0.05, 0.16, 0.12)), 0.35)
	move.tween_callback(func() -> void: sound("reststop_pour", POT, -8.0))
	move.tween_interval(1.7)
	move.tween_callback(func() -> void:
		if is_instance_valid(held) and Hands.carried(self) == held:
			(held.get_node(^"Coffee") as Node3D).show()
			held.data["left"] = 4
			held.title = "Coffee"
			held.verb = "Drink"
			held.on_use = _drink.bind(held)
			Hands.of(player).describe())
	move.tween_property(_pot, "transform", home, 0.4)
	move.tween_callback(func() -> void: _busy = false)


static func _drink(player: Player, held: Held) -> void:
	var lines: Array[String] = ["The coffee is hot and strong.", "It is still hot.", "It has cooled a little.", "The cup is empty."]
	var left: int = held.data["left"]
	Sounds.play(player.camera, "reststop_sip", Vector3(0, -0.15, -0.2), -8.0)
	Captions.say(player, lines[4 - left])
	held.data["left"] = left - 1
	if left <= 1:
		(held.get_node(^"Coffee") as Node3D).hide()
		held.title = "Paper cup"
		held.verb = ""
		held.on_use = Callable()
		Hands.of(player).describe()
