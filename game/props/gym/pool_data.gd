class_name GymPoolData
## Measures of the pool that its scripts share with tools/floors/gym_pool.py and
## pool_water.gdshaderinc. Heights count from the lowest storey's floor.

## Middle, size and side of each window under water.
const WINDOWS: Array[Array] = [
	[Vector3(10.46, 1.95, -10.0), Vector2(2.6, 2.3), "west"],
	[Vector3(10.46, 1.95, -7.0), Vector2(2.6, 2.3), "west"],
	[Vector3(10.46, 1.95, -4.0), Vector2(2.6, 2.3), "west"],
	[Vector3(10.46, 2.2, -1.35), Vector2(1.1, 1.1), "west"],
	[Vector3(10.46, 2.65, 0.75), Vector2(0.9, 0.9), "west"],
	[Vector3(12.45, 1.95, -12.64), Vector2(2.6, 2.3), "north"],
	[Vector3(16.25, 1.95, -12.64), Vector2(2.6, 2.3), "north"],
]

## The same as LAMPS in the shaders.
const LAMPS: Array[Vector3] = [
	Vector3(18.1, 2.5, -10.0), Vector3(18.1, 2.5, -5.0), Vector3(18.1, 2.7, 0.0), Vector3(18.1, 3.25, 5.0),
	Vector3(18.1, 3.25, 9.5), Vector3(10.6, 3.25, 4.0), Vector3(10.6, 3.25, 8.5), Vector3(14.35, 1.9, -12.5),
]
