class_name LabTalksGlass
extends Prop
## The one-way glass. The interview room (+Z) sees a dark, shining sheet, and the
## observers see through it. When the interview lamp is out it gives a little. There
## is a blind on the observers' side.

const GROUP := &"lab_talks_glass"
const MIDDLE := Vector3(0, 1.575, 0)
const SIZE := Vector2(2.6, 1.15)
const BLIND := Vector3(0, 2.23, -0.12)

var is_down := false

var _sheet: MeshInstance3D
var _dark: StandardMaterial3D
var _thin: StandardMaterial3D
var _blind: MeshInstance3D
var _bar: Node3D
var _pull: Interactable
var _knocks := 0


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	_dark = _tint(1.0)
	_thin = _tint(0.62)
	var quad := QuadMesh.new()
	quad.size = SIZE
	quad.material = _dark
	_sheet = part(quad, MIDDLE + Vector3(0, 0, 0.034))
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var frame: Array = []
	for side: float in [-1.0, 1.0]:
		frame.append([LabTalksKit.box(Vector3(SIZE.x + 0.12, 0.05, 0.03), LabTalksKit.ALUMINUM), MIDDLE + Vector3(0, side * (SIZE.y / 2.0 + 0.02), 0.082)])
		frame.append([LabTalksKit.box(Vector3(0.05, SIZE.y, 0.03), LabTalksKit.ALUMINUM), MIDDLE + Vector3(side * (SIZE.x / 2.0 + 0.025), 0, 0.082)])
		for i: int in 6:
			frame.append([LabTalksKit.pipe(0.012, 0.004, LabTalksKit.STEEL, 8), LabTalksKit.at((i - 2.5) * 0.48, MIDDLE.y + side * (SIZE.y / 2.0 + 0.02), 0.099, Vector3(PI / 2.0, 0, 0))])
	# The blind's roller and brackets.
	frame.append([LabTalksKit.pipe(0.05, SIZE.x + 0.06, "#cfc6ac r0.8", 14), LabTalksKit.at(0, BLIND.y, BLIND.z, Vector3(0, 0, PI / 2.0))])
	for side: float in [-1.0, 1.0]:
		frame.append([LabTalksKit.box(Vector3(0.012, 0.07, 0.06), LabTalksKit.STEEL), BLIND + Vector3(side * (SIZE.x / 2.0 + 0.04), 0, 0.02)])
	part(LabTalksKit.join(frame), Vector3.ZERO).visibility_range_end = 0.0
	_blind = box(Vector3(SIZE.x, 1.0, 0.002), BLIND, "#c9bf9f r0.9")
	_bar = pivot(BLIND)
	part(LabTalksKit.join([[LabTalksKit.soft(Vector3(SIZE.x, 0.028, 0.016), 0.006, LabTalksKit.SAND), Vector3.ZERO], [LabTalksKit.pipe(0.002, 0.16, "#8d8570 r0.9", 5), Vector3(0, -0.09, -0.006)],
		[LabTalksKit.lathe([[0.012, -0.012], [0.018, -0.012], [0.018, 0.012], [0.012, 0.012], [0.012, -0.012]], LabTalksKit.IVORY, 12), Vector3(0, -0.18, -0.006)]]), Vector3.ZERO, _bar).visibility_range_end = 0.0
	_pull = handle("", Vector3(0.3, 0.24, 0.1), Vector3(0, -0.12, -0.03), func(_player: Player) -> void: draw_blind(not is_down), _bar)
	handle("Knock on the glass", Vector3(SIZE.x, SIZE.y * 0.75, 0.05), MIDDLE + Vector3(0, -0.12, 0.08), func(_player: Player) -> void: knock(1.0))
	handle("Knock on the glass", Vector3(SIZE.x, SIZE.y * 0.55, 0.03), MIDDLE + Vector3(0, -0.05, -0.075), func(_player: Player) -> void: knock(-1.0))
	_draw(1.0 if is_down else 0.0)
	FloorManager.when_complete(func() -> void:
		var pendant := get_tree().get_first_node_in_group(LabTalksPendant.GROUP) as LabTalksPendant
		if pendant != null:
			pendant.changed.connect(_on_lamp)
			_on_lamp(pendant.lit))


func capture() -> Variant:
	return {"down": is_down, "knocks": _knocks}


func restore(state: Variant) -> void:
	is_down = bool(state.get("down", false))
	_knocks = int(state.get("knocks", 0))
	_draw(1.0 if is_down else 0.0)


func draw_blind(now: bool) -> void:
	is_down = now
	sound("lab_talks_blind", BLIND, -8.0, 1.0 if now else 1.25)
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(_draw, 0.0 if now else 1.0, 1.0 if now else 0.0, 0.7)


func _draw(down: float) -> void:
	var long := lerpf(0.05, 1.26, down)
	_blind.scale.y = long
	_blind.position.y = BLIND.y - long / 2.0
	_bar.position.y = BLIND.y - long
	_pull.prompt = "Raise the blind" if is_down else "Pull down the blind"


## Somebody knocks from one side, 1 for the interview room. Now and then, after a
## while, somebody knocks back.
func knock(side: float) -> void:
	_knocks += 1
	sound("lab_talks_knock", MIDDLE + Vector3(0, 0, side * 0.1), -4.0)
	if _knocks % 3 != 2:
		return
	await get_tree().create_timer(2.6, false).timeout
	sound("lab_talks_knock", MIDDLE + Vector3(0.6, 0.1, -side * 0.4), -9.0, 0.9)
	Captions.say(self, "(Somebody knocks back.)", 2.5)


func _tint(alpha: float) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = Color(0.02, 0.024, 0.027, alpha)
	made.roughness = 0.07
	made.metallic_specular = 0.8
	if alpha < 1.0:
		made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return made


func _on_lamp(lit: bool) -> void:
	(_sheet.mesh as QuadMesh).material = _dark if lit else _thin
