class_name PlantAutostart
extends Prop
## One lever that starts the generators without any of the ceremony.

var _lever: Node3D
var _handle: Interactable
var _works: PlantWorks


func _ready() -> void:
	_works = PlantWorks.of(self)
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.44, 0.66, 0.08), 0.015, Vector3(0, 0, 0.04), PlantKit.GREEN)
	made.box(Vector3(0.05, 0.34, 0.01), Vector3(0, -0.04, 0.083), "#0c0c0b r0.9")
	made.text("AUTOMATIC", 0.06, Vector3(0, 0.26, 0.083), "#e0bf74 r0.5", "deco")
	made.text("START", 0.06, Vector3(0, 0.19, 0.083), "#e0bf74 r0.5", "deco")
	made.text("FOR THE NIGHT MAN", 0.026, Vector3(0, -0.28, 0.083), "#e0bf74 r0.5", "sign")
	part(made.build(), Vector3.ZERO)
	_lever = pivot(Vector3(0, -0.04, 0.05))
	cylinder(0.014, 0.24, Vector3(0, 0, 0.13), PlantKit.STEEL, _lever).rotation.x = PI / 2.0
	ball(0.04, Vector3(0, 0, 0.26), "#8c1d14 r0.3", _lever)
	_handle = handle("Automatic start", Vector3(0.4, 0.5, 0.3), Vector3(0, -0.04, 0.15), _on_used)
	_works.basement.power_changed.connect(_show)
	_show(_works.basement.power())


func _show(on: bool) -> void:
	_handle.prompt = "Automatic start (already running)" if on else "Automatic start"
	create_tween().tween_property(_lever, "rotation:x", 0.55 if on else -0.55, 0.35)


func _on_used(_player: Player) -> void:
	sound("plant_knife", Vector3.ZERO, -8.0, 1.3)
	if _works.basement.power():
		Captions.say(self, "It clicks. There is nothing left to start.")
	elif not _works.busy:
		create_tween().tween_property(_lever, "rotation:x", 0.55, 0.35)
		Captions.say(self, "Somewhere below, a valve opens by itself.")
		_works.start_by_itself()
