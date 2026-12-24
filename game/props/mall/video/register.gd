extends "res://game/props/mall/video/shop.gd"
## An electronic cash register. It rings, and its drawer opens.

@export var amounts: Array = ["NO SALE", "0.00", "17.17", "4.50 LATE"]
@export var note := "Two pennies and a button."

var _drawer: Node3D
var _display: Label3D
var _open := false
var _rung := 0


func _ready() -> void:
	_drawer = pivot(Vector3(0, 0.06, 0))
	boxes([[Vector3(0.38, 0.085, 0.34), Vector3(0, 0, 0), "#c8bca4 r0.5"], [Vector3(0.34, 0.02, 0.3), Vector3(0, 0.036, 0.004), "#2a2c30 r0.7"],
			[Vector3(0.06, 0.01, 0.13), Vector3(-0.12, 0.05, -0.02), "#7a9a70 r0.8"], [Vector3(0.06, 0.006, 0.13), Vector3(-0.04, 0.048, -0.02), "#8aa880 r0.8"],
			[Vector3(0.1, 0.02, 0.012), Vector3(0, 0.01, 0.175), "#5a564e r0.4"]], _drawer)
	_display = words(String(amounts[0]), 0.034, Vector3(0, 0.297, 0.029), Color(0.5, 2.0, 1.1), "terminal")
	_display.rotation.x = -0.25
	handle("Ring it up", Vector3(0.4, 0.3, 0.3), Vector3(0, 0.2, 0.04), func(_player: Player) -> void:
		if _open:
			_slide(false)
			return
		_rung += 1
		_display.text = String(amounts[_rung % amounts.size()])
		sound("mall_v_register", Vector3(0, 0.2, 0), -4.0)
		await wait(0.45)
		_slide(true)
		if _rung == 1:
			Captions.say(self, note))


func _slide(now: bool) -> void:
	_open = now
	if not now:
		sound("mall_v_drawer", Vector3(0, 0.1, 0.1), -6.0)
	create_tween().tween_property(_drawer, "position:z", 0.24 if now else 0.0, 0.25).set_trans(Tween.TRANS_QUAD)
