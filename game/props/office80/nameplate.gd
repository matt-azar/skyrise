extends Prop
## A desk nameplate: brass letters on a walnut bar.

@export var text := "I. OKAFOR"


func _ready() -> void:
	var name_words := words(text, 0.022, Vector3(0, 0.027, 0.0125), Color("e2bf78"), "sign")
	name_words.double_sided = false
	name_words.rotation.x = -0.15
	name_words.visibility_range_end = 9.0
	var bar := box(Vector3(maxf(name_words.get_aabb().size.x + 0.04, 0.16), 0.045, 0.014), Vector3(0, 0.024, 0.003), "#3a2418 r0.4")
	bar.rotation.x = -0.15
