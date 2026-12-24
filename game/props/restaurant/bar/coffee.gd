extends Prop
## A cup of coffee somebody left half full. It is always half full.

const LINES: Array[String] = ["Half a cup, still hot. Not yours.", "Still half a cup.", "Black, and very good. Still half a cup."]

var _sips := 0


func _ready() -> void:
	cylinder(0.0315, 0.001, Vector3(0, 0.036, 0), "#2a150b r0.08")
	handle("Take a sip", Vector3(0.14, 0.09, 0.14), Vector3(0, 0.045, 0), func(_player: Player) -> void:
		sound("slurp", Vector3.ZERO, -18.0, 1.1)
		Captions.say(self, LINES[mini(_sips, LINES.size() - 1)])
		_sips += 1)
