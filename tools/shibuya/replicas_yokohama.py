"""Yokohama (barrio chino): calles comerciales vestidas mirando fotos libres a nivel de calle (LEEME.md). Nombres inventados o genericos."""
from replica_tipos import *


def armar(R):
    Ciudad(R, ['点心', '肉まん', '飲茶', '占いの館', '中国茶', '北京ダック', '麻辣', '小籠包', '雑貨', '足つぼ', 'タピオカ', '台湾料理'],
        ['小籠包', '肉まん', '北京ダック', '麻婆豆腐', '担々麺', '胡麻団子'],
        ['萬福楼', '龍門酒家', '金花飯店', '天津閣', '四川大飯店', '玉泉楼', '紅龍記', '海員閣楼'], ['中華料理', '食べ放題', '龍門酒家', '小籠包'],
        [('夏の約束', '七月 公開', '2a6ad0'), ('夜明けの歌', '新曲 配信中', '6a2a9a'), ('満月ビール', '冷えてます', 'e0a010'), ('星の旅人', '毎週土曜 放送', '1a2a5a'), ('花より恋', '大ヒット上映中', 'e85a8a'), ('風の学校', '第七巻 発売', '1a9a7a'), ('赤い糸', '特別編', 'c02030'), ('海まで走れ', '全国公開', '0a7ab0'), ('港の灯り', '特別上映', '0a5a9a')],
        sem=25, cuantos=95, lejos=175, chino=True
        ).vestir()
