class_name HauntedTrickCabinet
extends HauntedProp
## The medium's cabinet. Behind its curtain is a chair, and behind a loose panel
## are the levers that worked her miracles. All but one of them have a wire.

const Drapes := preload("res://game/props/hotel/curtains.gd")
const WIDE := 1.36
const TALL := 1.98
const PANEL := Vector3(0.36, 1.2, -0.325)
const GOLD_PLATE := "#b8924a r0.4 m0.5 g0.12"
const LEVERS: Array[String] = ["TABLE", "RAPS", "TRUMPET", "COLD AIR", "BELL", ""]

var open := false
var revealed := false
var pulled: Array[String] = []

var _drapes: Array[Node3D] = []
var _curtain: Interactable
var _panel: Node3D
var _panel_handle: Interactable
var _arms: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		var drape := pivot(Vector3(side * WIDE / 2.0, 0.16, 0.36))
		part(Drapes._pleats(WIDE / 2.0 + 0.02, TALL, "haunted_velvet_plum"), Vector3.ZERO, drape).rotation.y = 0.0 if side < 0.0 else PI
		_drapes.append(drape)
	_curtain = handle("", Vector3.ONE, Vector3.ZERO, func(_by: Player) -> void: draw(not open))
	_build_levers()
	_panel = pivot(PANEL + Vector3(0, 0, 0.032))
	rounded(Vector3(0.6, 0.56, 0.016), 0.005, Vector3.ZERO, "haunted_wood", _panel)
	rounded(Vector3(0.48, 0.44, 0.022), 0.008, Vector3.ZERO, "haunted_wood", _panel)
	_panel_handle = handle("Press the loose panel", Vector3(0.6, 0.56, 0.05), PANEL + Vector3(0, 0, 0.04), func(_by: Player) -> void: reveal())
	HauntedHouse.behind_back(self, 41.0, Vector3(0, 1.2, 0.3), func() -> void: draw(false))
	_show(0.0)
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return {"open": open, "revealed": revealed}


func restore(state: Variant) -> void:
	open = bool(state.open)
	if bool(state.revealed):
		revealed = true
		_panel.position.y = PANEL.y - 0.6
	_show(1.0 if open else 0.0)


func draw(now: bool) -> void:
	if now == open:
		return
	open = now
	sound("hotel_curtain", Vector3(0, 1.6, 0.3), -10.0, randf_range(0.95, 1.08))
	create_tween().tween_method(_show, 0.0 if now else 1.0, 1.0 if now else 0.0, 1.1).set_trans(Tween.TRANS_SINE)


func reveal() -> void:
	if revealed:
		return
	revealed = true
	sound("haunted_parlor_lever", PANEL, -4.0, 0.7)
	create_tween().tween_property(_panel, ^"position:y", PANEL.y - 0.6, 0.9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	Captions.say(self, "Six levers, and a great deal of piano wire.")
	fact("haunted_levers")
	_show(1.0 if open else 0.0)


func pull(which: int) -> void:
	var what := LEVERS[which]
	if what not in pulled:
		pulled.append(what)
	var arm := _arms[which]
	sound("haunted_parlor_lever", arm.position, -5.0, randf_range(0.95, 1.05))
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(arm, ^"rotation:x", 0.75, 0.2)
	tween.tween_interval(0.25)
	tween.tween_property(arm, ^"rotation:x", -0.5, 0.5)
	var table := HauntedSeanceTable.near(self)
	var house := HauntedHouse.of(self)
	match what:
		"TABLE":
			if table != null:
				table.tilt()
		"RAPS":
			if table != null:
				table.rap(3)
		"TRUMPET":
			if table != null:
				table.hoist(randi() % 2)
		"COLD AIR":
			sound("haunted_parlor_bellows", Vector3(0, 0.4, 0), -3.0)
			if house != null:
				house.gutter(global_position, 7.0, 2.2)
		"BELL":
			sound("haunted_parlor_bell", Vector3(0, 2.2, 0), -9.0)
		_:
			_pull_nothing()


## The sixth lever ends in the air. Something answers it all the same.
func _pull_nothing() -> void:
	Captions.say(self, "This one isn't connected to anything.")
	await get_tree().create_timer(3.4, false).timeout
	var house := HauntedHouse.of(self)
	if house == null:
		return
	HauntedParlorFire.turn_blue(self, 12.0)
	house.gutter(global_position, 14.0, 3.5)
	var there := Vector3(-1.0, 1.4, 2.2)
	house.tell(&"knock", {"at": to_global(there)})
	for i: int in 3:
		sound("haunted_parlor_rap", there, 0.0, 0.62)
		await get_tree().create_timer(0.8, false).timeout


func _show(amount: float) -> void:
	for drape: Node3D in _drapes:
		drape.scale.x = lerpf(1.0, 0.17, amount)
	_curtain.prompt = "Close the curtain" if open else "Look inside the cabinet"
	# Open, only the gathered cloth on the left can be taken hold of.
	_curtain.position = Vector3(-WIDE / 2.0 + 0.07, 1.15, 0.37) if open else Vector3(0, 1.15, 0.37)
	((_curtain.get_child(0) as CollisionShape3D).shape as BoxShape3D).size = Vector3(0.18 if open else WIDE, 1.9, 0.14)
	_set_enabled(_panel_handle, open and not revealed)
	for lever: Interactable in _handles:
		_set_enabled(lever, open and revealed)


func _set_enabled(thing: Interactable, now: bool) -> void:
	thing.enabled = now
	thing.collision_layer = Interactable.LAYER if now else 0


func _build_levers() -> void:
	box(Vector3(0.56, 0.5, 0.01), PANEL + Vector3(0, 0, 0.004), "#2c2018 r0.9 g0.05")
	for i: int in LEVERS.size():
		var at := PANEL + Vector3((i - 2.5) * 0.088, -0.03, 0.02)
		box(Vector3(0.05, 0.15, 0.012), at + Vector3(0, 0, -0.008), GOLD_PLATE)
		var arm := pivot(at)
		arm.rotation.x = -0.5
		tube([Vector3(0, 0, 0), Vector3(0, 0, 0.1)], 0.006, "haunted_iron", arm)
		ball(0.017, Vector3(0, 0, 0.11), "haunted_bone" if not LEVERS[i].is_empty() else "#7a1f1c r0.3", arm)
		_arms.append(arm)
		words(LEVERS[i] if not LEVERS[i].is_empty() else "?", 0.017, at + Vector3(0, 0.12, 0.0), Color("e8dcc0"), "hand")
		var end := Vector3(PANEL.x - 0.24, 1.44, -0.31)
		if not LEVERS[i].is_empty():
			tube([at + Vector3(0, 0.08, -0.004), at + Vector3(0, 0.2, -0.004), end], 0.0012, "#b8b8b4 r0.3 m1")
		else:
			tube([at + Vector3(0, 0.08, 0), at + Vector3(0.006, 0.05, 0.02), at + Vector3(0.012, 0.0, 0.035), at + Vector3(0.004, -0.03, 0.04)], 0.0012, "#b8b8b4 r0.3 m1")
		var title := "Pull the lever marked " + LEVERS[i] if not LEVERS[i].is_empty() else "Pull the lever with no wire"
		_handles.append(handle(title, Vector3(0.082, 0.34, 0.13), at + Vector3(0, 0.02, 0.06), func(_by: Player) -> void: pull(i)))

