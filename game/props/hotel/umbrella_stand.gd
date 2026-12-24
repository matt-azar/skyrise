class_name HotelUmbrellaStand
extends Prop
## Three umbrellas to borrow. One is wet, though it has not rained.

const COLORS: Array[String] = ["#16181c r0.7", "#5a1420 r0.7", "#1f4a34 r0.7"]

var _spots: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _taken: Array[bool] = [false, false, false]


func _ready() -> void:
	for i: int in 3:
		var root := pivot(Vector3(cos(i * 2.1) * 0.06, 0.06, sin(i * 2.1) * 0.06))
		root.rotation = Vector3(sin(i * 2.1) * 0.13, i * 1.3, -cos(i * 2.1) * 0.13)
		_shut(root, COLORS[i])
		HotelPaper.merge(root)
		_spots.append(root)
		_handles.append(handle("Take an umbrella", Vector3(0.1, 0.4, 0.1), root.transform * Vector3(0, 0.75, 0), _use.bind(i)))
	HotelPaper.every(self, 0.4, _look_after)


func _use(player: Player, i: int) -> void:
	if _taken[i]:
		Hands.of(player).discard()
		_taken[i] = false
	else:
		_take(player, i)
	_look_after()


func _look_after() -> void:
	if not HotelPaper.is_near(self, 5.0):
		return
	for i: int in 3:
		_spots[i].visible = not _taken[i]
		_handles[i].prompt = "Put the umbrella back" if _taken[i] else "Take an umbrella"
		HotelPaper.allow(_handles[i], not _taken[i] or Hands.has(self, "umbrella:%d" % i))


## Folded, point down.
func _shut(root: Node3D, color: String) -> void:
	cylinder(0.006, 0.86, Vector3(0, 0.43, 0), "#2c1a10 r0.4", root)
	lathe([Vector2(0.006, 0.06), Vector2(0.03, 0.2), Vector2(0.034, 0.52), Vector2(0.02, 0.62), Vector2(0.006, 0.64)], Vector3.ZERO, color, root)
	_crook(root, 0.86, 1.0)


func _crook(root: Node3D, height: float, way: float) -> void:
	var bend: Array[Vector3] = []
	for step: int in 9:
		var turn := PI * step / 8.0
		bend.append(Vector3(0.03 - cos(turn) * 0.03, height + way * sin(turn) * 0.035, 0))
	bend.append(Vector3(0.06, height - way * 0.03, 0))
	tube(bend, 0.009, "hotel_walnut", root)


func _take(player: Player, i: int) -> void:
	var umbrella := Held.new(StringName("umbrella:%d" % i), "Umbrella", Vector3(0.1, 0.08, 0.8))
	var shut := pivot(Vector3(0, 0.03, 0.3), umbrella)
	shut.rotation.x = -PI / 2.0
	_shut(shut, COLORS[i])
	var spread := pivot(Vector3(0, 0, 0), umbrella)
	cylinder(0.006, 0.8, Vector3(0, 0.4, 0), "#2c1a10 r0.4", spread)
	_crook(spread, 0.0, -1.0)
	var canopy := part(Shapes.lathe(PackedVector2Array([Vector2(0.5, 0.56), Vector2(0.4, 0.68), Vector2(0.22, 0.77), Vector2(0.0, 0.8)]), _two_sided(COLORS[i]), 8), Vector3.ZERO, spread)
	canopy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spread.hide()
	umbrella.pose = Transform3D(Basis.from_euler(Vector3(0.5, 0.2, 0)), Vector3(0.22, -0.28, -0.5))
	var closed_pose := umbrella.pose
	umbrella.verb = "Open"
	umbrella.on_use = func(by: Player) -> void:
		var up := not spread.visible
		spread.visible = up
		shut.visible = not up
		umbrella.verb = "Close" if up else "Open"
		umbrella.pose = Transform3D(Basis.from_euler(Vector3(-0.12, 0, -0.1)), Vector3(0.2, -0.27, -0.45)) if up else closed_pose
		umbrella.transform = umbrella.pose
		Sounds.play(by.camera, "hotel_umbrella", Vector3(0, 0, -0.4), -8.0, 1.0 if up else 1.2)
		if up:
			Captions.say(by, ["Bad luck, they say. For whom?", "It is raining a little under this one.", "Somebody else's initials are on the handle. They are yours."][i])
		Hands.of(by).describe()
	_taken[i] = true
	Hands.of(player).take(umbrella)


static func _two_sided(paint: String) -> StandardMaterial3D:
	var cloth := Blocks.paint(paint).duplicate() as StandardMaterial3D
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	return cloth
