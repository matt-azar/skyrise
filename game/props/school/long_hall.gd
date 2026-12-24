class_name SchoolLongHall
extends Prop
## The North Hall upstairs, which has no other end as long as you walk toward it.
##
## The hall repeats every 2.4 meters, so somebody who passes the line facing the
## far end can be set back one bay without seeing it. Darkness hangs ahead of
## them to hide the real end. Walk backward and nothing is moved, and after a
## while it gives up by itself.
##
## The origin is on the floor at the mouth of the hall, which runs toward -Z.

const BAY := 2.4
const GIVES_IN := 9

@export var long := 16.6
@export var wide := 2.7
@export var tall := 3.0
## How far in the line is.
@export var line := 7.2

var carried := 0
var given_in := false

var _veil: Node3D
var _was := 0.0
var _clear := 0.0


func _ready() -> void:
	_veil = pivot(Vector3.ZERO)
	for i: int in 9:
		var quad := QuadMesh.new()
		quad.size = Vector2(wide, tall)
		var dark := StandardMaterial3D.new()
		dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dark.albedo_color = Color(0.010, 0.013, 0.012, 1.0 if i == 0 else 0.3)
		if i > 0:
			dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			dark.render_priority = i
		quad.material = dark
		part(quad, Vector3(0, tall / 2.0, i * 0.55), _veil).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var door := pivot(Vector3(0, 0, 0.02), _veil) # A lit window in a door, always as far off.
	var pane := box(Vector3(0.18, 0.78, 0.004), Vector3(0.26, 1.42, 0), "#ffd9a0 r0.6 g1.6", door)
	pane.visibility_range_end = 0.0
	box(Vector3(0.9, 0.008, 0.004), Vector3(0, 0.012, 0), "#ffd9a0 r0.6 g0.8", door).visibility_range_end = 0.0
	_place_veil(0.0)


func _process(_delta: float) -> void:
	var player := SchoolKit.player(self)
	if player == null:
		return
	var at := to_local(player.global_position)
	var inside := absf(at.x) < wide / 2.0 + 0.2 and absf(at.y) < 1.2 and at.z < 0.0 and -at.z < long
	var deep := -at.z
	if not inside:
		if at.z > 0.0 and carried + int(given_in) > 0 and not SchoolKit.is_watched(self, to_global(Vector3(0, 1.4, -9.0))):
			carried = 0
			given_in = false
			_fade(0.0)
		_was = deep
		return
	var ahead := (global_basis.inverse() * -player.camera.global_basis.z).z < 0.35
	if not ahead and deep > line and deep > _was + 0.0001 and not given_in: # Backward.
		given_in = true
		_fade(1.0)
		fact("school_north_hall")
	if not given_in and ahead and deep > line and _was <= line and _was > 0.0:
		if carried >= GIVES_IN:
			given_in = true
			create_tween().tween_method(_fade, 0.0, 1.0, 3.0)
			Captions.say(self, "All right, then.")
		else:
			carried += 1
			player.carry(global_basis * Vector3(0, 0, BAY))
			deep -= BAY
	_was = deep
	_place_veil(deep)


## How far the dark has cleared, from 0 to 1.
func _fade(clear: float) -> void:
	_clear = clear
	for one: Node in _veil.find_children("*", "GeometryInstance3D", true, false):
		(one as GeometryInstance3D).transparency = clear


## Keeps the dark far enough ahead of whoever is `deep` in.
func _place_veil(deep: float) -> void:
	_veil.visible = _clear < 1.0 and deep < line + 4.0
	_veil.position.z = -minf(deep + 9.0, long - 0.15)
