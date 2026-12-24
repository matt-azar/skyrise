extends Prop
## The milk cooler in the cafeteria: a chest with a sliding lid.

const DATE := "Best by June 19."

var _lid: Node3D
var _open := false


func _ready() -> void:
	_lid = pivot(Vector3(-0.3, 0.92, 0))
	rounded(Vector3(0.58, 0.03, 0.56), 0.008, Vector3.ZERO, SchoolKit.CHROME, _lid)
	box(Vector3(0.12, 0.02, 0.03), Vector3(0.2, 0.024, 0), "#2b2924 r0.5", _lid)
	var rows: Array[Transform3D] = []
	for i: int in 20:
		rows.append(SchoolKit.at(-0.5 + (i % 5) * 0.08, 0.72, -0.15 + (i / 5) * 0.09, Vector3(0, sin(i * 3.0) * 0.1, 0)))
	SchoolKit.crowd(self, SchoolThings.mesh("milk"), rows)
	handle("Slide the lid", Vector3(0.6, 0.1, 0.56), Vector3(0, 0.03, 0), func(_player: Player) -> void: slide(not _open), _lid)
	handle("Take a milk", Vector3(0.44, 0.2, 0.44), Vector3(-0.34, 0.78, 0), func(player: Player) -> void:
		if _open:
			Hands.of(player).take(_carton()))


func slide(wide: bool) -> void:
	_open = wide
	sound("school_wood_drawer", Vector3(0, 0.92, 0), -10.0, 1.2)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_lid, "position:x", 0.28 if wide else -0.3, 0.35)


func _carton() -> Held:
	var made := SchoolThings.held("milk", "Carton of milk", DATE)
	made.verb = "Open the carton"
	made.data = {"sips": 4}
	made.on_use = func(by: Player) -> void:
		if made.verb.begins_with("Open"):
			Sounds.play(made, "school_milk_open", Vector3.ZERO, -8.0)
			made.verb = "Drink"
			Captions.say(by, DATE)
		elif int(made.data.sips) > 0:
			made.data.sips = int(made.data.sips) - 1
			Sounds.play(made, "school_milk_sip", Vector3.ZERO, -9.0)
			if int(made.data.sips) == 0:
				made.verb = "Look"
				made.title = "Empty carton"
				fact("school_milk")
		else:
			Captions.say(by, "Missing: a hallway. Have you seen it?")
		Hands.of(by).describe()
	return made
