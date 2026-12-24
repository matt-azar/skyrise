extends Prop
## Words painted on a wall, in the club's round letters. Lit like the wall.

@export_multiline var text := ""
@export var height := 0.2
@export var color := GymClub.WHITE
@export var font := "round"
@export var spacing := 1.05


func _ready() -> void:
	var paint := BowlingAssembly.new()
	var lines := text.split("\n")
	for i: int in lines.size():
		paint.text(lines[i], height, Vector3(0, -i * height * spacing, 0.004), color, font)
	var made := part(paint.build(), Vector3.ZERO)
	made.visibility_range_end = 0.0
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
