extends Prop
## Makes the badge. It is happy to make one for a visitor who isn't finished,
## and says so on the badge.

const TRAY := Vector3(0, 0.88, 0.26)

var _lever: Node3D
var _badge: Node3D
var _take: Interactable
var _pull: Interactable
var _lamp: MeshInstance3D
var _reading: Label3D
var _about: Dictionary = {}
var _busy := false


func _ready() -> void:
	remember()
	_lever = pivot(Vector3(0.39, 1.2, 0.05))
	tube([Vector3.ZERO, Vector3(0.05, 0, 0), Vector3(0.05, 0.26, 0.05)], 0.011, "chrome", _lever)
	ball(0.028, Vector3(0.05, 0.27, 0.052), "#8c2f22 r0.3", _lever)
	_lamp = ball(0.02, Vector3(-0.24, 1.46, 0.23), "#3a2c18 r0.3")
	_reading = words("", 0.04, Vector3(0.05, 1.46, 0.236), Color("e0b060"), "terminal")
	_pull = handle("Pull the lever", Vector3(0.18, 0.42, 0.24), _lever.position + Vector3(0.05, 0.14, 0.03), func(_player: Player) -> void: make())
	_pull.name = "Lever"
	_badge = pivot(TRAY)
	_take = handle("Take the badge", Vector3(0.24, 0.12, 0.16), TRAY + Vector3(0, 0.03, 0), _on_take)
	_take.name = "Take"
	_show()
	var intake := SecurityIntake.of(self)
	if intake == null:
		await get_tree().process_frame
		intake = SecurityIntake.of(self)
	intake.changed.connect(_show)
	_show()


func capture() -> Variant:
	return _about


func restore(state: Variant) -> void:
	_about = (state as Dictionary).duplicate()
	_show()


func make() -> void:
	if _busy or not _about.is_empty():
		if not _busy:
			Captions.say(self, "There is a badge in the tray already. It may be yours.")
		return
	_busy = true
	_pull.enabled = false
	var intake := SecurityIntake.of(self)
	var missing := intake.missing()
	var swing := create_tween().set_trans(Tween.TRANS_SINE)
	swing.tween_property(_lever, "rotation:x", 1.1, 0.3)
	swing.tween_property(_lever, "rotation:x", 0.0, 0.6)
	sound("security_intake_press", Vector3(0, 1.2, 0), -4.0)
	_reading.text = "ONE MOMENT"
	(_lamp.mesh as ArrayMesh).surface_set_material(0, Blocks.material("#e0a040 g2.4"))
	await get_tree().create_timer(2.6, false).timeout
	_about = {"number": intake.number, "whole": missing.is_empty(), "name": intake.answers.get("name", "Withheld"), "why": intake.answers.get("purpose", "Not stated")}
	_busy = false
	_pull.enabled = true
	sound("security_intake_drop", TRAY, -4.0, 0.8)
	_show()
	if missing.is_empty():
		fact("security_processed")
		Captions.say(self, "Processed. You are somebody now.")
	else:
		Captions.say(self, "Provisional. Still to do: %s." % ", ".join(missing))


func _on_take(player: Player) -> void:
	var about := _about.duplicate()
	_about = {}
	_show()
	Hands.of(player).take(held(about))
	sound("click", TRAY, -10.0, 1.2)


static func held(about: Dictionary) -> Held:
	var made := Held.new(&"security_badge", "Visitor's badge", Vector3(0.09, 0.006, 0.13))
	_add_card(made, about)
	made.pose = Transform3D(Basis(Vector3.RIGHT, 1.3), Vector3(0.1, -0.09, -0.26))
	made.mass = 0.03
	made.data = {"metal": true, "badge": about}
	made.verb = "Pin it on"
	made.on_use = func(player: Player) -> void:
		Sounds.play(player.camera, "click", Vector3(0, -0.2, -0.1), -8.0)
		Facts.put("security.badge", about.duplicate())
		Captions.say(player, "Pinned. Somebody can look after you properly now." if about.whole else "Pinned, provisionally.")
		Hands.of(player).discard()
	return made


static func _add_card(parent: Node3D, about: Dictionary) -> void:
	var plate := MeshInstance3D.new()
	plate.mesh = Blocks.rounded_mesh(Vector3(0.09, 0.003, 0.13), 0.0014, "#e8e4d6 r0.2")
	plate.position.y = 0.0015
	parent.add_child(plate)
	var page := Node3D.new()
	page.rotation.x = -PI / 2.0
	parent.add_child(page)
	BackRoomArt.add(page, Vector2i(360, 520), Vector2(0.086, 0.124), Vector3(0, 0, 0.0035), func(canvas: Control) -> void:
		var whole: bool = about.whole
		var band := Color("2f5a4a") if whole else Color("b0702a")
		canvas.draw_rect(Rect2(0, 0, 360, 520), Color("efece0"))
		canvas.draw_rect(Rect2(0, 0, 360, 84), band)
		BackRoomArt.write(canvas, "VISITOR" if whole else "PROVISIONAL", Vector2(180, 44), 52 if whole else 44, Color("efece0"), "sign")
		SecurityIntakeCamera.picture(canvas, Rect2(85, 98, 190, 236), int(about.number), "")
		BackRoomArt.write(canvas, about.name, Vector2(180, 368), 46, Color("25356b"), "hand")
		BackRoomArt.write(canvas, about.why, Vector2(180, 416), 27, Color("33302a"), "typed")
		canvas.draw_rect(Rect2(0, 446, 360, 74), band)
		BackRoomArt.write(canvas, "SOMEBODY IS LOOKING", Vector2(180, 468), 24, Color("efece0"), "sign")
		BackRoomArt.write(canvas, "AFTER YOU.", Vector2(180, 498), 24, Color("efece0"), "sign"), 0.15)


func _show() -> void:
	for old: Node in _badge.get_children():
		old.queue_free()
	var waiting := not _about.is_empty()
	if waiting:
		_add_card(_badge, _about)
	_take.enabled = waiting
	_take.collision_layer = Interactable.LAYER if waiting else 0
	if _busy:
		return
	(_lamp.mesh as ArrayMesh).surface_set_material(0, Blocks.material("#3a2c18 r0.3"))
	var intake := SecurityIntake.of(self)
	_reading.text = "TAKE IT" if waiting else ("%d OF 6" % intake.done.size() if intake != null else "")
