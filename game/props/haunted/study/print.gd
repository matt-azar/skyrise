class_name HauntedStudyPrint
extends HauntedProp
## A picture on a wall to step up to and look at. The origin is its middle.

@export var picture := ""
@export var width := 0.8
@export var height := 1.0
@export var frame := "wood"
@export var title := ""
@export var prompt := "Look at the picture"
@export var note := ""


func _ready() -> void:
	var deep := 0.004
	if frame == "wood":
		deep = 0.03
		for side: float in [-1.0, 1.0]:
			rounded(Vector3(0.075, height + 0.15, 0.045), 0.012, Vector3(side * (width / 2.0 + 0.036), 0, 0.022), "haunted_wood")
			rounded(Vector3(width + 0.15, 0.075, 0.045), 0.012, Vector3(0, side * (height / 2.0 + 0.036), 0.022), "haunted_wood")
			box(Vector3(0.012, height, 0.036), Vector3(side * (width / 2.0 - 0.004), 0, 0.02), "haunted_brass")
			box(Vector3(width, 0.012, 0.036), Vector3(0, side * (height / 2.0 - 0.004), 0.02), "haunted_brass")
	else: # Pinned up by its corners.
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			ball(0.008, Vector3(corner.x * (width / 2.0 - 0.02), corner.y * (height / 2.0 - 0.02), 0.01), "haunted_brass")
	var sheet := QuadMesh.new()
	sheet.size = Vector2(width, height)
	sheet.material = HauntedStudy.paint(picture, 0.55 if frame == "wood" else 0.9, 0.05)
	part(sheet, Vector3(0, 0, deep))
	if not title.is_empty():
		var wide := title.length() * 0.0105 + 0.04
		rounded(Vector3(wide, 0.04, 0.008), 0.003, Vector3(0, -height / 2.0 - 0.115, 0.004), "haunted_brass")
		words(title, 0.021, Vector3(0, -height / 2.0 - 0.115, 0.009), Color("1c1208"), "serif")
	var away := maxf(height * 0.72, width * 0.42) + 0.1
	var place := station(prompt, note, Vector3(width, height, 0.08), Vector3(0, 0, 0.04), Vector3(0, 0, away), Vector3.ZERO)
	place.used.connect(func(_player: Player) -> void:
		if not note.is_empty():
			Captions.say(self, note, 5.0))
