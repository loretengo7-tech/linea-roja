extends Node
## Compila todos los scripts y shaders del proyecto. Sale con codigo 1 si alguno falla.

func _ready() -> void:
	var bad := 0
	var n := 0
	var sh := 0
	for d: String in ["res://src", "res://tools", "res://tests", "res://shaders"]:
		for p in _walk(d):
			if p.ends_with(".gd"):
				n += 1
				var s: GDScript = load(p)
				if s == null or not s.can_instantiate():
					printerr("FALLA ", p)
					bad += 1
			elif p.ends_with(".gdshader"):      # los errores salen por el registro: el CI busca "SHADER ERROR"
				var m := ShaderMaterial.new()
				m.shader = load(p)
				m.shader.get_shader_uniform_list()
				sh += 1
	print("shaders: ", sh)
	print("scripts: %d, con error: %d" % [n, bad])
	get_tree().quit(1 if bad else 0)


func _walk(d: String) -> PackedStringArray:
	var r := PackedStringArray()
	for f in DirAccess.get_files_at(d):
		r.append(d + "/" + f)
	for s in DirAccess.get_directories_at(d):
		r.append_array(_walk(d + "/" + s))
	return r
