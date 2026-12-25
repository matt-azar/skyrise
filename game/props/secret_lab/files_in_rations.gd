extends LabFilesInside
## Six cans of food, bought to test what keeps.

const TINS: Array[Array] = [
	["BEEF STEW", "#8a4a32 r0.5"],
	["GREEN BEANS", "#5f7a5a r0.5"],
	["PEACHES", "#d9925a r0.5"],
	["CORN", "#c8b050 r0.5"],
	["RICE PUDDING", "#7d8f98 r0.5"],
	["CRACKERS", "#b08a5a r0.5"],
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
		var take := use("Take the " + String(TINS[i][0]).to_lower(), Vector3(0.19, 0.12, 0.15), at + Vector3(0, 0.05, 0), _take.bind(i))
		take.name = "Tin%d" % (i + 1)
		_takes.append(take)
	_show()


func _tin(i: int) -> LabFilesArt:
	var art := LabFilesArt.new()
	art.rounded(Vector3(0.15, 0.075, 0.1), 0.02, Vector3(0, 0.0375, 0), "#b4b8b9 r0.3 m0.85")
	art.rounded(Vector3(0.152, 0.05, 0.102), 0.02, Vector3(0, 0.0375, 0), TINS[i][1])
	art.box(Vector3(0.11, 0.032, 0.001), Vector3(0, 0.038, 0.0515), "#ece6d4 r0.8")
	art.text(TINS[i][0], 0.02, Vector3(0, 0.042, 0.0525), "#26241f r0.8", "sign")
	art.text("NET WT. 12 OZ", 0.007, Vector3(0, 0.027, 0.0525), "#26241f r0.8", "typed")
	return art


func _take(player: Player, i: int) -> void:
	eaten.append(i)
	hear("lab_files_tin", -12.0, 1.2)
	var held := LabFilesKit.held(&"lab_files_tin_food", "Can of " + String(TINS[i][0]).to_lower(), _tin(i), Vector3(0.15, 0.075, 0.1), "Eat")
	held.on_use = func(by: Player) -> void:
		Sounds.play(by, "bite", Vector3.ZERO, -10.0, 0.9)
		Facts.announce(&"device_used", "ate:lab_" + String(TINS[i][0]).to_snake_case())
		Hands.of(by).discard()
	Hands.of(player).take(held)
	_show()


func reach(on: bool) -> void:
	super(on)
	if on:
		_show()


func opened() -> void:
	if eaten.size() >= TINS.size():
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
