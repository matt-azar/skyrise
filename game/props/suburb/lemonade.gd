class_name SuburbLemonade
extends Prop
## A lemonade stand with nobody behind it. A coin in the jar, a cup from the
## stack, and a pour from the pitcher. The jar is always one coin ahead.

const CENTS := 5

var coins := 7
var paid := false

var _jar: Node3D
var _pile: Node3D
var _count: Label3D
var _juice: MeshInstance3D
var _pitcher: Interactable
var _pour: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	_jar = pivot(Vector3(0.42, 0.78, 0.04))
	_pile = pivot(Vector3.ZERO, _jar)
	lathe([Vector2(0.05, 0), Vector2(0.055, 0.02), Vector2(0.055, 0.1), Vector2(0.044, 0.12), Vector2(0.044, 0.135)], Vector3.ZERO, "glass", _jar)
	handle("Pay for a cup", Vector3(0.18, 0.22, 0.18), Vector3(0.42, 0.85, 0.04), func(_player: Player) -> void: pay()).name = "Jar"
	_count = words("", 0.05, Vector3(0.0, 1.33, 0.312), Color("#b3322c"), "hand")
	# The pitcher, and what is left in it.
	lathe([Vector2(0.06, 0), Vector2(0.075, 0.03), Vector2(0.07, 0.16), Vector2(0.06, 0.2), Vector2(0.066, 0.23)], Vector3(-0.02, 0.78, 0), "glass")
	tube([Vector3(-0.09, 0.96, 0), Vector3(-0.14, 0.94, 0), Vector3(-0.14, 0.86, 0), Vector3(-0.09, 0.83, 0)], 0.008, "glass")
	_juice = lathe([Vector2(0, 0), Vector2(0.056, 0), Vector2(0.07, 0.03), Vector2(0.066, 0.13), Vector2(0, 0.13)], Vector3(-0.02, 0.785, 0), "#ecd66a r0.1 a0.8")
	for i: int in 3:
		var slice := cylinder(0.026, 0.006, Vector3(-0.04 + 0.03 * i, 0.905 - 0.012 * i, 0.02 * (i % 2)), "#f3e06a r0.4")
		slice.rotation = Vector3(0.4 * i, 0, 0.5)
	for i: int in 6:
		lathe([Vector2(0.026, 0), Vector2(0.036, 0.085)], Vector3(-0.4, 0.78 + 0.014 * i, 0.06), "#f7f4ec r0.8")
	_pitcher = handle("Pour a cup of lemonade", Vector3(0.62, 0.3, 0.26), Vector3(-0.18, 0.9, 0.02), _serve)
	_pitcher.name = "Pitcher"
	_pour = loop("loop_pour", Vector3(-0.02, 0.9, 0), -14.0, 8.0)
	SuburbTown.of(self).whenever_unseen(self, 20.0, Vector3(0, 0.9, 0), func() -> void:
		var town := SuburbTown.of(self)
		if town.memory.get("lemonade_owed", false) and town.distance_to_player(self) > 6.0:
			town.memory["lemonade_owed"] = false
			_set_coins(coins + 1))
	_set_coins(coins)


func capture() -> Variant:
	return [coins, paid]


func restore(state: Variant) -> void:
	paid = bool(state[1])
	_set_coins(int(state[0]))


func pay() -> void:
	paid = true
	sound("suburb_coin", Vector3(0.42, 0.85, 0), -8.0)
	SuburbTown.of(self).memory["lemonade_owed"] = true
	_set_coins(coins + 1)


func _serve(player: Player) -> void:
	if not paid:
		Captions.say(self, "The sign is very clear about the five cents.")
		return
	paid = false
	_pour.play()
	get_tree().create_timer(1.1, false).timeout.connect(_pour.stop)
	var cup := Held.new(&"suburb_lemonade", "Cup of lemonade", Vector3(0.08, 0.1, 0.08))
	part(Shapes.lathe(PackedVector2Array([Vector2(0.0, 0.004), Vector2(0.028, 0.004), Vector2(0.038, 0.095)]), Blocks.material("#f7f4ec r0.8")), Vector3.ZERO, cup)
	var drink := part(Blocks.cylinder_mesh(Vector3(0.066, 0.004, 0.066), "#ecd66a r0.1"), Vector3(0, 0.08, 0), cup)
	cup.verb = "Drink"
	cup.data = {"left": 3}
	cup.on_use = func(_who: Player) -> void:
		cup.data.left -= 1
		sound("slurp", to_local(_who.global_position), -12.0)
		drink.position.y -= 0.022
		if int(cup.data.left) == 2:
			Captions.say(self, "Cold. Somebody has just made this.")
		if int(cup.data.left) <= 0:
			drink.hide()
			cup.title = "Paper cup"
			cup.verb = ""
			cup.on_use = Callable()
			cup.data = {"water": 0.0} # It can be filled at a tap now.
			Hands.of(_who).describe()
	Hands.of(player).take(cup)


func _set_coins(now: int) -> void:
	coins = now
	for old: Node in _pile.get_children():
		old.queue_free()
	for i: int in mini(coins, 40):
		var coin := cylinder(0.0105, 0.002, Vector3(cos(i * 2.4) * 0.03 * ((i % 3) + 1) / 3.0, 0.006 + 0.0022 * i, sin(i * 2.4) * 0.03 * ((i % 3) + 1) / 3.0), "#c9ccd0 r0.3 m0.9", _pile)
		coin.rotation = Vector3(0.12 * sin(i * 3.0), 0, 0.12 * cos(i * 5.0))
	_count.text = "SOLD TODAY: %d" % coins
