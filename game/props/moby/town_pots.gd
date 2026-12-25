class_name MobyTownPots
extends Prop
## The kitchen fire at the Try Pots, with the two pots that are always boiling: clam to the left, cod
## to the right. Ladle from them into a bowl from the counter.

const POTS: Dictionary[String, Vector3] = {"clam": Vector3(-0.6, 0.62, 0.1), "cod": Vector3(0.6, 0.62, 0.1)}
const SOUPS: Dictionary[String, String] = {"clam": "#b7a27a r0.35", "cod": "#c2b592 r0.3"}

var _light: OmniLight3D
var _ladles: Dictionary[String, Node3D] = {}
var _handles: Dictionary[String, Interactable] = {}
var _clock := 0.0


func _ready() -> void:
	var made := BowlingAssembly.new()
	var iron := "#1b1c1d r0.55 m0.45"
	for kind: String in POTS:
		var at := POTS[kind]
		made.lathe([Vector2(0, 0), Vector2(0.16, 0.01), Vector2(0.25, 0.08), Vector2(0.275, 0.2), Vector2(0.25, 0.32), Vector2(0.24, 0.35), Vector2(0.27, 0.38), Vector2(0.265, 0.395), Vector2(0.225, 0.36), Vector2(0.235, 0.3), Vector2(0, 0.29)], at, iron, Vector3.ZERO, 26)
		made.tube([at + Vector3(-0.255, 0.37, 0), at + Vector3(-0.2, 0.46, 0), at + Vector3(0, 0.5, 0), at + Vector3(0.2, 0.46, 0), at + Vector3(0.255, 0.37, 0)], 0.009, iron)
		made.lathe([Vector2(0.232, 0.318), Vector2(0, 0.324)], at, SOUPS[kind], Vector3.ZERO, 20)
		var dice := RandomNumberGenerator.new()
		dice.seed = 7 if kind == "clam" else 8
		for i: int in 24: # Clams scarcely bigger than hazel nuts, or flakes of cod, and salt pork in both.
			var way := Vector2.from_angle(dice.randf() * TAU) * sqrt(dice.randf()) * 0.2
			var size := Vector3(0.022, 0.012, 0.018) if kind == "clam" else Vector3(0.045, 0.012, 0.03)
			made.ball(size, at + Vector3(way.x, 0.324, way.y), ["#cbbd9c r0.5", "#8f5b48 r0.5", "#d6cdb4 r0.4"][i % 3], Vector3(0, dice.randf() * 180.0, 0), 7)
		PierFood.steam(self, at + Vector3(0, 0.33, 0.02), 0.4, 0.9, 0.12)
		var ladle := pivot(at + Vector3(0.08, 0.33, 0.06))
		var spoon := BowlingAssembly.new()
		spoon.lathe([Vector2(0, -0.035), Vector2(0.032, -0.025), Vector2(0.045, 0), Vector2(0.041, 0), Vector2(0.028, -0.02), Vector2(0, -0.03)], Vector3.ZERO, "#7d7f80 r0.45 m0.8", Vector3.ZERO, 14)
		spoon.tube([Vector3(0.042, 0, 0), Vector3(0.08, 0.06, 0.02), Vector3(0.14, 0.26, 0.07), Vector3(0.13, 0.29, 0.075), Vector3(0.11, 0.285, 0.07)], 0.006, "#7d7f80 r0.45 m0.8")
		part(spoon.build(), Vector3.ZERO, ladle).visibility_range_end = 0.0
		_ladles[kind] = ladle
		_handles[kind] = handle("Ladle out " + kind + " chowder", Vector3(0.58, 0.55, 0.58), at + Vector3(0, 0.25, 0.05), _ladle.bind(kind))
	part(made.build(), Vector3.ZERO)
	var embers := BowlingAssembly.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = 2
	for i: int in 60:
		embers.ball(Vector3(0.09, 0.06, 0.07) * dice.randf_range(0.6, 1.2), Vector3(dice.randf_range(-0.95, 0.95), 0.13, dice.randf_range(-0.16, 0.2)), "#ff5216 g1.5" if i % 3 else "#2a1a14 r1", Vector3(0, dice.randf() * 180.0, 0), 7)
	part(embers.build(), Vector3.ZERO)
	HotelFlames.lay(self, Vector3(0, 0.12, 0.02), Vector2(2.1, 0.62))
	_light = lamp(Vector3(0, 0.75, 0.75), Color("ffa05c"), 1.2, 5.5)
	loop("loop_moby_town_fire", Vector3(0, 0.4, 0.2), -9.0, 12.0).autoplay = true
	loop("loop_moby_town_boil", Vector3(0, 0.9, 0.2), -15.0, 6.0).autoplay = true
	Blocks.light_from_probes(self)
	PierFood.only_near(self, 14.0)


func _process(delta: float) -> void:
	_clock += delta
	_light.light_energy = 1.2 + 0.22 * sin(_clock * 8.0) * sin(_clock * 3.1) + 0.12 * sin(_clock * 15.0)


func _ladle(_player: Player, kind: String) -> void:
	var held := Hands.carried(self)
	var ladle := _ladles[kind]
	var home := POTS[kind] + Vector3(0.08, 0.33, 0.06)
	if held != null and held.id == MobyTownBowls.BOWL and int(held.data["left"]) > 0:
		Captions.say(self, "Finish that bowl first.")
		return
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	if held == null or held.id != MobyTownBowls.BOWL:
		tween.tween_property(ladle, "rotation:y", TAU, 1.3) # A stir.
		tween.tween_callback(func() -> void: ladle.rotation.y = 0.0)
		sound("moby_town_stir", home, -8.0)
		Captions.say(self, "You need a bowl. They are on the counter.")
		return
	tween.tween_property(ladle, "position", home + Vector3(-0.05, 0.16, 0.24), 0.35)
	tween.tween_property(ladle, "rotation:x", 0.9, 0.2)
	tween.tween_property(ladle, "rotation:x", 0.0, 0.2)
	tween.tween_property(ladle, "position", home, 0.35)
	sound("moby_town_ladle", home, -5.0)
	MobyTownBowls.fill(held, kind)
	Hands.of(_player).describe()


## A snowball does not last here.
func struck(at: Vector3, _speed: Vector3) -> void:
	sound("moby_town_hiss", to_local(at), -4.0)
