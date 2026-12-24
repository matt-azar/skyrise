extends HauntedProp
## A metronome that will not stay stopped. Odile's rent is under it, and with it
## a strip of the last page.

const BEAT := 0.88

@export var strip := 3

var going := true

var _body: Node3D
var _arm: Node3D
var _paper: HauntedWaltzStrip
var _handle: Interactable
var _lifted := false
var _clock := 0.0


func _ready() -> void:
	remember()
	_body = pivot(Vector3.ZERO)
	var wood := "haunted_wood"
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.085, 0), Vector2(0.088, 0.012), Vector2(0.076, 0.02), Vector2(0.03, 0.225), Vector2(0.02, 0.24), Vector2(0, 0.245)]), Blocks.material(wood), 4), Vector3.ZERO, _body).rotation.y = PI / 4.0
	var face := box(Vector3(0.05, 0.17, 0.003), Vector3(0, 0.115, 0.0405), "#c9b88e r0.7", _body)
	face.rotation.x = -0.158
	for i: int in 8:
		var mark := box(Vector3(0.024 - 0.008 * (i % 2), 0.0012, 0.004), Vector3(0, 0.055 + i * 0.017, 0.0505 - i * 0.0027), "#201a16", _body)
		mark.rotation.x = -0.158
	_arm = pivot(Vector3(0, 0.035, 0.057), _body)
	_arm.rotation.x = -0.158
	box(Vector3(0.0035, 0.185, 0.0015), Vector3(0, 0.095, 0.002), "haunted_brass", _arm)
	rounded(Vector3(0.02, 0.016, 0.007), 0.002, Vector3(0, 0.135, 0.004), "haunted_brass", _arm)
	_paper = HauntedWaltzStrip.add_to(self, strip, Vector3(0.02, 0.004, 0.0), Vector3(-PI / 2.0, 0.2, 0))
	_paper.scale = Vector3.ONE * 0.8
	_paper.set_open(false)
	_handle = handle("", Vector3(0.14, 0.17, 0.14), Vector3(0, 0.17, 0), func(_by: Player) -> void: set_going(not going, true))
	handle("Look under the metronome", Vector3(0.18, 0.07, 0.18), Vector3(0, 0.035, 0), func(_by: Player) -> void: lift())
	HauntedHouse.behind_back(self, 14.0, Vector3(0, 0.12, 0), func() -> void: set_going(true))
	set_going(going)
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return going


func restore(state: Variant) -> void:
	set_going(bool(state))


func set_going(now: bool, by_hand := false) -> void:
	going = now
	_handle.prompt = "Stop the metronome" if now else "Start the metronome"
	if by_hand:
		sound("click", Vector3(0, 0.1, 0), -16.0)
		if not now:
			create_tween().tween_property(_arm, ^"rotation:z", 0.0, 0.3)


func lift() -> void:
	_lifted = not _lifted
	sound("page" if _lifted else "haunted_parlor_tick", Vector3.ZERO, -12.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_body, ^"position", Vector3(-0.17, 0, 0) if _lifted else Vector3.ZERO, 0.45)
	_paper.set_open(_lifted)
	var piano := HauntedWaltzPiano.nearest(self)
	if _lifted and piano != null and piano.found.has(strip):
		Captions.say(self, "Four dollars, for October. Nobody ever collected it.")


func _process(delta: float) -> void:
	if not going:
		return
	var house := HauntedHouse.of(self)
	if house != null and house.distance(global_position) > 11.0:
		return
	var before := _clock
	_clock += delta
	_arm.rotation.z = sin(_clock * PI / BEAT) * 0.42
	if floori(_clock / BEAT) != floori(before / BEAT):
		sound("haunted_parlor_tick", _body.position + Vector3(0, 0.1, 0), -17.0, 1.0 if floori(_clock / BEAT) % 2 else 0.94)
