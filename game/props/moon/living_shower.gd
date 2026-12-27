extends Prop
## The shower. Water comes down as slowly as everything else, so it is mostly a matter of waiting.
## The cabin is in the data, open toward +Z.

const HEAD := Vector3(0, 2.02, -0.12)

var _drops: MoonLivingDrops
var _curtain: Node3D
var _curtain_use: Interactable
var _hiss: AudioStreamPlayer3D
var _lever: Node3D
var _use: Interactable
var _open := true


func _ready() -> void:
	part(MoonLivingKit.piece("parts_bunks", "shower_pipe"), Vector3.ZERO)
	words("RUNS FOR 2 MINUTES", 0.0125, Vector3(0, 1.285, -0.4415), Color("a8321e"), "sign")
	_lever = pivot(Vector3(0, 1.225, -0.444))
	part(MoonLivingKit.piece("parts_bunks", "shower_lever"), Vector3.ZERO, _lever)
	_drops = MoonLivingDrops.new(Color(0.82, 0.88, 0.88, 0.7), HEAD, -1.86)
	_drops.rate = 34.0
	_drops.blob = 0.013
	_drops.spread = 0.055
	_drops.push = Vector3(0, -0.5, 0)
	_drops.landed = func() -> void: sound("moon_living_blob", Vector3(0, 0.15, 0), -20.0, randf_range(0.6, 1.2))
	add_child(_drops)
	_hiss = loop("loop_moon_living_shower", HEAD, -15.0, 9.0)
	_use = handle("Turn on the shower", Vector3(0.2, 0.24, 0.12), Vector3(0, 1.22, -0.4), func(_player: Player) -> void: _run(not _drops.pouring))
	_curtain = pivot(Vector3(-0.49, 2.0, 0.47))
	var hang := MeshInstance3D.new()
	hang.mesh = MoonLivingKit.curtain(0.98, 1.84, 9.0, 0.022, MoonLivingKit.thin("#e6e2d2", 0.5))
	hang.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_curtain.add_child(hang)
	_curtain.scale.x = 0.2
	_curtain_use = handle("Draw the curtain", Vector3(0.22, 1.7, 0.08), Vector3(-0.4, 1.1, 0.49), func(_player: Player) -> void:
		_open = not _open
		sound("curtain", Vector3(0, 1.8, 0.47), -8.0)
		create_tween().tween_property(_curtain, "scale:x", 0.2 if _open else 1.0, 0.8).set_trans(Tween.TRANS_SINE)
		_curtain_use.prompt = "Draw the curtain" if _open else "Open the curtain")


func _run(on: bool) -> void:
	_drops.pour(on)
	_use.prompt = "Turn off the shower" if on else "Turn on the shower"
	MoonLivingKit.swing(_lever, "z", 1.2 if on else 0.0, 0.25)
	sound("click", _lever.position, -10.0)
	if not on:
		_hiss.stop()
		return
	_hiss.play()
	await get_tree().create_timer(14.0).timeout
	if _drops.pouring:
		_run(false)
