class_name Combat
extends Node3D
## A quien alcanza un golpe, un tiro o un poder, y que le pasa. Junta peatones, multitud de los barrios, conductores, policias, autos,
## patrulleros y amigos conectados (solo si los dos aceptaron). Los chicos no se pueden apuntar ni golpear. Nadie muere: se caen y se levantan.

var world: OpenWorld
var _scream := 0.0


func setup(w: OpenWorld) -> void: world = w
func _process(dt: float) -> void: _scream -= dt


## Personas a menos de `r`: [clase, quien, lugar de los pies].
func people(p: Vector3, r: float) -> Array:
	var o := []
	for k in world.crowd.folk:
		if k.used and k.state != "down" and not k.h.look.has("kid") and k.pos.distance_to(p) < r:
			o.append(["walk", k, k.pos])
	for b in world.extras.people:
		if b.on and b.mode != "down" and b.pos.distance_to(p) < r:
			o.append(["body", b, b.pos])
	for b in world.echoes.people:
		if b.on and not b.mode in ["gone", "rise"] and b.pos.distance_to(p) < r:
			o.append(["eco", b, b.pos])
	if world.in_tokyo():
		for f in world.shib.folk.folk:
			if f.i >= 0 and (f.down == 0 or f.down == 3):
				var q := world.shib.folk.at(f)
				if q.distance_to(p) < r:
					o.append(["folk", f, q])
	for id: int in world.net.friends:
		var f: Dictionary = world.net.friends[id]
		if f.car == null and f.node.visible and world.net.fights(f) and f.to.is_finite() and f.to.distance_to(p) < r:
			o.append(["friend", id, f.node.global_position])
	return o


## Autos a menos de `r`: [clase, cual, lugar].
func cars(p: Vector3, r: float) -> Array:
	var o := []
	for c: Dictionary in world.traffic.list:
		if not c.has("gone") and c.xf.origin.distance_to(p) < r:
			o.append(["car", c, c.xf.origin])
	for q in world.heat.active():
		if q.position.distance_to(p) < r:
			o.append(["patrol", q, q.position])
	return o


## Lo primero que toca una linea: {} si nada. `fat` ensancha a las personas (ayuda de punteria y poderes gruesos).
func ray(from: Vector3, dir: Vector3, far: float, fat := 0.0) -> Dictionary:
	var best := {}
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * far, 1))
	if not hit.is_empty():
		far = hit.position.distance_to(from)
		best = {"kind": "wall", "ref": null, "pos": hit.position, "n": hit.normal, "d": far}
	for t: Array in people(from + dir * minf(far, 60.0) * 0.5, minf(far, 60.0) * 0.5 + 3.0):
		var d := dir.dot(t[2] + Vector3.UP * 0.95 - from)
		if d < 0.3 or d > far:
			continue
		var q := from + dir * d
		if Vector2(q.x - t[2].x, q.z - t[2].z).length() < 0.27 + fat and q.y > t[2].y - 0.1 - fat and q.y < t[2].y + 1.78 + fat:
			far = d
			best = {"kind": t[0], "ref": t[1], "pos": q, "n": -dir, "d": d}
	for t: Array in cars(from + dir * far * 0.5, far * 0.5 + 8.0):
		var b: Dictionary = t[1] if t[0] == "car" else t[1].box
		var xf: Transform3D = b.xf if t[0] == "car" else t[1].global_transform
		var inv := xf.affine_inverse()
		var q: Variant = AABB(Vector3(-b.w * 0.5, 0.15, -b.len * 0.5), Vector3(b.w, maxf(float(b.h) - 0.2, 0.8), b.len)).intersects_segment(inv * from, inv * (from + dir * far))
		if q != null:
			var g: Vector3 = xf * (q as Vector3)
			far = g.distance_to(from)
			best = {"kind": t[0], "ref": t[1], "pos": g, "n": -dir, "d": far}
	return best


## Golpea a una persona: cae para el lado de `push`. `crime` es el delito que cuenta ("" si ninguno).
func strike(kind: String, ref: Variant, push: Vector3, secs: float, crime: String, dmg := 14.0) -> void:
	var at := Vector3.ZERO
	var girl := false
	match kind:
		"walk":
			at = ref.pos
			girl = ref.h.look.sex == "f"
			world.crowd.strike(ref, push, secs)
		"body":
			at = ref.pos
			girl = ref.h.look.sex == "f"
			world.extras.strike(ref, push, secs)
			if ref.cop:
				crime = "cop"
		"eco":
			world.echoes.wound(ref, push, dmg)
			world.powers.charge(6.0)
			return
		"folk":
			at = world.shib.folk.at(ref)
			world.shib.folk.strike(ref, push, secs)
		"friend":
			at = world.net.friends[ref].node.global_position
			world.net.harm(ref, push, dmg)
			crime = ""
		_: return
	world.powers.charge(5.0)
	world.fx.stars(at + Vector3.UP * 1.2, 0.8)
	if _scream <= 0.0 and kind != "friend":
		_scream = 0.5
		AudioManager.at(self, "gasp", at, -4.0, 1.0 if girl else 0.8)
	if crime != "":
		world.heat.crime(crime, at)
		Life.add_rep(-1.0)


## Daño a un auto. `push` es el cambio de velocidad; sin aguante, el conductor se baja, echa humo y al final estalla (sin heridos).
func dent(kind: String, ref: Variant, dmg: float, push: Vector3, at: Vector3) -> void:
	if kind == "patrol":
		ref.slide += push * 0.7
		world.heat.crime("cop", at)
		return
	var c: Dictionary = ref
	var hp := float(c.get("hp", 100.0)) - dmg
	c["hp"] = hp
	if push.length() > 0.8:
		world.traffic.crash.push(c, push, at)
	if hp <= 40.0 and not c.has("left") and c.m != "raya_moto":
		c["left"] = true
		if not c.has("free"):
			world.traffic.crash.push(c, push + Vector3(0.01, 0, 0), at)
		c.free["broken"] = true
		c.free["dmg"] = 20.0
		world.extras.step_out(c, "run")
	if hp <= 0.0 and not c.has("burnt"):
		c["burnt"] = true
		boom(c.xf.origin + Vector3.UP * 0.6, 5.0, "wreck")
	elif push.length() > 0.8 or dmg > 20.0:
		world.heat.crime("wreck", at)


## Explosion de dibujo: luz, humo y un empujon a todo lo que haya cerca.
func boom(at: Vector3, r: float, crime := "wreck", c := Color(1.0, 0.6, 0.25)) -> void:
	world.fx.flash(at, c, 7.0)
	world.fx.sparks(at, 3.0, c)
	world.fx.smoke(at, 2.4, Color(0.2, 0.2, 0.23, 0.85))
	world.fx.ring(at, r, c, 0.5)
	AudioManager.at(self, "explosion", at, 2.0, 1.0, 160.0)
	blast(at, r, 9.0, crime, c, 40.0)
	panic(at, 45.0)


## Empuja todo alrededor. Devuelve a cuantos alcanzo.
func blast(at: Vector3, r: float, power: float, crime: String, _c := Color.WHITE, dmg := 20.0, cone := Vector3.ZERO, half := 0.0) -> int:
	var n := 0
	for t: Array in people(at, r):
		var d: Vector3 = (t[2] - at) * Vector3(1, 0, 1)
		if absf(t[2].y - at.y) > 3.5 or cone != Vector3.ZERO and d.length() > 0.6 and d.normalized().dot(cone) < half:
			continue
		var k := 1.0 - 0.6 * d.length() / r
		strike(t[0], t[1], (d.normalized() if d.length() > 0.1 else Vector3.RIGHT) * power * k, randf_range(4.5, 6.5), crime, dmg * k)
		n += 1
	for t: Array in cars(at, r + 1.5):
		var d: Vector3 = (t[2] - at) * Vector3(1, 0, 1)
		if d.length() < 0.2 or cone != Vector3.ZERO and d.normalized().dot(cone) < half:
			continue
		dent(t[0], t[1], dmg, d.normalized() * power * 0.55, at)
		n += 1
	return n


## Los que oyen un tiro o ven un poder salen corriendo.
func panic(at: Vector3, r: float) -> void:
	world.crowd.panic(at, r)
	if world.in_tokyo():
		world.shib.folk.panic(at, r)
	for b in world.extras.people:
		if b.on and not b.cop and b.mode in ["phone", "stand"] and b.pos.distance_to(at) < r:
			world.extras._flee(b)
