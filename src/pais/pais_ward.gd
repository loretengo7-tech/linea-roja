class_name PaisWard
extends Ward
## El campo abierto entre las ciudades, visto como un barrio mas: asi el GPS, los autos y el mapa le preguntan lo mismo que a los
## demas. Las cuentas las hace Pais; aca no hay plano.

const INFO := {"name": "En ruta", "jp": "街道", "origin": Vector3.ZERO, "ids": ["pa", "pf", "pc"], "tower": 0, "map": Rect2(-1, -1, 2, 2), "station": Vector3.ZERO, "meet": Vector3.ZERO, "gate": [], "back": "Camino rural", "alley": "Campo abierto", "dear": 0.6, "sub": "Rutas, arrozales, sierras y costas", "labels": [], "streets": {}}
static var _vacio := {"names": [], "nodes": [], "edges": [], "venues": [], "homes": [], "houses": [], "screens": [], "cross": [], "signals": [], "ped": [], "pede": [], "pedw": "", "wires": [], "rails": [], "cells": [], "props": {"pole": [], "lamp": []}, "play": [-1e6, -1e6, 1e6, 1e6]}


func _init() -> void:
	super("pais", INFO)


func _read() -> void: data = _vacio
func is_open() -> bool: return true
func close() -> void: pass
func height(x: float, z: float) -> float:
	Pais.ensure()
	return Pais.suelo(x, z)
func inside(p: Vector3, _m := 0.0) -> bool: return Pais.placa(p.x, p.z) == null
func on_crossing(p: Vector3, m := 0.0) -> bool:
	for n: Array in Pais.nodos:
		if n[3] == "" and Vector2(n[0] - p.x, n[2] - p.z).length() < 9.0 + m:
			return true
	return false
func exits() -> Array: return []
func doors() -> Array: return []
func register(_v: Dictionary, _p: Dictionary) -> void: pass
func arrival() -> Vector3:
	var b := Pais.boca("muelle")
	return b[0] + b[1] * 40.0 + Vector3.UP * 0.3
func warm(_air: Pausa = null) -> void: build_streets()


func build_streets() -> void:
	if not streets.is_empty():
		return
	Pais.ensure()
	for t: Dictionary in Pais.tramos:
		streets.append({"name": t.n, "main": true, "w": Pais.ANCHO * 2.0 - 1.2, "a": t.a, "b": t.b, "pts": Pais.pts.slice(t.i0, int(t.i1) + 1)})


## Las calles de los alrededores alcanzan para buscar donde dejar un auto.
func lanes() -> Array:
	build_streets()
	return streets


## Ruta mas cercana: [tramo, punto exacto sobre el eje, metros].
func nearest_street(p: Vector3, _only_main := false) -> Array:
	Pais.ensure()
	var r := Pais.ruta(p.x, p.z)
	if r.z >= 0.0:
		var i := int(r.z)
		return [Pais.indice_de(i), Pais.pts[i].lerp(Pais.pts[i + 1], r.w), r.x]
	var best := [-1, p, INF]
	var c := Vector2i(floori(p.x / 32.0), floori(p.z / 32.0))
	for n in range(1, 40):      # anillos de baldosas hasta dar con una
		if best[2] < (n - 1) * 32.0:
			break
		for j in range(-n, n + 1):
			for k in (range(-n, n + 1) if absi(j) == n else [-n, n]):
				for i: int in Pais._rc.get(c + Vector2i(k, j), PackedInt32Array()):
					var d := Vector2(Pais.pts[i].x - p.x, Pais.pts[i].z - p.z).length()
					if d < best[2]:
						best = [i, Pais.pts[i], d]
	if best[0] >= 0:
		best[0] = Pais.indice_de(best[0])
		return best
	for i in range(0, Pais.pts.size(), 12):      # en medio de la nada
		var d := Vector2(Pais.pts[i].x - p.x, Pais.pts[i].z - p.z).length()
		if d < best[2]:
			best = [i, Pais.pts[i], d]
	best[0] = Pais.indice_de(best[0])
	return best


func street_name(p: Vector3) -> String:
	Pais.ensure()
	var n := Pais.nombre(p)
	return n if n != "" else info.alley


func address(p: Vector3) -> String: return "%s, %s" % [street_name(p), region(p)]


## El lugar que queda mas cerca, para el cartel de donde esta uno.
func region(p: Vector3) -> String:
	Pais.ensure()
	var c := Pais.cercano(p)
	return "Afueras de " + Pais.nombres[c[0]][0] if c[1] < 700.0 else "Camino a " + Pais.nombres[c[0]][0]


func surface(p: Vector3) -> String:
	Pais.ensure()
	return Pais.superficie(p)
