extends Prop
## Tuesday Night Mixed, on slotted cards. A season is thirty weeks, and
## another is played between visits.

const TEAMS: Array[String] = ["Pin Pals", "Third Shift", "Late Elevator", "The Gutter Balls"]
const STRENGTH: Array[float] = [1.25, 1.1, 1.0, 0.45]
const FIRST_WEEK := 12
const LAST_WEEK := 30
const PAPER := "#efe8d6 r0.85"
const INK := "#23211f r0.7"
const COLUMNS: Array[float] = [-0.4, 0.2, 0.4, 0.62]

var week := FIRST_WEEK

var _cards: MeshInstance3D


func _ready() -> void:
	remember()
	var title := BowlingAssembly.new()
	title.text("Tuesday Night Mixed", 0.115, Vector3(0, 1.1, 0.06), "#efe2c6 r0.6", "script")
	for i: int in 4:
		title.text(["TEAM", "WON", "LOST", "PINS"][i], 0.05, Vector3(COLUMNS[i], 0.945, 0.06), "#d9a030 r0.6", "bold")
	title.text("HIGH GAME", 0.05, Vector3(-0.55, 0.145, 0.06), "#d9a030 r0.6", "bold")
	part(title.build(), Vector3.ZERO)
	await FloorManager.breathe(self)
	_cards = part(ArrayMesh.new(), Vector3.ZERO)
	_fill()
	await FloorManager.breathe(self)
	var look := station("Read the standings", "[Esc]  Step back", Vector3(1.6, 1.2, 0.04), Vector3(0, 0.65, 0.06), Vector3(0, 0.66, 1.25), Vector3(0, 0.65, 0))
	look.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"interact"):
			look.leave())
	var rules := Document.new()
	rules.text = "bowling/league_rules"
	rules.lying = false
	add_child(rules)
	rules.position = Vector3(0.99, 0.72, 0.012)
	rules.rotation.z = -0.02
	ball(0.008, Vector3(0.99, 0.85, 0.018), "#d4622a r0.3")


func capture() -> Variant:
	return week


func restore(state: Variant) -> void:
	week = mini(int(state) + 1, LAST_WEEK)
	_fill()


## Every week up to this one, bowled again the same way: [team, won, lost, pins].
func table() -> Array[Array]:
	var rows: Array[Array] = []
	for i: int in 4:
		rows.append([TEAMS[i], 0, 0, 0])
	var dice := RandomNumberGenerator.new()
	for played: int in week:
		dice.seed = 1962 + played * 7
		var rival := 1 + played % 3
		var others: Array[int] = [1, 2, 3]
		others.erase(rival)
		for pair: Array in [[0, rival], others]:
			for game: int in 3:
				var home: int = pair[0]
				var away: int = pair[1]
				var home_wins := dice.randf() * (STRENGTH[home] + STRENGTH[away]) < STRENGTH[home]
				rows[home][1 if home_wins else 2] += 1
				rows[away][2 if home_wins else 1] += 1
				for team: int in [home, away]:
					rows[team][3] += roundi(430 + 110 * STRENGTH[team] + dice.randf_range(-35, 35))
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1] or (a[1] == b[1] and a[3] > b[3]))
	return rows


func _fill() -> void:
	var cards := BowlingAssembly.new()
	var rows := table()
	for i: int in rows.size():
		var y := 0.84 - i * 0.135
		_card(cards, String(rows[i][0]), Vector3(COLUMNS[0], y, 0.066), 0.62, "sign")
		for column: int in [1, 2, 3]:
			var pins := str(rows[i][column])
			if column == 3:
				pins = pins.insert(pins.length() - 3, ",")
			_card(cards, pins, Vector3(COLUMNS[column], y, 0.066), 0.24 if column == 3 else 0.15, "bold")
	_card(cards, "Otto    279", Vector3(-0.09, 0.145, 0.066), 0.62, "sign", 0.075)
	_card(cards, "Week %d of %d" % [week, LAST_WEEK], Vector3(0.55, 0.145, 0.066), 0.36, "sign", 0.075)
	_cards.mesh = cards.build()


func _card(to: BowlingAssembly, line: String, at: Vector3, wide: float, font: String, high := 0.095) -> void:
	to.rounded(Vector3(wide, high, 0.003), 0.0014, at, PAPER, Vector3(-2, 0, 0))
	to.text(line, high * 0.72, at + Vector3(0, 0, 0.003), INK, font, Vector3(-2, 0, 0))
