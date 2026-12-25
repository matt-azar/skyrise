extends Prop
## Very rarely there is something white outside the window beside the bed. It is there
## before anyone looks, and gone after they have looked away.

const FIRST_NIGHT := 1
const REST := 1800.0 ## Seconds after it goes.
const CHANCE := 0.0004 ## Each half second near the bed: about once in twenty minutes.

var is_here := false

var _white: MeshInstance3D
var _clock := 0.0
var _seen := false


func _ready() -> void:
	_white = MobyInnParts.add(self, "white", Vector3(-0.35, 1.9, 0), null, "#c9d4da", 0.55)
	_white.hide()


func _come(now: bool) -> void:
	is_here = now
	_seen = false
	_white.visible = now


func _process(delta: float) -> void:
	_clock -= delta
	if _clock > 0.0:
		return
	_clock = 0.5
	var ship := Pequod.of(self)
	if ship == null or int(ship.memory.get("inn_nights", 0)) < FIRST_NIGHT:
		return
	var is_near := MobyInnParts.player_near(self, 6.0)
	# A window can't hide what is right behind it, so being in view is enough.
	var camera := get_viewport().get_camera_3d()
	var is_seen := is_near and camera != null and camera.is_position_in_frustum(_white.global_position)
	if is_here:
		_seen = _seen or is_seen
		if _seen and not is_seen:
			_come(false)
			_clock = REST
	elif not is_seen and is_near and randf() < CHANCE:
		_come(true)
