extends HauntedSleep
## A door that was papered over. Spirit light shows its outline, and it can be
## knocked on. The origin is on the floor at the wall, facing the room.

const ANSWERS: Array[String] = ["Three knocks. You only gave two.", "It opens on the well of the stairs, fifteen feet up. That was never the trouble.", "\"Come in,\" says somebody, politely, from outside."]

var _knocks := 0
var _busy := false


func _ready() -> void:
	var shape := pivot(Vector3(0, 1.05, 0.02))
	const LINE := "#8fe8bd g1.6 a0.75"
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.012, 1.95, 0.004), Vector3(side * 0.42, 0, 0), LINE, shape)
		box(Vector3(0.84, 0.012, 0.004), Vector3(0, side * 0.975, 0), LINE, shape)
		for row: Array in [[-0.45, 0.7], [0.42, 0.9]]:
			box(Vector3(0.005, row[1], 0.003), Vector3(side * 0.3, row[0], 0), LINE, shape)
			for end: float in [-1.0, 1.0]:
				box(Vector3(0.6, 0.005, 0.003), Vector3(0, float(row[0]) + end * float(row[1]) / 2.0, 0), LINE, shape)
	part(HauntedShapes.sphere(Vector3(0.06, 0.06, 0.03), Blocks.material(LINE), 14), Vector3(0.34, -0.06, 0.01), shape)
	words("ADELAIDE'S WAY OUT", 0.045, Vector3(0, 0.02, 0.006), Color("a8ffd6"), "deco", shape)
	handle("Knock on the papered door", Vector3(0.84, 1.95, 0.08), Vector3(0, 0, 0.02), _on_knocked, shape)
	HauntedVeil.over(shape)


func _on_knocked(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	sound("hotel_knock", Vector3(0, 1.3, 0.05), -8.0)
	if house() != null:
		house().tell(&"knock", {"at": global_position})
	if not await pause(1.8):
		return
	sound("hotel_knock_back", Vector3(0, 1.3, -0.1), -10.0, 0.9)
	say_next(ANSWERS, _knocks)
	_knocks += 1
	_busy = false
