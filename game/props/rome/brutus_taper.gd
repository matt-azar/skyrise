extends RomeFlame
## The taper in the study. It is always freshly lit. Put it out and look away, and
## it burns again, as tall as before. Nobody is ever seen doing it.

const TALL := 0.2

## How often it has been lit again.
var times := 0

var _wax: MeshInstance3D


func _init() -> void:
	at = Vector3(0, 0.1 + TALL, 0)
	height = 0.075
	energy = 0.7
	reach = 3.6
	hold = Vector3(0.12, 0.3, 0.12)


func _ready() -> void:
	super()
	_wax = cylinder(0.011, TALL, Vector3(0, 0.09 + TALL / 2.0, 0), "#e6dcbc r0.45 g0.12")
	cylinder(0.0014, 0.014, at, "#1c1814 r1")


func burn(now: bool) -> void:
	var was := lit
	super(now)
	if was and not now and is_inside_tree():
		_relight()


func _relight() -> void:
	Captions.say(self, "“The taper burneth in your closet, sir.”" if times == 0 else "It won't stay out.", 3.0)
	await get_tree().create_timer(1.5, false).timeout
	var rome := Rome.of(self)
	if rome == null:
		return
	rome.when_unseen(self, at, func() -> void:
		if not lit:
			times += 1
			burn(true)
			sound("rome_light", at, -18.0))


func capture() -> Dictionary:
	return {"times": times}


func restore(state: Dictionary) -> void:
	times = int(state.get("times", 0))
