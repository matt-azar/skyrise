extends Prop
## The till. It takes whatever you are holding seriously.

const PRICES := {
	"mall_practice_wand": 4.95, "mall_wand": 0.0, "mall_flowers": 2.5, "mall_chicken": 6.0, "mall_egg": 0.35, "mall_clock": 9.99, "mall_scarf": 1.1,
	"mall_hat": 24.0, "mall_whoopee": 1.99, "mall_specs": 3.49, "mall_coin": 1.0, "mall_mustache": 0.75, "mall_deck": 5.2, "mall_fortune": 0.25}

var _drawer: Node3D
var _total: Label3D
var _busy := false


func _ready() -> void:
	var body := preload("res://game/props/mall/magic/kit.gd").Join.new()
	body.rounded(Vector3(0.44, 0.12, 0.42), 0.012, Vector3(0, 0.06, 0), "#5a2a54 r0.35")
	body.rounded(Vector3(0.4, 0.16, 0.26), 0.02, Vector3(0, 0.2, -0.06), "#6a3a62 r0.35")
	body.box(Vector3(0.34, 0.012, 0.2), Vector3(0, 0.235, 0.11), "#e2bda4 r0.5", Vector3(0.62, 0, 0))
	for row: int in 4:
		for column: int in 6:
			var tint: String = ["#f6ead8 r0.4", "#f0b040 r0.4", "#58e0d8 r0.4"][0 if column < 4 else (1 if column == 4 else 2)]
			body.cylinder(0.0145, 0.022, Vector3(-0.125 + column * 0.05, 0.205 + row * 0.028, 0.17 - row * 0.039), tint, Vector3(0.62, 0, 0))
	body.rounded(Vector3(0.36, 0.13, 0.07), 0.015, Vector3(0, 0.36, -0.12), "#e2bda4 r0.4")
	body.box(Vector3(0.31, 0.085, 0.004), Vector3(0, 0.36, -0.083), "#10201c r0.15")
	part(body.done(), Vector3.ZERO)
	_drawer = pivot(Vector3(0, 0.055, 0.02))
	var tray := preload("res://game/props/mall/magic/kit.gd").Join.new()
	tray.box(Vector3(0.4, 0.08, 0.015), Vector3(0, 0, 0.2), "#4a2246 r0.35")
	tray.box(Vector3(0.38, 0.01, 0.34), Vector3(0, -0.03, 0.02), "#1d1f24 r0.6")
	tray.box(Vector3(0.06, 0.012, 0.012), Vector3(0, 0, 0.212), "chrome")
	for i: int in 4:
		tray.box(Vector3(0.07, 0.012, 0.13), Vector3(-0.135 + i * 0.09, -0.018, 0.06), ["#d8a848 r0.3 m0.7", "#c8c8d0 r0.3 m0.8", "#b87848 r0.3 m0.7", "#d86c9c r0.6"][i])
	part(tray.done(), Vector3.ZERO, _drawer)
	_total = words("NO SALE", 0.055, Vector3(0, 0.36, -0.079), Color(0.5, 1.8, 1.5), "terminal")
	handle("Ring it up", Vector3(0.46, 0.44, 0.44), Vector3(0, 0.22, 0), _ring)


func _ring(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	var held := Hands.carried(self)
	sound("button", Vector3(0, 0.2, 0.1), -10.0, 1.3)
	if held == null:
		_total.text = "NO SALE"
	elif String(held.id) == "mall_wand":
		_total.text = "NOT FOR SALE"
	elif held.data.get("paid", false):
		_total.text = "PAID. TWICE?"
	else:
		held.data.paid = true
		_total.text = "$%.2f" % float(PRICES.get(String(held.id).get_slice(":", 0), 57.0))
		Captions.say(self, "%s: paid for. The drawer gives you change for money you didn't have." % held.title)
	await get_tree().create_timer(0.35, false).timeout
	sound("order_bell", Vector3(0, 0.1, 0.2), -8.0)
	var tween := create_tween()
	tween.tween_property(_drawer, "position:z", 0.2, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(1.4)
	tween.tween_property(_drawer, "position:z", 0.02, 0.2)
	await tween.finished
	sound("mall_magic_cup", Vector3(0, 0.1, 0.2), -8.0, 0.8)
	_busy = false
