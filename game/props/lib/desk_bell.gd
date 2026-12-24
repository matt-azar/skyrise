class_name LibDeskBell
extends LibDeskProp
## A bell for service. The night desk answers it in the only way it ever does, with a rubber
## stamp on a slip of card, pushed out of a slot.

const SLOT := Vector3(0.2, 0.036, 0.047)
const SLIP := Vector2(0.09, 0.05)

var _cap: Node3D
var _slip: Node3D
var _sheet: SubViewport
var _face: Control
var _answer := ""
var _is_coming := false
var _rung_lately := 0


func _ready() -> void:
	_cap = pivot(Vector3(0, 0.014, 0))
	part(Ironwork.join([
		[Ironwork.spun([Vector2(0.046, 0.0), Vector2(0.048, 0.002), Vector2(0.045, 0.016), Vector2(0.034, 0.031), Vector2(0.016, 0.039), Vector2(0, 0.04)] as Array[Vector2], "#c9a050 r0.25 m0.6", 28), Vector3.ZERO],
		[Ironwork.spun([Vector2(0, 0.038), Vector2(0.004, 0.038), Vector2(0.004, 0.05), Vector2(0.009, 0.053), Vector2(0.009, 0.056), Vector2(0, 0.058)] as Array[Vector2], "#d9c9a0 r0.3 m0.6", 14), Vector3.ZERO],
	]), Vector3.ZERO, _cap)
	handle("Ring for the night desk", Vector3(0.12, 0.1, 0.12), Vector3(0, 0.05, 0), func(_player: Player) -> void: ring())
	_face = Control.new()
	_face.draw.connect(_draw_slip)
	_sheet = drawing(_face, Vector2i(450, 250))
	_slip = pivot(SLOT)
	var paper := sheet_of(_sheet, SLIP, Vector3(0, 0, SLIP.y / 2.0), _slip)
	paper.rotation.x = -PI / 2.0
	_slip.rotation.x = 0.12
	_slip.hide()
	live(func() -> String: return "Take the slip" if _slip.visible and not _is_coming else "", Vector3(0.12, 0.05, 0.08), SLOT + Vector3(0, 0.0, 0.04), _read)


func ring() -> void:
	sound("lib_desk_bell", Vector3(0, 0.05, 0), -2.0, randf_range(0.995, 1.005))
	var press := create_tween()
	press.tween_property(_cap, "scale:y", 0.94, 0.03)
	press.tween_property(_cap, "scale:y", 1.0, 0.12)
	_rung_lately += 1
	if _is_coming:
		return
	_is_coming = true
	_slip.hide()
	await pause(1.5)
	var count := int(kept().get("rings", 0))
	kept()["rings"] = count + 1
	_answer = LibDeskWords.next_of("night_desk" if _rung_lately < 4 else "night_desk_cross", count)
	_rung_lately = 0
	sound("lib_desk_stamp", Vector3(0.2, -0.3, 0.1), -5.0, 0.92)
	_face.queue_redraw()
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	await pause(0.7)
	sound("lib_desk_card", SLOT, -8.0)
	_slip.position = SLOT - Vector3(0, 0, 0.055)
	_slip.show()
	await create_tween().tween_property(_slip, "position", SLOT, 0.35).set_trans(Tween.TRANS_SINE).finished
	_is_coming = false
	Captions.say(self, "A slip comes out of the slot, stamped “%s”" % _answer, 3.6)
	look_again()


## What the night desk last had to say.
func answer() -> String:
	return _answer


func _draw_slip() -> void:
	LibDeskPaper.ground(_face, Color("e2d6b4"), hash(_answer) % 999)
	if not _answer.is_empty():
		LibDeskPaper.stamped(_face, LibDeskPaper.wrapped(_answer, 16), Vector2(225, 125), Vector2(380, 180), LibDeskPaper.INKS[absi(hash(_answer)) % 2], 0, -0.05, hash(_answer))


func _read(_player: Player) -> void:
	_slip.hide()
	sound("page", SLOT, -12.0, 1.4)
	Captions.say(self, "“%s” The ink is still wet." % _answer, 3.0)
