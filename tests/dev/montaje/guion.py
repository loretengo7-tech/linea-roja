B=41
CLIPS=[('escalera_abajo',0,58,'negro'),('escalera_muneca',0,54,'funde'),
 ('torii_vuela',0,58,'funde'),('nieve_vuela',0,48,'funde'),('neon_vuela',0,46,'funde'),
 ('muelle_lejos',0,40,'funde'),('muelle_mano',0,60,'funde'),('muelle_luna',0,80,'funde'),
 ('os_moto',2,B,'blanco'),('ka_moto',2,B,''),('ki_ella',2,B,''),('ka_auto',2,B,''),('os_ella',2,B,''),('ar_ella',2,B,''),('ka_dos',0,80,''),
 ('muelle_cara',0,64,'blanco'),('muelle_se_va',0,52,''),('alba_lejos',0,46,'negro'),('alba_muneca',0,50,'funde'),('alba_cara',0,70,'funde'),('titulo',0,104,'negro')]
def _t(d):
    n=0
    for c in CLIPS:
        if c[0]==d: return n/24
        n+=c[2]
VOZ=[('41491b9ed9',1.0,'Había un hilo rojo. Nadie más lo veía.'),('6a2ad5736b',7.0,'Cruzaba las montañas, los pueblos con nieve, las ciudades que nunca duermen…'),
 ('a9b2e20cc9',_t('muelle_mano')-.6,'Y siempre terminaba en la misma mano.'),('153c57dfeb',_t('muelle_luna')-.4,'Hasta que una noche la luna se puso roja.'),
 ('3b1364b09b',_t('muelle_cara')+.3,'A la mañana, nadie se acordaba de mí.'),('13fde9a5e4',_t('alba_muneca')+.2,'Si alguna vez tira dos veces… soy yo.')]
MUS=[('hist_akari.ogg',0,0,_t('os_moto')+.6,.85),('music_race.ogg',0,_t('os_moto'),_t('muelle_cara')+.9,.8),('hist_akari.ogg',28,_t('muelle_cara'),sum(c[2] for c in CLIPS)/24,.9)]
SON=[]
