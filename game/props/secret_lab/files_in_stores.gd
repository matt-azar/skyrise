extends LabFilesInside
## Coffee, tea and sugar for the canteen, in one-pound tins.

const KINDS: Array[Dictionary] = [
	{"name": "Coffee", "color": "#7a2a22 r0.35 m0.3"},
	{"name": "Tea", "color": "#3f6a58 r0.35 m0.3"},
	{"name": "Sugar", "color": "#c9b98a r0.35 m0.3"},
]

var left: Array = [6, 6, 6]
var _tins: Array = [[], [], []]
var _takes: Array[Interactable] = []


func fill() -> void:
	straw(20, 0.02)
	for k: int in 3:
		for i: int in 6:
			var at := Vector3((k - 1) * 0.25 + (i % 2 - 0.5) * 0.1, 0.025 + (0.112 if i >= 4 else 0.0), 0.12 - (i / 2 % 2) * 0.12)
			_tins[k].append(crate.part(_tin(KINDS[k]).build(), at, self))
		var take := use("", Vector3(0.22, 0.24, 0.28), Vector3((k - 1) * 0.25, 0.14, 0.09), _take.bind(k))
		take.name = String(KINDS[k].name)
		_takes.append(take)
	_show()


static func _tin(kind: Dictionary) -> LabFilesArt:
	var art := LabFilesArt.new()
	art.cylinder(0.04, 0.1, Vector3(0, 0.05, 0), kind.color, Vector3.ZERO, 16)
	art.cylinder(0.0415, 0.006, Vector3(0, 0.103, 0), "#b4b8b9 r0.35 m0.8", Vector3.ZERO, 16)
	art.box(Vector3(0.052, 0.036, 0.002), Vector3(0, 0.055, 0.0405), "#ece6d4 r0.8")
	art.text(String(kind.name).to_upper(), 0.0125, Vector3(0, 0.061, 0.0418), "#26241f r0.8", "sign")
	art.text("NET WT. 1 LB", 0.007, Vector3(0, 0.048, 0.0418), "#26241f r0.8", "typed")
	return art


func _take(player: Player, k: int) -> void:
	var id := "lab_files_stores_%d" % k
	if Hands.has(self, id):
		Hands.of(player).discard()
		left[k] = mini(int(left[k]) + 1, 6)
	elif int(left[k]) > 0:
		left[k] = int(left[k]) - 1
		Hands.of(player).take(LabFilesKit.held(StringName(id), "Tin of " + String(KINDS[k].name).to_lower(), _tin(KINDS[k]), Vector3(0.09, 0.11, 0.09)))
	hear("lab_files_tin", -14.0, 1.3)
	_show()


func _show() -> void:
	for k: int in 3:
		var one := String(KINDS[k].name).to_lower()
		_takes[k].prompt = "Put back the " + one if Hands.has(self, "lab_files_stores_%d" % k) else "Take a tin of " + one
		if crate.is_open:
			LabFilesKit.allow(_takes[k], int(left[k]) > 0 or Hands.has(self, "lab_files_stores_%d" % k))
		for i: int in 6:
			(_tins[k][i] as Node3D).visible = i < int(left[k])


func reach(on: bool) -> void:
	super(on)
	_show()


func capture() -> Variant:
	return left


func restore(state: Variant) -> void:
	left = (state as Array).map(func(count: float) -> int: return int(count))
	_show()
