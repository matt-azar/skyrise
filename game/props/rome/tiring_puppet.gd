class_name RomeTiringPuppet
extends Node3D
## A wooden puppet on a wire, a little over a foot high. Its head is a plain turned egg:
## nobody at the toy theater has a face. It is told where to walk and what to do, and
## swings into it on loose joints.
##
## The origin is between its feet, and it faces +Z.

const WOOD := "#c99a68"
const STEEL := "#c8ccd2"
const GILT := "#dba93a"
## Robe, toga over it, cloak, what is on the head, and size.
const CAST: Dictionary[String, Array] = {
	"caesar": ["#f2ead8", "#f6f0e2", "#a3141c", "laurel", 1.08],
	"ghost": ["#aebccb", "#bccad8", "#8d9db0", "laurel_pale", 1.1],
	"brutus": ["#e9dfc8", "", "#27407a", "hair_dark", 1.03],
	"cassius": ["#c9c39a", "", "#3f5a34", "hair_gray", 1.05],
	"casca": ["#c98a2c", "", "#7a4a1e", "hat", 0.98],
	"cinna": ["#a8b0a0", "", "#5b6470", "hood", 1.0],
	"metellus": ["#cfc4d2", "", "#6b3a66", "hood", 0.97],
	"antony": ["#d8602c", "", "#f0d9a0", "ivy", 1.06],
	"octavius": ["#f4ecda", "#7a2f86", "", "hair_fair", 0.95],
	"lepidus": ["#d9cda8", "#cbb98c", "", "hair_gray", 0.94],
	"decius": ["#d7d0b8", "#2f8482", "", "hair_dark", 1.0],
	"calpurnia": ["#6d62a8", "", "#c9c2e4", "diadem", 0.97],
	"portia": ["#3f8a5c", "", "#dfe6d2", "veil", 0.96],
	"soothsayer": ["#7c7466", "", "#5a5348", "hood", 0.99],
	"artemidorus": ["#a8794e", "#d6c39a", "", "hair_gray", 0.98],
	"poet": ["#6fa8cc", "", "#e3b64a", "feather", 0.97],
	"lucius": ["#b5562f", "", "", "hair_fair", 0.76],
	"flavius": ["#f1e8d4", "#f1e8d4", "#8e2a26", "hair_gray", 1.02],
	"marullus": ["#efe3cc", "#efe3cc", "#8e2a26", "hair_dark", 1.0],
	"cobbler": ["#8b6a48", "", "", "cap", 0.95],
	"crowd1": ["#9a6b3f", "", "#6d5a48", "cap", 1.0],
	"crowd2": ["#77865a", "", "#c7b58c", "kerchief", 0.93],
	"crowd3": ["#8a5a50", "", "", "hat", 1.03],
	"crowd4": ["#5f7488", "", "#a08a6a", "kerchief", 0.96],
	"strato": ["#8c8f6c", "", "#5c4a38", "hair_dark", 1.0],
	"volumnius": ["#bdb394", "", "#39527c", "hair_gray", 0.99],
	"lucilius": ["#9fb0c4", "", "#27407a", "helmet_blue", 1.02],
	"messala": ["#b9c0b4", "", "#27407a", "helmet_blue", 1.0],
	"titinius": ["#c2b79a", "", "#3f5a34", "helmet_blue", 1.0],
	"pindarus": ["#b0713a", "", "#5f8a86", "cap", 0.95],
	"soldier1": ["#7e93ac", "", "#27407a", "helmet_blue", 1.0],
	"soldier2": ["#7e93ac", "", "#27407a", "helmet_blue", 0.98],
	"soldier3": ["#b06a4c", "", "#a3141c", "helmet_red", 1.0],
	"soldier4": ["#b06a4c", "", "#a3141c", "helmet_red", 1.02],
	"lion": ["", "", "", "", 1.0],
	"fire": ["", "", "", "", 1.0],
}
enum { NOD, LOOK, LEAN, SWAY, L_UP, L_OUT, L_BEND, R_UP, R_OUT, R_BEND, SINK }
## Where the joints go, in degrees (and SINK in thousandths of a meter), in the order above.
const POSES: Dictionary[String, Array] = {
	"rest": [0, 0, 0, 0, 6, 8, 14, 6, 8, 14, 0],
	"talk_1": [4, 8, 3, 0, 12, 10, 26, 58, 18, 40, 0],
	"talk_2": [-4, -6, 2, 0, 46, 24, 44, 26, 14, 40, 0],
	"talk_3": [6, 0, 5, 0, 38, 34, 24, 40, 34, 22, 0],
	"bow": [28, 0, 38, 0, 10, 26, 10, 40, 4, 70, 4],
	"point": [-2, 0, 4, 0, 4, 12, 20, 92, 4, 4, 0],
	"raise": [-14, 0, -5, 0, 14, 16, 20, 158, 14, 8, 0],
	"both_up": [-16, 0, -5, 0, 150, 26, 16, 156, 24, 14, 0],
	"droop": [38, 0, 14, 0, 2, 3, 4, 2, 3, 4, 3],
	"plead": [-12, 0, 10, 0, 74, 14, 28, 78, 14, 26, 0],
	"think": [20, 10, 4, 0, 34, 2, 86, 62, -6, 128, 0],
	"read": [24, 0, 4, 0, 54, -6, 60, 56, -6, 58, 0],
	"kneel": [18, 0, 8, 0, 20, 8, 40, 40, 4, 60, 74],
	"back": [-8, 0, -10, 0, 8, 14, 20, 168, 10, 40, 0],
	"strike": [14, 0, 26, 0, 14, 20, 30, 70, 0, 2, 4],
	"shakehand": [4, 0, 8, 0, 8, 10, 14, 66, 2, 18, 0],
	"sleep": [46, 14, 18, 8, 18, 6, 60, 24, 6, 70, 66],
	"fallen": [18, 0, 0, 0, 20, 62, 10, 46, 70, 20, 0],
	"ride": [-4, 0, 8, 0, 50, 6, 50, 50, 6, 50, -34],
}

var who := ""
var speed := 0.42
var target := Vector3.ZERO
var is_down := false
var is_riding := false
## What it goes back to after a gesture.
var held_pose := "rest"
var in_hand := ""
## How high the thing it stands on is.
var ground := 0.0

var _lean: Node3D
var _head: Node3D
var _arms: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _cape: Node3D
var _wire: MeshInstance3D
var _hand: MeshInstance3D
var _horse: MeshInstance3D
var _now: Array[float] = []
var _speeds: Array[float] = []
var _goal: Array[float] = []
var _queue: Array = [] # [pose, seconds]
var _left := 0.0
var _step := 0.0
var _yaw := 0.0
var _tip := 0.0 # 0 is upright and 1 is flat on its back.
var _tip_speed := 0.0
var _shake := 0.0
var _phase := 0.0
var _hop := 0.0


static func make(name_: String, wired := true) -> RomeTiringPuppet:
	var puppet := RomeTiringPuppet.new()
	puppet.who = name_
	puppet.name = name_.to_pascal_case()
	puppet._build(wired)
	return puppet


func _build(wired: bool) -> void:
	_phase = float(who.hash() % 100) * 0.1
	for i: int in 11:
		_now.append(0.0)
		_speeds.append(0.0)
		_goal.append(0.0)
	_lean = _joint(self, Vector3.ZERO)
	if who == "lion" or who == "fire":
		_head = _joint(_lean, Vector3.ZERO)
		_mesh(_lean, _lion() if who == "lion" else _burning())
		if who == "lion":
			_head.position = Vector3(0, 0.17, 0.0)
			_mesh(_head, _lion_head())
		_wire = _mesh(self, RomeTiringShapes.joined([[RomeTiringShapes.rod(0.0014, 1.2), Vector3(0, 0.82, 0), "#55524c"]]))
		return
	var look := CAST[who]
	scale = Vector3.ONE * float(look[4])
	_mesh(_lean, _body(look))
	for side: int in 2:
		var x := -0.021 + 0.042 * side
		var leg := _joint(_lean, Vector3(x, 0.11, 0))
		_legs.append(leg)
		_mesh(leg, RomeTiringShapes.joined([[RomeTiringShapes.rod(0.009, 0.1, 0.011, 8), Vector3(0, -0.055, 0), WOOD],
			[RomeTiringShapes.ball(0.021, 0.016, 0.044, 8), Vector3(0, -0.102, 0.008), "#5a3a24"]]))
	for side: int in 2:
		var x := 0.04 - 0.08 * side # The left arm first.
		var arm := _joint(_lean, Vector3(x, 0.243, 0))
		var sleeve := String(look[0])
		_mesh(arm, RomeTiringShapes.joined([[RomeTiringShapes.rod(0.0165, 0.06, 0.013, 8), Vector3(0, -0.028, 0), sleeve], [RomeTiringShapes.ball(0.028, 0.026, 0.028, 8), Vector3.ZERO, sleeve]]))
		_arms.append(arm)
		var elbow := _joint(arm, Vector3(0, -0.056, 0))
		_mesh(elbow, RomeTiringShapes.joined([[RomeTiringShapes.rod(0.008, 0.056, 0.0085, 8), Vector3(0, -0.026, 0), WOOD], [RomeTiringShapes.ball(0.017, 0.022, 0.017, 8), Vector3(0, -0.06, 0), WOOD],
			[RomeTiringShapes.rod(0.0175, 0.012, 0.0165, 8), Vector3(0, -0.004, 0), Color(sleeve).darkened(0.25)]]))
		_elbows.append(elbow)
	_hand = _mesh(_elbows[1], null)
	_hand.position = Vector3(0, -0.062, 0.004)
	_head = _joint(_lean, Vector3(0, 0.268, 0))
	_mesh(_head, _head_mesh(String(look[3])))
	if not String(look[2]).is_empty():
		_cape = _joint(_lean, Vector3(0, 0.255, -0.026))
		_mesh(_cape, _cape_mesh(String(look[2]), who == "ghost"))
	if wired:
		_wire = _mesh(self, RomeTiringShapes.joined([[RomeTiringShapes.rod(0.0012, 1.2), Vector3(0, 0.94, 0), "#55524c"]]))
	set_pose("rest", true)


func _joint(parent: Node3D, where: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = where
	parent.add_child(node)
	return node


func _mesh(parent: Node3D, mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 14.0
	parent.add_child(node)
	return node


static func _body(look: Array) -> ArrayMesh:
	var robe := String(look[0])
	var parts: Array = [
		[RomeTiringShapes.cloth([Vector2(0.066, 0.034), Vector2(0.056, 0.08), Vector2(0.043, 0.135), Vector2(0.036, 0.165), Vector2(0.041, 0.2), Vector2(0.043, 0.236), Vector2(0.03, 0.256), Vector2(0.012, 0.268)], Vector2(1, 0.74), 9, 0.13), Vector3.ZERO, robe],
		[RomeTiringShapes.cloth([Vector2(0.0672, 0.034), Vector2(0.0655, 0.042)], Vector2(1, 0.74), 9, 0.13), Vector3.ZERO, Color(robe).darkened(0.35)],
		[RomeTiringShapes.rod(0.0105, 0.03, 0.0095, 10), Vector3(0, 0.272, 0), WOOD]]
	if String(look[1]).is_empty(): # A belt, or a toga that covers it.
		parts.append([RomeTiringShapes.turned([Vector2(0.0375, 0), Vector2(0.0395, 0.004), Vector2(0.0375, 0.009)]), RomeTiringShapes.at(0, 0.161, 0, Vector3.ZERO, Vector3(1, 1, 0.76)), GILT if look[3] in ["laurel", "diadem", "ivy"] else "#5a3a24"])
	else:
		var toga := String(look[1])
		parts.append([RomeTiringShapes.cloth([Vector2(0.07, 0.07), Vector2(0.056, 0.13), Vector2(0.048, 0.19), Vector2(0.047, 0.225), Vector2(0.03, 0.252)], Vector2(1, 0.82), 7, 0.16), RomeTiringShapes.at(-0.006, 0.008, 0, Vector3(0, 30, -13)), Color(toga).darkened(0.06)])
		var sash: Array[Vector3] = [Vector3(0.036, 0.25, 0.0), Vector3(0.026, 0.232, 0.032), Vector3(0.0, 0.196, 0.041), Vector3(-0.028, 0.16, 0.034), Vector3(-0.045, 0.14, 0.006)]
		parts.append([RomeTiringShapes.bar(sash, 0.0085), Vector3.ZERO, toga])
		var stripe: Array[Vector3] = []
		for point: Vector3 in sash:
			stripe.append(point + Vector3(-0.004, -0.007, 0.005))
		parts.append([RomeTiringShapes.bar(stripe, 0.0035), Vector3.ZERO, "#8e1f3a"])
	return RomeTiringShapes.joined(parts)


static func _cape_mesh(color: String, ragged: bool) -> ArrayMesh:
	var hang := func(u: float, v: float) -> Vector3:
		var wide := lerpf(0.036, 0.075, v)
		var angle := (u - 0.5) * lerpf(2.6, 2.1, v)
		var low := 0.205 * v + (0.012 * sin(u * 23.0) * v if ragged else 0.0)
		return Vector3(sin(angle) * wide, -low, 0.024 - cos(angle) * lerpf(0.026, 0.05, v) + sin(u * 26.0) * 0.005 * v)
	var parts: Array = [[RomeTiringShapes.sheet(20, 6, hang), Vector3.ZERO, color], [RomeTiringShapes.bar([Vector3(-0.034, 0, 0.026), Vector3(-0.026, -0.004, 0.046), Vector3(0, -0.012, 0.056), Vector3(0.026, -0.004, 0.046), Vector3(0.034, 0, 0.026)], 0.006), Vector3.ZERO, color]]
	if not ragged:
		parts.append([RomeTiringShapes.ball(0.013, 0.013, 0.007, 8), Vector3(-0.016, -0.006, 0.054), GILT])
	return RomeTiringShapes.joined(parts)


static func _head_mesh(hat: String) -> ArrayMesh:
	var pale := hat == "laurel_pale"
	var parts: Array = [[RomeTiringShapes.ball(0.05, 0.064, 0.054, 18), Vector3(0, 0.036, 0.002), "#b7c3cd" if pale else WOOD]]
	var kind := hat.get_slice("_", 0)
	var hair := {"dark": "#3a2a20", "gray": "#9a958a", "fair": "#c79a4a"}.get(hat.get_slice("_", 1), "#3a2a20") as String
	match kind:
		"hair", "laurel", "ivy":
			if not pale:
				parts.append([RomeTiringShapes.ball(0.055, 0.052, 0.054, 14), RomeTiringShapes.at(0, 0.046, -0.006, Vector3(-20, 0, 0)), hair if kind == "hair" else "#4a3526"])
			if kind != "hair":
				parts.append_array(RomeTiringShapes.moved(RomeTiringShapes.wreath(0.0265, 0.019, "#5d8a3a" if kind == "ivy" else ("#9fb0ba" if pale else GILT), 14), RomeTiringShapes.at(0, 0.055, 0, Vector3(-8, 0, 0))))
		"diadem", "veil", "kerchief":
			var cloth := "#dfe6d2" if kind == "veil" else ("#4a3526" if kind == "diadem" else "#c9a56a")
			parts.append([RomeTiringShapes.ball(0.057, 0.064, 0.058, 14), RomeTiringShapes.at(0, 0.044, -0.008, Vector3(-14, 0, 0)), cloth])
			if kind == "diadem":
				parts.append([RomeTiringShapes.turned([Vector2(0.028, 0), Vector2(0.03, 0.005), Vector2(0.028, 0.01)]), RomeTiringShapes.at(0, 0.055, 0, Vector3(-12, 0, 0)), GILT])
				parts.append([RomeTiringShapes.ball(0.034, 0.03, 0.03, 10), Vector3(0, 0.052, -0.034), cloth])
			else:
				parts.append([RomeTiringShapes.cloth([Vector2(0.045, -0.062), Vector2(0.036, -0.01), Vector2(0.027, 0.04)], Vector2(1, 0.7), 5, 0.14), Vector3(0, 0, -0.014), cloth])
		"hood":
			parts.append([RomeTiringShapes.ball(0.064, 0.074, 0.064, 14), RomeTiringShapes.at(0, 0.043, -0.01, Vector3(-10, 0, 0)), "#4d483f"])
			parts.append([RomeTiringShapes.cloth([Vector2(0.05, -0.024), Vector2(0.036, 0.0), Vector2(0.03, 0.02)], Vector2(1, 0.9), 6, 0.1), Vector3(0, 0, -0.002), "#4d483f"])
		"cap":
			parts.append([RomeTiringShapes.ball(0.055, 0.044, 0.056, 12), Vector3(0, 0.05, -0.004), "#8a3a2a"])
			parts.append([RomeTiringShapes.ball(0.028, 0.03, 0.03, 8), Vector3(0, 0.075, 0.006), "#8a3a2a"])
		"hat", "feather":
			var felt := "#4a3a2c" if kind == "hat" else "#7c2f56"
			parts.append([RomeTiringShapes.turned([Vector2(0.027, 0.0), Vector2(0.058, -0.006), Vector2(0.06, -0.002), Vector2(0.029, 0.007), Vector2(0.027, 0.034), Vector2(0.02, 0.042), Vector2(0, 0.043)]), RomeTiringShapes.at(0, 0.048, -0.002, Vector3(-9, 0, 4)), felt])
			if kind == "feather":
				parts.append([RomeTiringShapes.bar([Vector3(0.028, 0.06, 0.0), Vector3(0.05, 0.1, -0.012), Vector3(0.044, 0.135, -0.04), Vector3(0.024, 0.14, -0.066)], 0.0065), Vector3.ZERO, "#f0e6c8"])
		"helmet":
			parts.append([RomeTiringShapes.ball(0.06, 0.066, 0.062, 14), RomeTiringShapes.at(0, 0.046, -0.005, Vector3(-16, 0, 0)), "#a8873c"])
			parts.append([RomeTiringShapes.turned([Vector2(0.03, 0), Vector2(0.036, 0.003), Vector2(0.03, 0.007)]), RomeTiringShapes.at(0, 0.05, 0, Vector3(-10, 0, 0)), "#7d6228"])
			var crest: Array[Vector2] = []
			for i: int in 11:
				crest.append(Vector2.from_angle(PI * (0.08 + 0.92 * i / 10.0)) * 0.054)
			for i: int in 11:
				crest.append(Vector2.from_angle(PI * (1.0 - 0.92 * i / 10.0)) * 0.03)
			parts.append([RomeTiringShapes.cut(crest, 0.01), RomeTiringShapes.at(0, 0.047, -0.004, Vector3(0, 90, 0)), "#b3201f" if hat.ends_with("red") else "#2f5aa8"])
	return RomeTiringShapes.joined(parts)


static func _item(what: String) -> ArrayMesh:
	var parts: Array = []
	match what:
		"dagger", "sword":
			var long := 0.055 if what == "dagger" else 0.12
			parts = [[RomeTiringShapes.cut([Vector2(-0.006, 0), Vector2(0.006, 0), Vector2(0.005, long * 0.75), Vector2(0, long), Vector2(-0.005, long * 0.75)], 0.003), RomeTiringShapes.at(0, 0, 0.008, Vector3(90, 0, 0)), STEEL],
				[RomeTiringShapes.block(0.026, 0.005, 0.006), Vector3(0, 0, 0.007), GILT], [RomeTiringShapes.rod(0.004, 0.024, -1.0, 6), RomeTiringShapes.at(0, 0, -0.004, Vector3(90, 0, 0)), "#4a2a1a"]]
		"letter", "verses":
			for i: int in (1 if what == "letter" else 3):
				parts.append([RomeTiringShapes.sheet(1, 6, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 0.05, 0.03 - v * 0.066, 0.008 + 0.012 * sin(v * 4.0))), RomeTiringShapes.at(0, 0, 0.004 + i * 0.004, Vector3(80, i * 14, i * 12)), "#efe4c4"])
		"quill":
			parts = [[RomeTiringShapes.bar([Vector3(0, 0, 0.02), Vector3(0, 0.02, 0.0), Vector3(0.004, 0.06, -0.02)], 0.0035), Vector3.ZERO, "#f5efdf"]]
		"crown", "wreath":
			parts = RomeTiringShapes.moved(RomeTiringShapes.wreath(0.024, 0.018, GILT if what == "crown" else "#5d8a3a", 12), RomeTiringShapes.at(0, -0.012, 0.02, Vector3(70, 0, 0)))
		"torch":
			parts = [[RomeTiringShapes.rod(0.005, 0.09, 0.008, 6), RomeTiringShapes.at(0, 0, 0.03, Vector3(90, 0, 0)), "#4a2f1c"], [RomeTiringShapes.ball(0.026, 0.05, 0.026, 8), RomeTiringShapes.at(0, 0, 0.092, Vector3(90, 0, 0)), "#ff9a30"], [RomeTiringShapes.ball(0.016, 0.034, 0.016, 8), RomeTiringShapes.at(0, 0.0, 0.102, Vector3(90, 0, 0)), "#ffe28a"]]
		"lute":
			parts = [[RomeTiringShapes.ball(0.052, 0.07, 0.03, 12), RomeTiringShapes.at(0.03, 0.02, 0.03, Vector3(0, 0, -62)), "#b0692e"], [RomeTiringShapes.block(0.01, 0.08, 0.006), RomeTiringShapes.at(0.0 - 0.02, 0.047, 0.03, Vector3(0, 0, 62)), "#5a3418"], [RomeTiringShapes.rod(0.009, 0.004), RomeTiringShapes.at(0.028, 0.02, 0.045, Vector3(90, 0, 0)), "#2a1a10"]]
	return null if parts.is_empty() else RomeTiringShapes.joined(parts)


static func _lion() -> ArrayMesh:
	var fur := "#d29a44"
	var body: Array[Vector2] = [Vector2(-0.13, 0.1), Vector2(-0.12, 0.15), Vector2(-0.06, 0.17), Vector2(0.04, 0.17), Vector2(0.09, 0.2), Vector2(0.12, 0.14), Vector2(0.1, 0.07), Vector2(0.112, 0.012), Vector2(0.075, 0.012), Vector2(0.066, 0.07), Vector2(-0.06, 0.075), Vector2(-0.075, 0.012), Vector2(-0.112, 0.012), Vector2(-0.105, 0.06)]
	return RomeTiringShapes.joined([[RomeTiringShapes.cut(body, 0.012), Vector3.ZERO, fur], [RomeTiringShapes.cut([Vector2(0.03, 0.0), Vector2(0.0, 0.0), Vector2(0.008, 0.08), Vector2(0.03, 0.08)], 0.01), Vector3(0.04, 0.012, 0.012), Color(fur).darkened(0.15)],
		[RomeTiringShapes.cut([Vector2(0.03, 0.0), Vector2(0.0, 0.0), Vector2(0.008, 0.08), Vector2(0.03, 0.08)], 0.01), Vector3(-0.09, 0.012, 0.012), Color(fur).darkened(0.15)],
		[RomeTiringShapes.bar([Vector3(-0.12, 0.14, 0), Vector3(-0.16, 0.16, 0), Vector3(-0.165, 0.21, 0), Vector3(-0.14, 0.24, 0)], 0.006), Vector3.ZERO, fur], [RomeTiringShapes.ball(0.03, 0.036, 0.016, 8), Vector3(-0.136, 0.25, 0), "#7a4418"]])


static func _lion_head() -> ArrayMesh:
	var mane: Array[Vector2] = []
	for i: int in 26:
		mane.append(Vector2.from_angle(TAU * i / 26.0) * (0.074 if i % 2 else 0.056))
	return RomeTiringShapes.joined([[RomeTiringShapes.cut(mane, 0.012), Vector3(0.1, 0.03, 0.012), "#8a4a1a"], [RomeTiringShapes.ball(0.066, 0.07, 0.03, 12), Vector3(0.106, 0.03, 0.02), "#d9a550"], [RomeTiringShapes.ball(0.03, 0.022, 0.02, 8), Vector3(0.122, 0.018, 0.034), "#7a4418"],
		[RomeTiringShapes.ball(0.02, 0.02, 0.012, 8), Vector3(0.07, 0.08, 0.016), "#b8812f"], [RomeTiringShapes.ball(0.02, 0.02, 0.012, 8), Vector3(0.13, 0.082, 0.016), "#b8812f"]])


## "Men, all in fire": a paper flame that walks.
static func _burning() -> ArrayMesh:
	var parts: Array = []
	for layer: int in 3:
		var tall := 0.34 - layer * 0.09
		var outline: Array[Vector2] = [Vector2(-0.05, 0)]
		for i: int in 7:
			outline.append(Vector2(-0.075 + i * 0.025, tall * (0.45 + 0.55 * sin(PI * (i + 1) / 8.0)) * (1.0 if i % 2 else 0.68)))
		outline.append(Vector2(0.05, 0))
		parts.append([RomeTiringShapes.cut(outline, 0.004), RomeTiringShapes.at(0, 0.02, layer * 0.012, Vector3.ZERO, Vector3(1.0 - layer * 0.22, 1, 1)), ["#c8401c", "#f08a28", "#ffe08a"][layer]])
	return RomeTiringShapes.joined(parts)


static func _horse_mesh() -> ArrayMesh:
	var coat := "#8a5a34"
	var body: Array[Vector2] = [Vector2(-0.12, 0.05), Vector2(-0.115, 0.13), Vector2(-0.06, 0.145), Vector2(0.05, 0.14), Vector2(0.1, 0.19), Vector2(0.115, 0.235), Vector2(0.135, 0.225), Vector2(0.175, 0.175), Vector2(0.165, 0.155), Vector2(0.135, 0.165), Vector2(0.125, 0.1), Vector2(0.11, 0.05)]
	var parts: Array = [[RomeTiringShapes.cut(body, 0.036), Vector3(0, 0, 0.0), coat], [RomeTiringShapes.cloth([Vector2(0.13, 0.0), Vector2(0.115, 0.06), Vector2(0.1, 0.115)], Vector2(1, 0.4), 14, 0.08), Vector3.ZERO, "#27407a"],
		[RomeTiringShapes.bar([Vector3(0.05, 0.15, 0), Vector3(0.088, 0.2, 0), Vector3(0.108, 0.245, 0)], 0.009), Vector3.ZERO, "#2e1f14"], [RomeTiringShapes.bar([Vector3(-0.115, 0.13, 0), Vector3(-0.15, 0.11, 0), Vector3(-0.155, 0.05, 0)], 0.009), Vector3.ZERO, "#2e1f14"]]
	return RomeTiringShapes.joined(parts)


# --- What it can be told

func walk_to(to: Vector3) -> void:
	target = to


func is_walking() -> bool:
	return Vector2(position.x - target.x, position.z - target.z).length() > 0.012


func hold(what: String) -> void:
	in_hand = what
	if _hand != null:
		_hand.mesh = _item(what)


func set_pose(pose: String, at_once := false) -> void:
	for i: int in 11:
		_goal[i] = float(POSES[pose][i])
		if at_once:
			_now[i] = _goal[i]
			_speeds[i] = 0.0


## Plays a gesture and then goes back to the pose it holds.
func act(what: String) -> void:
	_queue.clear()
	_shake = 0.0
	match what:
		"talk":
			_queue = [["talk_1", 0.7], ["talk_2", 0.6], ["talk_3", 0.7], ["talk_1", 0.6]]
		"bow", "point", "raise", "think", "read", "plead":
			_queue = [[what, 1.6 if what == "bow" else 2.6]]
		"droop":
			held_pose = "droop"
		"cheer":
			_queue = [["both_up", 0.35], ["talk_3", 0.25], ["both_up", 0.35], ["talk_3", 0.25], ["both_up", 0.5]]
		"rage":
			_queue = [["raise", 0.3], ["point", 0.25], ["raise", 0.3], ["point", 0.6], ["raise", 0.5]]
		"stamp":
			_queue = [["raise", 0.8]]
			_step += 2.0
		"stab":
			_queue = [["back", 0.45], ["strike", 0.4], ["back", 0.25]]
		"shake":
			_shake = 1.8
			_queue = [["plead", 1.6]]
		"roar":
			_shake = 1.0
		"shakehand":
			_queue = [["shakehand", 1.6]]
		"turn":
			_yaw = PI * 0.75 if _yaw < 0.0 else -PI * 0.75
			_queue = [["rest", 1.0]]
		"kneel":
			held_pose = "kneel"
		"sleep":
			held_pose = "sleep"
		"rest":
			held_pose = "rest"
		"mount":
			is_riding = true
			held_pose = "ride"
			if _horse == null:
				_horse = _mesh(self, _horse_mesh())
		"fall":
			is_down = true
			held_pose = "fallen"
			_tip_speed = 0.6
		"rise":
			is_down = false
			held_pose = "rest"
	_left = 0.0
	_next()


func _next() -> void:
	if _queue.is_empty():
		set_pose(held_pose)
		_left = INF
	else:
		var beat: Array = _queue.pop_front()
		set_pose(beat[0])
		_left = beat[1]


## Which way it faces when it stands still: -1 for the left of the stage, 1 for the right.
func face(side: float) -> void:
	_yaw = side * 0.62


func advance(delta: float) -> void:
	delta = minf(delta, 0.05)
	_phase += delta
	_left -= delta
	if _left <= 0.0:
		_next()
	var way := Vector2(target.x - position.x, target.z - position.z)
	var moving := way.length() > 0.012 and not is_down
	if moving:
		var pace := speed * (2.1 if is_riding else 1.0)
		var by := way.limit_length(pace * delta)
		position.x += by.x
		position.z += by.y
		_step += pace * delta * (26.0 if not is_riding else 16.0)
		if absf(way.x) > 0.02:
			_yaw = signf(way.x) * (1.05 if not is_riding else 0.0)
			if is_riding and _horse != null:
				_horse.scale.x = signf(way.x)
	rotation.y = lerp_angle(rotation.y, _yaw, 1.0 - exp(-7.0 * delta))
	_hop = absf(sin(_step * 0.5)) * (0.014 if not is_riding else 0.03) if moving else lerpf(_hop, 0.0, 1.0 - exp(-14.0 * delta))
	position.y = ground + _hop
	if who == "lion" or who == "fire":
		rotation.y = 0.0
		_lean.scale.x = 1.0 if target.x > position.x or (not moving and _lean.scale.x > 0.0) else -1.0
		_lean.rotation.z = sin(_step * 0.5) * 0.05 + (sin(_phase * 9.0) * 0.05 if who == "fire" else 0.0)
		_lean.scale.y = 1.0 + (sin(_phase * 13.0) * 0.06 if who == "fire" else 0.0)
		_shake = maxf(_shake - delta, 0.0)
		_head.rotation.z = sin(_phase * 2.0) * 0.06 + (0.4 + sin(_phase * 40.0) * 0.06 if _shake > 0.0 else 0.0)
		return
	for i: int in 11: # Loose joints: each swings past its place and back.
		_speeds[i] += ((_goal[i] - _now[i]) * 130.0 - _speeds[i] * 13.0) * delta
		_now[i] += _speeds[i] * delta
	_shake = maxf(_shake - delta, 0.0)
	var idle := sin(_phase * 1.7) * 1.6
	var shiver := sin(_phase * 46.0) * 5.0 * minf(_shake, 1.0)
	_head.rotation_degrees = Vector3(_now[NOD] + idle, _now[LOOK] + shiver, idle * 0.7)
	_lean.position.y = -_now[SINK] * 0.001
	var swing := sin(_step * 0.5) if moving else 0.0
	_lean.rotation_degrees = Vector3(_now[LEAN], 0, _now[SWAY] + swing * 5.0 + shiver * 0.4)
	for side: int in 2:
		var first := L_UP + side * 3
		var out := 1.0 if side == 0 else -1.0
		_arms[side].rotation_degrees = Vector3(-_now[first] + swing * 14.0 * out + shiver, 0, out * _now[first + 1])
		_elbows[side].rotation_degrees.x = -_now[first + 2]
		_legs[side].rotation_degrees.x = swing * 34.0 * out - (_now[SINK] if _now[SINK] > 0.0 else 0.0)
	if _cape != null:
		_cape.rotation_degrees.x = -4.0 - absf(swing) * 10.0 + _now[LEAN] * 0.4 + sin(_phase * 1.3) * 1.5
	var gravity := 6.0 if is_down else -5.0
	_tip_speed += gravity * delta
	_tip = _tip + _tip_speed * delta
	if _tip > 1.0:
		_tip = 1.0
		_tip_speed *= -0.32
	elif _tip < 0.0:
		_tip = 0.0
		_tip_speed = 0.0
	if _tip > 0.0:
		_lean.rotation_degrees = Vector3(-86.0 * _tip, 0, 0)
		_lean.position.y = 0.028 * _tip
	if _wire != null:
		_wire.visible = _tip < 0.12
		_wire.position = Vector3(0, _lean.position.y, 0)
