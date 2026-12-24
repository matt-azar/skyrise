class_name MobyChapelBasket
extends Prop
## A widow's knitting, left for any man going out: a basket of gray mittens, all for
## the left hand. Take one, wear it, or put it back.

const THINGS := "res://art/models/moby_chapel/things.glb"
const LYING: Array[Array] = [ # Place, turn
	[Vector3(-0.09, 0.10, 0.02), 25.0], [Vector3(0.08, 0.11, -0.02), -40.0], [Vector3(-0.02, 0.135, -0.07), 80.0],
	[Vector3(0.02, 0.15, 0.04), 170.0], [Vector3(-0.05, 0.175, 0.0), -15.0],
]

var taken := 0

var _mittens: Array[Node3D] = []


static func mitten() -> Mesh:
	var scene := (load(THINGS) as PackedScene).instantiate()
	var mesh := (scene.get_node(^"mitten") as MeshInstance3D).mesh
	scene.free()
	return mesh


func _ready() -> void:
	remember()
	var wool := mitten()
	for place: Array in LYING:
		var one := part(wool, place[0])
		one.rotation = Vector3(0.12, deg_to_rad(place[1]), 0.1)
		_mittens.append(one)
	# What she is still at: a cuff on the needles.
	var work := pivot(Vector3(0.13, 0.17, 0.08))
	work.rotation = Vector3(0.3, 0.5, 0.2)
	rounded(Vector3(0.085, 0.018, 0.05), 0.008, Vector3(0, 0, 0), "#5b5f66 r1", work)
	for side: float in [-1.0, 1.0]:
		var needle := cylinder(0.0022, 0.21, Vector3(0.02 * side, 0.004, -0.02), "#cabd9a r0.5", work)
		needle.rotation = Vector3(PI / 2.0, 0.0, 0.0) if side > 0.0 else Vector3(PI / 2.0, 0.55, 0.0)
	ball(0.042, Vector3(0.10, 0.14, 0.14), "#77777a r1")
	tube([Vector3(0.10, 0.18, 0.13), Vector3(0.12, 0.2, 0.10), Vector3(0.13, 0.18, 0.08)], 0.002, "#77777a r1")
	handle("Take a mitten", Vector3(0.36, 0.26, 0.3), Vector3(0, 0.14, 0), _take)
	for piece: Node in find_children("*", "MeshInstance3D", true, false):
		(piece as MeshInstance3D).visibility_range_end = 10.0
	_show()


func _take(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item != null and hands.item.id == &"moby_chapel_mitten":
		hands.discard()
		taken = maxi(taken - 1, 0)
		sound("moby_chapel_wool", Vector3(0, 0.2, 0), -6.0)
		_show()
		return
	if taken >= _mittens.size():
		Captions.say(self, "The basket is empty. She will be sorry, and very pleased.")
		return
	taken += 1
	sound("moby_chapel_wool", Vector3(0, 0.2, 0), -6.0, 1.1)
	var held := Held.new(&"moby_chapel_mitten", "Gray mitten", Vector3(0.14, 0.05, 0.28))
	held.verb = "Put it on"
	held.pose = Transform3D(Basis.from_euler(Vector3(0.5, 0.25, -0.1)), Vector3(-0.2, -0.24, -0.42))
	held.mass = 0.1
	var wool := MeshInstance3D.new()
	wool.mesh = mitten()
	wool.rotation.y = PI
	held.add_child(wool)
	held.on_use = func(who: Player) -> void:
		var on: bool = not held.data.get("on", false)
		held.data["on"] = on
		held.verb = "Take it off" if on else "Put it on"
		held.pose = Transform3D(Basis.from_euler(Vector3(0.95, 0.5, 0.2)), Vector3(-0.17, -0.17, -0.36)) if on \
				else Transform3D(Basis.from_euler(Vector3(0.5, 0.25, -0.1)), Vector3(-0.2, -0.24, -0.42))
		Sounds.play(who.camera, "moby_chapel_wool", Vector3.ZERO, -8.0)
		var settle := held.create_tween()
		settle.tween_property(held, ^"basis", held.pose.basis, 0.35)
		if on:
			Captions.say(who, "Warm at once. The thumb is on the right side. They are all left hands.")
		Hands.of(who).describe()
	hands.take(held)
	_show()


func _show() -> void:
	for i: int in _mittens.size():
		_mittens[i].visible = i < _mittens.size() - taken


func capture() -> Variant:
	return taken


## What was taken is gone with the coat pocket it was in: she knits it again.
func restore(state: Variant) -> void:
	taken = maxi(int(state) - 1, 0)
	_show()
