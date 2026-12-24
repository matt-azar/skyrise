class_name AirportMeeting
extends Prop
## The meeting point. Wait in the circle for a while and somebody comes: steps cross
## the hall and stop just behind. That is all that happens, once each visit.

const RADIUS := 0.85
const PATIENCE := 9.0
const STEPS := 13

var met := false

var _waited := 0.0


func _process(delta: float) -> void:
	var player := AirportKit.player(self)
	if met or player == null:
		return
	var at := to_local(player.global_position)
	if Vector2(at.x, at.z).length() > RADIUS or absf(at.y) > 1.0:
		_waited = 0.0
		return
	_waited += delta
	if _waited > PATIENCE:
		met = true
		_come(player)


func _come(player: Player) -> void:
	var back := player.camera.global_basis.z
	back.y = 0.0
	var way := to_local(global_position + back.normalized())
	for i: int in STEPS:
		if not is_inside_tree():
			return
		var away := lerpf(9.5, 1.3, float(i) / (STEPS - 1))
		sound("step_hard_%d" % ((i * 5) % 8), way * away, lerpf(-12.0, -6.0, float(i) / STEPS), 0.93)
		await get_tree().create_timer(0.56 + (0.25 if i == STEPS - 2 else 0.0), false).timeout
	await get_tree().create_timer(1.6, false).timeout
	if is_inside_tree():
		Captions.say(self, "Somebody is on time.")
