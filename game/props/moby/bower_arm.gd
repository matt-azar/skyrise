extends Prop
## A right arm of pasted paper on a stand, half as large again as life. Whatever
## the rod finds is written on it, "as in my wild wanderings at that period,
## there was no other secure way of preserving such valuable statistics".

const HIGH := 1.0
const LINES := 4

var _sheet: SubViewport
var _column: Array[Label] = []


func _ready() -> void:
	var lying := pivot(Vector3(-0.58, HIGH, 0))
	lying.rotation.x = 0.35 # Turned toward the reader
	_sheet = SubViewport.new()
	_sheet.size = Vector2i(1280, 768)
	_sheet.disable_3d = true
	add_child(_sheet)
	var paper := ColorRect.new()
	paper.color = Color("d6c39a")
	paper.size = _sheet.size
	_sheet.add_child(paper)
	var seams := RandomNumberGenerator.new()
	seams.seed = 7
	for i: int in 26: # Strips of an old shipping list
		var strip := ColorRect.new()
		strip.color = Color("d6c39a").lerp(Color("a88f60") if i % 2 else Color("e8dcb8"), seams.randf_range(0.10, 0.35))
		strip.size = Vector2(seams.randf_range(120, 330), seams.randf_range(60, 130))
		strip.position = Vector2(seams.randf_range(-60, 1200), seams.randf_range(-30, 740))
		strip.rotation = seams.randf_range(-0.2, 0.2)
		paper.add_child(strip)
	for i: int in 3:
		var label := Label.new()
		label.position = Vector2([40, 470, 850][i], [262, 262, 276][i])
		label.add_theme_constant_override("line_spacing", -8)
		Lettering.apply(label, "hand", 52 if i < 2 else 44, Color("22344a"))
		paper.add_child(label)
		_column.append(label)
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = _sheet.get_texture()
	skin.roughness = 0.9
	skin.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	MobyBower.add(self, "green/arm", skin, Vector3.ZERO, lying)
	MobyBower.add(self, "green/hand", MobyBower.timber(0.04), Vector3.ZERO, lying)
	handle("Read the arm", Vector3(1.3, 0.24, 0.3), Vector3(0.05, HIGH, 0), _read)
	var measures := MobyBowerMeasures.of(self)
	if measures != null:
		measures.taken.connect(func(_id: String) -> void: _write.call_deferred())
	FloorManager.when_complete(_write)


func _write() -> void:
	var measures := MobyBowerMeasures.of(self)
	var texts: Array[PackedStringArray] = [PackedStringArray(), PackedStringArray(), PackedStringArray()]
	if measures != null:
		for i: int in measures.found.size():
			texts[mini(i / LINES, 2)].append(MobyBowerMeasures.PLACES[measures.found[i]][2])
	for i: int in 3:
		_column[i].text = "\n".join(texts[i])
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE


func _read(_player: Player) -> void:
	sound("page", Vector3(0, HIGH, 0), -14.0, 0.8)
	var measures := MobyBowerMeasures.of(self)
	var count := measures.found.size() if measures != null else 0
	if count == 0:
		Captions.say(self, "A paper arm, blank from shoulder to wrist. It is waiting for figures.", 4.0)
	elif count < MobyBowerMeasures.PLACES.size():
		Captions.say(self, "%d of %d figures. “I did not trouble myself with the odd inches”" % [count, MobyBowerMeasures.PLACES.size()], 4.5)
	else:
		Captions.say(self, "All ten. The rest is to “remain a blank page for a poem I was then composing”.", 6.0)
