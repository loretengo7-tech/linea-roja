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
static var avisos := 0                ## veces que hubo que soltar memoria en esta sesion
static var poca := false              ## Android no avisa: se mira lo que queda libre
const POCA := 260.0                   ## MB


static func _movil() -> bool: return forzar or OS.get_name() in ["Android", "iOS"]


static func leer(version: String) -> void:
	if _leido:
		return
	_leido = true
	if not _movil() or not FileAccess.file_exists(archivo):
		return
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(archivo))
	if not j is Dictionary:
		return
	ultimo = j.get("ultimo", {}) if j.get("ultimo") is Dictionary else {}
	caidas = int(j.get("caidas", 0)) if j.get("ver", "") == version else 0
	if j.get("estado", "") == "jugando":
		recien = true
		caidas += 1
		ultimo = j.duplicate()
		ultimo.erase("ultimo")
	_d = {"ver": version, "estado": "fin", "caidas": caidas, "ultimo": ultimo}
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
		poca = OS.get_name() == "Android" and libre < POCA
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


## Se escribe aparte y se cambia de nombre: si el telefono cierra el juego a mitad de la escritura, queda la nota anterior y no una cortada.
static func _guardar() -> void:
	var f := FileAccess.open(archivo + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(_d))
	f.close()
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(archivo + ".tmp"), ProjectSettings.globalize_path(archivo)) != OK:
		f = FileAccess.open(archivo, FileAccess.WRITE)
		if f: f.store_string(JSON.stringify(_d))


static func informe() -> String:
	if ultimo.is_empty():
		return ""
	return "Akai Yoru %s · %s · %s · RAM %s MB (libre al cerrarse %s, mínimo %s) · juego %s MB, video %s MB · calidad %s, estilo %s · en %s a los %s s · avisos de memoria %s" % [ultimo.get("ver", "?"), ultimo.get("equipo", "?"), ultimo.get("placa", "?"),
		ultimo.get("ram", "?"), ultimo.get("libre", "?"), ultimo.get("libre_min", "?"), ultimo.get("juego", "?"), ultimo.get("video", "?"), ultimo.get("nivel", "?"), ultimo.get("estilo", "?"), ultimo.get("donde", "?"), int(ultimo.get("seg", 0)), int(ultimo.get("avisos", 0))]
