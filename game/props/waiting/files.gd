extends Prop
## A steel cabinet. The ones in the file room have a drawer for every floor of
## the building, with the player's visits. The ones behind the windows hold forms.

const HEIGHTS: Array[float] = [1.17, 0.845, 0.52, 0.195]
const FACE := Vector3(0.42, 0.305, 0.018)
const FORMS: Array[String] = ["Form 1, in letter and legal size.", "Form 2. The top one has been filled out in pencil.", "Form 6, with photographs from this year.", "Form 12, and a spare ink pad.",
	"Rolls of tickets for the number machine.", "Pencils and a box of paper clips.", "Receipts from last month.", "Birthday cards for the clerks.",
	"Form 30, Change of Address.", "Form 2, the edition before the March revision.", "A gray cardigan.", "A folder marked LATER.",
	"Envelopes with windows.", "Envelopes without windows.", "Letters from the public, sorted by month.", "A sandwich, wrapped, with today's date on it."]

@export var first := 0

var _drawers: Array[Node3D] = []
var _open := -1


func _ready() -> void:
	for i: int in 4:
		var drawer := pivot(Vector3(0, HEIGHTS[i], 0.3))
		part(WaitingKit.join([[Blocks.rounded_mesh(FACE, 0.005, "#878a76 r0.5"), Transform3D.IDENTITY],
			[Blocks.box_mesh(Vector3(0.12, 0.014, 0.025), "#a39d90 r0.3 m0.8"), WaitingKit.at(0, -0.04, 0.02)],
			[Blocks.box_mesh(Vector3(0.17, 0.05, 0.004), "#e6dcc0 r0.8"), WaitingKit.at(0, 0.06, 0.011)],
			[Blocks.box_mesh(Vector3(0.38, 0.2, 0.45), "#4a4c40 r0.7"), WaitingKit.at(0, -0.03, -0.24)],
			[Blocks.box_mesh(Vector3(0.34, 0.02, 0.4), "#c9a468 r0.9"), WaitingKit.at(0, 0.078, -0.24)]]), Vector3.ZERO, drawer)
		words(_label_of(i), 0.021, Vector3(0, 0.06, 0.0135), WaitingKit.INK, "typed", drawer).width = 500.0
		_drawers.append(drawer)
		handle("Open the drawer", FACE + Vector3(0, 0, 0.05), Vector3.ZERO, func(_player: Player) -> void: _toggle(i), drawer)


func _stop(i: int) -> Dictionary:
	var stops := Building.stops()
	return stops[first + i] if first + i < stops.size() else {}


func _label_of(i: int) -> String:
	if first >= 100:
		return "FORMS"
	var stop := _stop(i)
	return "" if stop.is_empty() else "LEVEL " + String(stop.label)


func _toggle(i: int) -> void:
	var opening := _open != i
	for k: int in 4:
		var to := 0.62 if k == i and opening else 0.3
		if not is_equal_approx(_drawers[k].position.z, to):
			create_tween().tween_property(_drawers[k], "position:z", to, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	sound("drawer_open" if opening else "drawer_close", _drawers[i].position, -9.0)
	_open = i if opening else -1
	if opening:
		Captions.say(self, contents(i))


func contents(i: int) -> String:
	if first >= 100:
		return "(%s)" % FORMS[(first - 100 + i) % FORMS.size()]
	var stop := _stop(i)
	if stop.is_empty():
		return "(Empty.)"
	var times := int(Facts.value("floor_entered:%d" % int(stop.level), 0))
	if times == 0:
		return "%s. %s" % [Visited.title_of(stop), WaitingKit.data().levels_empty]
	return "%s. One visitor on file, %s." % [stop.name, "once" if times == 1 else "twice" if times == 2 else "%d times" % times]
