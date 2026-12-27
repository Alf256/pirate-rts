"""Pages HTML des planches légendées, à photographier : python3 boards.py <dossier de sortie>."""
import sys
from pathlib import Path

SVG = Path(__file__).parent.resolve() / 'svg'
BOARDS = {
    'planche-batiments': ('Les bâtiments', [
        ('el-pueblo', 'El pueblo', 'Le port. Grande case commune, deux huttes, ponton de rondins.'),
        ('camp-chasseurs', 'Camp de chasseurs', 'Le camp de trappeurs. Abris de palmes, peaux tendues, viande au feu.'),
        ('camp-cueilleurs', 'Camp des cueilleurs', 'La ferme, en verger. Arbres fruitiers, échelle, paniers. Pas de cultures.'),
        ('village-peche', 'Village de pêche', 'La cabane de pêcheur. Huttes sur pilotis, poissons et filet qui sèchent.'),
    ], 2, 130),
    'planche-unites': ('Les pirogues et les unités', [
        ('pirogue-balancier', 'Pirogue à balancier', 'Transport de ressources et d’unités. Pas de canon.'),
        ('pirogue-peche', 'Pirogue de pêche', 'Filet, panier et chapeau de paille.'),
        ('bonheur', 'Le bonheur', 'Icône de la ressource centrale.'),
        ('dresseur-ouistiti', 'Dresseur de ouistitis', 'Un ouistiti sur la main, un autre qui rentre avec son butin.'),
        ('guerrier-perroquet-a', 'Guerrier perroquet, A', 'Plumes d’ara : rouge, jaune et bleu.'),
        ('guerrier-perroquet-b', 'Guerrier perroquet, B', 'Plumes d’amazone : vert, jaune et corail.'),
    ], 3, 74),
}
CSS = '''*{box-sizing:border-box;margin:0}body{width:1800px;background:#f6ecd2;color:#2b1912;font:23px/1.35 "DejaVu Sans",sans-serif}
header{background:#0f6f69;color:#fff6dc;padding:30px 48px;font:bold 46px "DejaVu Serif",serif}main{display:grid;gap:8px 20px;padding:16px 40px}
h2{font:bold 33px "DejaVu Serif",serif}figure{text-align:center;padding-bottom:22px}figure img{width:100%;display:block}p{max-width:34em;margin:4px auto 0}
footer{background:#35a9b6;padding:18px 48px 26px;display:flex;gap:26px;align-items:flex-end;font-weight:bold}'''

for name, (title, items, columns, small) in BOARDS.items():
    figures = ''.join(f'<figure><img src="file://{SVG}/{key}.svg"><h2>{label}</h2><p>{text}</p></figure>' for key, label, text in items)
    strip = ''.join(f'<img src="file://{SVG}/{key}.svg" width="{small}">' for key, _, _ in items)
    Path(sys.argv[1], f'{name}.html').write_text(
        f'<!DOCTYPE html><meta charset="utf-8"><style>{CSS}</style><header>Faction indigène : {title.lower()}</header>'
        f'<main style="grid-template-columns:repeat({columns},1fr)">{figures}</main><footer><span>En tout petit, pour la lisibilité</span>{strip}</footer>')
