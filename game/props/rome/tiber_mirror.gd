class_name RomeTiberMirror
extends Prop
## A bronze mirror, too dim to show a face. "I, your glass, / Will modestly discover to
## yourself / That of yourself which you yet know not of." Rubbed bright, it shows a name.
## It clouds over again when nobody is looking.

const GROUP := &"rome_tiber_mirror"
const FACE := preload("res://game/props/rome/tiber_mirror.gdshader")
const RUBS := 3

@export var secret := "BRVTVS"

var rubs := 0

var _bright: ShaderMaterial
var _name: Label3D
var _handle: Interactable
var _voice: Voice
var _tween: Tween
var _shine := 0.0
var _turn := 0


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_bright = ShaderMaterial.new()
	_bright.shader = FACE
	# A round face, cut from many corners.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.BACK)
	for i: int in 48:
		for corner: Vector2 in [Vector2.ZERO, Vector2.from_angle(-TAU * (i + 1) / 48.0), Vector2.from_angle(-TAU * i / 48.0)]:
			tool.set_uv(Vector2(corner.x, -corner.y) * 0.5 + Vector2(0.5, 0.5))
			tool.add_vertex(Vector3(corner.x, corner.y, 0) * 0.36)
	tool.set_material(_bright)
	part(tool.commit(), Vector3(0, 1.45, 0.042))
	_name = words(secret, 0.13, Vector3(0, 1.45, 0.046), Color("ffdc9a"), "serif_bold")
	_name.shaded = false
	_voice = Voice.add_to(self, Vector3(0, 1.5, 0.3))
	_handle = handle("Rub the bronze with your sleeve", Vector3(0.75, 0.8, 0.25), Vector3(0, 1.45, 0.08), _rub)
	_show(0.0)
	remember()


func _rub(_player: Player) -> void:
	_turn += 1
	sound("rome_tiber_rub", Vector3(0, 1.45, 0.1), -6.0, randf_range(0.9, 1.1))
	if rubs >= RUBS:
		return
	rubs += 1
	_glide(rubs / float(RUBS), 0.6)
	if rubs == RUBS:
		var both := get_tree().get_nodes_in_group(GROUP).all(func(mirror: RomeTiberMirror) -> bool: return mirror.rubs >= RUBS)
		_voice.speak("rome_tiber/" + ("names" if both else "glass"))
		var rome := Rome.of(self)
		if rome != null:
			rome.tell(&"mirror", {"name": secret})
			var mine := _turn
			await get_tree().create_timer(40.0, false).timeout
			if is_inside_tree() and mine == _turn:
				rome.when_unseen(self, Vector3(0, 1.45, 0), _cloud)


func _cloud() -> void:
	rubs = 0
	_show(0.0)


func _glide(to: float, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_show, _shine, to, seconds)


func _show(shine: float) -> void:
	_shine = shine
	_handle.enabled = rubs < RUBS
	_bright.set_shader_parameter(&"polish", shine)
	_name.modulate.a = smoothstep(0.55, 1.0, shine) * 0.85


func capture() -> Dictionary:
	return {"rubs": rubs}


func restore(state: Dictionary) -> void:
	rubs = clampi(int(state.get("rubs", rubs)), 0, RUBS)
	_show(rubs / float(RUBS))
