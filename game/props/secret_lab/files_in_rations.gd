extends LabFilesInside
## Food, guessed at. Six tins, for a guest whose tastes are not known.

const TINS: Array[Array] = [
	["BEIGE", "#c8b48a r0.5", "It is beige all the way down."],
	["SQUARE", "#7d8f98 r0.5", "Crisp, then square."],
	["WARM", "#b0532e r0.5", "Nobody heated it. Nobody had to."],
	["TUESDAY", "#5f7a5a r0.5", "Leftovers. They are of something you have not had yet."],
	["ALMOST PEACH", "#d9925a r0.5", "Almost."],
	["YES", "#8a6a8a r0.5", "Yes."],
]

var eaten: Array = []
var _tins: Array[Node3D] = []
var _takes: Array[Interactable] = []


func fill() -> void:
	straw(24, 0.03)
	for i: int in TINS.size():
		var at := Vector3((i % 3 - 1) * 0.23, 0.03 + (0.13 if i >= 3 else 0.0), 0.1)
		if i >= 3:
			crate.box(Vector3(0.2, 0.1, 0.2), at + Vector3(0, -0.055, -0.16), LabFilesCrate.TRIM, self)
			at += Vector3(0, -0.005, -0.16)
		var art := _tin(i)
		_tins.append(crate.part(art.build(), at, self))
		var take := use("Take a tin: " + String(TINS[i][0]).to_lower(), Vector3(0.19, 0.12, 0.15), at + Vector3(0, 0.05, 0), _take.bind(i))
		take.name = "Tin%d" % (i + 1)
		_takes.append(take)
	_show()


func _tin(i: int) -> BowlingAssembly:
	var art := BowlingAssembly.new()
	art.rounded(Vector3(0.15, 0.075, 0.1), 0.02, Vector3(0, 0.0375, 0), "#b4b8b9 r0.3 m0.85")
	art.rounded(Vector3(0.152, 0.05, 0.102), 0.02, Vector3(0, 0.0375, 0), TINS[i][1])
	art.box(Vector3(0.11, 0.032, 0.001), Vector3(0, 0.038, 0.0515), "#ece6d4 r0.8")
	art.text(TINS[i][0], 0.02, Vector3(0, 0.042, 0.0525), "#26241f r0.8", "sign")
	art.text("NET WT. FAIR", 0.007, Vector3(0, 0.027, 0.0525), "#26241f r0.8", "typed")
	return art


func _take(player: Player, i: int) -> void:
	eaten.append(i)
	hear("lab_files_tin", -12.0, 1.2)
	var held := LabFilesKit.held(&"lab_files_tin_food", "Tin: " + String(TINS[i][0]).to_lower(), _tin(i), Vector3(0.15, 0.075, 0.1), "Eat")
	held.on_use = func(by: Player) -> void:
		Sounds.play(by, "bite", Vector3.ZERO, -10.0, 0.9)
		Captions.say(by, TINS[i][2])
		Facts.announce(&"device_used", "ate:lab_" + String(TINS[i][0]).to_snake_case())
		Hands.of(by).discard()
	Hands.of(player).take(held)
	_show()


func reach(on: bool) -> void:
	super(on)
	if on:
		_show()


func opened() -> void:
	if eaten.size() >= TINS.size(): # Somebody has gone on guessing.
		eaten.clear()
		_show()


func _show() -> void:
	for i: int in _tins.size():
		_tins[i].visible = i not in eaten
		if crate.is_open:
			LabFilesKit.allow(_takes[i], i not in eaten)


func capture() -> Variant:
	return eaten


func restore(state: Variant) -> void:
	eaten = (state as Array).map(func(i: float) -> int: return int(i))
	_show()
