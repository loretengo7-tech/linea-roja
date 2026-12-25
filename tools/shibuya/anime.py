"""Anime de verdad para los carteles de la calle: cuadros quietos y bucles cortos ("GIF") sacados de series, peliculas y videoclips que sus duenos
publicaron con licencia Creative Commons Atribucion (lista y enlaces en LICENCIAS.md). Mas las tiras de letras que corren por los carteles.

  python3 anime.py videos    carpeta_con_los_videos   -> anime/*.jpg (cuadros) y assets/calle/gifs.webp
  python3 anime.py letras                              -> assets/calle/letras.webp

El resto de las herramientas solo usa foto(i) y rostro(i), que leen anime/*.jpg."""
import os, sys, subprocess, functools
from PIL import Image, ImageDraw
AQUI = os.path.dirname(os.path.abspath(__file__)); RAIZ = os.path.join(AQUI, '..', '..')
# video, segundo, caja del rostro (x0, y0, x1, y1 en fraccion del cuadro)
FOTOS = [('ita', 4.0, (.13, .04, .50, .70)), ('hik', 65.5, (.28, .06, .72, .84)), ('iris', 12.3, (.18, .0, .74, 1.)), ('ita', 109., (.13, .10, .62, .97)), ('fan', 65., (.58, .06, .95, .72)), ('shi', 158., (.48, .0, 1., .92)),
         ('ita', 70., (.42, .10, .80, .78)), ('hik', 218., (.36, .06, .80, .84)), ('iris', 61.8, (.25, .0, .80, .98)), ('ita', 133., (.30, .08, .68, .76)), ('hal', 31., (.20, .02, .62, .76)), ('iris', 42.9, (.27, .03, .75, .82)),
         ('ita', 91., (.50, .10, .88, .78)), ('hik', 73.5, (.42, .0, .80, .68)), ('fan', 222., (.12, .06, .50, .74)), ('iris', 62.8, (.40, .06, .82, .80)), ('ita', 181., (.28, .06, .66, .74)), ('shi', 155., (.35, .0, .80, .80)),
         ('hik', 255., (.58, .0, 1., .75)), ('fan', 71.4, (.25, .06, .72, .88))]
# video, segundo inicial, paso entre cuadros, caja recortada (sin los textos sobreimpresos)
CLIPS = [('op', 1.2, .083, (.35, .20, 1., .85)), ('op', 67.55, .045, (.30, .21, .95, .86)), ('op', 71.7, .125, (.20, .20, .85, .85)), ('ed', 58.9, .1, (.30, .20, .95, .85)), ('ed', 85.45, .08, (.20, .20, .85, .85)), ('ed', 81.35, .11, (.30, .20, .95, .85)),
         ('iris', 37.85, .07, (0, 0, .9, .9)), ('iris', 50.2, .055, (0, 0, 1, 1)), ('iris', 59.35, .11, (0, 0, 1, .95)), ('hik', 64.5, .125, (.05, .0, .95, .9)), ('hik', 72.4, .125, (.05, .0, .95, .9)), ('fan', 57.5, .25, (.05, .0, .95, .9)),
         ('ita', 132., .2, (0, 0, 1, 1)), ('ita', 72., .2, (0, 0, 1, 1)), ('shi', 97., .2, (0, 0, 1, 1)), ('hal', 136.1, .1, (.05, .05, .95, .95))]
N, COL, FIL, TW, TH = 10, 7, 24, 2048, 4096      # cuadros por bucle y rejilla del atlas: lo mismo que dice shib_anim.gdshader


def cuadro(f, t, an=None):
    r = subprocess.run(['ffmpeg', '-v', 'error', '-ss', f'{t:.3f}', '-i', f, '-frames:v', '1'] + (['-vf', f'scale={an}:-2'] if an else []) + ['-f', 'image2pipe', '-c:v', 'png', '-'], capture_output=True).stdout
    import io; return Image.open(io.BytesIO(r)).convert('RGB')


@functools.lru_cache(None)
def _im(i): return Image.open(f'{AQUI}/anime/{i % len(FOTOS):02d}.jpg').convert('RGB')


def rostro(i, k=1.):
    """La cara del cuadro i, casi cuadrada; k > 1 abre el plano."""
    im = _im(i); a, b, c, d = FOTOS[i % len(FOTOS)][2]; x, y, w, h = (a + c) / 2, (b + d) / 2, (c - a) * k, (d - b) * k; w, h = min(w, 1.), min(h, 1.); x, y = min(max(x, w / 2), 1 - w / 2), min(max(y, h / 2), 1 - h / 2)
    return im.crop((int((x - w / 2) * im.width), int((y - h / 2) * im.height), int((x + w / 2) * im.width), int((y + h / 2) * im.height)))


def foto(i, r=1024 / 960):
    """El cuadro i recortado a la proporcion r (ancho / alto), siempre con la cara adentro."""
    im = _im(i); a, b, c, d = FOTOS[i % len(FOTOS)][2]; W, H = im.size; w, h = (H * r, H) if W / H > r else (W, W / r); x = min(max((a + c) / 2 * W, w / 2), W - w / 2); y = min(max((b + d) / 2 * H, h / 2), H - h / 2)
    return im.crop((int(x - w / 2), int(y - h / 2), int(x + w / 2), int(y + h / 2)))


def videos(d):
    from concurrent.futures import ThreadPoolExecutor
    arch = lambda k: next(p for p in (f'{d}/hd/{k}.webm', f'{d}/vid/{k}.webm', f'{RAIZ}/assets/tele/libre/{k}.ogv') if os.path.exists(p))
    def una(q): i, (k, t, _) = q; cuadro(arch(k), t, 960).save(f'{AQUI}/anime/{i:02d}.jpg', quality=90)
    def otra(q):
        i, j = q; k, t, dt, (a, b, c, e) = CLIPS[i]; im = cuadro(arch(k), t + dt * j); im = im.crop((int(a * im.width), int(b * im.height), int(c * im.width), int(e * im.height))); n = i * N + j; x0, x1 = round(n % COL * TW / COL), round((n % COL + 1) * TW / COL); y0, y1 = round(n // COL * TH / FIL), round((n // COL + 1) * TH / FIL)
        return im.resize((x1 - x0, y1 - y0), Image.LANCZOS), (x0, y0)
    A = Image.new('RGB', (TW, TH))
    with ThreadPoolExecutor(4) as E:
        list(E.map(una, enumerate(FOTOS)))
        for im, p in E.map(otra, [(i, j) for i in range(len(CLIPS)) for j in range(N)]): A.paste(im, p)
    A.save(f'{RAIZ}/assets/calle/gifs.webp', quality=88, method=6); print('fotos', len(FOTOS), 'bucles', len(CLIPS), os.path.getsize(f'{RAIZ}/assets/calle/gifs.webp') // 1024, 'KB')


# texto, fondo, letra. Las 24 primeras corren de derecha a izquierda; las 8 ultimas son para carteles verticales (se dibujan acostadas)
TIRAS = [('営業中！ いらっしゃいませ！', '160406', 'ff3a2a'), ('本日大安売り ５０％ＯＦＦ', '0a0a14', 'ffd21c'), ('新作アニメ 今夜２４時 放送開始', '06061a', '5ad8ff'), ('ラーメン ぎょうざ 生ビール', '180602', 'ff8a1c'), ('カラオケ ２４時間 朝まで歌える', '14041a', 'ff5ad0'), ('ゲームセンター クレーンゲーム 新入荷', '04140a', '5aff7a'),
         ('まもなく 電車が まいります', '0a0a0a', 'ffae1c'), ('赤い夜 劇場版 大ヒット上映中', '16020a', 'ff4a6a'), ('ただいまの気温 ２３度 くもり のち 晴れ', '040c1a', 'e8f0ff'), ('免税 TAX FREE 歓迎光臨', 'e0141c', 'ffffff'), ('同人誌 フィギュア 買取強化中', 'ffd21c', '1a1a1a'), ('メイド喫茶 おかえりなさいませ', 'ff8ac0', 'ffffff'),
         ('ドラッグストア 化粧品 日用品', '1c9a4a', 'ffffff'), ('コーヒー ケーキ ワッフル', '4a2a1a', 'ffe8c0'), ('カメラ パソコン スマホ 家電', '1a4ac0', 'ffffff'), ('古着 スニーカー 新着アイテム', '14141c', 'ffffff'), ('寿司 天ぷら うどん そば', 'f4ead0', '8a1c1c'), ('ポイント１０倍 本日限り', 'ff6a1c', 'ffffff'),
         ('レコード ＣＤ ライブチケット', 'f6b81c', 'c01c24'), ('まんが 小説 雑誌 本の森', '0a6a6a', 'ffffff'), ('ガチャガチャ カプセルトイ 三千台', '6a3ac0', 'ffe04a'), ('たこ焼き たい焼き クレープ', 'ffffff', 'e0202c'), ('最新ニュース 渋谷 秋葉原 東京', '06101a', '7affd8'), ('夜空フェス 花火大会 八月七日', '08082a', 'ffb0f0'),
         ('ラーメン ', 'c01c24', 'ffffff'), ('カラオケ ', '14041a', 'ff5ad0'), ('アニメ ゲーム ', '06061a', '5ad8ff'), ('居酒屋 焼き鳥 ', '180602', 'ffae3a'), ('激安 大特価 ', 'ffd21c', 'd8141c'), ('営業中 ', '04140a', '5aff7a'), ('まんが喫茶 ', '1a4ac0', 'ffffff'), ('寿司 海鮮 ', 'fbf6ea', '1a2a6a')]


def letras():
    sys.path.insert(0, AQUI); from replica_arte import fuente
    T = Image.new('RGB', (2048, 2048)); S = 2
    for i, (tx, fo, c) in enumerate(TIRAS):
        F = fuente('gorda', 50 * S); L = Image.new('RGB', (2048 * S, 64 * S), '#' + fo)
        if i < 24:
            tx = tx.strip() + ' ★ '; an = F.getlength(tx); n = max(1, round(2048 * S / an)); Q = Image.new('RGB', (int(an), 64 * S), '#' + fo); ImageDraw.Draw(Q).text((0, 32 * S), tx, font=F, fill='#' + c, anchor='lm')
            for k in range(n): a, b = round(k * L.width / n), round((k + 1) * L.width / n); L.paste(Q.resize((b - a, L.height), Image.LANCZOS), (a, 0))
        else:      # columna de letras derechas, guardada acostada: arriba del cartel = principio de la tira
            tx = tx.replace(' ', '・'); n = round(32 / len(tx)) * len(tx); p = L.width / n
            for k in range(n):
                q = Image.new('RGB', (64 * S, round(p)), '#' + fo); ch = tx[k % len(tx)]; r = Image.new('RGB', (64 * S, 64 * S), '#' + fo); ImageDraw.Draw(r).text((32 * S, 32 * S), ch, font=F, fill='#' + c, anchor='mm')
                if ch in 'ー～': r = r.rotate(-90).transpose(Image.FLIP_LEFT_RIGHT)
                q.paste(r, (0, (q.height - r.height) // 2)); L.paste(q.rotate(90, expand=True), (round(k * p), 0))
        T.paste(L.resize((2048, 64), Image.LANCZOS), (0, i * 64))
    T.save(f'{RAIZ}/assets/calle/letras.webp', lossless=True); print('tiras', len(TIRAS), os.path.getsize(f'{RAIZ}/assets/calle/letras.webp') // 1024, 'KB')


if __name__ == '__main__': videos(sys.argv[2]) if sys.argv[1] == 'videos' else letras()
