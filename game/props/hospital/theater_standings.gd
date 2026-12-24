extends Prop
## The standings: names cut in the rails, and places to lean on them and look down.
## The origin is on the pit's floor at the middle of the horseshoe. The numbers match
## tools/floors/hospital_theater.py.

const ARM := 0.7
const PIT := 2.7
const ROW := 0.75
const RISE := 0.3375
## Angle and row (4 is the gallery) of each place to lean.
const LEANS: Array[Array] = [[-24, 1], [0, 1], [24, 1], [-15, 2], [15, 2], [-27, 3], [0, 3], [27, 3], [68, 1], [-68, 1], [68, 3], [-68, 3], [-10, 4], [12, 4], [70, 4], [-70, 4]]


func _ready() -> void:
	for place: Array in LEANS:
		var seat := Seat.new()
		seat.prompt = "Lean on the rail"
		seat.size = Vector3(0.55, 1.1, 0.34)
		var row: int = place[1]
		var at := _at(float(place[0]), row, 0.24)
		at.y += 0.74 # A leaning head is a little lower than a standing one.
		seat.position = at
		seat.rotation.y = deg_to_rad(place[0]) + PI
		add_child(seat)
	for cut: Array in Building.read_json("res://data/hospital/theater.json").carved:
		var row: int = int(cut[1])
		var at := _at(float(cut[0]), row, 0.004)
		at.y += 1.043 if row == 1 else 1.023
		if row > 1:
			at.y += 0.0
		var label := words(String(cut[2]), 0.034, at, Color("170b06"), "serif_bold")
		label.rotation = Vector3(-PI / 2.0, deg_to_rad(cut[0]), 0)
		label.visibility_range_end = 5.0
	Hospital.listen_to(pivot(_at(6.0, 3, 0.1) + Vector3(0, 0.5, 0)), "loop_hospital_theater_breath", "The empty row is breathing. Evenly. There is nothing wrong with it.")


func _at(angle: float, row: int, behind: float) -> Vector3:
	var turn := deg_to_rad(angle)
	var far := PIT + ROW * (row - 1) + behind
	return Vector3(signf(angle) * ARM + far * sin(turn), RISE * row, far * cos(turn))
