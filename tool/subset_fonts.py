"""Zen Maru Gothic をアプリで使う文字に絞る（JIS第1水準＋かな＋記号＋ソース中の全文字）"""
import glob
from fontTools import subset

chars = set(chr(c) for c in range(0x20, 0x7F))
# EUC-JP の 1〜8区（記号・英数・かな・ギリシャ・罫線）と 16〜47区（第1水準漢字）
for row in list(range(0xA1, 0xA9)) + list(range(0xB0, 0xD0)):
    for cell in range(0xA1, 0xFF):
        try:
            chars.add(bytes([row, cell]).decode('euc_jp'))
        except UnicodeDecodeError:
            pass
for p in glob.glob('lib/**/*.dart', recursive=True) + glob.glob('html-mock/*.html'):
    chars.update(open(p, encoding='utf-8').read())
chars.update('ー〜・「」『』（）！？％＋－×÷￥、。…‥①②③④⑤')
text = ''.join(sorted(c for c in chars if c.isprintable() or c == ' '))
for w in ['Medium', 'Bold', 'Black']:
    opts = subset.Options()
    opts.layout_features = ['*']
    opts.name_IDs = ['*']
    opts.notdef_outline = True
    font = subset.load_font(f'.fonts_src/ZenMaruGothic-{w}.ttf', opts)
    s = subset.Subsetter(opts)
    s.populate(text=text)
    s.subset(font)
    subset.save_font(font, f'assets/fonts/ZenMaruGothic-{w}.ttf', opts)
    print(w, len(text), 'chars')
