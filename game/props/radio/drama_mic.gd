class_name DramaMic
extends Prop
## A ribbon microphone with somebody's name on it. Its pilot lamp lights when
## the part is spoken. Nobody stands there.

const GROUP := &"radio_drama_mics"

@export var number := 0

var voice: Voice

var _lamp: MeshInstance3D
var _name: Label3D


static func at_number(from: Node, wanted: int) -> DramaMic:
	for node: Node in from.get_tree().get_nodes_in_group(GROUP):
		if (node as DramaMic).number == wanted:
			return node as DramaMic
	return null


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_lamp = ball(0.009, Vector3(0, 1.375, 0.036), "#3a1408 r0.3")
	var card := pivot(Vector3(0, 1.16, 0.03))
	rounded(Vector3(0.25, 0.062, 0.006), 0.003, Vector3.ZERO, "#efe4c8 r0.7", card)
	_name = words("", 0.028, Vector3(0, 0, 0.005), Color("2a241d"), "typed", card)
	card.rotation.x = -0.14
	voice = Voice.add_to(self, Vector3(0, 1.5, -0.25), 0.0)
	voice.earshot = 0.0 # The script has the words.
	handle("Tap the microphone", Vector3(0.2, 0.42, 0.2), Vector3(0, 1.45, 0), func(_player: Player) -> void: tap())


func set_part(title: String) -> void:
	_name.text = title


func show_speaking(now: bool) -> void:
	_lamp.mesh.surface_set_material(0, Blocks.material("#ff5a20 r0.3 g4" if now else "#3a1408 r0.3"))


## The tap goes out over the station if the desk lets it.
func tap() -> void:
	var air := RadioAir.on(self)
	if air != null and air.is_open(RadioAir.Channel.MIC) and not air.is_busy(RadioAir.Channel.MIC):
		air.play(RadioAir.Channel.MIC, Sounds.stream("radio_ribbon_tap"), &"tap", "tap", global_position + Vector3.UP * 1.4)
	else:
		sound("radio_ribbon_tap", Vector3(0, 1.45, 0), -4.0)
	show_speaking(true)
	create_tween().tween_callback(show_speaking.bind(false)).set_delay(0.5)
