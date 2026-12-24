extends Prop
## A calendar with a peg for the day. "Look in the calendar, and bring me word." It can be
## moved on, but by the time anyone looks again it is the fifteenth.

const IDES := 15
const FIRST := Vector2(66, 140) # The first hole in calendar.webp, and the way to the next.
const STEP := Vector2(95, 78)
const PIXELS := Vector2(512, 704)
const SIZE := Vector2(0.5, 0.6875)
const SAID: Dictionary[int, String] = {
	15: "“Sir, March is wasted fifteen days.”",
	16: "The day after. Nobody has written anything about it here.",
	17: "The Senate would meet, if anybody could agree on what happened.",
}

var day := 14
var ides := 0 ## How often the peg has gone back by itself.

var _peg: Node3D
var _is_waiting := false


func _ready() -> void:
	var face := QuadMesh.new()
	face.size = SIZE
	var stone := StandardMaterial3D.new()
	stone.albedo_texture = load("res://art/pictures/rome_brutus/calendar.webp") as Texture2D
	stone.roughness = 0.8
	stone.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	face.material = stone
	part(face, Vector3(0, 0, 0.032))
	_peg = pivot(Vector3.ZERO)
	cylinder(0.006, 0.03, Vector3(0, 0, 0.012), "#b8923f r0.35 m0.9", _peg).rotation.x = PI / 2.0
	ball(0.013, Vector3(0, 0, 0.028), "#a02c22 r0.4", _peg)
	handle("Move the peg on a day", Vector3(SIZE.x, SIZE.y, 0.1), Vector3(0, 0, 0.04), _move)
	remember()
	_show()


func capture() -> Dictionary:
	return {"day": day, "ides": ides}


func restore(state: Dictionary) -> void:
	day = int(state.get("day", day))
	ides = int(state.get("ides", 0))
	_show()
	if day > IDES:
		_go_back()


func hole(of: int) -> Vector3:
	var at := FIRST + Vector2((of - 1) % 5, floori((of - 1) / 5.0)) * STEP
	return Vector3(at.x / PIXELS.x - 0.5, 0.5 - at.y / PIXELS.y, 0) * Vector3(SIZE.x, SIZE.y, 0) + Vector3(0, 0, 0.032)


func _show() -> void:
	_peg.position = hole(day)


func _move(_player: Player) -> void:
	day = day % 31 + 1
	_show()
	sound("tile", hole(day), -12.0, 1.2)
	if SAID.has(day):
		Captions.say(self, SAID[day] if day != IDES or ides < 2 else "The Ides of March, again.")
	if day != IDES:
		_go_back()


func _go_back() -> void:
	if _is_waiting:
		return
	var rome := Rome.of(self)
	if rome == null:
		return
	_is_waiting = true
	await get_tree().create_timer(2.0, false).timeout
	rome.when_unseen(self, Vector3.ZERO, func() -> void:
		_is_waiting = false
		if day != IDES:
			day = IDES
			ides += 1
			_show())
