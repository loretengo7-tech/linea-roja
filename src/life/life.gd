extends Node
## Estado de la vida del jugador y sus sistemas. Todo lo persistente vive en `s` (un solo diccionario por ranura),
## asi el dinero, los objetos y las propiedades se guardan juntos y nunca pueden duplicarse por un guardado parcial.
## Los sistemas no conocen escenas ni interfaz: avisan por senales.

signal notified(title: String, text: String, kind: String)
signal money_changed(delta: float, reason: String)
signal need_warning(id: String)
signal hour_passed(hour: int)
signal day_passed(day: int)
signal deed(what: String, info: Dictionary)      ## algo que el jugador hizo (misiones, estadisticas)
signal look_changed
signal fainted(reason: String)
signal loaded
signal saving                                     ## ultimo momento para anotar posiciones

const VERSION := 3
const SLOTS := 4
const MONTHS := ["Enero", "Febrero", "Marzo", "Abril", "Mayo", "Junio", "Julio", "Agosto", "Septiembre", "Octubre", "Noviembre", "Diciembre"]
const DAYS := ["Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado", "Domingo"]
const SEASONS := ["Invierno", "Primavera", "Verano", "Otoño"]
const START_DAY := 60          ## 1 de marzo (meses de 30 dias)
const START_YEAR := 2041
## Las cuentas van en una unidad propia; en pantalla todo se muestra en yenes. Asi las partidas de antes y las de otros jugadores siguen valiendo.
const YEN := 150.0
const CAPITAL := 500000000.0 * 161.935 / YEN     ## 500 millones de dolares al cambio del 25/12/2026: 80.967.500.000 yenes, al empezar en el iPhone (ver give_capital)

var s: Dictionary = {}
var slot := -1
var active := false                 ## hay una partida cargada
var running := false                ## el reloj corre (falso en menus y carreras)
var dir := "user://"
var data: Dictionary = {}           ## catalogos de data/life
var bank: LifeBank
var needs: LifeNeeds
var bag: LifeInventory
var estate: LifeEstate
var garage: LifeGarage
var work: LifeWork
var pets: LifePets
var kids: LifeKids
var social: LifeSocial
var missions: LifeMissions
var business: LifeBusiness
var events: LifeEvents
var story: LifeStory
var race_return: Dictionary = {}    ## carrera en curso iniciada desde el mundo
var _hour := -1
var _day := -1
var _autosave := 0.0
var _dirty := false


var duo: LifeDuo
var campus: LifeCampus
var red: LifeRed
var mado: LifeMado
var ruedas: LifeRuedas
var shared := false              ## hay amigos en la ciudad: el reloj es comun
var wait := 0.0                  ## minutos que este reloj espera al de quien abrio la ciudad
var shared_weather := ""        ## clima de quien abrio la ciudad en red
var rich := OS.get_name() == "iOS"   ## este telefono arranca con el capital completo


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	for f in ["items", "recipes", "clothes", "vehicles", "jobs", "businesses", "furniture", "pets", "races", "missions", "skills", "npcs", "dialogue", "school", "story", "campus", "red", "mado", "ruedas"]:
		data[f] = JSON.parse_string(FileAccess.get_file_as_string("res://data/life/%s.json" % f))
	bank = LifeBank.new(); needs = LifeNeeds.new(); bag = LifeInventory.new(); estate = LifeEstate.new(); garage = LifeGarage.new(); work = LifeWork.new()
	pets = LifePets.new(); kids = LifeKids.new(); social = LifeSocial.new(); missions = LifeMissions.new(); business = LifeBusiness.new(); events = LifeEvents.new(); story = LifeStory.new(); duo = LifeDuo.new(); campus = LifeCampus.new(); red = LifeRed.new(); mado = LifeMado.new(); ruedas = LifeRuedas.new()
	data.mado["cuentas"] = data.red.cuentas      # la misma gente en las dos redes
	deed.connect(missions.on_deed)


# ---------------------------------------------------------------- partidas

func file(n: int) -> String:
	return dir + "life_%d.json" % n


func new_game(n: int, who: Dictionary, mode: String) -> void:
	slot = n
	var free := mode == "libre"
	s = {
		"version": VERSION, "name": who.get("name", "Alex"), "surname": who.get("surname", "Vega"), "mode": mode, "look": who.get("look", Look.default_look()), "saved": 0,
		"minutes": 8.0 * 60.0, "weather": "", "seed": randi() % 1000000, "pos": [], "yaw": 0.0, "inside": "room_start",
		"cash": 5000000.0 if free else 180.0, "bank": 5000000.0 if free else 320.0, "log": [], "loans": [], "bills": [], "index": {"fuel": 1.0, "food": 1.0, "property": 1.0, "cars": 1.0},
		"needs": {"hunger": 62.0, "thirst": 66.0, "energy": 84.0, "sleep": 88.0, "health": 100.0, "hygiene": 74.0, "stress": 18.0, "stamina": 100.0, "comfort": 50.0},
		"inv": {"player": [], "home": []}, "clothes": [], "props": {}, "cars": [], "car": "", "uid": 1,
		"job": {}, "jobs": {}, "biz": {}, "pets": [], "missions": {"done": [], "count": {}}, "skills": {}, "rep": 0.0, "social": {}, "msgs": [], "events": [], "photos": 0,
		"used": [], "stats": {}, "needs_on": not free, "home": "room_start", "pais": 1,
	}
	var casa: String = estate.starter(who.barrio) if who.has("barrio") else ""
	if casa != "":      # se empieza en un barrio tranquilo, con un auto en la puerta
		s.inside = casa
		s.home = casa
		s["estreno"] = true
	for k: String in data.skills:
		s.skills[k] = 0.0
	if free:
		for k: String in data.skills:
			s.skills[k] = 900.0
		s.rep = 60.0
	var fi: int = Look.faces(s.look.sex).find(s.look.outfit)
	s.clothes.append("%s_%d" % [s.look.sex, maxi(fi, 0)])
	estate.grant_rental(s.home)
	if casa != "":
		estate.rec(casa)["rent"] = 70.0
	bag.add("player", "water", 1)
	active = true
	_hour = -1
	_day = -1
	garage.refresh_used()
	garage.give_pack()
	if rich:
		give_capital(true)
	if casa != "":
		message("Mi garaje", "Te dejamos un auto cerca de tu casa. Los otros %d están en tu garaje, en Ciudad Neón: desde el teléfono, en Vehículos, podés pedir que te traigan cualquiera." % (LifeGarage.GIFT.size() - 1))
	else:
		message("Mi garaje", "Tus %d autos ya están guardados en tu garaje, en la plaza a una cuadra de la pensión. Entrá caminando, elegí uno y salí manejando." % LifeGarage.GIFT.size())
	message("La encargada" if casa != "" else "Alba (pensión)", ("¡Bienvenid@ a %s! " % estate.info(s.home).district if casa != "" else "¡Bienvenid@ a Ciudad Neón! ") + "La pieza está paga por una semana. Después son ¥10.500 por semana." if not free else "Modo libre: todo desbloqueado. Usá el teléfono para crear vehículos, elegir propiedades, hora y clima.")
	save_game()
	loaded.emit()


func load_game(n: int) -> bool:
	var d := _read(n)
	if d.is_empty():
		return false
	slot = n
	s = d
	active = true
	_hour = -1
	_day = -1
	if not s.get("pack", false):      # partidas de versiones anteriores
		garage.give_pack()
		message("Mi garaje", "Ahora tenés garaje propio en la plaza del Barrio Residencial, a una cuadra de la pensión, con %d autos listos para usar." % LifeGarage.GIFT.size())
	if rich:
		give_capital(false)
	loaded.emit()
	return true


## Capital inicial, una sola vez por partida. La nueva arranca con el total justo; a la que ya existia se le suma.
func give_capital(fresh: bool) -> void:
	if s.get("dolares", false):
		return
	s["dolares"] = true      # quien ya habia recibido el capital viejo, en yenes, tambien recibe este
	s["capital"] = true
	s["regalo"] = true
	if s.mode == "libre" and fresh:
		return              # el modo libre ya arranca con de todo
	if fresh:
		s.cash = 5000.0
		s.bank = CAPITAL - s.cash
	else:
		s.bank += CAPITAL
	bank.log_move(CAPITAL, "Capital: 500 millones de dólares", "bank")
	message("Banco Neón", "Se acreditaron 500 millones de dólares: %s al cambio del día." % money(CAPITAL))


## Lee la ranura; si el archivo quedo a medias usa la copia anterior.
func _read(n: int) -> Dictionary:
	for p in [file(n), file(n) + ".bak"]:
		if FileAccess.file_exists(p):
			var j := JSON.new()
			if j.parse(FileAccess.get_file_as_string(p)) == OK and j.data is Dictionary and j.data.has("needs") and j.data.has("end"):
				return _migrate(j.data)
	return {}


func _migrate(d: Dictionary) -> Dictionary:
	var v := int(d.get("version", 1))
	if v < 2:
		d["events"] = []
		d["home"] = d.get("home", "room_start")
	if v < 3:
		d.index["cars"] = 1.0
	if not d.has("pais"):      # con un solo pais los lugares cambiaron de posicion
		for c: Dictionary in [d] + d.get("cars", []):
			if c.get("pos", []).size() == 3:
				var p := ShibuyaPlan.moved(Vector3(c.pos[0], c.pos[1], c.pos[2]))
				c.pos = [p.x, p.y, p.z]
		d["pais"] = 1
	for k: String in data.skills:
		if not d.skills.has(k):
			d.skills[k] = 0.0
	# Quien habia elegido un personaje de los que ya no se pueden usar sigue siendo el o ella; nombre, edad y todo lo demas quedan
	if d.look.get("hero", "") != "":
		var edad := int(d.look.get("age", Look.AGE))
		d.look = Gente.look("prota_f" if d.look.get("sex", "m") == "f" else "prota_m")
		d.look.age = maxi(edad, 18)
	d.version = VERSION
	return d


func save_game() -> bool:
	if not active or slot < 0:
		return false
	saving.emit()
	_dirty = false
	_autosave = 0.0
	s.saved = int(Time.get_unix_time_from_system())
	var out := s.duplicate()
	out["end"] = 1     # marca de archivo completo
	var p := file(slot)
	var f := FileAccess.open(p + ".tmp", FileAccess.WRITE)
	if f == null:
		notify("No se pudo guardar", error_string(FileAccess.get_open_error()), "bad")
		return false
	f.store_string(JSON.stringify(out))
	f.close()
	if FileAccess.file_exists(p):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(p), ProjectSettings.globalize_path(p + ".bak"))
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(p + ".tmp"), ProjectSettings.globalize_path(p)) == OK


func delete_game(n: int) -> void:
	for e in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(file(n) + e):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file(n) + e))
	if n == slot:
		close()


func close() -> void:
	active = false
	running = false
	slot = -1
	s = {}


## Resumen de cada ranura para el menu.
func slots() -> Array:
	var o := []
	for i in SLOTS:
		var d := _read(i)
		o.append({} if d.is_empty() else {"slot": i, "name": d.name + " " + d.surname, "mode": d.mode, "day": int(d.minutes / 1440.0) + 1, "money": d.cash + d.bank, "saved": int(d.saved), "look": d.look, "luces": d.get("story", {}).get("done", []).size() if d.get("story") is Dictionary else 0})
	return o


func latest_slot() -> int:
	var b := -1
	var t := -1
	for e: Dictionary in slots():
		if not e.is_empty() and e.saved > t:
			t = e.saved
			b = e.slot
	return b


func touch() -> void:
	_dirty = true


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT] and active:
		save_game()


# ---------------------------------------------------------------- reloj

func _process(dt: float) -> void:
	if not active or not running:
		return
	var step := dt / 60.0 * float(SaveSystem.setting("time_scale"))
	if wait > 0.0:                    # el otro telefono va mas atras: se lo espera
		var w := minf(wait, step)
		wait -= w
		step -= w
	if step > 0.0:
		advance(step, "", true)
	_autosave += dt
	if _autosave > (12.0 if _dirty else 60.0):
		save_game()


## Avanza el tiempo del juego. `resting`: dormir o viajar; las necesidades se tratan aparte.
## Con amigos conectados la hora es de todos: usar algo cansa o alimenta igual, pero no adelanta el reloj (ver NetPlay).
func advance(minutes: float, resting := "", clock := false) -> void:
	var left := minutes
	if shared and not clock:
		while left > 0.0:
			var q := minf(left, 60.0)
			needs.tick(q, resting)
			pets.tick(q)
			kids.tick(q)
			left -= q
		return
	while left > 0.0:
		var step := minf(left, 60.0 - fmod(s.minutes, 60.0) if fmod(s.minutes, 60.0) > 0.0 else 60.0)
		step = minf(maxf(step, 0.0001), left)
		s.minutes += step
		left -= step
		needs.tick(step, resting)
		pets.tick(step)
		kids.tick(step)
		var h := int(s.minutes / 60.0)
		if h != _hour:
			var first := _hour < 0
			_hour = h
			if not first:
				_on_hour(h % 24)
			hour_passed.emit(h % 24)
		var d := day()
		if d != _day:
			var first_day := _day < 0
			_day = d
			if not first_day:
				_on_day(d)
				day_passed.emit(d)


func _on_hour(h: int) -> void:
	work.on_hour(h)
	kids.on_hour(h)
	events.on_hour(h)
	estate.on_hour(h)
	red.on_hour()


func _on_day(d: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([s.seed, d, "eco"])
	for k: String in s.index:
		var v: float = s.index[k]
		s.index[k] = clampf(v + r.randf_range(-0.035, 0.035) + (1.0 - v) * 0.08, 0.72, 1.4)
	bank.on_day(d)
	estate.on_day(d)
	business.on_day(d)
	garage.on_day(d)
	bag.on_day()
	pets.on_day()
	kids.on_day()
	campus.on_day(d)
	touch()


func day() -> int: return int(s.minutes / 1440.0)
func hour() -> float: return fmod(s.minutes / 60.0, 24.0)
func weekday() -> int: return day() % 7
func time_text(m := -1.0) -> String:
	var t: float = s.minutes if m < 0.0 else m
	return "%02d:%02d" % [int(t / 60.0) % 24, int(t) % 60]


func date(d := -1) -> Dictionary:
	var n := (day() if d < 0 else d) + START_DAY
	return {"day": n % 30 + 1, "month": (n / 30) % 12, "year": START_YEAR + n / 360, "week": (n - START_DAY) / 7 + 1, "weekday": (n - START_DAY) % 7}


func date_text(d := -1) -> String:
	var t := date(d)
	return "%s %d de %s" % [DAYS[t.weekday], t.day, MONTHS[t.month].to_lower()]


## Japon, hemisferio norte: 0 invierno (diciembre a febrero), 1 primavera, 2 verano, 3 otoño
func season() -> int:
	var m: int = date().month
	return 0 if m in [11, 0, 1] else 1 if m in [2, 3, 4] else 2 if m in [5, 6, 7] else 3


# ---------------------------------------------------------------- clima (pronostico determinista por tramos de 3 horas)

const CORTES := 0.3      ## parte de las tormentas que deja sin luz a una zona
func forecast(d: int, block: int) -> String:
	var r := RandomNumberGenerator.new()
	r.seed = hash([s.seed, d, block / 2, "clima"])
	var t := r.randf()
	var wet: float = [0.18, 0.30, 0.36, 0.28][season()]
	if d == 0 and block < 5:
		return "clear"
	if t < wet * 0.35: return "drizzle"
	if t < wet * 0.8: return "rain"
	if t < wet: return "storm"
	if t < wet + 0.05: return "fog" if block <= 2 else "cloudy"
	if t < wet + 0.14: return "wind"
	if t < wet + 0.32: return "cloudy"
	if t < wet + 0.55: return "partly"
	return "clear"


## Proximo rato con lluvia, en minutos de la partida: {de, a, que}, o vacio si en dos dias no llueve. Sale del mismo pronostico que mueve el cielo.
func proxima_lluvia() -> Dictionary:
	const MOJA := ["drizzle", "rain", "storm"]
	var o := {}
	var ts := Frentes.cortes(s.minutes, 48, adelanto)
	for k in ts.size():
		var m := float(ts[k])
		var w := weather() if k == 0 else tiempo_en(m)
		if w in MOJA:
			if o.is_empty(): o = {"de": m, "que": w}
			elif w == "storm" or o.que == "drizzle": o.que = w
			o["a"] = float(ts[k + 1]) if k + 1 < ts.size() else (floorf(m / 60.0) + 1.0) * 60.0
		elif not o.is_empty():
			break
	return o


## Cuanto antes que en Shibuya pasa el frente por donde esta el jugador, en minutos (ver Frentes). Lo pone el mundo al cambiar de lugar.
var adelanto := 0.0
## Que tiempo va a hacer en un minuto de la partida, con las alertas de tormenta incluidas. Lo usan el cielo, la tele y el telefono.
## `ad` es el lugar (Frentes.de); sin el, donde esta el jugador. Tifones y alertas valen para todo el pais a la misma hora.
func tiempo_en(m: float, ad := INF) -> String:
	var u := _en_tifon(m)
	if u >= 0.0 and u <= TIFON_DURA:
		return "cloudy" if absf(u - TIFON_OJO) < 0.42 else "rain" if u < 1.5 or u > TIFON_DURA - 1.0 else "storm"
	var d := int(m / 1440.0)
	var h := fposmod(m, 1440.0) / 60.0
	if h >= LifeEvents.KINDS.storm[2] and h < LifeEvents.KINDS.storm[3] and "storm" in events.today(d):
		return "storm"
	var ma := maxf(m + (adelanto if ad == INF else ad), 0.0)
	return forecast(int(ma / 1440.0), int(fposmod(ma, 1440.0) / 180.0))


const TIFON_DURA := 11.0         ## horas
const TIFON_OJO := 5.5           ## a esta hora de haber empezado pasa el ojo: afloja un rato y vuelve
## El tifon de una tanda de diez dias: el minuto en que empieza, o -1 si no hay. Sale de la semilla: se puede anunciar, y al cargar es el mismo.
## No sigue la temporada real (la partida arranca en marzo y un año son muchas horas), pero en verano y otoño es mas probable y en invierno no hay.
func _tifon_de(tanda: int) -> float:
	var cuanto := int(SaveSystem.setting("tifones"))
	if tanda < 0 or cuanto == 0: return -1.0
	var r := RandomNumberGenerator.new()
	r.seed = hash([s.get("seed", 0), tanda, "tifon"])
	var tira := r.randf()
	var d := tanda * 10 + r.randi_range(3, 8)
	var h := r.randi_range(8, 15)
	var mes: int = date(d).month
	var chance: float = 0.0 if mes in [11, 0, 1] else 0.9 if mes in [6, 7, 8, 9] else 0.55
	return d * 1440.0 + h * 60.0 if tira < (1.0 if cuanto == 2 and chance > 0.0 else chance) else -1.0


## Horas desde que empezo el tifon de esos dias; -1 si no hay ninguno cerca.
func _en_tifon(m: float) -> float:
	for k in 2:
		var de := _tifon_de(int(m / 14400.0) - k)
		if de >= 0.0 and m >= de and m < de + 1440.0: return (m - de) / 60.0
	return -1.0


## Con el tifon encima los negocios no abren, salvo los de 24 horas: desde la primera hora hasta que termina, tambien durante el ojo.
## Un episodio de la historia en marcha los encuentra abiertos. Se pregunta por cada local: se calcula una vez por hora de juego.
var historia := false
var _cierre := [-1, false]
func cierran_por_tifon() -> bool:
	if not active or historia or _manda(): return false
	var hora := int(s.minutes / 60.0)
	var k := hash(Vector3i(hora, int(s.get("seed", 0)), int(SaveSystem.setting("tifones"))))
	if _cierre[0] != k:
		var u := _en_tifon(hora * 60.0)
		_cierre = [k, u >= 1.0 and u < TIFON_DURA]
	return _cierre[1]


## El proximo tifon que empieza dentro de esos minutos, o -1.
func proximo_tifon(dentro: float, m := -1.0) -> float:
	if m < 0.0: m = s.minutes
	for k in int(dentro / 14400.0) + 2:
		var de := _tifon_de(int(m / 14400.0) + k)
		if de > m and de <= m + dentro: return de
	return -1.0


var tifon_ya := false             ## modo libre: el que se elige a mano en la pantalla de clima
func _manda() -> bool: return shared_weather != "" or s.weather != ""
## Fuerza del tifon, 0 a 1. Crece, afloja en el ojo y se va.
func tifon(m := -1.0) -> float:
	if m < 0.0:
		if _manda(): return 0.95 if tifon_ya and shared_weather == "" and s.weather == "storm" else 0.0
		m = s.minutes
	var u := _en_tifon(m)
	if u < 0.0: return 0.0
	return smoothstep(0.3, 4.2, u) * smoothstep(TIFON_DURA, 7.6, u) * (1.0 - 0.9 * smoothstep(0.60, 0.30, absf(u - TIFON_OJO)))


## Agua en las calles: sube despues de unas horas de lluvia y tarda en irse.
func riada(m := -1.0) -> float:
	if m < 0.0:
		if _manda(): return 0.9 if tifon() > 0.0 else 0.0
		m = s.minutes
	var u := _en_tifon(m)
	return smoothstep(2.4, 6.0, u) * smoothstep(17.0, 10.5, u) if u > 0.0 else 0.0


## Corte de luz de este lugar a esta hora: (parte a oscuras, semilla). Se decide una vez por tormenta y por zona, con la semilla de la partida:
## al cargar o al volver es el mismo. La mayoria de las tormentas no corta nada. Al final la luz vuelve por sectores.
func corte(zona: String, m := -1.0) -> Vector2:
	if m < 0.0: m = s.minutes
	for k in 2:      # la tormenta de ahora o la anterior: el corte puede seguir un rato despues
		var tramo := floori(m / 360.0) - k
		if tramo < 0: break
		var r := RandomNumberGenerator.new()
		r.seed = hash([s.seed, tramo, zona, "corte"])
		var tira := r.randf()
		var de := tramo * 360.0 + r.randf_range(15.0, 300.0)
		var dura := r.randf_range(50.0, 130.0)
		var parte := r.randf_range(0.45, 0.9)
		var semilla := r.randf_range(0.0, 60.0)
		if tira > (0.85 if tifon(de) > 0.3 else CORTES): continue
		if m < de or m > de + dura or tiempo_en(de) != "storm": continue
		return Vector2(parte * (1.0 - smoothstep(0.45, 1.0, (m - de) / dura)), semilla)
	return Vector2.ZERO


func aviso_lluvia() -> String:
	var tf := proximo_tifon(2880.0)
	if tifon() > 0.05: return "Tifón sobre la zona. No salgas si no hace falta: hay calles anegadas."
	if tf >= 0.0: return "Aviso de tifón: llega %s a las %s." % ["hoy" if int(tf / 1440.0) == day() else "mañana" if int(tf / 1440.0) == day() + 1 else "pasado mañana", time_text(tf)]
	var r := proxima_lluvia()
	if r.is_empty():
		return "Sin lluvia a la vista en los próximos dos días."
	var dia := func(m: float) -> String: return ("" if int(m / 1440.0) == day() else "mañana a las " if int(m / 1440.0) == day() + 1 else "pasado mañana a las ") + time_text(m)
	var n: String = {"drizzle": "Llovizna", "rain": "Lluvia", "storm": "Tormenta"}[r.que]
	return "%s hasta %s%s." % [n, "las " if int(r.a / 1440.0) == day() else "", dia.call(r.a)] if r.de <= s.minutes else "%s desde %s%s hasta %s%s." % [n, "las " if int(r.de / 1440.0) == day() else "", dia.call(r.de), "las " if int(r.a / 1440.0) == day() else "", dia.call(r.a)]


func weather() -> String:
	if shared_weather != "":
		return shared_weather
	if s.weather != "":
		return s.weather
	return tiempo_en(s.minutes)


# ---------------------------------------------------------------- varios

func free_mode() -> bool: return active and s.mode == "libre"
func full_name() -> String: return "%s %s" % [s.name, s.surname]


func skill(k: String) -> int:
	return int(sqrt(float(s.skills.get(k, 0.0)) / 9.0))     # nivel 10 = 900 puntos


func skill_progress(k: String) -> float:
	return sqrt(float(s.skills.get(k, 0.0)) / 9.0) - skill(k)


func gain(k: String, xp: float) -> void:
	var was := skill(k)
	s.skills[k] = float(s.skills.get(k, 0.0)) + xp
	if skill(k) > was:
		notify("%s nivel %d" % [data.skills[k], skill(k)], "Se desbloquean nuevas opciones.", "good")
		deed.emit("skill", {"id": k})
	touch()


func add_rep(v: float) -> void:
	s.rep = clampf(s.rep + v, 0.0, 100.0)


func rep_name() -> String:
	return ["Desconocid@", "Vecin@", "Conocid@", "Popular", "Celebridad", "Leyenda"][clampi(int(s.rep / 18.0), 0, 5)]


func stat(k: String, v := 1.0) -> void:
	s.stats[k] = float(s.stats.get(k, 0.0)) + v


func notify(title: String, text := "", kind := "info") -> void:
	notified.emit(title, text, kind)


func message(from: String, text: String, action := {}) -> void:
	s.msgs.push_front({"from": from, "text": text, "at": s.minutes, "read": false, "action": action})
	if s.msgs.size() > 60:
		s.msgs.resize(60)
	notify(from, text, "msg")


func uid() -> int:
	s.uid = int(s.uid) + 1
	return s.uid


static func money(v: float) -> String:
	return ("-¥" if v < -0.004 else "¥") + num(roundf(absf(v) * YEN))


## Numero con puntos de miles.
static func num(v: float) -> String:
	var t := str(int(roundf(v)))
	var o := ""
	while t.length() > 3:
		o = "." + t.right(3) + o
		t = t.left(t.length() - 3)
	return t + o


## Redondea al yen: no hay monedas mas chicas.
static func whole(v: float) -> float: return roundf(v * YEN) / YEN


## Yenes a la unidad de las cuentas.
static func yen(v: float) -> float: return v / YEN
