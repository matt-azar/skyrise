extends Prop
## An iron meteorite with one face cut and etched. Please touch.

const WORDS: Array[String] = [
	"Cold. Colder than the room.",
	"Smooth, where a hundred years of hands have been.",
	"It is older than the ground you are standing on.",
	"Iron and nickel. It rings a little.",
	"The dents are where the air melted it.",
	"It fell for longer than there have been oceans.",
]

var touches := 0


func _ready() -> void:
	remember()
	var iron := MuseumCrystals.new(52)
	iron.rock(Transform3D(Basis.from_euler(Vector3(0.2, 0.4, 0.3)), Vector3.ZERO), Vector3(0.86, 0.62, 0.6), 0.22, 0.34, 26, false)
	part(iron.mesh(Blocks.material("#3b322c r0.42 m0.75")), Vector3(-0.08, 0.985, 0))
	# The slice cut from its end stands beside it.
	var outline := PackedVector2Array()
	for i: int in 26:
		var angle := TAU * i / 26.0
		var far := 1.0 + 0.09 * sin(angle * 3.0 + 1.0) + 0.05 * sin(angle * 5.0)
		outline.append(Vector2(cos(angle) * 0.21, sin(angle) * 0.17) * far)
	var slice := pivot(Vector3(0.54, 0.965, 0.14))
	slice.rotation = Vector3(-0.22, -0.3, 0)
	part(Shapes.prism(outline, 0.022, MuseumCrystals.material("iron")), Vector3.ZERO, slice)
	box(Vector3(0.2, 0.03, 0.12), Vector3(0.54, 0.76, 0.12), "museum_walnut")
	lamp(Vector3(0.35, 1.75, 0.75), Color("fff0dc"), 0.75, 2.2)
	handle("Touch the meteorite", Vector3(0.84, 0.62, 0.62), Vector3(-0.08, 1.04, 0), _touch)


func _touch(_player: Player) -> void:
	sound("museum_iron", Vector3(0, 1.0, 0.2), -8.0, randf_range(0.94, 1.06))
	Captions.say(self, WORDS[touches % WORDS.size()])
	touches += 1
	fact("museum/meteorite")


func capture() -> Dictionary:
	return {"touches": touches}


func restore(state: Dictionary) -> void:
	touches = int(state.get("touches", 0))
