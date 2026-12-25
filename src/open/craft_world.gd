class_name CraftWorld
extends Node3D
## Lanchas, yate y helicoptero manejables. Se alquilan por dia o se compran en la Marina y el Aeropuerto.

const RIGS := {
	"boat_a": {"model": "speedboat", "name": "Lancha Marea 24", "kind": "boat", "pos": Vector3(420.6, -1.6, 452), "yaw": PI, "price": 38000, "rent": 90, "top": 23.0, "box": Vector3(2.3, 1.6, 6.6)},
	"boat_b": {"model": "speedboat", "name": "Lancha Marea 24 S", "kind": "boat", "pos": Vector3(498.6, -1.6, 452), "yaw": PI, "price": 46000, "rent": 120, "top": 29.0, "box": Vector3(2.3, 1.6, 6.6)},
	"yacht_a": {"model": "yacht", "name": "Yate Horizonte 60", "kind": "boat", "pos": Vector3(430.5, -1.6, 482), "yaw": PI, "price": 620000, "rent": 900, "top": 14.0, "box": Vector3(5.0, 3.4, 17.0)},
	"heli_a": {"model": "helicopter", "name": "Helicóptero Colibrí", "kind": "heli", "pos": Vector3(398, 0.2, -286), "yaw": 0.6, "price": 480000, "rent": 450, "top": 46.0, "box": Vector3(2.4, 2.6, 7.0)},
}

var world: OpenWorld
var rigs: Dictionary = {}         ## id -> CharacterBody3D
var piloting: CharacterBody3D
var pid := ""
var input := Vector3.ZERO         ## x giro, y subir o bajar, z avance
var camera: Camera3D
var _v := Vector3.ZERO
var _spin := 0.0
var _rotor: Dictionary = {}
var _dist := 0.0
var _audio: AudioStreamPlayer3D
var _t := 0.0


func setup(w: OpenWorld) -> void:
	world = w
	camera = Camera3D.new()
	camera.far = 7000.0
	camera.fov = 66.0
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)
	for id: String in RIGS:
		var r: Dictionary = RIGS[id]
		var b := CharacterBody3D.new()
		b.collision_layer = 1
		b.collision_mask = 1 | 2
		b.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
		var s: Vector3 = r.box
		Models.box_shape(b, s, Transform3D(Basis.IDENTITY, Vector3(0, s.y * 0.5 + (0.2 if r.kind == "heli" else 0.0), 0)))
		var m := MeshInstance3D.new()
		m.mesh = Models.craft(r.model)
		b.add_child(m)
		if r.kind == "heli":
			for k in ["heli_rotor", "heli_tail"]:
				var q := MeshInstance3D.new()
				q.mesh = Models.craft(k)
				b.add_child(q)
				_rotor[k] = q
		add_child(b)
		b.global_transform = Transform3D(Basis(Vector3.UP, r.yaw), r.pos)
		rigs[id] = b
	_audio = AudioStreamPlayer3D.new()
	_audio.unit_size = 14.0
	_audio.max_distance = 300.0
	add_child(_audio)


func velocity() -> Vector3: return _v


func owned(id: String) -> bool: return id in Life.s.get("craft", [])


func allowed(id: String) -> bool:
	return Life.free_mode() or owned(id) or int(Life.s.get("rent_" + id, -9)) == Life.day()


func buy(id: String) -> bool:
	if owned(id) or not Life.bank.pay(RIGS[id].price, "Compra: " + RIGS[id].name):
		return false
	if not Life.s.has("craft"):
		Life.s["craft"] = []
	Life.s.craft.append(id)
	Life.add_rep(clampf(float(RIGS[id].price) / 30000.0, 2.0, 15.0))
	Life.save_game()
	return true


func rent(id: String) -> bool:
	if not Life.bank.pay(RIGS[id].rent, "Alquiler por el día: " + RIGS[id].name):
		return false
	Life.s["rent_" + id] = Life.day()
	return true


func prompts(o: Array, _w: OpenWorld) -> void:
	if piloting:
		if can_leave():
			world._add_prompt(o, {"text": "Bajar", "act": "craft", "data": {"leave": true}}, 0.0, 0)
		return
	var p := world.walker.global_position
	for id: String in rigs:
		var b: CharacterBody3D = rigs[id]
		var l := b.global_transform.affine_inverse() * p
		var s: Vector3 = RIGS[id].box
		if Vector2(maxf(absf(l.x) - s.x * 0.5, 0), maxf(absf(l.z) - s.z * 0.5, 0)).length() < 2.6 and absf(l.y) < 4.0:
			o.append({"text": ("Subir a " if allowed(id) else "Alquilar ") + RIGS[id].name, "act": "craft", "data": {"id": id}, "pos": b.global_position, "d": 0.5, "pri": 2})


func use(d: Dictionary) -> void:
	if d.has("leave"):
		leave()
		return
	var id: String = d.id
	if allowed(id):
		enter(id)
		return
	var r: Dictionary = RIGS[id]
	world.ui.choose(r.name, "Alquiler por el día o compra definitiva.", [["Alquilar · " + Life.money(r.rent), func() -> void:
		if rent(id):
			enter(id)], ["Comprar · " + Life.money(r.price), func() -> void:
		if buy(id):
			enter(id)]])


func enter(id: String) -> void:
	pid = id
	piloting = rigs[id]
	_v = Vector3.ZERO
	_dist = 0.0
	input = Vector3.ZERO
	world.walker.stand()
	world.walker.hide_away(true)
	world.cam.yaw = piloting.global_rotation.y
	world.cam.pitch = -0.18
	camera.global_transform = world.cam.global_transform
	camera.current = true
	world.post.camera = camera
	_audio.stream = AudioManager.sound("heli" if RIGS[id].kind == "heli" else "boat", true)
	_audio.play()
	world.ui.set_mode("craft")


func can_leave() -> bool:
	if piloting == null:
		return false
	if RIGS[pid].kind == "heli":
		return _v.length() < 1.5 and _height() < 0.6
	return _v.length() < 2.5


func _height() -> float:
	var q := PhysicsRayQueryParameters3D.create(piloting.global_position + Vector3.UP * 0.5, piloting.global_position + Vector3.DOWN * 400.0, 1)
	q.exclude = [piloting.get_rid()]
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	return piloting.global_position.y - h.position.y if not h.is_empty() else piloting.global_position.y


## Punto firme para bajar: muelle o suelo cercano; si no hay, al agua.
func _exit_spot() -> Vector3:
	var s: Vector3 = RIGS[pid].box
	for r in [1.4, 3.0]:
		for k in 8:
			var a := piloting.global_rotation.y + PI * 0.5 + k * TAU / 8.0
			var p := piloting.global_position + Vector3(cos(a) * (s.x * 0.5 + r), 3.0, -sin(a) * (s.x * 0.5 + r))
			var q := PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 6.0, 1)
			q.exclude = [piloting.get_rid()]
			var h := get_world_3d().direct_space_state.intersect_ray(q)
			if not h.is_empty() and h.position.y > CityPlan.WATER_Y + 0.2 and h.normal.y > 0.7:
				return h.position + Vector3.UP * 0.1
	return piloting.global_position + piloting.global_basis.x * (s.x * 0.5 + 1.2) + Vector3.UP * 0.2


## Hay mar para un barco: alrededor de la isla y por toda la costa del pais, sin entrar en los lugares.
func _navega(p: Vector3) -> bool:
	if Pais.en_neon(p.x, p.z):
		return Terrain.height(p.x, p.z) < CityPlan.WATER_Y - 0.5
	return Pais.raw(p.x, p.z) < Pais.MAR - 0.5 and Pais.hay_agua(p.x, p.z) and ShibuyaPlan.zone(p) == "pais"


func home_spot() -> Vector3:
	return CityPlan.venues["marina_0" if RIGS[pid].kind == "boat" else "airport_0"].out + Vector3.UP * 0.2


func leave(force := false) -> void:
	if piloting == null or not (force or can_leave()):
		Life.notify("Aterrizá y frená para bajar" if pid != "" and RIGS[pid].kind == "heli" else "Frená para bajar", "", "warn")
		return
	var p := _exit_spot() if not force else home_spot()
	if force:
		piloting.global_transform = Transform3D(Basis(Vector3.UP, RIGS[pid].yaw), RIGS[pid].pos)
	piloting = null
	pid = ""
	_v = Vector3.ZERO
	_audio.stop()
	world.walker.hide_away(false)
	world.walker.place(p, world.cam.yaw)
	world.cam.current = true
	world.post.camera = world.cam
	world.ui.set_mode("foot")


func _physics_process(dt: float) -> void:
	if world == null:
		return
	_t += dt
	for id: String in rigs:
		var b: CharacterBody3D = rigs[id]
		if RIGS[id].kind == "boat":
			b.global_position.y = CityPlan.WATER_Y + sin(_t * 1.1 + b.global_position.x) * 0.06
	if _rotor.has("heli_rotor"):
		_spin = move_toward(_spin, 34.0 if piloting and RIGS[pid].kind == "heli" else 0.0, dt * 14.0)
		_rotor.heli_rotor.rotation.y += _spin * dt
	if piloting == null:
		return
	var r: Dictionary = RIGS[pid]
	var f := -piloting.global_basis.z
	f.y = 0
	f = f.normalized()
	if r.kind == "boat":
		var sp := _v.dot(f)
		sp = move_toward(sp, input.z * float(r.top) * (1.0 if input.z > 0 else 0.3), dt * (5.0 if signf(input.z) == signf(sp) or sp == 0.0 else 9.0) * (1.0 if input.z != 0.0 else 0.5))
		var side := _v - f * _v.dot(f)
		piloting.rotation.y -= input.x * dt * clampf(absf(sp) / 7.0, 0.15, 1.0) * 0.95 * (1.0 if sp >= -0.2 else -1.0)
		f = -piloting.global_basis.z
		f.y = 0
		_v = f.normalized() * sp + side * exp(-dt * 1.8)
		_v.y = 0
		# No sube a la arena
		var ahead := piloting.global_position + _v.normalized() * (float(r.box.z) * 0.5 + 1.0)
		if not _navega(ahead):
			_v = _v.move_toward(Vector3.ZERO, dt * 50.0)
			if _v.length() < 1.0:
				_v = -_v.normalized() * 0.4
		var mesh := piloting.get_child(1) as Node3D
		mesh.rotation = Vector3(clampf(sp / float(r.top), 0, 1) * 0.07 + sin(_t * 1.7) * 0.012, 0, -input.x * clampf(sp / 12.0, 0, 1) * 0.16)
		if absf(sp) > 5.0:
			if _dist > 120.0 and _dist < 9000.0:
				Life.deed.emit("sail", {})
				_dist = 10000.0
	else:
		var want := f * input.z * float(r.top) + Vector3.UP * input.y * 9.0
		if piloting.global_position.y > 700.0:
			want.y = minf(want.y, 0.0)
		var low := _height() < 0.7
		if low and input.y <= 0.0:
			want.x = 0.0
			want.z = 0.0
		_v = _v.lerp(want, 1.0 - exp(-dt * 0.9))
		piloting.rotation.y -= input.x * dt * 1.05
		var tilt := _v.dot(f) / float(r.top)
		for i in range(1, piloting.get_child_count()):
			(piloting.get_child(i) as Node3D).rotation.x = -tilt * 0.22
			(piloting.get_child(i) as Node3D).rotation.z = -input.x * 0.14
		if not low and _dist > 60.0 and _dist < 9000.0:
			Life.deed.emit("fly", {})
			_dist = 10000.0
	var was := piloting.global_position
	piloting.velocity = _v
	piloting.move_and_slide()
	if piloting.get_slide_collision_count() > 0:
		if _v.length() > 9.0:
			AudioManager.at(self, "crash_0", piloting.global_position, 0.0)
			Life.needs.hurt(minf(_v.length() * 0.4, 14.0), "Golpe")
		_v = piloting.velocity * 0.4
	_dist += was.distance_to(piloting.global_position)
	_audio.global_position = piloting.global_position
	_audio.pitch_scale = 0.8 + clampf(_v.length() / float(r.top), 0, 1) * 0.5


func _process(dt: float) -> void:
	if piloting == null:
		return
	var h := piloting.global_transform.origin
	var s: Vector3 = RIGS[pid].box
	var c := world.cam
	if _v.length() > 4.0:
		c.yaw = lerp_angle(c.yaw, piloting.global_rotation.y, 1.0 - exp(-dt * 0.9))
	var b := Basis.from_euler(Vector3(clampf(c.pitch, -1.0, 0.1), c.yaw, 0))
	var want := h + Vector3.UP * (s.y * 0.9) + b.z * (s.z * 1.15 + 4.0)
	want.y = maxf(want.y, maxf(Terrain.height(want.x, want.z), CityPlan.WATER_Y) + 0.8)
	camera.global_position = camera.global_position.lerp(want, 1.0 - exp(-dt * 9.0))
	camera.look_at(h + Vector3.UP * s.y * 0.7)
