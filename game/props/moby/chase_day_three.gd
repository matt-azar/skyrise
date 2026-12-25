class_name MobyChaseDayThree
extends MobyChaseDay
## "Gold-beaten out to ages." Sharks at the oars, a hawk at the flag. He rises out of a
## swelling sea, the line snaps in the empty air, and he turns on the ship. Then the
## vortex, silence, the coffin, and at last the Rachel.

const ROW := ["ahab_teeth", "ahab_forehead", "ahab_alive"]

var _from := Vector3.ZERO
var _thrown := false
var _passes := 0
var _bailed := 0
var _middle := Vector3.ZERO
var _round := 0.0
var _coffin: MeshInstance3D
var _rainbow: MeshInstance3D
var _bubble: MeshInstance3D
var _lights: Array[MeshInstance3D] = []
var _hawk_way := 0.0
var _struck := false


func beats() -> Array[StringName]:
	return [&"row", &"swell", &"rises", &"near", &"dart", &"turns", &"strikes", &"vortex", &"silence", &"coffin", &"float", &"rachel"]


func stroke_seconds() -> float:
	return 1.85


func peaks() -> bool:
	return h.beat not in [&"row", &"near"]


func tossing() -> float:
	return 0.5 if h.beat == &"vortex" else 0.42


func sea_loudness() -> float:
	return {&"silence": 0.0, &"swell": 0.35, &"coffin": 0.15, &"float": 0.5, &"rachel": 0.5}.get(h.beat, 1.0)


func begin() -> void:
	_passes = 0
	_bailed = 0
	_struck = false
	_thrown = false
	h.world.set_weather(&"mist")
	h.world.set_weather(&"third", 5.0)
	h.world.birds.visible = false
	h.ship_at = Vector3(-75, 0, -95)
	h.ship_yaw = -1.1
	h.him = Vector3(20, MobyChaseHunt.RISE, -230)
	h.hawk.visible = true
	_hawk_way = 0.0
	h.go(&"row")


func clean_up() -> void:
	for node: Variant in [_coffin, _rainbow, _bubble]:
		if is_instance_valid(node):
			(node as Node).queue_free()
	_coffin = null
	_rainbow = null
	_bubble = null
	for lamp: MeshInstance3D in _lights:
		lamp.queue_free()
	_lights.clear()


func enter_row() -> void:
	h.hint("Space: pull.   A and D: steer for his spout.   Ignore the sharks.")


func run_row(delta: float) -> void:
	h.swim(delta, 1.6, 0.25 * sin(h.t * 0.1), 0.06)
	h.level_him(delta)
	h.ship_at += Basis(Vector3.UP, h.ship_yaw) * Vector3.FORWARD * 1.6 * delta
	_hawk(delta)
	_sharks(delta, smoothstep(2.0, 7.0, h.t))
	rows(h.him, 4.6, delta)
	if h.t > 5.0:
		h.patter(ROW, 5.0)
	if h.t > 15.0 and h.t - delta <= 15.0:
		h.say("starbuck_hawk", true)
		h.hint("Look off the port bow. A hawk has the ship’s flag.")
	if h.t > 36.0:
		h.go(&"swell")


## The hawk circles the main truck, then "tears the vane" and soars away with it.
func _hawk(delta: float) -> void:
	var truck := h.ship.transform * Vector3(0, 31.5, 1.6)
	var s := h.t - 13.0 if h.beat == &"row" else 99.0
	_hawk_way += delta * 0.9
	var place := truck + Vector3(cos(_hawk_way) * 9.0, 4.0 + sin(_hawk_way * 0.7) * 2.0, sin(_hawk_way) * 9.0)
	if s > 0.0 and s < 5.0:
		place = place.lerp(truck + Vector3(0.4, 0.3, 0.6), smoothstep(0.0, 2.2, s))
	elif s >= 5.0:
		if h.flag.visible:
			h.flag.visible = false
			h.sound("hawk", truck, 4.0)
		place = truck + Vector3((s - 5.0) * 7.0, (s - 5.0) * 4.0 + 1.0, (s - 5.0) * -3.0)
	var facing := Basis(Vector3.UP, -_hawk_way + PI if s < 5.0 else -1.9)
	h.hawk.multimesh.set_instance_transform(0, Transform3D(facing.scaled(Vector3.ONE * 2.6), place))
	h.hawk.multimesh.set_instance_custom_data(0, Color(0.15 + 0.7 * sin(h.world.clock * (11.0 if s > 0.0 else 4.0)), 0, 0, 0))
	h.hawk.visible = s < 30.0


## They keep beside the boat and bite the blades "every time they dipped in the water".
func _sharks(delta: float, near: float) -> void:
	for i: int in h.sharks.size():
		var shark := h.sharks[i]
		shark.visible = near > 0.02
		var side := -1.0 if i % 2 else 1.0 # As the oars
		var along := -2.6 + i * 0.95 + 0.7 * sin(h.world.clock * 0.6 + i * 2.0)
		var out := 3.6 + 0.7 * sin(h.world.clock * 0.47 + i * 1.3) + (1.0 - near) * 14.0
		var p := h.at + h.right() * side * out - h.ahead() * along
		var bite := 0.0
		if h.rowing and i < 5:
			bite = smoothstep(0.02, 0.12, h.stroke_phase()) * (1.0 - smoothstep(0.2, 0.36, h.stroke_phase())) * (1.0 if (i + int(h.t / stroke_seconds())) % 3 == 0 else 0.0)
			var blade := h.rig.transform * h.rig.blade(i)
			p = p.lerp(Vector3(blade.x, 0, blade.z) - h.ahead() * 1.1, bite * 0.8)
			if bite > 0.9 and fmod(h.t, 0.2) < delta:
				h.sound("bite", blade, -2.0)
				h.world.spray.throw(6, blade, Vector3.ONE * 0.2, Vector3.UP * 1.8, 0.8, 0.5, 0.7, 0.8, 2)
		var up := h.world.height(p.x, p.z) - 0.36 + bite * 0.36
		shark.transform = Transform3D(Basis.from_euler(Vector3(0.45 * bite, h.yaw + side * 0.12 + 0.12 * sin(h.world.clock + i), side * -0.3 * bite)), Vector3(p.x, up, p.z))
		(shark.material_override as ShaderMaterial).set_shader_parameter(&"swim", h.world.clock * (5.0 + i * 0.3) + 0.01)


func enter_swell() -> void:
	h.rowing = false
	h.hint("Ship oars and keep quiet.")
	h.sound("rumble")
	_from = h.at + h.ahead() * 27.0 + h.right() * 7.0
	h.him = _from
	h.him.y = -45.0
	h.him_breathes = false


func run_swell(delta: float) -> void:
	# "Suddenly the waters around them slowly swelled in broad circles"
	h.speed = move_toward(h.speed, 0.3, delta * 0.8)
	h.turn = lerpf(h.turn, clampf(-h.off_course(_from), -0.3, 0.3), delta)
	_sharks(delta, 1.0 - smoothstep(0.0, 4.0, h.t))
	_hawk(delta)
	var s := h.t / 8.0
	h.world.swells[0] = Vector4(_from.x, _from.z, lerpf(26.0, 9.0, s), 1.5 * smoothstep(0.1, 1.0, s))
	h.world.swells[1] = Vector4(_from.x, _from.z, lerpf(40.0, 22.0, s), -0.6 * smoothstep(0.0, 0.6, s))
	if h.t > 8.0:
		h.go(&"rises")


func enter_rises() -> void:
	h.hint("")
	h.him_yaw = h.yaw + 1.25
	_from -= h.his_ahead() * 8.0
	h.sound("breach_out", h.him, 8.0)
	_rainbow = _make_rainbow()
	h.world.add_child(_rainbow)


func run_rises(delta: float) -> void:
	var s := h.t / 5.2
	h.speed = move_toward(h.speed, 0.0, delta)
	h.world.swells[0].w = 1.5 * (1.0 - smoothstep(0.0, 0.5, s))
	h.world.swells[1].w = -0.6 * (1.0 - smoothstep(0.0, 0.5, s))
	if s <= 1.0:
		leap(s, _from, 8.0, -1.9, 20.0)
		h.whale.swim(delta, 0.4)
		if s > 0.1 and s - delta / 5.2 <= 0.1:
			h.burst(h.him, 2.0)
		if s < 0.85: # "Shrouded in a thin drooping veil of mist"
			h.world.spray.throw(2, h.him + Vector3.UP * 1.5, Vector3(3.0, 2.0, 5.0), Vector3.UP * 0.6, 0.8, 3.4, 2.4, 0.42, 0, 0.35)
		if s > 0.88 and s - delta / 5.2 <= 0.88:
			h.burst(h.him, 2.6)
			h.sound("breach_fall", h.him, 10.0)
	else:
		h.him.y = lerpf(h.him.y, MobyChaseHunt.RISE, delta * 0.8)
		h.him_pitch = lerpf(h.him_pitch, 0.0, delta)
		h.him_roll = lerp_angle(h.him_roll, 0.0, delta)
	_show_rainbow(smoothstep(0.25, 0.7, s) * (1.0 - smoothstep(1.2, 1.9, s)))
	if h.t > 10.5:
		h.go(&"near")


func enter_near() -> void:
	if is_instance_valid(_rainbow):
		_rainbow.queue_free()
		_rainbow = null
	h.him_breathes = true
	h.him_roll = 0.0
	h.him_pitch = 0.0
	h.him = h.at + h.ahead() * 46.0 + h.right() * 4.0
	h.him.y = -4.0
	h.him_yaw = h.yaw
	h.say("ahab_give_way", true)
	h.hint("Space: pull! Lay her along his side.")


func run_near(delta: float) -> void:
	h.swim(delta, 2.3, h.him_yaw + 0.05, 0.05)
	h.level_him(delta)
	_sharks(delta, smoothstep(0.0, 5.0, h.t))
	rows(h.him - h.his_right() * 7.0 - h.his_ahead() * 4.0, 5.6, delta)
	_mist(delta)
	if h.him.distance_to(h.at) < 17.0 or h.t > 24.0:
		h.go(&"dart")


## "The smoky mountain mist, which, thrown off from the whale's spout, curled round his great, Monadnock hump"
func _mist(delta: float) -> void:
	if fmod(h.t, 0.3) < delta:
		h.world.spray.throw(1, h.whale.point(Vector3(0, 2.6, 2.0)), Vector3(3.5, 0.8, 6.0), h.his_ahead() * 1.6, 0.4, 3.6, 4.0, 0.3, 0, -0.02, 1.8)


func enter_dart() -> void:
	h.rowing = false
	h.forward_wanted = 1.0
	h.take_iron()
	_passes = 0
	h.hint("To the bow.   Hold Space, then let go: dart it at the hump.")


func run_dart(delta: float) -> void:
	h.swim(delta, 1.9, h.him_yaw)
	h.level_him(delta)
	_mist(delta)
	_sharks(delta, 1.0 - smoothstep(0.0, 3.0, h.t))
	var bow_to_hump := h.him - h.his_right() * 8.2 + h.his_ahead() * -1.0
	h.keep_by(bow_to_hump, h.him_yaw - 0.5, 0.9, delta)
	if h.forward > 0.9:
		h.aim_iron(delta)
	if h.iron_flies and h.iron_meets_him(0.6):
		_it_draws()
	elif h.t > 24.0 and not h.iron_flies:
		_it_draws()


func missed() -> void:
	if h.beat == &"dart":
		_passes += 1
		h.irons_left = 1
		h.take_iron()


func _it_draws() -> void:
	h.iron_flies = false
	h.iron.visible = false
	h.sound("thud", h.him, 2.0)
	h.fast = true
	h.jolt = 1.0
	h.go(&"turns")


func enter_turns() -> void:
	# "Take new turns with the line, and hold it so"
	h.hint("Hold Space: hold the line!")
	h.sound("line_out")
	_from = h.at
	# The ship has come up to leeward of the boat.
	h.ship_yaw = h.yaw + PI * 0.5 + 0.35
	h.ship_at = h.at + h.ahead() * 98.0 - h.right() * 28.0


func run_turns(delta: float) -> void:
	var s := h.t
	if s < 3.4:
		h.swim(delta, 7.0, h.yaw + 0.05, 0.4)
		h.level_him(delta, -0.8)
		h.speed = move_toward(h.speed, 3.0, delta * 2.0)
		h.rig.run_line(delta, 9.0, 1.0)
		h.loudness[&"line"] = 0.9
	else:
		if s - delta < 3.4:
			h.fast = false
			h.rig.outboard.visible = false
			h.loudness[&"line"] = 0.0
			h.sound("snap")
			h.say("ahab_breaks", true)
			h.jolt = 1.4
			h.hint("")
			h.forward_wanted = 0.25
		h.speed = move_toward(h.speed, 0.6, delta)
		# "The whale wheeled round to present his blank forehead at bay"
		if s < 13.0:
			var to := h.at - h.him
			h.swim(delta, 2.2 * smoothstep(17.0, 20.0, to.length()), atan2(-to.x, -to.z), 0.75)
			h.level_him(delta, -0.55)
			h.him_pitch = lerpf(h.him_pitch, 0.10, delta)
		else:
			if s - delta < 13.0:
				h.say("ahab_ship", true)
			var to := h.ship_at - h.him
			h.swim(delta, 9.0, atan2(-to.x, -to.z), 0.9)
			h.level_him(delta, -0.5)
	h.turn = lerpf(h.turn, clampf(-h.off_course(h.ship_at if s > 12.0 else h.him) * 0.7, -0.35, 0.35), delta * 1.5)
	if h.him.distance_to(h.ship_at) < 17.0 or s > 30.0:
		h.go(&"strikes")


func enter_strikes() -> void:
	# "The solid white buttress of his forehead smote the ship's starboard bow"
	h.sound("ship_struck", h.ship_at, 12.0)
	h.burst(h.him + h.his_ahead() * 8.0, 1.8)
	h.him_breathes = false
	h.hint("The boat is stove.   Space: bail!")
	h.sound("wood_break", Vector3.INF, -4.0)
	_from = h.him


func run_strikes(delta: float) -> void:
	var s := h.t
	h.him.y -= delta * 2.5
	h.him += h.his_ahead() * delta * 3.0
	var shock := exp(-s * 1.1)
	h.ship_tilt = Vector3(-0.30 * smoothstep(1.0, 16.0, s), 0, 0.05 * shock * sin(s * 13.0) + 0.24 * smoothstep(2.0, 16.0, s))
	h.ship_down = 9.0 * smoothstep(2.0, 16.0, s)
	h.speed = move_toward(h.speed, 0.4, delta)
	h.turn = lerpf(h.turn, clampf(-h.off_course(h.ship_at) * 0.6, -0.3, 0.3), delta)
	h.rig.water = minf(h.rig.water + delta * 0.075, 0.95)
	if h.pressed:
		_bailed += 1
		h.rig.water -= 0.05
		h.sound("bail", Vector3.INF, -3.0)
		h.world.spray.throw(9, h.rig.transform * Vector3(-1.0, 0.7, 1.6), Vector3.ONE * 0.15, -h.right() * 3.0 + Vector3.UP * 2.0, 0.5, 0.6, 0.9, 0.9, 2)
	if s > 4.0 and s - delta <= 4.0:
		h.forward_wanted = 0.0
	if fmod(s, 1.4) < delta and s < 15.0:
		h.burst(h.ship.transform * Vector3(signf(sin(s * 7.0)) * 4.0, 3.0, -8.0), 0.7)
	if s > 7.0 and s - delta <= 7.0:
		h.say("ship_where", true)
	if s > 15.0:
		h.go(&"vortex")


func enter_vortex() -> void:
	h.hint("Hold Space: hold on.")
	h.whale.visible = false
	h.him.y = -90.0
	h.him_breathes = false
	_middle = h.at.lerp(h.ship_at, 0.40)
	_round = atan2(h.at.z - _middle.z, h.at.x - _middle.x)
	_from = h.at
	h.hawk.visible = true
	h.flag.visible = true # Tashtego has nailed up another
	_strewn = false

var _strewn := false


func run_vortex(delta: float) -> void:
	# "Spinning, animate and inanimate, all round and round in one vortex"
	var s := h.t
	var grows := smoothstep(0.0, 9.0, s)
	var closes := smoothstep(23.0, 27.0, s)
	var away := (_from - _middle).length()
	h.world.whirl = Vector4(_middle.x, _middle.z, lerpf(20.0, 34.0, grows), 7.5 * grows * (1.0 - closes))
	h.loudness[&"vortex"] = grows * (1.0 - closes)
	# The ship goes down in the middle of it, masts last.
	h.ship_at = h.ship_at.lerp(Vector3(_middle.x, 0, _middle.z), 1.0 - exp(-0.35 * delta))
	h.ship_tilt = Vector3(-0.30 * (1.0 - smoothstep(4.0, 14.0, s)), 0, 0.24 * (1.0 - 0.7 * smoothstep(4.0, 14.0, s)))
	h.ship_yaw += delta * 0.5 * grows
	h.ship_down = 9.0 + 31.0 * smoothstep(0.0, 21.0, s)
	var truck := h.ship.transform * Vector3(0, 30.4, 1.6)
	h.hawk.multimesh.set_instance_transform(0, Transform3D(Basis.from_euler(Vector3(0.9, s * 0.6, 0)).scaled(Vector3.ONE * 2.4), truck))
	h.hawk.multimesh.set_instance_custom_data(0, Color(0.6 + 0.6 * sin(s * 14.0), 0.35, 0, 0))
	if s > 17.0 and s - delta <= 17.0:
		h.sound("hawk", truck, 6.0, 0.9)
	# Round goes the boat, nearer and lower.
	var radius := lerpf(away, 10.5, smoothstep(0.0, 21.0, s))
	_round += delta * lerpf(0.05, 0.85, grows) * (1.0 - 0.8 * closes)
	var place := _middle + Vector3(cos(_round) * radius, 0, sin(_round) * radius)
	h.keep_by(place, -_round + PI - 0.85 * grows, 2.0, delta) # Her head toward the middle
	h.heel = lerpf(h.heel, -0.26 * grows * (1.0 - closes), delta)
	h.world.hull_speed = 4.0 * grows
	h.rig.water = 0.75 - 0.3 * grows if not _strewn else 0.0
	if fmod(s, 0.16) < delta:
		var a := h.world.clock * 7.0
		h.world.spray.throw(2, _middle + Vector3(cos(a), 0, sin(a)) * 7.0 + Vector3.DOWN * 3.0, Vector3(3, 0.5, 3), Vector3(-sin(a), 0.7, cos(a)) * 3.0, 0.8, 1.6, 1.8, 0.4 * grows * (1.0 - closes), 0)
	if s > 20.0 and not _strewn:
		_strewn = true
		h.sound("wood_break", Vector3.INF, 4.0, 0.85)
		h.jolt = 2.0
		h.rig.break_up()
		_strew(h.at, 5.0)
	if s > 24.5 and s - delta <= 24.5:
		h.say("shroud", true)
	if s > 28.5:
		h.go(&"silence")


func _strew(around: Vector3, wide: float) -> void:
	for i: int in 9:
		var id: String = ["Oar", "PlankA", "PlankB", "Oar", "PlankA", "PlankB", "Piggin", "PlankA", "Oar"][i]
		var piece := MobyChaseWorld.piece(id, h, h.rig.look)
		var a := i * 2.4
		piece.position = around + Vector3(cos(a), 0, sin(a)) * wide * (0.4 + 0.12 * i)
		piece.set_meta(&"yaw", a * 1.7)
		piece.set_meta(&"spin", 0.1)
		piece.set_meta(&"length", 1.2 if id != "Oar" else 2.6)
		h.drift.append(piece)


func enter_silence() -> void:
	# "It had subsided to a creamy pool"
	h.rig.visible = false
	h.rig.steering.visible = false
	h.ship.visible = false
	h.hawk.visible = false
	h.heel = 0.0
	h.world.whirl.w = 0.0
	h.loudness[&"vortex"] = 0.0
	h.world.set_weather(&"dirge", 26.0)
	_middle = Vector3(_middle.x, 0, _middle.z)
	h.adrift = _middle + Vector3(7.5, 0.42, 0)
	h.hint("")
	for i: int in 6:
		h.world.foam(_middle + Vector3(cos(i * 1.05), 0, sin(i * 1.05)) * 4.0, 5.5, 0.55, 30.0)
	_bubble = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	_bubble.mesh = ball
	var black := StandardMaterial3D.new()
	black.albedo_color = Color("050708")
	black.roughness = 0.05
	black.metallic_specular = 0.8
	_bubble.material_override = black
	h.add_child(_bubble)
	_round = 0.0


func run_silence(delta: float) -> void:
	# "Round and round, then, and ever contracting towards the button-like black bubble"
	h.speed = 0.0
	h.turn = 0.0
	var s := h.t
	_round += delta * lerpf(0.30, 0.10, s / 13.0)
	var radius := lerpf(8.5, 4.6, smoothstep(0.0, 12.0, s))
	h.adrift = _middle + Vector3(cos(_round) * radius, 0.42, sin(_round) * radius)
	h.adrift_yaw = PI / 2.0 - _round
	_clear_way()
	var big := smoothstep(2.0, 11.0, s)
	_bubble.position = _middle + Vector3.UP * (h.world.height(_middle.x, _middle.z) - 0.62 + 0.42 * big)
	_bubble.scale = Vector3(0.9, 0.62, 0.9) * lerpf(0.55, 1.15, big) * (1.0 + 0.02 * sin(s * 5.0))
	if s > 13.0:
		h.go(&"coffin")


func enter_coffin() -> void:
	_bubble.queue_free()
	_bubble = null
	h.sound("bubble", _middle, 6.0)
	h.burst(_middle, 0.75)
	var look := MobyChaseWorld.wood(0.8)
	look.set_shader_parameter(&"tint", Color(3.0, 2.6, 2.3)) # The sun is behind it.
	_coffin = MobyChaseWorld.piece("Coffin", h, look)
	_from = _middle


## Keeps the wreckage out of the player's face.
func _clear_way() -> void:
	for piece: Node3D in h.drift:
		var off := Vector3(piece.position.x - h.adrift.x, 0, piece.position.z - h.adrift.z)
		if off.length() < 3.6:
			piece.position += off.normalized() * (3.6 - off.length())


func run_coffin(delta: float) -> void:
	_clear_way()
	# "The coffin life-buoy shot lengthwise from the sea, fell over, and floated by my side"
	var s := h.t
	var place := _middle.lerp(Vector3(h.adrift.x, 0, h.adrift.z), smoothstep(3.0, 9.0, s) * 0.62)
	var up := h.world.height(place.x, place.z)
	if s < 2.3:
		var k := s / 2.3
		var y := -1.0 + 4.0 * k * (1.0 - k) * 3.1
		_coffin.transform = Transform3D(Basis.from_euler(Vector3(lerpf(1.5, 0.05, smoothstep(0.35, 1.0, k)), h.adrift_yaw + 0.9, 0.2 * sin(k * 3.0))), Vector3(place.x, up + y, place.z))
		if fmod(s, 0.1) < delta:
			h.world.spray.throw(3, _coffin.position, Vector3.ONE * 0.5, Vector3.DOWN * 0.5, 0.6, 0.4, 0.8, 0.8, 2)
	else:
		if s - delta < 2.3:
			h.sound("splash", place, 2.0)
			h.burst(place, 0.4)
		var floats := h.world.afloat(place, h.adrift_yaw + 0.9 + 0.1 * (s - 2.3), 2.0, 0.3)
		floats.origin.y += 0.06 + 0.16 * exp(-(s - 2.3)) * sin((s - 2.3) * 5.0)
		_coffin.transform = floats
	if s > 6.0 and s - delta <= 6.0:
		h.hint("Space: take hold of it.")
	if s > 7.0 and (h.pressed or s > 16.0):
		h.sound("climb")
		h.go(&"float")


func enter_float() -> void:
	h.hint("")
	_round = h.adrift_yaw
	_from = Vector3(_coffin.position.x, 0, _coffin.position.z)
	h.adrift = _from + Basis(Vector3.UP, _round) * Vector3(0, 0, 0.95) + Vector3.UP * 0.78
	h.say("epilogue_drama")
	h.world.set_weather(&"dirge", 4.0)


func run_float(delta: float) -> void:
	var s := h.t
	_ride_coffin()
	# "The unharming sharks, they glided by as if with padlocks on their mouths"
	for i: int in 4:
		var shark := h.sharks[i]
		var along := lerpf(-26.0, 30.0, clampf((s - 4.0 - i * 2.6) / 22.0, 0.0, 1.0))
		shark.visible = s > 4.0
		var side := 1.0 if i % 2 else -1.0
		var p := _from + Basis(Vector3.UP, _round) * Vector3(side * (3.2 + i * 0.5), 0, along)
		shark.transform = Transform3D(Basis(Vector3.UP, _round + PI), Vector3(p.x, h.world.height(p.x, p.z) - 0.40, p.z))
		(shark.material_override as ShaderMaterial).set_shader_parameter(&"swim", s * 2.6 + i)
	h.patter(["epilogue_buoyed", "epilogue_sharks"], 3.0)
	if s > 13.0 and s - delta <= 13.0:
		h.world.set_weather(&"night", 14.0)
	if s > 27.0:
		h.go(&"rachel")


func _ride_coffin() -> void:
	var floats := h.world.afloat(_from, _round, 2.0, 0.35)
	floats.origin.y += 0.04
	_coffin.transform = floats


func enter_rachel() -> void:
	for shark: MeshInstance3D in h.sharks:
		shark.visible = false
	h.ship.mesh = MobyChaseWorld.shape("Rachel")
	h.ship.visible = true
	h.flag.visible = false
	h.ship_tilt = Vector3.ZERO
	h.ship_down = 0.0
	h.sound("bell_far", h.adrift + Basis(Vector3.UP, _round) * Vector3(-10, 0, -60), 6.0)
	for at_: Vector3 in [Vector3(-3.2, 6.4, -13.5), Vector3(3.2, 6.4, -13.5), Vector3(0, 6.8, 16.0), Vector3(0.6, 14.5, 0.8), Vector3(0, 7.9, -23.0)]:
		var lamp := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.24
		ball.height = 0.48
		lamp.mesh = ball
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = Color(2.4, 1.25, 0.42)
		glow.disable_fog = true
		lamp.material_override = glow
		lamp.position = at_
		h.ship.add_child(lamp)
		_lights.append(lamp)
		lamp.add_child(_halo())
	h._ship_look.set_shader_parameter(&"glow", 0.03)


## The glow around a lantern in the damp air.
static func _halo() -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 5.5
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1.0, 0.55, 0.2, 0.75), Color(0.9, 0.42, 0.14, 0.16), Color(0, 0, 0, 0)])
	fade.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	var round_ := GradientTexture2D.new()
	round_.gradient = fade
	round_.fill = GradientTexture2D.FILL_RADIAL
	round_.fill_from = Vector2(0.5, 0.5)
	round_.fill_to = Vector2(1.0, 0.5)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.disable_fog = true
	glow.albedo_texture = round_
	quad.material = glow
	var halo := MeshInstance3D.new()
	halo.mesh = quad
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return halo


func run_rachel(delta: float) -> void:
	# "A sail drew near, nearer, and picked me up at last"
	var s := h.t
	_ride_coffin()
	var near := 1.0 - pow(1.0 - clampf(s / 24.0, 0.0, 1.0), 1.7)
	var way := Basis(Vector3.UP, _round)
	h.ship_at = _from + way * Vector3(lerpf(-60.0, -9.0, near), 0, lerpf(-300.0, -34.0, near))
	h.ship_yaw = _round + PI - 0.34 + 0.1 * sin(s * 0.2)
	if s > 2.0 and s - delta <= 2.0:
		h.say("epilogue_rachel")
	if s > 16.0 and s - delta <= 16.0:
		h.sound("bell_far", h.ship_at, 8.0)
		h.say("hail", true)
	if s > 23.0 and s - delta <= 23.0:
		h.world.set_weather(&"mist", 4.0)
	if s > 27.5:
		h.day_done.emit(3)
		h.over.emit()


func pilot(t: float) -> void:
	match h.beat:
		&"dart":
			h.held = t > 4.0 and fmod(t, 4.0) < 1.6
		&"turns", &"vortex":
			h.held = true
		&"strikes":
			h.pressed = fmod(t, 0.8) < 0.05
		&"coffin":
			h.pressed = t > 8.0


## A bow in the spray: a flat ring, clear at both edges.
func _make_rainbow() -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	const N := 48
	for i: int in N + 1:
		var a := lerpf(-0.12, PI + 0.12, float(i) / N)
		for r: float in [0.0, 1.0]:
			tool.set_uv(Vector2(float(i) / N, r))
			tool.add_vertex(Vector3(cos(a), sin(a), 0) * lerpf(17.5, 21.0, r))
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/moby/chase_rainbow.gdshader")
	look.render_priority = 1
	node.material_override = look
	node.position = Vector3(_from.x, -3.0, _from.z) + h.ahead() * 14.0
	node.basis = Basis(Vector3.UP, h.yaw + 0.1)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _show_rainbow(bright: float) -> void:
	if is_instance_valid(_rainbow):
		(_rainbow.material_override as ShaderMaterial).set_shader_parameter(&"bright", bright)
