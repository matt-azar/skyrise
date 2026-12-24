class_name DramaRack
extends Prop
## Costumes for a radio play. The hat makes no difference, and critics notice.

const BRIM := ^"DramaHat"
const FELT := "#3a2c24 r0.95"

var _hat: Node3D
var _take: Interactable


## Whether the player has the hat on.
static func is_wearing_hat(from: Node) -> bool:
	var player := from.get_tree().get_first_node_in_group(&"player") as Player
	return player != null and player.camera.has_node(BRIM)


func _ready() -> void:
	_hat = pivot(Vector3(0.42, 1.735, 0.0))
	_make_hat(_hat)
	_take = handle("", Vector3(0.36, 0.26, 0.38), Vector3(0.42, 1.8, 0.0), _use_hat)
	_describe()


func _use_hat(player: Player) -> void:
	var worn := player.camera.get_node_or_null(BRIM)
	if worn != null:
		player.camera.remove_child(worn)
		worn.queue_free()
	else:
		var brim := Node3D.new()
		brim.name = String(BRIM)
		player.camera.add_child(brim)
		# The underside of the brim, just where one is.
		var edge: Array[Vector2] = [Vector2(0.09, 0.0), Vector2(0.15, 0.004), Vector2(0.19, 0.016), Vector2(0.192, 0.02), Vector2(0.09, 0.012)]
		var ring := lathe(edge, Vector3(0, 0.106, 0.02), FELT, brim)
		ring.scale = Vector3(1.0, 1.0, 1.12)
		Captions.say(self, "It makes no difference. You feel it in the voice.")
		Facts.put("radio_drama.hat", true)
	sound("page", _hat.position, -10.0, 0.7)
	_describe()


func _describe() -> void:
	var worn := is_inside_tree() and is_wearing_hat(self)
	_hat.visible = not worn
	_take.prompt = "Hang up the hat" if worn else "Try on the hat"


## A wide fedora with a teal band and a feather.
func _make_hat(at: Node3D) -> void:
	var felt: Array[Vector2] = [Vector2(0.08, 0.0), Vector2(0.155, 0.012), Vector2(0.17, 0.03), Vector2(0.166, 0.033), Vector2(0.15, 0.018), Vector2(0.092, 0.014), Vector2(0.09, 0.05), Vector2(0.082, 0.11), Vector2(0.062, 0.128), Vector2(0.03, 0.118), Vector2(0, 0.112)]
	part(Shapes.lathe(PackedVector2Array(felt), Blocks.material(FELT), 28, Vector2(1, 1.15)), Vector3.ZERO, at)
	var ribbon: Array[Vector2] = [Vector2(0.093, 0.016), Vector2(0.0945, 0.018), Vector2(0.092, 0.048), Vector2(0.09, 0.05)]
	part(Shapes.lathe(PackedVector2Array(ribbon), Blocks.material("#1f5558 r0.6"), 28, Vector2(1, 1.15)), Vector3.ZERO, at)
	var feather := part(Shapes.sphere(Vector3(0.006, 0.13, 0.03), Blocks.material("#d8752e r0.8")), Vector3(0.1, 0.085, 0.01), at)
	feather.rotation = Vector3(0.45, 0, -0.18)
	RadioParts.fuse(at)
