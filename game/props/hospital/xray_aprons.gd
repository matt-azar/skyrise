extends HospitalXrayProp
## Three lead aprons on hooks. One can be worn.

const COLORS := ["#4c1712 r0.6", "#22304e r0.6", "#4c1712 r0.6"]
const NAMES := ["PIKE", "GUEST", "BEAR"]

var worn := -1

var _aprons: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	for i: int in 3:
		var small := 0.55 if i == 2 else 1.0
		var root := pivot(Vector3((i - 1) * 0.36, 1.72, 0.06))
		var outline := PackedVector2Array([Vector2(-0.15, 0), Vector2(0.15, 0), Vector2(0.155, 0.45), Vector2(0.10, 0.68), Vector2(0.085, 0.86), Vector2(-0.085, 0.86), Vector2(-0.10, 0.68), Vector2(-0.155, 0.45)])
		var points := PackedVector2Array()
		for point: Vector2 in outline:
			points.append(point * small)
		part(Shapes.prism(points, 0.022, Blocks.material(COLORS[i])), Vector3(0, -0.90 * small, 0), root)
		for q: int in 3:
			rounded(Vector3(0.03 * small, 0.52 * small, 0.02), 0.009, Vector3((q - 1) * 0.095 * small, -0.60 * small, 0.010), COLORS[i], root)
		tube([Vector3(-0.07 * small, -0.05 * small, 0), Vector3(-0.03, 0.03, 0), Vector3(0.03, 0.03, 0), Vector3(0.07 * small, -0.05 * small, 0)], 0.007, "#2a2420 r0.6", root)
		rounded(Vector3(0.10, 0.034, 0.002), 0.001, Vector3(0, -0.24 * small, 0.0215), "#ece4cc r0.9", root)
		words(NAMES[i], 0.020, Vector3(0, -0.24 * small, 0.0232), Color("2a2420"), "typed", root)
		_aprons.append(root)
		_handles.append(handle("", Vector3(0.32, 0.86 * small, 0.12), Vector3((i - 1) * 0.36, 1.72 - 0.46 * small, 0.08), _touch.bind(i)))
	_describe()


func _describe() -> void:
	for i: int in 3:
		_aprons[i].visible = i != worn
		_handles[i].prompt = "Hang the apron up" if i == worn else ("Put on the lead apron" if i < 2 else "Put on the bear's apron")


func _touch(_player: Player, i: int) -> void:
	sound("hospital_xray_rustle", _handles[i].position, -5.0, 0.7)
	if i == worn:
		worn = -1
		Captions.say(self, "Everything is lighter now.")
	elif i == 2:
		Captions.say(self, "It is much too small for you. It fits the bear.")
	else:
		worn = i
		Captions.say(self, "Fifteen pounds of lead. Very safe. A little shorter.")
		var hospital := Hospital.of(self)
		if hospital != null:
			hospital.remark("Looked well in lead.")
	_describe()
