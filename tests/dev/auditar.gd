extends Node
## godot --headless res://tests/dev/auditar.tscn -- salida.csv [barrio ...]
## Compara mobiliario con las mallas visibles locales. No cambia los planos.
var archivo: FileAccess
var malla: TriangleMesh


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	archivo = FileAccess.open(args[0], FileAccess.WRITE)
	archivo.store_line("zona,tipo,indice,x,y,z,problema,giro")
	ShibuyaPlan.ensure()
	for zona: String in ShibuyaPlan.infos:
		if args.size() > 1 and zona not in args:
			continue
		revisar(ShibuyaPlan.use(zona))
		ShibuyaPlan.tidy([zona])
	archivo.close()
	get_tree().quit()


func toca(a: Vector3, b: Vector3) -> bool:
	return not malla.intersect_segment(a, b).is_empty()


func brazo(p: Vector3, ang: float, escala: float) -> bool:
	var eje := Vector3(cos(ang), 0, sin(ang))
	var lado := eje.cross(Vector3.UP)
	for dx: float in [-0.16, 0.0, 0.16]:
		var a := p + lado * dx
		for dy: float in [-0.10, 0.10]:
			var b := a + Vector3.UP * dy
			if toca(b + Vector3.UP * 6.56 * escala, b + eje * 0.95 + Vector3.UP * 7.18 * escala) or toca(b + eje * 0.95 + Vector3.UP * 7.18 * escala, b + eje * 2.39 + Vector3.UP * 7.44 * escala):
				return true
	return false


func revisar(w: Ward) -> void:
	var pack = load("res://assets/" + w.id + "/mallas.res")
	var caras := PackedVector3Array()
	for id: String in pack.parts:
		if id.get_slice("_", 0) in ["edif", "suelo", "cartel", "replica"]:
			caras.append_array(pack.parts[id].get_faces())
	malla = TriangleMesh.new()
	if not malla.create_from_faces(caras):
		push_error("Sin geometría en " + w.id)
		return
	var revisados := 0
	var casos := 0
	for tipo in ["lamp", "pole", "tree", "arbol"]:
		var lista: Array = w.data.props.get(tipo, [])
		var tapados := {}
		for oculto in w.data.get("tapados", {}).get(tipo, []):
			tapados[int(oculto)] = true
		for i in range(0, lista.size(), 4):
			var x: float = lista[i]
			var z: float = lista[i + 1]
			if tapados.has(i / 4) or ShibStreet.bajo_via(x, z):
				continue
			var p := w.at(x, z, 0.14) - w.origin
			if tipo != "lamp" and ShibMarks.blocks(w, p + w.origin):
				continue
			if tipo == "pole": p.y -= 0.14
			if tipo == "arbol": p.y -= 0.05
			var largo: bool = tipo == "lamp" and lista[i + 3] < 1.5
			var escala := w.escala_farol(x,z)
			var alto := 7.62 * escala if largo else 4.6 if tipo == "lamp" else 9.5 if tipo == "pole" else 5.0
			var causa := ""
			var giro := 0
			revisados += 1
			for d in [Vector3.ZERO, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
				var base: Vector3 = p + d * 0.09
				if toca(base + Vector3.UP * 0.42, base + Vector3.UP * alto):
					causa = "vertical"
					break
			if causa == "" and largo and brazo(p, lista[i + 2], escala):
				causa = "brazo"
				for g in [90, -90, 180]:
					if not brazo(p, lista[i + 2] + deg_to_rad(g), escala):
						giro = g
						break
			if causa != "":
				casos += 1
				archivo.store_csv_line([w.id, tipo, str(i / 4), str(x), str(p.y), str(z), causa, str(giro)])
	print("ZONA ", w.id, " ", revisados, " ", casos)
	archivo.flush()
	malla = null
