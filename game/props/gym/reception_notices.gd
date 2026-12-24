extends Prop
## The notice board. The notices can be read, and their slips torn off.

const NOTICES: Array[Dictionary] = [
	{"text": "gym_reception/partner", "at": Vector2(0.05, 0.74), "slips": 6, "paper": "#f4ecc8 r0.9", "title": "Slip: running partner", "words": "TRACK, 12:00", "says": "Level 20, the track, midnight. Bring nothing.", "gone": [0, 1, 2, 3, 4]},
	{"text": "gym_reception/lost_watch", "at": Vector2(0.4, 0.74), "slips": 6, "paper": "#cfe3f0 r0.9", "title": "Slip: lost watch", "words": "P. WEXLER", "says": "P. Wexler, in the lounge. Most days. All day.", "gone": [2]},
	{"text": "gym_reception/lessons", "at": Vector2(0.22, 0.27), "slips": 6, "paper": "#f3c9b4 r0.9", "title": "Slip: tuba lessons", "words": "TUBA: NADIA", "says": "Tuba lessons. You are the first.", "gone": []},
]
const PIN := ["#e4572e r0.3", "#1f57b8 r0.3", "#3f8f5f r0.3"]

var torn: Array = []

var _slips: Array[Array] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	var pins := BowlingAssembly.new()
	_add_document("gym_reception/classes", Vector2(-0.38, 0.55))
	pins.ball(Vector3.ONE * 0.018, Vector3(-0.38, 0.745, 0.04), PIN[0])
	pins.text("NOTICES", 0.062, Vector3(-0.38, 0.9, 0.031), GymClub.INK, "round")
	words("Anything goes. Within reason. O.B.", 0.036, Vector3(-0.35, 0.17, 0.0315), Color("1c2b4a"), "hand")
	for i: int in NOTICES.size():
		var facts := NOTICES[i]
		var at: Vector2 = facts.at
		_add_document(facts.text, at)
		pins.ball(Vector3.ONE * 0.016, Vector3(at.x, at.y + 0.09, 0.04), PIN[i])
		torn.append((facts.gone as Array).duplicate())
		var row: Array[Node3D] = []
		for j: int in int(facts.slips):
			var slip := pivot(Vector3(at.x - 0.079 + j * 0.0316, at.y - 0.1, 0.0335))
			slip.rotation = Vector3(0.05 + 0.05 * (j % 3), 0, 0.02 * sin(j * 5.0 + i))
			var made := BowlingAssembly.new()
			made.box(Vector3(0.0296, 0.088, 0.0008), Vector3(0, -0.044, 0), facts.paper)
			made.text(facts.words, 0.0115, Vector3(0, -0.044, 0.0008), GymClub.INK, "bold", Vector3(0, 0, 90))
			part(made.build(), Vector3.ZERO, slip)
			row.append(slip)
		_slips.append(row)
		_handles.append(handle("Tear off a slip", Vector3(0.2, 0.085, 0.05), Vector3(at.x, at.y - 0.148, 0.04), func(player: Player) -> void: _tear(i, player)))
	part(pins.build(), Vector3.ZERO)
	_show()


func capture() -> Variant:
	return torn


func restore(state: Variant) -> void:
	torn = (state as Array).map(func(row: Array) -> Array: return row.map(func(j: Variant) -> int: return int(j)))
	_show()


func _add_document(text: String, at: Vector2) -> void:
	var page := Document.new()
	page.text = text
	page.lying = false
	add_child(page)
	page.position = Vector3(at.x, at.y, 0.033)


func _show() -> void:
	for i: int in _slips.size():
		for j: int in _slips[i].size():
			(_slips[i][j] as Node3D).visible = j not in torn[i]
		_handles[i].enabled = (torn[i] as Array).size() < _slips[i].size()


func _tear(i: int, player: Player) -> void:
	for j: int in _slips[i].size():
		if j not in torn[i]:
			(torn[i] as Array).append(j)
			break
	_show()
	sound("greenhouse_snip", _handles[i].position, -14.0, 0.8)
	var facts := NOTICES[i]
	Hands.of(player).take(GymReception.paper(&"gym_slip", facts.title, Vector2(0.1, 0.034), facts.paper, [[facts.words, 0.014, 0.0, 0.0, GymClub.INK, "bold"]], facts.says))
	Captions.say(self, facts.says)
