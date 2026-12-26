"""Osaka (Dotonbori y Shinsaibashi): calles comerciales vestidas mirando fotos libres a nivel de calle (LEEME.md). Nombres inventados o genericos."""
from replica_tipos import *
from shapely.geometry import LineString

def armar(R):
    Ciudad(R, ['串かつ', '立ち飲み', 'たこ焼き', 'スナック月', 'バー夜空', '焼肉ホルモン', '居酒屋', 'まんが喫茶', '占いの館', 'ダーツバー', 'お好み焼き', '鉄板焼', 'ネイル', '麻雀', '整体'],
        ['串かつ大吉', 'たこ焼き', 'お好み焼き', '金龍麺', 'ふぐ料理', 'かに本家', 'ホルモン', '鉄板焼'],
        ['改元かぜ薬', '賃貸タウン', '玉手箱', '日昇エステ', 'なにわ銀行', '道頓堀劇場', 'どら屋', '笑い劇場'], ['食いだおれ', '串かつ', '大阪名物', 'たこ焼き'],
        [('夏の約束', '七月 公開', '2a6ad0'), ('夜明けの歌', '新曲 配信中', '6a2a9a'), ('満月ビール', '冷えてます', 'e0a010'), ('星の旅人', '毎週土曜 放送', '1a2a5a'), ('花より恋', '大ヒット上映中', 'e85a8a'), ('風の学校', '第七巻 発売', '1a9a7a'), ('赤い糸', '特別編', 'c02030'), ('海まで走れ', '全国公開', '0a7ab0'),  ('みんなに笑顔を', 'なにわの町', '1a5ad0'), ('生ビール', '超ドライ', 'e8b820')],
        sem=5, cuantos=95, lejos=150, ejes=(LineString([(-90, 3), (140, 3)]), LineString([(-90, 42), (130, 42)]), LineString([(-90, 26), (130, 26)]))
        ).vestir()
