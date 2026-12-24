class_name HauntedSleepVanity
extends HauntedSleep
## Adelaide's dressing table. Its three mirrors really show the room. Look into
## them for a while and she is standing behind you. Turn round and she is not.

const PATIENCE := 5.0
const REST := 45.0
const MIDDLE := Vector3(0, 1.3, 0.17)

var _lady: HauntedGhost
var _looked := 0.0
var _again := 0.0


func _ready() -> void:
	remember()
	_glass(Vector2(0.52, 0.8), MIDDLE, 0.0, 2.6)
	for side: float in [-1.0, 1.0]:
		_glass(Vector2(0.3, 0.66), Vector3(side * 0.435, 1.26, 0.255), side * -deg_to_rad(32.0), 1.9)
	for side: float in [-1.0, 1.0]:
		var tray := drawer(Vector3(side * 0.33, 0.655, 0.475), Vector3(0.52, 0.11, 0.36), "the drawer",
				"Gloves, all black, all for the left hand." if side < 0.0 else "Hairpins. She counted them every night. Forty.", "haunted_wood")
		for i: int in 5 if side < 0.0 else 12:
			if side < 0.0:
				rounded(Vector3(0.085, 0.01, 0.2), 0.004, Vector3((i - 2) * 0.09, 0.006, 0.01 * sin(i * 3.0)), "#131013 r0.85", tray).rotation.y = sin(i * 2.0) * 0.12
			else:
				tube([Vector3(-0.03, 0, 0.003), Vector3(0.03, 0, 0.004), Vector3(0.034, 0, 0), Vector3(0.03, 0, -0.004), Vector3(-0.03, 0, -0.003)] as Array[Vector3], 0.001, "#1c1814 r0.4 m0.7", pivot(Vector3(sin(i * 2.4) * 0.16, 0.004, cos(i * 1.7) * 0.1), tray))
	_lady = HauntedGhost.add_to(self, "adelaide")
	tend(4.0)


## A mirror in a carved frame. HotelBallMirror draws the room only while the
## player is near.
func _glass(size: Vector2, at: Vector3, turn: float, reach: float) -> void:
	var holder := pivot(at)
	holder.rotation.y = turn
	var mirror := HotelBallMirror.new()
	mirror.wide = size.x
	mirror.high = size.y
	mirror.reach = reach
	mirror.dots = 520 if turn == 0.0 else 380
	mirror.position.z = 0.016
	holder.add_child(mirror)
	var frame := pivot(Vector3.ZERO, holder)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.05, size.y + 0.1, 0.034), 0.012, Vector3(side * (size.x / 2.0 + 0.02), 0, 0.01), "haunted_wood", frame)
		rounded(Vector3(size.x + 0.05, 0.05, 0.034), 0.012, Vector3(0, side * (size.y / 2.0 + 0.02), 0.01), "haunted_wood", frame)
		box(Vector3(0.006, size.y, 0.004), Vector3(side * (size.x / 2.0 - 0.001), 0, 0.028), "haunted_brass", frame)
	box(Vector3(size.x, size.y, 0.012), Vector3(0, 0, -0.004), "haunted_wood", frame)
	if turn == 0.0: # A crest of two wings and a lily's three petals.
		for side: float in [-1.0, 1.0]:
			part(HauntedShapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.27 * side, 0), Vector2(0.24 * side, 0.045), Vector2(0.13 * side, 0.09), Vector2(0.05 * side, 0.065)]), 0.026, Blocks.material("haunted_wood")), Vector3(0, size.y / 2.0 + 0.04, 0.01), frame)
		for i: int in 3:
			var petal := part(HauntedShapes.sphere(Vector3(0.034, 0.12, 0.03), Blocks.material("haunted_brass"), 10), Vector3((i - 1) * 0.028, size.y / 2.0 + 0.11 - 0.012 * absi(i - 1), 0.02), frame)
			petal.rotation.z = (1 - i) * 0.5
	fuse(frame)


func _process(delta: float) -> void:
	var home := house()
	var player := visitor()
	if home == null or player == null or home.is_rested("adelaide"):
		_lady.hide()
		return
	_again -= delta
	var eye := to_local(player.camera.global_position)
	var ahead := global_basis.inverse() * -player.camera.global_basis.z
	var is_looking := eye.z > 0.3 and eye.z < 2.4 and absf(eye.x) < 0.8 and ahead.dot((MIDDLE - eye).normalized()) > 0.72
	if not is_looking:
		_looked = 0.0
		if _lady.presence > 0.0: # Gone before you have finished turning.
			_lady.fade(0.0)
			_again = REST
		return
	_looked += delta
	if _lady.presence > 0.0 or (_looked > PATIENCE and _again <= 0.0):
		_lady.position = Vector3(eye.x - 0.34, -0.08, eye.z + 0.75)
		_lady.rotation.y = PI + 0.25
		if _lady.presence <= 0.0:
			player.camera.cull_mask &= ~HotelBallMirror.ONLY_MIRRORS
			for mesh: Node in _lady.find_children("*", "GeometryInstance3D", true, false):
				(mesh as GeometryInstance3D).layers = HotelBallMirror.ONLY_MIRRORS
			_lady.appear(7.0, 0.8)
			home.gutter(player.global_position, 4.0, 2.0)
