class_name Entrant
extends RefCounted
## Estado de carrera de un auto.

var vehicle: Vehicle
var name := ""
var is_player := false
var ai: AIDriver
var progress := 0.0        ## metros desde la linea de largada, acumulados
var last_s := 0.0
var next_gate := 0         ## numero absoluto de checkpoint
var lap := 0               ## 0 antes de cruzar la linea por primera vez
var lap_start := 0.0
var lap_times: Array[float] = []
var best_lap := 0.0
var penalty := 0.0
var missed := 0
var lap_valid := true
var finished := false
var total_time := 0.0
var position := 1
var wrong_way := 0.0


func sort_key() -> float:
	return total_time - 1.0e7 if finished else -progress
