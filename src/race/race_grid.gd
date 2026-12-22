class_name RaceGrid
## Posiciones de la grilla de largada (compartidas entre el horneado y la carrera).

static func slot_distance(slot: int) -> float:
	return 9.0 + slot * 8.0


static func slot_lateral(slot: int, half_width: float) -> float:
	return (-1.0 if slot % 2 == 0 else 1.0) * half_width * 0.42
