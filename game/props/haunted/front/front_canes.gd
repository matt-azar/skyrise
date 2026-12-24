class_name HauntedFrontCanes
extends HauntedProp
## A stand of canes to borrow. F taps one on the floor. In a restless house
## something under the floor taps back.

const KINDS: Array[Array] = [["Moth-headed cane", "haunted_brass"], ["Ivory-headed cane", "haunted_bone"], ["Iron cane", "haunted_iron"]]

var _spots: Array[Node3D] = []
var _uses: Array[Interactable] = []


func _ready() -> void:
	for i: int in KINDS.size():
		var spot := pivot(Vector3(cos(i * 2.1) * 0.05, 0.05, sin(i * 2.1) * 0.05))
		spot.rotation = Vector3(sin(i * 2.1) * 0.12, i, -cos(i * 2.1) * 0.12)
		_build(spot, i)
		_spots.append(spot)
		_uses.append(handle("Take the " + String(KINDS[i][0]).to_lower(), Vector3(0.12, 0.34, 0.12), spot.transform * Vector3(0, 0.8, 0), _use.bind(i)))


func _use(by: Player, i: int) -> void:
	if not _spots[i].visible:
		if Hands.has(self, "haunted_cane:%d" % i):
			Hands.of(by).discard()
		_show(i, true)
		return
	var cane := Held.new(StringName("haunted_cane:%d" % i), KINDS[i][0], Vector3(0.08, 0.08, 0.9))
	var root := pivot(Vector3(0, 0.03, 0.42), cane)
	root.rotation.x = -PI / 2.0
	_build(root, i)
	cane.pose = Transform3D(Basis.from_euler(Vector3(PI / 2.0 - 0.3, 0.2, 0)), Vector3(0.34, -0.55, -0.6))
	cane.verb = "Tap"
	cane.on_use = func(player: Player) -> void:
		tap(player, cane)
	_show(i, false)
	Hands.of(by).take(cane)


## Raps the floor in front of the player.
static func tap(player: Player, cane: Held) -> void:
	var from := cane.pose.origin
	var tween := cane.create_tween()
	tween.tween_property(cane, ^"position:y", from.y - 0.12, 0.09)
	tween.tween_property(cane, ^"position:y", from.y, 0.16)
	Sounds.play(cane, "penthouse_cue", Vector3(0, -0.5, 0), -4.0, 0.6)
	var house := HauntedHouse.of(player)
	if house == null or not house.is_restless() or randf() > 0.45:
		return
	var place := player.global_position
	await player.get_tree().create_timer(1.8).timeout
	if is_instance_valid(house) and house.is_inside_tree():
		Sounds.play(house.get_parent() as Node3D, "haunted_front_answer", (house.get_parent() as Node3D).to_local(place + Vector3.DOWN), -5.0, 1.15)


func _show(i: int, here: bool) -> void:
	_spots[i].visible = here
	_uses[i].prompt = "Take the " + String(KINDS[i][0]).to_lower() if here else "Put the cane back"


func _build(root: Node3D, i: int) -> void:
	lathe([Vector2(0.008, 0), Vector2(0.009, 0.03), Vector2(0.012, 0.8), Vector2(0.0, 0.8)], Vector3.ZERO, "#1a100b r0.35", root)
	var top := String(KINDS[i][1])
	if i == 0:
		for side: float in [-1.0, 1.0]:
			part(HauntedShapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(side * 0.05, 0.03), Vector2(side * 0.055, 0.005), Vector2(side * 0.03, -0.03), Vector2(0, -0.02)]), 0.006, Blocks.material(top)), Vector3(0, 0.85, 0), root)
		part(HauntedShapes.sphere(Vector3(0.022, 0.09, 0.022), Blocks.material(top)), Vector3(0, 0.84, 0), root)
	else:
		lathe([Vector2(0.012, 0), Vector2(0.015, 0.01), Vector2(0.012, 0.025), Vector2(0.027, 0.05), Vector2(0.024, 0.075), Vector2(0, 0.088)], Vector3(0, 0.79, 0), top, root)
