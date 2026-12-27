extends Prop
## An enamel sign. The words are part of its mesh, so a sign is one draw.

const LOOKS: Dictionary[String, Array] = {
	"green": ["#1d4537 r0.3", "#e8dcb4 r0.5"], "black": ["#141615 r0.35", "#e0bf74 r0.5"], "red": ["#8a2015 r0.35", "#f0e6cc r0.5"],
}

@export var text := ""
@export var under := ""
@export var wide := 1.6
@export var look := "green"


func _ready() -> void:
	var paint: Array = LOOKS[look]
	var tall := 0.34 if under.is_empty() else 0.46
	var made := BowlingAssembly.new()
	made.rounded(Vector3(wide + 0.05, tall + 0.05, 0.02), 0.008, Vector3(0, 0, 0.012), PlantKit.BRASS)
	made.rounded(Vector3(wide, tall, 0.022), 0.01, Vector3(0, 0, 0.015), paint[0]) # Its back stays inside the brass: some hang free.
	made.box(Vector3(wide - 0.07, 0.008, 0.002), Vector3(0, tall / 2.0 - 0.035, 0.027), paint[1])
	made.box(Vector3(wide - 0.07, 0.008, 0.002), Vector3(0, 0.035 - tall / 2.0, 0.027), paint[1])
	var room := (wide - 0.2) / Lettering.font("deco").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * 64.0
	made.text(text, minf(0.17, room), Vector3(0, 0 if under.is_empty() else 0.07, 0.028), paint[1], "deco")
	if not under.is_empty():
		var space := (wide - 0.2) / Lettering.font("sign").get_string_size(under, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * 64.0
		made.text(under, minf(0.085, space), Vector3(0, -0.1, 0.028), paint[1], "sign")
	part(made.build(), Vector3.ZERO).visibility_range_end = 45.0
