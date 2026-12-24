extends Prop
## The gutter over the street door, which drips on somebody's stall. The one honest paper
## on Brutus' desk asks him to mend it. The player can. +Z is the street.

const SPOUT := Vector3(0.0, 2.2, 0.36)
const STALL := 0.86

var is_mended := false
var is_thanked := false

var _spout: Node3D
var _drop: MeshInstance3D
var _puddle: MeshInstance3D
var _use: Interactable
var _thanks: Node3D
var _fall := 0.0


func _ready() -> void:
	_spout = pivot(Vector3(0, 2.36, 0.02))
	var made := part(Shapes.tube(PackedVector3Array([Vector3(0, 0.12, 0.05), Vector3(0, 0.0, 0.1), Vector3(0, -0.09, 0.22), Vector3(0, -0.12, 0.34)]), 0.04, Blocks.material("#6f6a5c r0.6 m0.5")), Vector3.ZERO, _spout)
	made.name = "Spout"
	_drop = ball(0.012, SPOUT, "#a9c0d6 r0.05 a0.8")
	_puddle = cylinder(0.15, 0.003, Vector3(0, STALL + 0.012, 0.36), "#2b3440 r0.05 a0.55")
	_use = handle("Set the gutter straight", Vector3(0.3, 0.4, 0.5), Vector3(0, 2.28, 0.2), _mend)
	_thanks = pivot(Vector3(0.02, STALL + 0.02, 0.36))
	var note := Document.new()
	note.name = "Thanks"
	note.text = "rome_brutus/thanks"
	_thanks.add_child(note)
	remember()
	_show()


func capture() -> Dictionary:
	return {"mended": is_mended, "thanked": is_thanked}


func restore(state: Dictionary) -> void:
	is_mended = bool(state.get("mended", false))
	is_thanked = bool(state.get("thanked", false))
	_show()
	if is_mended and not is_thanked:
		_thank()


func _show() -> void:
	_spout.rotation.y = 1.25 if is_mended else 0.0
	_drop.visible = not is_mended
	_puddle.visible = not is_mended
	_use.prompt = "The gutter is straight" if is_mended else "Set the gutter straight"
	RomeBrutusModels.allow(_use, not is_mended)
	_thanks.visible = is_thanked
	var note := _thanks.get_node(^"Thanks") as Document
	RomeBrutusModels.allow(note, is_thanked)


func _mend(_player: Player) -> void:
	is_mended = true
	sound("creak", SPOUT, -8.0, 0.9)
	RomeBrutusModels.allow(_use, false)
	var turn := create_tween()
	turn.tween_property(_spout, ^"rotation:y", 1.25, 0.8).set_trans(Tween.TRANS_SINE)
	turn.tween_callback(_show)
	Captions.say(self, "“Speak, strike, redress!” That was the redress. It took a moment.")
	_thank()


func _thank() -> void:
	await get_tree().create_timer(6.0, false).timeout
	var rome := Rome.of(self)
	if rome != null:
		rome.when_unseen(self, Vector3(0, STALL, 0.36), func() -> void:
			is_thanked = true
			_show())


func _process(delta: float) -> void:
	if is_mended or not RomeBrutusModels.player_near(self, 9.0):
		return
	_fall += delta
	var down := maxf(0.0, _fall - 1.1)
	var y := SPOUT.y - 4.9 * down * down
	_drop.position.y = maxf(y, STALL)
	_drop.scale = Vector3.ONE * minf(1.0, _fall)
	if y <= STALL:
		_fall = randf_range(-0.4, 0.1)
		_drop.position.y = SPOUT.y
		sound("rome_brutus_drip", Vector3(0, STALL, 0.36), -10.0, randf_range(0.9, 1.2))
