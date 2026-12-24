class_name HospitalChildrenBeds
extends HospitalChildrenProp
## Eight small beds in a row. Whoever has been treated lies here with a chart. The
## bench and the bedsteads are the prop's boxes, and `HospitalChildrenClinic` remembers
## who is in. The beds face +Z.

const GROUP := &"hospital_children_beds"
const MATTRESS := 0.685
## Where each bed's middle is along the bench.
const PLACES: Dictionary[String, float] = {"bear": -2.27, "soldier": -1.67, "rabbit": -1.07, "elephant": -0.47, "duck": 0.13, "giraffe": 0.73, "owl": 1.33, "dog": 2.13}
const SOUNDS: Dictionary[String, String] = {"elephant": "squeak", "duck": "quack", "owl": "hoot", "dog": "woof", "soldier": "knock", "rabbit": "giggle", "bear": "growl", "giraffe": "knock"}

var _toys: Dictionary[String, HospitalChildrenToy] = {}
var _flat: Dictionary[String, Node3D] = {}
var _tucked: Dictionary[String, Node3D] = {}
var _charts: Dictionary[String, Document] = {}
var _handles: Dictionary[String, Interactable] = {}


func _ready() -> void:
	add_to_group(GROUP)
	var number := 1
	for id: String in HospitalChildrenToy.ORDER:
		var x := PLACES[id]
		var bedding := model("bedding", self, ["flat", "tucked"])
		for one: MeshInstance3D in bedding.values():
			one.position = Vector3(x, MATTRESS, 0.02)
			if id == "dog": # A long blanket for a long dog, thrown over his middle.
				one.position = Vector3(x + 0.08, MATTRESS, -0.12)
				one.scale = Vector3(1.45, 0.55, 0.9)
		_flat[id] = bedding["flat"]
		_tucked[id] = bedding["tucked"]
		var plate := words(str(number), 0.05, Vector3(x, 0.94 if id != "dog" else 0.94, -0.332), Color("17307f"), "sign")
		plate.visibility_range_end = 9.0
		number += 1
		var chart := Document.new()
		chart.name = "Chart" + id.capitalize()
		chart.text = "hospital_children/" + id
		chart.title = "the chart"
		chart.lying = false
		chart.position = Vector3(x, 0.625, 0.374)
		chart.rotation.x = -0.16
		add_child(chart)
		_charts[id] = chart
		_handles[id] = handle("Look in on " + String(HospitalChildrenToy.about(id).name), Vector3(0.42 if id != "dog" else 0.8, 0.34, 0.4), Vector3(x, MATTRESS + 0.17, -0.08), _visit.bind(id))
		_show_bed(id, false)
	set_process(false)


## Puts these toys in their beds, and nobody else.
func show_patients(mended: Array, signature: Array) -> void:
	for id: String in HospitalChildrenToy.ORDER:
		if _toys.has(id):
			_toys[id].queue_free()
			_toys.erase(id)
		if id in mended:
			var toy := HospitalChildrenToy.make(id, self, true)
			if id == "giraffe":
				toy.cast.restore_strokes(signature)
			_lay(toy)
		_show_bed(id, id in mended)


## Takes a toy from the table.
func tuck_in(toy: HospitalChildrenToy) -> void:
	toy.reparent(self)
	_lay(toy)
	_show_bed(toy.id, true)
	sound(P + "cloth", toy.position, -8.0)


func _lay(toy: HospitalChildrenToy) -> void:
	var id := toy.id
	_toys[id] = toy
	var at := Vector3(PLACES[id], MATTRESS + 0.012, -0.17)
	var lean := Basis(Vector3.RIGHT, -0.2)
	match id:
		"soldier": # At attention, on his back.
			lean = Basis(Vector3.RIGHT, -PI / 2.0 + 0.12)
			at += Vector3(0, 0.055, 0.31)
		"duck":
			at += Vector3(0, -0.045, 0.04)
			lean = Basis(Vector3.RIGHT, -0.08)
		"owl":
			at += Vector3(0, -0.01, 0.0)
		"dog":
			at = Vector3(PLACES[id], MATTRESS + 0.004, -0.12)
			lean = Basis.IDENTITY
	toy.transform = Transform3D(lean, at)
	if id == "duck":
		Hospital.listen_to(toy, "loop_hospital_clock", "A small clock, going well.")
		set_process(true)
	elif id == "elephant":
		Hospital.listen_to(toy, "", "A squeak, breathing in and out.")


func _show_bed(id: String, is_taken: bool) -> void:
	_flat[id].visible = not is_taken
	_tucked[id].visible = is_taken
	_charts[id].visible = is_taken
	_charts[id].enabled = is_taken
	_charts[id].collision_layer = Interactable.LAYER if is_taken else 0
	_handles[id].enabled = is_taken
	_handles[id].collision_layer = Interactable.LAYER if is_taken else 0


func _visit(_by: Player, id: String) -> void:
	if not _toys.has(id):
		return
	var toy := _toys[id]
	sound(P + SOUNDS[id], toy.position + Vector3(0, 0.2, 0), -6.0)
	say(String(HospitalChildrenToy.about(id).visit))
	var rest := toy.scale
	var tween := create_tween()
	tween.tween_property(toy, "scale", rest * Vector3(1.04, 0.95, 1.04), 0.09)
	tween.tween_property(toy, "scale", rest, 0.3).set_trans(Tween.TRANS_BACK)


func _process(delta: float) -> void:
	if not _toys.has("duck"):
		set_process(false)
	elif away() < 5.0:
		_toys["duck"].tick(delta)
