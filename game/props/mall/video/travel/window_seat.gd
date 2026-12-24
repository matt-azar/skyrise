extends "res://game/props/mall/video/shop.gd"
## A slice of an airplane that never leaves the shop. Put a ticket in the slot,
## sit by the window and see where it goes.

const Places := preload("res://game/props/mall/video/travel/places.gd")
const VIEW := Vector2i(512, 384)
const TAXI := 6.0
const CLIMB := 13.0
const CLOUDS := 23.0
const THERE := 52.0
const OVER := 60.0

## Where the windows are, from the prop's origin, and how wide each is.
@export var panes: Array = [[-0.5, 1.2], [0.45, 1.2]]
@export var pane := Vector2(0.38, 0.5)
@export var depth := -0.52

var flying := -1.0
var place: Dictionary = {}

var _sheet: SubViewport
var _engine: AudioStreamPlayer3D
var _voice: Voice
var _slot: Interactable
var _sign: MeshInstance3D
var _shades: Array[Node3D] = []
var _next := 0.0
var _said := 0
var _speed := 0.0
var _lamp: OmniLight3D
var _shaken: Player


func _ready() -> void:
	_sheet = SubViewport.new()
	_sheet.size = VIEW
	_sheet.disable_3d = true
	_sheet.msaa_2d = Viewport.MSAA_4X
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	var page := Node2D.new()
	page.name = "Page"
	page.draw.connect(func() -> void: _paint(page))
	_sheet.add_child(page)
	add_child(_sheet)
	var sky := StandardMaterial3D.new()
	sky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky.albedo_texture = _sheet.get_texture()
	var list := []
	for i: int in panes.size():
		var wide := 1.0 / panes.size()
		list.append([Rect2(i * wide, 0, wide, 1), pane, Transform3D(Basis.IDENTITY, Vector3(panes[i][0], panes[i][1], depth))])
		var shade := pivot(Vector3(panes[i][0], panes[i][1] + pane.y / 2.0, depth + 0.035))
		var blind := rounded(Vector3(pane.x + 0.03, pane.y + 0.02, 0.008), 0.003, Vector3(0, -pane.y / 2.0, 0), "#e8dcc4 r0.5", shade)
		shade.scale.y = 0.12
		blind.name = "Blind"
		_shades.append(shade)
		handle("Pull the shade", Vector3(pane.x, 0.14, 0.08), Vector3(panes[i][0], panes[i][1] + pane.y / 2.0 - 0.02, depth + 0.08), func(_player: Player) -> void:
			var down := shade.scale.y < 0.5
			sound("mall_v_shade", shade.position, -8.0)
			create_tween().tween_property(shade, "scale:y", 1.0 if down else 0.12, 0.3))
	part(cards(list, sky), Vector3.ZERO)
	_sign = box(Vector3(0.2, 0.05, 0.012), Vector3(-0.15, 1.82, depth + 0.1), "#ff9a30 r0.4 g0.2")
	words("FASTEN SEAT BELT", 0.02, Vector3(-0.15, 1.845 - 0.02, depth + 0.108), Color("2a1408"), "sign")
	_engine = loop("loop_mall_v_cabin", Vector3(0, 1.0, 0), -40.0, 9.0)
	_voice = Voice.add_to(self, Vector3(0, 1.7, 0), -2.0)
	_lamp = lamp(Vector3(-0.15, 1.75, -0.1), Color("ffe6c0"), 0.5, 2.2)
	_slot = handle("Insert a ticket", Vector3(0.24, 0.24, 0.1), Vector3(1.32, 1.12, 0.52), _insert)


func _insert(player: Player) -> void:
	if flying >= 0.0:
		Captions.say(self, "The machine asks you to remain seated.")
		return
	var held := Hands.carried(self)
	if held == null or not String(held.id).begins_with("ticket:"):
		sound("wrong", Vector3(1.3, 1.1, 0.5), -10.0)
		Captions.say(self, "It wants a ticket. The desk prints them.")
		return
	place = Places.find(held.data.place)
	held.data["flown"] = true
	sound("mall_v_ticket", Vector3(1.3, 1.1, 0.5), -4.0) # It stamps the ticket and gives it back.
	Hands.of(player).describe()
	flying = 0.0
	_said = 0
	_speed = 0.0
	_engine.play()
	_slot.prompt = "In flight"
	(_sign.mesh as BoxMesh).material = Blocks.material("#ff9a30 r0.4 g2.2")
	_voice.speak("mall_video/fly_welcome")
	fact("flew:" + String(place.id))


func _stop() -> void:
	flying = -1.0
	_shake(0.0)
	_engine.stop()
	_voice.quiet()
	_slot.prompt = "Insert a ticket"
	(_sign.mesh as BoxMesh).material = Blocks.material("#ff9a30 r0.4 g0.2")
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	(_sheet.get_node(^"Page") as Node2D).queue_redraw()


func _shake(amount: float) -> void:
	var sitter: Player = null
	for seat: Node in find_children("*", "Seat", true, false):
		if (seat as Seat).sitter != null:
			sitter = (seat as Seat).sitter
	if _shaken != null and _shaken != sitter and is_instance_valid(_shaken):
		_shaken.rumble = 0.0
	_shaken = sitter
	if sitter != null:
		sitter.rumble = amount


func _process(delta: float) -> void:
	if flying < 0.0:
		return
	flying += delta
	if flying > OVER or not is_near(9.0):
		var here: bool = place.id == "skyrise"
		_stop()
		sound("elevator_ding" if here else "order_bell", Vector3(0, 1.7, 0), -8.0)
		if here:
			Captions.say(self, "You have arrived. Mind the gap between here and here.", 5.0)
		return
	var push := smoothstep(0.0, TAXI, flying) * (1.0 - smoothstep(THERE, OVER, flying) * 0.8)
	_speed += push * delta
	_engine.volume_db = lerpf(-30.0, -7.0, push)
	_engine.pitch_scale = 0.72 + 0.35 * smoothstep(1.0, CLIMB, flying) - 0.2 * smoothstep(CLOUDS, THERE, flying)
	if _said == 0 and flying > 8.0 and not _voice.is_speaking():
		_said = 1
		(_sign.mesh as BoxMesh).material = Blocks.material("#ff9a30 r0.4 g0.2")
	elif _said == 1 and flying > CLOUDS + 3.0:
		_said = 2
		_voice.speak("mall_video/fly_" + String(place.id))
	elif _said == 2 and flying > 44.0 and not _voice.is_speaking():
		_said = 3
		_voice.speak("mall_video/fly_end")
	# The seat shakes a little for whoever is in it.
	_shake(0.0016 * push if flying < CLIMB or flying > THERE else 0.0004)
	_next -= delta
	if _next <= 0.0:
		_next = 0.033
		_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
		(_sheet.get_node(^"Page") as Node2D).queue_redraw()


func _paint(on: Node2D) -> void:
	var a := Rect2(Vector2.ZERO, VIEW)
	if flying < 0.0: # A painted wall: the inside of a mall.
		Art.shade(on, a, Color("3a2438"), Color("6a4a5c"))
		for i: int in 7:
			on.draw_rect(Rect2(0, i * 58, 512, 2), Color(0, 0, 0, 0.25))
			for j: int in 6:
				on.draw_rect(Rect2(j * 100 + (i % 2) * 50, i * 58, 2, 58), Color(0, 0, 0, 0.25))
		Art.write(on, "INSERT TICKET", "terminal", 30, Vector2(128, 200), Color("f0b040"))
		Art.write(on, "FOR WINDOW", "terminal", 30, Vector2(384, 200), Color("f0b040"))
		return
	var p := Art.look(place.look)
	var far := _speed
	if flying < CLOUDS:
		var up := smoothstep(TAXI, CLOUDS, flying)
		var sky := Art.look("dusk")
		Art.shade(on, a, sky[0].lerp(p[0], up), sky[1].lerp(p[1], up))
		var ground := 230.0 + up * 460.0
		for layer: int in 3: # The airport going by, then falling away.
			for i: int in 5:
				var x := fposmod(i * 170.0 - far * (30.0 + layer * 120.0), 850.0) - 170.0
				var tall := 26.0 + (i * 23 % 40) + layer * 8
				on.draw_rect(Rect2(x, ground - tall + layer * 26, 110, tall), sky[3].lerp(sky[2], 0.6 - layer * 0.25))
				for j: int in 5:
					on.draw_rect(Rect2(x + 10 + j * 20, ground - tall + 10 + layer * 26, 9, 6), Color(sky[4], 0.8))
		on.draw_rect(Rect2(0, ground + 28, 512, 700), sky[3])
		for i: int in 5:
			on.draw_rect(Rect2(fposmod(i * 220.0 - far * 420.0, 1100.0) - 220.0, ground + 80, 120, 8), sky[4])
		_clouds(on, up * 1.6, far, p)
	elif flying < CLOUDS + 3.0 or flying > THERE + 4.0:
		Art.scene(on, "clouds", a, p, far)
		_clouds(on, 1.0, far, p)
	else:
		var close := smoothstep(CLOUDS + 3.0, THERE, flying)
		var wide := 1.35 + close * 0.55 # Coming down over it.
		var size := Vector2(VIEW) * wide
		Art.scene(on, place.scene, Rect2(Vector2(-(wide - 1.0) * 256.0, -(wide - 1.0) * 384.0 * (0.2 + close * 0.55)), size), p, far, Vector2(4.0 - close * 8.0, 0))
		if place.id == "skyrise" and close > 0.55: # Somebody is sitting in the window.
			Art.oval(on, a.get_center() + Vector2(26, 8), Vector2(2.2, 3.2), Color(p[3], (close - 0.55) * 2.0))
		_clouds(on, 1.0 - smoothstep(CLOUDS + 3.0, CLOUDS + 8.0, flying) + smoothstep(THERE - 1.0, THERE + 4.0, flying), far, p)
	# The wing, which goes nowhere either.
	on.draw_colored_polygon(PackedVector2Array([Vector2(512, 330), Vector2(512, 384), Vector2(250, 384), Vector2(330, 322), Vector2(420, 312)]), Color("aab0b8"))
	on.draw_colored_polygon(PackedVector2Array([Vector2(330, 322), Vector2(420, 312), Vector2(424, 316), Vector2(338, 328)]), Color("e0e4e8"))
	if fmod(flying, 1.6) < 0.12:
		on.draw_circle(Vector2(338, 322), 12, Color(1, 0.4, 0.3, 0.8))


func _clouds(on: CanvasItem, amount: float, far: float, p: PackedColorArray) -> void:
	if amount <= 0.02:
		return
	for i: int in 9:
		var x := fposmod(i * 137.0 - far * (60.0 + i * 16.0), 900.0) - 200.0
		Art.cloud(on, Vector2(x, 40 + (i * 83) % 330), 60 + i * 7, Color(Color.WHITE.lerp(p[1], 0.3), clampf(amount, 0, 1) * 0.75))
