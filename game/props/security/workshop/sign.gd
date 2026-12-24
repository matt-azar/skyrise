extends Prop
## A plate with words, for the camera workshop and the classroom.

@export_multiline var text := "BUILDING SECURITY"
@export var width := 0.6
@export var height := 0.16
@export var letters := 0.06
@export var plate := "#24423a r0.35"
@export var ink := "#e8e0c6"
@export var font := "sign"


func _ready() -> void:
	rounded(Vector3(width, height, 0.014), 0.005, Vector3(0, 0, 0.007), plate)
	var said := words(text, letters, Vector3(0, 0, 0.016), Color(ink), font)
	said.visibility_range_end = maxf(8.0, letters * 220.0)
	if minf(width, height) > 0.1:
		for side: float in [-1.0, 1.0]:
			ball(0.006, Vector3(side * (width / 2.0 - 0.02), 0, 0.014), "#b8a878 r0.3 m0.8")
