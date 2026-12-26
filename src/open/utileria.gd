class_name Utileria
extends RefCounted
## Lo que hay de verdad en cada escena de la historia: las cosas que la gente lleva, muestra y da, y los muebles donde se sienta.
## Los modelos hs_ salen de tools/utileria.py; el resto, del catalogo de muebles y comidas.

## nombre en el guion -> [modelo, como se agarra]. punta = entre los dedos, de pie (hojas, fotos) · palma = derecho en la mano (vasos, frascos) · dos = con las dos manos
const COSAS := {
	"cuaderno": ["hs_cuaderno", "punta"], "cuaderno_abierto": ["hs_cuaderno_abierto", "dos"], "hoja": ["hs_hoja", "punta"], "lista": ["hs_lista", "punta"], "carta": ["hs_carta", "punta"], "carta_vieja": ["hs_sobre_viejo", "punta"],
	"boleto": ["hs_boleto", "punta"], "dos_boletos": ["hs_dos_boletos", "punta"], "boleto_pato": ["hs_boleto_pato", "punta"], "foto_borrada": ["", "punta"], "foto_akari": ["", "punta"], "foto_puerta": ["", "punta"], "botella": ["hs_botella", "palma"], "silbato": ["hs_silbato", "palma"],
	"campana": ["hs_campana", "palma"], "pieza": ["hs_pieza", "palma"], "taza": ["hs_taza_celeste", "palma"], "taza_oro": ["hs_taza_oro", "palma"], "pedazo": ["hs_pedazo", "punta"], "caja_musica": ["hs_caja_musica", "dos"], "casete": ["hs_casete", "punta"], "casetera": ["hs_casetera", "dos"],
	"sal": ["hs_sal", "palma"], "yuzu": ["hs_yuzu", "dos"], "pulpo": ["hs_pulpo", "dos"], "grulla": ["hs_grulla", "palma"], "grullas": ["hs_grullas", "dos"], "fosforos": ["hs_fosforos", "palma"], "cincel": ["hs_cincel", "palma"], "placa": ["hs_placa", "punta"], "cosmos": ["hs_cosmos", "punta"],
	"te": ["hs_te", "palma"], "tetera": ["hs_tetera", "dos"], "plato": ["hs_plato_cena", "dos"], "arroz": ["hs_arroz", "dos"], "sopa": ["hs_sopa", "dos"], "vianda": ["hs_vianda", "dos"], "palitos": ["hs_palitos", ""], "valija": ["hs_valija", ""],
	"helado": ["cm_helado", "palma"], "camara": ["cp_camera_pro", "dos"], "anillo": ["cp_ring", "palma"], "libro": ["cp_light_novel", "dos"], "bento": ["cm_bento", "dos"], "ramen": ["jp_tazon0", "dos"], "fideos": ["jp_tazon4", "dos"], "bombones": ["cp_chocolate", "dos"], "flores": ["cp_flowers", "palma"], "onigiri": ["cm_onigiri", "dos"],
}
const SUELTAS := {"celular": "phone", "paraguas": "umbrella", "microfono": "mic", "cana": "rod", "pincel": "brush"}      ## las que ya tiene HandProp

## Muebles y cosas de cada escena: "cosas" [modelo, costado, adelante, giro en grados, alto]; "asientos" quien -> [costado, adelante, giro, alto del asiento, pose].
## Costado y adelante van como en el guion: quien habla esta en 0, 0 mirando hacia adelante; giro 180 = mira hacia quien habla.
const PUESTAS := {
	"cena_kiku": {"cosas": [["ph_mesa_pintada", 0.0, 0.85, 0], ["bench_farm", 0.0, 0.0, 0], ["bench_farm", 0.0, 1.72, 180],
		["hs_plato_cena", -0.02, 0.62, 0, 0.77], ["hs_arroz", 0.24, 0.62, 0, 0.77], ["hs_palitos", 0.02, 0.46, 0, 0.77], ["hs_plato_cena", -0.52, 1.10, 180, 0.77], ["hs_arroz", -0.76, 1.08, 0, 0.77], ["hs_palitos", -0.52, 1.25, 180, 0.77], ["hs_plato_cena", 0.52, 1.10, 160, 0.77], ["hs_arroz", 0.28, 1.08, 0, 0.77], ["hs_palitos", 0.52, 1.25, 180, 0.77], ["hs_tetera", 0.68, 0.72, 40, 0.77], ["cp_flowers", -0.72, 0.74, 0, 0.77]],
		"asientos": {"kiku": [0.0, 0.02, 0, 0.47, "sit"], "yo": [-0.52, 1.70, 180, 0.47, "sit"], "akari": [0.52, 1.70, 180, 0.47, "sit"]}},
	"cena_final": {"cosas": [["ph_mesa_pintada", 0.0, 0.85, 0], ["bench_farm", 0.0, 0.0, 0], ["bench_farm", 0.0, 1.72, 180], ["ph_silla_campo", 1.42, 0.85, 90],
		["hs_plato_cena", -0.02, 0.62, 0, 0.77], ["hs_arroz", 0.24, 0.62, 0, 0.77], ["hs_plato_cena", -0.52, 1.10, 180, 0.77], ["hs_arroz", -0.76, 1.08, 0, 0.77], ["hs_plato_cena", 0.40, 1.10, 160, 0.77], ["hs_arroz", 0.16, 1.08, 0, 0.77], ["hs_plato_cena", 0.76, 0.86, 90, 0.77], ["hs_arroz", 0.72, 1.12, 0, 0.77], ["hs_tetera", -0.60, 0.70, 40, 0.77]],
		"asientos": {"kiku": [0.0, 0.02, 0, 0.47, "sit"], "yo": [-0.52, 1.70, 180, 0.47, "sit"], "akari": [0.40, 1.70, 180, 0.47, "sit"]}},
	"arcade": {"cosas": [["kn_fichin", -1.35, -0.7, 0], ["arcade", -2.4, -0.7, 0], ["kn_fichin", 1.45, -0.95, 0], ["ph_taburete", -1.35, 0.35, 0]]},
	"helados": {"cosas": [["ph_carrito_cafe", -1.75, -0.25, 15], ["cm_helado", -1.95, 0.0, 0, 1.0], ["ph_banquito", -0.2, -0.75, 0], ["hs_sal", -1.45, 0.02, 0, 1.02]]},
	"mar": {"cosas": [], "asientos": {"akari": [0.0, 0.0, 20, 0.0, "floor"], "yo": [0.95, 0.0, -20, 0.0, "floor"]}, "vista": true},
	"mar_sola": {"cosas": [], "asientos": {"akari": [0.0, 0.0, 0, 0.0, "floor"]}, "vista": true},
	"camara": {"cosas": [["ph_mesa_madera", -1.15, 0.1, 0], ["cp_camera_pro", -1.25, 0.15, 25, 0.75], ["ph_carpeta", -0.98, 0.0, 10, 0.75], ["x_cordel", 0.0, -1.0, 0]]},
	"aula": {"cosas": [["ph_pizarra", -1.2, -0.35, 20], ["ph_pupitre", -0.95, 1.5, 180], ["books_stack", -0.95, 1.45, 30, 0.72], ["ph_banquito", 1.3, -0.6, 0]]},
	"carro": {"cosas": [["jp_taiko", -1.5, -0.4, 0], ["ph_caja_herr", 1.2, -0.7, 0], ["jp_lampara_shoji", -2.3, -0.7, 0], ["jp_lampara_shoji", 2.0, -0.8, 0]]},
	"taller_mio": {"cosas": [["ph_mesa_rustica", -1.35, 0.1, 0], ["hs_pieza", -1.6, 0.2, 20, 0.80], ["hs_pieza", -1.2, 0.05, 70, 0.80], ["hs_pieza", -1.35, 0.3, 130, 0.80], ["ph_caja_herr", 1.3, -0.75, 0], ["ph_taburete", -1.2, -0.65, 0]]},
	"taller_yae": {"cosas": [["ph_mesa_rustica", -1.35, 0.1, 0], ["hs_taza_oro", -1.65, 0.2, 0, 0.80], ["hs_taza_oro", -1.4, 0.0, 90, 0.80], ["hs_taza_celeste", -1.1, 0.2, 0, 0.80], ["hs_pedazo", -1.25, 0.32, 0, 0.80], ["ph_taburete", -1.2, -0.65, 0]]},
	"fogon": {"cosas": [["ph_fogon", 0.0, 1.0, 0], ["x_fuego", 0.0, 1.0, 0], ["jp_zabuton", 0.0, -0.30, 0], ["jp_zabuton", 0.0, 2.30, 0], ["jp_zabuton", 1.30, 1.0, 0]],
		"asientos": {"taketo": [0.0, -0.30, 0, 0.09, "floor"], "yo": [0.0, 2.30, 180, 0.09, "floor"], "akari": [1.30, 1.0, -90, 0.09, "floor"]}},
	"torii": {"cosas": [["jp_torii", 0.0, -1.7, 0]]},
	"mesa_ume": {"cosas": [["ph_mesa_pintada", -1.75, 0.0, 0], ["hs_yuzu", -1.35, 0.1, 0, 0.77], ["hs_yuzu", -1.6, -0.1, 40, 0.77], ["jp_tazon0", -2.0, 0.1, 0, 0.77], ["ph_jarra", -2.3, -0.1, 0, 0.77], ["ph_canasto", 1.3, -0.7, 0]]},
	"fideos": {"cosas": [["ph_mesa_pintada", 0.0, 0.85, 0], ["bench_farm", 0.0, 0.0, 0], ["bench_farm", 0.0, 1.72, 180], ["jp_tazon0", -0.42, 1.08, 180, 0.77], ["jp_tazon0", 0.42, 1.08, 180, 0.77], ["hs_palitos", -0.65, 1.1, 0, 0.77], ["hs_palitos", 0.66, 1.1, 0, 0.77], ["ph_jarra", 0.0, 0.8, 0, 0.77]],
		"asientos": {"ume": [0.0, 0.02, 0, 0.47, "sit"], "yo": [-0.42, 1.70, 180, 0.47, "sit"], "akari": [0.42, 1.70, 180, 0.47, "sit"]}},
	"muelle": {"cosas": [["ph_balde", -1.1, -0.3, 0], ["ph_cajon_madera", -1.7, 0.3, 80], ["hs_vianda", -1.7, 0.1, 80, 0.46], ["ph_barril", 1.5, -0.8, 0]]},
	"yukatas": {"cosas": [["jp_kimono", -1.6, -0.5, 10], ["jp_lampara_shoji", 1.3, -0.8, 0], ["ph_mesa_madera", 1.75, 0.1, 0], ["jp_lampara_shoji", -2.6, -0.4, 0]]},
	"escenario": {"cosas": [["jp_escenario", 0.0, -1.9, 0]]},
	"libros": {"cosas": [["bookcase", -1.35, -0.6, 10], ["bookcase", 1.4, -0.8, -10], ["books_stack", -0.85, 0.05, 20], ["books_stack", -1.1, 0.2, 70], ["ph_banquito", -0.2, -0.75, 0]]},
	"sumi": {"cosas": [["bench_farm", 0.0, 0.0, 0], ["bench_farm", 0.0, 1.62, 180], ["ph_mesa_te", -0.95, 0.75, 0], ["hs_grullas", -0.95, 0.80, 0, 0.38], ["hs_grulla", -0.78, 0.62, 30, 0.38], ["hs_te", -1.12, 0.65, 0, 0.38]],
		"asientos": {"sumi": [0.0, 0.02, 0, 0.47, "sit"], "yo": [-0.42, 1.60, 180, 0.47, "sit"], "akari": [0.42, 1.60, 180, 0.47, "sit"]}},
	"fotos": {"cosas": [["x_cordel", 0.0, -1.0, 0], ["ph_mesa_madera", -1.3, 0.1, 0], ["cp_camera_pro", -1.35, 0.15, 25, 0.75], ["ph_carpeta", -1.1, -0.05, 10, 0.75]]},
	"bancos": {"cosas": [["bench_farm", 0.0, 0.0, 0], ["bench_farm", 0.0, 1.55, 180], ["ph_farol_aceite", -1.15, 0.1, 0]],
		"asientos": {"farolero": [0.0, 0.02, 0, 0.47, "sit"], "fumi": [0.0, 0.02, 0, 0.47, "sit"], "yo": [-0.42, 1.53, 180, 0.47, "sit"], "akari": [0.42, 1.53, 180, 0.47, "sit"]}},
	"puesto_noche": {"cosas": [["jp_yatai0", -2.9, 0.7, 90], ["ph_taburete", 0.0, 0.0, 0], ["ph_taburete", 0.0, 1.5, 180], ["ph_mesita", 0.0, 0.76, 0], ["jp_tazon1", 0.0, 0.88, 180, 0.70], ["jp_tazon1", 0.0, 0.66, 0, 0.70]],
		"asientos": {"akari": [0.0, 0.0, 0, 0.44, "sit"], "yo": [0.0, 1.5, 180, 0.44, "sit"]}},
	"rana": {"cosas": [["x_rana", -1.0, -0.45, 12]]},
	"nieve": {"cosas": [["x_nieve", -1.5, -0.35, 25], ["ph_caja_herr", 0.95, -0.75, 0], ["ph_balde", -0.55, -0.8, 0]]},
	"nieve_cara": {"cosas": [["x_nieve_cara", -1.5, -0.35, 25], ["ph_caja_herr", 0.95, -1.3, 0], ["ph_balde", -0.55, -0.8, 0]]},
	"musica": {"cosas": [["ph_mesa_madera", -1.2, 0.1, 0], ["hs_caja_musica", -1.35, 0.2, 20, 0.75], ["hs_caja_musica", -1.05, 0.15, -30, 0.75], ["hs_caja_musica", -1.2, -0.12, 80, 0.75], ["ph_vitrina", 1.5, -1.0, 0], ["ph_taburete", -1.1, -0.65, 0]]},
	"puerta_ren": {"cosas": [["x_puerta", 0.0, -0.75, 0]]},
	"casa_te": {"cosas": [["ph_mesa_madera", -1.05, 0.1, 0], ["hs_tetera", -1.15, 0.15, 30, 0.75], ["hs_te", -0.85, 0.2, 0, 0.75], ["hs_te", -0.95, -0.1, 0, 0.75], ["jp_nobori3", 1.4, -0.8, 0], ["jp_lampara_shoji", -1.8, -0.8, 0]]},
	"valija": {"cosas": [["hs_valija", -0.65, 0.05, 20]]},
	"banco_fumie": {"cosas": [["bench_farm", 0.3, 1.65, 180], ["hs_te", -0.15, 1.65, 0, 0.47]], "asientos": {"fumie": [0.3, 1.63, 180, 0.47, "sit"]}},
	"banco": {"cosas": [["bench_farm", 0.0, 0.0, 0]], "asientos": {"akari": [-0.40, 0.02, 0, 0.47, "sit"], "yo": [0.40, 0.02, 0, 0.47, "sit"]}, "vista": true},
}


static func hay(n: String) -> bool: return COSAS.has(n) or SUELTAS.has(n)


## Como la conoce HandProp.
static func clave(n: String) -> String: return SUELTAS[n] if SUELTAS.has(n) else "hs:" + n if COSAS.has(n) else ""


static func agarre(n: String) -> String: return {"punta": "along", "palma": "up", "dos": "two"}.get(COSAS[n][1], "up")


static var _hechas := {}

## La cosa con el agarre en el origen.
static func malla(n: String) -> Mesh:
	if _hechas.has(n):
		return _hechas[n]
	var o := ArrayMesh.new()
	if n.begins_with("foto_"):
		_foto(o, n)
	else:
		var m := Models.furn(COSAS[n][0])
		var b := m.get_aabb()
		var st := SurfaceTool.new()
		var dy: float = {"punta": -0.035, "palma": -b.size.y * (0.5 if b.size.y < 0.17 else 0.35), "dos": -0.03}.get(COSAS[n][1], 0.0)
		for i in m.get_surface_count():
			st.clear()
			st.append_from(m, i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * minf(1.0, 0.36 / maxf(b.size.x, b.size.y))), Vector3(-b.get_center().x, -b.position.y + dy, -b.get_center().z)))
			st.commit(o)
			o.surface_set_material(i, WorldMaterials.for_slot(m.surface_get_material(i)))
	_hechas[n] = o
	return o


## Copia de papel, con su borde blanco.
static func _foto(o: ArrayMesh, n: String) -> void:
	var q := BoxMesh.new()
	q.size = Vector3(0.150, 0.115, 0.002)
	var st := SurfaceTool.new()
	st.append_from(q, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.045, 0)))
	st.commit(o)
	var blanco := StandardMaterial3D.new()
	blanco.albedo_color = Color(0.93, 0.91, 0.86)
	blanco.roughness = 0.5
	o.surface_set_material(0, blanco)
	var p := QuadMesh.new()
	p.size = Vector2(0.136, 0.101)
	st.clear()
	st.append_from(p, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.045, 0.0016)))
	st.commit(o)
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/historia/%s.webp" % n)
	m.roughness = 0.4
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	o.surface_set_material(1, m)


static func _caja(r: Node3D, t: Vector3, p: Vector3, m: Material) -> void:
	var n := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = t
	b.material = m
	n.mesh = b
	n.position = p
	r.add_child(n)


static func _lisa(c: Color, tex := "") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	if tex != "":
		m.albedo_texture = load("res://assets/textures/historia/%s.webp" % tex)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


static func _cuadro(r: Node3D, t: Vector2, p: Vector3, tex: String, giro := 0.0) -> void:
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = t
	q.material = _lisa(Color.WHITE, tex)
	n.mesh = q
	n.position = p
	n.rotation.z = giro
	r.add_child(n)


## Cosas de una sola escena: la puerta con las rayitas, el cartel de la rana, las fotos colgadas, el fuego.
static func especial(id: String) -> Node3D:
	var r := Node3D.new()
	var palo := _lisa(Color(0.36, 0.25, 0.16))
	match id:
		"x_puerta":
			for l: float in [-1.0, 1.0]:
				_caja(r, Vector3(0.12, 2.16, 0.16), Vector3(0.52 * l, 1.08, 0), palo)
			_caja(r, Vector3(1.16, 0.12, 0.16), Vector3(0, 2.1, 0), palo)
			_caja(r, Vector3(0.92, 2.04, 0.05), Vector3(0, 1.02, 0), palo)
			_cuadro(r, Vector2(0.92, 2.0), Vector3(0, 1.0, 0.028), "puerta")
		"x_rana":
			for l: float in [-1.0, 1.0]:
				_caja(r, Vector3(0.07, 1.35, 0.07), Vector3(0.30 * l, 0.67, -0.04), palo)
			_caja(r, Vector3(0.78, 0.52, 0.03), Vector3(0, 1.10, 0), palo)
			_cuadro(r, Vector2(0.78, 0.51), Vector3(0, 1.10, 0.017), "rana")
		"x_cordel":
			for l: float in [-1.0, 1.0]:
				_caja(r, Vector3(0.05, 1.95, 0.05), Vector3(1.35 * l, 0.97, 0), palo)
			_caja(r, Vector3(2.7, 0.008, 0.008), Vector3(0, 1.80, 0), _lisa(Color(0.85, 0.82, 0.74)))
			var blanco := _lisa(Color(0.93, 0.91, 0.86))
			var i := 0
			for t: String in ["foto_borrada", "foto_puerta", "foto_borrada", "foto_akari", "foto_borrada"]:
				var x := -0.96 + 0.48 * i
				_caja(r, Vector3(0.34, 0.27, 0.004), Vector3(x, 1.65, 0), blanco)
				_cuadro(r, Vector2(0.31, 0.24), Vector3(x, 1.65, 0.004), t)
				_caja(r, Vector3(0.018, 0.06, 0.02), Vector3(x, 1.79, 0), palo)
				i += 1
		"x_fuego":
			var n := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(0.75, 0.95)
			q.center_offset = Vector3(0, 0.50, 0)
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/fuego_historia.gdshader")
			m.set_shader_parameter("noise_tex", load("res://assets/textures/noise.png"))
			q.material = m
			n.mesh = q
			n.position.y = 0.10
			r.add_child(n)
			var z := OmniLight3D.new()
			z.light_color = Color(1.0, 0.58, 0.25)
			z.light_energy = 2.2
			z.omni_range = 6.0
			z.position.y = 0.8
			r.add_child(z)
	for n: Node in r.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return r


static func mueble(id: String) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = Models.furn(id)
	for i in n.mesh.get_surface_count():
		n.set_surface_override_material(i, WorldMaterials.for_slot(n.mesh.surface_get_material(i)))
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return n


## Arma la puesta alrededor de `o`, mirando hacia `f`. `piso` da el suelo de un punto.
static func montar(que: String, o: Vector3, f: Vector3, piso: Callable) -> Node3D:
	var r := Node3D.new()
	r.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var base := Transform3D(Basis(Vector3.UP, atan2(f.x, f.z)), o)
	r.transform = base
	var apoyos := []      # muebles ya puestos: lo que lleva alto va arriba del mas cercano
	for e: Array in PUESTAS[que].cosas:
		var n: Node3D = especial(e[0]) if String(e[0]).begins_with("x_") else mueble(e[0])
		n.position = Vector3(-float(e[1]), 0, e[2])      # costado del guion = derecha de quien mira hacia adelante
		if e.size() > 4:
			var y0 := 0.0
			var cerca := INF
			for q: Vector3 in apoyos:
				var d := Vector2(q.x - n.position.x, q.z - n.position.z).length()
				if d < cerca:
					cerca = d
					y0 = q.y
			n.position.y = y0 + float(e[4])
		else:
			n.position.y = piso.call(base * n.position).y - o.y
			var b := AABB(Vector3(-0.5, 0, -0.08), Vector3(1.0, 2.1, 0.16)) if e[0] == "x_puerta" else AABB() if n.get_class() == "Node3D" else Models.furn_box(e[0])
			if b.size.y > 0.3:
				apoyos.append(n.position)
				var c := CollisionShape3D.new()
				c.shape = BoxShape3D.new()
				c.shape.size = b.size
				c.position = b.get_center()
				var s := StaticBody3D.new()
				s.add_child(c)
				n.add_child(s)
			if String(e[0]).begins_with("x_nieve"):
				n.name = e[0]
		n.rotation.y = deg_to_rad(float(e[3]))
		r.add_child(n)
	return r


static func asiento(que: String, quien: String) -> Array: return PUESTAS.get(que, {}).get("asientos", {}).get(quien, [])
