extends HospitalXrayProp
## Three lead aprons on hooks. One can be worn.

const CLOTHES := "res://art/models/hospital_clothes/hospital_clothes.glb"
const KINDS: Array[String] = ["apron_red", "apron_blue", "apron_red"]
const NAMES := ["PIKE", "VISITOR", "CHILD"]

var worn := -1

var _aprons: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	for i: int in 3:
		var small := 0.55 if i == 2 else 1.0
		var root := pivot(Vector3((i - 1) * 0.36, 1.72, 0.06))
		MadeModel.add(root, CLOTHES, KINDS[i], Vector3(0, 0.03, 0), Vector3.ZERO, small)
		rounded(Vector3(0.10, 0.034, 0.002), 0.001, Vector3(0, -0.24 * small, 0.042 * small), "#ece4cc r0.9", root)
		words(NAMES[i], 0.020, Vector3(0, -0.24 * small, 0.042 * small + 0.0018), Color("2a2420"), "typed", root)
		_aprons.append(root)
		_handles.append(handle("", Vector3(0.32, 0.86 * small, 0.12), Vector3((i - 1) * 0.36, 1.72 - 0.46 * small, 0.08), _touch.bind(i)))
	_describe()


func _describe() -> void:
	for i: int in 3:
		_aprons[i].visible = i != worn
		_handles[i].prompt = "Hang the apron up" if i == worn else ("Put on the lead apron" if i < 2 else "Child's apron")


func _touch(_player: Player, i: int) -> void:
	sound("hospital_xray_rustle", _handles[i].position, -5.0, 0.7)
	if i == worn:
		worn = -1
	elif i == 2:
		Captions.say(self, "This is a child's size.")
	else:
		worn = i
	_describe()
