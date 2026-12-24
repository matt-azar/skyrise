extends Prop
## A sculpture on a plinth, made to be turned: it stands on a bearing and runs
## on for a while after a push. The plinth is the prop's boxes.

const SLOWS := 0.35 # Share of its speed lost each second.
const TOP := 0.92 # Of the plinth.

## "tower" or "moon".
@export var form := "tower"
@export var title := ""
@export var artist := ""
@export var year := ""

var speed := 0.0 # Radians a second.

var _turns: Node3D


func _ready() -> void:
	_turns = pivot(Vector3(0, TOP, 0))
	if form == "tower": # Floors turned a little each, so a push seems to wind it upward.
		var made := ArtMesh.new()
		for i: int in 30:
			var wide := lerpf(0.27, 0.15, i / 29.0)
			made.block(Vector3(0, 0.03 + i * 0.03, 0), Vector3(wide, 0.024 if i % 5 else 0.029, wide),
					"#c0904a r0.26 m0.75" if i % 5 else "#5c4224 r0.4 m0.6", Basis(Vector3.UP, i * 0.085), true)
		part(made.finish(ArtMesh.material("pins")), Vector3.ZERO, _turns)
	else:
		var ring: Array[Vector3] = []
		for i: int in 49:
			var angle := TAU * i / 48.0
			ring.append(Vector3(sin(angle) * 0.3, 0.37 - cos(angle) * 0.3, 0))
		tube(ring, 0.055, "#4a3524 r0.32 m0.65", _turns)
		ball(0.085, Vector3(0, 0.51, 0), "#d9ab5c r0.18 m0.8", _turns)
		cylinder(0.004, 0.08, Vector3(0, 0.615, 0), "#d9ab5c r0.3 m0.8", _turns)
	ArtMesh.label(self, title, artist + ", " + year, Vector3(0, 0.8, 0.2005))
	handle("Give it a push", Vector3(0.6, 0.95, 0.45), Vector3(0, TOP + 0.47, 0), func(_player: Player) -> void: push())
	set_process(false)


func push() -> void:
	speed = minf(speed + 1.6, 4.0)
	sound("greenhouse_creak", Vector3(0, TOP, 0), -24.0, 1.4)
	set_process(true)


func _process(delta: float) -> void:
	speed *= pow(1.0 - SLOWS, delta)
	_turns.rotation.y = wrapf(_turns.rotation.y + speed * delta, 0.0, TAU)
	if speed < 0.03:
		speed = 0.0
		set_process(false)
