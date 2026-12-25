"""Cadenas que se reconocen por el cartel: cada local real de OpenStreetMap que coincide lleva, en su edificio y su piso, un cartel con los colores y la forma
de la cadena y un NOMBRE INVENTADO (no se usan marcas ni logos). Linea: patron | texto apaisado | texto vertical | fondo | letra | fuente | estilo
estilo: r:c1,c2,c3 = franjas arriba y abajo; m:c = marco; b:c:t = recuadro con una letra a la izquierda; o:c:t = lo mismo en circulo; s:texto = bajada."""
import re
T = """
family ?mart|ファミリーマート|ファミリア２４|ファミリア|ffffff|1a9a4a|negra|r:1a9a4a,1a6ac8
7-eleven|セブン-?イレブン|セブンスター|セブン星|ffffff|0a7a4a|negra|r:f08a1c,e0202c,0a7a4a
natural lawson|ナチュラルローソン|ナチュラ・ローサン|ナチュラ|7a1a3a|ffffff|sans|
lawson|ローソン|ローサン|ローサン|1a6ac8|ffffff|negra|r:e8508a,ffffff
newdays|NewDaze|NewDaze|e8f4e0|2a8a3a|negra|r:7ac83a,f0a01c
ministop|ミニスポット|ミニスポ|1a3a9a|ffd83a|negra|r:ffd83a,ffffff
daily ?yamazaki|デイリー山先|デイリー|f0a01c|ffffff|negra|r:e0202c,ffffff
starbucks|スターバックス|STARLUX COFFEE|星光珈琲|0f6a45|ffffff|negra|o:ffffff:星
ドトール|doutor|ドトーレ珈琲|ドトーレ|231f1c|ffd02a|negra|m:ffd02a
tully|タリーズ|TALLIN'S COFFEE|タリン珈琲|b01c2c|ffffff|serif|o:ffffff:茶
ベローチェ|CAFFÈ VELOCITA|ベロチータ|1c4a2c|f2e6c0|serif|
エクセルシオール|EXCELLENTE CAFFÈ|エクセレ|14366a|ffffff|serif|
pronto|プロント|PRONTISSIMO|プロンティ|c81e28|ffffff|righteous|
ルノアール|喫茶室ルナール|ルナール|5a1a1c|f4e2b0|serif|m:c8a050
上島珈琲|下島珈琲店|下島珈琲|2a2320|e8d8b8|serif|
星乃珈琲|月乃珈琲店|月乃珈琲|3a2418|f2dca8|serif|
コメダ|コメット珈琲店|コメット|6a2a18|fff0d0|serif|m:fff0d0
珈琲館|珈琲城|珈琲城|7a1420|ffffff|serif|
サンマルク|サンマルコカフェ|サンマルコ|2a2a34|ffffff|serif|s:チョコクロ
クリエ|CAFÉ de CRÊME|クレーム|3a6a3a|ffffff|serif|
マクドナルド|mcdonald|ワクドナル|ワクドナル|c8101c|ffc81c|negra|o:ffc81c:W
モスバーガー|モズバーガー|モズ|1a6a3a|ffffff|negra|o:ffffff:M
ケンタッキー|KFC|ケンタロフライ|ケンタロ|c81e28|ffffff|negra|r:ffffff,c81e28
バーガーキング|burger king|バーガー大王|バーガー大王|d8281c|fff0d0|negra|o:f0a01c:王
ロッテリア|ロッタリア|ロッタリア|e0202c|ffffff|negra|
フレッシュネス|フレッチャーバーガー|フレッチャー|1a5a34|ffffff|anton|
サブウェイ|subway|サブロード|サブロード|0a7a3a|ffd83a|negra|
ミスタードーナツ|ミセスドーナツ|ミセス|d8281c|ffd83a|maru|o:ffd83a:輪
バスキン|サーティワン|フォーティワン|アイス４１|f07ab0|ffffff|maru|o:2a5ab8:41
松屋|松乃家|松屋フーズ|松之屋|松之屋|f0c01c|1c3a9a|negra|o:d8281c:松
吉野家|桜野家|桜野家|e8681c|ffffff|negra|m:1a1a1e
すき家|だい好き屋|好き屋|c81e28|ffffff|negra|o:ffd83a:丼
なか卯|なか夕|なか夕|1a5a34|ffffff|mincho|
かつや|てんや|とんかつ勝矢|勝矢|1c1a18|ffd02a|yuji|m:c81e28
富士そば|富嶽そば|富嶽そば|c81e28|ffffff|yuji|s:名代
ゆで太郎|ゆで次郎|ゆで次郎|2a6ac8|ffffff|yuji|
小諸そば|小室そば|小室そば|3a2a20|f0e2c0|yuji|
丸亀製麺|丸鶴製麺|丸鶴製麺|1c1a18|ffffff|yuji|o:c81e28:う
はなまるうどん|はなみるうどん|はなみる|f0882a|ffffff|maru|o:ffffff:花
牛角|牛丸|焼肉牛丸|1c1412|e8482a|yuji|s:炭火焼肉
焼肉ライク|焼肉ライト|焼肉ライト|f0c01c|1c1412|negra|
大戸屋|大門屋ごはん処|大門屋|2a2a6a|ffffff|mincho|
天狗|テング|旨い！酒場 天宮|天宮|c81e28|ffffff|yuji|
鳥貴族|鳥男爵|鳥男爵|f0c01c|d8281c|yuji|s:全品３９０円均一
金の蔵|金の倉|金の倉|2a1a10|f0c84a|yuji|m:c89a3a
土間土間|居間居間|居間居間|3a2418|f0dcb0|yuji|
白木屋|黒木屋|黒木屋|c81e28|ffffff|yuji|m:ffffff
魚民|魚村|魚村|1a4a9a|ffffff|yuji|
笑笑|笑々亭|笑々亭|f0a01c|c81e28|yuji|
和民|輪民|輪民|8a1a20|ffffff|yuji|
甘太郎|酒太郎|酒太郎|e8681c|ffffff|yuji|
磯丸|磯辺水産|磯辺水産|0a5a9a|ffffff|yuji|s:浜焼き ２４時間
塚田農場|宮田農場|宮田農場|c89a3a|2a1a10|yuji|
山家|山谷家|山谷家|c81e28|fff0c0|yuji|
世界の山ちゃん|世界の川ちゃん|川ちゃん|ffd02a|1c1412|yuji|
肉屋横丁|肉屋通り|肉屋通り|c81e28|ffffff|yuji|
しゃぶしゃぶ温野菜|しゃぶしゃぶ蔵|しゃぶ蔵|2a5a2a|ffffff|yuji|
銀だこ|金だこ|金だこ|c81e28|ffffff|yuji|s:たこ焼き
餃子の王将|餃子の大将|餃子大将|d8281c|ffffff|yuji|m:ffd02a
日高屋|熱烈中華 月高屋|月高屋|c81e28|ffd02a|yuji|
幸楽苑|幸福苑|幸福苑|d8281c|ffffff|yuji|
天下一品|天上一品|天上一品|c81e28|ffffff|yuji|
一蘭|とんこつ 一凛|一凛|1a5a2a|d8281c|yuji|m:d8281c
陳麻|陳家私菜|陳麻屋|陳麻屋|7a1014|ffd02a|yuji|
壱角家|一角家|横浜家系 三角家|三角家|1c1412|ffffff|yuji|
博多|風龍|とんこつ博多 風虎|博多風虎|c81e28|ffffff|yuji|
スシロー|すしタロー|すしタロー|d8281c|ffffff|negra|
すしざんまい|すしばんざい|すしばんざい|1a3a9a|ffffff|yuji|m:ffd02a
はま寿司|くら寿司|うみ寿司|うみ寿司|1a4a9a|ffffff|yuji|
寿司|鮨|すし処 夜桜|夜桜寿司|f6f2e6|1c1a18|yuji|m:1c1a18
coco壱|ココイチ|CoCo参番屋|ココ参|6a3a14|ffd83a|negra|
ゴーゴーカレー|ワンツーカレー|ワンツーカレー|f0c01c|c81e28|negra|o:c81e28:55
サイゼリヤ|サイゼリーナ|サイゼリーナ|0a7a3a|ffffff|serif|r:c81e28,ffffff
ガスト|ゲスト|ゲスト|d8281c|ffffff|negra|s:Café レストラン
ジョナサン|ジョナタン|ジョナタン|1a6a3a|ffd83a|negra|
デニーズ|ダニーズ|ダニーズ|ffd02a|d8281c|negra|
ロイヤルホスト|ロイヤルゴースト|ロイヤルG|d86a1c|ffffff|serif|
バーミヤン|バーミラン|バーミラン|e85a3a|ffffff|negra|
やよい軒|さつき軒|さつき軒|3a3a3a|ffffff|mincho|
pepper lunch|ペッパーランチ|ペッパーブランチ|ペッパー|1c1412|ffd02a|anton|r:d8281c,ffd02a
五右衛門|パンチョ|スパゲッティーのポンチョ|ポンチョ|c81e28|ffffff|negra|
カラオケ館|カラオケ城|カラオケ城|d0101c|ffffff|negra|m:ffd02a
ビッグエコー|big echo|ビッグエゴー|ビッグエゴー|e0202c|ffffff|negra|o:ffffff:B
歌広場|歌広っぱ|カラオケ歌広っぱ|1a1a6a|ffd83a|maru|
カラオケの鉄人|カラオケの達人|カラオケ達人|1c1a18|ff6a1c|negra|
まねきねこ|まねきたぬき|まねきたぬき|f0a01c|7a1a10|maru|
ジャンカラ|カラオケ|歌うんだ村|カラオケ|e02a8a|ffffff|maru|
ソフマップ|sofmap|ソフマッピ|ソフマッピ|1a5ac8|ffffff|negra|r:ffffff,1a5ac8
ビックカメラ|bic ?camera|ビッククカメラ|ビックク|e0202c|ffffff|negra|m:ffffff
ヨドバシ|ヨドヤバシカメラ|ヨドヤバシ|1c1a18|e8303a|negra|
ヤマダ|labi|ヤマタデンキ|ヤマタ|e0202c|ffffff|negra|
ラジオ会館|ラヂオ会舘|ラヂオ会舘|f0c01c|d8281c|negra|
ラジオセンター|ラヂオセンター|ラヂオセンター|f0c01c|1c1a18|negra|
オノデン|オノデーン|オノデーン|d8281c|ffffff|negra|s:でんきのことなら
石丸|岩丸電気|岩丸電気|1a4a9a|ffffff|negra|
ツクモ|tsukumo|ツクモン|ツクモン|f08a1c|ffffff|negra|m:1a4a9a
ドスパラ|ドスピラ|ドスピラ|1c1a18|e8302a|negra|
パソコン工房|パソコン工場|PC工場|e8681c|ffffff|negra|
じゃんぱら|じゃんぴら|じゃんぴら|2a9a4a|ffffff|maru|s:中古スマホ・PC
イオシス|iosys|イオシズ|イオシズ|d8281c|ffd83a|negra|s:激安中古
あきばお|あきばを〜|あきばを|ffd02a|d8281c|maru|
コンフル|PCコンフリ|コンフリ|1a3a8a|ffffff|negra|
ハードオフ|HARD.?OFF|ハードオン|ハードオン|1a3a9a|ffffff|negra|
book.?off|ブックオフ|ブックオン|本・CD・DVD|ffd02a|1a3a9a|negra|r:e0202c,1a3a9a
アニメイト|animate|アニメイク|アニメイク|1a5ac8|ffffff|negra|s:アニメ・コミック・ゲーム
まんだらけ|まんぐらけ|まんぐらけ|1c1a18|e8302a|yuji|
とらのあな|くまのあな|くまのあな|f08a1c|1c1a18|negra|o:1c1a18:熊
メロンブックス|スイカブックス|スイカ本|3aa84a|ffffff|maru|o:e8303a:瓜
らしんばん|あしんばん|あしんばん|1a6ac8|ffffff|maru|
駿河屋|相模屋|相模屋|1a4a9a|ffffff|yuji|s:ゲーム・ホビー買取
リバティー|リバディ|リバディ|e0202c|ffd83a|negra|s:フィギュア
ホビーステーション|カードラボ|カードラッシュ|トレカラボ|トレカラボ|3a1a7a|ffd83a|negra|
晴れる屋|晴々屋|晴々屋|1a3a6a|ffffff|yuji|
トレカ|アメニティードリーム|竜星|籤龍|トレカ龍王|トレカ龍王|1c1a48|ffd83a|negra|
ボークス|volks|ボックス館|ボックス|1a1a1e|ffffff|serif|
コトブキヤ|コトブキ堂|コトブキ堂|1a3a8a|ffffff|negra|
レトロげーむキャンプ|スーパーポテト|レトロげーむ村|レトロ村|3a9a3a|ffffff|maru|
タイトー|taito|TAITAN STATION|タイタン|d0101c|ffffff|negra|o:ffffff:♠
gigo|セガ|sega|GAGO|ゲーム GAGO|e0142c|ffffff|negra|
アドアーズ|namco|ナムコ|GAME PARK|ゲームパーク|f0881c|ffffff|negra|
パチンコ|エスパス|マルハン|アイランド|パチンコ ギンガ|ギンガ|1a1a6a|ffd83a|dela|r:ff3a8a,ffd83a
めいどりーみん|maidreamin|メイドリーム|めいどりーむ|f0508a|ffffff|maru|m:ffffff
ほぉ～むカフェ|home cafe|＠おうちカフェ|おうちカフェ|e83a80|ffffff|maru|
ユニクロ|uniqlo|ユニクル|ユニクル|e0101c|ffffff|negra|
^gu$|ジーユー|GV|GV|1a3a9a|ffffff|negra|
無印良品|muji|無字良品|無字良品|7a1420|ffffff|sans|
abc.?マート|abc.?mart|ABD-MART|ABDマート|d8281c|ffffff|negra|
^zara|ZORA|ゾーラ|f6f6f4|1c1a18|serif|
h&m|H&N|H&N|c82a48|ffffff|lobster|
adidas|nike|skechers|puma|SPEEDSTAR|スピード|1c1a18|ffffff|anton|
ドン・?キホーテ|ドン・サンチョ|ドン・サンチョ|ffd02a|e0101c|negra|r:e0101c,1c1a18
ダイソー|daiso|ダイゾー|ダイゾー|e0408a|ffffff|negra|s:１００円ショップ
ロフト|loft|LOFTY|ロフティ|f0c01c|1c1a18|anton|
東急ハンズ|^ハンズ|FEET|フィート|1a6a4a|ffffff|negra|
マツモトキヨシ|マツモリキコ|マツモリ|ffd02a|e0202c|negra|s:薬
ツルハ|ツルバドラッグ|ツルバ|d8281c|ffffff|negra|
ウエルシア|welcia|ウェルシーア|ウェルシ|1a5ac8|ffffff|negra|
サンドラッグ|ダイコク|オーエスドラッグ|トモズ|tomod|ココカラ|クスリの月光堂|月光堂|1a8a4a|ffffff|negra|o:ffffff:薬
薬局|ドラッグ|くすり夜桜薬局|夜桜薬局|2a9a5a|ffffff|negra|
softbank|ソフトバンク|SoftBonk|ソフトボンク|f2f2f4|50545c|negra|r:c8ccd4,ffffff
^au\\b|au shop|ao|ao|f0701c|ffffff|righteous|
docomo|ドコモ|dokomo|どこも|c8102a|ffffff|maru|
楽天モバイル|rakuten mobile|極楽モバイル|極楽|e0308a|ffffff|negra|
三菱ufj|三菱UFJ|三つ菱銀行|三つ菱銀行|c81e28|ffffff|sans|
みずほ|みずたま銀行|みずたま|14247a|ffffff|sans|r:c81e28,14247a
三井住友|三井炭友銀行|炭友銀行|1a6a3a|c8e04a|sans|
りそな|りさな銀行|りさな|1a8a4a|ffffff|sans|r:f0881c,1a8a4a
セブン銀行|ゆうちょ|ATM ゆうひ銀行|ATM|1a8a4a|ffffff|sans|
銀行|信用金庫|夜桜信用金庫|信用金庫|1a4a7a|ffffff|sans|
アコム|アカム|アカム|e0202c|ffffff|negra|s:カードローン
プロミス|プロミセ|プロミセ|1a4ab8|ffd83a|negra|
アイフル|レイク|アイフール|アイフール|e02a5a|ffffff|negra|
宝くじ|宝くじ売場|宝くじ|ffd02a|d8281c|yuji|
大黒屋|アクセスチケット|チケット|金券 大白屋|大白屋|1c1a18|ffd02a|yuji|
エイチ・アイ・エス|h\\.i\\.s|H.I.Z.|HIZ|1a4ab8|ffffff|negra|
キンコーズ|kinko|キンコンズ|キンコンズ|1a5ac8|ffffff|negra|
宅急便|ヤマト運輸|黒犬の宅配便|黒犬便|f0c01c|1c1a18|negra|o:1c1a18:犬
佐川|福山通運|郵便局|相川急便|相川急便|1a4a8a|ffffff|negra|
タワーレコード|tower records|TOWA RECORDS|TOWA|ffd02a|d8281c|anton|
hmv|ディスクユニオン|disk union|DISC ONION|ディスク|1c1a18|e8303a|anton|
クロサワ楽器|石橋楽器|イケベ|楽器|シロサワ楽器|シロサワ|1c1a18|f0c84a|serif|
tsutaya|ツタヤ|TSUBAYA|ツバヤ|1a4ab8|ffd83a|negra|
書店|書房|大星堂書店|書店|1a6a9a|ffffff|mincho|m:ffffff
apaホテル|アパホテル|^アパ|APPAホテル|アッパ|e8681c|1c1a18|negra|
東横|toyoko|西横INN|西横|1a4a9a|ffffff|negra|
レンタカー|レンタカー 日本丸|レンタカー|d8281c|ffffff|negra|
eneos|エネオス|ENEROS|エネロス|f0701c|ffffff|negra|r:c81e28,ffffff
エニタイム|anytime|ALLTIME FITNESS|オールタイム|4a2a7a|ffffff|anton|
ジム|フィットネス|gym|GOLDEN GYM|ジム|1c1a18|ffd02a|anton|
メガネ|眼鏡|zoff|jins|めがね ミエール|めがね|1a5ac8|ffffff|maru|
aoki|アオキ|洋服の青山|はるやま|スーツの赤木|スーツ赤木|1a3a7a|ffffff|negra|
フラワー|flower|生花|花店|花屋|花屋 はなうた|はなうた|3a8a4a|ffffff|maru|
東急|百貨店|東都百貨店|東都|c81e28|ffffff|serif|
"""
R = []
for l in T.strip().split('\n'):
    q = l.split('|'); est = q[-1]; H, V, bg, fg, f = q[-6:-1]; pat = '|'.join(q[:-6]); R.append((re.compile(pat, re.I), H, V, bg, fg, f, est))


def cual(t):
    """Numero de cadena segun el nombre de OpenStreetMap, o None."""
    n = ' '.join(str(t.get(k, '')) for k in ('brand', 'name', 'name:ja', 'name:en', 'brand:en')).strip()
    return next((i for i, q in enumerate(R) if n and q[0].search(n)), None)


def dibujo(i, vert):
    """Funcion (w, h) -> Lienzo con el cartel de la cadena `i`."""
    _, H, V, bg, fg, f, est = R[i]; k, _, a = est.partition(':')
    def _f(f, t):      # las tipografias latinas no tienen japones
        f = {'yuji': 'pincel', 'mincho': 'serif', 'maru': 'redonda'}.get(f, f); return f if t.isascii() or f not in ('negra', 'anton', 'righteous', 'lobster') else 'gorda'
    def fn(w, h):
        from replica_arte import Lienzo, mez
        L = Lienzo(w, h, bg, .85); z = _f(f, V if vert else H); x0, y0, x1, y1 = 0., 0., 1., 1.; t = V if vert else H
        if k == 'r':
            c = a.split(','); g = (.10 if not vert else .13) / len(c)
            for j, q in enumerate(c):
                if vert: L.caja(j * g, 0, (j + 1) * g, 1, q).caja(1 - (j + 1) * g, 0, 1 - j * g, 1, q)
                else: L.caja(0, j * g * 1.5, 1, (j + 1) * g * 1.5, q).caja(0, 1 - (j + 1) * g * 1.5, 1, 1 - j * g * 1.5, q)
            if vert: x0, x1 = g * len(c), 1 - g * len(c)
            else: y0, y1 = g * len(c) * 1.5, 1 - g * len(c) * 1.5
        elif k == 'm': L.marco(a, .055)
        elif k in 'bo' and k:
            c, u = a.split(':'); tx = bg if c.lower() in ('ffffff', 'ffd83a', 'ffc81c', 'ffd02a', 'f0a01c') else 'ffffff'
            if vert: L.disco(.5, .5 * w / h * 1.15, .36, c).txt(u, .5, .5 * w / h * 1.15, .42 * w / h, tx, _f('negra', u), ancho=.5); y0 = w / h * 1.05
            else: L.disco(.52 * h / w * 1.15, .5, .38, c).txt(u, .52 * h / w * 1.15, .5, .42, tx, _f('negra', u), ancho=.6 * h / w); x0 = h / w * 1.05
        s = a if k == 's' else None
        if vert:
            r = len(t) > 7 and t.isascii()
            if r: q = Lienzo(h, w, bg, .85).txt(t, .5, .5, .6, fg, z); L.im.paste(q.im.rotate(-90, expand=True), (0, 0))
            else: L.col(t, (x0 + x1) / 2, y0 + .03, y1 - .03, .80 * (x1 - x0), fg, z)
        elif s: L.txt(s, .5, .17, .20, mez(fg, bg, .15), 'sans', ancho=.7).txt(t, .5, .60, .56, fg, z, ancho=.90)
        else: L.txt(t, (x0 + x1) / 2, (y0 + y1) / 2, .62 * (y1 - y0), fg, z, ancho=.92 * (x1 - x0))
        return L
    return fn


if __name__ == '__main__':      # muestra de todos los carteles
    import sys
    from PIL import Image
    W = Image.new('RGB', (4 * 330 + 12 * 74, (len(R) // 4 + 1) * 74 + 10), '#444444')
    for i in range(len(R)): W.paste(dibujo(i, False)(320, 64).im, ((i % 4) * 330, i // 4 * 74))
    for i in range(0, len(R)): 
        if i < 12 * (W.height // 250): W.paste(dibujo(i, True)(64, 240).im, (1330 + (i % 12) * 74, i // 12 * 250))
    W.save(sys.argv[1])
