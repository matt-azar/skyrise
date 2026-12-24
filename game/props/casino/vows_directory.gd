extends CasinoVowsProp
## The house directory. Press a floor and it lights, with the way there.

const ROWS: Array[Array] = [
	["64", "OASIS DECK", "Pool, stars, the sign yard", "Go up one flight. The pool is east and the sign yard is north."],
	["63", "THE PERIHELION ROOM", "Showroom, Porthole bar, chapel, Apogee Suite", "You are on this floor. The showroom is west, the bar is east and the suite is straight ahead. For the chapel, go east, then north past the stairs."],
	["62", "THE MEZZANINE", "Poker, baccarat, keno, race book, buffet", "Go down one flight. Keno and the races are west, cards are east, and the buffet is behind the stairs."],
	["61", "THE DESERT COMET", "Slots, blackjack, craps, roulette, the cage", "Go down two flights. The slots are west and the tables are east."],
]

var _lit := 1
var _bars: Array[MeshInstance3D] = []


func _ready() -> void:
	words("THE DESERT COMET", 0.085, Vector3(0, 2.2, 0.08), Color("ffd68a"), "sign")
	words("OPEN DAY AND NIGHT", 0.036, Vector3(0, 2.115, 0.08), Color("8fe0da"), "sign_light")
	for i: int in ROWS.size():
		var y := 1.92 - i * 0.285
		_bars.append(box(Vector3(1.14, 0.25, 0.006), Vector3(0, y, 0.079), "#17302c r0.5"))
		words(ROWS[i][0], 0.15, Vector3(-0.44, y, 0.0835), Color("ffd68a"), "sign")
		for line: Array in [[1, 0.056, 0.045, "f4e8cc"], [2, 0.04, -0.05, "bfe5df"]]:
			var label := words(ROWS[i][line[0]], line[1], Vector3(-0.27, y + float(line[2]), 0.0835), Color(line[3] as String), "sign" if line[0] == 1 else "sign_light")
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			var wide := label.get_aabb().size.x
			if wide > 0.8:
				label.pixel_size *= 0.8 / wide
		handle("How to get to " + String(ROWS[i][0]), Vector3(1.14, 0.25, 0.05), Vector3(0, y, 0.09), func(_player: Player) -> void:
			sound("button", Vector3(0, y, 0.1), -8.0)
			_light(i)
			Captions.say(self, ROWS[i][3], 6.0))
	_light(1)


func _light(row: int) -> void:
	_lit = row
	for i: int in _bars.size():
		_bars[i].material_override = Blocks.material("#8a2230 g0.35" if i == row else "#17302c r0.5")
