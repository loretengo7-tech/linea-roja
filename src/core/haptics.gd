class_name Haptics
## Vibracion haptica (Core Haptics en iOS). No hace nada si el jugador la desactivo.

static var _last := 0


static func pulse(ms: int, strength: float = 0.5, min_gap_ms: int = 60) -> void:
	if not SaveSystem.setting("haptics"):
		return
	var now := Time.get_ticks_msec()
	if now - _last < min_gap_ms:
		return
	_last = now
	Input.vibrate_handheld(ms, clampf(strength, 0.05, 1.0))
