extends Prop
## A bowl of mixed nuts. Someone keeps it filled.

const MOST := 34

var _nuts: MultiMesh
var _refill := 0.0


func _ready() -> void:
	_nuts = MultiMesh.new()
	_nuts.transform_format = MultiMesh.TRANSFORM_3D
	_nuts.use_colors = true
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.55
	_nuts.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, -0.0085), Vector2(0.0045, -0.006), Vector2(0.0058, -0.001), Vector2(0.0048, 0.004), Vector2(0, 0.009)]), paint, 9)
	_nuts.instance_count = MOST
	for i: int in MOST:
		var layer := i / 14
		var out := sqrt(fposmod(i * 0.618, 1.0)) * (0.054 - layer * 0.012)
		var spot := Vector3(cos(i * 2.4) * out, 0.03 + layer * 0.009 + out * 0.12, sin(i * 2.4) * out)
		_nuts.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(i * 1.1, i * 2.3, i * 0.7)), spot))
		_nuts.set_instance_color(i, Color(["#b9793a", "#d8b07a", "#8a4a22", "#e2c898"][i % 4]))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _nuts
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	handle("Have some nuts", Vector3(0.16, 0.1, 0.16), Vector3(0, 0.05, 0), _eat)
	set_process(false)


func _eat(player: Player) -> void:
	var left := _nuts.visible_instance_count if _nuts.visible_instance_count >= 0 else MOST
	if left <= 6:
		Captions.say(self, "Down to the filberts. Leave them for somebody.")
		return
	_nuts.visible_instance_count = left - 4
	Sounds.play(player.camera, "bowling_bar_crunch", Vector3(0, -0.1, -0.3), -10.0, randf_range(0.9, 1.1))
	_refill = 25.0
	set_process(true)


## The bowl is full again once nobody has watched it for a while.
func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not camera.is_position_in_frustum(global_position):
		_refill -= delta
	if _refill <= 0.0:
		_nuts.visible_instance_count = -1
		set_process(false)
