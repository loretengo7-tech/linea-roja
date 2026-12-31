class_name PaisSitios
extends Node3D
## Arma los lugares famosos al acercarse y los suelta al irse, de a poco para que no se note al manejar. Lleva tambien a la gente que
## los visita y los puntos para usar (foto, sello, altar, galletas para los ciervos).

const VE := {"haneda": 1500.0, "kansai": 1500.0, "chitose": 1500.0, "fukuokaap": 1500.0, "sendai": 1500.0, "himeji": 1300.0, "osakajo": 1300.0, "nachi": 1200.0, "nara": 900.0, "matsumoto": 1300.0, "hirosaki": 900.0, "sado": 900.0, "enoden": 900.0}
const LEJOS := 640.0
const GENTE := 120.0

## Los caminos del sitio con la forma que espera la multitud.
class Senda extends ShibGraph:
	var pts: Array = []
	var _s: PaisSitio
	static func de(s: PaisSitio) -> Senda:
		var g := Senda.new()
		for l: PackedVector3Array in s.sendas:
			var a := g.pts.size()
			var n := int((l.size() - 1) / 3.0) + 1
			for i in n:
				g.pts.append(l[i * 3])
				g.ped.append(Vector2(l[i * 3].x, l[i * 3].z))
				g.hub.append(1.0)
				var w := PackedInt32Array()
				if i > 0:
					w.append_array([a + i - 1, -1])
				if i < n - 1:
					w.append_array([a + i + 1, -1])
				g.ways.append(w)
			for i: int in [a, g.pts.size() - 1]:      # se une con el camino que toque
				for j in a:
					if (g.pts[j] as Vector3).distance_squared_to(g.pts[i]) < 7.0:
						g.ways[i].append_array([j, -1])
						g.ways[j].append_array([i, -1])
						break
		return g
	func _build() -> void: pass
	func spot(i: int) -> Vector3: return pts[i]
	func loc(p: Vector3) -> Vector2: return Vector2(p.x, p.z)
	func cross_node(_c: int) -> int: return 0

var hechos: Dictionary = {}      ## id -> PaisSitio
var _air := Pausa.new()
var _arma: PaisSitio
var folk: ShibFolk
var _de := ""                    ## sitio que visita la gente
var _clock := 0.0
var _mira := 0.0


static func dist(s: Dictionary, p: Vector3) -> float:
	var a := Vector2(s.o[0], s.o[2])
	var b := a + Vector2(s.f[0], s.f[1]) * float(s.l)
	return Vector2(p.x, p.z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), a, b))


## Una vez por cuadro.
func tick(p: Vector3, dt: float) -> void:
	_mira -= dt
	if _arma:
		_air.hasta = Time.get_ticks_usec() + 1800
		_air.sigue.emit()
		if _arma.listo:
			_arma = null
	if _mira <= 0.0:
		_mira = 0.4
		var cual: Dictionary = {}
		var cd := INF
		for s: Dictionary in Pais.sitios + Paradores.lista:
			var d := dist(s, p)
			var v: float = VE.get(s.id, LEJOS)
			if hechos.has(s.id):
				if d > v + 140.0 and hechos[s.id] != _arma:
					Barre.saca(hechos[s.id])
					hechos.erase(s.id)
			elif d < v and d < cd:
				cd = d
				cual = s
		if _arma == null and not cual.is_empty() and Adelanto.listo(Models.hojas()):
			_arma = _nuevo(cual)
			hechos[cual.id] = _arma
			add_child(_arma)
			_air.hasta = Time.get_ticks_usec() + 1800
			_arma.armar(_air)


static func _nuevo(s: Dictionary) -> PaisSitio:
	var o := Parador.new() if Paradores.es(s) else Aeropuerto.new() if Aeropuerto.es(s) else SitioFotos.new() if SitioFotos.new_para(s) else PaisSitio.new()
	o.sitio = s
	return o


func build_now(p: Vector3) -> void:
	_air.hasta = 0x7FFFFFFFFFFFFFFF
	if _arma:
		_air.sigue.emit()
		_arma = null
	for s: Dictionary in Pais.sitios + Paradores.lista:
		if not hechos.has(s.id) and dist(s, p) < float(VE.get(s.id, LEJOS)):
			var o := _nuevo(s)
			hechos[s.id] = o
			add_child(o)
			o.armar()


func gente(p: Vector3, dt: float, w: OpenWorld) -> void:
	var cual := ""
	for k: String in hechos:
		if hechos[k].listo and dist(hechos[k].sitio, p) < GENTE and (k == _de or Adelanto.listo(ShibFolk.files())):
			cual = k
	if cual != _de:
		_de = cual
		if folk:
			folk.queue_free()
			folk = null
		if cual != "":
			var g := Senda.de(hechos[cual])
			if g.pts.size() < 4:
				return
			Look.yukatas = 0.75 if cual == "matsuri" else 0.06      # al festival se va de yukata
			folk = ShibFolk.new()
			folk.top_level = true
			add_child(folk)
			folk.setup(g)
			folk.cap = [8, 14, 20, 28][GraphicsSettings.level]
			if hechos[cual] is Aeropuerto: (hechos[cual] as Aeropuerto).pasajeros(folk)
			folk.prime(p, w.sky.state.get("rain", 0.0))
			Adelanto.suelta(ShibFolk.files())
	if folk:
		_clock += dt
		folk.tick(dt, _clock, p, w.sky.state.get("rain", 0.0))
		var car: Vehicle = w.fleet.driving
		folk.part(w.walker.global_position if car == null else Vector3(p.x, -99, p.z), w.net.duo.partner_at(), car, car.config.size if car else Vector3.ZERO)


# ---------------------------------------------------------------- puntos para usar

## Punto de un hito, sobre el suelo.
static func puntos() -> Array:
	var o := []
	for s: Dictionary in Paradores.lista: o.append_array(Parador.puntos_de_uso(s))
	for s: Dictionary in Pais.sitios:
		var w := SitioWard.new(s)
		var l := Vector3(s.o[0], s.o[1], s.o[2])
		if Aeropuerto.es(s):
			o.append_array(Aeropuerto.puntos_aire(s))
			continue
		for h: Array in s.hitos:
			var at := Vector3(l.x + float(h[1]), 0, l.z + float(h[2]))
			at.y = Pais.height(at.x, at.z)
			var t := Transform3D(Basis(Vector3.UP, atan2(float(h[3]), float(h[4]))), at)
			if h[0] == "cartel_sitio":
				o.append([t * Vector3(0, 1.2, 1.6), "Sellar el cuaderno de viaje", "sello", {"s": s.id}, 3.2])
			elif NatureMarks.PUNTOS.has(h[0]):
				o.append_array(NatureMarks.puntos_de(h[0], t, h))
		for q: Array in JapanMarks.spots_of(w):
			q[0].y = Pais.height(q[0].x, q[0].z) + (q[0].y - w.at(q[0].x - l.x, q[0].z - l.z, 0.0).y)
			o.append(q)
	return o
