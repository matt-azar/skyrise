class_name MobyTownPress
extends Prop
## The screw press that copies the owners' letters: a damp sheet, a turn of the bar, and Bildad has
## saved the price of a clerk.

const LETTERS: Array[String] = ["To the widows and orphans, part owners: There is no dividend this year. Thy friend, Bildad.",
	"To Hussey, for chowder, clam: one bowl. We paid for one bowl and will not be moved.",
	"To the insurers: She is a rare old craft. We say nothing of the captain, thou didst not ask."]

var copies := 0

var _bar: Node3D
var _platen: Node3D
var _busy := false


func _ready() -> void:
	var iron := "#26282a r0.6 m0.6"
	_bar = pivot(Vector3(0, 1.22, 0))
	var bar := BowlingAssembly.new()
	bar.cylinder(0.016, 0.2, Vector3(0, -0.06, 0), "#7d7f80 r0.35 m0.85")
	bar.cylinder(0.012, 0.4, Vector3(0, 0.04, 0), iron, Vector3(0, 0, 90))
	for side: float in [-1.0, 1.0]:
		bar.ball(Vector3.ONE * 0.055, Vector3(side * 0.21, 0.04, 0), "#9a7a3e r0.4 m0.85")
	part(bar.build(), Vector3.ZERO, _bar)
	_platen = pivot(Vector3(0, 0.95, 0))
	var plate := BowlingAssembly.new()
	plate.rounded(Vector3(0.3, 0.025, 0.25), 0.006, Vector3.ZERO, iron)
	plate.cylinder(0.03, 0.05, Vector3(0, 0.03, 0), iron)
	part(plate.build(), Vector3.ZERO, _platen)
	rounded(Vector3(0.27, 0.05, 0.22), 0.006, Vector3(0, 0.862, 0), "#5b2f20 r0.8")
	handle("Copy the letter", Vector3(0.5, 0.45, 0.34), Vector3(0, 1.05, 0), _use)
	Blocks.light_from_probes(self)


func _use(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	sound("moby_town_screw", Vector3(0, 1.1, 0), -5.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_bar, "rotation:y", _bar.rotation.y - TAU, 1.0)
	tween.parallel().tween_property(_platen, "position:y", 0.9, 1.0)
	tween.parallel().tween_property(_bar, "position:y", 1.17, 1.0)
	tween.tween_interval(0.35)
	tween.tween_property(_bar, "rotation:y", 0.0, 0.7)
	tween.parallel().tween_property(_platen, "position:y", 0.95, 0.7)
	tween.parallel().tween_property(_bar, "position:y", 1.22, 0.7)
	await tween.finished
	_bar.rotation.y = 0.0
	sound("page", Vector3(0, 0.9, 0), -8.0)
	Captions.say(self, LETTERS[copies % LETTERS.size()])
	copies += 1
	_busy = false
