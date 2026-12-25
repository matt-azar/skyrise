extends Prop
## A strip of birch by the scale, with the staff's and visitors' heights in pencil.


func _ready() -> void:
	var made := BowlingAssembly.new()
	for inch: int in range(24, 80):
		var foot := inch % 12 == 0
		made.box(Vector3(0.05 if foot else 0.022, 0.0016, 0.0006), Vector3(-0.08 + (0.025 if foot else 0.011), inch * 0.0254, 0.0125), INK_LINE)
		if foot:
			made.text(str(inch / 12), 0.034, Vector3(-0.014, inch * 0.0254 + 0.022, 0.0126), INK_LINE, "serif_bold")
	for other: Array in [["Cass, 1938", 1.12], ["Cass, 1951", 1.83], ["P. Dunleavy", 1.61], ["W. Pike", 1.79], ["Ivy, 1951", 1.245]]:
		made.box(Vector3(0.09, 0.0012, 0.0006), Vector3(0.035, other[1], 0.0125), PENCIL)
		words(other[0], 0.02, Vector3(0.037, float(other[1]) + 0.012, 0.0128), Color("4a463e"), "hand")
	part(made.build(), Vector3.ZERO)


const INK_LINE := "#3a2a1c r0.9"
const PENCIL := "#4a463e r0.9"
