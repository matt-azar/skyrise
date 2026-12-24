class_name AirportTape
extends Prop
## The machine the announcements come from: a cartridge deck with six buttons, and a
## switch that decides whether it goes on by itself. The spools turn while it talks.

const TRACKS: Array = [["1  UNATTENDED", "call_unattended"], ["2  FINAL CALL", "call_final"], ["3  LOST CHILD", "call_children"], ["4  THE TIME", "call_time"], ["5  APOLOGY", "apology"], ["6  (NO LABEL)", "unlabeled"]]

var _spools: Array[Node3D] = []
var _auto: Interactable
var _lever: Node3D
var _lamp: MeshInstance3D


func _ready() -> void:
	var weld := Office80Weld.new()
	weld.box(Vector3(0.62, 0.42, 0.26), Vector3(0, 0.21, 0), "#3a3d40 r0.5", Vector3.ZERO, 0.012)
	weld.box(Vector3(0.58, 0.2, 0.006), Vector3(0, 0.3, 0.131), "#c9c5b6 r0.4")
	weld.box(Vector3(0.34, 0.13, 0.004), Vector3(-0.09, 0.3, 0.135), "#15171a r0.3")
	for i: int in 6:
		var at := Vector3(-0.235 + i * 0.094, 0.1, 0.135)
		weld.box(Vector3(0.05, 0.035, 0.016), at, "#efeadb r0.4", Vector3.ZERO, 0.005)
		words(TRACKS[i][0], 0.0115, at + Vector3(0, -0.032, -0.001), Color("e9e4d4"), "sign").visibility_range_end = 3.0
		handle("Play %s" % String(TRACKS[i][0]).to_lower(), Vector3(0.085, 0.1, 0.05), at, func(_player: Player) -> void: _play_track(i))
	part(weld.done(), Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var spool := pivot(Vector3(-0.09 + side * 0.075, 0.3, 0.139))
		cylinder(0.042, 0.004, Vector3.ZERO, "#6b4a2e r0.5", spool).rotation.x = PI / 2.0
		for spoke: int in 3:
			box(Vector3(0.005, 0.03, 0.005), Vector3.ZERO, "#e9e4d4 r0.4", spool).rotation.z = TAU * spoke / 6.0
		_spools.append(spool)
	_lamp = cylinder(0.008, 0.006, Vector3(0.14, 0.35, 0.136), "#ffb02e g1.6")
	_lamp.rotation.x = PI / 2.0
	words("AUTO", 0.018, Vector3(0.205, 0.35, 0.1345), Color("23272b"), "sign")
	_lever = pivot(Vector3(0.18, 0.28, 0.135))
	cylinder(0.006, 0.05, Vector3(0, 0, 0.018), AirportKit.STEEL, _lever).rotation.x = PI / 2.0
	_auto = handle("Turn off automatic announcements", Vector3(0.14, 0.14, 0.08), Vector3(0.18, 0.31, 0.14), func(_player: Player) -> void:
		var airport := Airport.of(self)
		if airport != null:
			airport.memory["automatic"] = not airport.automatic()
			sound("airport_button", _lever.position, -8.0)
			if not airport.automatic():
				Captions.say(self, "It clicks off. The voice may have other arrangements."))


func _play_track(which: int) -> void:
	var airport := Airport.of(self)
	sound("airport_button", Vector3(-0.235 + which * 0.094, 0.1, 0.135), -8.0, 0.8)
	if airport != null and not airport.is_announcing():
		airport.announce(TRACKS[which][1])


func _process(delta: float) -> void:
	var airport := Airport.of(self)
	if airport == null:
		return
	if airport.is_announcing():
		for spool: Node3D in _spools:
			spool.rotate_z(-delta * 3.0)
	var on := airport.automatic()
	_lamp.visible = on
	_lever.rotation.x = -0.4 if on else 0.4
	_auto.prompt = "Turn off automatic announcements" if on else "Turn on automatic announcements"
