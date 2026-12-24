class_name AttackTurns
## Limits how many enemies attack at once: two in melee and one at range.

const MELEE := 2
const RANGED := 1

static var _melee: Array[Enemy] = []
static var _ranged: Array[Enemy] = []


static func request(enemy: Enemy, ranged := false) -> bool:
	var turns := _ranged if ranged else _melee
	for i in range(turns.size() - 1, -1, -1):
		if not is_instance_valid(turns[i]) or turns[i].health.is_dead:
			turns.remove_at(i)
	if turns.has(enemy):
		return true
	if turns.size() >= (RANGED if ranged else MELEE):
		return false
	turns.append(enemy)
	return true


static func release(enemy: Enemy) -> void:
	_melee.erase(enemy)
	_ranged.erase(enemy)
