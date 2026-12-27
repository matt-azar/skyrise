class_name D95Return
extends FinaleAct
## The last act. A point of light in the dark, with nine rings of fire that stand still. Whoever
## touches it sets them turning, and out of the light come a river, and out of the river the
## white rose. One seat in it is empty. To the player who sits there it shows its last picture,
## three circles, and then all of it goes, petal by petal, until only a window of the building is
## left, over the city at night. The dark window comes on again, and after it the city's.
##
## Two clocks run it, `touched` and `seated`, and `_show()` works out from them how everything
## is. Whoever stands up before the window is there turns the second one back.

const PACE_BACK := 3.0
const ROSE_AT := 20.0 ## Seconds after the touch when the rose is open.
const WINDOW_AT := 14.5 ## Seconds after sitting down when the window is there. Nothing goes back after it.
const LAST_LIGHT_AT := 20.0
const CITY_AT := 27.0 ## Until then there is only that one light, and one in the city that answers it.
const CITY_SECONDS := 21.0
const END_AT := 40.5
const DAWN_SECONDS := 16.0
const NIGHT := 0.32 ## Of the light that the evening has at the other windows.
const FAR := 9.5 ## From the chair. Whoever walks there afterward has the rose back.
const SHORE := 47.4
const GATHER_SECONDS := 2.2
const STONE := preload("res://game/props/finale/paradiso/d95_stone.gdshader")
const CIRCLES := preload("res://game/props/finale/paradiso/d95_circles.gdshader")
const MODEL := "res://art/models/finale_rock/%s.glb"

var rose := D95Rose.new()
var room := D95Window.new()
var touched := -1.0 ## Seconds since the touch, or less than 0.
var seated := 0.0 ## Seconds in the seat.
var dawn := 0.0 ## Afterward, how much of the rose has come back, from 0 to 1.
var is_after := false ## The act is over, now or on an earlier day.

var _throne: MeshInstance3D
var _stones: Array[ShaderMaterial] = []
var _circles: MeshInstance3D
var _paint := ShaderMaterial.new()
var _touch: Interactable
var _motes := FinaleMotes.new()
var _still := 0.0
var _gathered := 0.0
var _loops: Dictionary[String, AudioStreamPlayer] = {}
var _far_things: Array[Node3D] = [] # Beyond the window, where the city is.
var _is_night := false
var _held := false # A picture of a moment is being taken.
var _said_last := false
var _city: City
var _throne_solid: StaticBody3D


func prepare() -> void:
	rose.prepare()
	FinalePoem.warm()


func focus() -> Vector3:
	if touched < 0.0:
		return to_global(D95Rose.TOUCH)
	return to_global(D95Window.SEAT + Vector3.UP * 0.5)


## The city as it is outside the window, dark or lit.
func city() -> City:
	return _city


func _build() -> void:
	_city = Finale.of(self).get_parent().get_node(^"City") as City
	add_child(rose)
	_carve()
	_bound()
	room.build(self)
	room.seat.enabled = false
	_touch = handle("Touch", Vector3(0.9, 0.9, 0.9), D95Rose.TOUCH, func(_by: Player) -> void: touch())
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	_circles = part(quad, Vector3.ZERO)
	_paint.shader = CIRCLES
	_paint.render_priority = 3
	_paint.set_shader_parameter(&"witness", load("res://art/textures/d95/witness.png"))
	_circles.material_override = _paint
	_circles.rotation.y = PI
	_circles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_motes)
	for id: String in ["loop_finale_d95_point", "loop_finale_d95_choir"]:
		var speaker := AudioStreamPlayer.new()
		speaker.stream = Sounds.stream(id)
		speaker.volume_db = -80.0
		add_child(speaker)
		speaker.play()
		_loops[id] = speaker
	FloorManager.when_complete(func() -> void:
		for id: String in ["Back", "Canto28", "Canto29"]:
			var thing := get_parent().get_node_or_null(id) as Node3D
			if thing != null:
				_far_things.append(thing))
	_show()


func _show_done() -> void:
	is_after = true
	touched = 200.0
	seated = 200.0
	dawn = 1.0
	_said_last = true
	_furnish()
	room.light_tower()
	room.light_lamp(true)
	_show()


## The rings begin to move.
func touch() -> void:
	if touched >= 0.0:
		return
	touched = 0.0
	_touch.enabled = false
	sound("finale_d95_touch", D95Rose.TOUCH, 0.0)
	_show()


func _physics_process(delta: float) -> void:
	if _held:
		return
	var at := player_at()
	if at.y < -4.0:
		player().place(to_global(Vector3(0, 0.1, 40)))
	if touched < 0.0:
		if Vector2(at.x - D95Rose.TOUCH.x, at.z - D95Rose.TOUCH.z).length() < 0.8: # Whoever walks into it has touched it.
			touch()
		return
	touched += delta
	room.seat.enabled = touched > ROSE_AT - 2.0 or is_after
	if not is_after:
		_sit(delta)
	else:
		# Open for whoever wants to go, for as long as they like.
		var elevator := Finale.of(self).get_parent().get_node(^"Elevator") as Elevator
		if not elevator.passenger_in_cab() and not Finale.of(self).crossing:
			elevator.open_doors()
		var away := Vector2(at.x - D95Window.SEAT.x, at.z - D95Window.SEAT.z).length() > FAR
		if away or dawn > 0.0:
			dawn = move_toward(dawn, 1.0, delta / DAWN_SECONDS)
	_attract(delta, at)
	_show()


func _sit(delta: float) -> void:
	var before := seated
	if room.seat.sitter != null or seated >= WINDOW_AT:
		seated += delta
	else:
		seated = maxf(seated - delta * PACE_BACK, 0.0)
	if before == 0.0 and seated > 0.0:
		sound("finale_d95_circles", D95Window.SEAT + Vector3(0, 1, 2), -3.0)
	if before < WINDOW_AT and seated >= WINDOW_AT:
		_furnish()
		room.darken()
	if seated >= LAST_LIGHT_AT and not _said_last:
		_said_last = true
		room.light_last()
		room.answer(city())
		sound("finale_d95_window", room.tower.position, -4.0)
	if before < CITY_AT and seated >= CITY_AT:
		sound("finale_d95_city", Vector3(0, 1.5, 9.5), -5.0)
		room.light_tower(12.0)
	if before < CITY_AT + 7.0 and seated >= CITY_AT + 7.0:
		room.light_lamp(true, 3.0)
	if seated >= END_AT:
		is_after = true
		finish()
		Finale.of(self).end()


## The seat of white stone was a chair by a window.
func _furnish() -> void:
	room.stand(true)
	_throne.visible = false
	_throne_solid.process_mode = Node.PROCESS_MODE_DISABLED
	for shape: Node in _throne_solid.get_children():
		(shape as CollisionShape3D).set_deferred(&"disabled", true)
	var by := player()
	var at := player_at()
	if by != null and absf(at.x) < 2.6 and at.z > 6.0 and at.z < 9.8: # Where the wall comes to stand, or the chair.
		by.carry(global_basis * (Vector3(0, 0.1, 7.95) - at))


## How everything looks at this moment.
func _show() -> void:
	var t := maxf(touched, 0.0)
	var s := 0.0 if is_after and dawn >= 1.0 else seated
	var leaves := smoothstep(7.5, 14.0, s) # The light withdraws.
	if is_after:
		leaves = 1.0 - dawn
	var wake := smoothstep(0.0, 3.0, t)
	var up := clampf((t - 3.0) / 11.0, 0.0, 1.0)
	var light := smoothstep(4.0, 17.0, t)
	var day := light * (1.0 - leaves)
	var slow := 1.0 - 0.9 * smoothstep(0.0, 5.0, s) if not is_after else 1.0
	rose.speed = wake * slow * (1.0 - leaves)
	rose.raise(up)
	rose.put(&"glory", 1.0 - leaves)
	rose.put(&"day", day)
	rose.put(&"wake", wake)
	rose.put_in("dome", &"day", smoothstep(11.0, 19.0, t) * (1.0 - leaves))
	rose.put_in("lake", &"day", smoothstep(9.0, 16.0, t) * (1.0 - leaves))
	rose.put_in("lake", &"swell", t * 7.0 if t < 12.0 and t > 0.0 else 0.0)
	rose.put_in("lake", &"crown", wake * (1.0 - leaves))
	rose.put(&"flow", clampf((t - 3.0) / 5.0, 0.0, 1.0))
	rose.bend(smoothstep(9.0, 14.5, t))
	rose.put(&"opened", clampf((t - 10.0) / 10.0, 0.0, 1.0))
	rose.put(&"lively", 1.0 - leaves)
	rose.put(&"fire", lerpf(0.85, 1.5, smoothstep(0.0, 6.0, t)) * (1.0 - leaves))
	rose.put_in("point", &"power", lerpf(1.0, 1.7, wake) * (1.0 - leaves))
	rose.put_in("point", &"swell", wake)
	rose.scale_point(lerpf(3.4, 26.0, smoothstep(0.5, 12.0, t)))
	var leans := smoothstep(ROSE_AT - 3.0, ROSE_AT + 1.0, t) * (1.0 - smoothstep(0.0, 2.5, s))
	rose.put_in("shaft", &"power", 0.0 if is_after else leans * 0.3)
	rose.reveal("shaft", leans > 0.0 and not is_after)
	rose.reveal("petal", t > 10.0)
	rose.reveal("soul", t > 10.0 and leaves < 1.0)
	rose.reveal("bee", t > 11.0 and leaves < 1.0)
	rose.reveal("river", t > 3.0 and leaves < 1.0)
	rose.reveal("spark", t > 3.0 and leaves < 1.0)
	rose.reveal("flower", t > 3.0)
	rose.crown.visible = leaves < 1.0
	_show_circles(s)
	var has_window := seated >= WINDOW_AT
	var night := 1.0 if has_window else 0.0
	for stone: ShaderMaterial in _stones:
		stone.set_shader_parameter(&"day", day)
		stone.set_shader_parameter(&"own", leans)
		stone.set_shader_parameter(&"lamp", 0.0 if not has_window else (1.6 if is_after else 0.25))
	var ground := FinaleGround.of(self)
	if ground != null:
		ground.move("key_a", D95Rose.TOUCH.lerp(D95Rose.HEART, smoothstep(0.0, 0.85, up)), lerpf(60.0, 260.0, light))
		ground.shine("key_a", Color("#fff0d4"), lerpf(0.5, 2.0, light) * (1.0 - leaves))
		ground.shine("key_b", Color("#ffd9a0"), lerpf(1.3, 0.3, light) * (1.0 - leaves * 0.6))
		ground.shine("above", Color("#aab8e4"), lerpf(0.05, 0.75, day) + 0.05 * night)
		ground.shine("below", Color("#ffe2b8"), lerpf(0.03, 0.5, day) + 0.03 * night)
	_grade(day, has_window)
	room.shine(day if has_window else 0.0, smoothstep(CITY_AT, CITY_AT + 8.0, seated))
	if not is_after:
		room.quiet(smoothstep(WINDOW_AT, WINDOW_AT + 5.0, seated) if has_window else 0.0)
	_motes.visible = day > 0.05 or (t < 4.0 and not has_window)
	_loops["loop_finale_d95_point"].volume_db = lerpf(-16.0, -60.0, smoothstep(2.0, 12.0, t))
	_loops["loop_finale_d95_choir"].volume_db = lerpf(-60.0, -13.0, smoothstep(3.0, 14.0, t) * (1.0 - leaves)) - (3.0 if is_after else 0.0)
	if has_window:
		_show_city()


## The tone mapper of the finale is kind to dim lands, but it takes the color out of bright light.
## Here gold has to stay gold, and lapis lapis.
func _grade(day: float, has_window: bool) -> void:
	var ground := FinaleGround.of(self)
	if ground == null or ground.air == null:
		return
	var air := ground.air
	air.adjustment_enabled = true
	air.adjustment_saturation = lerpf(1.0 if has_window else 1.4, 1.5 if not has_window else 1.25, day)
	# More contrast turns whatever is dark quite black, so it is only for the full light, and never for the room.
	var full := 0.0 if has_window else smoothstep(0.7, 1.0, day)
	air.adjustment_contrast = lerpf(1.0, 1.3, full)
	air.adjustment_brightness = lerpf(1.0, 0.95, full)
	air.glow_intensity = lerpf(0.6, 0.3, day)


func _show_circles(s: float) -> void:
	var shown := smoothstep(1.5, 5.0, s) * (1.0 - smoothstep(WINDOW_AT + 0.3, WINDOW_AT + 3.2, s))
	_circles.visible = shown > 0.0 and not is_after
	if not _circles.visible:
		return
	var comes := smoothstep(9.8, WINDOW_AT, s)
	var opening := Vector3(0, (D95Window.LOW + D95Window.HIGH) / 2.0, D95Window.Z + 0.05)
	_circles.position = Vector3(0, 7.2, 27.0).lerp(opening, comes)
	_circles.scale = Vector3.ONE * lerpf(9.5, D95Window.HALF, pow(comes, 0.8))
	_paint.set_shader_parameter(&"power", shown * lerpf(0.95, 0.8, comes))
	_paint.set_shader_parameter(&"apart", lerpf(1.0, 0.18, smoothstep(8.0, 12.0, s)))
	_paint.set_shader_parameter(&"image", smoothstep(5.5, 8.5, s))
	_paint.set_shader_parameter(&"only", smoothstep(10.5, 13.6, s))


## Night, and the real city behind the window.
func _show_city() -> void:
	if not _is_night:
		_is_night = true
		rose.put(&"pane", Vector4(D95Window.HALF, D95Window.LOW, D95Window.HIGH, D95Window.Z + 0.15))
		_open_air()
	var far := City.EDGE
	if not is_after or seated < CITY_AT + CITY_SECONDS:
		if is_after and seated < 100.0:
			seated += get_physics_process_delta_time()
		var share := clampf((seated - CITY_AT) / CITY_SECONDS, 0.0, 1.0)
		far = 6500.0 * pow(share, 1.9)
		if share >= 1.0:
			far = City.EDGE
	city().wake(far, 1.0 if far < City.EDGE else 0.0)


## The air of the city outside. Everything else here has a light of its own and none of this.
func _open_air() -> void:
	var ground := FinaleGround.of(self)
	if ground == null or ground.air == null:
		return
	var air := ground.air
	air.sky = Game.OPEN_AIR.sky
	air.background_energy_multiplier = Game.OPEN_AIR.background_energy_multiplier * NIGHT # It has grown late.
	air.background_mode = Environment.BG_SKY
	air.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	air.ambient_light_energy = Game.OPEN_AIR.ambient_light_energy * NIGHT
	air.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	air.fog_enabled = true
	air.fog_light_color = Game.OPEN_AIR.fog_light_color
	air.fog_light_energy = Game.OPEN_AIR.fog_light_energy * NIGHT
	air.fog_density = Game.OPEN_AIR.fog_density
	air.fog_sky_affect = 0.0


func _process(_delta: float) -> void:
	if not _is_night:
		return
	# The city costs time to draw, so it is only there while the window can be seen through.
	var eye := get_viewport().get_camera_3d()
	var seen := false
	if to_local(eye.global_position).z < D95Window.Z + 0.15:
		for i: int in 35:
			var spot := Vector3(lerpf(-D95Window.HALF, D95Window.HALF, (i % 7) / 6.0), lerpf(D95Window.LOW, D95Window.HIGH, (i / 7) / 4.0), D95Window.Z + 0.15)
			if eye.is_position_in_frustum(to_global(spot)):
				seen = true
				break
	city().visible = seen
	for thing: Node3D in _far_things:
		if is_instance_valid(thing):
			thing.visible = not city().visible


func _exit_tree() -> void:
	if _is_night: # Another level of the finale must not show it.
		city().visible = false


## Some of the sparks come to whoever stands still among the flowers, and the flowers feel their steps.
func _attract(delta: float, at: Vector3) -> void:
	var moving := player().velocity.length() > 0.3
	_still = 0.0 if moving or player().seat != null else _still + delta
	_gathered = move_toward(_gathered, 1.0 if _still > GATHER_SECONDS and touched > 16.0 else 0.0, delta * 0.5)
	rose.put_in("flower", &"near_to", at)
	rose.put_in("spark", &"gathered", smoothstep(0.0, 1.0, _gathered))
	if _gathered < 0.05 or moving:
		rose.put_in("spark", &"gather", at)


func _carve() -> void:
	var grain := load("res://art/textures/hotel_marble_white/color.jpg") as Texture2D
	for id: String in ["p95_leaf", "p95_seat"]:
		var paint := ShaderMaterial.new()
		paint.shader = STONE
		paint.set_shader_parameter(&"grain", grain)
		paint.set_shader_parameter(&"blue", 1.0 if id == "p95_leaf" else 0.0)
		paint.set_shader_parameter(&"ground", global_position.y)
		_stones.append(paint)
		var land := (load(MODEL % id) as PackedScene).instantiate()
		for piece: Node in land.get_children():
			var shape := piece as MeshInstance3D
			if String(piece.name) == "solid":
				var body := StaticBody3D.new()
				var solid := CollisionShape3D.new()
				solid.shape = shape.mesh.create_trimesh_shape()
				body.add_child(solid)
				add_child(body)
				if id == "p95_seat":
					body.position = Vector3(0, 0, D95Window.SEAT.z)
					_throne_solid = body
				continue
			var copy := part(shape.mesh, Vector3.ZERO)
			copy.material_override = paint
			copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if id == "p95_seat":
				copy.position = Vector3(0, 0, D95Window.SEAT.z)
				_throne = copy
			_gild(id, copy, paint)
		land.free()
	# Bernard, who shows where to look.
	var marble := FinaleFigures.look("marble", Color("#e6e0d6"))
	var old := FinaleFigures.one("d95_bernard", marble)
	old.position = Vector3(3.55, 0.0, 8.3)
	old.rotation.y = deg_to_rad(-60)
	add_child(old)
	_block(Vector3(0.7, 1.8, 0.7), old.position + Vector3.UP * 0.9, 0.0)


## Lays the gold wire on something carved.
func _gild(id: String, on: MeshInstance3D, paint: ShaderMaterial) -> void:
	var gold := (load(MODEL % (id + "_gold")) as PackedScene).instantiate()
	for piece: Node in gold.get_children():
		var wire := MeshInstance3D.new()
		wire.mesh = (piece as MeshInstance3D).mesh
		wire.material_override = paint
		wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		on.add_child(wire)
	gold.free()


## The floor, which is water or light, and its shore.
func _bound() -> void:
	_block(Vector3(120, 1, 120), Vector3(0, -0.5, 50), 0.0)
	var count := 40
	for i: int in count:
		var a := TAU * i / count
		var at := D95Rose.MIDDLE + Vector3(sin(a), 0, -cos(a)) * (SHORE + 0.5)
		if at.z < 6.0 and absf(at.x) < 7.0: # There the leaf is, with the elevator.
			continue
		_block(Vector3(TAU * SHORE / count + 0.4, 6, 1), at + Vector3.UP * 3.0, -a)


func _block(size: Vector3, at: Vector3, turn: float) -> void:
	var solid := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	solid.shape = shape
	solid.position = at
	solid.rotation.y = turn
	add_child(solid)


## For pictures: shows a moment, by seconds since the touch and since sitting down. After END_AT
## it is the calm at the window. `given` is the floor whose window was dark.
func hold(since_touch: float, since_seat := 0.0, given := "") -> void:
	D95Window.whole = true
	touched = since_touch
	is_after = since_seat >= END_AT
	dawn = 0.0
	seated = since_seat
	if since_seat >= WINDOW_AT:
		_furnish()
		room.last = given
		room.darken()
		if since_seat >= LAST_LIGHT_AT:
			room.light_last(0.0)
			room.answer(city(), 0.0)
		if since_seat >= CITY_AT:
			room.light_tower()
		room.light_lamp(since_seat >= CITY_AT + 7.0)
	rose.set_process(true)
	_held = true
	_show()
