class_name HauntedSlate
extends Prop
## Mrs. Tansy's slate: what the table still wants, and where she keeps it.
## Every slate in the house says the same.

const CHALK := Color(0.88, 0.87, 0.8, 0.92)

var _lines: Array[Label3D] = []
var _strokes: Array[MeshInstance3D] = []
var _heading: Label3D
var _foot: Label3D


func _ready() -> void:
	_heading = words("", 0.062, Vector3(0, 0.29, 0.027), CHALK, "hand")
	box(Vector3(0.4, 0.003, 0.001), Vector3(0, 0.245, 0.0235), "#d8d6cc r1")
	var wants: Array = HauntedSupper.data().wants
	for i: int in wants.size():
		var y := 0.2 - i * 0.082
		var label := words(wants[i].slate, 0.05, Vector3(-0.25, y, 0.027), CHALK, "hand")
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_lines.append(label)
		var where := words(wants[i].where, 0.027, Vector3(-0.2, y - 0.036, 0.027), Color(CHALK, 0.6), "hand")
		where.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var stroke := box(Vector3(0.2 + 0.012 * String(wants[i].slate).length(), 0.004, 0.001), Vector3(-0.08, y, 0.0285), "#e0ded4 r1")
		stroke.rotation.z = 0.02 * (i % 3 - 1)
		_strokes.append(stroke)
	_foot = words("", 0.042, Vector3(0, -0.315, 0.027), CHALK, "hand")
	handle("Read the slate", Vector3(0.6, 0.8, 0.08), Vector3(0, -0.02, 0.03), func(_by: Player) -> void: _say())
	HauntedSupper.when_restored(self, _write)
	HauntedSupper.hear(self, func(what: StringName, _about: Dictionary) -> void:
		if what in [&"table_laid", &"table_served", &"table_done"]:
			_write()
			if HauntedHouse.of(self).distance(global_position) < 10.0:
				sound("bowling_chalk", Vector3.ZERO, -14.0))


func _write() -> void:
	var left := HauntedSupper.left(self)
	var served := HauntedSupper.is_served(self)
	_heading.text = "All fed" if served else "Still wanted: %d" % left if left > 0 else "Ready to serve"
	_foot.text = "Thank you.  E.T." if served else "for 13, tonight" if left > 0 else "serve it at the table"
	var wants: Array = HauntedSupper.data().wants
	for i: int in wants.size():
		_strokes[i].visible = HauntedSupper.is_laid(self, wants[i].id)
		_lines[i].modulate.a = 0.4 if _strokes[i].visible else CHALK.a


func _say() -> void:
	if HauntedSupper.is_served(self):
		Captions.say(self, "The slate says all are fed.")
		return
	for want: Dictionary in HauntedSupper.data().wants:
		if not HauntedSupper.is_laid(self, want.id):
			Captions.say(self, "%d still wanted. Next is the %s, in the %s." % [HauntedSupper.left(self), String(want.title).to_lower(), "kitchen, on the range" if want.id == "tureen" else want.where])
			return
	Captions.say(self, "Nothing is wanted. Lift the lid of the tureen, at the table.")
