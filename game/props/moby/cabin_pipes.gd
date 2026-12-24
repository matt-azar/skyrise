class_name MobyCabinPipes
extends Prop
## Stubb's rack of short black pipes, ready loaded, over his bunk. The first is
## lit at the lamp and each of the rest from the one before, “to the end of the
## chapter”. Then they are found loaded again. The rack is the prop's boxes.

const COUNT := 9
const GAP := 0.105
const RACK := Vector3(0, 1.32, 0.085)
const SAYS: Array[String] = ["The first, from the lamp.", "The second, from the first. The first is done.", "The third. Already most things are funnier.", "The fourth. Death is a sort of call of the watch.",
	"The fifth. You can hardly see the sixth.", "The sixth, by feel.", "The seventh. Somebody next door coughs, through the bulkhead.", "The eighth. “Think not, is my eleventh commandment.”", "The ninth, and the end of the chapter. And “sleep when you can, is my twelfth.”"]

var lit := -1 ## Which burns now. COUNT when all are smoked.

var _pipes: Array[Node3D] = []
var _embers: Array[MeshInstance3D] = []
var _smoke: CPUParticles3D
var _handle: Interactable


func _ready() -> void:
	remember()
	for i: int in COUNT:
		var pipe := pivot(RACK + Vector3((i - (COUNT - 1) / 2.0) * GAP, 0, 0))
		part(HotelParts.shared("moby_stubb_pipe", _build), Vector3.ZERO, pipe)
		var ember := cylinder(0.0105, 0.004, Vector3(0, 0.024, 0.02), "#e0641e g2.2", pipe)
		pipe.scale = Vector3.ONE * 1.35
		_pipes.append(pipe)
		_embers.append(ember)
	_smoke = MobyCabinKit.smoke(self, RACK)
	_handle = handle("", Vector3(COUNT * GAP + 0.06, 0.24, 0.16), RACK, func(_player: Player) -> void: light_next())
	MobyCabinKit.behind_back(self, 8.0, RACK, func() -> void:
		if lit >= COUNT:
			_burn(-1))
	_burn(-1)
	MobyCabinKit.only_near(self)


static func _build() -> Array:
	const CLAY := "#1b1210 r0.45"
	return [HotelParts.lathe([Vector2(0, -0.012), Vector2(0.01, -0.01), Vector2(0.0155, 0.002), Vector2(0.016, 0.018), Vector2(0.015, 0.027), Vector2(0.0112, 0.027), Vector2(0.011, 0.02), Vector2(0, 0.02)], 0, 0, 0.02, CLAY),
		HotelParts.tube([Vector3(0, -0.004, 0.012), Vector3(0, -0.008, -0.005), Vector3(0, -0.05, -0.022), Vector3(0, -0.1, -0.028)], 0.004, CLAY), HotelParts.lathe([Vector2(0, 0.021), Vector2(0.011, 0.022), Vector2(0, 0.0235)], 0, 0, 0.02, "#5a3d22 r0.95")]


func light_next() -> void:
	if lit >= COUNT:
		Captions.say(self, "All smoked. He loads them again to be in readiness anew.")
		return
	sound("moby_cabin_match" if lit < 0 else "moby_cabin_puff", RACK, -8.0)
	if lit >= 0:
		sound("moby_cabin_puff", RACK, -10.0, 1.1)
	_burn(lit + 1)
	if lit < COUNT:
		Captions.say(self, SAYS[lit])


func _burn(now: int) -> void:
	lit = now
	for i: int in COUNT:
		_embers[i].visible = i == lit
		_pipes[i].position.y = RACK.y + (0.035 if i == lit else 0.0)
		_pipes[i].rotation.x = 0.25 if i == lit else -0.12 if i < lit else 0.0 # The smoked ones hang their heads.
	_smoke.emitting = lit >= 0 and lit < COUNT
	if _smoke.emitting:
		_smoke.position = _pipes[lit].position + Vector3(0, 0.04, 0.02)
	_handle.prompt = "Light a pipe at the lamp" if lit < 0 else "Light the next from the last" if lit < COUNT - 1 else "Knock out the last pipe" if lit == COUNT - 1 else "Look at the pipes"


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	_burn(clampi(int(state), -1, COUNT))
