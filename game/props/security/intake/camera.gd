class_name SecurityIntakeCamera
extends Prop
## The camera that faces the height chart. It works by a timer, so the visitor
## can take their place. Nobody is ever in the picture.

const SLOT := Vector3(0, 1.17, 0.16)
const SIDES: Array[String] = ["FRONT", "LEFT", "RIGHT"]
const REMARKS: Array[String] = ["The height chart, very sharp. Nobody in front of it.", "Left profile. It looks a lot like the front.", "Right profile. They are getting your good side."]

var facing := 0
var waiting := -1 # The side on the print in the slot.

var _busy := false
var _dial: Label3D
var _print: Node3D
var _take: Interactable
var _flash: OmniLight3D
var _shutter: Interactable


func _ready() -> void:
	remember()
	_dial = words("", 0.028, Vector3(0, 1.445, 0.142), Color("e0b060"), "sign")
	_shutter = handle("Set the timer", Vector3(0.12, 0.12, 0.12), Vector3(0.19, 1.36, 0.06), func(_player: Player) -> void: shoot())
	_shutter.name = "Shutter"
	handle("Turn the dial", Vector3(0.24, 0.08, 0.06), Vector3(0, 1.445, 0.15), func(_player: Player) -> void:
		facing = (facing + 1) % SIDES.size()
		sound("click", _dial.position, -10.0, 1.2)
		_show()).name = "Dial"
	_take = handle("Take the photograph", Vector3(0.2, 0.18, 0.12), SLOT + Vector3(0, -0.03, 0.03), _on_take)
	_take.name = "Take"
	_print = pivot(SLOT)
	box(Vector3(0.1, 0.12, 0.001), Vector3(0, -0.04, 0), "#e8e4d6 r0.4", _print)
	_flash = lamp(Vector3(0, 1.75, -0.2), Color("eaf2ff"), 0.0, 6.0)
	_flash.hide()
	_show()


func capture() -> Variant:
	return {"facing": facing, "waiting": waiting}


func restore(state: Variant) -> void:
	facing = int(state.get("facing", 0))
	waiting = int(state.get("waiting", -1))
	_show()


func shoot() -> void:
	if _busy:
		return
	_busy = true
	_shutter.enabled = false
	Captions.say(self, "Stand on the footprints. Face %s." % SIDES[facing].to_lower())
	for i: int in 4:
		sound("clock_tick", Vector3(0, 1.36, 0), -4.0, 1.0 + i * 0.06)
		await get_tree().create_timer(0.7, false).timeout
	sound("camera_flash", Vector3(0, 1.6, -0.1), 0.0)
	_flash.show()
	var flare := create_tween()
	flare.tween_property(_flash, "light_energy", 9.0, 0.03)
	flare.tween_property(_flash, "light_energy", 0.0, 0.35)
	await flare.finished
	_flash.hide()
	await get_tree().create_timer(0.8, false).timeout
	waiting = facing
	sound("security_intake_drop", SLOT, -6.0)
	_busy = false
	_shutter.enabled = true
	_show()
	_print.position.y = SLOT.y + 0.08
	create_tween().tween_property(_print, "position:y", SLOT.y, 0.5)
	SecurityIntake.of(self).finish(&"photo")


func _on_take(player: Player) -> void:
	var side := waiting
	waiting = -1
	_show()
	var intake := SecurityIntake.of(self)
	var held := Held.new(&"photograph", "Photograph", Vector3(0.13, 0.004, 0.17))
	var page := Node3D.new()
	page.rotation.x = -PI / 2.0
	held.add_child(page)
	var number := intake.number
	BackRoomArt.add(page, Vector2i(390, 510), Vector2(0.13, 0.17), Vector3(0, 0, 0.002), func(canvas: Control) -> void: picture(canvas, Rect2(0, 0, 390, 510), number, SIDES[side]), 0.15)
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.3), Vector3(0.12, -0.1, -0.3))
	held.verb = "Look"
	held.data = {"metal": false}
	held.on_use = func(looker: Player) -> void: Captions.say(looker, REMARKS[side])
	sound("page", SLOT, -10.0)
	Hands.of(player).take(held)
	Captions.say(self, REMARKS[side])


## Also printed on badges.
static func picture(canvas: Control, area: Rect2, number: int, side: String) -> void:
	canvas.draw_rect(area, Color("efece0"))
	var grow := area.size.x / 390.0
	var inner := Rect2(area.position + Vector2(18, 18) * grow, Vector2(354, 410) * grow)
	SecurityIntakeChart.paint(canvas, inner)
	canvas.draw_rect(inner, Color(0.16, 0.14, 0.1, 0.22))
	# The number that ought to be held in front of somebody, in the air.
	var board := Rect2(inner.get_center() + Vector2(-82, 40) * grow, Vector2(164, 74) * grow)
	canvas.draw_rect(Rect2(board.position + Vector2(6, 8) * grow, board.size), Color(0, 0, 0, 0.25))
	canvas.draw_rect(board, Color("171b1a"))
	BackRoomArt.write(canvas, "%03d" % number, board.get_center(), roundi(56 * grow), Color("efece0"), "sign")
	BackRoomArt.write(canvas, side, area.position + Vector2(195, 466) * grow, roundi(34 * grow), Color("33302a"), "typed")


func _show() -> void:
	_dial.text = "FACE " + SIDES[facing]
	_print.visible = waiting >= 0
	_take.enabled = waiting >= 0
	_take.collision_layer = Interactable.LAYER if waiting >= 0 else 0
