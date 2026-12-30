class_name Chapuzon
extends Node3D
## Un auto que pisa un charco salpica para los costados: el agua llega a la vereda, moja al jugador si esta a pie y los peatones se frenan a mirar.
## Los charcos son los mismos que hacen saltar agua a las ruedas del jugador (VehicleFX.hay_charco).

const TOPE := 3                       ## salpicaduras a la vez
var _p: Array[GPUParticles3D] = []
var _hasta: PackedFloat32Array = []
var _clave := {}                      ## auto -> hasta cuando no vuelve a salpicar
var _reloj := 0.0


func _init() -> void:
	name = "Chapuzon"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	for i in TOPE:
		var p := VehicleFX._lluvia_de(64, 0.7, Color(0.80, 0.86, 0.93, 0.50), Vector2(0.045, 0.24), true)
		p.one_shot = true
		p.explosiveness = 0.8
		var m := p.process_material as ParticleProcessMaterial
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		m.emission_box_extents = Vector3(0.15, 0.03, 0.7)
		m.direction = Vector3(1, 0.55, 0)
		m.spread = 20.0
		add_child(p)
		_p.append(p)
		_hasta.append(0.0)


## Hasta donde llega el agua, en metros, segun la velocidad (m/s).
static func alcance(v: float) -> float: return clampf(0.7 + (v - 4.5) * 0.24, 0.0, 4.2) if v > 4.5 else 0.0


## El agua que le toca a alguien en `q`: `rueda` es donde se piso el charco, `lado` hacia afuera del auto. 0 a 1.
static func moja(q: Vector3, rueda: Vector3, lado: Vector3, adelante: Vector3, v: float) -> float:
	var d := q - rueda
	var a := alcance(v)
	var l := d.dot(lado)
	if a <= 0.0 or l < -0.1 or l > a or absf(d.dot(adelante)) > 1.5 or absf(d.y) > 1.6: return 0.0
	return 1.0 - 0.75 * l / a


## `pie`: donde camina el jugador (INF si no). `folk`: la gente del barrio o null. Devuelve cuanta agua le cayo al jugador.
func tick(dt: float, cam: Vector3, mojado: float, autos: Array, mio: Vehicle, pie: Vector3, folk: ShibFolk) -> float:
	_reloj += dt
	var cae := 0.0
	if mojado < 0.45 or GraphicsSettings.look == 0:
		return cae
	if mio and mio.linear_velocity.length() > 4.5:      # las gotas ya las hace VehicleFX
		for i in mini(4, mio.wheels.size()):
			var w := mio.wheels[i]
			if w.grounded and VehicleFX.hay_charco(w.contact):
				var b := mio.global_transform.basis
				_a_la_gente(folk, w.contact, b.x.normalized() * signf(mio.to_local(w.contact).x + 0.001), b.z.normalized(), mio.linear_velocity.length(), mio)
	for c: Dictionary in autos:
		var v := float(c.v)
		var xf: Transform3D = c.xf
		if v < 5.0 or xf.origin.distance_squared_to(cam) > 900.0: continue
		var ad := -xf.basis.z.normalized()
		var de := xf.basis.x.normalized()
		for s: float in [-1.0, 1.0]:
			var r := xf.origin + de * s * float(c.w) * 0.42 + ad * float(c.len) * 0.3
			if not VehicleFX.hay_charco(r): continue
			var k := [c.get("id", c.get("seed", 0)), roundi(r.x / 5.0), roundi(r.z / 5.0), s]
			if _reloj < float(_clave.get(k, 0.0)): continue
			_clave[k] = _reloj + 2.5
			_salta(r, de * s, ad, v)
			if pie.is_finite():
				var m := moja(pie, r, de * s, ad, v)
				if m > 0.0:
					cae = maxf(cae, m)
					AudioManager.at(self, "splash", pie, -7.0, 1.25)
			_a_la_gente(folk, r, de * s, ad, v, null)
	if _clave.size() > 200: _clave.clear()
	return cae


func _salta(r: Vector3, lado: Vector3, ad: Vector3, v: float) -> void:
	for i in TOPE:
		if _reloj < _hasta[i]: continue
		_hasta[i] = _reloj + 0.8
		var p := _p[i]
		p.global_transform = Transform3D(Basis(lado, Vector3.UP, lado.cross(Vector3.UP)), r + Vector3.UP * 0.06)
		var m := p.process_material as ParticleProcessMaterial
		m.initial_velocity_min = 1.0 + v * 0.10
		m.initial_velocity_max = minf(2.4 + v * 0.34, 8.0)
		p.restart()
		return


func _a_la_gente(folk: ShibFolk, r: Vector3, lado: Vector3, ad: Vector3, v: float, _mio: Vehicle) -> void:
	if folk == null: return
	for o in folk.folk:
		if o.i < 0 or o.down != 0 or o.crossing: continue
		var q := folk.at(o)
		if absf(q.x - r.x) > 4.5 or absf(q.z - r.z) > 4.5: continue
		if moja(q, r, lado, ad, v) > 0.0: folk.salpicado(o, r)
