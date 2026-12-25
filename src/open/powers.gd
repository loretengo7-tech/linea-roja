class_name Powers
extends Node3D
## Poderes: tres por personaje, con energia que se recupera sola. Usan los mismos botones que las armas (Arsenal, "poderes").
## Los personajes con historia propia traen los suyos; los creados eligen un elemento en la app Armería.

const KITS := {      ## kit -> color, y tres poderes: [tipo, nombre, costo, espera]
	"toji": {"name": "Filo oscuro", "c": Color(0.95, 0.35, 0.45), "p": [["slash", "Ráfaga de tajos", 18.0, 1.2], ["rush", "Paso sombra", 16.0, 1.0], ["pull", "Cadena", 20.0, 2.5]]},
	"frieren": {"name": "Magia antigua", "c": Color(0.75, 0.88, 1.0), "p": [["beam", "Rayo blanco", 24.0, 1.3], ["shield", "Escudo de pétalos", 28.0, 7.0], ["fly", "Vuelo", 8.0, 1.0]]},
	"scarlet": {"name": "Fuego escarlata", "c": Color(1.0, 0.42, 0.16), "p": [["ball", "Esfera de fuego", 20.0, 0.9], ["ring", "Anillo de brasas", 34.0, 4.0], ["leap", "Salto ardiente", 18.0, 2.0]]},
	"casual": {"name": "Tiempo propio", "c": Color(0.78, 0.55, 1.0), "p": [["cone", "Onda sónica", 20.0, 1.4], ["slow", "Tiempo lento", 40.0, 9.0], ["blink", "Parpadeo", 16.0, 0.9]]},
	"gura": {"name": "Marea", "c": Color(0.25, 0.65, 1.0), "p": [["cone", "Ola", 20.0, 1.4], ["shield", "Burbuja", 28.0, 7.0], ["leap", "Marea alta", 18.0, 2.0]]},
	"fuego": {"name": "Fuego", "c": Color(1.0, 0.45, 0.15), "p": [["ball", "Bola de fuego", 20.0, 0.9], ["ring", "Llamarada", 34.0, 4.0], ["leap", "Salto ardiente", 18.0, 2.0]]},
	"hielo": {"name": "Hielo", "c": Color(0.6, 0.92, 1.0), "p": [["cone", "Ventisca", 20.0, 1.4], ["shield", "Cristal", 28.0, 7.0], ["rush", "Patinada", 16.0, 1.0]]},
	"rayo": {"name": "Rayo", "c": Color(1.0, 0.92, 0.35), "p": [["beam", "Relámpago", 24.0, 1.3], ["ring", "Descarga", 34.0, 4.0], ["blink", "Chispazo", 16.0, 0.9]]},
	"agua": {"name": "Agua", "c": Color(0.25, 0.65, 1.0), "p": [["cone", "Ola", 20.0, 1.4], ["shield", "Burbuja", 28.0, 7.0], ["leap", "Géiser", 18.0, 2.0]]},
	"luz": {"name": "Luz", "c": Color(1.0, 0.95, 0.75), "p": [["beam", "Lanza de luz", 24.0, 1.3], ["shield", "Aura", 28.0, 7.0], ["fly", "Alas", 8.0, 1.0]]},
	"sombra": {"name": "Sombra", "c": Color(0.62, 0.35, 0.95), "p": [["slash", "Garras", 18.0, 1.2], ["slow", "Eclipse", 40.0, 9.0], ["blink", "Umbral", 16.0, 0.9]]},
}
## Tecnica definitiva: se carga peleando (y de a poco sola). [forma, nombre, kanji, animacion de la toma]
const LAST := {
	"toji": ["domain", "Danza de mil filos", "千刃乱舞", "u_sword_idle"], "frieren": ["storm", "Lluvia de estrellas", "星降ル夜", "u_cast"],
	"scarlet": ["meteor", "Sol carmesí", "紅蓮天墜", "u_cast"], "casual": ["freeze", "Hora cero", "刻止", "u_cast"], "gura": ["wave", "Gran marea", "大海嘯", "u_cast"],
	"fuego": ["meteor", "Estrella de fuego", "炎星墜", "u_cast"], "hielo": ["domain", "Jardín de escarcha", "氷華領域", "u_cast"], "rayo": ["storm", "Mil relámpagos", "雷神招来", "u_cast"],
	"agua": ["wave", "Gran marea", "大海嘯", "u_cast"], "luz": ["storm", "Cien lanzas", "天光百槍", "u_cast"], "sombra": ["domain", "Jardín de sombras", "影ノ庭", "u_sword_idle"],
}
const ELEMENTS := ["fuego", "hielo", "rayo", "agua", "luz", "sombra"]
const SLOW := 5.0
const HARD := 0.28               ## parte del daño que le llega a quien tiene poderes
const HEAL := 1.6                ## y se recupera solo, por segundo

var world: OpenWorld
var mana := 100.0
var wait := [0.0, 0.0, 0.0]
var shield := 0.0
var _shield_of := ""      ## que juego de poderes lo prendio: al cambiar de personaje se apaga
var slow := 0.0
var _bubble: MeshInstance3D
var _dash := 0.0
var _hit := {}
var _chain: Array = []           ## golpes programados: [segundos que faltan, accion]
var _balls: Array = []           ## [esfera, velocidad, vida, color, mia]
var _slams := false
var _slam_t := 0.0
var ult := 0.0                  ## carga de la tecnica definitiva, 0 a 100
var cut: PowerCut
var _spent := false


func setup(w: OpenWorld) -> void:
	world = w
	cut = PowerCut.new()
	add_child(cut)
	cut.setup(w)


func charge(n: float) -> void:
	if kit() == "" or _spent:
		return
	var was := ult
	ult = minf(100.0, ult + n)
	if ult >= 100.0 and was < 100.0:
		AudioManager.ui("checkpoint", -6.0)
		world.arsenal.changed.emit()


## La tecnica definitiva: toma cinematografica (se puede apagar en Ajustes) y despues el ataque.
func last() -> bool:
	var w := world.walker
	if kit() == "" or ult < 100.0 or w.busy() or w.flying or cut.on or w.mode != Walker.Mode.FOOT:
		return false
	ult = 0.0
	_face()
	var l: Array = LAST[kit()]
	var c := color()
	world.heat.crime("power", w.global_position)
	Haptics.pulse(40, 0.8)
	world.net.power("ult", w.global_position, flat(), c)
	if SaveSystem.setting("power_cut"):
		shield = maxf(shield, 0.0)
		cut.play(l[1], l[2], c, l[3])
		await cut.done
		if not is_inside_tree() or w.mode != Walker.Mode.FOOT:
			return true
	else:
		_cast("u_cast_go", 0.5, "magia_carga", 1.0)
	call("_" + String(l[0]))
	world.arsenal.changed.emit()
	return true


## Donde cae: hacia donde mira la camara, sobre el piso y a no mas de 22 m.
func _spot(far := 22.0) -> Vector3:
	var p: Vector3 = _target(far)[0]
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.5, p + Vector3.DOWN * 40.0, 1))
	return h.position if not h.is_empty() else Vector3(p.x, world.walker.global_position.y, p.z)


func _meteor() -> void:
	_cast("u_throw", 0.8, "magia_rayo", 1.3)
	var at := _spot()
	meteor_fx(at, color())
	world.net.power("meteor", at, Vector3.ZERO, color())
	later(0.72, func() -> void: _hits(at, 9.0, 14.0, 60.0))


func meteor_fx(at: Vector3, c: Color) -> void:
	var o := world.fx.orb(c, 1.0)
	world.fx.ring(at + Vector3.UP * 0.12, 8.5, c, 0.8)
	if o:
		o.scale = Vector3.ONE * 2.6
		o.global_position = at + Vector3(-9, 34, -6)
		var tw := create_tween()
		tw.tween_property(o, "global_position", at, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void: o.visible = false)
	get_tree().create_timer(0.72, false).timeout.connect(func() -> void:
		world.fx.flash(at + Vector3.UP * 2.0, c, 14.0)
		for i in 3:
			world.fx.ring(at + Vector3.UP * (0.2 + i * 0.7), 9.0 - i * 2.0, c if i else Color.WHITE, 0.6 + i * 0.12)
			world.fx.sparks(at + Vector3.UP * (0.5 + i), 4.0, c)
			world.fx.smoke(at + Vector3(i - 1.0, 0.6, 1.0 - i) * 1.8, 3.2, Color(c.lerp(Color(0.25, 0.25, 0.3), 0.7), 0.75))
		AudioManager.at(self, "explosion_chica", at, 6.0, 0.6, 180.0)
		if world.focus().distance_to(at) < 45.0:
			world.cam.kick = 0.3)


## Lanzas o rayos del cielo sobre los que esten alrededor (y algunos al azar).
func _storm() -> void:
	_cast("u_cast_go", 0.7, "magia_rayo", 0.8)
	var at := _spot(14.0)
	var c := color()
	var to: Array = []
	for t: Array in world.combat.people(at, 16.0) + world.combat.cars(at, 16.0):
		to.append(t[2])
	while to.size() < 12:
		var a := randf() * TAU
		to.append(at + Vector3(cos(a), 0, sin(a)) * sqrt(randf()) * 13.0)
	for i in 12:
		var p: Vector3 = to[i]
		later(0.05 + i * 0.09, func() -> void:
			bolt_fx(p, c)
			world.net.power("bolt", p, Vector3.ZERO, c)
			_hits(p, 2.6, 8.0, 34.0))


func bolt_fx(p: Vector3, c: Color) -> void:
	var a := p + Vector3(randf() * 5.0 - 2.5, 30.0, randf() * 5.0 - 2.5)
	world.fx.beam(a, p, 0.30, Color(c, 0.85), 0.34)
	world.fx.beam(a, p, 0.11, Color.WHITE, 0.28)
	world.fx.ring(p + Vector3.UP * 0.1, 2.4, c, 0.4)
	world.fx.sparks(p, 2.2, c)
	world.fx.flash(p + Vector3.UP, c, 7.0)
	AudioManager.at(self, "magia_rayo", p, 1.0, randf_range(0.85, 1.25), 120.0)


## Cupula que se abre alrededor y corta todo lo que hay adentro.
func _domain() -> void:
	_cast("u_slash_c", 1.1, "magia_carga", 1.6)
	var at := world.walker.global_position
	domain_fx(at, color())
	world.net.power("domain", at, Vector3.ZERO, color())
	for i in 5:
		later(0.25 + i * 0.16, func() -> void: _hits(at, 12.0, 3.0 if i < 4 else 12.0, 12.0 if i < 4 else 34.0))


func domain_fx(at: Vector3, c: Color) -> void:
	var o := world.fx.orb(c, 0.0)
	if o:
		o.global_position = at
		o.scale = Vector3.ONE * 0.5
		var tw := create_tween()
		tw.tween_property(o, "scale", Vector3.ONE * 12.0, 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.65)
		tw.tween_property(o, "scale", Vector3.ONE * 0.1, 0.18)
		tw.tween_callback(func() -> void: o.visible = false)
	for i in 14:
		get_tree().create_timer(0.22 + i * 0.055, false).timeout.connect(func() -> void:
			var a := randf() * TAU
			var p := at + Vector3(cos(a), 0, sin(a)) * randf_range(2.0, 9.0) + Vector3.UP * randf_range(0.6, 2.4)
			world.fx.arc(p, Vector3(cos(a * 3.0), 0, sin(a * 3.0)), randf_range(2.5, 4.5), c if i % 3 else Color.WHITE, 0.2, randf_range(-1.2, 1.2))
			if i % 3 == 0:
				AudioManager.at(self, "silbido_%d" % (i % 3), p, 2.0, randf_range(1.0, 1.5)))


## Ola enorme hacia adelante.
func _wave() -> void:
	_cast("u_push", 0.8, "magia_hielo", 1.0)
	var at := world.walker.global_position
	var d := flat()
	var c := color()
	for i in 7:
		later(0.12 + i * 0.10, func() -> void:
			var p := at + d * (2.0 + i * 3.4)
			wave_fx(p, d, c)
			world.net.power("wave", p, d, c)
			_hits(p, 4.4, 13.0, 26.0, d))


func wave_fx(p: Vector3, d: Vector3, c: Color) -> void:
	var r := Vector3(-d.z, 0, d.x)
	world.fx.ring(p + Vector3.UP * 0.8, 4.2, c, 0.5, d)
	for k in [-2.4, 0.0, 2.4]:
		world.fx.sparks(p + r * k + Vector3.UP * 0.8, 3.0, c)
	world.fx.smoke(p + Vector3.UP * 1.4, 3.0, Color(c.lerp(Color.WHITE, 0.6), 0.7))
	AudioManager.at(self, "magia_hielo", p, 2.0, 0.6, 120.0)


## Todo se detiene un momento y despues sale despedido.
func _freeze() -> void:
	_slow()
	var at := world.walker.global_position
	later(0.5, func() -> void:
		ring_fx(at, 8.0, color())
		world.net.power("ring", at, Vector3(8, 0, 0), color())
		_hits(at, 14.0, 15.0, 45.0))


## Reparte daño de poder: pega mucho mas que un arma, y rompe lo que hay en la calle.
func _blast(at: Vector3, r: float, force: float, dmg: float, dir := Vector3.ZERO, half := 0.0) -> int:
	world.combat.magic = true
	var n := world.combat.blast(at, r, force, "wound", color(), dmg, dir, half)
	world.combat.magic = false
	return n


func _hits(at: Vector3, r: float, force: float, dmg: float, dir := Vector3.ZERO) -> void:
	_spent = true          # la propia tecnica no se recarga sola
	var n := _blast(at, r, force, dmg, dir, -0.2 if dir != Vector3.ZERO else 0.0)
	_spent = false
	if n > 0:
		world.arsenal.hit_t = 0.25
	world.combat.panic(at, 40.0)




## Que poderes tiene el personaje actual ("" si ninguno).
func kit() -> String:
	if not Life.active:
		return ""
	var h := Look.hero(Life.s.look)
	return h if KITS.has(h) else String(Arsenal.data().el) if KITS.has(Arsenal.data().el) else ""


func color() -> Color: return KITS[kit()].c if kit() != "" else Color.WHITE
func fw() -> Vector3: return -(Basis.from_euler(Vector3(world.cam.pitch, world.cam.yaw, 0)).z)
func flat() -> Vector3: return Vector3(-sin(world.cam.yaw), 0, -cos(world.cam.yaw))


func use(k: int) -> bool:
	if kit() == "" or k > 2:
		return false
	var w := world.walker
	var p: Array = KITS[kit()].p[k]
	if p[0] == "fly" and w.flying:
		_stop_fly()
		return true
	if shield > 0.0 and _shield_of != kit():
		_drop_shield()
	if active(k):      # tocar de nuevo lo apaga
		stop(k)
		return true
	if wait[k] > 0.0 or mana < float(p[2]) or w.busy() and p[0] not in ["shield", "blink"]:
		if mana < float(p[2]):
			AudioManager.ui("lock", -10.0)
		return false
	mana -= float(p[2])
	wait[k] = float(p[3])
	call("_" + p[0])
	Haptics.pulse(22, 0.6)
	world.heat.crime("power", w.global_position)
	world.arsenal.changed.emit()
	return true


## Este poder esta prendido (vuelo, escudo, tiempo lento): el mismo boton lo apaga.
func active(k: int) -> bool:
	if kit() == "" or k > 2:
		return false
	match KITS[kit()].p[k][0]:
		"fly": return world.walker.flying
		"shield": return shield > 0.0
		"slow": return slow > 0.0
	return false


func stop(k: int) -> void:
	match KITS[kit()].p[k][0]:
		"fly": _stop_fly()
		"slow": _stop_slow()
		"shield": _drop_shield()
	AudioManager.ui("ui_back", -14.0)
	world.arsenal.changed.emit()


func _drop_shield() -> void:
	shield = 0.0
	if is_instance_valid(_bubble):
		_bubble.visible = false


## Apaga todo lo prendido, al guardar los poderes.
func stop_all() -> void:
	for k in 3:
		if active(k):
			stop(k)


func _face() -> void:
	var w := world.walker
	w.facing = world.cam.yaw
	w.human.rotation.y = w.facing


func _cast(anim: String, secs: float, sound: String, speed := 1.4) -> void:
	_face()
	world.walker.act(anim, secs)
	world.walker.human.anim.speed_scale = speed
	AudioManager.at(self, sound, world.focus(), 0.0, randf_range(0.95, 1.05), 90.0)


func later(t: float, f: Callable) -> void: _chain.append([t, f])


## Mira de los poderes: del centro de la camara, con la misma ayuda de punteria que las armas.
func _target(far: float, wide := 0.14) -> Array:
	var c := world.cam.global_transform
	var from := c.origin
	var dir := -c.basis.z
	from += dir * maxf(0.0, dir.dot(world.walker.eye() - from))
	dir = world.arsenal.assist(from, dir, far, wide)
	var h := world.combat.ray(from, dir, far, 0.15)
	var end: Vector3 = h.pos if not h.is_empty() else from + dir * far
	return [end, h]


# --------------------------------------------------------------- ataques

## Tres tajos seguidos que avanzan.
func _slash() -> void:
	_cast("u_slash_c", 0.85, "espada_saca", 2.3)
	var c := color()
	for i in 3:
		later(0.10 + i * 0.22, func() -> void:
			var w := world.walker
			var d := flat()
			w.push(d * 9.0, 0.14)
			world.fx.arc(w.global_position + Vector3.UP * (1.0 + 0.12 * i) + d * 0.6, d, 3.2, c, 0.2, [0.6, -0.7, 0.05][i])
			AudioManager.at(self, "silbido_%d" % i, w.global_position, 0.0, 1.0 + i * 0.12)
			_strike(w.global_position + d * 0.8, 3.4, 5.0 + i * 3.0, d, 0.15, 16.0))
	world.net.power("slash", world.focus(), flat(), c)


func _strike(at: Vector3, r: float, force: float, dir: Vector3, half: float, dmg: float) -> int:
	var n := _blast(at, r, force, dmg, dir, half)
	if n > 0:
		world.arsenal.hit_t = 0.25
		AudioManager.at(self, "golpe_%d" % (randi() % 5), at, 0.0)
	world.combat.panic(at, 26.0)
	return n


## Rayo ancho que atraviesa a la gente y frena en las paredes.
func _beam() -> void:
	_cast("u_cast_go", 0.55, "magia_carga", 1.0)
	var c := color()
	later(0.22, func() -> void:
		var w := world.walker
		var a := w.global_position + Vector3.UP * 1.3 + flat() * 0.6
		var d: Vector3 = ((_target(60.0)[0] as Vector3) - a).normalized()
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + d * 60.0, 1))
		var b: Vector3 = hit.position if not hit.is_empty() else a + d * 60.0
		beam_fx(a, b, c)
		world.net.power("beam", a, b - a, c)
		var any := false
		world.combat.magic = true
		for t: Array in world.combat.people(a, a.distance_to(b)) + world.combat.cars(a, a.distance_to(b)):
			var q: Vector3 = t[2] + Vector3.UP * 0.9
			var k := clampf((q - a).dot(d), 0.0, a.distance_to(b))
			var car := Combat.is_car(t[0])
			if (a + d * k).distance_to(q) > (1.9 if car else 0.95):
				continue
			any = true
			if car:
				world.combat.dent(t[0], t[1], 34.0, d * 4.5, a + d * k)
			else:
				world.combat.strike(t[0], t[1], d * 9.0, 7.0, "wound", 24.0)
		world.combat.smash(b, 2.6)
		world.combat.magic = false
		if any:
			world.arsenal.hit_t = 0.25
		world.combat.panic(b, 30.0))


func beam_fx(a: Vector3, b: Vector3, c: Color) -> void:
	world.fx.beam(a, b, 0.34, Color(c, 0.8), 0.42)
	world.fx.beam(a, b, 0.14, Color(1, 1, 1, 1), 0.36)
	world.fx.ring(a + (b - a).normalized() * 0.3, 1.1, c, 0.4, (b - a).normalized())
	world.fx.ring(b, 1.6, c, 0.5, (b - a).normalized())
	world.fx.sparks(b, 2.0, c)
	world.fx.flash(b, c, 6.0)
	AudioManager.at(self, "magia_rayo", a, 2.0, 1.0, 120.0)


func _ball() -> void:
	_cast("u_throw", 0.55, "magia_luz", 1.9)
	later(0.24, func() -> void:
		var a := world.walker.global_position + Vector3.UP * 1.45 + flat() * 0.6
		var v: Vector3 = ((_target(60.0)[0] as Vector3) - a).normalized() * 30.0
		throw(a, v, color(), true)
		world.net.power("ball", a, v, color()))


func throw(a: Vector3, v: Vector3, c: Color, mine: bool) -> void:
	var o := world.fx.orb(c, 1.0)
	if o == null:
		return
	o.global_position = a
	o.scale = Vector3.ONE * 0.24
	_balls.append([o, v, 2.2, c, mine])
	AudioManager.at(self, "magia_carga", a, -4.0, 1.4)


func _burst(at: Vector3, c: Color, mine: bool) -> void:
	world.fx.flash(at, c, 6.0)
	world.fx.sparks(at, 2.4, c)
	world.fx.smoke(at, 1.2, Color(c.lerp(Color(0.3, 0.3, 0.33), 0.6), 0.6))
	world.fx.ring(at, 3.4, c, 0.45)
	AudioManager.at(self, "explosion_chica", at, 0.0, 1.0, 120.0)
	if mine:
		if _blast(at, 3.8, 9.0, 28.0) > 0:
			world.arsenal.hit_t = 0.25
		world.combat.panic(at, 28.0)


## Empujon en abanico: ola, ventisca u onda de sonido.
func _cone() -> void:
	_cast("u_cast_go", 0.5, "magia_luz", 1.0)
	later(0.18, func() -> void:
		var at := world.walker.global_position
		cone_fx(at, flat(), color())
		world.net.power("cone", at, flat(), color())
		_strike(at, 10.0, 11.0, flat(), 0.62, 22.0))


func cone_fx(at: Vector3, d: Vector3, c: Color) -> void:
	for i in 4:
		later(i * 0.07, func() -> void:
			world.fx.ring(at + Vector3.UP * 0.9 + d * (1.4 + i * 2.2), 1.0 + i * 0.75, c, 0.42, d)
			world.fx.sparks(at + Vector3.UP * 0.8 + d * (1.6 + i * 2.2), 1.4 + i * 0.3, c))
	AudioManager.at(self, "magia_hielo", at, 0.0, 0.9, 80.0)


func _ring() -> void:
	_cast("u_cast_go", 0.6, "magia_carga", 0.9)
	later(0.28, func() -> void: _slam(6.5))


func _slam(r: float) -> void:
	var at := world.walker.global_position
	ring_fx(at, r, color())
	world.net.power("ring", at, Vector3(r, 0, 0), color())
	_strike(at, r, 11.0, Vector3.ZERO, 0.0, 26.0)
	world.cam.kick = 0.12


func ring_fx(at: Vector3, r: float, c: Color) -> void:
	world.fx.ring(at + Vector3.UP * 0.15, r, c, 0.55)
	world.fx.ring(at + Vector3.UP * 0.5, r * 0.7, Color(1, 1, 1), 0.4)
	for i in 6:
		world.fx.sparks(at + Vector3(cos(i * TAU / 6.0), 0.15, sin(i * TAU / 6.0)) * r * 0.45, 1.6, c)
	world.fx.flash(at + Vector3.UP, c, 6.0)
	AudioManager.at(self, "explosion_chica", at, 1.0, 0.8, 120.0)


## Trae al mas cercano de la mira y lo deja en el piso adelante.
func _pull() -> void:
	_cast("u_throw", 0.5, "silbido_0", 1.9)
	later(0.2, func() -> void:
		var w := world.walker
		var a := w.global_position + Vector3.UP * 1.3
		var r: Array = _target(26.0, 0.25)
		world.fx.beam(a, r[0], 0.05, color(), 0.35)
		world.net.power("pull", a, r[0] - a, color())
		var h: Dictionary = r[1]
		if h.is_empty() or h.kind == "wall":
			return
		var d: Vector3 = (h.pos - a) * Vector3(1, 0, 1)
		world.combat.magic = true
		if Combat.is_car(h.kind):
			world.combat.dent(h.kind, h.ref, 10.0, -d.normalized() * 6.0, h.pos)
		else:
			world.combat.strike(h.kind, h.ref, -d.normalized() * clampf(sqrt(maxf(d.length() - 1.5, 0.0) * 20.0), 1.0, 9.0), 6.0, "wound", 5.0)
		world.combat.magic = false
		world.arsenal.hit_t = 0.25)


# --------------------------------------------------------------- moverse y cuidarse

func _rush() -> void:
	var w := world.walker
	var d := flat()
	if w.move.length() > 0.2:
		d = Vector3(w.move.x, 0, -w.move.y).rotated(Vector3.UP, world.cam.yaw).normalized()
	w.facing = atan2(-d.x, -d.z)
	_hit.clear()
	_dash = 0.26
	w.act("u_dash", 0.30)
	w.human.anim.speed_scale = 2.6
	w.push(d * 24.0, 0.26)
	AudioManager.at(self, "silbido_1", w.global_position, 0.0, 0.8)
	world.net.power("blink", w.global_position, d * 6.0, color())


func _leap() -> void:
	var w := world.walker
	var d := flat()
	w.boost = 10.5
	w.soft = true
	_slam_t = 0.35
	w.push(d * 8.0, 0.45)
	w._do("jump_run", 0.6)
	_slams = true
	world.fx.ring(w.global_position + Vector3.UP * 0.1, 2.4, color(), 0.4)
	world.fx.sparks(w.global_position, 2.0, color())
	AudioManager.at(self, "magia_luz", w.global_position, 0.0, 1.2)


func _blink() -> void:
	var w := world.walker
	var d := flat()
	if w.move.length() > 0.2:
		d = Vector3(w.move.x, 0, -w.move.y).rotated(Vector3.UP, world.cam.yaw).normalized()
	var a := w.global_position
	var far := 0.0
	var up := w.global_transform.translated(Vector3.UP * 0.4)
	while far < 10.0 and not w.test_move(up.translated(d * far), d * 0.5):
		far += 0.5
	w.global_position = a + d * far + Vector3.UP * 0.1
	w.reset_physics_interpolation()
	w.facing = atan2(-d.x, -d.z)
	blink_fx(a, w.global_position, color())
	world.net.power("blink", a, w.global_position - a, color())


func blink_fx(a: Vector3, b: Vector3, c: Color) -> void:
	for p: Vector3 in [a, b]:
		world.fx.ring(p + Vector3.UP * 0.9, 1.3, c, 0.35)
		world.fx.stars(p + Vector3.UP, 1.3, c)
	world.fx.beam(a + Vector3.UP, b + Vector3.UP, 0.10, c, 0.25)
	AudioManager.at(self, "magia_luz", b, 0.0, 1.5)


func _shield() -> void:
	shield = 6.0
	_shield_of = kit()
	if not is_instance_valid(_bubble) or not _bubble.visible:
		_bubble = world.fx.orb(color(), 0.0)
	AudioManager.at(self, "magia_luz", world.focus(), 0.0, 0.9)
	world.net.power("shield", world.focus(), Vector3.ZERO, color())


## Algo iba a pegarle: el escudo lo para.
func blocks(from: Vector3) -> bool:
	if cut.on:      # durante la toma nada lo toca
		return true
	if shield <= 0.0:
		return false
	var d := (from - world.focus()).normalized()
	world.fx.ring(world.focus() + Vector3.UP * 1.0 + d * 1.2, 0.8, color(), 0.3, d)
	AudioManager.at(self, "magia_hielo", world.focus(), -4.0, 1.5)
	return true


func _slow() -> void:
	slow = SLOW
	var alone := world.net.friends.is_empty()
	Engine.time_scale = 0.4 if alone else 1.0      # con amigos el reloj es de todos: solo se acelera uno
	world.walker.swift = 1.9 if alone else 1.45
	world.fx.ring(world.focus() + Vector3.UP * 0.8, 14.0, color(), 0.7)
	AudioManager.at(self, "magia_carga", world.focus(), 0.0, 0.6)


func _stop_slow() -> void:
	slow = 0.0
	Engine.time_scale = 1.0
	if world and world.walker:
		world.walker.swift = 1.0


func _fly() -> void:
	var w := world.walker
	w.flying = true
	w.velocity.y = 6.0
	world.fx.ring(w.global_position + Vector3.UP * 0.1, 2.0, color(), 0.45)
	AudioManager.at(self, "magia_luz", w.global_position, 0.0, 1.1)


func _stop_fly() -> void:
	world.walker.land()
	world.arsenal.changed.emit()


func _exit_tree() -> void: Engine.time_scale = 1.0


# --------------------------------------------------------------- por cuadro

func _process(dt: float) -> void:
	if world == null or not world.ready_ok:
		return
	var w := world.walker
	var real := dt / maxf(Engine.time_scale, 0.01)
	for i in 3:
		wait[i] = maxf(0.0, wait[i] - real)
	charge(real * 0.8)
	if kit() != "" and world.heat.stars == 0 and Life.needs.on() and Life.needs.v("health") < 100.0:
		Life.needs.add("health", real * HEAL)
	mana = minf(100.0, mana + real * (0.0 if w.flying else 9.0))
	if slow > 0.0:
		slow -= real
		if slow <= 0.0 or world.fleet.driving != null or world.ui.blocked() and world.ui.page != "":
			_stop_slow()
	if w.flying:
		mana -= real * 5.0
		w.rise = 1.0 if "jump" in world.ui.foot._fingers.values() or Input.is_physical_key_pressed(KEY_SPACE) else 0.0
		if w.global_position.y > 70.0:
			w.rise = -0.5
		if Engine.get_process_frames() % 9 == 0:
			world.fx.stars(w.global_position + Vector3.UP * 0.4, 0.5, color())
		if mana <= 0.0 or world.insides.at != "" or w.mode != Walker.Mode.FOOT or w.is_on_floor() and w.velocity.y < -0.5:
			_stop_fly()
	for i in range(_chain.size() - 1, -1, -1):
		_chain[i][0] -= dt
		if _chain[i][0] <= 0.0:
			var f: Callable = _chain[i][1]
			_chain.remove_at(i)
			if w.mode == Walker.Mode.FOOT:
				f.call()
	if _dash > 0.0:
		_dash -= dt
		world.fx.beam(w.global_position + Vector3.UP * 0.4, w.global_position + Vector3.UP * 1.5, 0.22, Color(color(), 0.5), 0.22)
		for t: Array in world.combat.people(w.global_position, 1.7):
			if not _hit.has(t[1]):
				_hit[t[1]] = true
				world.combat.magic = true
				world.combat.strike(t[0], t[1], w.velocity.normalized() * 6.0 + Vector3(randf() - 0.5, 0, randf() - 0.5) * 3.0, 5.5, "wound", 14.0)
				world.combat.magic = false
				AudioManager.at(self, "golpe_%d" % (randi() % 5), w.global_position, 0.0)
	_slam_t -= dt
	if _slams and w.is_on_floor() and _slam_t <= 0.0:
		_slams = false
		_slam(4.5)
	if shield > 0.0 and _shield_of != kit():
		_drop_shield()
	if shield > 0.0:
		shield -= dt
		if is_instance_valid(_bubble):
			_bubble.global_position = w.global_position + Vector3.UP * 0.95
			_bubble.scale = Vector3.ONE * 1.35 * smoothstep(0.0, 0.25, minf(shield, 6.0 - shield + 0.05))
			if shield <= 0.0:
				_bubble.visible = false
	for i in range(_balls.size() - 1, -1, -1):
		var b: Array = _balls[i]
		b[2] -= dt
		var o: MeshInstance3D = b[0]
		var d: Vector3 = b[1] * dt
		var h := world.combat.ray(o.global_position, d.normalized(), d.length() + 0.25, 0.35)
		if b[2] <= 0.0 or not h.is_empty():
			o.visible = false
			_burst(h.pos if not h.is_empty() else o.global_position, b[3], b[4])
			_balls.remove_at(i)
		else:
			o.global_position += d
			o.scale = Vector3.ONE * (0.24 + 0.04 * sin(b[2] * 40.0))
			if Engine.get_process_frames() % 3 == 0:
				world.fx.sparks(o.global_position, 0.5, b[3])


## Poder de otro jugador: solo se ve; el golpe lo avisa el mismo por separado.
func remote(kind: String, at: Vector3, v: Vector3, c: Color) -> void:
	match kind:
		"beam": beam_fx(at, at + v, c)
		"ball": throw(at, v.limit_length(40.0), c, false)
		"cone": cone_fx(at, v.normalized(), c)
		"ring": ring_fx(at, clampf(v.x, 1.0, 8.0), c)
		"blink": blink_fx(at, at + v, c)
		"pull": world.fx.beam(at, at + v, 0.05, c, 0.35)
		"ult":
			world.fx.ring(at + Vector3.UP * 0.1, 3.0, c, 1.0)
			world.fx.stars(at + Vector3.UP, 1.8, c)
			AudioManager.at(self, "magia_carga", at, 4.0, 0.75, 60.0)
		"meteor": meteor_fx(at, c)
		"bolt": bolt_fx(at, c)
		"domain": domain_fx(at, c)
		"wave": wave_fx(at, v.normalized(), c)
		"slash": world.fx.arc(at + Vector3.UP * 1.1 + v, v, 3.2, c, 0.3, 0.5)
		"shield": world.fx.ring(at + Vector3.UP, 1.5, c, 0.6)
