class_name HospitalNightCalls
extends Prop
## The board where a lamp lights for each bed on the ward that rings. Pressing a lit
## lamp puts it out, which the ward is told. Miss Moss's hiccups have set hers off.

const HUM := 9.0 # Metres from which the buzzer is heard.

var lit: Array[bool] = []

var _lamps: Array[MeshInstance3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	HospitalNight.picture(self, "panels", HospitalNight.PANELS.calls, Vector2(0.96, 0.5), Vector3(0, 0, 0.0315))
	for i: int in 10:
		var at := Vector3((i % 5 - 2) * 0.18, 0.0764 - (i / 5) * 0.1876, 0.034)
		var glow := part(Shapes.sphere(Vector3(0.07, 0.07, 0.046), Blocks.material("#ffd890 r0.3 g2.2"), 18), at)
		_lamps.append(glow)
		_handles.append(handle("", Vector3(0.16, 0.17, 0.08), at + Vector3(0, -0.03, 0.02), func(_player: Player) -> void: _press(i)))
		lit.append(false)
		_light(i, i == 3)
	FloorManager.when_complete(func() -> void:
		var hospital := Hospital.of(self)
		if hospital != null:
			hospital.news.connect(_hear))


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	var saved: Array = state if state is Array else []
	for i: int in mini(saved.size(), 10):
		_light(i, bool(saved[i]))


func _hear(what: StringName, about: Dictionary) -> void:
	var bed := int(about.get("bed", 0))
	if what == &"called" and bed >= 1 and bed <= 10 and not lit[bed - 1]:
		_light(bed - 1, true)
		sound("hospital_night_buzz", Vector3.ZERO, -10.0)


func _press(i: int) -> void:
	if not lit[i]:
		sound("hospital_night_key", _lamps[i].position, -14.0, 1.3)
		var who := Hospital.patient(Hospital.in_bed(i + 1))
		Captions.say(self, "Bed %d is quiet. %s" % [i + 1, "That is you." if i == 6 else String(who.get("name", "")) + "."], 2.0)
		return
	_light(i, false)
	sound("hospital_night_key", _lamps[i].position, -8.0)
	HospitalNight.tell(self, &"answered", {"bed": i + 1})
	fact("hospital_night_answered")


func _light(i: int, now: bool) -> void:
	lit[i] = now
	_lamps[i].visible = now
	_handles[i].prompt = "Put out the light for bed %d" % (i + 1) if now else "Bed %d" % (i + 1)
