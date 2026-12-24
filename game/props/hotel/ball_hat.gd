class_name HotelBallHat
extends Prop
## A hat on its peg or stand, to try on. Mirrors show the hat, and nobody in it.
##
## The origin is where the brim rests.

const KINDS: Dictionary[String, String] = {"top": "top hat", "bowler": "bowler hat", "cloche": "cloche", "crown": "paper crown", "feather": "feathered headdress"}
const WORN := ^"HotelHat"

@export_enum("top", "bowler", "cloche", "crown", "feather") var sort := "top"

var _hat: Node3D
var _use: Interactable


## What the player has on, or "".
static func worn(node: Node) -> String:
	var player := node.get_tree().get_first_node_in_group(&"player") as Player
	var hat := player.camera.get_node_or_null(WORN) if player != null else null
	return String(hat.get_meta(&"sort")) if hat != null else ""


func _ready() -> void:
	add_to_group(&"hotel_hats")
	_hat = pivot(Vector3.ZERO)
	build(sort, _hat)
	_use = handle("", Vector3(0.3, 0.24, 0.3), Vector3(0, 0.09, 0), _swap)
	FloorManager.when_complete(_show)


func _swap(player: Player) -> void:
	var before := worn(self)
	take_off(player)
	if before != sort:
		put_on(player, sort)
		Captions.say(self, {"top": "It fits.", "bowler": "A little warm.", "cloche": "It fits. It smells of violets.", "crown": "Your majesty.", "feather": "It takes a certain walk."}[sort])
	Sounds.play(self, "hotel_coat", Vector3.ZERO, -14.0, 1.4)
	get_tree().call_group(&"hotel_hats", &"_show")


static func take_off(player: Player) -> void:
	var old := player.camera.get_node_or_null(WORN)
	if old != null:
		player.camera.remove_child(old)
		old.queue_free()


static func put_on(player: Player, which: String) -> void:
	var hat := Node3D.new()
	hat.name = String(WORN)
	hat.set_meta(&"sort", which)
	player.camera.add_child(hat)
	hat.position = Vector3(0, 0.1, 0.06)
	build(which, hat)
	for mesh: Node in hat.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).layers = HotelBallMirror.ONLY_MIRRORS
		(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	player.camera.cull_mask &= ~HotelBallMirror.ONLY_MIRRORS


func _show() -> void:
	var mine := worn(self) == sort
	_hat.visible = not mine
	_use.prompt = "Put the %s back" % KINDS[sort] if mine else "Try on the " + KINDS[sort]


static func build(which: String, parent: Node3D) -> void:
	var outline := PackedVector2Array()
	var paint := "#15151a r0.35"
	var band := "#5a1420 r0.5"
	match which:
		"top":
			outline = [Vector2(0.15, 0.012), Vector2(0.152, 0.004), Vector2(0.1, 0), Vector2(0.095, 0.01), Vector2(0.09, 0.09), Vector2(0.1, 0.17), Vector2(0.0001, 0.172)]
		"bowler":
			paint = "#3a2a1e r0.8"
			outline = [Vector2(0.142, 0.02), Vector2(0.14, 0.008), Vector2(0.1, 0), Vector2(0.097, 0.05), Vector2(0.085, 0.095), Vector2(0.05, 0.122), Vector2(0.0001, 0.13)]
		"cloche":
			paint = "#6a7a5a r0.9"
			band = "#e2c890 r0.5"
			outline = [Vector2(0.135, -0.03), Vector2(0.11, -0.005), Vector2(0.1, 0.03), Vector2(0.09, 0.08), Vector2(0.055, 0.115), Vector2(0.0001, 0.125)]
		"crown":
			for i: int in 9:
				var turn := Basis(Vector3.UP, TAU * i / 9)
				_mesh(Shapes.prism(PackedVector2Array([Vector2(-0.034, 0), Vector2(0.034, 0), Vector2(0.034, 0.05), Vector2(0, 0.1), Vector2(-0.034, 0.05)]), 0.002, Blocks.material("#e0b040 r0.4 m0.5")), Transform3D(turn, turn * Vector3(0, 0, 0.093)), parent)
			return
		"feather":
			band = "hotel_gold"
			for i: int in 7:
				var lean := Basis(Vector3.BACK, (i - 3) * 0.24)
				_mesh(Shapes.prism(PackedVector2Array([Vector2(-0.008, 0), Vector2(0.008, 0), Vector2(0.034, 0.16), Vector2(0.026, 0.25), Vector2(0, 0.29), Vector2(-0.026, 0.25), Vector2(-0.034, 0.16)]), 0.006, Blocks.material(["#1f6a66 r0.7", "#a82a3a r0.7", "#e6d6b0 r0.8"][i % 3])), Transform3D(lean, lean * Vector3(0, 0.05, 0) + Vector3(0, 0, -0.07 - (i % 2) * 0.008)), parent)
	if not outline.is_empty():
		_mesh(Shapes.lathe(outline, Blocks.material(paint)), Transform3D.IDENTITY, parent)
	_mesh(Shapes.lathe(PackedVector2Array([Vector2(0.1005, 0.005), Vector2(0.0985, 0.032)]), Blocks.material(band)), Transform3D.IDENTITY, parent)


static func _mesh(mesh: Mesh, at: Transform3D, parent: Node3D) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.transform = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
