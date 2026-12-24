class_name MobyTownBrazier
extends Prop
## A brazier with chestnuts roasting on its lid. Warm your hands, or take some.

const NUTS := 26

var _light: OmniLight3D
var _clock := 0.0


func _ready() -> void:
	HotelFlames.kindle(self)
	var coals := BowlingAssembly.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	for i: int in 34:
		var turn := dice.randf() * TAU
		var out := sqrt(dice.randf()) * 0.2
		coals.ball(Vector3(0.06, 0.045, 0.05) * dice.randf_range(0.7, 1.2), Vector3(sin(turn) * out, 0.67, cos(turn) * out), "#ff5a1e g1.7" if i % 3 else "#2a1a14 r1", Vector3(dice.randf() * 90.0, 0, 0), 7)
	for i: int in NUTS:
		var turn := i * 2.4
		var out := 0.03 + 0.165 * sqrt(float(i) / NUTS)
		coals.ball(Vector3(0.036, 0.024, 0.032), Vector3(sin(turn) * out, 0.781, cos(turn) * out), "#4a2614 r0.45" if i % 4 else "#1f120b r0.8", Vector3(dice.randf_range(-20, 20), dice.randf() * 180.0, 0), 8)
	part(coals.build(), Vector3.ZERO).visibility_range_end = 0.0
	HotelFlames.lay(self, Vector3(0, 0.66, 0), Vector2(0.36, 0.17))
	PierFood.steam(self, Vector3(0, 0.8, 0), 0.3, 0.8, 0.1)
	_light = lamp(Vector3(0, 1.05, 0.15), Color("ff8a3c"), 1.0, 4.5)
	loop("loop_moby_town_fire", Vector3(0, 0.7, 0), -14.0, 7.0).autoplay = true
	handle("Warm your hands", Vector3(0.24, 0.84, 0.58), Vector3(0.17, 0.44, 0), func(_player: Player) -> void:
		sound("moby_town_rub", Vector3(0, 0.8, 0), -8.0)
		Captions.say(self, ["Better. Give them a minute.", "Now the front of you is in July and the back is still in December.", "This is what the crew is not doing, wherever they are."].pick_random() as String))
	handle("Take some chestnuts", Vector3(0.32, 0.12, 0.48), Vector3(-0.115, 0.8, 0), _take)
	Blocks.light_from_probes(self)
	PierFood.only_near(self, 14.0)


func _process(delta: float) -> void:
	_clock += delta
	_light.light_energy = 1.0 + 0.16 * sin(_clock * 9.0) * sin(_clock * 3.7) + 0.1 * sin(_clock * 17.0)


func _take(player: Player) -> void:
	sound("moby_town_paper", Vector3(0, 0.85, 0), -8.0)
	var held := Held.new(&"chestnuts", "Hot chestnuts", Vector3(0.1, 0.13, 0.1))
	var twist := BowlingAssembly.new()
	twist.lathe([Vector2(0.004, 0), Vector2(0.05, 0.12), Vector2(0.047, 0.12), Vector2(0, 0.09)], Vector3.ZERO, "#b7a883 r0.95", Vector3.ZERO, 12)
	var cone := MeshInstance3D.new()
	cone.mesh = twist.build()
	held.add_child(cone)
	var nuts: Array[MeshInstance3D] = []
	for i: int in 5:
		var nut := MeshInstance3D.new()
		nut.mesh = Shapes.sphere(Vector3(0.036, 0.026, 0.032), Blocks.material("#4a2614 r0.45"), 9)
		nut.position = Vector3(sin(i * 1.5) * 0.024, 0.112 + 0.012 * (i % 2), cos(i * 1.5) * 0.024) if i < 4 else Vector3(0, 0.132, 0)
		held.add_child(nut)
		nuts.append(nut)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.2, 0, -0.15)), Vector3(0.17, -0.27, -0.42))
	PierFood.edible(held, "Eat one", 5, "moby_town_nut", func(left: int) -> void:
		nuts[left].hide()
		if left == 4:
			Captions.say(player, "Hot all the way through."))
	Hands.of(player).take(held)
