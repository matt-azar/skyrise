class_name DinerShowSlides
extends Prop
## Walter's lantern for glass slides, which throws the snack bar's advertisements over
## whatever is on the screen. One slide in the box has no label.
##
## It faces +Z.

var _show: DinerShow
var _next := 0
var _lamp: Interactable
var _push: Interactable
var _carrier: Node3D
var _glow: StandardMaterial3D
var _fan: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	_glow = Blocks.paint("#fff0cc r0.2").duplicate() as StandardMaterial3D
	_glow.emission_enabled = true
	_glow.emission = Color("ffe2a8")
	_glow.emission_energy_multiplier = 0.0
	var front := cylinder(0.034, 0.012, Vector3(0, 1.22, 0.30), "metal")
	front.rotation.x = PI / 2.0
	(front.mesh as CylinderMesh).material = _glow
	_carrier = pivot(Vector3(0, 1.22, 0.04))
	rounded(Vector3(0.34, 0.11, 0.014), 0.004, Vector3.ZERO, "brass", _carrier)
	for x: float in [-0.09, 0.09]:
		box(Vector3(0.082, 0.082, 0.016), Vector3(x, 0, 0), "#7fc6d8 r0.1", _carrier)
	_lamp = handle("", Vector3(0.24, 0.26, 0.24), Vector3(0, 1.25, -0.16), _use_lamp)
	_lamp.name = "Lamp"
	_push = handle("Next slide", Vector3(0.2, 0.16, 0.14), Vector3(-0.17, 1.22, 0.05), _use_push)
	_push.name = "Push"
	_fan = loop("loop_slide_projector", Vector3(0, 1.2, 0), -20.0, 5.0)
	Blocks.light_from_probes(self)
	FloorManager.when_complete(_setup)


func _setup() -> void:
	_show = DinerShow.of(self)
	if _show != null:
		_show.changed.connect(_update)
		_update()


func _use_lamp(_player: Player) -> void:
	if _show == null:
		return
	sound("switch", Vector3(0, 1.2, 0), -10.0)
	_show.set_slide(-1 if _show.slide >= 0 else _next)


func _use_push(_player: Player) -> void:
	if _show == null:
		return
	_next = (_next + 1) % DinerShowCard.SLIDES.size()
	sound("diner_show_slide", Vector3(0, 1.2, 0), -10.0)
	var tween := create_tween()
	tween.tween_property(_carrier, ^"position:x", 0.09 if _next % 2 == 0 else -0.09, 0.18)
	if _show.slide >= 0:
		_show.set_slide(_next)
	Captions.say(self, "The label says: " + DinerShowCard.slide_name(_next) + "." if _next < DinerShowCard.SLIDES.size() - 1 else "This one has no label.")


func _update() -> void:
	var on := _show.slide >= 0
	_lamp.prompt = "Switch the lantern off" if on else "Switch the lantern on"
	_glow.emission_energy_multiplier = 4.0 if on else 0.0
	if on != _fan.playing:
		if on:
			_fan.play()
		else:
			_fan.stop()


func capture() -> Variant:
	return {"next": _next}


func restore(state: Variant) -> void:
	_next = int((state as Dictionary).get("next", 0)) % DinerShowCard.SLIDES.size()
