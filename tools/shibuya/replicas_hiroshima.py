"""Hiroshima (Hondori y Nagarekawa): calles comerciales vestidas mirando fotos libres a nivel de calle (LEEME.md). Nombres inventados o genericos."""
from replica_tipos import *


def armar(R):
    Ciudad(R, ['お好み焼き', '牡蠣小屋', '汁なし担々麺', 'スナック楓', 'バー瀬戸', '居酒屋', '焼肉', 'ダーツバー', 'まんが喫茶', 'ネイル', '麻雀', '整体'],
        ['お好み焼き', '牡蠣', 'あなご飯', '汁なし麺', '尾道ラーメン'],
        ['本通会館', '瀬戸内銀行', '流川ビル', '紙屋町書店', 'もみじ堂', '広島劇場'], ['お好み焼き', '牡蠣', '広島名物', 'もみじ饅頭'],
        [('夏の約束', '七月 公開', '2a6ad0'), ('夜明けの歌', '新曲 配信中', '6a2a9a'), ('満月ビール', '冷えてます', 'e0a010'), ('星の旅人', '毎週土曜 放送', '1a2a5a'), ('花より恋', '大ヒット上映中', 'e85a8a'), ('風の学校', '第七巻 発売', '1a9a7a'), ('赤い糸', '特別編', 'c02030'), ('海まで走れ', '全国公開', '0a7ab0'), ('瀬戸の夕凪', '全国公開', 'f07a14')],
        sem=21, cuantos=75, lejos=165
        ).vestir()
