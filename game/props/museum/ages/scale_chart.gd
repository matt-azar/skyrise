extends Prop
## A painted board of heights to stand against. Crouching counts.

const TALL: Array[Array] = [["Hoplophoneus, at the shoulder", 0.48], ["Dire wolf, at the shoulder", 0.8],
	["The mammoth behind you", 3.44]]

var _marker: Node3D
var _label: Label3D


func _ready() -> void:
	for i: int in 36:
		var tall := (i + 1) * 0.1
		var long := 0.16 if i % 5 == 4 else 0.08
		box(Vector3(long, 0.006, 0.002), Vector3(-0.45 + long / 2.0, tall, 0.031), "#2a2119")
		if i % 5 == 4:
			words("%.1f m" % tall, 0.045, Vector3(-0.21, tall, 0.033), Color("2a2119"), "typed")
	for mark: Array in TALL:
		box(Vector3(0.6, 0.008, 0.002), Vector3(0.15, float(mark[1]), 0.031), "#7a5a2a")
		var name_text := words(String(mark[0]), 0.044, Vector3(0.44, float(mark[1]) + 0.03, 0.033), Color("4a3414"), "serif")
		name_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_marker = pivot(Vector3(0, 1.8, 0.05))
	box(Vector3(0.98, 0.012, 0.012), Vector3.ZERO, "#b8322a r0.5", _marker)
	_label = words("You", 0.055, Vector3(0.44, 0.035, 0.006), Color("b8322a"), "serif_bold", _marker)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_marker.visible = false
	handle("Stand against the chart", Vector3(1.0, 2.0, 0.08), Vector3(0, 1.2, 0.04), _measure)


func _measure(player: Player) -> void:
	var shape := (player.get_node(^"Shape") as CollisionShape3D).shape as CapsuleShape3D
	var tall := shape.height
	if not _marker.visible:
		_marker.position.y = 0.3
		_marker.visible = true
	_label.text = "You, %d cm" % roundi(tall * 100.0)
	create_tween().set_trans(Tween.TRANS_CUBIC).tween_property(_marker, "position:y", tall, 0.5)
	sound("museum_ages_lever", Vector3(0, tall, 0), -10.0, 1.3)
	var over := roundi((3.44 - tall) * 100.0)
	Captions.say(self, "You are %d cm tall. The mammoth behind you has %d cm on you%s." % [
			roundi(tall * 100.0), over, ", and it is standing up straight" if tall < 1.7 else ""])
