class_name HauntedStudyOwl
extends HauntedProp
## A stuffed owl on a perch.

const HEAD := Vector3(0, 1.52, 0.0)
const FEATHER := "#5b4630 r0.95"
const PALE := "#a08a66 r0.95"
const DARK := "#30241a r0.95"


func _ready() -> void:
	_build()
	handle("Stroke the owl", Vector3(0.3, 0.5, 0.3), Vector3(0, 1.4, 0), func(_player: Player) -> void: _stroke())


func _build() -> void:
	# Folded wings, a pale breast with rows of bars, and a short tail.
	lathe([Vector2(0.0, 0.0), Vector2(0.05, 0.02), Vector2(0.095, 0.1), Vector2(0.115, 0.2), Vector2(0.105, 0.3), Vector2(0.075, 0.37), Vector2(0.0, 0.39)], Vector3(0, 1.12, 0), FEATHER)
	for side: float in [-1.0, 1.0]:
		var wing := ball(0.5, Vector3(side * 0.092, 1.3, -0.025), DARK)
		wing.scale = Vector3(0.07, 0.34, 0.18)
		wing.rotation = Vector3(0.12, 0, side * 0.1)
		wing.visibility_range_end = 0.0
	var breast := ball(0.5, Vector3(0, 1.31, 0.05), PALE)
	breast.scale = Vector3(0.165, 0.32, 0.14)
	for row: int in 5:
		for i: int in 5 - row % 2:
			var angle := (i - (4 - row % 2) / 2.0) * 0.36
			var wide := 0.083 * sin(0.75 + row * 0.4)
			var bar := ball(0.009, Vector3(sin(angle) * wide, 1.2 + row * 0.047, 0.05 + cos(angle) * wide * 0.86), DARK)
			bar.scale = Vector3(1.0, 1.7, 0.4)
	box(Vector3(0.09, 0.16, 0.02), Vector3(0, 1.07, -0.075), DARK).rotation.x = 0.35
	for side: float in [-1.0, 1.0]:
		for toe: int in 3:
			tube([Vector3(side * 0.045 + (toe - 1) * 0.014, 1.135, 0.02), Vector3(side * 0.045 + (toe - 1) * 0.019, 1.132, 0.055), Vector3(side * 0.045 + (toe - 1) * 0.021, 1.105, 0.066)], 0.006, "#8a7446 r0.7")
	var head := pivot(HEAD)
	var skull := ball(0.5, Vector3.ZERO, FEATHER, head)
	skull.scale = Vector3(0.21, 0.19, 0.18)
	for side: float in [-1.0, 1.0]:
		var ring := ball(0.5, Vector3(side * 0.046, 0.008, 0.066), PALE, head)
		ring.scale = Vector3(0.1, 0.105, 0.05)
		ring.rotation.y = side * 0.35
		var eye := ball(0.026, Vector3(side * 0.047, 0.012, 0.077), "#e09020 r0.05 g0.25", head)
		eye.rotation.y = side * 0.2
		ball(0.0145, Vector3(side * 0.05, 0.012, 0.0915), "#050403 r0.03", head)
		var tuft := part(HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.022, 0.0), Vector2(0.012, 0.05), Vector2(0, 0.085)]), Blocks.material(DARK), 8), Vector3(side * 0.062, 0.068, 0.02), head)
		tuft.rotation = Vector3(-0.15, 0, -side * 0.45)
	var beak := part(HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.012, 0.012), Vector2(0.01, 0.03), Vector2(0, 0.045)]), Blocks.material("#1c1712 r0.3"), 10), Vector3(0, 0.0, 0.092), head)
	beak.rotation.x = PI - 0.35


func _stroke() -> void:
	sound("haunted_study_slide", HEAD, -20.0, 1.6)
	Captions.say(self, "A great horned owl, stuffed in 1890.")
