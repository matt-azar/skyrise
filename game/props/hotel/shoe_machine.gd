extends Prop
## An electric shoe polisher. Two brushes, brown and black, for the player's own
## shoes or a pair they carry.

const SECONDS := 6.0

var running := false

var _brushes: Array[Node3D] = []
var _motor: AudioStreamPlayer3D
var _left := 0.0


func _ready() -> void:
	set_process(false)
	for i: int in 2:
		var side := -0.15 if i == 0 else 0.15
		var brush := pivot(Vector3(side, 0.24, 0.08))
		var roll := cylinder(0.085, 0.24, Vector3.ZERO, "#4a2a18 r1" if i == 0 else "#17130f r1", brush)
		roll.rotation.z = PI / 2.0
		for tuft: int in 10:
			var strip := box(Vector3(0.235, 0.012, 0.19), Vector3.ZERO, "#6a4028 r1" if i == 0 else "#262019 r1", brush)
			strip.rotation.x = PI * tuft / 10.0
		_brushes.append(brush)
		words("BROWN" if i == 0 else "BLACK", 0.026, Vector3(side, 0.45, 0.2525), Color(0.93, 0.76, 0.44), "deco")
	words("A guest is known by his shoes", 0.03, Vector3(0, 0.9, -0.032), Color(0.93, 0.76, 0.44), "script")
	cylinder(0.022, 0.02, Vector3(0, 0.535, 0.2), "#7a1f1a r0.3")
	_motor = loop("loop_hotel_brushes", Vector3(0, 0.3, 0.1), -9.0)
	handle("Shine your shoes", Vector3(0.6, 0.34, 0.5), Vector3(0, 0.64, 0.1), _on_used)


func _on_used(_player: Player) -> void:
	if running:
		return
	running = true
	_left = SECONDS
	sound("switch", Vector3(0, 0.55, 0.2), -10.0)
	_motor.play()
	set_process(true)


func _process(delta: float) -> void:
	_left -= delta
	var speed := minf(_left / 0.8, minf((SECONDS - _left) / 0.5, 1.0))
	_brushes[0].rotation.x += 24.0 * speed * delta
	_brushes[1].rotation.x -= 24.0 * speed * delta
	_motor.pitch_scale = maxf(0.4 + 0.6 * speed, 0.1)
	if _left > 0.0:
		return
	running = false
	_motor.stop()
	set_process(false)
	var held := Hands.carried(self)
	if held != null and held.id == &"shoes":
		held.data["shined"] = true
		held.title = "Polished shoes"
		Captions.say(self, "They come up like new. The soles have never been walked on.")
		var player := get_tree().get_first_node_in_group(&"player") as Player
		Hands.of(player).describe()
	else:
		Captions.say(self, "Your shoes look very good.")
	fact("hotel_shoe_machine")
