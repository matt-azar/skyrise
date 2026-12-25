class_name ContinuityPicture
extends TapeArt
## What goes out between programs: sign-on, sign-off, and the card after it.

enum Mode { CARD, SIGN_ON, SIGN_OFF, DARK }

const SECONDS := 26.0

var mode := Mode.CARD
var time := 0.0


func _process(delta: float) -> void:
	super(delta)
	time += delta


func start(new_mode: Mode) -> void:
	mode = new_mode
	time = 0.0


func _draw() -> void:
	match mode:
		Mode.CARD:
			fill(NAVY)
			stripes(206)
			star(Vector2(240, 120), 40, 0.35)
			words("VESPER TELEVISION", Vector2(240, 162), 26, CREAM, "round")
			words("Our program will continue.", Vector2(240, 186), 14, ORANGE, "sign")
		Mode.SIGN_ON, Mode.SIGN_OFF:
			var part := clampf(time / SECONDS, 0.0, 1.0)
			var light := part if mode == Mode.SIGN_ON else 1.0 - part
			blend(FRAME, DUSK)
			draw_rect(FRAME, Color(0.03, 0.04, 0.1, 0.85 * (1.0 - light)))
			draw_circle(Vector2(240, lerpf(236, 118, light)), 34, ORANGE)
			skyline(262, 120, INK, 45, 0.18 * light)
			words("THIS IS CHANNEL 45, NEW YORK" if mode == Mode.SIGN_ON else "GOOD NIGHT FROM CHANNEL 45", Vector2(240, 46), 18, Color(CREAM, smoothstep(2.0, 4.0, time)), "sign")
			words("VESPER TELEVISION", Vector2(240, 72), 15, Color(CREAM, smoothstep(12.0, 14.0, time)), "sign")
		Mode.DARK:
			fill(INK)
			draw_circle(Vector2(240, 135), 1.5 + maxf(0.0, 40.0 * (1.0 - time * 3.0)), Color("#cfe0ff"))
			snow(clampf(time * 0.3, 0.0, 0.5))
