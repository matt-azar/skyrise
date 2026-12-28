extends Prop
## A small hand press. The player sets four lines of a playbill, pulls the bar, and gets
## it, wet. The last bills dry on a string above, and can be taken.

const S := "rome_tiring_"
const HINT := "[W] [S]  Line      [A] [D]  Other words      [Space]  Pull the bar      [Esc]  Leave"
const PAPER := Vector2(0.3, 0.4385)
const KEPT := 3

var chosen: Array[int] = [0, 0, 0, 0]
var line := 0
var printed: Array = [] # The last bills, newest first, each four numbers.

var _station: PropStation
var _bar: Node3D
var _platen: Node3D
var _bed: Node3D
var _views: Array[SubViewport] = []
var _bills: Array[RomeTiringBill] = []
var _hung: Array[MeshInstance3D] = []
var _take: Array[Interactable] = []
var _busy := false


func _ready() -> void:
	for i: int in KEPT + 1: # The one on the press, and those on the string.
		var view := SubViewport.new()
		view.size = RomeTiringBill.SIZE
		view.disable_3d = true
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		SecondView.start_dark(view)
		add_child(view)
		var bill := RomeTiringBill.new()
		view.add_child(bill)
		_views.append(view)
		_bills.append(bill)
	_bed = pivot(Vector3(0, 0.9, 0.0))
	part(RomeTiringShapes.joined([[RomeTiringShapes.block(0.44, 0.04, 0.6), Vector3(0, 0, 0), "#4a2f1c"], [RomeTiringShapes.block(0.38, 0.012, 0.52), Vector3(0, 0.024, 0), "#6d6a62"]]), Vector3.ZERO, _bed)
	var form := _sheet(0)
	form.rotation.x = -PI / 2.0
	form.position = Vector3(0, 0.0325, 0)
	form.reparent(_bed, false)
	_bed.position.z = 0.42
	_platen = pivot(Vector3(0, 1.2, 0))
	part(RomeTiringShapes.joined([[RomeTiringShapes.block(0.4, 0.05, 0.5), Vector3.ZERO, "#5f3a20"], [RomeTiringShapes.rod(0.045, 0.34), Vector3(0, 0.19, 0), "#8d8a80"], [RomeTiringShapes.block(0.14, 0.09, 0.14), Vector3(0, 0.07, 0), "#34322f"]]), Vector3.ZERO, _platen)
	_bar = pivot(Vector3(0, 1.4, 0))
	part(RomeTiringShapes.joined([[RomeTiringShapes.rod(0.014, 0.6, 0.018), RomeTiringShapes.at(0.3, 0, 0.0, Vector3(0, 0, 90)), "#8d8a80"], [RomeTiringShapes.rod(0.024, 0.18, 0.028), RomeTiringShapes.at(0.6, 0, 0, Vector3(0, 0, 90)), "#5a3418"]]), Vector3.ZERO, _bar)
	_bar.rotation.y = 0.55
	for i: int in KEPT:
		var hung := _sheet(i + 1)
		hung.position = Vector3((i - 1) * 0.38, 2.12, 0.18)
		hung.rotation = Vector3(-0.04, 0, 0.02 * (i - 1))
		_hung.append(hung)
		part(RomeTiringShapes.joined([[RomeTiringShapes.block(0.014, 0.05, 0.02), Vector3.ZERO, "#b08a58"]]), hung.position + Vector3(0, PAPER.y / 2.0, 0.0))
		_take.append(handle("Take the playbill", Vector3(PAPER.x, PAPER.y, 0.05), hung.position, func(player: Player) -> void: _give(player, i)))
	_station = station("Print a playbill", HINT, Vector3(0.8, 0.8, 0.7), Vector3(0, 1.2, 0.1), Vector3(0.0, 1.75, 1.05), Vector3(0, 0.98, 0.42))
	_station.field_of_view = 56.0
	_station.pressed.connect(_press)
	_station.began.connect(func() -> void: _compose(line))
	_station.finished.connect(func() -> void: _compose(-1))
	remember()
	_compose(-1)
	_show()


func _sheet(which: int) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = PAPER
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = _views[which].get_texture()
	paper.emission_enabled = true
	paper.emission_texture = paper.albedo_texture
	paper.emission_energy_multiplier = 0.14
	paper.roughness = 0.9
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	quad.material = paper
	return part(quad, Vector3.ZERO)


func capture() -> Dictionary:
	return {"chosen": chosen, "printed": printed}


func restore(state: Dictionary) -> void:
	chosen = _numbers(state.get("chosen", chosen))
	printed = []
	for bill: Array in state.get("printed", []):
		printed.append(_numbers(bill))
	_compose(-1)
	_show()


static func _numbers(from: Array) -> Array[int]:
	var out: Array[int] = []
	for i: int in 4:
		out.append(clampi(int(from[i]), 0, RomeTiringBill.LINES[i].size() - 1))
	return out


func _draw_bill(which: int, bill: Array, lit := -1) -> void:
	_bills[which].show_bill(bill, lit)
	_views[which].render_target_update_mode = SubViewport.UPDATE_ONCE


func _compose(lit: int) -> void:
	_draw_bill(0, chosen, lit if lit >= 0 else 9)


func _show() -> void:
	for i: int in KEPT:
		var there := i < printed.size()
		_hung[i].visible = there
		_take[i].enabled = there
		_take[i].collision_layer = Interactable.LAYER if there else 0
		if there:
			_draw_bill(i + 1, printed[i])


func _press(event: InputEvent) -> void:
	if _busy or event.is_echo():
		return
	if event.is_action_pressed(&"forward") or event.is_action_pressed(&"back"):
		line = posmod(line + (1 if event.is_action_pressed(&"back") else -1), 4)
		sound(S + "tick", _bed.position, -14.0)
		_compose(line)
		Captions.say(self, RomeTiringBill.PARTS[line], 1.5)
	elif event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
		chosen[line] = posmod(chosen[line] + (1 if event.is_action_pressed(&"right") else -1), RomeTiringBill.LINES[line].size())
		sound(S + "tick", _bed.position, -10.0, 1.2)
		_compose(line)
	elif event.is_action_pressed(&"fire"):
		pull()


func pull() -> void:
	if _busy:
		return
	_busy = true
	var tween := create_tween()
	tween.tween_callback(func() -> void: sound(S + "ink", _bed.position, -8.0))
	tween.tween_interval(0.35)
	tween.tween_property(_bed, "position:z", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void: sound(S + "press", Vector3(0, 1.3, 0), -2.0))
	tween.tween_property(_bar, "rotation:y", -0.75, 0.6).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(_platen, "position:y", 0.966, 0.6).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(0.35)
	tween.tween_property(_bar, "rotation:y", 0.55, 0.5).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(_platen, "position:y", 1.2, 0.5).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_bed, "position:z", 0.42, 0.45).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(_printed)


func _printed() -> void:
	_busy = false
	printed.push_front(chosen.duplicate())
	if printed.size() > KEPT:
		printed.resize(KEPT)
	_show()
	sound("page", _hung[0].position, -6.0)
	fact("playbill")
	Captions.say(self, "“%s, the %s.” It hangs up to dry." % [String(RomeTiringBill.LINES[0][chosen[0]]).capitalize(), RomeTiringBill.LINES[1][chosen[1]]], 3.5)


func _give(player: Player, which: int) -> void:
	var bill: Array = printed[which]
	printed.remove_at(which)
	var held := Held.new(&"rome_playbill", "Playbill", Vector3(0.3, 0.01, 0.42))
	var view := SubViewport.new()
	view.size = RomeTiringBill.SIZE
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	held.add_child(view)
	var page := RomeTiringBill.new()
	view.add_child(page)
	page.show_bill(bill)
	var quad := QuadMesh.new()
	quad.size = PAPER * 0.8
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = view.get_texture()
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = paper
	var body := MeshInstance3D.new()
	body.mesh = quad
	body.rotation.x = -PI / 2.0
	body.position.y = 0.004
	held.add_child(body)
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.35), Vector3(0.2, -0.12, -0.5))
	held.verb = "Read it aloud"
	held.on_use = func(by: Player) -> void:
		Captions.say(by, "%s, the %s,\n%s. %s." % [RomeTiringBill.LINES[0][bill[0]], RomeTiringBill.LINES[1][bill[1]], RomeTiringBill.LINES[2][bill[2]], RomeTiringBill.LINES[3][bill[3]]], 5.0)
	sound("page", _hung[which].position, -8.0)
	Hands.of(player).take(held)
	_show()
