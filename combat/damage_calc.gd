class_name DamageCalc
## Damage formula from GameDesign/08_Combat_System.md.

const CRIT_MULTIPLIER := 1.6
const OPENING_MULTIPLIER := 1.3
const VARIANCE := 0.04


static func mitigation(defence: float) -> float:
	return 100.0 / (100.0 + maxf(defence, 0.0))


static func compute(hit: HitInfo, defence: float, in_opening: bool, variance := 0.0) -> float:
	var amount := hit.power * hit.multiplier * mitigation(defence)
	if hit.critical:
		amount *= CRIT_MULTIPLIER
	if in_opening:
		amount *= OPENING_MULTIPLIER
	return amount * (1.0 + variance)


static func roll(hit: HitInfo, defence: float, in_opening: bool) -> float:
	return compute(hit, defence, in_opening, randf_range(-VARIANCE, VARIANCE))
