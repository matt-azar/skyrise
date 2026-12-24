extends HauntedSleep
## The guest room's book, open on the desk. It gains a page after a night here.

func _ready() -> void:
	var book := pivot(Vector3.ZERO)
	rounded(Vector3(0.44, 0.012, 0.3), 0.004, Vector3(0, 0.006, 0), "#2a1a1c r0.6", book)
	for side: float in [-1.0, 1.0]:
		var leaves := pivot(Vector3(side * 0.105, 0.018, 0), book)
		leaves.rotation.z = side * -0.05
		rounded(Vector3(0.205, 0.016, 0.275), 0.004, Vector3.ZERO, "#e2d6b8 r0.95", leaves)
		for i: int in 9:
			box(Vector3(0.14 - 0.03 * ((i * 7) % 3), 0.0006, 0.0025), Vector3(-0.015, 0.0084, -0.1 + i * 0.023), "#4a4038 r1", leaves)
	box(Vector3(0.012, 0.002, 0.33), Vector3(0.012, 0.028, 0.01), "haunted_velvet_plum", book)
	fuse(book)
	handle("Read the guest book", Vector3(0.44, 0.08, 0.3), Vector3(0, 0.04, 0), func(player: Player) -> void:
		var home := house()
		sound("page", Vector3.ZERO, -8.0)
		read(player, "guest_book_after" if home != null and int(home.memory.get("sleep_nights", 0)) > 0 else "guest_book", Vector3(0, 0.04, 0)))
