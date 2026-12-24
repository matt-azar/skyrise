extends Prop
## The painted words on the stands of the Midway's food court, drawn as one.

const INK := "#e2d2aa r0.7"
const RED := "#7a3a30 r0.7"


func _ready() -> void:
	var made := BowlingAssembly.new()
	# From the prop's origin at 10, 8
	_stand(made, Transform3D(Basis.IDENTITY, Vector3(2.4, 0, -4.85)), "COTTON CANDY", "SPUN WHILE YOU WAIT")
	_stand(made, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(3.0, 0, 1.7)), "RED HOTS", "FRANKFURTERS  •  ONIONS")
	_stand(made, Transform3D(Basis(Vector3.UP, PI), Vector3(0.1, 0, 5.15)), "ICE COLD LEMONADE", "SODAS  •  CRUSHED ICE")
	var fountain := Vector3(-0.75, 1.352, 5.15 + 0.3185)
	made.text("SODA", 0.075, fountain + Vector3(0, 0.012, 0), RED, "script", Vector3(0, 180, 0))
	made.text("5 CENTS", 0.026, fountain + Vector3(0, -0.04, 0), RED, "sign_light", Vector3(0, 180, 0))
	made.text("SPIN", 0.02, Vector3(2.45, 1.012, -5.21 + 0.2715), RED, "sign")
	for side: float in [1.0, -1.0]: # Both long sides of the wagon, which faces west
		var turn := Basis(Vector3.UP, -PI / 2.0 * side)
		var at := Vector3(-2.25, 0, 2.0) + turn * Vector3(-0.2 * side, 0.69, 0.397)
		made.text("Popcorn", 0.2, at, INK, "script", Vector3(0, -90.0 * side, 0))
	var butter := Vector3(-2.25, 0, 2.0) + Basis(Vector3.UP, -PI / 2.0) * Vector3(0.6, 1.045, 0.5595)
	made.text("BUTTER", 0.017, butter, RED, "sign", Vector3(0, -90, 0))
	part(made.build(), Vector3.ZERO)


static func _stand(made: BowlingAssembly, where: Transform3D, name_of: String, small: String) -> void:
	var turn := Vector3(0, rad_to_deg(where.basis.get_euler().y), 0)
	made.text(name_of, 0.25, where * Vector3(0, 3.235, -0.392), INK, "sign", turn)
	made.text(small, 0.075, where * Vector3(0, 0.515, 0.0235), RED, "sign_light", turn)
