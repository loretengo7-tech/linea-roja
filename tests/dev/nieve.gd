extends SceneTree
## godot --headless --script res://tests/dev/nieve.gd
## Para regenerar REBAJES, vaciar ese diccionario en PaisMundo, ejecutar y
## copiar las filas Vector2i. Repetir con los datos finales para detectar regresiones.
## Centros y bordes de cada tramo nevado, 11 secciones por 11 muestras.

var cache={}
var m
func mesh(c):
	if not cache.has(c):
		m._armar(c)
		var d=m._hechos.pop_back()
		var pair=[]
		for key in ["solido","ruta_solida"]:
			var tm=TriangleMesh.new()
			if d.has(key):tm.create_from_faces(d[key])
			pair.append(tm if d.has(key) else null)
		cache[c]=pair
	return cache[c]
func _initialize():call_deferred("run")
func run():
	var pais=load("res://src/pais/pais.gd")
	pais.ensure()
	m=load("res://src/pais/pais_mundo.gd").new()
	root.add_child(m)
	m.build()
	var ajustes={}
	var total=0
	var mal=0
	var n=0
	for tr in pais.tramos:
		for k in range(tr.i0,tr.i1):
			var pt=pais.pts[k]
			if pais.bioma(pt.x,pt.z).a<0.35 or pais.pte[k]!=0:continue
			total+=1
			var c=Vector3i(floor((pt.x-pais.x0)/128),floor((pt.z-pais.z0)/128),0)
			var ruta=mesh(c)[1]
			if not ruta:continue
			var gap=-INF
			var worst=pt
			for iu in range(11):
				var u=iu*0.1
				for it in range(-5,6):
					var t=it*0.2
					var pos=pt.lerp(pais.pts[k+1],u)+pais.rumbo(k).cross(Vector3.UP).normalized()*pais.med[k]*t
					var g=Vector3i(floor((pos.x-pais.x0)/128),floor((pos.z-pais.z0)/128),0)
					var tierra=mesh(g)[0]
					if not tierra:continue
					var o=m._caja(c).position
					var x=pos-Vector3(o.x,0,o.y)
					var b=ruta.intersect_segment(x+Vector3.UP*4,x-Vector3.UP*4)
					o=m._caja(g).position
					x=pos-Vector3(o.x,0,o.y)
					var a=tierra.intersect_segment(x+Vector3.UP*4,x-Vector3.UP*4)
					if a and b:
						n+=1
						var h=a.position.y-b.position.y
						if h > -0.015:
							for di in 2:
								for dj in 2:
									var vert=Vector2i(floor((pos.x-pais.x0)/4)+di,floor((pos.z-pais.z0)/4)+dj)
									ajustes[vert]=maxi(ajustes.get(vert,0),ceili((h+0.035)*100))
						if a.position.y-b.position.y>gap:
							gap=a.position.y-b.position.y
							worst=pos
			if gap>0:
				mal+=1
				print("MALLA ",gap," ",k," ",pais.cercano(pt)[0]," ",worst)
	for key in ajustes: print("Vector2i(%d, %d): %d," % [key.x, key.y, ajustes[key]])
	print("TOTAL ",total," mal ",mal," puntos ",n)
	quit(1 if mal or n < 610000 else 0)
