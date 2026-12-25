"""Ciudades y pueblos de Japon que se arman solos a partir de datos abiertos (trazar.py). Cada uno es un recorte real de 960 x 840 m.
id: nombre, japones, latitud, longitud, clase ('ciudad' o 'pueblo'), estilo de lo edificado y demas gustos del lugar."""
L = {
    'osaka': dict(nombre='Osaka', jp='大阪', lat=34.6687, lon=135.5013, clase='ciudad', casa='moderna', especial='takoyaki', palabra=('Naniwa', '浪花')),
    'kioto': dict(nombre='Kioto', jp='京都', lat=34.9992, lon=135.7780, clase='pueblo', casa='machiya', especial='matcha', palabra=('Gion', '祇園'), torres=2),
    'sapporo': dict(nombre='Sapporo', jp='札幌', lat=43.0565, lon=141.3535, clase='ciudad', casa='moderna', nieve=.85, especial='miso', palabra=('Kita', '北')),
    'yokohama': dict(nombre='Yokohama', jp='横浜', lat=35.4432, lon=139.6465, clase='ciudad', casa='moderna', especial='chuka', palabra=('Minato', '港')),
    'nagoya': dict(nombre='Nagoya', jp='名古屋', lat=35.1705, lon=136.9080, clase='ciudad', casa='moderna', especial='unagi', palabra=('Shachi', '鯱')),
    'fukuoka': dict(nombre='Fukuoka', jp='福岡', lat=33.5915, lon=130.4060, clase='ciudad', casa='moderna', especial='tonkotsu', palabra=('Hakata', '博多'), yatai=16),
    'hiroshima': dict(nombre='Hiroshima', jp='広島', lat=34.3935, lon=132.4560, clase='ciudad', casa='moderna', especial='okonomi', palabra=('Aki', '安芸')),
    'kanazawa': dict(nombre='Kanazawa', jp='金沢', lat=36.5722, lon=136.6660, clase='pueblo', casa='machiya', especial='oro', palabra=('Kaga', '加賀'), torres=2),
    'furukawa': dict(nombre='Hida-Furukawa', jp='飛騨古川', lat=36.2378, lon=137.1860, clase='pueblo', casa='machiya', especial='sake', palabra=('Hida', '飛騨')),
    'shirakawa': dict(nombre='Shirakawa-gō', jp='白川郷', lat=36.2578, lon=136.9065, clase='pueblo', casa='gassho', nieve=.9, especial='soba', palabra=('Ogimachi', '荻町')),
    'fuji': dict(nombre='Fujiyoshida', jp='富士吉田', lat=35.4985, lon=138.8030, clase='pueblo', casa='casa', especial='udon', palabra=('Fuji', '富士')),
    'takayama': dict(nombre='Takayama', jp='高山', lat=36.1415, lon=137.2590, clase='pueblo', casa='machiya', especial='hida', palabra=('Sanmachi', '三町')),
    'ginzan': dict(nombre='Ginzan Onsen', jp='銀山温泉', lat=38.5702, lon=140.5305, clase='pueblo', casa='ryokan', nieve=1.0, rio=8.0, especial='onsen', palabra=('Ginzan', '銀山')),
    'kinosaki': dict(nombre='Kinosaki Onsen', jp='城崎温泉', lat=35.6262, lon=134.8105, clase='pueblo', casa='ryokan', especial='cangrejo', palabra=('Kinosaki', '城崎')),
    'onomichi': dict(nombre='Onomichi', jp='尾道', lat=34.4098, lon=133.1995, clase='pueblo', casa='casa', especial='gatos', palabra=('Onomichi', '尾道')),
    'otaru': dict(nombre='Otaru', jp='小樽', lat=43.1985, lon=141.0015, clase='pueblo', casa='puerto', nieve=.8, especial='sushi', palabra=('Otaru', '小樽'), torres=2),
    'kamakura': dict(nombre='Kamakura', jp='鎌倉', lat=35.3070, lon=139.5015, clase='pueblo', casa='casa', especial='mar', palabra=('Shonan', '湘南')),
    'yotsuya': dict(nombre='Yotsuya', jp='四谷', lat=35.6850, lon=139.7235, clase='ciudad', casa='casa', especial='escalera', palabra=('Suga', '須賀')),
    'suwa': dict(nombre='Suwa', jp='諏訪', lat=36.0480, lon=138.1130, clase='pueblo', casa='casa', especial='lago', palabra=('Suwa', '諏訪'), torres=2),
}
