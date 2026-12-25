extends LullBackProp
## A scrap of paper pinned to a wall. Look closer and it says what it says.

@export_multiline var text := ""
@export var width := 0.16
@export var height := 0.12
@export var paint := "#e9dfc4"
@export var ink := "2a2f4a"
@export var font := "hand"
@export var letter := 0.02
@export var tilt := 0.0
## Said when looked at closely, if the words alone aren't enough.
@export var aside := ""


func _ready() -> void:
	var sheet := pivot(Vector3.ZERO)
	sheet.rotation.z = deg_to_rad(tilt)
	var made := BowlingAssembly.new()
	made.box(Vector3(width, height, 0.0012), Vector3(0, 0, 0.0016), paint + " r0.95")
	made.ball(Vector3(0.011, 0.011, 0.008), Vector3(0, height / 2.0 - 0.012, 0.005), ["#b8402e r0.4", "#c9a24a r0.4 m0.6", "#2f5a6e r0.4"][absi(hash(text)) % 3], Vector3.ZERO, 8)
	put(made, sheet)
	var label := words(text, letter, Vector3(0, -0.006, 0.0032), Color(ink), font, sheet)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.width = (width - 0.016) / label.pixel_size
	label.line_spacing = -10.0
	label.visibility_range_end = 7.0
	handle("Read the note", Vector3(maxf(width, 0.12), maxf(height, 0.1), 0.05), Vector3(0, 0, 0.02), func(_player: Player) -> void:
		sound("page", Vector3.ZERO, -20.0, 1.2)
		say(aside if not aside.is_empty() else "“%s”" % text.replace("\n", " ")))
