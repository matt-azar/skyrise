extends Prop
## The verger's key board.

const KEYS: Array[Array] = [ # Id, what the tag says, what the board says about it
	["west", "West doors", "The key to the west doors."],
	["crypt", "Crypt", "The key to the crypt gate."],
	["organ", "Organ loft", "The spare key to the organ loft."],
	["tower", "Bell tower", "The key to the bell tower."],
	["clock", "Clock case", "The key to the clock case."],
	["safe", "Safe", "The key to the safe. It is heavy."],
	["school", "Song school", "The key to the song school."],
	["treasury", "Treasury", "The key to the treasury."],
]

var _hung: Dictionary[String, Node3D] = {}


func _ready() -> void:
	var hooks := BowlingAssembly.new()
	for i: int in KEYS.size():
		var at := _spot(i)
		hooks.tube([at + Vector3(0, 0.02, 0), at + Vector3(0, 0.0, 0.02), at + Vector3(0, 0.012, 0.034)], 0.0035, CathedralCloister.BRASS, 6)
		hooks.box(Vector3(0.15, 0.034, 0.004), at + Vector3(0, 0.055, 0.0), "#dccfae r0.9")
		var tag := words(String(KEYS[i][1]), 0.021, at + Vector3(0, 0.055, 0.004), Color("26304a"), "hand")
		tag.shaded = true
		tag.visibility_range_end = 5.0
		var hung := pivot(at + Vector3(0, -0.012, 0.018))
		part(_key(i), Vector3.ZERO, hung)
		_hung[KEYS[i][0]] = hung
		handle("Take the key", Vector3(0.18, 0.21, 0.06), at + Vector3(0, -0.01, 0.03), _used.bind(i))
	part(hooks.build(), Vector3.ZERO)
	var heading := words("KEYS", 0.03, Vector3(0, 0.51, 0.024), Color("c79a45"), "serif_bold")
	heading.shaded = true


static func _spot(i: int) -> Vector3:
	return Vector3(-0.315 + i % 4 * 0.21, 0.37 - i / 4 * 0.24, 0.022)


static func _key(i: int) -> Mesh:
	var made := BowlingAssembly.new()
	var paint: String = ["#4a4640 r0.5 m0.8", "#6b5a3a r0.45 m0.85"][i % 2]
	var bow: Array[Vector3] = []
	for k: int in 13:
		bow.append(Vector3(sin(k * TAU / 12.0) * 0.017, -0.017 + cos(k * TAU / 12.0) * 0.017, 0))
	made.tube(bow, 0.0035, paint, 6)
	made.cylinder(0.0045, 0.075, Vector3(0, -0.07, 0), paint, Vector3.ZERO, 8)
	made.box(Vector3(0.02, 0.022, 0.004), Vector3(0.012, -0.096, 0), paint)
	made.box(Vector3(0.008, 0.008, 0.005), Vector3(0.026, -0.09 - 0.004 * (i % 3), 0), paint)
	return made.build()


func _used(player: Player, i: int) -> void:
	var id := String(KEYS[i][0])
	if Hands.has(self, "cathedral_key:" + id):
		Hands.of(player).discard()
		_hung[id].show()
		return
	if not _hung[id].visible: # Left somewhere.
		_hung[id].show()
		Captions.say(self, "There is a spare behind it.")
		return
	var held := Held.new(StringName("cathedral_key:" + id), "Key, " + String(KEYS[i][1]).to_lower(), Vector3(0.05, 0.02, 0.12))
	held.pose = Transform3D(Basis.from_euler(Vector3(0.3, 0.3, 0.2)), Vector3(0.15, -0.12, -0.36))
	var body := MeshInstance3D.new()
	body.mesh = _key(i)
	held.add_child(body)
	_hung[id].hide()
	Hands.of(player).take(held)
	sound("hotel_key", _spot(i), -12.0)
	Captions.say(self, String(KEYS[i][2]))
