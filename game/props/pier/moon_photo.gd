extends Prop
## The paper moon by the wall. The seat is in the prop's data; this is the painting around it.


func _ready() -> void:
	var tool := PierMoonFlats.start()
	PierMoonFlats.cut(tool, "paper_moon", Transform3D(Basis.IDENTITY.scaled(Vector3(1.04, 1.1, 1.0)), Vector3(0, 0.16, -0.24)))
	PierMoonFlats.cut(tool, "crescent", Transform3D(Basis(Vector3.BACK, 0.05), Vector3(-0.08, 1.24, -0.02)))
	PierMoonFlats.batten(tool, 0.0, 2.2, 0.006, Transform3D(Basis.IDENTITY, Vector3(-0.35, 2.0, 0.0)))
	PierMoonFlats.batten(tool, 0.0, 2.2, 0.006, Transform3D(Basis.IDENTITY, Vector3(0.35, 2.0, 0.0)))
	tool.set_material(PierMoonFlats.lit("stars", 0.12))
	part(tool.commit(), Vector3.ZERO)
	words("YOUR PICTURE IN THE MOON  ·  10¢", 0.042, Vector3(0, 0.055, 0.333), Color("e2d2aa"), "sign")
