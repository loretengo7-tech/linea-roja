class_name Gente
## Personajes listos para elegir: cada uno es un aspecto completo armado con assets/anime. Despues se le puede cambiar todo.
## Quien juega es siempre uno de los dos modelos del dueño, ella o el (PROTA); el nombre lo escribe cada uno. Nagi fue el aspecto anterior:
## queda para las partidas viejas, y Ren, el hermano de Akari, usa el de el (data/life/story.json).

const PROTA := ["prota_f", "prota_m"]
const LISTA := {
	"prota_f": {"name": "Ella", "sex": "f", "a_body": "f_hoshi", "a_cara": "f_hoshi", "a_hair": "hoshi", "hair": 0, "eyes": 2, "skin": 0, "acc": ["hilo"], "age": 20, "frase": "Protagonista. Despertó con un hilo rojo en la muñeca."},
	"prota_m": {"name": "Él", "sex": "m", "a_body": "m_ren", "a_cara": "m_ren", "a_hair": "ren", "hair": 0, "eyes": 12, "skin": 0, "acc": ["hilo"], "age": 20, "frase": "Protagonista. Despertó con un hilo rojo en la muñeca."},
	"nagi_f": {"name": "Nagi", "sex": "f", "a_body": "f_urbana", "a_hair": "largo_a", "hair": 0, "eyes": 9, "skin": 0, "top": "2a2c36", "mechon": "d01424", "acc": ["hilo"], "age": 20, "frase": "Despertó con un hilo rojo en la muñeca."},
	"nagi_m": {"name": "Nagi", "sex": "m", "a_body": "m_urbano", "a_hair": "corto_c", "hair": 0, "eyes": 9, "skin": 0, "top": "2b2d38", "bottom": "1d1f28", "mechon": "d01424", "acc": ["hilo"], "age": 20, "frase": "Despertó con un hilo rojo en la muñeca."},
	"sora": {"name": "Sora", "sex": "f", "a_body": "f_marina", "a_hair": "largo_b", "hair": 13, "eyes": 2, "skin": 0, "mechon": "f0a8c8", "mecha": 2, "age": 19, "frase": "Baila en la calle y nunca llega a horario."},
	"hikari": {"name": "Hikari", "sex": "f", "a_body": "f_capa", "a_hair": "shino", "hair": 4, "eyes": 11, "skin": 0, "age": 19, "frase": "Estudia fotografía y colecciona amaneceres."},
	"yozora": {"name": "Yozora", "sex": "f", "a_body": "f_noche", "a_hair": "oscuro", "hair": 15, "eyes": 8, "skin": 0, "age": 24, "frase": "Toca el piano cuando no la escucha nadie."},
	"suzu": {"name": "Suzu", "sex": "f", "a_body": "f_miko", "a_hair": "capas", "hair": 0, "eyes": 9, "skin": 0, "bottom": "b3202a", "age": 21, "frase": "Barre las hojas del santuario al alba."},
	"momo": {"name": "Momo", "sex": "f", "a_body": "f_rosa", "a_hair": "colitas", "hair": 12, "eyes": 10, "skin": 0, "age": 20, "frase": "Vende crepes y se come la mitad."},
	"kaede": {"name": "Kaede", "sex": "f", "a_body": "f_buzo", "a_hair": "maya", "hair": 18, "eyes": 5, "skin": 1, "top": "d8702c", "age": 20, "frase": "Corre más rápido que el tren de las siete."},
	"yuki": {"name": "Yuki", "sex": "f", "a_body": "f_blanco", "a_hair": "lacio", "hair": 14, "eyes": 2, "skin": 0, "top": "d6e2f2", "age": 23, "frase": "Vino del norte y extraña la nieve."},
	"rei": {"name": "Rei", "sex": "f", "a_body": "f_uni", "a_hair": "mechon", "hair": 9, "eyes": 6, "skin": 0, "mechon": "1a1c24", "mecha": 2, "age": 20, "frase": "Arregla computadoras y habla poco."},
	"natsuki": {"name": "Natsuki", "sex": "f", "a_body": "f_verde", "a_hair": "alta", "hair": 3, "eyes": 3, "skin": 2, "age": 22, "frase": "Sabe el nombre de todas las plantas."},
	"ayame": {"name": "Ayame", "sex": "f", "a_body": "f_yukata", "a_hair": "rodetes", "hair": 10, "eyes": 8, "skin": 0, "top": "5a3f8a", "age": 21, "frase": "No se pierde ningún festival."},
	"chiyo": {"name": "Chiyo", "sex": "f", "a_body": "f_colegio", "a_hair": "gala", "hair": 1, "eyes": 0, "skin": 0, "age": 19, "frase": "Lee en el tren y se pasa de estación."},
	"mirai": {"name": "Mirai", "sex": "f", "a_body": "f_urbana", "a_hair": "bob", "hair": 16, "eyes": 6, "skin": 0, "mechon": "2a50c8", "mecha": 3, "age": 22, "frase": "Diseña videojuegos de madrugada."},
	"tsubaki": {"name": "Tsubaki", "sex": "f", "a_body": "f_noche", "a_hair": "coleta", "hair": 17, "eyes": 12, "skin": 0, "top": "8a1622", "age": 26, "frase": "Canta en un bar con seis mesas."},
	"kohaku": {"name": "Kohaku", "sex": "f", "a_body": "f_blusa", "a_hair": "melena", "hair": 5, "eyes": 12, "skin": 0, "age": 20, "frase": "Tiene tres gatos y ninguna llave."},
	"umi": {"name": "Umi", "sex": "f", "a_body": "f_marina", "a_hair": "lado", "hair": 9, "eyes": 2, "skin": 3, "top": "1f4f8a", "bottom": "e8eaf0", "age": 21, "frase": "Hace surf hasta en invierno."},
	"ringo": {"name": "Ringo", "sex": "f", "a_body": "f_verde", "a_hair": "hongo", "hair": 6, "eyes": 3, "skin": 0, "bottom": "a82430", "age": 20, "frase": "Dibuja mangas en servilletas."},
	"haruka": {"name": "Haruka", "sex": "f", "a_body": "f_capa", "a_hair": "revuelto", "hair": 2, "eyes": 1, "skin": 1, "bottom": "6a2430", "age": 20, "frase": "Capitana de todo lo que haya para jugar."},
	"ryo": {"name": "Ryo", "sex": "m", "a_body": "m_abrigo", "a_hair": "ondas", "hair": 1, "eyes": 1, "skin": 0, "age": 20, "frase": "Toca la guitarra en la estación."},
	"kaito": {"name": "Kaito", "sex": "m", "a_body": "m_urbano", "a_hair": "revuelto", "hair": 9, "eyes": 2, "skin": 0, "bottom": "2a3042", "mechon": "8fd0f0", "mecha": 2, "age": 22, "frase": "Reparte en bicicleta, llueva o truene."},
	"akio": {"name": "Akio", "sex": "m", "a_body": "m_cardigan", "a_hair": "lado", "hair": 3, "eyes": 3, "skin": 0, "age": 23, "frase": "Hace el mejor café del barrio."},
	"shiro": {"name": "Shiro", "sex": "m", "a_body": "m_colegio", "a_hair": "corto", "hair": 14, "eyes": 4, "skin": 0, "age": 19, "frase": "Escucha más de lo que habla."},
	"hayate": {"name": "Hayate", "sex": "m", "a_body": "m_buzo", "a_hair": "alta", "hair": 17, "eyes": 9, "skin": 1, "top": "1c1e26", "age": 21, "frase": "Corre en la montaña todas las noches."},
	"kenji": {"name": "Kenji", "sex": "m", "a_body": "m_yukata", "a_hair": "corto_c", "hair": 0, "eyes": 0, "skin": 2, "top": "20284a", "age": 27, "frase": "Fabrica faroles, como su abuelo."},
	"itsuki": {"name": "Itsuki", "sex": "m", "a_body": "m_uni", "a_hair": "capas", "hair": 2, "eyes": 3, "skin": 0, "acc": ["glasses"], "age": 21, "frase": "Astrónomo de azotea."},
	"taiga": {"name": "Taiga", "sex": "m", "a_body": "m_buzo", "a_hair": "hongo", "hair": 18, "eyes": 5, "skin": 3, "top": "d8982c", "age": 20, "frase": "Conoce todos los puestos de ramen."},
	"zen": {"name": "Zen", "sex": "m", "a_body": "m_urbano", "a_hair": "oscuro", "hair": 7, "eyes": 8, "skin": 0, "top": "5a5f70", "mechon": "6a45b8", "mecha": 3, "age": 25, "frase": "Repara motos y no cobra a los vecinos."},
	"minato": {"name": "Minato", "sex": "m", "a_body": "m_cardigan", "a_hair": "ondas", "hair": 13, "eyes": 11, "skin": 0, "top": "e8eaf2", "age": 22, "frase": "Pesca de madrugada y dibuja de tarde."},
	"jin": {"name": "Jin", "sex": "m", "a_body": "m_abrigo", "a_hair": "melena", "hair": 0, "eyes": 12, "skin": 4, "top": "d8d2c4", "age": 24, "frase": "Escribe canciones y no las muestra."},
}


static func look(id: String) -> Dictionary:
	var e: Dictionary = LISTA[id]
	var l := Look.default_look(e.sex)
	for k: String in e:
		if l.has(k) or k == "a_cara":
			l[k] = e[k].duplicate() if e[k] is Array else e[k]
	l.a_de = l.outfit
	return l


## Que personaje de la lista es este aspecto; "" si ya se le cambio algo.
static func cual(l: Dictionary) -> String:
	if Look.hero(l) != "":
		return ""
	for id: String in LISTA:
		var d := look(id)
		var ok := true
		for k: String in d:
			if not k in ["height", "acc"] and str(l.get(k, d[k])).trim_suffix(".0") != str(d[k]).trim_suffix(".0"):
				ok = false
				break
		if ok:
			return id
	return ""


## El protagonista que es este aspecto, con cualquier ropa o corte; "" en las partidas viejas.
static func prota(l: Dictionary) -> String:
	for id: String in PROTA:
		if l.get("a_cara", "") == LISTA[id].a_cara and Look.hero(l) == "":
			return id
	return ""
