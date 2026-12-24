class_name HauntedOrganKeys
extends PianoKeys
## The organ's five octaves, from the same keys as the pianos.

const FROM := 36
const TO := 96


func _place(note: int) -> void:
	if note >= FROM and note <= TO:
		super(note)
		return
	var many := _blacks if is_black(note) else _whites
	many.set_instance_transform(int(_places[note - PianoVoice.LOW].z), Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -0.05, -0.1)))


func press(note: int, force := 0.6) -> void:
	if note >= FROM and note <= TO:
		super(note, force)


func note_at(point: Vector3) -> int:
	var note := super(point)
	return note if note >= FROM and note <= TO else -1
