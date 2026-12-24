class_name MobyCabinTelltale
extends Prop
## The tell-tale, a compass hung face down over the captain's chair. It points
## north, except when it points at something under the ship. It only changes its
## mind while nobody looks. The origin is on the ground below it.

const HANGS := 2.5
const FACE := 0.105

var dips := false

var _bowl: Node3D
var _card: Node3D
var _waited := 0.0


func _ready() -> void:
	remember()
	const BRASS := "#9a7a3e r0.4 m0.85"
	part(HotelParts.shared("moby_telltale_hanger", func() -> Array:
		var ring: Array[Vector3] = []
		for i: int in 33:
			ring.append(Vector3(cos(TAU * i / 32.0) * 0.14, -0.2, sin(TAU * i / 32.0) * 0.14))
		return [HotelParts.tube(ring, 0.006, BRASS), HotelParts.cylinder(0.06, 0.02, 0, -0.02, 0, BRASS),
			HotelParts.tube([Vector3(0.14, -0.2, 0), Vector3(0.13, -0.09, 0), Vector3(0.05, -0.025, 0), Vector3(0, -0.02, 0)], 0.006, BRASS),
			HotelParts.tube([Vector3(-0.14, -0.2, 0), Vector3(-0.13, -0.09, 0), Vector3(-0.05, -0.025, 0), Vector3(0, -0.02, 0)], 0.006, BRASS)]), Vector3(0, HANGS, 0))
	_bowl = pivot(Vector3(0, HANGS - 0.2, 0))
	part(HotelParts.shared("moby_telltale_bowl", func() -> Array: return [
		HotelParts.lathe([Vector2(0.112, -0.028), Vector2(0.122, -0.03), Vector2(0.124, -0.012), Vector2(0.115, 0.0), Vector2(0.1, 0.04), Vector2(0.05, 0.062), Vector2(0, 0.066)], 0, 0, 0, BRASS),
		HotelParts.lathe([Vector2(0.0, -0.004), Vector2(0.112, -0.004), Vector2(0.112, -0.028)], 0, 0, 0, "#17130f r0.8"),
		HotelParts.tube([Vector3(0, -0.005, -0.14), Vector3(0, -0.005, -0.118)], 0.005, BRASS), HotelParts.tube([Vector3(0, -0.005, 0.14), Vector3(0, -0.005, 0.118)], 0.005, BRASS)]), Vector3.ZERO, _bowl)
	_card = pivot(Vector3(0, -0.02, 0), _bowl)
	_card.rotation.x = PI / 2.0 # Its face looks down.
	var face := MeshInstance3D.new()
	face.mesh = HotelParts.shared("moby_telltale_card", _face)
	_card.add_child(face)
	for point: Array in [["N", 0.0], ["E", 90.0], ["S", 180.0], ["W", 270.0]]:
		var turn := deg_to_rad(point[1])
		var letter := words(point[0], 0.026, Vector3(sin(turn) * 0.06, cos(turn) * 0.06, 0.003), Color("1f1712"), "serif_bold", _card)
		letter.rotation.z = -turn
		letter.visibility_range_end = 5.0
	handle("Look at the tell-tale", Vector3(0.3, 0.16, 0.3), Vector3(0, HANGS - 0.22, 0), func(_player: Player) -> void:
		sound("moby_cabin_brass", Vector3(0, HANGS, 0), -20.0, 1.4)
		Captions.say(self, "The needle points down. Under the cabin, under the hold, under the keel." if dips
				else "The needle points north. The ship heads east. She has been heading east all day, at her moorings."))
	MobyCabinKit.behind_back(self, 10.0, Vector3(0, HANGS - 0.2, 0), _drift)
	FloorManager.when_complete(_follow)
	_show()


static func _face() -> Array:
	var parts: Array = [HotelParts.turned(HotelParts.cylinder(FACE * 2.0, 0.002, 0, 0, 0, "#d9cda8 r0.8 g0.08"), Vector3(90, 0, 0))]
	for i: int in 32: # Rays
		var turn := TAU * i / 32.0
		var long := 0.044 if i % 8 == 0 else 0.03 if i % 4 == 0 else 0.018
		var ray := [Shapes.prism(PackedVector2Array([Vector2(-0.006 if i % 4 == 0 else -0.0025, 0), Vector2(0.006 if i % 4 == 0 else 0.0025, 0), Vector2(0, long)]), 0.001, Blocks.material("#1f1712 r0.8" if i % 2 == 0 else "#6e2a22 r0.8")),
				Transform3D(Basis(Vector3.FORWARD, turn), Vector3(sin(turn), cos(turn), 0) * (0.004 if i % 4 == 0 else 0.076) + Vector3(0, 0, 0.002))]
		parts.append(ray)
	return parts


func _follow() -> void:
	var ship := Pequod.of(self)
	if ship != null:
		ship.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"whale_moved" and MobyCabinKit.is_unseen(self, Vector3(0, HANGS - 0.2, 0)):
				dips = true
				_waited = 0.0
				_show())


func capture() -> Variant:
	return dips


func restore(state: Variant) -> void:
	dips = bool(state)
	_show()


func _drift() -> void:
	_waited += 10.0
	if _waited >= (60.0 if dips else 150.0):
		_waited = 0.0
		dips = not dips
		_show()


func _show() -> void:
	_bowl.rotation = Vector3(0.62, 0, 0) if dips else Vector3.ZERO
	# North is -Z on this floor, whichever way the beam runs.
	_card.rotation = Vector3(PI / 2.0, -global_rotation.y if is_inside_tree() else 0.0, 0)
