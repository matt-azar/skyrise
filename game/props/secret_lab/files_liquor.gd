extends Prop
## The colonel's drinks. Every measure is exact.

const BOTTLES: Array[Array] = [
	["OLD STANDARD", "90 PROOF, EXACTLY", "#7a4418 r0.12", "It tastes of oak, and of being on time.", 0.0],
	["RYE", "WITNESSED BY TWO", "#a8691f r0.12", "Rye. Two people signed for it.", 0.0],
	["GIN", "NET, NOT GROSS", "#9db0a4 r0.1", "Cold and clear. You could read fine print through it.", 0.0],
	["FOR THE VISITOR", "WE HAD TO GUESS", "#5a4a7a r0.12", "It tastes of the color of the bottle. It is not bad. It is not from here.", 0.0],
]

var poured := 0
var _drawn: Array[MeshInstance3D] = []


func _ready() -> void:
	ready.connect(LabFilesKit.letters.bind(self), CONNECT_ONE_SHOT)
	remember()
	var art := LabFilesArt.new()
	art.rounded(Vector3(0.62, 0.016, 0.3), 0.006, Vector3(-0.18, 0.898, 0), "#a9adae r0.25 m0.85")
	for i: int in 4:
		art.lathe([Vector2(0.026, 0.0), Vector2(0.036, 0.004), Vector2(0.036, 0.08), Vector2(0.033, 0.08), Vector2(0.032, 0.012), Vector2(0.0, 0.012)], Vector3(0.24 + i % 2 * 0.09, 0.89, -0.1 + (i / 2) * 0.09), "#cfdcd8 r0.05 a0.35", Vector3.ZERO, 20)
	# Below: a row of empties, a jigger that is a laboratory measure, and a box of straws
	for i: int in 7:
		art.lathe([Vector2(0.0, 0.0), Vector2(0.034, 0.0), Vector2(0.036, 0.004), Vector2(0.036, 0.16), Vector2(0.014, 0.2), Vector2(0.013, 0.26), Vector2(0.0, 0.26)], Vector3(-0.42 + i * 0.1, 0.08, -0.05 - 0.05 * (i % 2)), ["#5a3a1a r0.12", "#3d4f3a r0.12", "#6d7a74 r0.12"][i % 3], Vector3.ZERO, 14)
	art.rounded(Vector3(0.24, 0.12, 0.2), 0.006, Vector3(0.36, 0.515, 0), "#ece6d4 r0.8")
	art.text("STRAWS", 0.035, Vector3(0.36, 0.53, 0.1025), "#26241f r0.8", "sign")
	art.text("ALL ONE LENGTH. I CHECKED.", 0.011, Vector3(0.36, 0.495, 0.1025), "#26241f r0.8", "typed")
	art.lathe([Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.105, 0.12), Vector2(0.1, 0.12), Vector2(0.085, 0.01), Vector2(0.0, 0.01)], Vector3(-0.3, 0.453, 0.0), "#a9adae r0.25 m0.85", Vector3.ZERO, 24)
	art.lathe([Vector2(0.05, 0.0), Vector2(0.09, 0.06), Vector2(0.085, 0.06), Vector2(0.045, 0.004), Vector2(0.0, 0.004)], Vector3(-0.06, 0.453, 0.02), "#b08d4a r0.3 m0.85", Vector3.ZERO, 20)
	part(art.build(), Vector3.ZERO)
	for i: int in BOTTLES.size():
		var at := Vector3(-0.41 + i * 0.13, 0.906, -0.04 + 0.05 * (i % 2))
		var bottle := LabFilesArt.new()
		if i % 2:
			bottle.lathe([Vector2(0.0, 0.0), Vector2(0.044, 0.0), Vector2(0.046, 0.005), Vector2(0.046, 0.14), Vector2(0.016, 0.19), Vector2(0.015, 0.25), Vector2(0.0, 0.25)], Vector3.ZERO, BOTTLES[i][2], Vector3.ZERO, 20)
			bottle.cylinder(0.017, 0.03, Vector3(0, 0.262, 0), "#26231d r0.5", Vector3.ZERO, 14)
		else:
			bottle.rounded(Vector3(0.09, 0.16, 0.07), 0.018, Vector3(0, 0.08, 0), BOTTLES[i][2])
			bottle.lathe([Vector2(0.03, 0.0), Vector2(0.014, 0.02), Vector2(0.014, 0.05), Vector2(0.018, 0.055), Vector2(0.0, 0.055)], Vector3(0, 0.155, 0), BOTTLES[i][2], Vector3.ZERO, 16)
			bottle.ball(Vector3.ONE * 0.044, Vector3(0, 0.228, 0), "#b08d4a r0.3 m0.85", Vector3.ZERO, 14)
		var out := 0.0467 if i % 2 else 0.0355
		bottle.box(Vector3(0.064, 0.056, 0.001), Vector3(0, 0.075, out), "#ece6d4 r0.8")
		bottle.text(BOTTLES[i][0], 0.0135 if String(BOTTLES[i][0]).length() < 6 else 0.0075 if i < 3 else 0.0066, Vector3(0, 0.085, out + 0.001), "#26241f r0.8", "sign")
		bottle.text(BOTTLES[i][1], 0.0045, Vector3(0, 0.066, out + 0.001), "#26241f r0.8", "typed")
		_drawn.append(part(bottle.build(), at))
		handle("Pour the " + ["bourbon", "rye", "gin", "visitor's"][i], Vector3(0.11, 0.28, 0.12), at + Vector3(0, 0.13, 0), _pour.bind(i)).name = "Bottle%d" % (i + 1)
	var siphon := LabFilesArt.new()
	siphon.lathe([Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.048, 0.008), Vector2(0.046, 0.15), Vector2(0.022, 0.19), Vector2(0.0, 0.19)], Vector3.ZERO, "#5f7f88 r0.08", Vector3.ZERO, 20)
	siphon.cylinder(0.018, 0.05, Vector3(0, 0.21, 0), "#a9adae r0.25 m0.85", Vector3.ZERO, 14)
	siphon.tube([Vector3(0, 0.225, 0), Vector3(0, 0.23, 0.05), Vector3(0, 0.19, 0.065)], 0.006, "#a9adae r0.25 m0.85", 8)
	siphon.box(Vector3(0.012, 0.005, 0.06), Vector3(0, 0.24, -0.03), "#a9adae r0.25 m0.85", Vector3(-14, 0, 0))
	part(siphon.build(), Vector3(0.12, 0.906, 0.03))
	handle("Add soda", Vector3(0.11, 0.26, 0.14), Vector3(0.12, 1.02, 0.03), func(_player: Player) -> void:
		sound("office80_siphon", Vector3(0.12, 1.05, 0.05), -6.0)
		if Hands.has(self, "lab_files_drink"):
			var held := Hands.carried(self)
			held.data.soda = true
			held.title += " and soda" if not held.title.ends_with("soda") else ""
			Hands.of(LabFilesKit.player_of(self)).describe()
		else:
			Captions.say(self, "It sneezes on the tray.")).name = "Siphon"
	Blocks.light_from_probes(self)


func _pour(player: Player, i: int) -> void:
	poured += 1
	sound("hotel_cork", Vector3(0, 1, 0), -10.0)
	var bottle := _drawn[i]
	var home := bottle.position
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(bottle, "position", Vector3(home.x + 0.02, 1.02, 0.12), 0.25)
	tween.parallel().tween_property(bottle, "rotation:z", -1.5, 0.35)
	tween.tween_callback(func() -> void: sound("freight_pour", Vector3(0, 1, 0), -8.0))
	tween.tween_interval(0.8)
	tween.tween_property(bottle, "rotation:z", 0.0, 0.25)
	tween.parallel().tween_property(bottle, "position", home, 0.3)
	await get_tree().create_timer(1.0, false).timeout
	if not is_instance_valid(player):
		return
	var art := LabFilesArt.new()
	art.lathe([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.034, 0.03), Vector2(0.0, 0.03)], Vector3(0, 0.012, 0), BOTTLES[i][2], Vector3.ZERO, 20)
	art.lathe([Vector2(0.03, 0.0), Vector2(0.036, 0.004), Vector2(0.038, 0.085), Vector2(0.036, 0.085), Vector2(0.034, 0.012), Vector2(0.0, 0.012)], Vector3.ZERO, "#cfdcd8 r0.05 a0.3", Vector3.ZERO, 20)
	var held := LabFilesKit.held(&"lab_files_drink", ["Bourbon", "Rye", "Gin", "The visitor's drink"][i], art, Vector3(0.08, 0.09, 0.08), "Drink")
	held.on_use = func(by: Player) -> void:
		Sounds.play(by, "airport_sip", Vector3.ZERO, -8.0)
		Captions.say(by, String(BOTTLES[i][3]) + (" Fizzy, too." if held.data.get("soda", false) else ""))
		Facts.announce(&"device_used", "drank:lab_files_%d" % i)
		Hands.of(by).discard()
	Hands.of(player).take(held)


func capture() -> Variant:
	return poured


func restore(state: Variant) -> void:
	poured = int(state)
