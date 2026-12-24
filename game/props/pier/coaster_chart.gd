extends Prop
## The board that decides who is tall enough. One name is on it for every summer.

const EYE := Vector3(0, 1.3, 0.72)

var station_: PropStation


func _ready() -> void:
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.6, 1.8)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://art/textures/pier_coaster_chart/color.jpg")
	paint.roughness = 0.8
	sheet.material = paint
	part(sheet, Vector3(0, 0.96, -0.003))
	station_ = station("Measure yourself", "Esc  Step away", Vector3(0.66, 1.8, 0.1), Vector3(0, 0.95, 0.03), EYE, Vector3(-0.02, 1.18, 0))
	station_.began.connect(func() -> void: Captions.say(self, "Over 42 inches. You may ride.", 3.0))
