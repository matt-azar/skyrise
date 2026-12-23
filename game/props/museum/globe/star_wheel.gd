extends Prop
## A rack of cardboard star wheels to borrow.

const SKY: Array[String] = [
	"January, 9 PM: Orion climbs in the south.", "February, 9 PM: Sirius is due south.", "March, 9 PM: Procyon rides high in the south.",
	"April, 9 PM: Leo stands high in the south.", "May, 9 PM: the Big Dipper is nearly overhead.", "June, 9 PM: Arcturus is high in the south.",
	"July, 9 PM: red Antares is low in the south.", "August, 9 PM: Vega is overhead.", "September, 9 PM: Deneb is overhead.",
	"October, 9 PM: Fomalhaut is alone, low in the south.", "November, 9 PM: Andromeda is overhead.", "December, 9 PM: Orion is rising in the east.",
]
const WIDE := 0.2


func _ready() -> void:
	for i: int in 3:
		var spare := make_wheel(i * 3)
		spare.position = Vector3(-0.24 + i * 0.24, 0.9, 0.0)
		spare.rotation_degrees.x = -22.0
		add_child(spare)
	words("STAR WHEELS", 0.045, Vector3(0, 1.385, -0.112), Color("e6c27a"), "deco")
	words("Please borrow one", 0.024, Vector3(0, 1.345, -0.112), Color("e6dcc0"), "serif")
	handle("Take a star wheel", Vector3(0.75, 0.3, 0.2), Vector3(0, 1.0, 0.02), func(player: Player) -> void:
		var month := int(Time.get_date_dict_from_system().month) - 1
		var held := Held.new(&"star_wheel", "Star wheel", Vector3(WIDE, 0.02, WIDE))
		held.add_child(make_wheel(month))
		held.data["month"] = month
		held.pose = Transform3D(Basis.from_euler(Vector3(-0.2, -0.1, 0)), Vector3(0.17, -0.24, -0.42))
		held.verb = "Turn the wheel"
		held.on_use = func(by: Player) -> void: turn_wheel(held, by)
		sound("page", Vector3(0, 1.0, 0), -8.0)
		Hands.of(player).take(held))


## Moves a wheel on by a month and says what is up.
static func turn_wheel(held: Held, by: Player) -> void:
	held.data["month"] = (int(held.data["month"]) + 1) % 12
	var month: int = held.data["month"]
	var disc := held.get_child(0).get_node(^"Disc") as Node3D
	held.create_tween().tween_property(disc, "rotation:z", disc.rotation.z + TAU / 12.0, 0.35).set_trans(Tween.TRANS_SINE)
	Sounds.play(by.camera, "page", Vector3(0, -0.1, -0.3), -14.0, 1.4)
	Captions.say(held, SKY[month])


## The sky at 9 in the evening of a month, 0 being January, inside a window for New York.
func make_wheel(month: int) -> Node3D:
	var wheel := Node3D.new()
	for id: String in ["Disc", "Cover"]:
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * (WIDE * 0.93 if id == "Disc" else WIDE)
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = load("res://art/textures/museum_star_wheel/%s.png" % id.to_lower()) as Texture2D
		paint.roughness = 0.7
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		quad.material = paint
		var sheet := MeshInstance3D.new()
		sheet.name = id
		sheet.mesh = quad
		sheet.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		sheet.position = Vector3(0, WIDE / 2.0, 0.0 if id == "Disc" else 0.002)
		wheel.add_child(sheet)
	# In the picture hour 0 is up, and the hour due south must be at the bottom.
	(wheel.get_node(^"Disc") as Node3D).rotation.z = deg_to_rad(180.0 + (4.6 + 2.0 * month) * 15.0)
	return wheel
