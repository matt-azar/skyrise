extends Prop
## The glass of Exhibit 9, grown over. A magnet scraper wipes it clear, and
## between visits a little grows back. The handprint is on the other side.
##
## The origin is on the ground under the middle of the glass, facing out.

const ALGAE := preload("res://game/props/aquarium/keepers_algae.gdshader")
const PICTURE := preload("res://art/textures/aq_algae/algae.png")
const HAND := preload("res://art/textures/aq_algae/hand.png")
const SIZE := Vector2(6.2, 2.4)
const SILL := 0.5
const DOTS := 50.0 # For each meter.
const WIDE := 310
const HIGH := 120
const BLADE := 4.6 # Half as wide as the scraper, in dots.
## The first pass leaves this much of what was there.
const SMEAR := 34
const REST := Vector3(2.86, 1.42, 0.07)
const HOOK := Vector3(2.86, 2.94, 0.19)
const HAND_AT := Vector2(-0.95, 0.12)
const HAND_SIZE := 0.24
const GLASS_Z := 0.02
const CLEAN := 0.9

@export var tank_id := "nine"

var _mask := PackedByteArray()
var _left := 0 # The sum of the mask.
var _picture: ImageTexture
var _paint: ShaderMaterial
var _station: PropStation
var _scraper: Node3D
var _cord: MeshInstance3D
var _goal := Vector2.ZERO
var _at := Vector2.ZERO
var _turned := 0.0
var _squeak: AudioStreamPlayer3D
var _changed := false
var _said_hand := false
var _was_clean := false
var _tank: Tank


func _ready() -> void:
	remember()
	_mask.resize(WIDE * HIGH)
	_mask.fill(255)
	_left = WIDE * HIGH * 255
	_picture = ImageTexture.create_from_image(_image())
	_paint = ShaderMaterial.new()
	_paint.shader = ALGAE
	for pair: Array in [[&"algae", PICTURE], [&"mask", _picture], [&"hand", HAND], [&"size", SIZE], [&"hand_at", Vector2(HAND_AT.x, -HAND_AT.y)], [&"hand_size", HAND_SIZE]]:
		_paint.set_shader_parameter(pair[0], pair[1])
	var quad := QuadMesh.new()
	quad.size = SIZE
	quad.material = _paint
	var glass := part(quad, Vector3(0, SILL + SIZE.y / 2.0, GLASS_Z))
	glass.name = "Algae"
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_make_scraper()
	_squeak = loop("loop_aquarium_squeak", Vector3.ZERO, -80.0, 10.0)
	_station = station("Scrape the glass", "Move the mouse to scrape", Vector3(SIZE.x, SIZE.y, 0.06), Vector3(0, SILL + SIZE.y / 2.0, 0.05), Vector3(0, 1.66, 1.75), Vector3(0, 1.64, 0))
	_station.name = "Scraper"
	_station.wants_mouse = true
	_station.began.connect(_start)
	_station.finished.connect(_stop)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			_point_at((event as InputEventMouseMotion).position))


func _make_scraper() -> void:
	_scraper = pivot(REST)
	part(KeepersKit.join([
		[Blocks.rounded_mesh(Vector3(0.18, 0.075, 0.03), 0.012, "#15181a r0.4"), Vector3(0, 0, -0.022)],
		[Blocks.rounded_mesh(Vector3(0.19, 0.012, 0.02), 0.003, "chrome"), Vector3(0, 0.043, -0.032)],
		[Blocks.rounded_mesh(Vector3(0.15, 0.05, 0.014), 0.006, "aq_brass"), Vector3(0, 0, -0.004)],
		[KeepersKit.tube([Vector3(-0.055, 0, 0), Vector3(-0.05, 0, 0.032), Vector3(-0.025, 0, 0.044), Vector3(0.025, 0, 0.044), Vector3(0.05, 0, 0.032), Vector3(0.055, 0, 0)], 0.0095, "#2c5a50 r0.35", 10), Vector3.ZERO],
	]), Vector3.ZERO, _scraper)
	# One thin bar, stretched to wherever the scraper is.
	_cord = part(Blocks.cylinder_mesh(Vector3(0.007, 1, 0.007), "#c9bfa2 r0.9"), Vector3.ZERO)
	_hang_cord()


func _start() -> void:
	_at = Vector2(_scraper.position.x, _scraper.position.y)
	_goal = _at
	_station.aim(global_transform * _view_from(_at.x))


func _stop() -> void:
	_squeak.stop()
	if is_inside_tree():
		_station.prompt = "Scrape the glass" if amount_clean() < CLEAN else "Polish the glass"
		create_tween().tween_property(_scraper, "transform", Transform3D(Basis.IDENTITY, REST), 0.7).set_trans(Tween.TRANS_SINE)


func _view_from(x: float) -> Transform3D:
	var eye := Vector3(clampf(x, -1.75, 1.75), 1.68, 1.55)
	return Transform3D(Basis.looking_at(Vector3(0, -0.02, -1)), eye)


func _point_at(at: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	var plane := Plane(global_basis.z.normalized(), to_global(Vector3(0, 0, GLASS_Z)))
	var hit: Variant = plane.intersects_ray(camera.project_ray_origin(at), camera.project_ray_normal(at))
	if hit != null:
		var here := to_local(hit)
		_goal = Vector2(here.x, here.y).clamp(Vector2(-SIZE.x / 2.0 + 0.05, SILL + 0.05), Vector2(SIZE.x / 2.0 - 0.05, SILL + SIZE.y - 0.05))


func _process(delta: float) -> void:
	if KeepersKit.near(self, 14.0):
		_light()
	if not _station.in_use():
		if _scraper.position != REST:
			_hang_cord()
		return
	_goal += Vector2(_station.stick().x, -_station.stick().y) * delta * 1.6
	_goal = _goal.clamp(Vector2(-SIZE.x / 2.0 + 0.05, SILL + 0.05), Vector2(SIZE.x / 2.0 - 0.05, SILL + SIZE.y - 0.05))
	var before := _at
	_at = _at.lerp(_goal, 1.0 - exp(-14.0 * delta)) # It drags a little.
	var step := _at - before
	var speed := step.length() / maxf(delta, 0.001)
	if step.length() > 0.0008:
		_turned = lerp_angle(_turned, _nearest_turn(step.angle() - PI / 2.0), 1.0 - exp(-9.0 * delta))
	_scraper.transform = Transform3D(Basis(Vector3.BACK, _turned), Vector3(_at.x, _at.y, GLASS_Z + 0.04))
	_hang_cord()
	var wiped := scrape(before, _at)
	if speed > 0.12:
		if not _squeak.playing:
			_squeak.play(randf() * 1.2)
		_squeak.position = _scraper.position
		_squeak.volume_db = move_toward(_squeak.volume_db, lerpf(-26.0, -15.0, clampf(speed / 2.5, 0.0, 1.0)) - (0.0 if wiped > 0 else 5.0), delta * 160.0)
		_squeak.pitch_scale = lerpf(0.72, 1.15, clampf(speed / 3.0, 0.0, 1.0))
	else:
		_squeak.volume_db = move_toward(_squeak.volume_db, -80.0, delta * 240.0)
	_station.aim(_station.view.global_transform.interpolate_with(global_transform * _view_from(_at.x), 1.0 - exp(-2.2 * delta)))
	if _changed:
		_changed = false
		_picture.update(_image())
	_notice()


## The blade has two edges, so it never needs more than a quarter turn.
func _nearest_turn(angle: float) -> float:
	return _turned + wrapf(angle - _turned + PI / 2.0, 0.0, PI) - PI / 2.0


## Wipes from one place to another, in meters on the glass from the prop's
## origin. Returns how much came off.
func scrape(from: Vector2, to: Vector2) -> int:
	var a := _dot(from)
	var b := _dot(to)
	var steps := maxi(ceili(a.distance_to(b) / 1.5), 1)
	var before := _left
	for i: int in steps:
		_stamp(a.lerp(b, float(i + 1) / steps))
	if before != _left:
		_changed = true
	return before - _left


func amount_clean() -> float:
	return 1.0 - float(_left) / (WIDE * HIGH * 255)


func _dot(at: Vector2) -> Vector2:
	return Vector2(at.x + SIZE.x / 2.0, SILL + SIZE.y - at.y) * DOTS


func _stamp(middle: Vector2) -> void:
	for y: int in range(maxi(floori(middle.y - BLADE), 0), mini(ceili(middle.y + BLADE) + 1, HIGH)):
		for x: int in range(maxi(floori(middle.x - BLADE), 0), mini(ceili(middle.x + BLADE) + 1, WIDE)):
			var out := BLADE - Vector2(x, y).distance_to(middle)
			if out <= 0.0:
				continue
			var index := y * WIDE + x
			var was := _mask[index]
			if was == 0:
				continue
			var now := maxi(mini(was, SMEAR) - (9 if was <= SMEAR else 0), 0)
			if out < 1.6: # A soft edge.
				now = mini(was, maxi(now, int(lerpf(255.0, now, out / 1.6))))
			_mask[index] = now
			_left -= was - now


func _notice() -> void:
	if not _said_hand:
		var middle := _dot(HAND_AT + Vector2(0, SILL + SIZE.y / 2.0))
		if _at.distance_to(HAND_AT + Vector2(0, SILL + SIZE.y / 2.0)) < 0.14 and _mask[int(middle.y) * WIDE + int(middle.x)] < SMEAR:
			_said_hand = true
			Captions.say(self, "That one is on the inside.")
			fact("aquarium_handprint")
	if not _was_clean and amount_clean() > CLEAN:
		_was_clean = true
		sound("right", _scraper.position, -10.0)
		Captions.say(self, "Clear. The other side was clean already.")
		fact("aquarium_nine_clean")


func _hang_cord() -> void:
	var top := HOOK
	var low := _scraper.position + _scraper.basis * Vector3(0, 0.03, 0.01)
	var way := low - top
	_cord.transform = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())).scaled_local(Vector3(1, way.length(), 1)), (top + low) / 2.0)


func _light() -> void:
	if _tank == null or not is_instance_valid(_tank):
		_tank = Tank.find(self, tank_id)
		return
	var facts: Dictionary = _tank.facts
	var look: Array = Tank.LOOKS[_tank.lights]
	_paint.set_shader_parameter(&"light", Color(String(facts.light)) * (look[0] as Color))
	_paint.set_shader_parameter(&"light_power", 0.75 * _tank.brightness + 0.02)


func _image() -> Image:
	return Image.create_from_data(WIDE, HIGH, false, Image.FORMAT_L8, _mask)


# --- Remembering ---

func capture() -> Variant:
	return {"mask": Marshalls.raw_to_base64(_mask.compress(FileAccess.COMPRESSION_ZSTD)), "hand": _said_hand}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	var mask := Marshalls.base64_to_raw(String(saved.get("mask", ""))).decompress(WIDE * HIGH, FileAccess.COMPRESSION_ZSTD)
	if mask.size() != WIDE * HIGH:
		return
	_mask = mask
	_said_hand = bool(saved.get("hand", false))
	_grow_back()
	_was_clean = amount_clean() > CLEAN
	_picture.update(_image())


## Algae comes back in soft patches, and first along the edges.
func _grow_back() -> void:
	_left = 0
	for y: int in HIGH:
		for x: int in WIDE:
			var index := y * WIDE + x
			if _mask[index] < 255:
				var patch := sin(x * 0.11 + sin(y * 0.09) * 2.0) * sin(y * 0.13 + sin(x * 0.05) * 1.7)
				var rim := maxf(1.0 - minf(minf(x, WIDE - x), minf(y, HIGH - y)) / 9.0, 0.0)
				_mask[index] = mini(_mask[index] + int(70.0 * maxf(patch - 0.35, 0.0) + 90.0 * rim), 255)
			_left += _mask[index]
