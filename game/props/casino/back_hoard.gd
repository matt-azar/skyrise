class_name CasinoBackHoard
extends Prop
## Inside the vault: what can be handled on the shelves, and the place kept for Ivy. Every
## chip she won is there but one, whose spot is kept brushed. The night the comet comes
## back, it is there too, if nobody was looking.

const VELVET := Vector3(0, 0.906, -1.75)
const SPOT := VELVET + Vector3(0.0, 0.0, 0.13)
const WON := [1500, 1500, 1500, 1500, 1500, 420]

var is_back := false

var _chip: HotelChipStack


func _ready() -> void:
	remember()
	for i: int in WON.size():
		var stack := HotelChipStack.new()
		stack.position = VELVET + Vector3(-0.33 + i * 0.13, 0, -0.06)
		add_child(stack)
		stack.show_amount(WON[i])
	lathe([Vector2(0.026, 0), Vector2(0.027, 0.003), Vector2(0.023, 0.003), Vector2(0.0225, 0.0008), Vector2(0, 0.0008)], SPOT, "pent_brass")
	_chip = HotelChipStack.new()
	_chip.position = SPOT + Vector3(0, 0.001, 0)
	add_child(_chip)
	_chip.show_amount(1)
	_chip.hide()
	var plate := BowlingAssembly.new()
	plate.rounded(Vector3(0.62, 0.3, 0.012), 0.004, Vector3(0, 1.72, -1.998), "#d9a441 r0.35 m0.6")
	plate.text("HELD FOR IVY", 0.075, Vector3(0, 1.775, -1.9905), "#2a211a r0.6", "deco")
	plate.text("7,920 IN.  1 OUT.", 0.045, Vector3(0, 1.69, -1.9905), "#2a211a r0.6", "sign")
	plate.text("Not an error.", 0.042, Vector3(0, 1.625, -1.9905), "#2a211a r0.6", "script")
	part(plate.build(), Vector3.ZERO)
	handle("Look at Ivy's chips", Vector3(0.9, 0.34, 0.5), VELVET + Vector3(0, 0.15, 0), _look)
	handle("Lift a gold bar", Vector3(0.5, 0.4, 0.9), Vector3(-1.98, 1.5, 0.3), _lift).name = "Bars"
	handle("Run a hand through the coin", Vector3(0.5, 0.3, 0.5), Vector3(1.42, 0.56, 1.55), func(_player: Player) -> void:
		sound("casino_back_coins", Vector3(1.42, 0.55, 1.55), -2.0, randf_range(0.9, 1.05))
		Captions.say(self, "Cold, and a little greasy. It is a wonderful sound.", 3.5)).name = "Coin"
	FloorManager.when_complete(func() -> void:
		var casino := Casino.of(self)
		if casino != null:
			casino.news.connect(func(what: StringName, _about: Dictionary) -> void:
				if what == &"comet":
					_bring_back()))


func capture() -> Variant:
	return {"back": is_back}


func restore(state: Variant) -> void:
	is_back = bool(state.get("back", false))
	_chip.visible = is_back


func _bring_back() -> void:
	var casino := Casino.of(self)
	while casino != null and is_inside_tree() and casino.is_watched(to_global(SPOT)):
		await get_tree().create_timer(1.0, false).timeout
	is_back = true
	_chip.show()


func _look(_player: Player) -> void:
	Captions.say(self, "The last chip is in its place. The brass is still warm from somebody's hand." if is_back
			else "Six rows of chips, and a brass ring the size of one more. There is no dust in it.", 6.0)


func _lift(player: Player) -> void:
	var bar := Held.new(&"gold_bar", "Gold bar", Vector3(0.24, 0.06, 0.1))
	var mesh := MeshInstance3D.new()
	mesh.mesh = Shapes.prism(PackedVector2Array([Vector2(-0.045, 0), Vector2(0.045, 0), Vector2(0.034, 0.05), Vector2(-0.034, 0.05)]), 0.24, Blocks.material("#e0b04a r0.28 m0.9"))
	mesh.rotation.y = PI / 2.0
	bar.add_child(mesh)
	bar.verb = "Scratch it"
	bar.pose = Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.14, -0.26, -0.46))
	bar.on_use = func(_who: Player) -> void:
		Sounds.play(bar, "casino_back_chip", Vector3.ZERO, -4.0, 0.6)
		Captions.say(bar, "Maple, under the gold paint. Marlowe always said the vault was for show.", 5.0)
	Hands.of(player).take(bar)
	sound("casino_back_chip", Vector3(-1.98, 1.5, 0.3), -4.0, 0.5)
	Captions.say(self, "Heavy. But not that heavy.", 3.0)
