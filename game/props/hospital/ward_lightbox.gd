extends Prop
## The ward's small light box, for looking at X-rays without walking to the film room.
## The origin is on the wall, at the middle of the panel.

const PANEL := Vector2(0.4, 0.48)

var film := "" ## The patient whose film hangs here.
var is_lit := false

var _panel: MeshInstance3D
var _paint: StandardMaterial3D
var _sheet: MeshInstance3D
var _held: Held
var _switch: Interactable
var _clip: Interactable
var _holding := ""


func _ready() -> void:
	remember()
	_paint = StandardMaterial3D.new()
	_paint.albedo_color = Color("dfe6e8")
	_paint.roughness = 0.4
	_paint.emission_enabled = true
	_paint.emission = Color("eaf3ff")
	_paint.emission_energy_multiplier = 0.0
	var quad := QuadMesh.new()
	quad.size = PANEL
	quad.material = _paint
	_panel = part(quad, Vector3(0, 0, 0.081))
	_sheet = MeshInstance3D.new()
	var paper := QuadMesh.new()
	paper.size = Vector2(0.34, 0.425)
	_sheet.mesh = paper
	_sheet.position = Vector3(0, 0.005, 0.086)
	add_child(_sheet)
	_sheet.hide()
	_switch = handle("", Vector3(0.1, 0.1, 0.08), Vector3(0.17, -0.285, 0.09), func(_player: Player) -> void:
		sound("switch", Vector3(0.17, -0.28, 0.08), -12.0)
		_light(not is_lit))
	_clip = handle("", Vector3(0.42, 0.5, 0.05), Vector3(0, 0, 0.09), _on_clip)
	_light(false)
	_show()
	FloorManager.when_complete(func() -> void:
		var ward := HospitalWard.of(self)
		if ward != null:
			ward.carrying.connect(func(id: String) -> void:
				_holding = id
				_show()))


func capture() -> Variant:
	return {"film": film, "lit": is_lit}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	_hang(String(saved.get("film", "")))
	_light(bool(saved.get("lit", false)))
	_show()


func _light(now: bool) -> void:
	is_lit = now
	_paint.emission_energy_multiplier = 1.1 if now else 0.0
	_switch.prompt = "Turn off the light box" if now else "Turn on the light box"
	if _sheet.material_override != null:
		(_sheet.material_override as StandardMaterial3D).emission_energy_multiplier = 1.4 if now else 0.05


func _show() -> void:
	var bringing := _holding.begins_with("hospital_film:")
	_clip.prompt = "Hang the X-ray" if bringing else "Take down the X-ray" if not film.is_empty() else ""
	HotelParts.allow(_clip, bringing or not film.is_empty())


func _on_clip(player: Player) -> void:
	sound("moby_town_paper", Vector3.ZERO, -12.0, 0.8)
	var was := film
	if _holding.begins_with("hospital_film:"):
		var coming := _holding.get_slice(":", 1)
		Hands.of(player).discard()
		_hang(coming)
		_light(true)
		var name_of := String(Hospital.patient(coming).get("name", "Somebody"))
		Captions.say(self, "%s, from the inside. %s" % [name_of, HospitalWard.about(coming).get("film", "Everything is where it should be.")], 5.0)
	else:
		_hang("")
	if not was.is_empty():
		Hands.of(player).take(HospitalThings.make("hospital_film:" + was))
	_show()


func _hang(who: String) -> void:
	film = who
	_sheet.visible = not who.is_empty()
	if who.is_empty():
		return
	var paint := StandardMaterial3D.new()
	paint.roughness = 0.25
	var picture := _picture(who)
	paint.albedo_texture = picture
	paint.albedo_color = Color(0.3, 0.3, 0.32)
	paint.emission_enabled = true
	paint.emission_texture = picture
	paint.emission_energy_multiplier = 1.4 if is_lit else 0.05
	_sheet.material_override = paint


## The film the X-ray room makes, if it is there, or a plain one drawn here.
func _picture(who: String) -> Texture2D:
	var id := String(Hospital.patient(who).get("film", who))
	for path: String in ["res://art/textures/hospital_xray/%s.png", "res://art/textures/hospital_xray/%s.jpg", "res://art/textures/hospital_xray_%s.png", "res://art/textures/hospital_xray_%s.jpg"]:
		for name_of: String in [who, id]:
			if ResourceLoader.exists(path % name_of):
				return load(path % name_of) as Texture2D
	var image := Image.create(68, 85, false, Image.FORMAT_RGB8)
	for y: int in 85:
		for x: int in 68:
			var at := Vector2((x - 33.5) / 34.0, (y - 42.0) / 42.0)
			var spine := exp(-pow(at.x / 0.07, 2.0)) * (0.55 + 0.25 * sin(y * 0.9))
			var ribs := 0.32 * exp(-pow((fposmod(at.y * 5.0 + absf(at.x) * 1.8, 1.0) - 0.5) / 0.16, 2.0)) * smoothstep(0.85, 0.6, absf(at.x)) * smoothstep(0.75, 0.55, absf(at.y))
			var shade := clampf(0.06 + spine + ribs, 0.0, 1.0)
			image.set_pixel(x, y, Color(shade * 0.9, shade * 0.95, shade))
	return ImageTexture.create_from_image(image)
