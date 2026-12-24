extends YellowProp
## A drip from the ceiling, with a bucket under it that never gets fuller.

const EVERY := 2.7
const FALL := 2.45

var has_bucket := true

var _bucket: Node3D
var _drop: MeshInstance3D
var _handle: Interactable
var _time := 0.0
var _landed := false


func _ready() -> void:
	_bucket = _make(self)
	_drop = ball(0.006, Vector3(0, 2.68, 0), "#d8d2b0 r0.05")
	_handle = handle("Take the bucket", Vector3(0.32, 0.34, 0.32), Vector3(0, 0.16, 0), _use)


static func _make(to: Node3D) -> Node3D:
	var made := Node3D.new()
	to.add_child(made)
	var wall: Array[Vector2] = [Vector2(0, 0.004), Vector2(0.105, 0.004), Vector2(0.14, 0.27), Vector2(0.147, 0.275), Vector2(0.144, 0.268), Vector2(0.108, 0.0), Vector2(0, 0)]
	wall.reverse()
	Blocks.add_mesh(made, "Bucket", Shapes.lathe(PackedVector2Array(wall), Blocks.material("#97947f r0.4 m0.6")), Vector3.ZERO)
	Blocks.add_mesh(made, "Water", Blocks.cylinder_mesh(Vector3(0.23, 0.004, 0.23), "#6e6a48 r0.05 m0.3"), Vector3(0, 0.10, 0))
	Blocks.add_mesh(made, "Handle", Shapes.tube(PackedVector3Array([Vector3(-0.145, 0.265, 0), Vector3(-0.12, 0.21, 0.09), Vector3(0, 0.185, 0.155), Vector3(0.12, 0.21, 0.09), Vector3(0.145, 0.265, 0)]), 0.004, Blocks.material("#6b685a r0.4 m0.6")), Vector3.ZERO)
	return made


func _use(by: Player) -> void:
	if has_bucket:
		var item := held(&"yellow_bucket", "Bucket", Vector3(0.28, 0.28, 0.28))
		_make(item)
		item.pose = Transform3D(Basis.IDENTITY, Vector3(0.26, -0.55, -0.62))
		give(by, item)
	else:
		Hands.of(by).discard()
	has_bucket = not has_bucket
	_bucket.visible = has_bucket
	sound("yellow_bucket", Vector3.UP * 0.2, -10.0)


func _process(delta: float) -> void:
	_handle.enabled = has_bucket or Hands.has(self, "yellow_bucket")
	_handle.prompt = "Take the bucket" if has_bucket else "Put the bucket back"
	_time += delta
	var fallen := 6.0 * maxf(_time - EVERY * 0.55, 0.0) ** 2
	var bottom := 0.11 if has_bucket else 0.0
	_drop.visible = _time > 0.4 and 2.68 - fallen > bottom
	_drop.position.y = 2.685 - fallen
	_drop.scale = Vector3.ONE * smoothstep(0.4, EVERY * 0.55, _time)
	if not _landed and 2.68 - fallen <= bottom:
		_landed = true
		sound("yellow_drip" if has_bucket else "yellow_drip_carpet", Vector3(0, bottom, 0), -13.0, randf_range(0.94, 1.06))
	if _time >= EVERY:
		_time = 0.0
		_landed = false
	# Someone puts another one there.
	if not has_bucket and not Hands.has(self, "yellow_bucket") and player_distance() > 9.0 and is_unseen(Vector3(0, 0.15, 0)):
		has_bucket = true
		_bucket.show()
