class_name RomeStreetBed
extends Prop
## Cinna's bed. Lie down and the poet's dream comes: supper with Caesar, who is not
## at the table. It ends with a pounding at the door.

var dreams := 0

var _station: PropStation
var _lids: RomeStreetEyelids
var _voice: Voice
var _night := 0 # Counts up, so that a dream left early stops.


func _ready() -> void:
	remember()
	_station = station("Lie down", "[Esc]  Get up", Vector3(1.9, 0.4, 0.8), Vector3(0, 0.5, 0), Vector3(-0.62, 0.82, 0.05), Vector3(2, 0.9, 1.5))
	_station.field_of_view = 62.0
	_station.began.connect(_sleep)
	_station.finished.connect(_wake)
	_lids = RomeStreetEyelids.new()
	add_child(_lids)
	_voice = Voice.add_to(self, Vector3(-0.6, 0.9, 0), -3.0)


func _feast() -> RomeStreetFeast:
	return get_tree().get_first_node_in_group(RomeStreetFeast.GROUP) as RomeStreetFeast


func _sleep() -> void:
	_night += 1
	var night := _night
	var feast := _feast()
	if feast != null:
		var eye := to_global(Vector3(-0.62, 0.85, 0.05))
		_station.aim(Transform3D(Basis.looking_at(feast.global_position + Vector3.UP * 0.95 - eye), eye))
	sound("rome_street_bed", Vector3.UP * 0.4, -8.0)
	await get_tree().create_timer(0.7, false).timeout
	if night != _night:
		return
	await _lids.move(1.0, 1.3).finished
	if night != _night:
		return
	if feast != null:
		feast.dream(true)
	_voice.speak("rome_street/dream")
	await get_tree().create_timer(0.7, false).timeout
	if night != _night:
		return
	await _lids.move(0.0, 1.6).finished
	if night != _night:
		return
	if feast != null:
		await feast.serve(func() -> bool: return night == _night)
	if night != _night:
		return
	dreams += 1
	var door := get_tree().get_first_node_in_group(RomeStreetDoor.GROUP) as RomeStreetDoor
	if door != null:
		door.pound()
	await _lids.move(1.0, 0.25).finished
	if night != _night:
		return
	if feast != null:
		feast.dream(false)
	await get_tree().create_timer(0.5, false).timeout
	if night != _night:
		return
	_station.leave()


func _wake() -> void:
	_night += 1
	_voice.quiet()
	if _feast() != null:
		_feast().dream(false)
	_lids.move(0.0, 0.5)


func capture() -> Variant:
	return dreams


func restore(state: Variant) -> void:
	dreams = int(state)
