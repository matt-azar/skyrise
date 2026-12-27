extends Prop
## The potting bench, with a tin of seed for the birds.

const GARDEN := Rect2(-20, -15, 7.7, 16.3)
const TIN := Vector3(-0.26, 0.86, 0.1)

var _lid: Node3D


func _ready() -> void:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.062, 0), Vector2(0.065, 0.004), Vector2(0.065, 0.128), Vector2(0.061, 0.13), Vector2(0.061, 0.095), Vector2(0, 0.095)], TIN, "#3f5a4a r0.4 m0.4", Vector3.ZERO, 28)
	made.lathe([Vector2(0, 0), Vector2(0.03, 0.0035), Vector2(0.061, 0.0)], TIN + Vector3(0, 0.094, 0), "#b89a5a r1", Vector3.ZERO, 28)
	part(made.build(), Vector3.ZERO)
	_lid = pivot(TIN + Vector3(0, 0.128, 0))
	var top := BowlingAssembly.new()
	top.lathe([Vector2(0.067, 0), Vector2(0.069, 0.002), Vector2(0.069, 0.014), Vector2(0.064, 0.019), Vector2(0.012, 0.021), Vector2(0.009, 0.03), Vector2(0.013, 0.037), Vector2(0, 0.041)], Vector3.ZERO, "#3f5a4a r0.4 m0.4", Vector3.ZERO, 28)
	part(top.build(), Vector3.ZERO, _lid)
	var tag := words("BIRD SEED", 0.018, TIN + Vector3(0, 0.07, 0.0665), Color("e9e2cc"), "serif_bold")
	tag.shaded = true
	tag.visibility_range_end = 4.0
	handle("Take a handful of seed", Vector3(0.16, 0.2, 0.16), TIN + Vector3(0, 0.08, 0), _take)


func _take(player: Player) -> void:
	if Hands.has(self, "cathedral_seed"):
		Hands.of(player).discard()
		return
	var seed_ := Held.new(&"cathedral_seed", "Bird seed", Vector3(0.09, 0.05, 0.09))
	seed_.verb = "Scatter some"
	seed_.data = {"left": 4}
	seed_.pose = Transform3D(Basis.from_euler(Vector3(0.15, 0.3, 0)), Vector3(0.18, -0.24, -0.46))
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.044, 0.022), Vector2(0.041, 0.022), Vector2(0.028, 0.004), Vector2(0, 0.004)], Vector3.ZERO, "#8a6a45 r0.7", Vector3.ZERO, 24)
	made.lathe([Vector2(0, 0.024), Vector2(0.02, 0.021), Vector2(0.04, 0.015)], Vector3.ZERO, "#b89a5a r1", Vector3.ZERO, 24)
	var body := MeshInstance3D.new()
	body.mesh = made.build()
	seed_.add_child(body)
	seed_.on_use = _scatter
	Hands.of(player).take(seed_)
	sound("cathedral_cloister_pebble_box", TIN, -20.0, 1.6)
	var lift := create_tween()
	lift.tween_property(_lid, ^"position:y", TIN.y + 0.2, 0.15)
	lift.tween_property(_lid, ^"position:y", TIN.y + 0.128, 0.2)


static func _scatter(player: Player) -> void:
	var seed_ := Hands.of(player).item
	var at := player.global_position
	var birds := player.get_tree().get_first_node_in_group(&"cathedral_birds") as CathedralCloisterBirds
	if birds == null or not GARDEN.has_point(Vector2(at.x, at.z)) or absf(at.y - birds.global_position.y) > 1.0:
		Captions.say(player, "The birds are in the garden.")
		return
	var left := int(seed_.data["left"]) - 1
	seed_.data["left"] = left
	Sounds.play(player.camera, "greenhouse_leaves", Vector3(0, -0.3, -0.5), -16.0, 1.6)
	birds.feed(at + Basis(Vector3.UP, player.yaw) * Vector3(0, 0, -1.7))
	Captions.say(player, "The birds come down to eat.")
	if left <= 0:
		Hands.of(player).discard()
