class_name RomeStreetBones
extends Prop
## Knucklebones on a doorstep, for nuts. Every dog and every six puts a nut in the pot.
## Venus, when all four are different, takes the lot. Someone unseen plays too, when
## nobody is looking.

const FACES: Array[int] = [1, 3, 4, 6]
const START := 12
const TOP := 0.3
const NAMES := {"venus": "Venus! All four different. The pot is yours.", "dogs": "Four dogs. The worst throw there is, and Rome’s most common."}

var nuts := START
var theirs := START
var pot := 4
var faces: Array[int] = [1, 3, 6, 4]
var throws := 0

var _station: PropStation
var _bones: Array[Node3D] = []
var _piles: Array[Node3D] = []
var _shaking := 0.0
var _flying := false
var _rattle := 0.0


func _ready() -> void:
	remember()
	_station = station("Play knucklebones", "Hold [Space]  Shake the bones      Let go to throw", Vector3(1.0, 0.45, 0.6), Vector3(0, TOP + 0.1, 0), Vector3(0, 1.0, 0.62), Vector3(0, TOP, 0.0))
	_station.field_of_view = 52.0
	_station.began.connect(func() -> void: set_process(true))
	_station.finished.connect(_stop)
	for i: int in 4:
		var bone := pivot(Vector3.ZERO)
		var made := BowlingAssembly.new() # An ankle bone: a waisted block with four different long sides.
		made.rounded(Vector3(0.034, 0.018, 0.017), 0.006, Vector3.ZERO, "#e2d3b0 r0.45")
		for x: float in [-0.013, 0.013]:
			made.ball(Vector3(0.015, 0.022, 0.02), Vector3(x, 0.001, 0), "#e2d3b0 r0.45", Vector3.ZERO, 10)
		made.ball(Vector3(0.016, 0.007, 0.01), Vector3(0, 0.0085, 0), "#b89f74 r0.6", Vector3.ZERO, 8)
		made.ball(Vector3(0.012, 0.01, 0.005), Vector3(0, 0, 0.0085), "#c8b084 r0.6", Vector3.ZERO, 8)
		part(made.build(), Vector3.ZERO, bone)
		_bones.append(bone)
	for i: int in 3:
		_piles.append(pivot(Vector3([-0.36, 0.36, 0.0][i], TOP, [0.13, -0.12, -0.19][i])))
	_lay()
	_count()
	set_process(false)


func _stop() -> void:
	set_process(false)
	_shaking = 0.0
	if not _flying:
		_lay()
	var rome := Rome.of(self)
	if rome != null and throws > 0:
		await get_tree().create_timer(5.0, false).timeout
		await rome.when_unseen(self, Vector3(0, TOP, 0), _their_turn)


## The other player's throw, found later.
func _their_turn() -> void:
	if _station.in_use():
		return
	_roll()
	var words_ := _score(false)
	_lay()
	_count()
	if words_ == NAMES.venus:
		sound("rome_street_nuts", Vector3(0, TOP, 0), -10.0)


func _process(delta: float) -> void:
	if _flying:
		return
	if _station.is_held():
		_shaking += delta
		_rattle -= delta
		if _rattle < 0.0:
			_rattle = 0.16
			sound("rome_street_bones", Vector3(0, TOP, 0.1), -14.0, randf_range(0.9, 1.2))
		for i: int in 4:
			var turn := _shaking * 13.0 + i * 1.7
			_bones[i].transform = Transform3D(Basis.from_euler(Vector3(turn, turn * 0.7, i)), Vector3(cos(turn) * 0.028, TOP + 0.2 + sin(_shaking * 24.0) * 0.015, 0.2 + sin(turn) * 0.028))
	elif _shaking > 0.0:
		_shaking = 0.0
		throw()


func throw() -> void:
	_flying = true
	_roll()
	throws += 1
	var from: Array = _bones.map(func(bone: Node3D) -> Vector3: return bone.position)
	var goals := _places()
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		for i: int in 4:
			var late := clampf(t * 1.25 - i * 0.07, 0.0, 1.0)
			var hop := absf(sin(late * PI * 1.5)) * 0.16 * (1.0 - late)
			_bones[i].position = (from[i] as Vector3).lerp(goals[i].origin, ease(late, 0.6)) + Vector3.UP * hop
			_bones[i].basis = goals[i].basis * Basis.from_euler(Vector3((1.0 - late) * (9.0 + i), 0, (1.0 - late) * 5.0)), 0.0, 1.0, 0.85)
	sound("rome_street_throw", Vector3(0, TOP, 0), -6.0)
	await tween.finished
	_flying = false
	Captions.say(self, _score(true), 3.4)
	_count()


func _roll() -> void:
	for i: int in 4: # The narrow sides come up less often.
		faces[i] = [1, 3, 3, 3, 3, 4, 4, 4, 4, 6].pick_random()


## Pays for what is lying there, and says it.
func _score(mine: bool) -> String:
	var kinds: Dictionary[int, bool] = {}
	for face: int in faces:
		kinds[face] = true
	var shown := "  ".join(faces.map(func(face: int) -> String: return ["", "I", "", "III", "IV", "", "VI"][face]))
	if kinds.size() == 4:
		if mine:
			nuts += pot
		else:
			theirs += pot
		pot = 0
		sound("rome_street_nuts", Vector3(0, TOP, 0), -6.0)
		_ante()
		return NAMES.venus
	var owed := faces.count(1) + faces.count(6)
	if mine:
		owed = mini(owed, nuts)
		nuts -= owed
	else:
		owed = mini(owed, theirs)
		theirs -= owed
	pot += owed
	if nuts == 0 or theirs == 0:
		var broke := nuts == 0
		nuts = START
		theirs = START
		pot = 4
		return shown + ".  You are out of nuts. A fresh pile was there all along." if broke else shown + ".  They are out of nuts. The step takes it well."
	if faces.count(1) == 4:
		return NAMES.dogs
	if owed == 0:
		return shown + ".  Nothing owed."
	return shown + ".  %s in the pot." % ("One nut" if owed == 1 else "%s nuts" % ["", "", "Two", "Three", "Four"][owed])


func _ante() -> void:
	for i: int in 2:
		if nuts > 1:
			nuts -= 1
			pot += 1
		if theirs > 1:
			theirs -= 1
			pot += 1


func _places() -> Array[Transform3D]:
	var made: Array[Transform3D] = []
	var dice := RandomNumberGenerator.new()
	dice.seed = throws * 7 + 3
	for i: int in 4:
		var face: float = {1: PI / 2.0, 3: 0.0, 4: PI, 6: -PI / 2.0}[faces[i]]
		var up := 0.0095 if faces[i] in [1, 6] else 0.011
		made.append(Transform3D(Basis(Vector3.UP, dice.randf() * TAU) * Basis(Vector3.RIGHT, face), Vector3(-0.13 + 0.085 * i + dice.randf_range(-0.015, 0.015), TOP + up, dice.randf_range(-0.03, 0.09))))
	return made


func _lay() -> void:
	var goals := _places()
	for i: int in 4:
		_bones[i].transform = goals[i]


func _count() -> void:
	for i: int in 3:
		for old: Node in _piles[i].get_children():
			old.queue_free()
		var made := BowlingAssembly.new()
		var many: int = [nuts, theirs, pot][i]
		var place := 0
		var layer := 0
		var left := mini(many, 40)
		while left > 0: # Heaped in rings, each smaller than the one below.
			var ring := maxi(8 - layer * 3, 1)
			for j: int in mini(ring, left):
				var turn := TAU * j / ring + layer
				var wide := 0.012 + 0.0042 * ring if ring > 1 else 0.0
				made.ball(Vector3(0.026, 0.023, 0.024), Vector3(cos(turn) * wide, 0.011 + layer * 0.017, sin(turn) * wide), ["#8a5a34 r0.6", "#9c6a3e r0.6"][place % 2], Vector3(0, place * 50, 20), 8)
				place += 1
			left -= ring
			layer += 1
		if many > 0:
			part(made.build(), Vector3.ZERO, _piles[i])
		Blocks.light_from_probes(_piles[i])


func capture() -> Dictionary:
	return {"nuts": nuts, "theirs": theirs, "pot": pot, "faces": faces, "throws": throws}


func restore(state: Dictionary) -> void:
	nuts = int(state.get("nuts", START))
	theirs = int(state.get("theirs", START))
	pot = int(state.get("pot", 4))
	throws = int(state.get("throws", 0))
	var saved: Array = state.get("faces", faces)
	faces.assign(saved.map(func(one: Variant) -> int: return int(one)))
	_lay()
	_count()
