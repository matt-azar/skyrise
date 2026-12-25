extends Prop
## A real poster or photograph on the wall, framed or taped up. The origin is the middle of its back.

enum Hung { FRAME, TAPE, PINS }

@export var picture := "yellowstone"
@export var width := 0.5
@export var hung := Hung.FRAME
@export var frame := "#5c3d28 r0.55"
@export var mat := 0.0
@export var tilt := 0.0


func _ready() -> void:
	var shown := Vector2(width, width * MoonLivingKit.shape_of(picture))
	var sheet := QuadMesh.new()
	sheet.size = shown
	sheet.material = MoonLivingKit.picture(picture)
	var out := 0.012 if hung == Hung.FRAME else 0.006
	part(sheet, Vector3(0, 0, out))
	rotation.z = deg_to_rad(tilt)
	var around := shown + Vector2.ONE * mat * 2.0
	match hung:
		Hung.FRAME:
			if mat > 0.0:
				box(Vector3(around.x, around.y, 0.004), Vector3(0, 0, 0.008), "#ece7d8 r0.9")
			for side: float in [-1.0, 1.0]:
				rounded(Vector3(0.026, around.y + 0.05, 0.024), 0.005, Vector3(side * (around.x / 2.0 + 0.012), 0, 0.012), frame)
				rounded(Vector3(around.x + 0.0, 0.026, 0.0235), 0.005, Vector3(0, side * (around.y / 2.0 + 0.012), 0.012), frame)
		Hung.TAPE:
			box(Vector3(shown.x, shown.y, 0.003), Vector3(0, 0, 0.003), "#e4decb r0.9")
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				box(Vector3(0.055, 0.02, 0.001), Vector3(corner.x * shown.x / 2.0, corner.y * shown.y / 2.0, 0.0075), "#dcd3ac r0.6").rotation.z = corner.x * corner.y * -0.78
		Hung.PINS:
			box(Vector3(shown.x, shown.y, 0.003), Vector3(0, 0, 0.003), "#e4decb r0.9")
			ball(0.006, Vector3(0, shown.y / 2.0 - 0.012, 0.01), "#d2571e r0.4")
	MoonLivingKit.Squash.parts(self)
