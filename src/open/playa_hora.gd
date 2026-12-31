class_name PlayaHora
extends Node3D
## Los estacionamientos por hora de las ciudades andan como los de alla: se deja el auto entre las rayas, sube una placa que traba la rueda,
## y al volver a subir se cobra lo que estuvo y la placa baja. Lo que falta pagar viaja en la ficha del auto (`playa`), asi que queda guardado.

const MEDIA := 2.0               ## cada 30 minutos
const TOPE := 12.0               ## maximo por dia
const SUBE := 3.0                ## segundos hasta que sube la placa

var world: Node3D
var _placas := {}                ## uid -> [malla, cuanto subio, espera]
var _t := 0.0


static func de(w: Node3D) -> PlayaHora:
	var o := PlayaHora.new()
	o.name = "PlayaHora"
	o.world = w
	w.add_child(o)
	return o


## El lugar entre rayas donde esta parado algo: {"id", "at", "f"} o vacio. Mismas cuentas que `ShibStreet._estaciona`.
static func lugar(p: Vector3) -> Dictionary:
	var w: Ward = ShibuyaPlan.cur
	if w == null: return {}
	var l := Vector2(p.x - w.origin.x, p.z - w.origin.z)
	var a: Array = w.data.get("autos", [])
	for i in a.size():
		var v: Array = a[i]
		var f := Vector2(cos(v[2]), sin(v[2]))
		var d := l - Vector2(v[0], v[1])
		var n := int(v[3])
		var lado := d.dot(Vector2(-f.y, f.x)) / 2.6 + n * 0.5
		if absf(d.dot(f)) > 2.2 or lado < 0.0 or lado >= n: continue
		return {"id": "%s:%d:%d" % [w.id, i, int(lado)], "f": Vector3(f.x, 0, f.y)}
	return {}


static func precio(minutos: float) -> float:
	var dias := floorf(minutos / 1440.0)
	return dias * TOPE + minf(TOPE, maxf(1.0, ceilf((minutos - dias * 1440.0) / 30.0)) * MEDIA)


func deja(uid: String, v: Vehicle) -> void:
	if uid == "job" or v == null or v.config.two_wheels or not world.in_tokyo() or Life.free_mode(): return
	var c := Life.garage.car(uid)
	var q := lugar(v.global_position)
	if c.is_empty() or c.has("playa") or q.is_empty(): return
	c["playa"] = {"id": q.id, "t": Life.s.minutes}
	Life.notify("Estacionamiento por hora", "%s cada 30 minutos, máximo %s por día. Pagás al volver." % [Life.money(MEDIA), Life.money(TOPE)])


func retira(uid: String) -> void:
	var c := Life.garage.car(uid) if uid != "job" else {}
	if not c.has("playa"): return
	var m := maxf(0.0, Life.s.minutes - float(c.playa.t))
	var va := precio(m)
	c.erase("playa")
	AudioManager.ui("beep_high", -8.0)
	if Life.bank.can(va):
		Life.bank.pay(va, "Estacionamiento")
		Life.notify("Estacionamiento pagado", "%s por %s. La placa baja: ya podés salir." % [Life.money(va), "%d h %02d min" % [int(m / 60.0), int(m) % 60]], "good")
	else:
		Life.bank.bill("Estacionamiento", va)
		Life.notify("Estacionamiento sin pagar", "No te alcanzó: te queda la cuenta de %s." % Life.money(va), "bad")


func _process(dt: float) -> void:
	for u: String in _placas.keys():
		var e: Array = _placas[u]
		var va := 1.0 if Life.garage.car(u).has("playa") and world.fleet.cars.has(u) else 0.0
		if va > 0.0 and e[2] > 0.0:
			e[2] -= dt
			continue
		if e[1] == va:
			if va == 0.0:
				e[0].queue_free()
				_placas.erase(u)
			continue
		if va > 0.0 and e[1] == 0.0: AudioManager.at(self, "door", e[0].global_position, -10.0)
		e[1] = move_toward(e[1], va, dt * 0.8)
		(e[0].get_child(0) as Node3D).rotation.x = e[1] * deg_to_rad(27.0)
	_t -= dt
	if _t > 0.0: return
	_t = 0.5
	for u: String in world.fleet.cars:
		if not Life.garage.car(u).has("playa"): continue
		var v: Vehicle = world.fleet.cars[u]
		if _placas.has(u):      # se lo llevo la grua: se paga igual
			if is_instance_valid(v) and v.global_position.distance_to(_placas[u][0].global_position) > 6.0: retira(u)
			continue
		if is_instance_valid(v) and world.fleet.driving != v: _pone(u, v)


## La placa amarilla y negra, entre las ruedas, con la bisagra del lado de afuera.
func _pone(u: String, v: Vehicle) -> void:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var b := MeshBuffer.new()
	var an: float = v.config.size.x + 0.62      # asoma a los costados, para que se vea
	for k in 10:
		b.box(Transform3D(Basis.IDENTITY, Vector3((k - 4.5) * an / 10.0, 0.015, -0.21)), Vector3(an / 10.0, 0.03, 0.42), Color(0.85, 0.58, 0.02) if k % 2 == 0 else Color(0.03, 0.03, 0.035), true)
	mi.mesh = Models.mesh_from({WorldMaterials.get_role("matte"): b})
	mi.visibility_range_end = 60.0
	n.add_child(mi)
	var gris := StandardMaterial3D.new()
	gris.albedo_color = Color(0.16, 0.16, 0.17)
	gris.roughness = 0.6
	var base := MeshInstance3D.new()
	var q := BoxMesh.new()
	q.size = Vector3(an + 0.16, 0.035, 0.52)
	base.mesh = q
	base.position = Vector3(0, 0.012, -0.21)
	base.material_override = gris
	base.visibility_range_end = 60.0
	n.add_child(base)
	add_child(n)
	var at := v.global_transform * Vector3(0, 0, v.config.axle_r - 0.45)
	at.y = ShibuyaPlan.height(at.x, at.z)
	n.global_transform = Transform3D(Basis(Vector3.UP, v.global_rotation.y), at)
	_placas[u] = [n, 0.0, SUBE]
