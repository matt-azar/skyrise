extends Prop
## A strip of birch by the scale with pencil marks on it. One child is measured every
## night. She has grown a quarter of an inch.

const MARKS: Array[Array] = [["IVY", 1.245], ["Ivy", 1.245], ["Ivy", 1.245], ["Ivy, again", 1.245], ["Ivy", 1.2515]]


func _ready() -> void:
	var made := BowlingAssembly.new()
	for inch: int in range(24, 80):
		var foot := inch % 12 == 0
		made.box(Vector3(0.05 if foot else 0.022, 0.0016, 0.0006), Vector3(-0.08 + (0.025 if foot else 0.011), inch * 0.0254, 0.0125), INK_LINE)
		if foot:
			made.text(str(inch / 12), 0.034, Vector3(-0.014, inch * 0.0254 + 0.022, 0.0126), INK_LINE, "serif_bold")
	for other: Array in [["Cass, 1938", 1.12], ["Cass, with shoes", 1.83], ["Peg D.", 1.61], ["W. Pike (hat)", 1.79]]:
		made.box(Vector3(0.09, 0.0012, 0.0006), Vector3(0.035, other[1], 0.0125), PENCIL)
		words(other[0], 0.02, Vector3(0.037, float(other[1]) + 0.012, 0.0128), Color("4a463e"), "hand")
	for i: int in MARKS.size(): # The same line, gone over night after night.
		made.box(Vector3(0.096, 0.0018, 0.0006), Vector3(0.032, float(MARKS[i][1]), 0.0125), "#17307f r0.9")
	part(made.build(), Vector3.ZERO)
	words("Ivy  4:00", 0.021, Vector3(0.04, 1.233, 0.0128), Color("17307f"), "hand")
	words("+ ¼ in.!", 0.02, Vector3(0.04, 1.266, 0.0128), Color("8a1a10"), "hand")
	handle("Read the marks", Vector3(0.18, 0.3, 0.05), Vector3(0, 1.3, 0.02), func(_player: Player) -> void:
		Captions.say(self, "Ivy, at four o'clock. Ivy, at four o'clock. The line is worn into the wood. The newest is a quarter inch higher."))


const INK_LINE := "#3a2a1c r0.9"
const PENCIL := "#4a463e r0.9"
