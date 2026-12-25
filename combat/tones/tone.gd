class_name Tone
## The Tones built so far. Colours follow GameDesign/14_Visual_Art_Direction.md.

enum Type { TIDE, VOLT, GALE, EMBER }

const COLOURS: Dictionary[Type, Color] = {
	Type.TIDE: Color("2ea8e0"), Type.VOLT: Color("b78cff"), Type.GALE: Color("8fe3b0"),
	Type.EMBER: Color("ff8a3c"),
}
const NAMES: Dictionary[Type, String] = {Type.TIDE: "Tide", Type.VOLT: "Volt", Type.GALE: "Gale", Type.EMBER: "Ember"}
const SOUNDS: Dictionary[Type, StringName] = {Type.TIDE: &"splash", Type.VOLT: &"zap", Type.GALE: &"wind", Type.EMBER: &"fire"}

const VOLT_COMPOSURE := 14.0
const VOLT_WET_BONUS := 2.0
const GALE_PUSH := 9.0
const SOAK_TIME := 4.0
const BURN_TIME := 4.0
const BURN_MULTIPLIER := 0.14


## Delivers one hit with the Tone's own side effect.
static func strike(enemy: Enemy, tone: Type, hit: HitInfo, from: Vector3) -> void:
	match tone:
		Type.VOLT:
			hit.from_volt = true
			hit.composure += VOLT_COMPOSURE * (VOLT_WET_BONUS if enemy.is_wet() else 1.0)
		Type.GALE:
			var away := enemy.global_position - from
			away.y = 0.0
			hit.knockback = away.normalized() * GALE_PUSH
	enemy.hurtbox.receive(hit)
	if tone == Type.TIDE:
		enemy.soak(SOAK_TIME)
	elif tone == Type.EMBER:
		enemy.ignite(burn_from(hit), BURN_TIME)


## What each tick of a fire does, from the hit that lit it.
static func burn_from(hit: HitInfo) -> HitInfo:
	var burn := HitInfo.new()
	burn.source = hit.source
	burn.power = hit.power
	burn.multiplier = BURN_MULTIPLIER
	return burn
