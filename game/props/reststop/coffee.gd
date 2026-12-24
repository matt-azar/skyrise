extends Prop
## Two glass pots on their plates, a stack of cups, and a sign that means it.

const POT := Vector3(-0.13, 0.2, 0.06)

var _pot: Node3D
var _busy := false
var _pour: Interactable


func _ready() -> void:
	for i: int in 2:
		var pot := pivot(POT + Vector3(i * 0.26, 0, 0))
		lathe([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.078, 0.05), Vector2(0.05, 0.11), Vector2(0.052, 0.13)], Vector3.ZERO, "#c8dce0 r0.05 a0.25", pot)
		lathe([Vector2(0, 0.004), Vector2(0.066, 0.004), Vector2(0.072, 0.05 - i * 0.02), Vector2(0, 0.051 - i * 0.02)], Vector3.ZERO, "#1c0c06 r0.15", pot)
		lathe([Vector2(0.053, 0.128), Vector2(0.055, 0.145), Vector2(0, 0.15)], Vector3.ZERO, "#181a1a r0.5" if i == 0 else "#d86a20 r0.5", pot)
		tube([Vector3(0, 0.12, 0.055), Vector3(0, 0.115, 0.115), Vector3(0, 0.03, 0.115)], 0.009, "#181a1a r0.5", pot)
		if i == 0:
			_pot = pot
	for i: int in 9:
		lathe([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.036, 0.085), Vector2(0.034, 0.085)], Vector3(0.36, 0.012 + i * 0.013, 0.08), "#e6ece8 r0.7")
	handle("Take a cup", Vector3(0.12, 0.26, 0.14), Vector3(0.36, 0.12, 0.08), func(player: Player) -> void:
		sound("office80_cup_lip", Vector3(0.36, 0.15, 0.08), -12.0)
		Hands.of(player).take(cup()))
	_pour = handle("Pour coffee", Vector3(0.5, 0.34, 0.3), Vector3(0, 0.26, 0.1), _fill)
	loop("loop_coffee", Vector3(0, 0.2, 0), -24.0, 5.0).play()


static func cup() -> Held:
	var made := Held.new(&"reststop_cup", "Paper cup", Vector3(0.08, 0.09, 0.08))
	Blocks.add_mesh(made, "Cup", Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.036, 0.085), Vector2(0.034, 0.085), Vector2(0.025, 0.006), Vector2(0, 0.006)]), Blocks.material("#e6ece8 r0.7")), Vector3.ZERO)
	Blocks.add_mesh(made, "Band", Shapes.lathe(PackedVector2Array([Vector2(0.0305, 0.03), Vector2(0.0342, 0.06)]), Blocks.material("#128a88 r0.6")), Vector3.ZERO)
	var coffee := Blocks.add_mesh(made, "Coffee", Blocks.cylinder_mesh(Vector3(0.063, 0.002, 0.063), "#1c0c06 r0.12"), Vector3(0, 0.07, 0))
	coffee.hide()
	made.data["left"] = 0
	made.pose = Transform3D(Basis.IDENTITY, Vector3(0.18, -0.25, -0.42))
	return made


func _fill(player: Player) -> void:
	var held := Hands.carried(self)
	if held == null or held.id != &"reststop_cup":
		Captions.say(self, "It wants a cup.")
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
	var lines: Array[String] = ["Hot, and brewed for a longer night than this one.", "It tastes like staying up.", "Better, now that it's cooler.", "The bottom of the cup has a small road printed on it."]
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
