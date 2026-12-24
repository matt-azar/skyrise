class_name HotelDarkroom
extends HotelStory
## Miss Vance's darkroom. Every negative is real: a picture taken through the
## camera she lends you, or one of a place where you stood a little while ago,
## taken after you had gone.

const SHOT := Vector2i(400, 300)
const TRAYS: Array[Vector3] = [Vector3(-0.12, 0.9, 0.06), Vector3(0.24, 0.9, 0.06), Vector3(0.6, 0.9, 0.06)]
const KEEP_PRINTS := 6
const KEEP_FILM := 6
const KEEP_SPOTS := 16
const ROCK_SECONDS := 7.0
const ROCK_HINT := "[Space]  Rock the tray      [D]  Next tray"
const GROUP := &"hotel_darkroom"

## Where the player has stood: {"at": [x, y, z], "place": "bar"}, in the hotel's own space.
var spots: Array = []

var _station: PropStation
var _paper: Node3D
var _white: StandardMaterial3D
var _image: StandardMaterial3D
var _line: Node3D
var _beam: OmniLight3D
var _latent: Image
var _caption := ""
var _tray := -1
var _bath := 0.0
var _busy := false
var _slosh := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	lamp(Vector3(0.1, 1.9, 0.5), Color("ff2a14"), 1.2, 2.5)
	_beam = lamp(Vector3(-0.5, 1.15, 0.05), Color("fff2d8"), 0.0, 1.2)
	_paper = pivot(TRAYS[0])
	_white = StandardMaterial3D.new()
	_white.albedo_color = Color("efe9da")
	_white.roughness = 0.4
	sheet(Vector2(0.24, 0.18), _white, Vector3.ZERO, _paper).rotation.x = -PI / 2.0
	_image = StandardMaterial3D.new()
	_image.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_image.roughness = 0.4
	sheet(Vector2(0.224, 0.168), _image, Vector3(0, 0.001, 0), _paper).rotation.x = -PI / 2.0
	_paper.hide()
	_line = pivot(Vector3(0, 1.68, -0.16))
	_station = station("Develop a print", ROCK_HINT, Vector3(1.4, 0.3, 0.46), Vector3(0.05, 1.0, 0.05), Vector3(0.15, 1.5, 0.42), Vector3(0.18, 0.9, 0.05))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"right"):
			_next_tray())
	_station.began.connect(func() -> void:
		if _tray < 0:
			_expose())
	set_process(false)
	begin_story()
	var walker := Timer.new()
	walker.wait_time = 3.0
	walker.autostart = true
	walker.timeout.connect(_notice_player)
	add_child(walker)


func _show_kept() -> void:
	spots = kept.get("spots", [])
	_hang_prints()


func capture() -> Variant:
	kept["spots"] = spots
	return kept


## How many pictures are waiting on film.
func film() -> Array:
	return kept.get_or_add("film", [])


# --- Taking pictures


## Remembers where the player stands still in the hotel, for later.
func _notice_player() -> void:
	var hotel := Hotel.of(self)
	var who := player()
	if hotel == null or who == null or not who.is_on_floor() or who.velocity.length() > 1.0:
		return
	var home := hotel.get_parent() as Node3D
	var at := home.to_local(who.global_position)
	var place := hotel.player_place()
	if place.is_empty() or place == "room_" + number:
		return
	for spot: Dictionary in spots:
		if Vector3(spot.at[0], spot.at[1], spot.at[2]).distance_to(at) < 3.5:
			return
	spots.append({"at": [at.x, at.y, at.z], "place": place})
	if spots.size() > KEEP_SPOTS:
		spots.pop_front()


## A picture of what a lens at `eye` sees now, or null without a screen.
func take_picture(eye: Transform3D) -> Image:
	var film_plate := SubViewport.new()
	film_plate.size = SHOT
	film_plate.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(film_plate)
	var lens := Camera3D.new()
	lens.fov = 58
	film_plate.add_child(lens)
	lens.global_transform = eye
	lens.make_current()
	await get_tree().process_frame
	await get_tree().process_frame
	var shot := film_plate.get_texture().get_image()
	film_plate.queue_free()
	if shot == null or shot.is_empty():
		return null
	shot.convert(Image.FORMAT_L8) # Black and white film.
	shot.convert(Image.FORMAT_RGB8)
	shot.adjust_bcs(1.35, 1.2, 0.0)
	return shot


## Called by her camera. It keeps the picture until somebody develops it.
func add_negative(shot: Image, words_on_it: String) -> void:
	film().append({"caption": words_on_it, "picture": _pack(shot)})
	while film().size() > KEEP_FILM:
		film().pop_front()


## Where somebody with a camera could have stood to look at a spot.
func _view_of(spot: Dictionary) -> Transform3D:
	var home := Hotel.of(self).get_parent() as Node3D
	var feet := home.to_global(Vector3(spot.at[0], spot.at[1], spot.at[2]))
	var chest := feet + Vector3.UP * 1.25
	var best := chest + Vector3(0, 0.4, 0.6)
	var longest := 0.0
	var space := get_world_3d().direct_space_state
	for i: int in 12:
		var way := Vector3(cos(TAU * i / 12.0), 0.17, sin(TAU * i / 12.0)).normalized()
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(chest, chest + way * 4.2, 1))
		var clear := 3.9 if hit.is_empty() else chest.distance_to(hit.position) - 0.35
		if clear > longest:
			longest = clear
			best = chest + way * clear
	return Transform3D(Basis.IDENTITY, best).looking_at(feet + Vector3.UP * 0.95)


func _place_name(place: String) -> String:
	if place.begins_with("room_"):
		return "Room " + place.trim_prefix("room_")
	return {"hall": "The hall", "gallery": "Mezzanine", "gallery_24": "Gallery, 24", "gallery_25": "Gallery, 25", "exchange": "Telephones"}.get(place,
			place.trim_prefix("s0_").trim_prefix("s1_").trim_prefix("s2_").trim_prefix("s3_").capitalize())


# --- Developing


func _expose() -> void:
	_busy = true
	_caption = ""
	_latent = null
	if not film().is_empty():
		var negative: Dictionary = film().pop_front()
		_caption = negative.caption
		_latent = _unpack(negative.picture)
	elif not spots.is_empty() and Hotel.of(self) != null:
		var spot: Dictionary = spots.pop_front()
		_caption = _place_name(spot.place) + ", just after"
		_latent = await take_picture(_view_of(spot))
	else: # Nowhere else has been left empty yet, except here.
		_caption = "Room 2403, now"
		var eye := global_transform * Vector3(1.0, 1.95, 1.1)
		_latent = await take_picture(Transform3D(Basis.IDENTITY, eye).looking_at(to_global(Vector3(-0.1, 1.0, 0.2))))
	_beam.light_energy = 1.6
	sound("switch", Vector3(-0.5, 1.1, 0), -14.0)
	await pause(0.7)
	_beam.light_energy = 0.0
	sound("switch", Vector3(-0.5, 1.1, 0), -16.0, 0.8)
	_image.albedo_texture = ImageTexture.create_from_image(_latent) if _latent != null else null
	_bath = 0.0
	_show_bath()
	_tray = 0
	_paper.position = TRAYS[0] + Vector3(-0.3, 0.18, 0)
	_paper.show()
	create_tween().tween_property(_paper, "position", TRAYS[0], 0.6).set_trans(Tween.TRANS_SINE)
	sound("hotel_slosh", TRAYS[0], -14.0)
	_busy = false
	set_process(true)
	Captions.say(self, "A blank sheet goes into the first tray.")


func _process(delta: float) -> void:
	if _tray != 0:
		set_process(false)
		return
	if not _station.is_held():
		_paper.rotation.z = lerpf(_paper.rotation.z, 0.0, 6.0 * delta)
		return
	var before := _bath
	_bath += delta / ROCK_SECONDS
	_slosh -= delta
	_paper.rotation.z = sin(Time.get_ticks_msec() * 0.0045) * 0.05
	if _slosh <= 0.0:
		_slosh = 1.4
		sound("hotel_slosh", TRAYS[0], -16.0, randf_range(0.9, 1.1))
	_show_bath()
	if before < 1.0 and _bath >= 1.0:
		Captions.say(self, "There it is. Next tray, before it goes too dark.")
	elif before < 1.6 and _bath >= 1.6:
		Captions.say(self, "Black. She keeps the black ones too.")


## The picture comes up out of the white, then darkens if it is left in.
func _show_bath() -> void:
	var over := clampf((_bath - 1.05) / 0.55, 0.0, 1.0)
	var tone := 1.0 - over * 0.97
	_image.albedo_color = Color(tone, tone, tone, smoothstep(0.12, 1.0, _bath))


func _next_tray() -> void:
	if _busy or _tray < 0:
		return
	if _tray == 0 and _bath < 0.35:
		Captions.say(self, "Nothing has come up yet. Rock the tray.")
		return
	_busy = true
	_tray += 1
	if _tray < TRAYS.size():
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(_paper, "position", (_paper.position + TRAYS[_tray]) / 2.0 + Vector3.UP * 0.14, 0.35)
		tween.tween_property(_paper, "position", TRAYS[_tray], 0.35)
		await tween.finished
		sound("hotel_slosh", TRAYS[_tray], -16.0, 1.2)
		Captions.say(self, "Stop bath." if _tray == 1 else "Fixer. It will stay this way now.")
	else:
		var prints: Array = kept.get_or_add("prints", [])
		if _latent != null:
			var tone := _image.albedo_color.r
			var pale := _image.albedo_color.a
			_latent.adjust_bcs(tone, 1.0, 1.0)
			if pale < 0.95:
				_fade_to_white(_latent, pale)
		prints.append({"caption": _caption, "picture": _pack(_latent)})
		while prints.size() > KEEP_PRINTS:
			prints.pop_front()
		_paper.hide()
		_tray = -1
		_hang_prints()
		tally("developed")
		Facts.put("hotel.developed")
		sound("click", Vector3(0, 1.7, 0), -14.0, 1.4)
		_station.leave()
		Captions.say(self, "%s. Nobody is in it." % _caption if count("developed") < 3 else _caption + ".", 4.0)
	_busy = false


func _fade_to_white(shot: Image, pale: float) -> void:
	var paper := Color("efe9da")
	shot.resize(SHOT.x / 2, SHOT.y / 2)
	for y: int in shot.get_height():
		for x: int in shot.get_width():
			shot.set_pixel(x, y, paper.lerp(shot.get_pixel(x, y), pale))


func _hang_prints() -> void:
	for old: Node in _line.get_children():
		old.queue_free()
	var prints: Array = kept.get("prints", [])
	for i: int in prints.size():
		var entry: Dictionary = prints[i]
		var home := pivot(Vector3(-0.6 + i * 0.245, -0.012 * (1.0 - pow((i - 2.5) / 2.5, 2.0)), 0), _line)
		home.rotation = Vector3(0, 0, [0.02, -0.03, 0.01, 0.03, -0.02, 0.015][i % 6])
		box(Vector3(0.012, 0.04, 0.012), Vector3(0, -0.005, 0.004), "hotel_walnut", home)
		sheet(Vector2(0.23, 0.2), _white, Vector3(0, -0.11, 0), home)
		var shot := _unpack(entry.picture)
		if shot != null:
			var face := StandardMaterial3D.new()
			face.albedo_texture = ImageTexture.create_from_image(shot)
			face.roughness = 0.4
			sheet(Vector2(0.212, 0.159), face, Vector3(0, -0.097, 0.001), home)
		words(entry.caption, 0.017, Vector3(0, -0.193, 0.002), Color("26304a"), "hand", home)
		handle("Look at the print", Vector3(0.22, 0.2, 0.03), Vector3(0, -0.11, 0), func(by: Player) -> void: _hold_print(by, entry), home)


## A copy to carry about, to compare with the place itself.
func _hold_print(by: Player, entry: Dictionary) -> void:
	var held := Held.new(&"photograph", "Photograph", Vector3(0.2, 0.004, 0.17))
	var page := pivot(Vector3.ZERO, held)
	page.rotation.x = -PI / 2.0
	sheet(Vector2(0.23, 0.2), _white, Vector3(0, 0, 0.002), page)
	var shot := _unpack(entry.picture)
	if shot != null:
		var face := StandardMaterial3D.new()
		face.albedo_texture = ImageTexture.create_from_image(shot)
		face.emission_enabled = true
		face.emission_texture = face.albedo_texture
		face.emission_energy_multiplier = 0.2
		sheet(Vector2(0.212, 0.159), face, Vector3(0, 0.013, 0.003), page)
	words(entry.caption, 0.017, Vector3(0, -0.083, 0.003), Color("26304a"), "hand", page)
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.25), Vector3(0.17, -0.13, -0.42))
	sound("page", Vector3(0, 1.6, 0), -12.0)
	Hands.of(by).take(held)


static func _pack(shot: Image) -> String:
	return Marshalls.raw_to_base64(shot.save_jpg_to_buffer(0.62)) if shot != null else ""


static func _unpack(packed: String) -> Image:
	if packed.is_empty():
		return null
	var shot := Image.new()
	return shot if shot.load_jpg_from_buffer(Marshalls.base64_to_raw(packed)) == OK else null
