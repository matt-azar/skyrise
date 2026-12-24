extends Prop
## The table where cords are combed into a loom and tied. It is never finished.

const SAYS: Array[String] = ["You comb the cords straight and tie them. Forty-one cords.", "You tie another knot. Forty-two cords.", "Every one of them is labeled at one end.", "One is warm. You tie it in with the rest."]

var knots := 0

var _ties: Array[MeshInstance3D] = []


func _ready() -> void:
	remember()
	for i: int in 8:
		var tie := rounded(Vector3(0.014, 0.028, 0.25), 0.005, Vector3(-0.42 + i * 0.1, 0.865, 0.045), "#e8dfc0 r0.8")
		_ties.append(tie)
	handle("Comb the cords", Vector3(1.7, 0.24, 0.7), Vector3(0, 0.95, 0.02), func(_player: Player) -> void:
		knots += 1
		sound("security_tapes_slide", Vector3(0, 0.9, 0), -10.0, 1.4)
		Captions.say(self, SAYS[(knots - 1) % SAYS.size()])
		_show()).name = "Loom"
	_show()


func _show() -> void:
	for i: int in _ties.size():
		_ties[i].visible = i < 2 + knots % 7


func capture() -> Dictionary:
	return {"knots": knots}


func restore(state: Dictionary) -> void:
	knots = int(state.get("knots", 0))
	_show()
