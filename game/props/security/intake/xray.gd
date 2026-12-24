extends Prop
## The baggage machine. A bag goes along the belt and its insides come up on
## the screen. Whatever the player carries can go through too.

const SHEET := "res://art/textures/security/intake_xray.webp"
const CELL := Vector2(512, 320)
const BELT := 0.735
const START := -1.25
const FINISH := 1.35
const SECONDS := 4.6
const GLASS := Vector3(0, 1.62, 0.15)

var seen: Array = []
var flagged: Array = []
var shown := -1
var running := false

var _bags: Array = []
var _models: Array[Node3D] = []
var _homes: Array[Vector3] = []
var _handles: Array[Interactable] = []
var _pick := 0
var _on_belt := -1
var _along := 0.0 # How much of the picture has come in, from 0 to 1.
var _held: Held
var _ghost: Dictionary = {}
var _art: BackRoomArt
var _station: PropStation
var _tray: Interactable
var _hum: AudioStreamPlayer3D
var _lamp: MeshInstance3D
var _sheet: Texture2D


func _ready() -> void:
	remember()
	_sheet = load(SHEET) as Texture2D
	_bags = SecurityThings.file("intake").bags
	for i: int in _bags.size():
		seen.append(false)
		flagged.append(false)
		var home := Vector3(-3.5 + (i % 4) * 0.47, 0.32 if i >= 4 else 0.93, -0.02)
		var bag := pivot(home)
		part(SecurityThings.weld(_bags[i].boxes), Vector3.ZERO, bag)
		_models.append(bag)
		_homes.append(home)
		var size: Array = _bags[i].size
		var use := handle("Send the %s through" % _bags[i].name, Vector3(size[0], size[1], size[2]), home + Vector3.UP * float(size[1]) / 2.0, func(_player: Player) -> void: send(i))
		use.name = "Bag%d" % (i + 1)
		_handles.append(use)
	var tilt := pivot(GLASS)
	tilt.rotation.x = -0.1
	box(Vector3(0.62, 0.41, 0.06), Vector3(0, 0, -0.034), "#15120f r0.25", tilt)
	_art = BackRoomArt.add(tilt, Vector2i(640, 400), Vector2(0.56, 0.35), Vector3.ZERO, _paint, 1.0)
	((_art.picture().mesh as QuadMesh).material as StandardMaterial3D).albedo_color = Color("404040")
	_lamp = cylinder(0.03, 0.05, Vector3(0.42, 1.36, 0.2), "#5a2010 r0.3")
	_station = station("Run the X-ray", "[A] [D]  Bag     [Space]  Send it     [F]  Mark it as odd", Vector3(0.7, 0.62, 0.1), GLASS + Vector3(0, -0.02, 0.07), GLASS + Vector3(0, 0.03, 0.5), GLASS + Vector3(0, -0.06, 0))
	_station.field_of_view = 56.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_art.repaint)
	_station.finished.connect(_art.repaint)
	_tray = handle("", Vector3(0.8, 0.3, 0.6), Vector3(START, BELT + 0.15, 0), _use_tray)
	_tray.name = "Tray"
	_hum = loop("loop_security_intake_belt", Vector3(0, 0.7, 0), -10.0, 14.0)
	_refresh()


func capture() -> Variant:
	return {"seen": seen, "flagged": flagged, "shown": shown}


func restore(state: Variant) -> void:
	for i: int in _bags.size():
		seen[i] = i < (state.seen as Array).size() and bool(state.seen[i])
		flagged[i] = i < (state.flagged as Array).size() and bool(state.flagged[i])
	shown = clampi(int(state.get("shown", -1)), -1, _bags.size() - 1)
	_along = 1.0 if shown >= 0 else 0.0
	_art.repaint()


func send(which: int) -> void:
	if running or _held != null:
		return
	running = true
	_on_belt = which
	_pick = which
	_refresh()
	var bag := _models[which]
	var lift := create_tween().set_trans(Tween.TRANS_SINE)
	lift.tween_property(bag, "position", _homes[which] + Vector3(0, 0.1, 0.5), 0.3)
	lift.tween_property(bag, "position", Vector3(START, BELT + 0.12, 0.3), 0.45)
	lift.tween_property(bag, "position", Vector3(START, BELT, 0), 0.25)
	await lift.finished
	sound("thud", Vector3(START, BELT, 0), -16.0, 1.3)
	shown = which
	_ghost = {}
	await _run(bag)
	seen[which] = true
	SecurityIntake.of(self).finish(&"bag")
	Captions.say(self, _bags[which].line)
	await get_tree().create_timer(0.6, false).timeout
	var back := create_tween().set_trans(Tween.TRANS_SINE)
	back.tween_property(bag, "position", Vector3(FINISH, BELT + 0.4, 0.45), 0.3)
	back.tween_property(bag, "position", _homes[which] + Vector3(0, 0.1, 0.5), 0.6)
	back.tween_property(bag, "position", _homes[which], 0.3)
	await back.finished
	running = false
	_on_belt = -1
	_refresh()


## Marks the bag on the screen, or takes the mark off.
func flag() -> void:
	if shown < 0 or running and _along < 1.0:
		return
	flagged[shown] = not flagged[shown]
	sound("rubber_stamp", GLASS, -8.0, 1.2)
	_art.repaint()
	if not flagged[shown]:
		return
	for i: int in _bags.size():
		if bool(flagged[i]) != bool(_bags[i].get("odd", false)):
			Captions.say(self, "Marked as odd." if _bags[shown].get("odd", false) else "Marked as odd. It seems hurt.")
			return
	fact("security_odd_bags")
	Captions.say(self, "Those are the two. Nobody has ever come back for them.")


func _run(thing: Node3D) -> void:
	_along = 0.0
	_hum.play()
	(_lamp.mesh as CylinderMesh).material = Blocks.material("#ff5030 g2.6")
	_art.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var go := create_tween()
	go.tween_method(func(x: float) -> void:
		thing.position.x = x
		_along = clampf((x + 0.55) / 1.1, 0.0, 1.0)
		_art._canvas.queue_redraw(), START, FINISH, SECONDS)
	await go.finished
	_along = 1.0
	_hum.stop()
	(_lamp.mesh as CylinderMesh).material = Blocks.material("#5a2010 r0.3")
	_art.repaint()


func _use_tray(player: Player) -> void:
	var hands := Hands.of(player)
	if running:
		return
	if _held != null:
		var out := _held
		_held = null
		remove_child(out)
		hands.take(out)
		_refresh()
		return
	if hands.item == null:
		return
	running = true
	_held = hands.give()
	add_child(_held)
	_held.transform = Transform3D(Basis.IDENTITY, Vector3(START, BELT, 0))
	Blocks.light_from_probes(_held)
	_ghost = {"title": _held.title, "metal": SecurityThings.is_metal(_held), "size": _held.size}
	shown = -1
	_refresh()
	await _run(_held)
	running = false
	SecurityIntake.of(self).finish(&"bag")
	Captions.say(self, "%s. It has an inside, and that is all anyone can say." % _held.title)
	_refresh()


func _process(_delta: float) -> void:
	if not running:
		_refresh_tray()


func _refresh() -> void:
	for i: int in _handles.size():
		_handles[i].enabled = not running and _held == null
	_refresh_tray()


func _refresh_tray() -> void:
	var held := Hands.carried(self) if is_inside_tree() else null
	_tray.enabled = not running and (_held != null or held != null and held.size.x < 0.6)
	_tray.position.x = FINISH - 0.1 if _held != null else START
	if _tray.enabled:
		_tray.prompt = "Take back the " + _held.title.to_lower() if _held != null else "Send the %s through" % held.title.to_lower()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
		if not running:
			_pick = posmod(_pick + (1 if event.is_action_pressed(&"right") else -1), _bags.size())
			sound("click", GLASS, -14.0, 1.4)
			_art.repaint()
	elif event.is_action_pressed(&"fire") and _station.is_held():
		send(_pick)
	elif event.is_action_pressed(Hands.USE) and event is not InputEventMouseButton:
		flag()


func _paint(canvas: Control) -> void:
	canvas.draw_rect(Rect2(0, 0, 640, 400), Color("0b1512"))
	var area := Rect2(16, 14, 608, 326)
	canvas.draw_rect(area, Color("dfe9e4"))
	if _along > 0.0:
		var wide := area.size.x * _along
		if shown >= 0: # It comes in from the left, its far end first.
			var corner := Vector2(shown % 4, shown / 4) * CELL
			var cut := CELL.x * _along
			canvas.draw_texture_rect_region(_sheet, Rect2(area.position, Vector2(wide, area.size.y)), Rect2(corner + Vector2(CELL.x - cut, 0), Vector2(cut, CELL.y)))
		elif not _ghost.is_empty():
			_paint_ghost(canvas, area, wide)
	if shown >= 0 and flagged[shown] and _along >= 1.0:
		canvas.draw_rect(Rect2(area.position + Vector2(8, 8), area.size - Vector2(16, 16)), Color("d04020"), false, 6.0)
		BackRoomArt.write(canvas, "ODD", Vector2(560, 52), 44, Color("d04020"), "bold")
	var title := "SEND A BAG"
	if _station != null and _station.in_use() and not running:
		title = ("%s" if _pick == shown else "NEXT: %s") % String(_bags[_pick].name).to_upper()
	elif shown >= 0:
		title = String(_bags[shown].name).to_upper()
	elif not _ghost.is_empty():
		title = String(_ghost.title).to_upper()
	BackRoomArt.write(canvas, title, Vector2(24, 370), 34, Color("e0b060"), "terminal", false)
	var count := seen.count(true)
	BackRoomArt.write(canvas, "SEEN %d/%d" % [count, _bags.size()], Vector2(560, 370), 30, Color("8fae9e"), "terminal")


func _paint_ghost(canvas: Control, area: Rect2, wide: float) -> void:
	var size: Vector3 = _ghost.size
	var grow := 210.0 / maxf(maxf(size.x, size.y), 0.02)
	var form := Vector2(clampf(size.x * grow, 34, 360), clampf(size.y * grow, 34, 230))
	var color := Color(0.12, 0.3, 0.75, 0.75) if _ghost.metal else Color(0.93, 0.55, 0.15, 0.6)
	var at := area.get_center() - form / 2.0
	at.x += area.size.x * (_along - 1.0)
	for i: int in 3:
		var part_of := Rect2(at + Vector2.ONE * i * 7.0, form - Vector2.ONE * i * 14.0).intersection(Rect2(area.position, Vector2(wide, area.size.y)))
		if part_of.has_area():
			canvas.draw_rect(part_of, Color(color, 0.35))
