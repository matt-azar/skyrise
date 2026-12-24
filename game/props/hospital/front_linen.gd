extends Prop
## A cart of clean linen, still warm. Take a sheet, shake it out, fold it again, or
## put it back.

const SAID: Array[String] = ["Still warm.", "It smells of soap and the inside of an iron.", "A name tape in the corner: HALE MEM. 9. Bed nine's."]

var _taken := 0


func _ready() -> void:
	var top := BowlingAssembly.new()
	for i: int in 3:
		top.rounded(Vector3(0.34, 0.05, 0.4), 0.02, Vector3(-0.2, 0.925 + i * 0.052, 0), "#e9e5d8 r0.95" if i != 1 else "#c9d0e0 r0.95")
	for i: int in 6:
		top.rounded(Vector3(0.12, 0.028, 0.24), 0.012, Vector3(0.12 + (i % 2) * 0.15, 0.914 + (i / 2) * 0.03, 0.04), "#e9e5d8 r0.95" if i % 3 else "#17307f r0.95")
	HospitalFront.still(self, top)
	words("CLEAN", 0.05, Vector3(0, 0.955, 0.2435), Color("17307f"), "sign")
	handle("Take a clean sheet", Vector3(0.86, 0.6, 0.5), Vector3(0, 0.82, 0), _use)


func _use(player: Player) -> void:
	sound("hotel_sheets", Vector3(0, 0.9, 0), -10.0)
	if Hands.has(self, "hospital_front_sheet"):
		Hands.of(player).discard()
		Captions.say(self, "Back on the pile, corners in.")
		return
	Hands.of(player).take(_sheet())
	Captions.say(self, SAID[_taken % SAID.size()])
	_taken += 1


func _sheet() -> Held:
	var held := Held.new("hospital_front_sheet", "Clean sheet", Vector3(0.34, 0.1, 0.28))
	held.pose = Transform3D(Basis.from_euler(Vector3(0.15, 0, 0)), Vector3(0.1, -0.42, -0.55))
	var folded := BowlingAssembly.new()
	for i: int in 4:
		folded.rounded(Vector3(0.34, 0.022, 0.27), 0.01, Vector3(0, 0.012 + i * 0.021, 0), "#e9e5d8 r0.95")
	folded.box(Vector3(0.341, 0.004, 0.03), Vector3(0, 0.0865, 0.06), "#17307f r0.95")
	var shut := HospitalFront.still(held, folded)
	var tool := SurfaceTool.new() # Shaken out, it hangs from two corners.
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in 14:
		for column: int in 22:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var u := (column + corner.x) / 22.0
				var v := (row + corner.y) / 14.0
				var sag := 0.1 * 4.0 * u * (1.0 - u) * (1.0 - v * 0.6)
				tool.add_vertex(Vector3((u - 0.5) * 0.72, 0.3 - v * 0.8 - sag, 0.045 * sin(u * 19.0) * (0.25 + v) - 0.1))
	tool.index()
	tool.generate_normals()
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color("e9e5d8")
	cloth.roughness = 0.95
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(cloth)
	var open := part(tool.commit(), Vector3.ZERO, held)
	open.hide()
	held.verb = "Shake it out"
	held.on_use = func(by: Player) -> void:
		open.visible = not open.visible
		shut.visible = not open.visible
		held.verb = "Fold it" if open.visible else "Shake it out"
		Sounds.play(by, "hotel_sheet", Vector3(0, 1.2, -0.4), -8.0)
		Hands.of(by).describe()
	return held
