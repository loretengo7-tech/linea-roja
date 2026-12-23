class_name InstanceField
extends Node3D
## Miles de objetos repetidos con un puñado de draw calls: cada modelo tiene un MultiMesh que se rellena solo con las
## celdas cercanas a la camara. Registrar es barato; el costo de GPU depende del radio y no del tamaño de la ciudad.

var cell := 100.0
var _items: Dictionary = {}      ## modelo -> {mesh, radius, cells: {Vector2i: [Transform3D]}, node, colors}
var _at := Vector2i(99999, 0)
var _dirty := true


func add(id: String, mesh: Mesh, xf: Transform3D, radius := 1, color := Color(0, 0, 0, 0), shadow := true) -> void:
	if not _items.has(id):
		_items[id] = {"mesh": mesh, "radius": radius, "cells": {}, "colors": {}, "node": null, "shadow": shadow, "tinted": color.a > 0.0}
	var e: Dictionary = _items[id]
	var c := key(xf.origin)
	if not e.cells.has(c):
		e.cells[c] = []
		e.colors[c] = []
	e.cells[c].append(xf)
	if e.tinted:
		e.colors[c].append(color)
	_dirty = true


## Quita de esas celdas las instancias que `ok(posicion, celda)` rechace.
func keep(cells: Array, ok: Callable) -> void:
	for e: Dictionary in _items.values():
		for c: Vector2i in cells:
			if not e.cells.has(c):
				continue
			var xf := []
			var col := []
			for i in e.cells[c].size():
				if ok.call(e.cells[c][i].origin, c):
					xf.append(e.cells[c][i])
					if e.tinted:
						col.append(e.colors[c][i])
			e.cells[c] = xf
			e.colors[c] = col
	_dirty = true


func key(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x - CityPlan.X0) / cell), floori((p.z - CityPlan.Z0) / cell))


## Transformaciones de un modelo en la celda del punto (para ocultar una instancia o buscar la mas cercana).
func near(id: String, p: Vector3, r := 1) -> Array:
	var out: Array = []
	if _items.has(id):
		var k := key(p)
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				out.append_array(_items[id].cells.get(k + Vector2i(dx, dz), []))
	return out


func update(p: Vector3) -> void:
	var k := key(p)
	if k == _at and not _dirty:
		return
	_at = k
	_dirty = false
	for id: String in _items:
		var e: Dictionary = _items[id]
		var xf: Array = []
		var col: Array = []
		var r: int = e.radius
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				xf.append_array(e.cells.get(k + Vector2i(dx, dz), []))
				if e.tinted:
					col.append_array(e.colors.get(k + Vector2i(dx, dz), []))
		if e.node == null:
			e.node = MultiMeshInstance3D.new()
			e.node.name = id
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = e.tinted
			mm.mesh = e.mesh
			e.node.multimesh = mm
			e.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if e.shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(e.node)
		var m: MultiMesh = e.node.multimesh
		if m.instance_count < xf.size():
			m.instance_count = xf.size() + 16
		m.visible_instance_count = xf.size()
		var stride := 16 if e.tinted else 12
		var buf := PackedFloat32Array()        # leer m.buffer obliga a esperar a la GPU
		buf.resize(m.instance_count * stride)
		for i in xf.size():
			var t: Transform3D = xf[i]
			var o := i * stride
			buf[o] = t.basis.x.x; buf[o + 1] = t.basis.y.x; buf[o + 2] = t.basis.z.x; buf[o + 3] = t.origin.x
			buf[o + 4] = t.basis.x.y; buf[o + 5] = t.basis.y.y; buf[o + 6] = t.basis.z.y; buf[o + 7] = t.origin.y
			buf[o + 8] = t.basis.x.z; buf[o + 9] = t.basis.y.z; buf[o + 10] = t.basis.z.z; buf[o + 11] = t.origin.z
			if e.tinted:
				var c: Color = col[i]
				buf[o + 12] = c.r; buf[o + 13] = c.g; buf[o + 14] = c.b; buf[o + 15] = c.a
		if not buf.is_empty() and DisplayServer.get_name() != "headless":
			m.buffer = buf
			m.custom_aabb = AABB(Vector3(p.x - 500, -30, p.z - 500), Vector3(1000, 420, 1000))
