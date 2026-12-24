extends Prop
## A bucket under a leak. Drops fall while somebody is near enough to hear them,
## and one in four misses.

@export var height := 3.7

const WATER := 0.175

var _drop: MeshInstance3D
var _ring: MeshInstance3D
var _timer := Timer.new()
var _drops := 0


func _ready() -> void:
	_drop = part(Shapes.sphere(Vector3(0.011, 0.02, 0.011), Blocks.material("#c4d8dc r0.05 m0.2"), 8), Vector3(0, height, 0))
	_drop.visibility_range_end = 9.0
	_drop.hide()
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.92
	hoop.outer_radius = 1.0
	hoop.rings = 24
	hoop.ring_segments = 4
	hoop.material = Blocks.material("#8fa6aa r0.05")
	_ring = part(hoop, Vector3(0, WATER, 0))
	_ring.visibility_range_end = 6.0
	_ring.hide()
	_timer.one_shot = true
	_timer.timeout.connect(_fall)
	add_child(_timer)
	_timer.start(1.0 + float(hash(global_position) % 100) / 30.0)


func _fall() -> void:
	_timer.start(randf_range(2.4, 5.5))
	if not PierStoryModels.is_near(self, 13.0):
		return
	_drops += 1
	var misses := _drops % 4 == 0
	var to := Vector3(0.3, 0.01, 0.35) if misses else Vector3(0, WATER, 0)
	_drop.position = Vector3(to.x, height, to.z)
	_drop.show()
	var tween := create_tween()
	tween.tween_property(_drop, "position:y", to.y, sqrt(2.0 * (height - to.y) / 9.8)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tween.finished
	_drop.hide()
	if misses:
		sound("aquarium_drip", to, -20.0, randf_range(1.1, 1.3))
		for node: Node in get_tree().get_nodes_in_group(PierStoryPuddle.GROUP):
			if (node as Node3D).global_position.distance_to(global_position) < 1.2:
				(node as PierStoryPuddle).ripple()
		return
	sound("pier_story_drip_%d" % (_drops % 3), to, -10.0, randf_range(0.96, 1.05))
	_ring.show()
	_ring.scale = Vector3(0.01, 0.01, 0.01)
	var spread := create_tween()
	spread.tween_property(_ring, "scale", Vector3(0.11, 0.004, 0.11), 0.5)
	spread.tween_callback(_ring.hide)
