class_name Brawl
## Regelt, wer angreifen darf: höchstens so viele gleichzeitig, wie die Schwierigkeit erlaubt.
## So bleibt ein volles Getümmel lesbar.

static var _turn := {} ## Gegner -> Zeitpunkt, bis zu dem sein Angriff gilt


static func may(e: Node, seconds: float) -> bool:
	var now := Waves.time
	for other: Variant in _turn.keys():
		if not is_instance_valid(other) or _turn[other] < now:
			_turn.erase(other)
	if not _turn.has(e) and _turn.size() >= int(Balance.of("attackers")):
		return false
	_turn[e] = now + seconds
	return true


static func done(e: Node) -> void:
	_turn.erase(e)


static func clear() -> void:
	_turn.clear()


static func roll(key: String) -> bool:
	return randf() < float(Balance.of(key))
