extends SceneTree
## godot --headless --script res://tests/dev/retiro.gd
## Comprobar esquinas, centros y lados de las casas y bloques en los cuatro
## niveles de detalle de la region de Sapporo y Shin-Chitose.

func _initialize():call_deferred("run")
func run():
	var p=load("res://src/pais/pais.gd")
	p.ensure()
	var m=load("res://src/pais/pais_mundo.gd").new()
	root.add_child(m)
	m.build()
	var total=0
	var hits=0
	for z in range(4):
		var side=128<<z
		for x in range(floor((4700-p.x0)/side),ceili((7260-p.x0)/side)):
			for j in range(floor((-24200-p.z0)/side),ceili((-21600-p.z0)/side)):
				var r=m._caja(Vector3i(x,j,z))
				var l={}
				m.detalle._casas(r,z,true,l,[{},{},{},{}],[],load("res://src/track/bake/mesh_buffer.gd").new())
				for kind in ["caja","casa"]:
					var a=l.get(kind,[])
					for i in range(0,a.size(),16):
						total+=1
						var d=INF
						for u in [-0.5,0,0.5]:
							for v in [-0.5,0,0.5]:
								var wx=r.position.x+a[i+3]+a[i]*u+a[i+2]*v
								var wz=r.position.y+a[i+11]+a[i+8]*u+a[i+10]*v
								d=min(d,p.ruta(wx,wz).x)
						if d<p.ANCHO:
							hits+=1
							print("TAPA ",z," ",kind," ",r.position+Vector2(a[i+3],a[i+11])," ",d)
	print("FIN ",total," ",hits)
	quit(1 if hits or total < 5000 else 0)
