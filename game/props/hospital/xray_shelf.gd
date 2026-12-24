extends HospitalXrayProp
## Curiosities and lost property: a dozen things that are waiting to be looked into.

const TOP := 0.997
const HIGH := 1.472
## Where each stands: x, height, and how far round it is turned.
const PLACES: Dictionary[String, Array] = {
	"suitcase": [-1.48, TOP, 4.0], "radio": [-1.02, TOP, -6.0], "dollhouse": [-0.66, TOP, 8.0], "loaf": [-0.34, TOP, 14.0], "pineapple": [-0.09, TOP, 0.0], "bear": [0.18, TOP, -8.0],
	"box": [0.47, TOP, 6.0], "musicbox": [0.74, TOP, -10.0], "clock": [0.95, TOP, 5.0], "tower": [1.16, TOP, 0.0], "violin": [1.30, HIGH, -3.0], "ship": [0.62, HIGH, 0.0],
}

var _here: Dictionary[String, Node3D] = {}
var _handles: Dictionary[String, Interactable] = {}


func _ready() -> void:
	add_to_group(&"hospital_xray_shelf")
	for id: String in PLACES:
		var place: Array = PLACES[id]
		var size := HospitalXrayThings.size_of(id)
		var at := Vector3(place[0], place[1], 0.02 if place[1] < HIGH else -0.07)
		var shown := HospitalXrayThings.model(id)
		shown.position = at
		shown.rotation.y = deg_to_rad(float(place[2]))
		if id == "violin": # Leans on the wall.
			shown.rotation.x = -0.12
			shown.position.z = -0.04
		add_child(shown)
		_here[id] = shown
		_handles[id] = handle("", size.max(Vector3(0.14, 0.14, 0.14)), at + Vector3(0, size.y / 2.0, 0), _touch.bind(id))
	watch_hands()
	FloorManager.when_complete(func() -> void:
		var hospital := Hospital.of(self)
		if hospital != null:
			hospital.restored.connect(_missing)
		_missing())
	Hospital.listen_to(_here["bear"], "loop_hospital_clock", "A heart, or a very small watch, going steadily.")


## What lies on the machine isn't here too.
func _missing() -> void:
	await get_tree().process_frame
	var machine := HospitalXrayMachine.near(self)
	for id: String in PLACES:
		_here[id].visible = not (machine != null and machine.on_plate != null and String(machine.on_plate.id) == HospitalXrayThings.THING + id) and held_id() != HospitalXrayThings.THING + id
	hands_changed()


func hands_changed() -> void:
	var carried := held_id()
	for id: String in PLACES:
		var title := String(HospitalXrayThings.info(id).title)
		var is_mine := carried == HospitalXrayThings.THING + id
		_handles[id].prompt = ("Take the " if _here[id].visible else "Put back the ") + title.to_lower()
		offer(_handles[id], _here[id].visible or is_mine)


func _touch(player: Player, id: String) -> void:
	if _here[id].visible:
		var carried := held_id()
		if carried.begins_with(HospitalXrayThings.THING): # Put the other one back first.
			var other := carried.trim_prefix(HospitalXrayThings.THING)
			if PLACES.has(other):
				_here[other].visible = true
				Hands.of(player).discard()
		_here[id].visible = false
		Hands.of(player).take(HospitalXrayThings.thing(id))
		sound("hospital_xray_rustle", _here[id].position, -10.0)
	elif held_id() == HospitalXrayThings.THING + id:
		Hands.of(player).discard()
		_here[id].visible = true
		sound("hospital_xray_drop", _here[id].position, -8.0)
	hands_changed()
