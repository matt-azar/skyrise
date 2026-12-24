extends Prop
## Soap, combs and other things people forget. A knob for each. It never wants a coin.

const COLUMNS := 6

var _busy := false


func _ready() -> void:
	var goods: Array = GymBaths.data().vending
	var made := BowlingAssembly.new()
	for i: int in COLUMNS:
		var good: Dictionary = goods[i]
		var x := _x(i)
		made.box(Vector3(0.085, 0.36, 0.003), Vector3(x, 1.38, 0.165), "#dfe4e2 r0.6")
		for row: int in 5:
			made.rounded(Vector3(0.07, 0.05, 0.03), 0.008, Vector3(x, 1.24 + row * 0.068, 0.178), String(good.color) + " r0.5")
			made.box(Vector3(0.071, 0.012, 0.031), Vector3(x, 1.24 + row * 0.068, 0.1782), GymClub.WHITE)
		made.box(Vector3(0.085, 0.04, 0.003), Vector3(x, 1.155, 0.186), GymClub.WHITE)
		made.text(good.label, 0.02, Vector3(x, 1.155, 0.189), GymClub.INK, "round")
	made.text("FORGOT SOMETHING?", 0.05, Vector3(0, 1.685, 0.1925), GymClub.WHITE, "round")
	part(made.build(), Vector3.ZERO)
	for i: int in COLUMNS:
		var knob := pivot(Vector3(_x(i), 1.05, 0.192))
		var turn := BowlingAssembly.new()
		turn.cylinder(0.028, 0.02, Vector3(0, 0, 0.01), "chrome", Vector3(90, 0, 0), 20)
		turn.rounded(Vector3(0.05, 0.014, 0.018), 0.005, Vector3(0, 0, 0.028), GymClub.INK)
		part(turn.build(), Vector3.ZERO, knob)
		handle("Turn the knob: " + String(goods[i].title).to_lower(), Vector3(0.088, 0.62, 0.09), Vector3(_x(i), 1.28, 0.2), _vend.bind(i, knob))


func _x(i: int) -> float:
	return (i - (COLUMNS - 1) / 2.0) * 0.094


func _vend(player: Player, i: int, knob: Node3D) -> void:
	if _busy:
		return
	_busy = true
	sound("gumball", Vector3(_x(i), 1.05, 0.2), -8.0)
	create_tween().tween_property(knob, "rotation:z", knob.rotation.z - PI, 0.5)
	await get_tree().create_timer(0.7, false).timeout
	_busy = false
	if not is_inside_tree():
		return
	sound("bowling_card_drop", Vector3(0, 0.75, 0.2), -7.0, 0.8)
	var good: Dictionary = GymBaths.data().vending[i]
	var held := Held.new(&"gym_sundry", good.title, Vector3(0.08, 0.05, 0.05))
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.085, 0.05, 0.035), 0.008, Vector3(0, 0.025, 0), String(good.color) + " r0.5")
	made.box(Vector3(0.086, 0.014, 0.036), Vector3(0, 0.026, 0), GymClub.WHITE)
	part(made.build(), Vector3.ZERO, held)
	held.verb = good.verb
	held.on_use = func(by: Player) -> void:
		Sounds.play(by, good.sound, Vector3(0, 1.3, 0), -10.0)
		Captions.say(by, good.says)
	Hands.of(player).take(held)
