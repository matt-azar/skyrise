class_name MobyMastheadPaper
extends Prop
## An old print in a tarred frame, or a plan or board nailed to the wall. Hung by its middle.

@export var picture := "eight_bells"
@export var height := 0.6
@export var framed := true


func _ready() -> void:
	var quad := MobyMastheadKit.paper(picture, height)
	var size := quad.size
	var art := BowlingAssembly.new()
	if framed:
		for side: float in [-1.0, 1.0]:
			art.box(Vector3(size.x + 0.1, 0.05, 0.034), Vector3(0, side * (size.y / 2.0 + 0.022), 0.017), "#2c2119 r0.6")
			art.box(Vector3(0.05, size.y + 0.01, 0.034), Vector3(side * (size.x / 2.0 + 0.022), 0, 0.017), "#2c2119 r0.6")
			art.box(Vector3(size.x, 0.006, 0.026), Vector3(0, side * (size.y / 2.0 - 0.002), 0.013), "#8f7440 r0.5 m0.6")
			art.box(Vector3(0.006, size.y, 0.026), Vector3(side * (size.x / 2.0 - 0.002), 0, 0.013), "#8f7440 r0.5 m0.6")
		var facts := MobyMastheadKit.facts_of(picture)
		if facts.has("title"):
			var name_ := String(facts.title).get_slice(",", 0).get_slice(" (", 0)
			var line := name_ + ", " + String(facts.artist).get_slice(" (", 0)
			if line.length() > 52:
				line = name_
			art.box(Vector3(line.length() * 0.0105 + 0.04, 0.034, 0.004), Vector3(0, -size.y / 2.0 - 0.085, 0.002), "#d8caa6 r0.9")
			art.text(line, 0.022, Vector3(0, -size.y / 2.0 - 0.085, 0.0046), "#2a2018 r0.9", "serif")
	else:
		for x: float in [-1.0, 1.0]:
			for y: float in [-1.0, 1.0]:
				art.ball(Vector3(0.014, 0.014, 0.008), Vector3(x * (size.x / 2.0 - 0.018), y * (size.y / 2.0 - 0.018), 0.012), "#26282a r0.6 m0.6", Vector3.ZERO, 8)
		art.box(Vector3(size.x - 0.004, size.y - 0.004, 0.008), Vector3(0, 0, 0.004), "#5c4a36 r0.9")
	part(art.build(), Vector3.ZERO)
	part(quad, Vector3(0, 0, 0.0095 if not framed else 0.006))
