class_name StatCurves
## Level formulas from GameDesign/10_Progression_System.md.


static func xp_to_next(level: int) -> int:
	return roundi((100.0 + 40.0 * level + 6.0 * level * level) / 10.0) * 10


static func health(level: int) -> float:
	return 200.0 + 22.0 * (level - 1)


static func power(level: int) -> float:
	return 20.0 + 4.0 * (level - 1)


static func defence(level: int) -> float:
	return 20.0 + 3.0 * (level - 1)


static func enemy_defence(level: int) -> float:
	return 15.0 + 2.0 * (level - 1)


## Attack value that makes a x1.0 enemy hit cost an on-level player 12% of their health.
static func enemy_power(level: int) -> float:
	return 0.12 * health(level) / (100.0 / (100.0 + defence(level)))


## How much tougher enemies are than at level 1, so time to defeat stays steady.
static func enemy_health_scale(level: int) -> float:
	var now := power(level) * 100.0 / (100.0 + enemy_defence(level))
	return now / (power(1) * 100.0 / (100.0 + enemy_defence(1)))


## Points 1-20 count fully, 21-40 half, 41 and up a quarter.
static func soft_cap(points: float) -> float:
	return minf(points, 20.0) + 0.5 * clampf(points - 20.0, 0.0, 20.0) + 0.25 * maxf(points - 40.0, 0.0)
