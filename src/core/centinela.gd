class_name Centinela
extends RefCounted
## Se entera de que el sistema cerro el juego de golpe (falta de memoria, falla de la grafica) y arranca mas liviano la vez siguiente.
## Mientras se juega, un archivo chico dice "jugando"; al pasar a segundo plano dice "fondo" y al salir "fin". Si al abrir dice
## "jugando", la vez pasada no se salio: se cayo. No puede usar SaveSystem: Estilo lo consulta antes de que exista.
##   1 caida: arboles livianos, un nivel menos y sombras mas cortas.   2 o mas: ademas mundo pintado (el estilo de siempre) y calidad Bajo.
## Se perdona al elegir a mano el estilo o la calidad en Ajustes, o con una version nueva del juego.

const ARCHIVO := "user://centinela.json"
const CADA := 4.0

static var archivo := ARCHIVO
static var caidas := 0
static var recien := false            ## se cayo la ultima vez que se uso
static var ultimo := {}               ## datos de esa caida, para el informe
static var forzar := false            ## pruebas: tratar a este equipo como un telefono
static var _leido := false
static var _d := {}
static var _t := 0.0
static var _menos := 1.0e9


static func _movil() -> bool: return forzar or OS.get_name() in ["Android", "iOS"]


static func leer(version: String) -> void:
	if _leido:
		return
	_leido = true
	if not _movil():
		return
	var j: Variant = {}
	if FileAccess.file_exists(archivo):
		j = JSON.parse_string(FileAccess.get_file_as_string(archivo))
		if not j is Dictionary:
			j = {}
	ultimo = j.get("ultimo", {}) if j.get("ultimo") is Dictionary else {}
	caidas = int(j.get("caidas", 0)) if j.get("ver", "") == version else 0
	if j.get("estado", "") == "jugando":
		recien = true
		caidas += 1
		ultimo = j.duplicate()
		ultimo.erase("ultimo")
	_d = {"ver": version, "estado": "jugando", "caidas": caidas, "ultimo": ultimo, "donde": "inicio", "equipo": OS.get_model_name(), "seg": Time.get_ticks_msec() / 1000}
	_guardar()


## Lo llama GraphicsSettings en cada cuadro. `donde` vacio: en el menu.
static func latido(dt: float, donde: String, version: String, extra: Callable) -> void:
	if not _movil():
		return
	_t -= dt
	if _t > 0.0:
		return
	_t = CADA
	var libre := float(OS.get_memory_info().get("available", -1)) / 1048576.0
	if libre > 0.0:
		_menos = minf(_menos, libre)
	_d.merge({"ver": version, "estado": "jugando", "caidas": caidas, "ultimo": ultimo, "donde": donde, "seg": Time.get_ticks_msec() / 1000,
		"libre": int(libre), "libre_min": int(_menos) if _menos < 1.0e8 else -1}, true)
	_d.merge(extra.call(), true)
	_guardar()


static func estado(e: String) -> void:
	if not _movil() or _d.is_empty() or _d.get("estado") == e:
		return
	_d["estado"] = e
	_t = 0.0
	_guardar()


static func perdonar() -> void:
	caidas = 0
	_d["caidas"] = 0
	if _movil():
		_guardar()


static func _guardar() -> void:
	var destino := archivo + ".tmp" if OS.get_name() == "iOS" else archivo
	var f := FileAccess.open(destino, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_d))
		f.close()
		if destino != archivo:
			var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(destino), ProjectSettings.globalize_path(archivo))
			if err != OK:
				push_warning("Centinela: error de escritura %s" % err)


static func diagnostico() -> String:
	if not ultimo.is_empty():
		return informe()
	return "Sin cierre registrado. Sesión actual · %s · %s · %s · juego %s MB · video %s MB · calidad %s" % [_d.get("ver", "?"), _d.get("equipo", "?"), _d.get("donde", "inicio"), _d.get("juego", "?"), _d.get("video", "?"), _d.get("nivel", "?")]


static func informe() -> String:
	if ultimo.is_empty():
		return ""
	return "Akai Yoru %s · %s · %s · RAM %s MB (libre en última muestra %s, mínimo %s) · juego %s MB, video %s MB · calidad %s, estilo %s · en %s a los %s s" % [ultimo.get("ver", "?"), ultimo.get("equipo", "?"), ultimo.get("placa", "?"),
		ultimo.get("ram", "?"), ultimo.get("libre", "?"), ultimo.get("libre_min", "?"), ultimo.get("juego", "?"), ultimo.get("video", "?"), ultimo.get("nivel", "?"), ultimo.get("estilo", "?"), ultimo.get("donde", "?"), int(ultimo.get("seg", 0))]
