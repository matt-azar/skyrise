extends Prop
## The eight great jars on the ledge over the drawers. What medicines need that is wet,
## and one that is greasy, comes out of them by the cup.

const GAP := 0.32

var _handles: Array[Interactable] = []


func _ready() -> void:
	var jars: Array = HospitalPharmacy.data().jars
	var glass := HospitalGlassware.new()
	add_child(glass)
	var brass: Array = []
	for i: int in jars.size():
		var jar: Dictionary = jars[i]
		var x := (i - (jars.size() - 1) / 2.0) * GAP
		var where := Transform3D(Basis.from_scale(Vector3.ONE * 1.62), Vector3(x, 0.03, 0))
		var greasy := String(jar.part) == "lanolin"
		glass.add(4 if greasy else 0, where, Color("efe6d2") if greasy else Color(String(jar.color)), 0.42, 0.86, 2.0)
		HospitalGlassware.name_on(self, 4 if greasy else 0, where, jar.name)
		brass.append([Blocks.cylinder_mesh(Vector3(0.18, 0.03, 0.18), HospitalPharmacy.BRASS), Vector3(x, 0.015, 0)])
		if not greasy:
			brass.append([Shapes.tube(PackedVector3Array([Vector3(x, 0.052, 0.08), Vector3(x, 0.052, 0.118), Vector3(x, 0.03, 0.124)]), 0.007, null, 8), Vector3.ZERO])
			brass.append([Blocks.box_mesh(Vector3(0.034, 0.005, 0.007), HospitalPharmacy.BRASS), Vector3(x, 0.066, 0.104)])
			brass.append([Blocks.cylinder_mesh(Vector3(0.007, 0.014, 0.007), HospitalPharmacy.BRASS), Vector3(x, 0.058, 0.104)])
		var made := handle(("Take a spoon of " if greasy else "Fill a cup with ") + String(jar.name).to_lower(), Vector3(GAP - 0.03, 0.4, 0.26), Vector3(x, 0.2, 0.02), _take.bind(i))
		made.name = String(jar.name).replace(" ", "")
		_handles.append(made)
	glass.finish()
	part(HospitalPharmacy.joined({HospitalPharmacy.BRASS: brass}), Vector3.ZERO)


func _take(player: Player, which: int) -> void:
	var jar: Dictionary = HospitalPharmacy.data().jars[which]
	if HospitalPharmacyParts.gather(player, jar.part):
		sound("hospital_pharmacy_cup", _handles[which].position, -6.0)
	Captions.say(self, jar.words)
