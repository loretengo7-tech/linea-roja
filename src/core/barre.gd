class_name Barre
extends Node
## Trabajo que se reparte entre cuadros: borrar lo que quedo atras y escribir carteles.
## Borra de a poco lo que quedo atras. Un aeropuerto son mas de cuatro mil piezas: soltarlas todas juntas frenaba un cuadro entero.

const MS := 1.2
static var _yo: Barre
var _l: Array[Node] = []
var _letras: Array = []          ## [cartel, texto]


func _enter_tree() -> void: _yo = self
func _exit_tree() -> void:
	if _yo == self: _yo = null


static func saca(n: Node) -> void:
	if not is_instance_valid(n): return
	if _yo == null or not n.is_inside_tree():
		n.queue_free()
		return
	n.process_mode = Node.PROCESS_MODE_DISABLED
	if n is Node3D: (n as Node3D).visible = false
	_yo._l.append(n)


## Escribe un cartel cuando le toque, uno por cuadro: dibujar cada texto lleva unos 2 ms y un aeropuerto tiene cuarenta.
static func letra(l: Label3D, s: String) -> void:
	if _yo: _yo._letras.append([l, s])
	else: l.text = s


func _process(_dt: float) -> void:
	while not _letras.is_empty():
		var e: Array = _letras.pop_front()
		if not is_instance_valid(e[0]) or e[0].is_queued_for_deletion() or e[0].text != "": continue
		e[0].text = e[1]
		break
	if _l.is_empty(): return
	var hasta := Time.get_ticks_usec() + int(MS * 1000.0)
	while not _l.is_empty() and Time.get_ticks_usec() < hasta:
		var n: Node = _l[0] if is_instance_valid(_l[0]) else null
		if n == null or n.is_queued_for_deletion():
			_l.pop_front()
			continue
		if n.has_method("ocupado") and n.call("ocupado"):      # se intenta en otro cuadro; mientras, sigue otro
			_l.append(_l.pop_front())
			break
		if n.get_child_count() == 0:
			_l.append(_l.pop_front())      # si en este instante lo esta usando otro hilo, free() falla: queda anotado y se prueba despues
			n.free()
			continue
		var h := n.get_child(-1)
		while h.get_child_count() > 0: h = h.get_child(-1)
		h.free()
