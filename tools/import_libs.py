"""Modelos gratis de dominio publico (CC0) -> assets/models/furniture_libs.bin, con el mismo formato que los muebles propios.
Poly Haven (fotorrealistas): se unen, se simplifican y sus texturas van a un atlas compartido (rol `photo`, o `photocut` si tienen recorte);
la rugosidad y el metal medios viajan en el color del vertice. Kenney (comida, arcade, tienda): el color de la paleta pasa al vertice.
Uso: python3 -I tools/import_libs.py <carpeta con ph/ y oga/>   (necesita bpy, numpy y Pillow)"""
import glob, json, math, os, subprocess, sys, tempfile
import bpy, numpy as np
from mathutils import Matrix, Vector
from PIL import Image
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); L = os.path.abspath(sys.argv[1])
# id: origen, triangulos, alto o ancho pedido (0 = real), giro, tile, donde ('p' piso, 'm' sobre mesa, 'w<alto>' pared, 'c' techo), categoria, nombre, precio, comodidad
D, LI, CO, BA, ES, IL, DE, OC, EX = 'Dormitorio', 'Living', 'Cocina y comedor', 'Baño', 'Estudio', 'Iluminación', 'Decoración', 'Ocio', 'Exterior'
PH = dict(
 ph_sillon_madera=('ArmChair_01', 1500, 0, 0, 512, 'p', LI, 'Sillón de madera antiguo', 340, 5), ph_barbero=('BarberShopChair_01', 1600, 0, 0, 512, 'p', LI, 'Sillón de barbería', 620, 4), ph_barril=('Barrel_01', 500, 0, 0, 256, 'p', DE, 'Barril metálico', 45, 1), ph_camara=('Camera_01', 1500, 0, 0, 256, 'm', DE, 'Cámara de fotos clásica', 260, 2),
 ph_caja=('CashRegister_01', 1200, .5, 0, 256, 'm', DE, 'Caja registradora antigua', 380, 2), ph_mesita=('ClassicNightstand_01', 700, 0, 0, 256, 'p', D, 'Mesa de luz clásica', 160, 2), ph_carrito_cafe=('CoffeeCart_01', 3800, 0, 0, 512, 'p', CO, 'Carrito de café', 1900, 5), ph_sofa_clasico=('Sofa_01', 1400, 0, 0, 512, 'p', LI, 'Sofá clásico', 780, 7),
 ph_tele_retro=('Television_01', 700, 0, 0, 256, 'm', DE, 'Televisor retro', 190, 2), ph_ukelele=('Ukulele_01', 900, 0, 0, 256, 'p', OC, 'Ukelele', 120, 3), ph_piso_mojado=('WetFloorSign_01', 228, 0, 0, 256, 'p', DE, 'Cartel de piso mojado', 20, 0), ph_despertador=('alarm_clock_01', 600, 0, 0, 256, 'm', D, 'Despertador de campanas', 35, 1),
 ph_limpiador=('all_purpose_cleaner', 400, 0, 0, 256, 'm', BA, 'Limpiador', 8, 0), ph_jarron_antiguo=('antique_ceramic_vase_01', 700, 0, 0, 256, 'm', DE, 'Jarrón antiguo', 240, 3), ph_katana=('antique_katana_01', 900, 0, 0, 512, 'm', DE, 'Katana antigua', 1200, 6), ph_banqueta=('bar_chair_round_01', 900, 0, 0, 256, 'p', CO, 'Banqueta de bar redonda', 95, 2),
 ph_bate=('baseball_bat', 300, 0, 0, 256, 'm', OC, 'Bate de béisbol', 40, 1), ph_pelota=('baseball_01', 300, 0, 0, 256, 'm', OC, 'Pelota de béisbol', 12, 1), ph_carpeta=('binder_notebook', 500, 0, 0, 256, 'm', ES, 'Carpeta', 10, 0), ph_enciclopedia=('book_encyclopedia_set_01', 1500, 0, 0, 256, 'm', ES, 'Enciclopedia', 180, 2),
 ph_boombox=('boombox', 1300, 0, 0, 512, 'm', OC, 'Radiograbador boombox', 210, 4), ph_sarten=('brass_pan_01', 400, 0, 0, 256, 'm', CO, 'Sartén de bronce', 60, 1), ph_olla=('brass_pot_01', 500, 0, 0, 256, 'm', CO, 'Olla de bronce', 80, 1), ph_florero_bronce=('brass_vase_03', 400, 0, 0, 256, 'm', DE, 'Florero de bronce', 90, 2),
 ph_ballena=('bronze_whale_statue', 900, .5, 0, 256, 'm', DE, 'Ballena de bronce', 420, 4), ph_carton=('cardboard_box_01', 300, 0, 0, 256, 'p', DE, 'Caja de cartón', 5, 0), ph_torta_zanahoria=('carrot_cake', 700, 0, 0, 256, 'm', CO, 'Torta de zanahoria', 30, 1), ph_elefante=('carved_wooden_elephant', 600, .16, 0, 256, 'm', DE, 'Elefante tallado', 70, 2),
 ph_casetera=('cassette_player', 700, 0, 0, 256, 'm', OC, 'Casetera', 90, 2), ph_ventilador_techo=('ceiling_fan', 1200, 0, 0, 256, 'c', IL, 'Ventilador de techo clásico', 160, 3), ph_maceta_grande=('ceramic_pot', 500, 0, 0, 256, 'p', DE, 'Tinaja de cerámica', 110, 2), ph_jarron_1=('ceramic_vase_01', 600, 0, 0, 256, 'm', DE, 'Jarrón esmaltado', 85, 2),
 ph_jarron_2=('ceramic_vase_02', 600, 0, 0, 256, 'm', DE, 'Jarrón redondo', 85, 2), ph_jarron_3=('ceramic_vase_03', 600, 0, 0, 256, 'm', DE, 'Botella de cerámica', 75, 2), ph_ajedrez=('chess_set', 4200, 0, 0, 256, 'm', OC, 'Juego de ajedrez', 220, 5), ph_sillon_chino=('chinese_armchair', 1400, 0, 0, 512, 'p', LI, 'Sillón ceremonial oriental', 880, 6),
 ph_mueble_chino=('chinese_cabinet', 3000, 2.35, 0, 512, 'p', DE, 'Gabinete oriental', 1600, 6), ph_arana_china=('chinese_chandelier', 1800, 0, 0, 512, 'c', IL, 'Araña oriental', 760, 6), ph_comoda_china=('chinese_commode', 2200, .92, 0, 512, 'p', DE, 'Cómoda laqueada', 1300, 6), ph_consola_china=('chinese_console_table', 1500, 0, 0, 512, 'p', LI, 'Consola tallada', 540, 4),
 ph_biombo=('chinese_screen_panels', 784, 0, 0, 512, 'p', DE, 'Biombo laqueado', 680, 5), ph_taburete_chino=('chinese_stool', 700, .45, 0, 256, 'p', LI, 'Taburete oriental', 130, 2), ph_mesa_te=('chinese_tea_table', 1000, .38, 0, 512, 'p', LI, 'Mesa de té tallada', 430, 4), ph_pc_vieja=('classic_laptop', 1300, .3, 0, 256, 'm', ES, 'Notebook clásica', 240, 2),
 ph_mesa_redonda=('coffee_table_round_01', 900, 0, 0, 512, 'p', LI, 'Mesa ratona redonda', 260, 3), ph_gato_piedra=('concrete_cat_statue', 800, 0, 0, 256, 'm', DE, 'Gato de piedra', 60, 2), ph_croissant=('croissant', 300, 0, 0, 256, 'm', CO, 'Croissant', 4, 0), ph_dardos=('dartboard', 500, 0, 0, 256, 'w1.72', OC, 'Tablero de dardos profesional', 70, 3),
 ph_lampara_brazo=('desk_lamp_arm_01', 1300, .6, 0, 256, 'm', IL, 'Lámpara de brazo', 95, 2), ph_cajonera=('drawer_cabinet', 2400, 0, 0, 512, 'p', D, 'Cajonera alta', 420, 3), ph_cocina=('electric_stove', 1600, 0, 0, 256, 'p', CO, 'Cocina eléctrica', 640, 3), ph_aire=('exterior_aircon_unit', 1200, .7, 0, 256, 'p', EX, 'Equipo de aire exterior', 320, 1),
 ph_marco=('fancy_picture_frame_01', 500, 0, 0, 256, 'w1.6', DE, 'Marco dorado', 140, 2), ph_proyector=('filmstrip_projector_8mm', 1800, 0, 0, 256, 'm', OC, 'Proyector de cine 8 mm', 380, 4), ph_gorro=('fishermans_hat', 500, 0, 0, 256, 'm', D, 'Sombrero', 25, 1), ph_banquito=('folding_wooden_stool', 700, 0, 0, 256, 'p', LI, 'Banquito plegable', 40, 1),
 ph_futbol=('football', 400, 0, 0, 256, 'm', OC, 'Pelota de fútbol americano', 30, 1), ph_consola=('gaming_console', 1300, 0, 0, 256, 'm', OC, 'Consola de juegos', 450, 6), ph_gnomo=('garden_gnome', 1100, 0, 0, 256, 'p', EX, 'Gnomo de jardín', 45, 2),
 ph_lampara_fabrica=('hanging_industrial_lamp', 900, 0, 0, 256, 'c', IL, 'Lámpara de fábrica', 150, 3), ph_cuadro_1=('hanging_picture_frame_01', 500, 0, 0, 256, 'w1.62', DE, 'Cuadro con paspartú', 110, 3), ph_cuadro_2=('hanging_picture_frame_02', 500, 0, 0, 256, 'w1.62', DE, 'Cuadro apaisado', 120, 3), ph_aplique=('industrial_wall_lamp', 700, 0, 0, 256, 'w1.95', IL, 'Aplique de taller', 90, 2),
 ph_jarra=('jug_01', 500, 0, 0, 256, 'm', CO, 'Jarra', 35, 1), ph_matafuego=('korean_fire_extinguisher_01', 900, .55, 0, 256, 'p', DE, 'Matafuegos', 60, 0), ph_telefono=('korean_public_payphone_01', 2200, .62, 0, 512, 'w1.35', DE, 'Teléfono público', 320, 3), ph_farol_techo=('lantern_chandelier_01', 1500, 0, 0, 256, 'c', IL, 'Araña de faroles', 280, 4),
 ph_reloj_mesa=('mantel_clock_01', 1200, 0, 0, 256, 'm', DE, 'Reloj de repisa', 170, 3), ph_busto=('marble_bust_01', 1300, 0, 0, 256, 'm', DE, 'Busto de mármol', 380, 4), ph_taburete_metal=('metal_stool_01', 700, .72, 0, 256, 'p', CO, 'Taburete de metal', 80, 2), ph_taburete_bajo=('metal_stool_02', 700, 0, 0, 256, 'p', LI, 'Taburete bajo', 55, 1),
 ph_tacho=('metal_trash_can', 1200, .75, 0, 256, 'p', EX, 'Tacho de chapa', 50, 0), ph_sillon_lounge=('mid_century_lounge_chair', 1700, 0, 0, 512, 'p', LI, 'Sillón lounge años 50', 1200, 9), ph_sillon_moderno=('modern_arm_chair_01', 1800, 0, 0, 512, 'p', LI, 'Sillón contemporáneo', 760, 7), ph_colgante=('modern_ceiling_lamp_01', 900, 0, 0, 256, 'c', IL, 'Colgante moderno', 180, 3),
 ph_ratona=('modern_coffee_table_01', 800, 0, 90, 512, 'p', LI, 'Mesa ratona moderna', 310, 3), ph_aparador=('modern_wooden_cabinet', 2200, 0, 0, 512, 'p', LI, 'Aparador de madera', 890, 5), ph_espejo=('ornate_mirror_01', 1100, 0, 0, 256, 'w1.6', DE, 'Espejo ornamentado', 260, 3), ph_juego_patio=('outdoor_table_chair_set_01', 2200, 0, 90, 256, 'p', EX, 'Mesa y sillas de vereda', 330, 4),
 ph_banco=('painted_wooden_bench', 630, 0, 0, 256, 'p', EX, 'Banco pintado', 140, 2), ph_alacena=('painted_wooden_cabinet', 1500, 0, 0, 512, 'p', CO, 'Alacena pintada', 480, 3), ph_cantero_1=('planter_box_01', 700, 0, 0, 256, 'p', EX, 'Macetero largo', 70, 1), ph_cantero_2=('planter_box_03', 900, 0, 0, 256, 'p', EX, 'Macetero alto', 90, 1),
 ph_maceta=('planter_pot_clay', 400, 0, 0, 256, 'm', DE, 'Maceta de barro', 15, 1), ph_cajon=('plastic_crate_01', 900, 0, 0, 256, 'p', DE, 'Cajón plástico', 14, 0), ph_cajon_b=('plastic_crate_02', 800, 0, 0, 256, 'p', DE, 'Cajón de botellas', 14, 0), ph_silla_plastica=('plastic_monobloc_chair_01', 900, 0, 0, 256, 'p', EX, 'Silla plástica', 22, 1),
 ph_walkman=('portable_cassette_player', 800, .13, 0, 256, 'm', OC, 'Walkman', 80, 2), ph_olla_esmaltada=('pot_enamel_01', 600, 0, 0, 256, 'm', CO, 'Olla esmaltada', 45, 1), ph_planta_1=('potted_plant_01', 3400, 0, 0, 512, 'p', DE, 'Planta alta en maceta', 180, 4), ph_planta_2=('potted_plant_02', 3000, 0, 0, 512, 'p', DE, 'Planta frondosa', 120, 3), ph_suculenta=('potted_plant_04', 900, 0, 0, 256, 'm', DE, 'Suculenta', 25, 2),
 ph_tablero=('power_box_01', 700, 0, 0, 256, 'w1.5', EX, 'Tablero eléctrico', 60, 0), ph_pantalla=('projector_screen', 900, 0, 0, 256, 'p', OC, 'Pantalla de proyección', 180, 3), ph_garrafa=('propane_tank', 500, 0, 0, 256, 'p', EX, 'Garrafa', 60, 0), ph_lentes=('round_spectacles', 700, 0, 0, 256, 'm', D, 'Anteojos redondos', 45, 1), ph_mesa_madera=('round_wooden_table_02', 900, 0, 0, 512, 'p', CO, 'Mesa redonda de madera', 280, 3),
 ph_pato=('rubber_duck_toy', 500, .12, 0, 256, 'm', BA, 'Patito de hule', 8, 2), ph_latas=('russian_food_cans_01', 600, 0, 0, 256, 'm', CO, 'Latas de conserva', 12, 0), ph_camara_seg=('security_camera_01', 700, 0, 0, 256, 'w2.3', EX, 'Cámara de seguridad', 110, 1), ph_auxiliar=('side_table_01', 700, 0, 0, 256, 'p', LI, 'Mesa auxiliar', 110, 2), ph_auxiliar_alta=('side_table_tall_01', 800, 0, 0, 256, 'p', LI, 'Mesa alta para plantas', 120, 2),
 ph_sofa_cuero=('sofa_03', 2400, 0, 0, 512, 'p', LI, 'Sofá de cuero gastado', 1650, 9), ph_pizarra=('standing_chalkboard_01', 700, 1.2, 0, 256, 'p', DE, 'Pizarra de pie', 90, 1), ph_portarretrato=('standing_picture_frame_01', 400, 0, 0, 256, 'm', DE, 'Portarretrato', 35, 2), ph_portarretrato_2=('standing_picture_frame_02', 500, 0, 0, 256, 'm', DE, 'Portarretrato tallado', 45, 2), ph_estanteria=('steel_frame_shelves_03', 2200, 2.1, 0, 256, 'p', ES, 'Estantería de acero', 420, 3),
 ph_torta=('strawberry_chocolate_cake', 900, 0, 0, 256, 'm', CO, 'Torta de chocolate y frutillas', 40, 2), ph_te=('tea_set_01', 2400, 0, 0, 512, 'm', CO, 'Juego de té', 140, 3), ph_tele_chica=('television_02', 700, 0, 0, 256, 'm', DE, 'Televisor portátil', 120, 2), ph_almohadones=('throw_pillows_01', 700, 0, 0, 256, 'm', LI, 'Almohadones', 60, 2), ph_bolsa=('trashbag', 500, 0, 0, 256, 'p', EX, 'Bolsa de residuos', 1, 0),
 ph_pava=('vintage_electric_kettle', 900, 0, 0, 256, 'm', CO, 'Pava eléctrica clásica', 55, 1), ph_reloj_pie=('vintage_grandfather_clock_01', 1600, 0, 0, 512, 'p', DE, 'Reloj de pie', 980, 6), ph_microondas=('vintage_microwave', 900, .34, 0, 256, 'm', CO, 'Microondas retro', 130, 2), ph_farol_aceite=('vintage_oil_lamp', 900, .42, 0, 256, 'm', IL, 'Farol de aceite', 70, 2), ph_valija=('vintage_suitcase', 1000, 0, 0, 256, 'p', D, 'Valija antigua', 90, 2),
 ph_telefono_reloj=('vintage_telephone_wall_clock', 1100, 0, 0, 256, 'w1.6', DE, 'Reloj teléfono', 130, 2), ph_reloj_pared=('wall_clock', 600, 0, 0, 256, 'w2.0', DE, 'Reloj de pared', 40, 1), ph_regadera=('watering_can_metal_01', 700, 0, 0, 256, 'm', EX, 'Regadera', 30, 1), ph_canasto=('wicker_basket_02', 900, 0, 0, 256, 'm', DE, 'Canasto de mimbre', 35, 1), ph_barril_vino=('wine_barrel_01', 900, 0, 0, 256, 'p', DE, 'Barril de roble', 160, 2),
 ph_vinos=('wine_bottles_01', 900, 0, 0, 256, 'm', CO, 'Botella de vino', 45, 1), ph_biblioteca=('wooden_bookshelf_worn', 1500, 0, 0, 512, 'p', ES, 'Biblioteca antigua', 380, 4), ph_cuenco=('wooden_bowl_02', 400, 0, 0, 256, 'm', CO, 'Cuenco de madera', 18, 1), ph_balde=('wooden_bucket_01', 600, 0, 0, 256, 'p', BA, 'Balde de madera', 35, 1), ph_cajon_madera=('wooden_crate_02', 600, 0, 90, 256, 'p', DE, 'Cajón de madera', 40, 1), ph_tabla=('wooden_cutting_board', 300, 0, 0, 256, 'm', CO, 'Tabla de cortar', 20, 1),
 ph_exhibidor=('wooden_display_shelves_01', 1000, 0, 90, 256, 'p', DE, 'Exhibidor de madera', 240, 2), ph_farol=('wooden_lantern_01', 1100, 0, 0, 256, 'm', IL, 'Farol de madera', 85, 3), ph_taburete=('wooden_stool_01', 700, 0, 0, 256, 'p', LI, 'Taburete de madera', 60, 1), ph_mesa_rustica=('wooden_table_02', 196, 0, 0, 256, 'p', CO, 'Mesa rústica', 190, 2), ph_rack=('worn_metal_rack', 1100, 0, 0, 256, 'p', ES, 'Rack metálico', 110, 1), ph_faroluz=('street_lamp_02', 1300, 0, 0, 256, 'w2.0', EX, 'Farol de calle antiguo', 230, 3),
)
# Segunda tanda: van a su propio atlas (rol `photo2`). `id#n` toma solo el objeto n de un juego; `id#n@alto` lo planta en una maceta de ese alto
PH2 = dict(
 ph_arana_1=('Chandelier_01', 2600, 0, 0, 512, 'c', IL, 'Araña de bronce', 520, 6), ph_arana_2=('Chandelier_02', 2400, 0, 0, 256, 'c', IL, 'Araña de hierro', 430, 5), ph_arana_3=('Chandelier_03', 2800, 0, 0, 512, 'c', IL, 'Araña de cristal', 780, 7), ph_consola_clasica=('ClassicConsole_01', 1600, 0, 0, 512, 'p', LI, 'Consola clásica', 560, 5),
 ph_ratona_clasica=('CoffeeTable_01', 1700, 0, 0, 512, 'p', LI, 'Mesa ratona clásica', 390, 4), ph_cama_gotica=('GothicBed_01', 3600, 0, 0, 512, 'p', D, 'Cama gótica', 1600, 11), ph_mueble_gotico=('GothicCabinet_01', 2800, 0, 0, 512, 'p', ES, 'Biblioteca gótica', 1500, 7), ph_comoda_gotica=('GothicCommode_01', 1500, 0, 0, 512, 'p', D, 'Cómoda gótica', 860, 5),
 ph_silla_verde=('GreenChair_01', 1400, 0, 0, 512, 'p', CO, 'Silla tapizada verde', 210, 4), ph_otomana=('Ottoman_01', 900, 0, 0, 256, 'p', LI, 'Otomana capitoné', 240, 4), ph_mecedora=('Rockingchair_01', 1900, 0, 0, 512, 'p', LI, 'Mecedora de madera', 420, 7), ph_silla_escolar=('SchoolChair_01', 1200, 0, 0, 256, 'p', ES, 'Silla escolar', 45, 1),
 ph_pupitre=('SchoolDesk_01', 1200, 0, 0, 256, 'p', ES, 'Pupitre', 90, 1), ph_estante_simple=('Shelf_01', 182, 0, 0, 256, 'p', ES, 'Estantería simple', 160, 2), ph_mesa_larga=('WoodenTable_01', 900, .48, 0, 512, 'p', LI, 'Mesa baja de madera', 280, 3), ph_mesita_cubo=('WoodenTable_02', 700, 0, 0, 256, 'p', D, 'Mesita de madera', 85, 2),
 ph_escritorio_madera=('WoodenTable_03', 1300, .76, 0, 512, 'p', ES, 'Escritorio de madera', 420, 5), ph_candelabros=('brass_candleholders#0', 1100, 0, 0, 256, 'm', DE, 'Candelabro de bronce', 120, 3), ph_copas=('brass_goblets', 900, 0, 0, 256, 'm', CO, 'Copas de bronce', 95, 2), ph_jarron_4=('ceramic_vase_04', 600, 0, 0, 256, 'm', DE, 'Florero de cerámica', 80, 2),
 ph_sofa_chino=('chinese_sofa', 704, 0, 0, 512, 'p', LI, 'Sofá oriental tallado', 1300, 8), ph_silla_comedor=('dining_chair_02', 1500, 0, 0, 512, 'p', CO, 'Silla de comedor tapizada', 180, 4), ph_mesa_comedor=('dining_table', 900, .76, 0, 512, 'p', CO, 'Mesa de comedor de roble', 980, 7), ph_marco_2=('fancy_picture_frame_02', 1300, 0, 0, 256, 'w1.65', DE, 'Marco barroco', 190, 3),
 ph_silla_campo=('gallinera_chair', 1300, 0, 0, 256, 'p', EX, 'Silla de campo', 85, 2), ph_mesa_campo=('gallinera_table', 1000, 0, 0, 256, 'p', EX, 'Mesa de campo', 120, 2), ph_ratona_gotica=('gothic_coffee_table', 2000, 0, 0, 512, 'p', LI, 'Mesa ratona gótica', 520, 5), ph_cuadro_3=('hanging_picture_frame_03', 900, 0, 0, 256, 'w1.62', DE, 'Cuadro con marco fino', 110, 3),
 ph_caballo=('horse_statue_01', 1200, .28, 0, 256, 'm', DE, 'Caballo de bronce', 160, 3), ph_busto_caballo=('horse_head', 1100, 0, 0, 256, 'm', DE, 'Cabeza de caballo', 210, 3), ph_lampara_cano=('industrial_pipe_lamp', 1200, 0, 0, 256, 'm', IL, 'Lámpara de caño', 95, 3),
 ph_aplique_2=('industrial_wall_sconce', 1000, 0, 0, 256, 'w1.9', IL, 'Aplique industrial', 85, 2), ph_carro_industrial=('industrial_storage_cart', 2400, 0, 0, 512, 'p', DE, 'Carro industrial', 540, 3), ph_leon=('lion_head', 1700, 0, 0, 256, 'm', DE, 'Cabeza de león', 260, 4), ph_escritorio_metal=('metal_office_desk', 1500, 0, 0, 512, 'p', ES, 'Escritorio metálico', 480, 4),
 ph_banqueta_metal=('metal_stool_03', 1100, 0, 0, 256, 'p', CO, 'Banqueta alta con respaldo', 110, 3), ph_caja_herr=('metal_tool_chest', 1600, 0, 0, 256, 'p', ES, 'Cajonera de herramientas', 260, 2), ph_cama_hierro=('old_bed_frame', 4200, 0, 0, 512, 'p', D, 'Cama de hierro', 520, 8),
 ph_ropero_pintado=('painted_wooden_cabinet_02', 966, 2.15, 0, 512, 'p', D, 'Ropero pintado', 780, 4), ph_silla_pintada=('painted_wooden_chair_01', 724, 0, 0, 256, 'p', CO, 'Silla de madera pintada', 75, 2), ph_sillon_pintado=('painted_wooden_chair_02', 1246, 0, 0, 512, 'p', LI, 'Sillón de madera pintada', 210, 4), ph_mesita_pintada=('painted_wooden_nightstand', 470, 0, 0, 256, 'p', D, 'Mesa de luz pintada', 95, 2),
 ph_estante_pintado=('painted_wooden_shelves', 524, 0, 0, 256, 'p', DE, 'Repisa pintada', 85, 2), ph_sofa_pintado=('painted_wooden_sofa', 1900, 0, 0, 512, 'p', LI, 'Sofá de madera pintada', 690, 7), ph_banquito_pintado=('painted_wooden_stool', 676, 0, 0, 256, 'p', LI, 'Banquito pintado', 40, 1), ph_mesa_pintada=('painted_wooden_table', 600, .77, 0, 512, 'p', CO, 'Mesa grande pintada', 620, 6),
 ph_mesa_redonda_g=('round_wooden_table_01', 1500, .76, 0, 512, 'p', CO, 'Mesa redonda de madera', 540, 5), ph_estufa_ceramica=('scandinavian_masonry_heater', 1900, 0, 0, 512, 'p', LI, 'Estufa de cerámica escandinava', 2200, 10), ph_mesita_baja=('small_wooden_table_01', 900, 0, 0, 256, 'p', LI, 'Mesita baja de madera', 130, 2), ph_sofa_tela=('sofa_02', 1500, 0, 0, 512, 'p', LI, 'Sofá de dos cuerpos', 690, 8),
 ph_estanteria_1=('steel_frame_shelves_01', 1500, 2.14, 0, 512, 'p', ES, 'Estantería de acero y madera', 420, 4), ph_estanteria_2=('steel_frame_shelves_02', 1500, 0, 0, 256, 'p', ES, 'Estantería angosta de acero', 280, 3), ph_fogon=('stone_fire_pit', 1300, 0, 0, 512, 'p', EX, 'Fogón de piedra', 420, 7), ph_cofre=('treasure_chest', 2600, 0, 0, 512, 'p', DE, 'Cofre del tesoro', 380, 4),
 ph_vitrina=('vintage_cabinet_01', 3400, 0, 0, 512, 'p', CO, 'Aparador antiguo con vitrina', 1500, 7), ph_divan=('vintage_day_bed', 1500, 0, 0, 512, 'p', LI, 'Diván antiguo', 740, 8), ph_comoda=('vintage_wooden_drawer_01', 1500, .95, 0, 512, 'p', D, 'Cómoda de madera', 620, 4), ph_canasto_2=('wicker_basket_01', 1300, 0, 0, 256, 'm', DE, 'Canasta de mimbre', 40, 2),
 ph_cuenco_2=('wooden_bowl_01', 700, 0, 0, 256, 'm', CO, 'Bol de madera', 22, 1), ph_candelero=('wooden_candlestick', 600, 0, 0, 256, 'm', DE, 'Candelero de madera', 28, 2), ph_picnic=('wooden_picnic_table', 1500, 0, 90, 512, 'p', EX, 'Mesa de picnic', 380, 6), ph_jarron_bronce=('brass_vase_01', 1300, 0, 0, 256, 'p', DE, 'Jarrón alto de bronce', 180, 3),
 ph_jarron_bronce_2=('brass_vase_02', 1000, 0, 0, 256, 'm', DE, 'Jarrón labrado', 150, 3), ph_plato_tallado=('carved_wooden_plate', 500, 0, 0, 256, 'm', DE, 'Plato tallado', 30, 1), ph_salamandra=('barrel_stove', 1800, 0, 0, 512, 'p', LI, 'Estufa de barril', 190, 4), ph_colgante_rejas=('caged_hanging_light', 2000, 0, 0, 256, 'c', IL, 'Colgante de taller triple', 260, 4), ph_carro_herr=('tool_cart', 2400, 0, 0, 512, 'p', ES, 'Carro de herramientas', 420, 3),
 ph_manzana=('food_apple_01', 500, 0, 0, 128, 'm', CO, 'Manzana', 2, 0), ph_palta=('food_avocado_01', 500, 0, 0, 128, 'm', CO, 'Palta', 3, 0), ph_jengibre=('food_ginger_01', 600, .12, 0, 128, 'm', CO, 'Jengibre', 2, 0), ph_kiwi=('food_kiwi_01', 400, 0, 0, 128, 'm', CO, 'Kiwi', 2, 0), ph_limon=('food_lime_01', 400, 0, 0, 128, 'm', CO, 'Lima', 1, 0),
 ph_lichi=('food_lychee_01', 400, 0, 0, 128, 'm', CO, 'Lichi', 1, 0), ph_peras=('food_pears_asian_01', 700, 0, 0, 128, 'm', CO, 'Peras asiáticas', 4, 0), ph_granada=('food_pomegranate_01', 500, 0, 0, 128, 'm', CO, 'Granada', 4, 0), ph_bananas=('bananas#0', 900, 0, 0, 256, 'm', CO, 'Bananas', 3, 0), ph_batata=('sweet_potato', 400, .07, 0, 128, 'm', CO, 'Batata', 2, 0),
 ph_binoculares=('binoculars', 1300, 0, 0, 256, 'm', OC, 'Binoculares', 160, 2), ph_filmadora=('vintage_video_camera', 1500, 0, 0, 256, 'm', OC, 'Filmadora clásica', 290, 3), ph_brujula=('seadogs_compass', 900, 0, 0, 128, 'm', DE, 'Brújula', 70, 2), ph_reloj_bolsillo=('vintage_pocket_watch', 700, 0, 0, 128, 'm', DE, 'Reloj de bolsillo', 190, 2), ph_lupa=('magnifying_glass_01', 500, 0, 0, 128, 'm', ES, 'Lupa', 18, 0),
 ph_llave=('adjustable_wrench', 500, 0, 0, 128, 'm', ES, 'Llave ajustable', 22, 0), ph_metro=('measuring_tape_01', 500, 0, 0, 128, 'm', ES, 'Cinta métrica', 12, 0), ph_destornillador=('screwdriver', 400, 0, 0, 128, 'm', ES, 'Destornillador', 9, 0), ph_pinza=('pliers', 500, 0, 0, 128, 'm', ES, 'Pinza', 14, 0), ph_martillo=('wooden_hammer_01', 500, 0, 0, 128, 'm', ES, 'Martillo', 18, 0),
 ph_caja_metal=('metal_toolbox', 1500, 0, 0, 256, 'm', ES, 'Caja de herramientas', 65, 1), ph_neumatico=('old_tyre', 900, 0, 0, 256, 'p', ES, 'Neumático', 70, 0), ph_bidon=('metal_jerrycan', 1200, 0, 0, 256, 'p', ES, 'Bidón de combustible', 45, 0), ph_aerosol=('spray_paint_bottles', 700, 0, 0, 128, 'm', ES, 'Aerosoles', 16, 0), ph_lavandina=('bleach_bottle', 500, 0, 0, 128, 'm', BA, 'Lavandina', 5, 0),
 ph_detergente=('multi_cleaner_5_litre', 600, 0, 0, 128, 'm', BA, 'Limpiador de 5 litros', 14, 0), ph_botellon=('plastic_bottle_gallon', 700, 0, 0, 128, 'm', CO, 'Bidón de agua', 4, 0), ph_termo=('plastic_thermos', 600, 0, 0, 128, 'm', CO, 'Termo', 28, 1), ph_botiquin=('medical_box', 700, 0, 0, 256, 'm', BA, 'Botiquín', 40, 1), ph_microscopio=('industrial_microscope', 1300, 0, 0, 256, 'm', ES, 'Microscopio', 420, 3),
 ph_salvavidas=('lifebuoy', 900, 0, 0, 256, 'w1.6', DE, 'Salvavidas', 60, 2), ph_chaleco=('life_jacket', 900, 0, 0, 256, 'w1.5', DE, 'Chaleco salvavidas', 80, 1), ph_hacha=('wooden_axe', 600, 0, 0, 128, 'm', DE, 'Hacha', 45, 1), ph_guantes=('garden_gloves_01', 700, 0, 0, 128, 'm', EX, 'Guantes de jardín', 9, 0),
 ph_calatea=('calathea_orbifolia_01#0@.24', 0, .62, 0, 512, 'p', DE, 'Calatea en maceta', 65, 4), ph_anturio=('anthurium_botany_01#0@.18', 0, .55, 0, 512, 'm', DE, 'Anturio', 45, 3), ph_helecho=('fern_02#0@.26', 0, .7, 0, 512, 'p', DE, 'Helecho', 40, 3),
)
A, S, F = 'kenney_mini-arcade_1', 'kenney_mini-shop_2.1', 'kenney_food-kit'
K = dict(   # id: juego, archivo, alto pedido, giro, categoria, nombre, precio, comodidad
 kn_hockey=(A, 'air-hockey', .82, 0, OC, 'Hockey de aire', 1400, 9), kn_fichin=(A, 'arcade-machine', 1.72, 0, OC, 'Fichín de colores', 900, 8), kn_basquet=(A, 'basketball-game', 2.2, 0, OC, 'Básquet de salón', 1600, 9), kn_garra=(A, 'claw-machine', 1.85, 0, OC, 'Máquina de garra', 1800, 9), kn_baile=(A, 'dance-machine', 2.1, 0, OC, 'Máquina de baile', 2600, 12), kn_tragamonedas=(A, 'gambling-machine', 1.75, 0, OC, 'Tragamonedas de adorno', 800, 5), kn_flipper=(A, 'pinball', 1.8, 0, OC, 'Flipper', 1900, 10),
 kn_ruleta=(A, 'prize-wheel', 1.9, 0, OC, 'Ruleta de premios', 420, 4), kn_premios=(A, 'prizes', 1.7, 0, OC, 'Pared de premios', 300, 3), kn_boletos=(A, 'ticket-machine', 1.5, 0, OC, 'Máquina de boletos', 260, 1), kn_expendedora=(A, 'vending-machine', 1.85, 0, CO, 'Expendedora de bebidas', 1100, 4), kn_caja_arcade=(A, 'cash-register', 1.15, 0, ES, 'Mostrador con caja', 340, 0),
 kn_gacha=(S, 'gacha-machine', 1.25, 0, OC, 'Máquina de cápsulas', 260, 4), kn_heladera=(S, 'freezers-standing', 2.0, 0, CO, 'Heladera exhibidora', 1300, 2), kn_freezer=(S, 'freezer', .85, 0, CO, 'Freezer de helados', 700, 2), kn_ropa=(S, 'clothing-rack', 1.45, 0, D, 'Perchero de tienda', 160, 2), kn_mesa_ropa=(S, 'clothing-table', .85, 0, D, 'Mesa de ropa doblada', 190, 1), kn_maniqui=(S, 'mannequin', 1.72, 0, D, 'Maniquí vestido', 210, 1), kn_carrito=(S, 'shopping-cart', .95, 0, EX, 'Carrito de compras', 70, 0),
 kn_canasto=(S, 'shopping-basket', .28, 0, DE, 'Canasto de compras', 15, 0), kn_pan=(S, 'display-bread', 1.05, 0, CO, 'Exhibidor de pan', 230, 1), kn_latas=(S, 'display-cans', 1.0, 0, CO, 'Pirámide de latas', 90, 1), kn_fruta=(S, 'display-fruit', 1.0, 0, CO, 'Cajones de fruta', 140, 1), kn_flores=(S, 'display-flowers', 1.35, 0, DE, 'Puesto de flores', 260, 5), kn_exhibidor=(S, 'display-small', 1.5, 0, DE, 'Exhibidor chico', 90, 1), kn_gondola=(S, 'shelf-boxes', 1.7, 0, DE, 'Góndola de cajas', 220, 1), kn_gondola_b=(S, 'shelf-bags', 1.7, 0, DE, 'Góndola de snacks', 220, 1), kn_punta=(S, 'shelf-end', 1.8, 0, DE, 'Punta de góndola', 180, 1), kn_autocaja=(S, 'cash-register-self', 1.4, 0, ES, 'Caja automática', 650, 0), kn_mostrador=(S, 'cash-register', 1.15, 0, ES, 'Caja de tienda', 420, 0),
)
# platos armados: [archivo, x, y, z, giro, ancho mayor]
C = dict(
 cm_sushi=('Tabla de sushi', 45, 2, [('cutting-board-japanese', 0, 0, 0, 0, .34), *[(q, -.11 + i * .055, .03, -.035, 90, .062) for i, q in enumerate(('sushi-salmon', 'sushi-egg', 'sushi-salmon', 'sushi-egg', 'sushi-salmon'))], *[(q, -.11 + i * .05, .03, .045, 0, .042) for i, q in enumerate(('maki-salmon', 'maki-roe', 'maki-vegetable', 'maki-salmon', 'maki-roe'))], ('soy', .2, 0, .02, 0, .05)]),
 cm_plato_salmon=('Plato de sushi de salmón', 12, 1, [('plate', 0, 0, 0, 0, .15), ('sushi-salmon', -.025, .014, 0, 90, .07), ('sushi-salmon', .025, .014, 0, 90, .07)]), cm_plato_huevo=('Plato de tamago', 9, 1, [('plate', 0, 0, 0, 0, .15), ('sushi-egg', -.025, .014, 0, 90, .07), ('sushi-egg', .025, .014, 0, 90, .07)]), cm_plato_maki=('Plato de maki', 10, 1, [('plate', 0, 0, 0, 0, .15), *[('maki-' + q, .035 * math.cos(i * 1.57), .014, .035 * math.sin(i * 1.57), 0, .042) for i, q in enumerate(('roe', 'salmon', 'vegetable', 'roe'))]]),
 cm_onigiri=('Onigiris', 9, 1, [('plate-rectangle', 0, 0, 0, 0, .24), *[('rice-ball', -.065 + i * .065, .014, 0, 90, .08) for i in range(3)]]), cm_dimsum=('Vaporera de dim sum', 16, 1, [('steamer', 0, 0, 0, 0, .24)]), cm_gyoza=('Gyozas', 11, 1, [('plate-rectangle', 0, 0, 0, 0, .24), *[('dim-sum', -.075 + i * .038, .012, 0, 0, .045) for i in range(5)], ('soy', .14, 0, .04, 0, .045)]),
 cm_bento=('Bento', 18, 1, [('styrofoam-dinner', 0, 0, 0, 0, .24)]), cm_caja_china=('Caja de fideos', 10, 1, [('chinese', 0, 0, 0, 0, .12)]), cm_hamburguesa=('Combo de hamburguesa', 14, 1, [('plate-rectangle', 0, 0, 0, 0, .32), ('burger-cheese', -.08, .014, 0, 0, .12), ('fries', .05, .014, -.02, 0, .10), ('soda', .13, .014, .03, 0, .09)]), cm_pizza=('Pizza', 20, 1, [('pizza-box', 0, 0, 0, 0, .40)]),
 cm_curry=('Plato de curry', 13, 1, [('bowl-soup', 0, 0, 0, 0, .22)]), cm_brochetas=('Brochetas', 12, 1, [('plate-rectangle', 0, 0, 0, 0, .26), *[('skewer', -.06 + i * .06, .02, 0, 0, .20) for i in range(3)]]), cm_pescado=('Pescado a la plancha', 16, 1, [('plate-rectangle', 0, 0, 0, 0, .30), ('fish', 0, .016, 0, 90, .24), ('lemon-half', .10, .014, .05, 0, .05)]), cm_panqueques=('Panqueques soufflé', 14, 2, [('plate', 0, 0, 0, 0, .22), ('pancakes', 0, .014, 0, 0, .15)]),
 cm_helado=('Copa helada', 9, 1, [('sundae', 0, 0, 0, 0, .10)]), cm_helado_copa=('Helado', 7, 1, [('ice-cream-cup', 0, 0, 0, 0, .10)]), cm_donas=('Bandeja de rosquillas', 15, 2, [('plate-rectangle', 0, 0, 0, 0, .34), *[(q, -.11 + i % 3 * .11, .014, -.05 + i // 3 * .10, 0, .09) for i, q in enumerate(('donut-sprinkles', 'donut-chocolate', 'donut', 'donut-chocolate', 'donut-sprinkles', 'donut-chocolate'))]]), cm_magdalenas=('Magdalenas', 12, 2, [('plate', 0, 0, 0, 0, .24), *[('cupcake', .06 * math.cos(i * 2.1), .014, .06 * math.sin(i * 2.1), 0, .08) for i in range(3)]]),
 cm_torta=('Torta de cumpleaños', 35, 3, [('cake-birthday', 0, 0, 0, 0, .28)]), cm_porcion=('Porción de torta', 7, 1, [('plate', 0, 0, 0, 0, .16), ('cake', 0, .012, 0, 0, .12)]), cm_wafle=('Wafle', 8, 1, [('plate', 0, 0, 0, 0, .18), ('waffle', 0, .012, 0, 0, .13), ('ice-cream-scoop-mint', .02, .03, 0, 0, .05)]), cm_te=('Taza de té', 4, 1, [('cup-tea', 0, 0, 0, 0, .10)]), cm_cafe=('Taza de café', 4, 1, [('cup-coffee', 0, 0, 0, 0, .10)]), cm_frappe=('Frappé', 6, 1, [('frappe', 0, 0, 0, 0, .09)]), cm_gaseosa=('Gaseosa', 4, 1, [('soda-glass', 0, 0, 0, 0, .08)]), cm_trago=('Trago', 9, 1, [('cocktail', 0, 0, 0, 0, .10)]),
 cm_frutas=('Frutera surtida', 26, 3, [('bowl', 0, 0, 0, 0, .28), ('apple', -.05, .06, 0, 0, .08), ('orange', .04, .06, .04, 0, .08), ('banana', 0, .10, -.02, 60, .16), ('pear', .05, .07, -.05, 0, .08), ('grapes', -.02, .08, .06, 0, .10)]), cm_sandia=('Sandía', 8, 1, [('cutting-board-round', 0, 0, 0, 0, .32), ('watermelon', 0, .02, 0, 0, .24)]), cm_cuchillos=('Taco de cuchillos', 60, 1, [('knife-block', 0, 0, 0, 0, .18)]), cm_especias=('Condimentos', 14, 1, [('shaker-salt', -.06, 0, 0, 0, .05), ('shaker-pepper', 0, 0, 0, 0, .05), ('bottle-ketchup', .06, 0, 0, 0, .06), ('bottle-musterd', .12, 0, 0, 0, .06)]), cm_guiso=('Olla de guiso', 22, 1, [('pot-stew', 0, 0, 0, 0, .34)]), cm_pan=('Panera', 12, 1, [('wooden' if 0 else 'cutting-board', 0, 0, 0, 0, .36), ('loaf-baguette', 0, .02, .04, 0, .30), ('loaf-round', -.06, .02, -.05, 0, .14), ('croissant', .09, .02, -.05, 0, .11)]), cm_golosinas=('Golosinas', 9, 1, [('candy-bar', -.07, 0, 0, 30, .10), ('chocolate', .02, 0, .02, 0, .12), ('lollypop', .10, 0, 0, 0, .12), ('candy-bar', .02, 0, -.07, 100, .10)]), cm_taiyaki=('Hot dog y papas', 12, 1, [('plate-rectangle', 0, 0, 0, 0, .28), ('hot-dog', -.05, .014, 0, 90, .16), ('fries', .08, .014, 0, 0, .09)]),
)
bpy.ops.wm.read_factory_settings(use_empty=True)
AT, PAD = 4096, 6
atlas = Image.new('RGB', (AT, AT), (90, 88, 84)); cut = Image.new('RGBA', (2048, 1536), (60, 90, 40, 0)); ROLE = 'photo'; OUT_OBJ = []; INFO = {}
free512 = [(x, y) for y in range(0, AT, 512) for x in range(0, AT, 512)][::-1]; free256 = []; free128 = []; cutfree = [(0, 0), (512, 0), (1024, 0), (1536, 0), (0, 512), (512, 512), (1024, 512), (1536, 512), (0, 1024), (512, 1024), (1024, 1024), (1536, 1024)][::-1]


def slot(n):
    if n == 512: return free512.pop()
    if n == 128:
        if not free128: x, y = slot(256); free128.extend([(x, y), (x + 128, y), (x, y + 128), (x + 128, y + 128)])
        return free128.pop()
    if not free256: x, y = free512.pop(); free256.extend([(x, y), (x + 256, y), (x, y + 256), (x + 256, y + 256)])
    return free256.pop()


def load(path):
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    bpy.ops.import_scene.gltf(filepath=path); bpy.context.view_layer.update()
    return [o for o in bpy.data.objects if o.type == 'MESH']


def tris(o, target=None):
    """Triangulos de un objeto en coordenadas de mundo: posiciones, normales, uv por esquina e indice de material."""
    me = o.data; me.calc_loop_triangles()
    if target and len(me.loop_triangles) > target:
        import bmesh      # sin soldar los vertices, la simplificacion abre la malla
        b = bmesh.new(); b.from_mesh(me); bmesh.ops.remove_doubles(b, verts=b.verts, dist=2e-5 * max(o.dimensions) / max(max(o.scale), 1e-9)); b.to_mesh(me); b.free(); me.update()
        md = o.modifiers.new('d', 'DECIMATE'); md.ratio = target / len(me.loop_triangles); dg = bpy.context.evaluated_depsgraph_get(); me = o.evaluated_get(dg).to_mesh(); me.calc_loop_triangles()
    n = len(me.loop_triangles); li = np.empty(n * 3, 'i4'); me.loop_triangles.foreach_get('loops', li); vi = np.empty(n * 3, 'i4'); me.loop_triangles.foreach_get('vertices', vi); mi = np.empty(n, 'i4'); me.loop_triangles.foreach_get('material_index', mi)
    co = np.empty(len(me.vertices) * 3, 'f4'); me.vertices.foreach_get('co', co); nr = np.empty(len(me.loops) * 3, 'f4'); me.corner_normals.foreach_get('vector', nr); uv = np.zeros(len(me.loops) * 2, 'f4')
    if me.uv_layers: me.uv_layers[0].data.foreach_get('uv', uv)
    M = np.array(o.matrix_world); P = co.reshape(-1, 3)[vi] @ M[:3, :3].T + M[:3, 3]; N = nr.reshape(-1, 3)[li] @ np.linalg.inv(M[:3, :3]); N /= np.maximum(np.linalg.norm(N, axis=1), 1e-6)[:, None]
    if np.linalg.det(M[:3, :3]) < 0: k = np.arange(n * 3).reshape(-1, 3)[:, ::-1].ravel(); P, N, uv2 = P[k], N[k], uv.reshape(-1, 2)[li][k]
    else: uv2 = uv.reshape(-1, 2)[li]
    return P, N, uv2, mi, [m for m in o.data.materials]


def emit(name, parts):
    """parts: [(rol, P, N, uv, color)] en ejes de Blender -> objeto con vertices soldados."""
    P = np.vstack([p[1] for p in parts]); N = np.vstack([p[2] for p in parts]); U = np.vstack([p[3] for p in parts]); Cc = np.vstack([p[4] for p in parts]); ro = [p[0] for p in parts]; mi = np.concatenate([np.full(len(p[1]) // 3, ro.index(p[0]) if 0 else i) for i, p in enumerate(parts)])
    roles = sorted(set(ro)); mi = np.array([roles.index(ro[i]) for i in mi]); q = np.round(P * 4096).astype('i8'); _, a, inv = np.unique(q, axis=0, return_index=True, return_inverse=True); F_ = inv.reshape(-1, 3); ok = (F_[:, 0] != F_[:, 1]) & (F_[:, 1] != F_[:, 2]) & (F_[:, 0] != F_[:, 2]); u1 = np.zeros(len(F_), bool); u1[np.unique(np.sort(F_, 1), axis=0, return_index=True)[1]] = True; ok &= u1; k = np.repeat(ok, 3); F_ = F_[ok]
    me = bpy.data.meshes.new(name); me.from_pydata(P[a].tolist(), [], F_.tolist())
    for r in roles: me.materials.append(bpy.data.materials.get('W_' + r) or bpy.data.materials.new('W_' + r))
    me.polygons.foreach_set('material_index', mi[ok].astype('i4')); me.polygons.foreach_set('use_smooth', np.ones(len(F_), bool)); ul = me.uv_layers.new(name='UV'); ul.data.foreach_set('uv', U[k].astype('f4').ravel()); c = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER'); c.data.foreach_set('color', np.column_stack((Cc[k], np.ones(k.sum()))).astype('f4').ravel()); me.color_attributes.active_color = c
    me.update(); me.normals_split_custom_set(N[k].tolist()); OUT_OBJ.append(me)


tex = {}
def image_of(mat, which, cache={}):
    """Ruta de la textura de color o ARM que usa el material."""
    for n in mat.node_tree.nodes if mat and mat.use_nodes else []:
        if n.type == 'TEX_IMAGE' and n.image and which in n.image.filepath: return bpy.path.abspath(n.image.filepath)
    return None


def place(P, N, yaw, size, where, axis=2):
    """Gira, escala y apoya: frente +Z del juego = -Y de Blender, base en z = 0."""
    a = math.radians(yaw); Rz = np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]]); P, N = P @ Rz.T, N @ Rz.T; lo, hi = P.min(0), P.max(0); k = 1.0
    if size: k = size / (hi[2] - lo[2]) if axis == 2 else size / max(hi[0] - lo[0], hi[1] - lo[1])
    P = P * k; lo, hi = P.min(0), P.max(0); c = (lo + hi) / 2; o = np.array([c[0], c[1], lo[2]])
    if where[0] == 'w': o = np.array([c[0], hi[1], c[2] - float(where[1:])])
    elif where == 'c': o = np.array([c[0], c[1], hi[2]])
    return P - o, N


first = None
for name, (src, target, size, yaw, px, where, cat, nm, pr, com) in {**PH, **PH2}.items():
    if name in PH2 and first is None:      # empieza el segundo atlas
        first, atlas, ROLE = atlas, Image.new('RGB', (AT, AT), (90, 88, 84)), 'photo2'; free512[:] = [(x, y) for y in range(0, AT, 512) for x in range(0, AT, 512)][::-1]; free256.clear(); free128.clear()
    src, _, pot = src.partition('@'); src, _, pick = src.partition('#'); p = f"{L}/{'ph2' if name in PH2 else 'ph'}/{src}/{src}.gltf"; obs = load(p); obs = [sorted(obs, key=lambda o: o.name)[int(pick)]] if pick else obs; target = target or 10 ** 6
    potted = float(pot or 0); tot = sum(len(o.data.polygons) for o in obs); parts = []; mats = {}
    for o in obs:
        n = len(o.data.polygons); T = tris(o, max(24, int(target * n / tot))); P, N, uv, mi, ms = T
        for m in np.unique(mi):
            k = np.repeat(mi == m, 3); mats.setdefault(ms[m].name if len(ms) else '', [ms[m] if len(ms) else None, []])[1].append((P[k], N[k], uv[k]))
    allP = np.vstack([q[0] for m in mats.values() for q in m[1]]); w = [sum(len(q[0]) for q in m[1]) for m in mats.values()]; big = int(np.argmax(w)); body = []
    for i, (mn, (m, L_)) in enumerate(mats.items()):
        P, N, uv = [np.vstack([q[j] for q in L_]) for j in range(3)]; diff = image_of(m, '_diff') or image_of(m, 'diff'); arm = image_of(m, '_arm') or image_of(m, 'arm')
        glass = 'glass' in mn.lower() or 'lens' in mn.lower() and 'shutter' not in mn.lower()
        if diff is None or glass: body.append(('glass' if glass else 'gloss', P, N, uv, np.ones((len(P), 3)) * .5)); continue
        im = Image.open(diff).convert('RGB'); am = glob.glob(diff.replace('_diff_1k.jpg', '_alpha_1k.*')); leaf = bool(am)
        if leaf: im.putalpha(Image.open(am[0]).convert('L').resize(im.size))
        s = px if i == big else 128; rough, metal = .7, 0.
        rgb = im.convert('RGB').resize((s - 2 * PAD, s - 2 * PAD), Image.LANCZOS)
        if arm:
            a = np.asarray(Image.open(arm).convert('RGB').resize((s - 2 * PAD, s - 2 * PAD), Image.LANCZOS)).astype(float) / 255; rough, metal = float(a[..., 1].mean()), float(a[..., 2].mean()); rgb = Image.fromarray((np.asarray(rgb) * (.45 + .55 * a[..., :1])).astype('u1'))
        lo, hi = uv.min(0), uv.max(0); uv = uv - np.floor(uv.reshape(-1, 3, 2).min(1) + 1e-4).repeat(3, 0) if (hi - lo).max() > 1.02 or lo.min() < -.01 or hi.max() > 1.01 else uv; uv = np.clip(uv, 0, 1)
        if leaf:
            x, y = cutfree.pop(); s2 = 512 - 2 * PAD; big_ = im.convert('RGBA').resize((s2, s2), Image.LANCZOS); base = Image.new('RGBA', (512, 512), tuple(int(v) for v in np.asarray(im.convert('RGB').resize((1, 1)))[0, 0]) + (0,)); base.paste(big_, (PAD, PAD)); cut.paste(base, (x, y)); U = np.column_stack(((x + PAD + uv[:, 0] * s2) / 2048, 1 - (y + PAD + (1 - uv[:, 1]) * s2) / 1536)); role = 'photocut'
        else:
            x, y = slot(s); q = Image.new('RGB', (s, s)); q.paste(rgb.resize((s, s)), (0, 0)); q.paste(rgb, (PAD, PAD)); atlas.paste(q, (x, y)); s2 = s - 2 * PAD; U = np.column_stack(((x + PAD + uv[:, 0] * s2) / AT, 1 - (y + PAD + (1 - uv[:, 1]) * s2) / AT)); role = ROLE
        body.append((role, P, N, U, np.tile([rough, metal, 1.], (len(P), 1))))
    if potted:      # planta suelta: se le modela la maceta con tierra
        A0 = np.vstack([b[1] for b in body]); lo, hi = A0.min(0), A0.max(0); k = (size - potted * .8) / (hi[2] - lo[2]); q = []; m = 20; c0 = np.array([(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, lo[2]]); body = [(b[0], (b[1] - c0) * k + [0, 0, potted * .8], *b[2:]) for b in body]
        prof = [(.0, .0), (.36, .0), (.40, .02), (.52, .92), (.55, .92), (.55, 1.), (.48, 1.), (.46, .86)]; an = np.linspace(0, 2 * np.pi, m + 1)
        for (r0, z0), (r1, z1) in zip(prof, prof[1:]):
            for a, b in zip(an, an[1:]): v = [(r0, a, z0), (r0, b, z0), (r1, b, z1), (r1, a, z1)]; v = [np.array([r_ * math.cos(t), r_ * math.sin(t), z_]) * potted for r_, t, z_ in v]; q += [v[0], v[1], v[2], v[0], v[2], v[3]]
        q = np.array(q); nn = np.repeat(np.cross(q[1::3] - q[::3], q[2::3] - q[::3]), 3, 0); nn /= np.maximum(np.linalg.norm(nn, axis=1), 1e-9)[:, None]; tone = {'ph_calatea': (.62, .60, .56), 'ph_anturio': (.16, .20, .22), 'ph_helecho': (.42, .19, .11)}[name]; body.append(('gloss', q, nn, np.zeros((len(q), 2)), np.tile(tone, (len(q), 1))))
        q = np.array([[0, 0, .87 * potted] if j == 0 else [.47 * potted * math.cos(an[i + j - 1]), .47 * potted * math.sin(an[i + j - 1]), .87 * potted] for i in range(m) for j in range(3)]); body.append(('matte', q, np.tile([0, 0, 1.], (len(q), 1)), np.zeros((len(q), 2)), np.tile((.035, .024, .016), (len(q), 1)))); size = 0
    P, N = place(np.vstack([b[1] for b in body]), np.vstack([b[2] for b in body]), yaw, size, where); at = 0; parts = []
    for b in body: n = len(b[1]); parts.append((b[0], P[at:at + n], N[at:at + n], b[3], b[4])); at += n
    emit(name, parts); INFO[name] = [cat, nm, pr, com]
print('poly haven', len(PH), '+', len(PH2), 'quedan', len(free512), 'casillas')
pal = {}
def kenney(kit, f):
    p = glob.glob(f'{L}/oga/{kit}/**/{f}.glb', recursive=True)[0]; obs = load(p); t = glob.glob(os.path.dirname(p) + '/Textures/colormap.png')[0]
    if t not in pal: pal[t] = (np.asarray(Image.open(t).convert('RGB')).astype(float) / 255)
    im = pal[t]; h, w = im.shape[:2]; o = [tris(o) for o in obs if o.data.polygons]; P = np.vstack([q[0] for q in o]); N = np.vstack([q[1] for q in o]); uv = np.vstack([q[2] for q in o]); c = uv.reshape(-1, 3, 2).mean(1).repeat(3, 0) * .4 + uv * .6
    s = im[np.clip(((1 - c[:, 1] % 1) * h).astype(int), 0, h - 1), np.clip((c[:, 0] % 1 * w).astype(int), 0, w - 1)]; return P, N, np.where(s <= .04045, s / 12.92, ((s + .055) / 1.055) ** 2.4)
for name, (kit, f, size, yaw, cat, nm, pr, com) in K.items():
    P, N, c = kenney(kit, f); P, N = place(P, N, yaw, size, 'p'); emit(name, [('gloss', P, N, np.zeros((len(P), 2)), c * .82)]); INFO[name] = [cat, nm, pr, com]
for name, (nm, pr, com, items) in C.items():
    A_ = []
    for f, x, y, z, yaw, size in items: P, N, c = kenney(F, f); P, N = place(P, N, yaw, size, 'm', 0); A_.append((P + np.array([x, -z, y]), N, c * .88))
    P, N, c = [np.vstack([a[j] for a in A_]) for j in range(3)]; emit(name, [('gloss', P, N, np.zeros((len(P), 2)), c)]); INFO[name] = [CO, nm, pr, com]
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
for me in OUT_OBJ: bpy.context.scene.collection.objects.link(bpy.data.objects.new(me.name, me))
for o in bpy.data.objects: o.name = o.data.name
g = os.path.join(tempfile.mkdtemp(), 'libs.glb'); bpy.ops.export_scene.gltf(filepath=g, export_format='GLB', export_animations=False, export_yup=True, export_vertex_color='ACTIVE', export_tangents=False, export_materials='EXPORT')
subprocess.run([sys.executable, '-I', R + '/tools/bake_furniture.py', g, R + '/assets/models/furniture_libs.bin'], check=True)
first.save(R + '/assets/textures/photo.webp', quality=92, method=6); atlas.save(R + '/assets/textures/photo2.webp', quality=92, method=6); cut.save(R + '/assets/textures/photocut.png', optimize=True)
P = R + '/data/life/furniture.json'; cat = {k: v for k, v in json.load(open(P)).items() if k[:3] not in ('ph_', 'kn_', 'cm_')}
for k, (c, n, p, q) in INFO.items(): cat[k] = {'price': p, 'cat': c, 'name': n, 'comfort': q}
open(P, 'w').write('{\n' + ',\n'.join('  %s: %s' % (json.dumps(k), json.dumps(v, ensure_ascii=False)) for k, v in cat.items()) + '\n}\n')
print('catalogo', len(cat), 'texturas KB', os.path.getsize(R + '/assets/textures/photo.webp') // 1024, os.path.getsize(R + '/assets/textures/photocut.png') // 1024)
