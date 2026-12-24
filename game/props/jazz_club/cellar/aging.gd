class_name LullCellarAging
extends Prop
## The forger's bench. A new label goes in the tea and comes out older. Each dip is some
## years, until there is not much label left, and then there is a fresh one.

const YEARS: Array[int] = [1931, 1924, 1911, 1898, 1874, 1840, 1789, 1066]
const SAID: Array[String] = [
	"A fresh one. The ink is still wet.",
	"1924. It has been in somebody’s attic.",
	"1911. A very good year, they tell you.",
	"1898. The corners go first.",
	"1874. It smells of trunk.",
	"1840. The spelling has begun to go.",
	"1789. Nobody will ask. Nobody should.",
	"1066. You have gone too far.",
]
const TRAY := Vector3(0.12, 0.895, 0.02)
const BOARD := Vector3(-0.3, 0.9, 0.06)

var dips := 0

var _label: Node3D
var _paper: MeshInstance3D
var _year: Label3D
var _busy := false


func _ready() -> void:
	remember()
	var weld := BowlingAssembly.new()
	weld.rounded(Vector3(0.36, 0.045, 0.27), 0.012, TRAY + Vector3(0, 0.022, 0), "#e8e6dc r0.25")
	weld.box(Vector3(0.325, 0.004, 0.235), TRAY + Vector3(0, 0.0445, 0), "#7a431c r0.04")
	weld.rounded(Vector3(0.3, 0.012, 0.3), 0.004, BOARD + Vector3(0, 0.006, 0), "#6b4a2e r0.8")
	part(weld.build(), Vector3.ZERO)
	_label = pivot(BOARD + Vector3(0, 0.0135, 0))
	_paper = box(Vector3(0.12, 0.0012, 0.16), Vector3.ZERO, "#f0e8d2 r0.85", _label)
	var ink := Color("2a1c18")
	for line: Array in [["Château", "script", 0.024, -0.055], ["DE QUARANTE-QUATRE", "serif_bold", 0.0085, -0.03], ["GRAND CRU · BOTTLED WHERE GROWN", "serif", 0.0052, 0.052], ["FORTY-FOURTH ARRONDISSEMENT", "serif", 0.0052, 0.062]]:
		_flat(words(line[0], line[2], Vector3(0, 0.001, line[3]), ink, line[1], _label))
	_year = words("1931", 0.036, Vector3(0, 0.001, 0.014), Color("7a2418"), "serif_bold", _label)
	_flat(_year)
	handle("Dip the label in the tea", Vector3(0.75, 0.16, 0.36), Vector3(-0.08, 0.95, 0.04), func(_by: Player) -> void: dip())
	_show()


func _flat(line: Label3D) -> void:
	line.rotation.x = -PI / 2.0
	line.visibility_range_end = 5.0
	RomeStreet.paint(line)


func dip() -> void:
	if _busy:
		return
	_busy = true
	sound("jazz_cellar_dip", TRAY, -9.0, randf_range(0.93, 1.07))
	var home := BOARD + Vector3(0, 0.0135, 0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_label, ^"position", TRAY + Vector3(0, 0.12, 0), 0.35)
	tween.tween_property(_label, ^"position", TRAY + Vector3(0, 0.044, 0), 0.25)
	tween.tween_callback(func() -> void:
		dips = (dips + 1) % YEARS.size()
		_show())
	tween.tween_interval(0.5)
	tween.tween_property(_label, ^"position", TRAY + Vector3(0, 0.12, 0), 0.25)
	tween.tween_property(_label, ^"position", home, 0.35)
	await tween.finished
	_busy = false
	Captions.say(self, SAID[dips])


func _show() -> void:
	_year.text = str(YEARS[dips])
	var old := float(dips) / (YEARS.size() - 1)
	_paper.material_override = Blocks.material("#%s r0.9" % Color("f0e8d2").lerp(Color("7d5a30"), old * 0.85).to_html(false))
	for line: Node in _label.get_children():
		if line is Label3D:
			(line as Label3D).modulate.a = 1.0 if old < 0.5 else 0.9
	_label.rotation.y = dips * 0.11 - 0.1


func capture() -> Variant:
	return dips


func restore(state: Variant) -> void:
	dips = posmod(int(state), YEARS.size())
	_show()
