extends Prop
## The coffee machine and the tea urn. Each finds a clean cup, or fills the empty
## one the player brings back.

@export var drink := "coffee"
@export var spout_at := [0, 0.22, 0.1]

var spout: Vector3
var _pick: Interactable
var _pour: Interactable
var _cup: Node3D
var _stream: MeshInstance3D
var _busy := false


func _ready() -> void:
	spout = AtticKit.vec(spout_at)
	_stream = part(Shapes.lathe(PackedVector2Array([Vector2(0.004, 0), Vector2(0.003, 1)]), Blocks.material(AtticItems.ITEMS[drink].drink), 8), Vector3(spout.x, 0.02, spout.z))
	_stream.scale.y = spout.y - 0.02
	_stream.hide()
	_pour = handle("Pour a cup of " + drink, Vector3(0.3, 0.5, 0.3), Vector3(0, 0.3, 0), _fill)
	_pour.name = "Pour"
	_pick = handle("Take the " + drink, Vector3(0.14, 0.14, 0.14), Vector3(spout.x, 0.06, spout.z + 0.03), _take)
	_pick.name = "Pick"
	_pick.enabled = false
	_pick.collision_layer = 0


func _fill(player: Player) -> void:
	if _busy or _cup != null:
		return
	if Hands.has(self, "empty_cup"):
		Hands.of(player).discard()
	_busy = true
	_cup = pivot(Vector3(spout.x, 0.012, spout.z))
	_cup.add_child(AtticItems.build(drink))
	var drops := _cup.get_child(0).get_node(^"Drink") as Node3D
	drops.scale.y = 0.02
	sound("tv_attic_pour", spout, -6.0)
	_stream.show()
	var tween := create_tween()
	tween.tween_property(drops, "scale:y", 1.0, 1.7)
	tween.tween_callback(func() -> void:
		_stream.hide()
		_busy = false
		_pick.enabled = true
		_pick.collision_layer = Interactable.LAYER
		_pour.enabled = false)


func _take(player: Player) -> void:
	if _cup == null or _busy:
		return
	_cup.queue_free()
	_cup = null
	_pick.enabled = false
	_pick.collision_layer = 0
	_pour.enabled = true
	Hands.of(player).take(AtticItems.make(drink))
