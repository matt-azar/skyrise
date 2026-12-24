class_name OfficeCopier
extends Prop
## A floor-standing copier. Put something on the glass and press Copy. The other
## button prints whatever is waiting in the queue, which nobody sent.
##
## Origin on the ground, facing +Z. The glass is on top, and pages come out in
## the gap below it.

const GLASS := Vector3(-0.07, 0.985, -0.02)
const OUT := Vector3(-0.1, 0.765, 0.06)
const PANEL := Vector3(0.36, 1.0, 0.2)
const COLD_AFTER := 90.0 # Seconds until it has to warm up again.
const JAM_EVERY := 7
const SWEEP_SECONDS := 1.5
const ODD: Array[String] = ["ceiling", "office_machines/odd_plan", "office_machines/odd_hand", "office_machines/odd_minutes", "office_machines/odd_you"]

var copies := 0
var odd_sent := 0
var jammed := false
var busy := false
var original: Held
## Pages waiting in the tray, the newest last.
var pages: Array[OfficeSheet] = []

var _warm_until := -1.0
var _lid: Node3D
var _lid_handle: Interactable
var _bar: MeshInstance3D
var _glow: OmniLight3D
var _words: Label3D
var _lamp: MeshInstance3D
var _start: MeshInstance3D
var _odd_button: MeshInstance3D
var _take: Interactable
var _door: Node3D
var _door_handle: Interactable
var _paper_tray: Node3D
var _paper_handle: Interactable
var _ream: Interactable
var _fan: AudioStreamPlayer3D
var _run: Tween


func _ready() -> void:
	remember()
	_lid = pivot(Vector3(-0.07, 0.992, -0.27))
	OfficeItems.add(_lid, OfficeItems.merge([
		[Blocks.rounded_mesh(Vector3(0.66, 0.045, 0.52), 0.012, "#d9d5ca r0.5"), OfficeItems.at(0, 0.026, 0.26)],
		[Blocks.box_mesh(Vector3(0.58, 0.004, 0.45), "#f6f5f0 r0.8"), OfficeItems.at(0, 0.002, 0.25)],
		[Blocks.rounded_mesh(Vector3(0.16, 0.014, 0.02), 0.005, "plastic_black"), OfficeItems.at(0, 0.02, 0.525)],
	]))
	_lid_handle = handle("", Vector3(0.68, 0.1, 0.54), Vector3(0, 0.03, 0.26), _use_glass, _lid)
	_bar = box(Vector3(0.02, 0.002, 0.42), GLASS, "#e8ffe8 g4")
	_bar.hide()
	_words = words("", 0.017, PANEL + Vector3(0, 0.0355, -0.055), Color("ffb050"), "terminal")
	_words.rotation.x = -PI / 2.0 + 0.3
	_start = _button(Vector3(0.05, 0.022, 0.028), "#2f8a4c r0.35 g0.35")
	_odd_button = _button(Vector3(-0.045, 0.022, 0.028), "#d98a2b r0.35 g0.35")
	for mark: Array in [["COPY", 0.05], ["PRINT QUEUE", -0.045]]:
		words(mark[0], 0.0085, PANEL + Vector3(mark[1], 0.0135, 0.052), Color("d8d4c8"), "sign").rotation.x = -PI / 2.0 + 0.3
	handle("Copy", Vector3(0.09, 0.05, 0.09), PANEL + Vector3(0.05, 0.02, 0.028), func(_player: Player) -> void:
		_press(_start)
		copy())
	handle("Print what is in the queue", Vector3(0.09, 0.05, 0.09), PANEL + Vector3(-0.045, 0.02, 0.028), func(_player: Player) -> void:
		_press(_odd_button)
		print_queue())
	_take = handle("Take the page", Vector3(0.34, 0.1, 0.34), OUT + Vector3(0, 0.03, 0.08), _take_page)
	_door = pivot(Vector3(0, 0.4, 0.302))
	OfficeItems.add(_door, OfficeItems.merge([
		[Blocks.rounded_mesh(Vector3(0.78, 0.27, 0.016), 0.006, "#d9d5ca r0.5"), OfficeItems.at(0, 0.136, 0)],
		[Blocks.rounded_mesh(Vector3(0.2, 0.012, 0.012), 0.004, "#5a5c60 r0.5"), OfficeItems.at(0, 0.245, 0.012)],
	]))
	_door_handle = handle("Clear the jam", Vector3(0.78, 0.27, 0.05), Vector3(0, 0.136, 0), func(player: Player) -> void: _clear(player), _door)
	_paper_tray = pivot(Vector3(0, 0.225, 0.302))
	OfficeItems.add(_paper_tray, OfficeItems.merge([
		[Blocks.rounded_mesh(Vector3(0.78, 0.15, 0.016), 0.006, "#d9d5ca r0.5"), OfficeItems.at(0, 0.076, 0)],
		[Blocks.rounded_mesh(Vector3(0.24, 0.02, 0.012), 0.005, "#5a5c60 r0.5"), OfficeItems.at(0, 0.11, 0.01)],
	]))
	_paper_handle = handle("Open the paper drawer", Vector3(0.78, 0.15, 0.05), Vector3(0, 0.076, 0), func(_player: Player) -> void: _slide_paper(), _paper_tray)
	_lamp = ball(0.006, PANEL + Vector3(0.09, 0.034, -0.05), "#5a3a18 r0.4")
	_settle()
	OfficeItems.watch_hands(self, func(_held: Held) -> void: _describe())


func capture() -> Variant:
	return [copies, odd_sent, jammed]


func restore(state: Variant) -> void:
	copies = int(state[0])
	odd_sent = int(state[1])
	jammed = bool(state[2])
	_settle()


## Copies what is on the glass. Returns false if it cannot now.
func copy() -> bool:
	if not _ready_to_run():
		return false
	copies += 1
	var spoiled := copies % JAM_EVERY == 0
	var page: OfficeSheet = null
	if original is OfficeSheet and not (original as OfficeSheet).text.is_empty():
		page = OfficeSheet.of_document((original as OfficeSheet).text, (original as OfficeSheet).generation + 1)
	elif original is OfficeSheet:
		page = OfficeSheet.blank()
	_start_run()
	if original != null and page == null:
		_run.tween_callback(func() -> void: _photograph_glass())
	_sweep()
	_run.tween_callback(func() -> void:
		if spoiled:
			_jam()
			return
		if original == null: # The lid is shut on nothing, so the page is nothing.
			page = OfficeSheet.blank()
		elif page == null:
			page = OfficeSheet.of_picture(_picture, "Copy of " + original.title.to_lower())
		_deliver(page))
	fact("office.copier")
	return true


## Prints a page nobody sent.
func print_queue() -> bool:
	if not _ready_to_run():
		return false
	var which := ODD[odd_sent % ODD.size()]
	odd_sent += 1
	_start_run()
	if which == "ceiling":
		_run.tween_callback(func() -> void: _photograph_room())
	_run.tween_callback(func() -> void: _words.text = "PRINTING\n1 OF 1")
	_run.tween_interval(1.0)
	_run.tween_callback(func() -> void:
		if which == "ceiling":
			_deliver(OfficeSheet.of_picture(_picture, "Printed page"))
			Captions.say(self, "The copier, from the ceiling. The time in the corner is now.", 5.0)
		else:
			_deliver(OfficeSheet.of_document(which)))
	fact("office.copier_queue")
	return true


func _ready_to_run() -> bool:
	if jammed:
		sound("wrong", PANEL, -18.0, 1.6)
		return false
	return not busy


func _start_run() -> void:
	busy = true
	_describe()
	_run = create_tween()
	if _fan == null:
		_fan = loop("loop_copier", Vector3(0, 0.5, 0), -8.0)
	_fan.play()
	_fan.pitch_scale = 0.6
	_run.tween_property(_lid, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	if _seconds() > _warm_until:
		_words.text = "WARMING UP"
		_run.tween_property(_fan, "pitch_scale", 1.0, 2.6)
	else:
		_run.tween_property(_fan, "pitch_scale", 1.0, 0.3)


## The bright bar under the lid. Light leaks out around the edges.
func _sweep() -> void:
	_run.tween_callback(func() -> void:
		_words.text = "COPYING"
		_bar.show()
		_glow = lamp(GLASS + Vector3(-0.28, 0.03, 0.27), Color("dcffe4"), 1.3, 1.6)
		sound("copier_scan", GLASS, -6.0))
	_run.tween_method(func(part: float) -> void:
		_bar.position.x = GLASS.x + lerpf(-0.28, 0.28, part)
		_glow.position.x = _bar.position.x, 0.0, 1.0, SWEEP_SECONDS)
	_run.tween_callback(func() -> void:
		_bar.hide()
		_glow.queue_free())


func _deliver(page: OfficeSheet) -> void:
	sound("copier_feed", OUT, -4.0)
	pages.append(page)
	add_child(page)
	Blocks.light_from_probes(page)
	var rest := Transform3D(Basis(Vector3.UP, PI + randf_range(-0.05, 0.05)), OUT + Vector3(0, 0.002 * pages.size(), 0.06))
	page.transform = rest.translated(Vector3(0.42, 0.012, 0))
	var slide := create_tween()
	slide.tween_interval(0.25)
	slide.tween_property(page, "transform", rest, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	slide.tween_callback(_finish_run)


func _finish_run() -> void:
	busy = false
	_warm_until = _seconds() + COLD_AFTER
	_fan.stop()
	sound("copier_beep", PANEL, -14.0)
	if original != null:
		create_tween().tween_property(_lid, "rotation:x", -1.1, 0.5).set_trans(Tween.TRANS_SINE)
	_settle()


func _jam() -> void:
	jammed = true
	busy = false
	_fan.stop()
	sound("paper_crumple", OUT, 0.0, 0.7)
	sound("wrong", PANEL, -14.0, 1.6)
	_settle()


func _clear(player: Player) -> void:
	if not jammed:
		return
	jammed = false
	sound("drawer_open", _door.position, -8.0, 1.3)
	var swing := create_tween().set_trans(Tween.TRANS_SINE)
	swing.tween_property(_door, "rotation:x", 1.3, 0.35)
	swing.tween_callback(func() -> void:
		sound("paper_crumple", _door.position, -6.0)
		Hands.of(player).take(PaperBall.new()))
	swing.tween_interval(0.3)
	swing.tween_property(_door, "rotation:x", 0.0, 0.35)
	swing.tween_callback(func() -> void:
		sound("drawer_close", _door.position, -8.0, 1.3)
		if original != null:
			create_tween().tween_property(_lid, "rotation:x", -1.1, 0.5))
	_settle()


func _use_glass(player: Player) -> void:
	if busy:
		return
	var hands := Hands.of(player)
	if original != null:
		var back := original
		original = null
		hands.take(back)
		sound("page", GLASS, -12.0)
		_shut_lid()
	elif hands.item != null and hands.item.size.y < 0.13:
		original = hands.give()
		add_child(original)
		if original is OfficeSheet:
			(original as OfficeSheet).lower()
			# Face down, so what shows is the back of the page.
			original.transform = Transform3D(Basis(Vector3.FORWARD, PI), GLASS + Vector3(0, 0.005, 0))
		else:
			original.transform = Transform3D(Basis.IDENTITY, GLASS + Vector3(0, 0.001, 0))
		Blocks.light_from_probes(original)
		sound("page", GLASS, -12.0, 0.9)
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(_lid, "rotation:x", -1.1, 0.25)
		tween.tween_property(_lid, "rotation:x", -_propped(), 0.35)
		tween.tween_callback(func() -> void: sound("click", GLASS, -10.0, 0.6))
	elif _lid.rotation.x < -0.5:
		_shut_lid()
	else:
		create_tween().tween_property(_lid, "rotation:x", -1.1, 0.4).set_trans(Tween.TRANS_SINE)
		sound("click", GLASS, -14.0, 0.7)
	_describe()


func _shut_lid() -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_lid, "rotation:x", 0.0, 0.35)
	tween.tween_callback(func() -> void: sound("click", GLASS, -10.0, 0.6))


## A thick thing holds the lid open a little.
func _propped() -> float:
	return 0.0 if original == null or original is OfficeSheet else minf(atan2(original.size.y, 0.3), 0.45)


func _take_page(player: Player) -> void:
	if pages.is_empty() or busy:
		return
	var page := pages.pop_back() as OfficeSheet
	sound("page", OUT, -10.0)
	Hands.of(player).take(page)
	_describe()


func _slide_paper() -> void:
	var out := _paper_tray.position.z < 0.4
	sound("drawer_open" if out else "drawer_close", _paper_tray.position, -8.0, 1.1)
	_paper_handle.prompt = "Close the paper drawer" if out else "Open the paper drawer"
	if out and _ream == null:
		_ream = handle("Take a sheet of paper", Vector3(0.34, 0.06, 0.3), Vector3(0, 0.1, -0.17), func(player: Player) -> void:
			sound("page", _paper_tray.position, -10.0, 1.2)
			Hands.of(player).take(OfficeSheet.blank()), _paper_tray)
		OfficeItems.add(_ream, OfficeItems.merge([
			[Blocks.box_mesh(Vector3(0.7, 0.006, 0.36), "#3c3e42 r0.6"), OfficeItems.at(0, -0.09, 0)],
			[Blocks.box_mesh(Vector3(0.297, 0.08, 0.21), "#f4f2ec r0.9"), OfficeItems.at(0, -0.045, 0.02)],
			[Blocks.box_mesh(Vector3(0.006, 0.09, 0.36), "#3c3e42 r0.6"), OfficeItems.at(0.35, -0.045, 0)],
			[Blocks.box_mesh(Vector3(0.006, 0.09, 0.36), "#3c3e42 r0.6"), OfficeItems.at(-0.35, -0.045, 0)],
		]))
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_paper_tray, "position:z", 0.61 if out else 0.302, 0.4)
	if not out:
		tween.tween_callback(func() -> void:
			_ream.queue_free()
			_ream = null)


func _settle() -> void:
	_words.text = "PAPER JAM\nOPEN FRONT" if jammed else "READY\n1 IN QUEUE"
	var blink: Material = Blocks.material("#5a3a18 r0.4")
	if jammed:
		blink = ShaderMaterial.new()
		(blink as ShaderMaterial).shader = load("res://game/props/office_machines/blink.gdshader")
	_lamp.material_override = blink
	_describe()


func _describe() -> void:
	if _take == null or _door_handle == null:
		return
	_take.enabled = not pages.is_empty() and not busy
	_door_handle.enabled = jammed
	_lid_handle.enabled = not busy
	var held := Hands.carried(self) if is_inside_tree() else null
	if original != null:
		_lid_handle.prompt = "Take back the " + original.title.to_lower()
	elif held != null and held.size.y < 0.13:
		_lid_handle.prompt = "Put the %s on the glass" % held.title.to_lower()
	else:
		_lid_handle.prompt = "Lift the lid" if _lid.rotation.x > -0.5 else "Shut the lid"


func _button(at: Vector3, material: String) -> MeshInstance3D:
	var made := rounded(Vector3(0.045, 0.012, 0.032), 0.005, PANEL + at, material)
	made.rotation.x = 0.3
	return made


func _press(button: MeshInstance3D) -> void:
	sound("button", button.position, -12.0, 1.2)
	var push := create_tween()
	push.tween_property(button, "position:y", button.position.y - 0.004, 0.05)
	push.tween_property(button, "position:y", button.position.y, 0.1)


func _seconds() -> float:
	return Time.get_ticks_msec() / 1000.0


var _picture: Image


## What the glass sees of a thing lying on it: a gray shape from below.
func _photograph_glass() -> void:
	var studio := SubViewport.new()
	studio.own_world_3d = true
	studio.size = Vector2i(480, 640)
	studio.render_target_update_mode = SubViewport.UPDATE_ONCE
	var stand_in := Node3D.new()
	for mesh: Node in original.find_children("*", "MeshInstance3D", true, false):
		var copied := MeshInstance3D.new()
		copied.mesh = (mesh as MeshInstance3D).mesh
		for surface: int in copied.mesh.get_surface_count(): # Metal would only mirror the dark.
			var flat := StandardMaterial3D.new()
			var own := (mesh as MeshInstance3D).get_active_material(surface) as StandardMaterial3D
			flat.albedo_color = (own.albedo_color if own != null else Color.GRAY).darkened(0.5)
			flat.roughness = 0.8
			copied.set_surface_override_material(surface, flat)
		copied.transform = original.global_transform.affine_inverse() * (mesh as MeshInstance3D).global_transform
		stand_in.add_child(copied)
	studio.add_child(stand_in)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 0.28
	camera.near = 0.01
	camera.far = 0.3
	camera.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, -0.05, 0))
	var surroundings := Environment.new()
	surroundings.background_mode = Environment.BG_COLOR
	surroundings.background_color = Color(0.93, 0.93, 0.92)
	surroundings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	surroundings.ambient_light_color = Color.WHITE
	surroundings.ambient_light_energy = 0.35
	camera.environment = surroundings
	studio.add_child(camera)
	var light := DirectionalLight3D.new()
	light.rotation = Vector3(PI / 2.0 - 0.5, 0, 0)
	light.light_energy = 0.9
	studio.add_child(light)
	add_child(studio)
	await _develop(studio)


## The copier and whoever ought to be standing at it, from above.
func _photograph_room() -> void:
	var room := SubViewport.new()
	room.size = Vector2i(480, 640)
	room.render_target_update_mode = SubViewport.UPDATE_ONCE
	var camera := Camera3D.new()
	camera.fov = 78
	room.add_child(camera)
	var time := Time.get_time_dict_from_system()
	var stamp := Label.new()
	stamp.text = "CEILING 4   %02d:%02d" % [time.hour, time.minute]
	Lettering.apply(stamp, "terminal", 30, Color.WHITE)
	stamp.position = Vector2(16, 596)
	room.add_child(stamp)
	add_child(room)
	camera.global_transform = global_transform * Transform3D(Basis.looking_at(Vector3(-0.5, -1.55, -1.5), Vector3.UP), Vector3(0.7, 2.75, 2.0))
	await _develop(room)


## Waits for a picture to be drawn once, and makes it a photocopy.
func _develop(from: SubViewport) -> void:
	_picture = null
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var shot: Image = null
	if DisplayServer.get_name() != "headless": # Tests have nothing to photograph.
		shot = from.get_texture().get_image()
	from.queue_free()
	if shot == null or shot.is_empty():
		return
	shot.convert(Image.FORMAT_RGB8)
	shot.adjust_bcs(1.15, 1.45, 0.0)
	_picture = shot
