#!/usr/bin/env python3
"""Os inimigos alienígenas em alta: a família A, a couraça (relatório §256 a folha 2D, §257 o jogo).

A escolha dele na folha 2D (`tools/rascunhos_aliens.py`): o escudo de cima é uma peça só e esconde a cara; debaixo
da aba ficam a fileira de olhos em brasa e a boca de quatro garras (duas de lado, que são as mandíbulas do jogo, e
duas de baixo); por baixo do escudo, a carne escura; os membros acabam em lâmina, e as canelas têm a placa e a beira
de serra; as placas sobem em degraus e soltam brasa pelas frestas. Seis espécies, cada uma com a função no ninho:
o rastejador (pequeno, em bando), o corredor (o soldado das lâminas), o cuspidor (o canhão que sai de trás e aponta
por cima do corpo), o zumbidor (voa, mergulha, pousa e luta, com os braços de foice), o couraçado (o aríete) e a
matriz (a mãe colossal, com a bolsa das crias acesa por baixo).

As peças são as do jogo (`PECAS` do `enxame_no.gd`), cada uma no próprio espaço: a junta na origem, a frente em +Z,
o alto em +Y; os segmentos de pata, de braço e de asa ao longo de +Z. Como o C++ monta as duas patas de um par com a
mesma malha, sem espelhar (o x de cada segmento é `y × z`), as patas, os braços e as asas são simétricos em x.

A pele (o pedido dele: "as texturas variam entre biomas"): quatro fotos CC0 por bioma, guardadas num pacote só
(`assets/insetos/pele/<bioma>_cor.png`: o brilho da carne, do casco, da poeira e do osso, um em cada canal, e
`<bioma>_rel.png`: o relevo e a aspereza do casco). O jogo lê o pacote com três amostras por textura
(`inseto_corpo.gdshader`, o tipo 3); a cor dos vértices diz onde vai cada uma: R a carne→casco, G a poeira do bioma
(areia, neve, musgo, lama), B a oclusão, A o osso das pontas.

  blender -b --factory-startup -P tools/aliens_alta.py -- pele               (os pacotes e scripts/enxame/peles_insetos.gd)
  blender -b --factory-startup -P tools/aliens_alta.py -- exportar           (os seis .glb e o esqueletos.json)
  blender -b --factory-startup -P tools/aliens_alta.py -- estudo <espécie> [bioma] [rapido]
  blender -b --factory-startup -P tools/aliens_alta.py -- folha [rapido]     (as seis e a sonda, nos quatro biomas)
  blender -b --factory-startup -P tools/aliens_alta.py -- conceito [espécie]  (frente, costas e lado, como a folha dele)
"""
import json
import math
import os
import subprocess
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
_argv = sys.argv
sys.argv = [_argv[0], "--", "biblioteca"]
import insetos_alta as IA  # noqa: E402
sys.argv = _argv

K, O, KA, I = IA.K, IA.O, IA.KA, IA.I
IA.SAIDA = os.path.join(AQUI, "capturas", "aliens_alta")  # (as fotos do `IA.render`)
V = Vector
R = math.radians
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
RAPIDO = "rapido" in ARGS
RAIZ = os.path.dirname(AQUI)
SAIDA = os.path.join(AQUI, "capturas", "aliens_alta")
PELE_DIR = os.path.join(RAIZ, "assets", "insetos", "pele")
INSETOS = os.path.join(RAIZ, "assets", "insetos")
PELES_GD = os.path.join(RAIZ, "scripts", "enxame", "peles_insetos.gd")

# ================================================================ os materiais

PELE = O.material("alto_couraca")
BRASA = O.material(IA.BRASA)
ACIDO = O.material("luz_6cff2e")
MEMB = O.material("transl_6a3a26")
EXPORTA = {PELE: "couraca", BRASA: "brasa", ACIDO: "acido", MEMB: "asa"}  # o nome que o jogo lê (`EnxameNo`)

# ================================================================ a pele por bioma

T_PELE = 1.25  # metros (do esqueleto) por ladrilho do pacote
REP = {"a": 2, "b": 2, "c": 4, "pe": 4}  # quantas vezes cada foto cabe no ladrilho (1024 px: 512 e 256 px por foto)
PIX = 1024
BIOMAS = {
    # a: a carne escura; b: o casco; c: a poeira do bioma; pe: o osso das pontas
    "deserto": {"a": "dark_rock_02", "b": "tiger_rock", "c": "aerial_sand", "pe": "marble_rock_01",
                "cor_a": "#1c0a08", "cor_b": "#3c1a12", "cor_c": "#b8935e", "cor_pe": "#ece2c8"},
    "gelo": {"a": "dark_rock_02", "b": "rock_face", "c": "snow_02", "pe": "marble_rock_01",
             "cor_a": "#1c1824", "cor_b": "#46526a", "cor_c": "#e9eff6", "cor_pe": "#eef1f2"},
    "floresta": {"a": "dark_rock_02", "b": "lichen_rock", "c": "mossy_rock", "pe": "marble_rock_01",
                 "cor_a": "#1e1022", "cor_b": "#3e2a4a", "cor_c": "#52713d", "cor_pe": "#ddd6bc"},
    "alagado": {"a": "dark_rock_02", "b": "tiger_rock", "c": "brown_mud", "pe": "marble_rock_01",
                "cor_a": "#24140f", "cor_b": "#454026", "cor_c": "#5e4c31", "cor_pe": "#d7cdaf"},
}
CONTRASTE = {"a": 1.3, "b": 1.6, "c": 1.1, "pe": 1.1}
ASPERO = 0.8  # a aspereza da foto do casco vezes isto (a quitina é mais lisa que a pedra)
_MEDIAS = {}


def _foto(nome, mapa, lado):
    """A foto (os valores do arquivo, sem converter) reduzida a `lado` px, em numpy (h, w, 4)."""
    import numpy as np
    arq = os.path.join(AQUI, "texturas", nome, "%s_%s_1k.jpg" % (nome, mapa))
    im = bpy.data.images.load(arq, check_existing=False)
    im.colorspace_settings.name = "Non-Color"
    im.scale(lado, lado)
    px = np.empty(lado * lado * 4, dtype=np.float32)
    im.pixels.foreach_get(px)
    bpy.data.images.remove(im)
    return px.reshape(lado, lado, 4)


def _gravar(arr, caminho):
    import numpy as np
    h, w, _ = arr.shape
    im = bpy.data.images.new(os.path.basename(caminho), w, h, alpha=True)
    im.colorspace_settings.name = "Non-Color"
    im.alpha_mode = "STRAIGHT"
    im.pixels.foreach_set(np.clip(arr, 0.0, 1.0).astype(np.float32).ravel())
    im.filepath_raw = caminho
    im.file_format = "PNG"
    im.save()
    bpy.data.images.remove(im)
    imp = caminho + ".import"
    rel = "res://" + os.path.relpath(caminho, RAIZ)
    with open(imp, "w") as f:  # sem compressão (os quatro canais são dados) e com os mipmaps
        f.write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="%s"\n\n'
                '[params]\n\ncompress/mode=0\ncompress/high_quality=false\ncompress/lossy_quality=0.7\n'
                'compress/hdr_compression=1\ncompress/normal_map=2\ncompress/channel_pack=0\n'
                'mipmaps/generate=true\nmipmaps/limit=-1\nroughness/mode=0\nroughness/src_normal=""\n'
                'process/fix_alpha_border=false\nprocess/premult_alpha=false\nprocess/normal_map_invert_y=false\n'
                'process/hdr_as_srgb=false\nprocess/hdr_clamp_exposure=false\nprocess/size_limit=0\n'
                'detect_3d/compress_to=0\n' % rel)


def pacote(bioma):
    """Os dois pacotes do bioma: o brilho das quatro fotos (um por canal) e o relevo e a aspereza do casco."""
    import numpy as np
    b = BIOMAS[bioma]
    lum = np.zeros((PIX, PIX, 4), dtype=np.float32)
    medias = {}
    for k, canal in (("a", 0), ("b", 1), ("c", 2), ("pe", 3)):
        n = REP[k]
        px = _foto(b[k], "diff", PIX // n)
        y = px[:, :, 0] * 0.2126 + px[:, :, 1] * 0.7152 + px[:, :, 2] * 0.0722
        lum[:, :, canal] = np.tile(y, (n, n))
        medias[k] = float(lum[:, :, canal].mean())
    rel = np.zeros((PIX, PIX, 4), dtype=np.float32)
    n = REP["b"]
    nor = _foto(b["b"], "nor_gl", PIX // n)
    rug = _foto(b["b"], "rough", PIX // n)
    rel[:, :, 0] = np.tile(nor[:, :, 0], (n, n))
    rel[:, :, 1] = np.tile(nor[:, :, 1], (n, n))
    rel[:, :, 2] = np.tile(rug[:, :, 0], (n, n))
    rel[:, :, 3] = 1.0
    os.makedirs(PELE_DIR, exist_ok=True)
    _gravar(lum, os.path.join(PELE_DIR, "%s_cor.png" % bioma))
    _gravar(rel, os.path.join(PELE_DIR, "%s_rel.png" % bioma))
    _MEDIAS[bioma] = medias
    print("PELE %s: médias %s" % (bioma, ", ".join("%s %.3f" % kv for kv in medias.items())))
    return medias


def gravar_peles_gd():
    def cor(h):
        return 'Color("%s")' % h.lstrip("#")
    ln = ["class_name PelesInsetos",
          "## A pele dos insetos por bioma (relatório §257), gerada por tools/aliens_alta.py -- pele (não editar à mão):",
          "## o pacote de cada bioma (assets/insetos/pele/<bioma>_cor.png e _rel.png), o brilho médio de cada canal (para",
          "## tingir sem mudar o brilho), as cores e os contrastes. O `inseto_corpo.gdshader` (o tipo 3) faz a conta.",
          "",
          "const LADRILHO := %.3f  # metros do esqueleto por ladrilho do pacote" % T_PELE,
          "const CONTRASTE := Vector4(%.2f, %.2f, %.2f, %.2f)" % (CONTRASTE["a"], CONTRASTE["b"], CONTRASTE["c"],
                                                                CONTRASTE["pe"]),
          "const ASPERO := %.2f" % ASPERO,
          "const D := {"]
    for bioma, b in BIOMAS.items():
        m = _MEDIAS[bioma]
        ln.append('\t"%s": {"media": Vector4(%.4f, %.4f, %.4f, %.4f), "cor_a": %s, "cor_b": %s, "cor_c": %s, '
                  '"cor_pe": %s},' % (bioma, m["a"], m["b"], m["c"], m["pe"], cor(b["cor_a"]), cor(b["cor_b"]),
                                      cor(b["cor_c"]), cor(b["cor_pe"])))
    ln.append("}")
    with open(PELES_GD, "w") as f:
        f.write("\n".join(ln) + "\n")
    print("OK", os.path.relpath(PELES_GD, RAIZ))


def medias(bioma):
    """As médias do pacote já gravado (lidas do .png)."""
    if bioma not in _MEDIAS:
        import numpy as np
        im = bpy.data.images.load(os.path.join(PELE_DIR, "%s_cor.png" % bioma), check_existing=False)
        im.colorspace_settings.name = "Non-Color"
        px = np.empty(len(im.pixels), dtype=np.float32)
        im.pixels.foreach_get(px)
        bpy.data.images.remove(im)
        px = px.reshape(-1, 4)
        _MEDIAS[bioma] = {k: float(px[:, c].mean()) for k, c in (("a", 0), ("b", 1), ("c", 2), ("pe", 3))}
    return _MEDIAS[bioma]


# ================================================================ a pintura (as máscaras da pele)

def casco(sem, topo=0.1):
    """A placa: o casco (R alto), umas manchas da poeira do bioma (G) pelo ruído e de leve nas faces de cima."""
    return IA.pinta(r=0.88, rn=0.22, g=-0.22, gn=0.32, topo=topo, sem=sem, esc=1.6)


def carne(sem):
    return IA.pinta(r=0.08, rn=0.14, g=0.0, gn=0.2, sem=sem, esc=2.6)


def osso(base, topo, de=0.4):
    return IA.ponta_fn(base, topo, de=de, r=0.5, rn=0.2)


def perna_fn(L, sem, osso_de=0.66):
    """A canela: a carne no começo, a poeira subindo até o pé, o osso da lâmina na ponta."""
    base = IA.pinta(r=0.75, rn=0.25, g=-0.15, gn=0.15, sem=sem)

    def fn(co, nr):
        c = base(co, nr)
        u = IA.limite(co.z / L)
        a = O.suave(osso_de, osso_de + 0.2, u)
        g = IA.limite(c[1] + 0.25 * O.suave(0.4, osso_de, u) * (1.0 - a))
        return (c[0], g, 1.0, a)
    return fn


# ================================================================ as formas da couraça

def placa(no_, z0, z1, l0, a0, l1, a1, y, sem, aba=0.06, arco=220.0, esp=0.04, borda=0.2, n=5, m=13, fn=None,
          baixo=False, gira=0.0, smooth=True):
    IA.placa(no_, z0, z1, l0, a0, l1, a1, y, PELE, fn or casco(sem), arco=arco, esp=esp, n=n, m=m, aba=aba, sem=sem,
             borda=borda, baixo=baixo, gira=gira, smooth=smooth)


def chapa(no_, frente, tras, lf, af, lt, at, y, sem, aba=0.1, ergue="frente", arco=232.0, esp=0.06, m=11, n=6,
          smooth=False):
    """A chapa facetada do escudo, da `frente` (z maior) para `tras`, com a beira que levanta `aba` na frente (a
    chapa de trás cobre a da frente: os degraus sobem para trás) ou atrás (`ergue="tras"`: o rabo, como telhado)."""
    if ergue == "frente":
        placa(no_, tras, frente, lt, at, lf, af, y, sem, aba=aba, arco=arco, esp=esp, m=m, n=n, smooth=smooth)
    else:
        placa(no_, frente, tras, lf, af, lt, at, y, sem, aba=aba, arco=arco, esp=esp, m=m, n=n, smooth=smooth)


def brilho(no_, pl, za, zb, arco=150.0):
    """A brasa que vaza debaixo da beira levantada: a faixa deitada sobre a chapa `pl` (frente, trás, lf, af, lt,
    at, y) de za a zb."""
    def sec(z):
        f, t_ = pl[0], pl[1]
        u = IA.limite((z - f) / (t_ - f))
        return pl[2] + (pl[4] - pl[2]) * u, pl[3] + (pl[5] - pl[3]) * u
    la, aa = sec(za)
    lb, ab_ = sec(zb)
    IA.placa(no_, za, zb, la + 0.01, aa + 0.01, lb + 0.01, ab_ + 0.01, pl[6], BRASA, IA.luz_fn, arco=arco, esp=0.015,
             n=2, m=13, borda=0.0)


def ombreira(no_, z0, z1, larg, alto, y, lado, sem, abre=70.0, arco=80.0, aba=0.08, esp=0.05):
    """A chapa de lado, por cima do quadril (a ombreira): o arco virado `abre` graus para o lado."""
    placa(no_, z0, z1, larg, alto, larg * 1.04, alto * 1.04, y, sem, aba=aba, arco=arco, esp=esp, m=6, n=5,
          gira=lado * abre, smooth=False)


def secao(pl, z):
    """O raio de fora (x, y) da placa `pl` em z, e o centro y."""
    z0, z1, l0, a0, l1, a1, y = pl[:7]
    t = IA.limite((z - z0) / (z1 - z0)) if z1 != z0 else 0.0
    yc = y(z) if callable(y) else y
    return l0 + (l1 - l0) * t, a0 + (a1 - a0) * t, yc


def escudo(no_, placas, sem0, frestas=True, arco_fresta=170.0):
    """As placas em degraus, da frente para trás, cada uma com (z0, z1, larg0, alto0, larg1, alto1, y, aba[, arco,
    esp]); a brasa vaza na fresta, logo atrás da beira levantada de cada uma."""
    for i, pl in enumerate(placas):
        z0, z1, l0, a0, l1, a1, y, aba = pl[:8]
        arco = pl[8] if len(pl) > 8 else 220.0
        esp = pl[9] if len(pl) > 9 else 0.04
        placa(no_, z0, z1, l0, a0, l1, a1, y, sem0 + i, aba=aba, arco=arco, esp=esp)
        if frestas and i + 1 < len(placas):
            prox = placas[i + 1]
            lx, ly, yc = secao(prox, z1)
            IA.fresta(no_, z1 + 0.01, z1 - 0.09 - 0.1 * ly, lx + 0.002, ly + 0.002, yc, BRASA,
                      arco=min(arco_fresta, (prox[8] if len(prox) > 8 else 220.0) - 20.0))


def crista(no_, pl, sem, alto=0.05, larg=0.05):
    """A crista no meio da placa, de ponta a ponta (a quina que quebra o arco liso)."""
    z0, z1 = pl[0], pl[1]
    pts = []
    for k in range(5):
        z = z0 + (z1 - z0) * (0.05 + 0.9 * k / 4)
        lx, ly, yc = secao(pl, z)
        lev = pl[7] * ((z - z0) / (z1 - z0)) ** 2 if z1 != z0 else 0.0
        pts.append((0.0, yc + ly + lev + 0.005, z))
    IA.tubo(no_, pts, lambda u: larg * (0.6 + 0.4 * math.sin(math.pi * u)), PELE, casco(sem, topo=0.0), n=8, lados=4,
            secao=(alto / larg, 1.0), ponta=False, smooth=False)


def curva(nos):
    """A função suave que passa pelos nós (z, valor), em z decrescente ou crescente (o meio pelo smoothstep)."""
    nos = sorted(nos)

    def f(z):
        if z <= nos[0][0]:
            return nos[0][1]
        for (za, va), (zb, vb) in zip(nos, nos[1:]):
            if z <= zb:
                u = (z - za) / (zb - za)
                return va + (vb - va) * u * u * (3.0 - 2.0 * u)
        return nos[-1][1]
    return f


class Perfil:
    """O escudo inteiro numa forma só: a largura, a altura e o centro em cada z (`nos`: (z, larg, alto, y)), a
    seção superelíptica (`p`: 2 elipse, maior mais quadrada) e a crista no alto."""

    def __init__(self, nos, p=2.5, crista=0.04, tmax=118.0):
        self.w = curva([(z, w) for z, w, h, y in nos])
        self.h = curva([(z, h) for z, w, h, y in nos])
        self.y = curva([(z, y) for z, w, h, y in nos])
        self.p, self.crista, self.tmax = p, crista, tmax

    def ponto(self, z, th, sobe=0.0):
        sx, sy = math.sin(th), math.cos(th)
        e = 2.0 / self.p
        ax = math.copysign(abs(sx) ** e, sx)
        ay = math.copysign(abs(sy) ** e, sy)
        cr = self.crista * (math.exp(-(th / 0.16) ** 2) + 0.55 * math.exp(-((abs(th) - 0.85) / 0.13) ** 2))
        k = 1.0 + sobe
        return V((self.w(z) * ax * k, self.y(z) + (self.h(z) * ay + cr) * k, z))


def carapaca(no_, pf, cortes, sem, degrau=0.07, fenda=0.035, esp=0.06, m=11, passo=0.1, fresta=True,
             ruido=0.025, lado_th=None):
    """As chapas do escudo pelo perfil `pf`, de corte em corte (da frente para trás), cada uma com a beira da frente
    levantada `degrau` (a de trás cobre a da frente: os degraus sobem para trás) e a brasa na fenda entre elas."""
    tmax = R(lado_th if lado_th is not None else pf.tmax)
    off = V((sem * 1.7, sem * 3.3, 0.0))
    for i, (za, zb) in enumerate(zip(cortes, cortes[1:])):
        zf = za - (fenda * 0.5 if i > 0 else 0.0)
        zt = zb + (fenda * 0.5 if i + 2 < len(cortes) else 0.0)
        n = max(3, int(abs(zf - zt) / passo) + 2)
        grade = []
        for r in range(n):
            u = r / (n - 1)
            z = zf + (zt - zf) * u
            sobe = (degrau if i > 0 else 0.0) * (1.0 - u) ** 2 / max(0.2, pf.h(z))
            linha = []
            for c in range(m):
                th = -tmax + 2.0 * tmax * c / (m - 1)
                q = pf.ponto(z, th, sobe)
                q += (q - V((0.0, pf.y(z), z))).normalized() * ruido * noise.noise(q * 2.5 + off)
                linha.append(q)
            grade.append(linha)
        IA.casca(no_, grade, pf.y, esp, PELE, casco(sem + i), borda=0.15, smooth=False, liso_dentro=True)  # (facetas)
        if fresta and i > 0:  # a brasa no fundo da fenda, por baixo da beira levantada
            g2 = []
            for z in (za + fenda * 0.6, za - fenda * 1.6):
                g2.append([pf.ponto(z, -tmax * 0.92 + 2.0 * tmax * 0.92 * c / (m - 1), -0.03) for c in range(m)])
            IA.casca(no_, g2, pf.y, 0.012, BRASA, IA.luz_fn, borda=0.0)


def olhos_beira(no_, pf, zs, raios, th=None):
    """A fileira de olhos em brasa na beira de baixo da viseira, dos dois lados (de frente e de lado se vê)."""
    th = R(th if th is not None else pf.tmax - 4.0)
    for z, r in zip(zs, raios):
        for s_ in (-1, 1):
            q = pf.ponto(z, s_ * th)
            d = (q - V((0.0, pf.y(z), z))).normalized()
            IA.olho(no_, q + d * r * 0.1 - V((0, r * 0.35, 0)), r, BRASA)


def esporas(no_, pf, zs, comp, larg, sem, th=None, desce=0.5, tras=0.45):
    """As esporas da beira de baixo do escudo, dos dois lados."""
    th = R(th if th is not None else pf.tmax - 8.0)
    for k, z in enumerate(zs):
        for s_ in (-1, 1):
            b = pf.ponto(z, s_ * th) * 0.97 + V((0.0, pf.y(z) * 0.03, z * 0.03))
            d = V((s_ * 1.0, -desce, -tras)).normalized()
            IA.espinho(no_, b, b + d * comp, larg, PELE, sem=sem + 7 * k + (s_ + 1), de=0.25)


def quilha(no_, pts, sem):
    """Os espinhos de osso no alto do escudo: (base, altura, para trás)."""
    for k, (b, h, tras) in enumerate(pts):
        b = V(b)
        IA.espinho(no_, b - V((0, 0.03, 0)), b + V((0.0, h, -tras)), max(0.025, h * 0.2), PELE, sem=sem + k, de=0.3)


def beira(no_, pl, zs, comp, larg, sem, desce=0.55, ang=None):
    """As esporas da beira de baixo da placa, dos dois lados, para fora, para baixo e para trás."""
    arco = pl[8] if len(pl) > 8 else 220.0
    th = R((ang if ang is not None else arco / 2.0 - 12.0))
    for k, z in enumerate(zs):
        lx, ly, yc = secao(pl, z)
        for s in (-1, 1):
            b = V((s * lx * math.sin(th) * 0.97, yc + ly * math.cos(th) * 0.97, z))
            d = V((s * math.sin(th), -desce, -0.45)).normalized()
            IA.espinho(no_, b, b + d * comp, larg, PELE, sem=sem + 7 * k + (s + 1), de=0.25)


def olhos(no_, pts, raios):
    for p, r in zip(pts, raios):
        for s in (-1, 1):
            IA.olho(no_, (s * p[0], p[1], p[2]), r, BRASA)


def garra(no_, pts, grosso, sem, dentes=0, lado=1, de=0.4, lados=8):
    """A garra curva (a mandíbula, a de baixo da boca): o tubo que afina num bico de osso, com dentes de dentro."""
    IA.tubo(no_, pts, lambda u: grosso * (1.0 - u) ** 0.8 + 0.005, PELE, osso(pts[0], pts[-1], de=de), n=12, lados=lados,
            secao=(0.62, 1.0), ponta=True)
    if dentes:
        cs = O.catmull([V(q) for q in pts], 12)
        for k in range(dentes):
            p = cs[2 + k * (8 // max(1, dentes))]
            IA.espinho(no_, p, p + V((-lado * grosso * 1.5, -grosso * 0.2, grosso * 0.6)), grosso * 0.32, PELE,
                       sem=sem + k, de=0.2)


def cara(no_, z0, z1, larg, alto, y, olhos_pts, olhos_r, garra_pts, garra_g, sem):
    """A cara debaixo da aba: o miolo de carne, a testa blindada, os olhos em brasa e as duas garras de baixo."""
    IA.tubo(no_, [(0, y, z0), (0, y - 0.01 * larg, (z0 + z1) / 2), (0, y - 0.15 * larg, z1)],
            lambda u: larg * (1.0 - 0.5 * u) + 0.01, PELE, carne(sem), lados=12, secao=(alto / larg, 1.0))
    placa(no_, z1 + 0.02 * larg, z0, larg * 0.55, alto * 0.45, larg * 1.12, alto * 1.05, y, sem + 1, aba=0.0,
          arco=190.0, esp=0.03 * larg / 0.15, borda=0.1)
    for s in (-1, 1):
        garra(no_, [(s * q[0], q[1], q[2]) for q in garra_pts], garra_g, sem + 3 + s)
        for k in range(3):  # os dentinhos do lábio
            b = V((s * (0.2 + 0.2 * k) * larg, y - alto * 0.75, z1 - 0.05 * k * larg))
            IA.espinho(no_, b, b + V((0, -0.35 * alto, 0.25 * larg)), 0.07 * larg, PELE, sem=sem + 10 + k)


def mandibula(nome, s, comp, grosso, sem, curva=1.0):
    """A garra de lado da boca (a mandíbula do jogo: gira em volta de y, abrindo para o lado)."""
    m = O.no(nome)
    pts = [(0, 0, 0), (s * comp * 0.3 * curva, -0.02 * comp, comp * 0.35), (s * comp * 0.22 * curva, -0.06 * comp,
                                                                              comp * 0.72),
           (-s * comp * 0.16 * curva, -0.1 * comp, comp)]
    garra(m, pts, grosso, sem, dentes=3, lado=s)
    IA.placa(m, comp * 0.05, comp * 0.5, grosso * 1.05, grosso * 0.7, grosso * 0.9, grosso * 0.6,
             lambda z: 0.0, PELE, casco(sem), arco=150.0, esp=grosso * 0.2, n=4, m=7, gira=s * 25.0, borda=0.1)
    return m


# ---------------------------------------------------------------- patas, braços e asas (simétricos em x)

def manga(no_, sg, z0, z1, r0, r1, sem, arco=230.0, aba=0.0, esp=0.025):
    sc = sg.secao
    IA.placa(no_, z0, z1, r0 * sc[1] * 1.12, r0 * sc[0] * 1.12, r1 * sc[1] * 1.12, r1 * sc[0] * 1.12, sg.y, PELE,
             casco(sem), arco=arco, esp=esp, n=4, m=9, aba=aba, sem=sem, borda=0.08)


def coxa(nome, L, r0, r1, sem, espora=0.6, dentes=3):
    """A coxa: o músculo de carne grosso no quadril, a chapa do casco por cima (sem aba) e as farpas no alto."""
    co = O.no(nome)
    sg = IA.segmento(co, L, r0, r1, PELE, carne(sem), arco=0.08, bojo=0.4, lados=12, secao=(1.1, 0.9))
    manga(co, sg, 0.04, L * 0.92, r0 * 1.12, r1 * 1.08, sem, arco=170.0, aba=r0 * 0.08)
    b = sg.borda(0.92, (0, 1))
    IA.espinho(co, b, b + V((0.0, L * 0.14 * espora / 0.6, L * 0.06)), r1 * 0.6, PELE, sem=sem, de=0.3)
    if dentes:
        IA.serra(co, sg, dentes, r1 * 1.0, r1 * 0.3, PELE, de=0.2, ate=0.75, para=(0, 1, -0.5), sem=sem + 3)
    return co


def canela(nome, L, r0, sem, dentes=5, placa_ate=0.34, osso_de=0.62):
    """A canela em lança: o colar do casco no joelho, a serra por dentro (-y, para baixo da barriga) e a ponta
    longa de osso em que o bicho anda."""
    ca = O.no(nome)
    sg = IA.segmento(ca, L, r0, 0.006, PELE, perna_fn(L, sem, osso_de), arco=0.05, secao=(1.12, 0.9), bojo=0.3,
                     ponta=True, n=14, lados=10)
    manga(ca, sg, 0.0, L * placa_ate, r0 * 1.18, r0 * 0.78, sem + 3, arco=250.0)
    if dentes:
        IA.serra(ca, sg, dentes, r0 * 1.2, r0 * 0.28, PELE, de=placa_ate - 0.05, ate=osso_de - 0.02,
                 para=(0, -1.0, 0.55), sem=sem + 5)
    return ca


def braco(L, r, sem):
    br = O.no("braco")
    sg = IA.segmento(br, L, r, r * 0.88, PELE, carne(sem), arco=0.05, lados=10)
    manga(br, sg, 0.03, L * 0.95, r * 1.1, r, sem, aba=r * 0.15)
    b = sg.borda(0.85, (0, 1))
    IA.espinho(br, b, b + V((0, r * 1.6, -r * 0.6)), r * 0.45, PELE, sem=sem + 2, de=0.3)
    return br


def foice(L, r, sem, dentes=7, desce=0.22):
    """A lâmina do braço: larga de lado, o gume de osso e a serra para baixo, a ponta que cai (o gancho)."""
    fo = O.no("foice")
    sg = IA.segmento(fo, L, r, 0.007, PELE, IA.ponta_fn((0, 0, 0), (0, -desce * L, L), de=0.42, r=0.45), arco=0.08,
                     secao=(2.2, 0.42), bojo=0.16, ponta=True, n=14, desce=desce)
    manga(fo, sg, 0.02, L * 0.35, r * 1.05, r * 0.85, sem, aba=r * 0.15, arco=180.0)
    IA.serra(fo, sg, dentes, r * 1.1, r * 0.22, PELE, de=0.08, ate=0.82, para=(0, -1.0, 0.35), sem=sem + 4)
    b = sg.borda(0.05, (0, 1))
    IA.espinho(fo, b, b + V((0, r * 1.8, -r * 1.4)), r * 0.38, PELE, sem=sem + 9)
    return fo


def asa(L, larg, sem):
    """A asa em folha: a nervura de casco no meio (ao longo de +z) e a membrana dos dois lados, simétrica em x."""
    a = O.no("asa")
    IA.tubo(a, [(0, 0, 0), (0, 0.02, L * 0.35), (0, 0.015, L * 0.7), (0, 0, L)], lambda u: 0.055 * (1.0 - u) + 0.008,
            PELE, casco(sem), n=12, lados=8, secao=(0.55, 1.0), ponta=True)
    t = bmesh.new()
    N, M = 12, 7
    grade = []
    for i in range(N):
        u = i / (N - 1)
        w = larg * math.sin(math.pi * min(1.0, u * 1.05)) ** 0.65 * (1.0 - 0.25 * u)
        grade.append([t.verts.new((w * (2.0 * j / (M - 1) - 1.0), 0.004 * math.sin(math.pi * u), L * u))
                      for j in range(M)])
    for i in range(N - 1):
        for j in range(M - 1):
            t.faces.new((grade[i][j], grade[i][j + 1], grade[i + 1][j + 1], grade[i + 1][j]))
    O.anexar(a, t, MEMB, IA.luz_fn)
    for s in (-1, 1):  # as nervuras escuras, simétricas
        for z0, z1, dx in ((0.12, 0.62, 0.75), (0.3, 0.85, 0.55), (0.06, 0.35, 0.9)):
            pts = [(0, 0.008, L * z0), (s * larg * dx * 0.7, 0.008, L * (z0 + z1) / 2), (s * larg * dx * 0.35, 0.008, L * z1)]
            IA.tubo(a, pts, lambda u: 0.011 * (1.0 - 0.6 * u), PELE, carne(sem + 5), n=6, lados=5, ponta=True)
    IA.espinho(a, (0, 0.03, 0.08), (0, 0.24, 0.02), 0.035, PELE, sem=sem + 7)
    return a


# ---------------------------------------------------------------- o canhão do cuspidor

def canhao(no_, pts, raios, sem, aneis=4, luz=ACIDO):
    """O cano que sai de trás e aponta por cima do corpo: o miolo de carne, os anéis do casco com o ácido aceso entre
    eles, a coroa de dentes de osso na boca e a boca acesa."""
    cs = O.catmull([V(p) for p in pts], 40)
    rr = [raios(i / (len(cs) - 1)) for i in range(len(cs))]
    O.tubo(no_, cs, rr, PELE, carne(sem), lados=14, tampa0=True, ponta=False)
    passo = (len(cs) - 6) / aneis
    for k in range(aneis):
        i0 = int(3 + k * passo)
        i1 = int(3 + (k + 1) * passo) - 2
        seg_pts = cs[i0:i1 + 1]
        O.tubo(no_, seg_pts, [r * (1.2 + 0.05 * (k % 2)) for r in rr[i0:i1 + 1]], PELE, casco(sem + k), lados=14,
               tampa0=True, smooth=True)
        if k + 1 < aneis:
            j = i1 + 1
            O.tubo(no_, cs[j - 1:j + 2], [r * 1.08 for r in rr[j - 1:j + 2]], luz, IA.luz_fn, lados=14)
        topo = seg_pts[len(seg_pts) // 2]
        tg = (seg_pts[-1] - seg_pts[0]).normalized()
        cima = (V((0, 1, 0)) - tg * tg.y).normalized()
        b = topo + cima * rr[i0] * 1.15
        IA.espinho(no_, b, b + cima * rr[i0] * 1.3 - tg * rr[i0] * 0.8, rr[i0] * 0.25, PELE, sem=sem + 20 + k, de=0.3)
    # a boca: a coroa de dentes e o fundo aceso
    p, tg = cs[-1], (cs[-1] - cs[-3]).normalized()
    _, nr, bn = O._quadros([cs[-3], cs[-2], cs[-1]])[-1]
    r = rr[-1]
    O.tubo(no_, [p - tg * r * 0.5, p, p + tg * r * 0.25], [r * 1.25, r * 1.45, r * 1.5], PELE, casco(sem + 9),
           lados=14, tampa0=False, ponta=False)
    O.bolha(no_, p - tg * r * 0.15, (r * 0.85, r * 0.85, r * 0.85), luz, IA.luz_fn, sub=2, ruido=0.0)
    for k in range(7):
        a = k * math.tau / 7
        d = nr * math.cos(a) + bn * math.sin(a)
        b = p + tg * r * 0.2 + d * r * 1.35
        IA.espinho(no_, b, b + tg * r * 0.9 + d * r * 0.35, r * 0.18, PELE, sem=sem + 30 + k, de=0.2)
    return cs[-1] + tg * r * 0.4


# ================================================================ as seis espécies

def miolo(no_, pts, raio, sec, sem):
    IA.tubo(no_, pts, raio, PELE, carne(sem), lados=16, secao=sec)


def barriga(no_, placas, sem):
    for i, (z0, z1, l0, a0, l1, a1, y) in enumerate(placas):
        placa(no_, z0, z1, l0, a0, l1, a1, y, sem + i, aba=0.0, arco=110.0, esp=0.03, baixo=True, borda=0.2,
              fn=IA.pinta(r=0.25, rn=0.3, g=0.15, gn=0.3, sem=sem + i))


# As pernas mais longas (relatório §265, a ideia da §258 sem trocar os corpos: "aumentar um pouco as pernas"; o
# rastejador e o corredor das folhas dele, §290 e §292, já nascem com as deles e saíram daqui): por
# espécie, (o comprimento da coxa e da canela, a abertura do pé para o lado e para a frente, a descida do pé). O
# quadril fica; o pé desce mais e o corpo sobe junto (a `altura`). O couraçado, de pernas curtas, ganha mais.
PERNAS_LONGAS = {"couracado": (1.55, 1.2, 1.9)}
_ESP_ATUAL = ""


def alongar(esq):
    """As pernas do esqueleto `esq` mais longas pela PERNAS_LONGAS da espécie em montagem (uma vez só)."""
    if esq.get("_longas") or _ESP_ATUAL not in PERNAS_LONGAS:
        return
    fl, fh, fv = PERNAS_LONGAS[_ESP_ATUAL]
    chao = []
    for p in esq["pernas"]:
        q, pe = V(p["quadril"]), V(p["pe"])
        d = pe - q
        novo = q + V((d.x * fh, d.y * fv, d.z * fh))
        p["pe"] = [round(c, 4) for c in novo]
        p["l1"] = round(p["l1"] * fl, 4)
        p["l2"] = round(p["l2"] * fl, 4)
        assert (novo - q).length < 0.98 * (p["l1"] + p["l2"]), (_ESP_ATUAL, p)
        chao.append(-novo.y)
    if not esq.get("voa"):
        esq["altura"] = round(max(chao), 4)
    esq["_longas"] = True


def patas(pc, esq, coxa_r, canela_r, dentes=5, espora=0.6, placa_ate=0.5):
    alongar(esq)
    for p in esq["pernas"]:
        k = p["par"]
        r0, r1 = coxa_r[k] if isinstance(coxa_r[0], (tuple, list)) else coxa_r
        pc["coxa_%d" % k] = coxa("coxa_%d" % k, p["l1"], r0, r1, 10 * k + 1, espora=espora,
                                 dentes=3 if dentes else 0)
        pc["canela_%d" % k] = canela("canela_%d" % k, p["l2"], canela_r if not isinstance(canela_r, (tuple, list))
                                     else canela_r[k], 10 * k + 5, dentes=dentes, placa_ate=placa_ate)


def boca(pc, esq, comp, grosso, sem, curva=1.0):
    pc["mandibula_e"] = mandibula("mandibula_e", 1, comp, grosso, sem, curva)
    pc["mandibula_d"] = mandibula("mandibula_d", -1, comp, grosso, sem + 1, curva)


def pivo(no_, p):
    bmesh.ops.translate(no_.bm, vec=-V(p), verts=no_.bm.verts)


def viseira(no_, pl, comp, larg, sem, desce=0.35):
    """Os dois chifres da frente da viseira, para a frente e para baixo (a cara fica no escuro entre eles)."""
    z0 = pl[0]
    lx, ly, yc = secao(pl, z0 - 0.04)
    for s_ in (-1, 1):
        b = V((s_ * lx * 0.8, yc + ly * 0.2, z0 - 0.04))
        IA.espinho(no_, b, b + V((s_ * 0.18, -desce, 1.0)).normalized() * comp, larg, PELE, sem=sem + s_, de=0.25)


# ---------------------------------------------------------------- o rastejador da folha dele (relatório §290, 3ª)
# Do conceito dele ("O RASTEJADOR (CONCEITO DE REVISÃO) • INFANTARIA OPERÁRIA"), refeito do zero na escala da folha:
# 2,25 m da ponta das pinças ao fim do casco, o alto do casco a 1,26 m, 2,2 m de pata a pata, três pares de patas
# (a correção dele: "sao 3 pares de patas e nao 4"). As medidas abaixo estão em metros do chão (`G`); o esqueleto
# fica em metros (a `escala` desfaz o TAMANHO de 1,44) e a origem do tórax a H0 do chão.
H0 = 0.6
R_T = R(108.0)  # até onde o casco desce pelo flanco (do alto, 0, à beira de baixo)
R_INC = 0.1  # o pé de cada costura do casco vem para a frente (as frestas em diagonal no flanco)
R_CABECA = 0.13  # a cabeça nasce com o focinho baixo: o jogo a ergue 0,12 rad no descanso (o Blender, 0,15)
R_ABDOME = 0.07  # e o abdome, 0,06 (o Blender, 0,08)
# as costuras do casco, da frente para trás (as três primeiras chapas são do tórax; as outras, do abdome)
R_CORTES = [0.55, 0.27, -0.06, -0.34, -0.59, -0.86, -1.07]
# o casco: (z, meia largura, o alto, o centro), tudo do chão
R_W = curva([(0.55, 0.37), (0.27, 0.44), (-0.06, 0.47), (-0.34, 0.47), (-0.59, 0.44), (-0.86, 0.36), (-1.07, 0.2)])
R_TOPO = curva([(0.62, 0.93), (0.27, 1.07), (-0.06, 1.17), (-0.34, 1.14), (-0.59, 1.05), (-0.86, 0.9), (-1.07, 0.66)])
R_CENTRO = curva([(0.55, 0.72), (-0.59, 0.72), (-0.86, 0.68), (-1.07, 0.58)])
# a barriga (a 2ª volta dele: "a parte de baixo do corpo do inseto poderia nao ser tão reto"): o fundo em arco, mais
# baixo no meio, a meia largura e o alto do miolo (escondido no casco)
R_V_FUNDO = curva([(0.5, 0.47), (0.25, 0.41), (-0.1, 0.365), (-0.5, 0.375), (-0.8, 0.44), (-1.04, 0.54)])
R_V_LARG = curva([(0.5, 0.3), (0.2, 0.35), (-0.3, 0.36), (-0.7, 0.3), (-1.04, 0.14)])
R_V_TOPO = curva([(0.5, 0.84), (-0.6, 0.84), (-1.04, 0.62)])
# as patas: (o quadril, onde a garra pisa, a coxa, a canela, para onde o joelho dobra). A 2ª volta dele: "a pata
# entrar no corpo quando ele anda". O quadril fica fora e abaixo da beira do casco, na ponta da junta que sai do
# corpo; e a coxa é quase do tamanho da canela: no jogo ele corre a 9,5 m/s e ergue o pé até 0,39 m, e com a coxa
# curta a conta da pata (l1² + d² < l2², d do quadril ao pé) virava o joelho para dentro do casco no meio do passo.
R_PATAS = (((0.56, 0.45, 0.3), (1.08, 0.0, 0.68), 0.76, 0.92, (0.5, 1.0, 0.15)),
           ((0.6, 0.45, -0.04), (1.16, 0.0, -0.3), 0.78, 0.94, (0.5, 1.0, 0.0)),
           ((0.57, 0.45, -0.38), (1.06, 0.0, -0.98), 0.8, 0.94, (0.5, 1.0, -0.2)))


def G(x, h, z):
    """O ponto a `h` metros do chão, no espaço do tórax."""
    return V((x, h - H0, z))


def casco_r(sem, topo=0.3, g=0.24):
    """O casco dele, mais claro que o das outras (a queixa dele: "a textura muito escura e esconde um pouco os
    detalhes"): a pedra gasta do desenho, com mais da poeira do bioma em manchas e nas faces de cima."""
    return IA.pinta(r=0.92, rn=0.12, g=g, gn=0.38, topo=topo, sem=sem, esc=1.5)


def carne_r(sem, g=0.16):
    """A carne dele: o castanho avermelhado da cara e da barriga do desenho, entre a carne e o casco."""
    return IA.pinta(r=0.5, rn=0.22, g=g, gn=0.2, sem=sem, esc=2.4)


def osso_r(a, b, a0=0.85, sem=0):
    return IA.ponta_fn(a, b, a0=a0, a1=1.0, de=0.0, r=0.5, rn=0.2, sem=sem)


def folha1(no_, grade, mat, fn, fora, smooth=False):
    """A grade de pontos numa face só (sem espessura), virada para `fora` (o vetor, ou a função do centro da face)."""
    t = bmesh.new()
    vs = [[t.verts.new(V(p)) for p in linha] for linha in grade]
    for i in range(len(vs) - 1):
        for j in range(len(vs[0]) - 1):
            t.faces.new((vs[i][j], vs[i + 1][j], vs[i + 1][j + 1], vs[i][j + 1]))
    t.normal_update()
    for f in t.faces:
        d = fora(f.calc_center_median()) if callable(fora) else fora
        if f.normal.dot(d) < 0.0:
            f.normal_flip()
    O.anexar(no_, t, mat, fn, smooth)


def leque(no_, pts, centro, mat, fn, fora):
    """A tampa em leque: dos pontos `pts` (em fila) ao `centro`."""
    t = bmesh.new()
    c = t.verts.new(V(centro))
    vs = [t.verts.new(V(p)) for p in pts]
    for a, b in zip(vs, vs[1:]):
        t.faces.new((a, b, c))
    t.normal_update()
    for f in t.faces:
        if f.normal.dot(fora) < 0.0:
            f.normal_flip()
    O.anexar(no_, t, mat, fn, False)


def casco_pt(z, th, sobe=0.0):
    """O ponto do casco em z, a `th` do alto (radianos), `sobe` metros para fora. De frente o domo é em ogiva: a
    crista no alto, os ombros caídos e o flanco quase a prumo, que entra por baixo."""
    w, yc = R_W(z), R_CENTRO(z)
    cr = 0.05
    alto = max(0.04, R_TOPO(z) - yc - cr)
    sx, sy = math.sin(th), math.cos(th)
    e = 2.0 / 1.75
    ax = math.copysign(abs(sx) ** e, sx)
    ay = math.copysign(abs(sy) ** e, sy)
    p = V((w * ax, yc - H0 + alto * ay + cr * math.exp(-(th / 0.22) ** 2), z))
    if sobe:
        p += (p - V((0.0, yc - H0, z))).normalized() * sobe
    return p


def chapa_r(no_, za, zb, sem, degrau, primeira=False, ultima=False, luz=None, m=11):
    """Uma chapa do casco, de `za` (a frente) a `zb`: a beira de trás levanta `degrau` (mais no alto: o serrote do
    lombo de lado) e passa por cima da chapa seguinte, como telha; a da frente entra por baixo da anterior. `luz`:
    a faixa (de 0 no alto a 1 na beira de baixo) da brasa que vaza debaixo da beira levantada."""
    sobre = 0.06
    zf = za + (0.0 if primeira else 0.04)
    zt = zb - (0.0 if ultima else sobre)
    off = V((sem * 1.7, sem * 3.3, 0.0))

    def zi(z, th):
        return z + R_INC * (1.0 - math.cos(th))

    def kf(th):
        return 0.5 + 0.5 * max(0.0, math.cos(th)) ** 2
    grade = []
    us = (0.0, 0.4, 0.75, 1.0)
    for u in us:
        z = zf + (zt - zf) * u
        linha = []
        for c in range(m):
            th = -R_T + 2.0 * R_T * c / (m - 1)
            lev = 0.0 if ultima else degrau * kf(th) * max(0.0, (u - 0.2) / 0.8) ** 2
            q = casco_pt(zi(z, th), th, lev)
            if 0 < c < m - 1 and 0.0 < u:
                q += (q - V((0.0, R_CENTRO(z) - H0, q.z))).normalized() * 0.016 * noise.noise(q * 2.3 + off)
            linha.append(q)
        grade.append(linha)
    base = casco_r(sem, topo=0.2, g=0.16 + 0.06 * ((sem * 7) % 3 - 1))

    def fn(co, nr):
        # (cada chapa lida sozinha: mais escura na frente, onde entra debaixo da vizinha, e gasta na beira de trás)
        c = base(co, nr)
        th = math.atan2(abs(co.x) / max(0.05, R_W(co.z)), max(-0.3, (co.y - R_CENTRO(co.z) + H0) / 0.4))
        u = IA.limite((zf - (co.z - R_INC * (1.0 - math.cos(th)))) / (zf - zt))
        return (c[0] - 0.3 * (1.0 - O.suave(0.0, 0.3, u)), IA.limite(c[1] - 0.14 * (1.0 - O.suave(0.0, 0.35, u))
                                                                   + 0.3 * O.suave(0.72, 1.0, u)), c[2], c[3])
    IA.casca(no_, grade, lambda z: R_CENTRO(z) - H0, 0.045, PELE, fn, borda=0.22, smooth=False, liso_dentro=True)
    if luz:
        for lado in (-1, 1):
            g = [[], []]
            for c in range(6):
                v = luz[0] + (luz[1] - luz[0]) * c / 5.0
                th = lado * R_T * v
                # (no flanco a brasa passa da beira: de lado, a fresta acesa em diagonal; no alto fica debaixo dela)
                passa = 0.045 * O.suave(0.3, 0.55, v) * (0.6 + 0.4 * (c % 2))
                g[0].append(casco_pt(zi(zb + 0.035, th), th, 0.006))
                g[1].append(casco_pt(zi(zb - sobre * 0.9 - passa, th), th, 0.006))
            folha1(no_, g, BRASA, IA.luz_fn, lambda p: V((p.x, p.y + 0.1, -0.2)))
    return grade


def ventre_r(no_, cortes, sem, lados=10):
    """A barriga em gomos: de corte em corte, cada gomo estufa para baixo e para os lados e aperta na costura; o
    fundo segue o arco do R_V_FUNDO (mais baixo no meio do corpo, subindo para a cabeça e para o rabo)."""
    def anel(z, k):
        topo, fundo, w = R_V_TOPO(z), R_V_FUNDO(z), R_V_LARG(z)
        c, rv = 0.5 * (topo + fundo), 0.5 * (topo - fundo)
        pts = []
        for j in range(lados):
            a = math.tau * (j + 0.5) / lados
            sx, sy = math.sin(a), math.cos(a)
            kk = k if sy < 0.3 else 1.0
            pts.append(G(w * kk * math.copysign(abs(sx) ** 0.8, sx), c + rv * (1.0 if sy > 0 else kk) * sy, z))
        return pts
    aneis = []
    for za, zb in zip(cortes, cortes[1:]):
        aneis += [anel(za + (zb - za) * u, k) for u, k in ((0.0, 0.84), (0.28, 1.0), (0.72, 1.0))]
    aneis.append(anel(cortes[-1], 0.84))
    base = carne_r(sem, g=0.22)

    def fn(co, nr):
        c = base(co, nr)
        prega = 1.0 - O.suave(0.0, 0.05, min(abs(co.z - z) for z in cortes))
        baixo = O.suave(0.0, -0.12, co.y - (0.5 * (R_V_TOPO(co.z) + R_V_FUNDO(co.z)) - H0))
        return (IA.limite(c[0] - 0.3 * prega + 0.12 * baixo), IA.limite(c[1] + 0.14 * baixo - 0.1 * prega), c[2], c[3])
    O.aneis(no_, aneis, PELE, fn, smooth=True)


def junta_r(no_, q, sem):
    """A junta do quadril: o toco curto que sai do corpo por baixo da beira do casco até o quadril `q` (do chão), dos
    dois lados; a coxa gira na ponta dele, fora do casco."""
    for s_ in (1, -1):
        pts = [G(s_ * (q[0] - 0.27), q[1] + 0.06, q[2]), G(s_ * (q[0] - 0.11), q[1] + 0.025, q[2]), G(s_ * q[0], q[1], q[2])]
        IA.tubo(no_, pts, lambda u: 0.1 - 0.035 * u + 0.022 * O.suave(0.6, 1.0, u), PELE,
                casco_r(sem, topo=0.1, g=0.06), n=5, lados=6, secao=(0.9, 1.0), smooth=False)


def anel_r(no_, z, r, larg=0.02, sec=(1.0, 1.0), y=0.0):
    """O anel de brasa da junta, em volta do eixo z da peça (a luz entre dois gomos da pata)."""
    IA.tubo(no_, [(0.0, y, z - larg), (0.0, y, z + larg)], r, BRASA, IA.luz_fn, n=2, lados=6, secao=sec)


def coxa_r(nome, L, sem):
    """A coxa: do quadril, debaixo da beira do casco, ao joelho alto; o gomo escuro de quinas, a placa por cima e a
    brasa nas duas juntas."""
    co = O.no(nome)
    sg = IA.segmento(co, L, 0.07, 0.058, PELE, casco_r(sem, topo=0.1, g=0.04), arco=0.05, bojo=0.25, lados=6,
                     secao=(1.1, 0.9), n=5, smooth=False)
    sc = sg.secao
    IA.placa(co, 0.07, L * 0.86, 0.085 * sc[1], 0.085 * sc[0], 0.07 * sc[1], 0.07 * sc[0], sg.y, PELE,
             casco_r(sem + 1, topo=0.15, g=0.1), arco=200.0, esp=0.02, n=3, m=5, aba=0.012, sem=sem, borda=0.2, smooth=False)
    anel_r(co, 0.03, 0.074, sec=(1.1, 0.9))
    anel_r(co, L - 0.03, 0.068, sec=(1.1, 0.9))
    return co


def canela_r(nome, L, sem, junta=0.56, dobra=0.05):
    """A canela: a caneleira larga de quinas, com a ponta que sobe acima do joelho, até a junta acesa; dali, a garra
    longa de osso até o chão."""
    ca = O.no(nome)
    Lc = L * junta
    sg = IA.segmento(ca, Lc, 0.078, 0.05, PELE, casco_r(sem, topo=0.1, g=0.06), arco=0.03, bojo=0.2, lados=6,
                     secao=(1.0, 1.12), n=5, smooth=False)
    sc = sg.secao
    IA.placa(ca, -0.03, Lc * 0.9, 0.088 * sc[1], 0.092 * sc[0], 0.054 * sc[1], 0.056 * sc[0], sg.y, PELE,
             casco_r(sem + 3, topo=0.15, g=0.12), arco=150.0, esp=0.024, n=3, m=5, aba=0.0, sem=sem, borda=0.22,
             smooth=False)
    a, b = V((0.0, 0.05, 0.12)), V((0.0, 0.095, -0.1))  # a ponta da caneleira, acima do joelho
    O.lamina(ca, a, b, 0.066, 0.045, PELE, casco_r(sem + 4, topo=0.15, g=0.2), lados=4, sem=sem, torto=0.1)
    anel_r(ca, Lc + 0.012, 0.05, larg=0.018)
    for v in ca.bm.verts:  # (a canela abre para fora até a junta; a garra volta e desce quase a prumo)
        v.co.y += dobra * max(-0.3, min(1.0, v.co.z / Lc))
    zg = L - Lc
    pts = [(0.0, dobra, Lc), (0.0, dobra * 0.75, Lc + zg * 0.35), (0.0, dobra * 0.3, Lc + zg * 0.72), (0.0, -0.02, L)]
    IA.tubo(ca, pts, lambda u: 0.047 * (1.0 - u) ** 0.7 + 0.004, PELE, osso_r(pts[0], pts[-1], 0.88, sem), n=7,
            lados=6, secao=(1.0, 0.72), ponta=True, smooth=False)
    return ca


def pinca_r(nome, s, sem):
    """A pinça de osso: a lâmina chata que sai do canto da boca para fora e para a frente e volta para dentro (de
    frente, um C; de lado, aponta para a frente e para baixo), com a serra no gume de dentro (os dentes são o
    próprio gume, em zigue-zague)."""
    m = O.no(nome)
    pts = [V((0.0, 0.0, 0.0)), V((s * 0.15, -0.02, 0.1)), V((s * 0.27, -0.08, 0.24)), V((s * 0.22, -0.16, 0.38)),
           V((s * 0.02, -0.23, 0.47))]
    n = 13
    cs = O.catmull(pts, n)
    meio = V((s * 0.03, -0.02, 0.26))  # (o centro do C: o gume de dentro olha para ele, e um pouco para cima)
    aneis = []
    for i, p in enumerate(cs):
        u = i / (n - 1.0)
        d = (cs[min(n - 1, i + 1)] - cs[max(0, i - 1)]).normalized()
        den = (meio - p).normalized() + V((0.0, 0.85, 0.0))
        den = (den - d * den.dot(d)).normalized()
        lado = d.cross(den).normalized()
        w = 0.07 * (1.0 - u ** 1.6) + 0.006
        dente = 1.0 + (1.25 if i in (4, 6, 8, 10) else 0.0) * (1.0 - 0.3 * u)
        g = 0.058 * (1.0 - u ** 1.3) + 0.005
        aneis.append([p + den * w * dente, p + lado * g - den * w * 0.1, p - den * w * 0.75, p - lado * g - den * w * 0.1])
    aneis.append([cs[-1] + (cs[-1] - cs[-2]).normalized() * 0.035 + q * 0.0 for q in (V(), V(), V(), V())])
    O.aneis(m, aneis, PELE, osso_r(pts[0], pts[-1], 0.72, sem), smooth=False)
    IA.placa(m, -0.03, 0.1, 0.075, 0.09, 0.065, 0.08, lambda z: 0.0, PELE, carne_r(sem, g=0.25), arco=300.0,
             esp=0.014, n=2, m=6, gira=s * 35.0, borda=0.15, smooth=False)
    m.bm.transform(Matrix.Rotation(R_CABECA, 4, "X"))
    return m


def cabeca_r(pivo_):
    """A cabeça: a cunha blindada que sai para a frente de baixo da beira do casco. Por cima, o capuz em três chapas
    de quinas (de frente, o escudo em V: largo atrás, no alto, e fechando no focinho, embaixo); por baixo, a carne
    avermelhada, com a boca e as presas em gancho."""
    c = O.no("cabeca")

    def pt(t, k, lev=0.0):
        """O capuz: `t` de trás (0) ao focinho (1); `k` da beira esquerda (−2) à crista (0) e à direita (2)."""
        zc, hc = 0.47 + 0.47 * t, 0.875 - 0.315 * t ** 1.2
        w = 0.31 * (1.0 - t) ** 0.85 + 0.04
        hb = 0.64 - 0.11 * t
        a = abs(k) / 2.0
        p = G(math.copysign(w * a ** 0.75, k), hc + (hb - hc) * a ** 1.35, zc - 0.1 * (1.0 - t) * a ** 1.5)
        return p + V((0.0, 0.7, 0.7)) * lev

    for i, (ta, tb) in enumerate(((0.0, 0.42), (0.36, 0.76), (0.7, 1.0))):
        ult = i == 2
        grade = [[pt(ta + (tb - ta) * u, k, lv) for k in (-2, -1, 0, 1, 2)]
                 for u, lv in ((0.0, 0.0), (0.55, 0.008), (1.0, 0.0 if ult else 0.03))]
        IA.casca(c, grade, lambda z: 0.52 - H0, 0.04, PELE, casco_r(90 + i, topo=0.2, g=0.2), borda=0.25, smooth=False,
                 liso_dentro=True)
    # a carne debaixo do capuz, até a boca
    IA.tubo(c, [G(0, 0.57, 0.41), G(0, 0.52, 0.62), G(0, 0.455, 0.87)], lambda u: 0.25 - 0.115 * u, PELE, carne_r(70),
            n=5, lados=8, secao=(0.72, 1.18), smooth=False)
    boca_c = G(0.0, 0.45, 0.876)
    anel_boca = [boca_c + V((0.105 * math.cos(a), 0.07 * math.sin(a), 0.0)) for a in
                 (k * math.tau / 8.0 for k in range(9))]
    leque(c, anel_boca, boca_c - V((0.0, 0.0, 0.03)), PELE, IA.pinta(r=0.0, g=0.0), V((0.0, 0.0, 1.0)))
    for k in range(4):  # as presas de cima
        x = (k - 1.5) * 0.046
        q = G(x, 0.505, 0.875)
        tp = q + V((0.0, -0.07 + 0.012 * abs(k - 1.5), 0.03))
        IA.espinho(c, q, tp, 0.017, PELE, fn=osso_r(q, tp, 0.9), lados=4, sem=71 + k)
    for k in range(3):  # as de baixo
        q = G((k - 1) * 0.05, 0.395, 0.87)
        tp = q + V((0.0, 0.055, 0.03))
        IA.espinho(c, q, tp, 0.015, PELE, fn=osso_r(q, tp, 0.9), lados=4, sem=76 + k)
    for s_ in (-1, 1):  # as duas grandes do canto, em gancho
        pts = [G(s_ * 0.11, 0.5, 0.86), G(s_ * 0.118, 0.44, 0.905), G(s_ * 0.105, 0.365, 0.9)]
        IA.tubo(c, pts, lambda u: 0.024 * (1.0 - u) ** 0.8 + 0.003, PELE, osso_r(pts[0], pts[-1], 0.9, 80 + s_), n=5,
                lados=5, ponta=True, smooth=False)
    pivo(c, pivo_)
    c.bm.transform(Matrix.Rotation(R_CABECA, 4, "X"))
    return c


def rastejador():
    cab_p = G(0.0, 0.66, 0.46)
    abd_p = G(0.0, 0.72, -0.36)
    rc = Matrix.Rotation(R_CABECA, 3, "X")
    esq = {"escala": round(1.0 / 1.44, 4), "altura": H0, "raio": 0.58, "voa": False,
           "cabeca": [round(v, 4) for v in cab_p], "abdomen": [round(v, 4) for v in abd_p],
           "mandibulas": [[round(v, 4) for v in cab_p + rc @ (G(s_ * 0.17, 0.455, 0.7) - cab_p)] for s_ in (1, -1)],
           "pernas": []}
    # as patas pelo desenho: o quadril na ponta da junta, o joelho alto e onde a garra pisa (de lado, as três garras
    # de perto pisam em z = 0,6, −0,3 e −0,95 m; de frente, a do meio é a mais aberta)
    for k, (q, pe, l1, l2, dobra) in enumerate(R_PATAS):
        q, pe = G(*q), G(*pe)
        j, polo = I.ik(q, pe, l1, l2, V(dobra))
        print("  pata %d: o joelho a (%.2f, %.2f, %.2f) do chão" % (k, j.x, j.y + H0, j.z))
        esq["pernas"].append({"par": k, "quadril": [round(v, 4) for v in q], "l1": l1, "l2": l2,
                              "pe": [round(v, 4) for v in pe], "polo": [round(v, 4) for v in polo.normalized()]})
    pc = {}
    m = 11
    # ---- o tórax: as três chapas da frente, a parede da frente com o chevron de brasa, o miolo e a barriga
    t = O.no("torax")
    ventre_r(t, [0.5, 0.3, 0.08, -0.16, -0.42], 1)
    for k, pata in enumerate(R_PATAS):
        junta_r(t, pata[0], 30 + k)
    for i in range(3):
        g0 = chapa_r(t, R_CORTES[i], R_CORTES[i + 1], 1 + i, 0.095, primeira=i == 0,
                     luz=(0.3, 0.62) if i == 2 else None, m=m)
        if i == 0:
            beira = g0[0]
    arco, brasa_b, fundo = [], [], []
    for c_ in range(m):  # a parede da frente: da beira da primeira chapa ao chevron, acima da cabeça
        s_ = -1.0 + 2.0 * c_ / (m - 1)
        x = 0.37 * math.copysign(abs(s_) ** 0.8, s_)
        f = abs(x) / 0.35  # (o chevron segue a beira de trás do capuz da cabeça, logo acima dela)
        hbr = 0.89 - 0.235 * f ** 1.35
        arco.append(G(x, hbr + 0.075 - 0.02 * f, 0.5))
        brasa_b.append(G(x * 0.97, hbr, 0.462))
        fundo.append(G(x * 0.8, 0.5, 0.4))
    folha1(t, [beira, arco], PELE, casco_r(9, g=0.26), V((0.0, 0.2, 1.0)))
    folha1(t, [[p + V((0.0, 0.0, -0.012)) for p in arco], brasa_b], BRASA, IA.luz_fn, V((0.0, 0.0, 1.0)))
    folha1(t, [brasa_b, fundo], PELE, IA.pinta(r=0.2, g=0.0), V((0.0, 0.0, 1.0)))
    pc["torax"] = t
    # ---- o abdome: as três chapas de trás (de costas, os arcos de brasa debaixo das beiras), o fundo e o bico de osso
    ab = O.no("abdomen")
    ventre_r(ab, [-0.32, -0.54, -0.74, -0.92, -1.04], 2)
    for i in range(3, 6):
        g0 = chapa_r(ab, R_CORTES[i], R_CORTES[i + 1], 1 + i, 0.085, ultima=i == 5,
                     luz=(0.0, 0.9) if i < 5 else None, m=m)
    leque(ab, g0[-1], G(0.0, 0.57, -1.1), PELE, casco_r(8), V((0.0, 0.0, -1.0)))
    a_, b_ = G(0.0, 0.5, -0.96), G(0.0, 0.44, -1.15)  # o bico de osso de trás (de costas, o V claro embaixo)
    O.lamina(ab, a_, b_, 0.065, 0.15, PELE, osso_r(a_, b_, 0.8, 61), lados=4, sem=61, torto=0.1)
    pivo(ab, abd_p)
    ab.bm.transform(Matrix.Rotation(-R_ABDOME, 4, "X"))
    pc["abdomen"] = ab
    pc["cabeca"] = cabeca_r(cab_p)
    pc["mandibula_e"] = pinca_r("mandibula_e", 1, 85)
    pc["mandibula_d"] = pinca_r("mandibula_d", -1, 86)
    for p in esq["pernas"]:
        k = p["par"]
        pc["coxa_%d" % k] = coxa_r("coxa_%d" % k, p["l1"], 10 * k + 1)
        pc["canela_%d" % k] = canela_r("canela_%d" % k, p["l2"], 10 * k + 5)
    return pc, esq


# ---------------------------------------------------------------- o corredor da folha dele (relatório §292)
# Do conceito dele ("O CORREDOR (CONCEITO DE REVISÃO) • GUERREIRO DA COLÔNIA"), refeito do zero na escala da folha
# (270 px por metro): 2,55 m da ponta das presas ao fim do rabo, 2,66 m até a ponta do espinho mais alto, 2,1 m de
# pata a pata, a barriga a 1,2 m. Dois pares de patas em zigue-zague (o toco que desce do corpo até a junta baixa é
# do tórax; a coxa sobe dali ao joelho alto; a canela e a garra descem ao chão) e um par de foices. As medidas estão
# em metros do chão (`GC`); o esqueleto fica em metros (a `escala` desfaz o TAMANHO de 1,22) e a origem do tórax a HC.
HC = 1.62
CR_CABECA = 0.13  # a cabeça nasce com o focinho baixo: o jogo a ergue 0,12 rad no descanso (o Blender, 0,15)
CR_ABDOME = 0.07  # e o abdome, 0,06 (o Blender, 0,08)
CR_BOCA = 0.18  # as presas nascem fechadas: o jogo as abre 0,15 rad no descanso (o Blender, 0,18)
# o miolo do tórax: (z, o alto, o fundo, a meia largura). Estreito e alto, com a quilha no peito
CR_MIOLO = ((0.8, 2.0, 1.8, 0.11), (0.7, 2.08, 1.76, 0.17), (0.56, 2.16, 1.68, 0.23), (0.42, 2.2, 1.52, 0.27),
            (0.26, 2.2, 1.3, 0.285), (0.08, 2.12, 1.2, 0.28), (-0.06, 1.96, 1.26, 0.26), (-0.2, 1.76, 1.38, 0.2))
CR_FORMA = ((0.0, 1.0), (0.6, 0.82), (1.0, 0.3), (0.9, -0.25), (0.48, -0.78), (0.0, -1.0))
CR_MT = curva([(z, a) for z, a, f, w in CR_MIOLO])
CR_MF = curva([(z, f) for z, a, f, w in CR_MIOLO])
CR_MW = curva([(z, w) for z, a, f, w in CR_MIOLO])
# o casco do lombo: o alto, a meia largura (no ombro) e o centro; e a seção em facetas (do alto à beira de baixo)
CR_TOPO = curva([(0.74, 2.2), (0.5, 2.29), (0.3, 2.28), (0.1, 2.18), (-0.03, 2.0), (-0.16, 1.8)])
CR_W = curva([(0.74, 0.2), (0.5, 0.3), (0.3, 0.34), (0.1, 0.33), (-0.05, 0.28), (-0.16, 0.24)])
CR_CENTRO = curva([(0.74, 1.95), (0.3, 1.95), (0.1, 1.9), (-0.05, 1.76), (-0.16, 1.66)])
CR_DF = ((0.0, 1.0), (0.45, 0.74), (0.86, 0.36), (1.0, 0.0), (0.92, -0.32))
# o abdome: o alto, o fundo e a meia largura; a cunha que sobe para trás
CR_AT = curva([(-0.08, 1.74), (-0.2, 1.72), (-0.45, 1.78), (-0.62, 1.82), (-0.81, 1.84), (-0.95, 1.8)])
CR_AF = curva([(-0.08, 1.38), (-0.2, 1.36), (-0.4, 1.34), (-0.62, 1.4), (-0.8, 1.5), (-0.95, 1.68)])
CR_AW = curva([(-0.08, 0.2), (-0.25, 0.25), (-0.5, 0.23), (-0.75, 0.16), (-0.95, 0.06)])
# as patas: (a junta baixa, na ponta do toco do tórax; onde a garra pisa; a coxa; a canela; para onde o joelho dobra).
# A coxa é mais longa que a do desenho (0,65 m): com ela curta, a conta da pata virava o joelho para dentro do corpo
# com o pé erguido (a lição do rastejador), e a pata não alcançava o passo da corrida (o pé vai 1,1 m à frente).
CR_PATAS = (((0.36, 1.0, 0.12), (1.0, 0.0, 0.88), 0.74, 1.44, (0.28, 1.0, 0.1)),
            ((0.36, 1.0, -0.24), (0.95, 0.0, -0.98), 0.74, 1.44, (0.28, 1.0, -0.2)))
# as foices: o ombro (a ponta do toco do tórax), o braço, a lâmina, o cotovelo e a ponta em guarda, e as pontas
# erguida e no golpe. Em guarda a lâmina pende à frente do peito, por dentro das patas (por fora, como de frente no
# desenho, a canela da frente passava por ela a cada passo)
CR_OMBRO = (0.4, 1.74, 0.5)
CR_BRACO = 0.46
CR_FOICE = 0.95
CR_COTOVELO = (0.63, 1.55, 0.86)
CR_GUARDA = (0.57, 0.74, 1.1)
CR_ERGUIDA = (0.95, 2.6, 1.35)
CR_GOLPE = (0.7, 1.0, 1.5)


def GC(x, h, z):
    """O ponto a `h` metros do chão, no espaço do tórax do corredor."""
    return V((x, h - HC, z))


def cr_espinho(no_, a, b, larg, sem=0, fn=None, lados=4, dobra=0.0, esp=None):
    """O espinho barato de osso: a base, o meio e o bico; `dobra`: o meio sai do eixo para cima (o sabre)."""
    a, b = V(a), V(b)
    eixo = b - a
    z = eixo.normalized()
    x = z.cross(V((0.0, 1.0, 0.0)) if abs(z.y) < 0.9 else V((0.0, 0.0, 1.0))).normalized()
    y = x.cross(z)
    esp = esp or larg
    t = bmesh.new()
    aneis = []
    for f, r, sai in ((0.0, 1.0, 0.0), (0.5, 0.62, dobra)):
        c = a + eixo * f + y * sai * eixo.length
        aneis.append([t.verts.new(c + x * math.cos(k * math.tau / lados + 0.785) * larg * r
                                  + y * math.sin(k * math.tau / lados + 0.785) * esp * r) for k in range(lados)])
    bico = t.verts.new(b)
    for k in range(lados):
        k2 = (k + 1) % lados
        t.faces.new((aneis[0][k], aneis[0][k2], aneis[1][k2], aneis[1][k]))
        t.faces.new((aneis[1][k], aneis[1][k2], bico))
    t.faces.new(list(reversed(aneis[0])))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    O.anexar(no_, t, PELE, fn or osso_r(a, b, 0.82, sem), False)


def cr_brasa(no_, a, b, r, sec=(1.0, 1.0), cima=(0.0, 1.0, 0.0)):
    """O anel de brasa em volta do eixo de `a` a `b` (a luz entre dois gomos)."""
    IA.tubo(no_, [a, b], r, BRASA, IA.luz_fn, n=2, lados=6, secao=sec, cima=cima)


def cr_anel(z, topo, fundo, w):
    c, rv = 0.5 * (topo + fundo), 0.5 * (topo - fundo)
    meio = [GC(w * fx, c + rv * fy, z) for fx, fy in CR_FORMA]
    return meio + [V((-p.x, p.y, p.z)) for p in reversed(meio[1:-1])]


def cr_peito(z, a, sobe=0.0):
    """O peito em z: `a` de um flanco (−1) à quilha (0) e ao outro flanco (1), `sobe` metros para fora."""
    tab = ((0.0, 0.0, -1.0), (0.45, 0.48, -0.78), (0.8, 0.9, -0.25), (1.0, 1.0, 0.2))
    c, rv = 0.5 * (CR_MT(z) + CR_MF(z)), 0.5 * (CR_MT(z) - CR_MF(z))
    aa = min(1.0, abs(a))
    fx, fy = tab[-1][1], tab[-1][2]
    for (a0, x0, y0), (a1, x1, y1) in zip(tab, tab[1:]):
        if aa <= a1:
            u = (aa - a0) / (a1 - a0)
            fx, fy = x0 + (x1 - x0) * u, y0 + (y1 - y0) * u
            break
    p = GC(math.copysign(CR_MW(z) * fx, a), c + rv * fy, z)
    if sobe:
        p += (p - GC(0.0, c, z)).normalized() * sobe
    return p


def cr_dorso(z, k, sobe=0.0):
    """O casco do lombo em z: `k` da beira esquerda (−4) à crista (0) e à beira direita (4), em facetas."""
    w, yc = CR_W(z), CR_CENTRO(z)
    alto = CR_TOPO(z) - yc
    a = min(4.0, abs(k))
    i = min(3, int(a))
    f = a - i
    fx = CR_DF[i][0] + (CR_DF[i + 1][0] - CR_DF[i][0]) * f
    fy = CR_DF[i][1] + (CR_DF[i + 1][1] - CR_DF[i][1]) * f
    p = GC(math.copysign(w * fx, k), yc + alto * fy, z)
    if sobe:
        p += (p - GC(0.0, yc - 0.1, z)).normalized() * sobe
    return p


CR_ZIG = (-0.05, 0.0, 0.03, -0.02, 0.035)  # a beira de trás de cada chapa em zigue-zague (as telhas de lado)


def cr_chapa(no_, za, zb, sem, degrau, primeira=False, ultima=False, luz=True):
    """Uma chapa do lombo, de `za` (a frente) a `zb`: a beira de trás levanta `degrau` e passa por cima da seguinte,
    como telha, com a ponta no alto; a brasa vaza debaixo dela nos flancos."""
    zf = za + (0.0 if primeira else 0.03)
    zt = zb - (0.0 if ultima else 0.05)
    off = V((sem * 1.7, sem * 3.3, 0.0))

    def ponto(u, k, mais=0.0):
        fy = CR_DF[min(4, abs(k))][1]
        z = zf + (zt - zf) * u + CR_ZIG[abs(k)] * (0.4 + 0.6 * u)
        lev = 0.0 if ultima else degrau * (0.45 + 0.55 * max(0.0, fy)) * u * u
        if k == 0:
            lev += 0.03 * u * u
        q = cr_dorso(z, k, lev + mais)
        if 0 < abs(k) < 4 and u > 0.0:
            q += V((q.x, 0.4, 0.0)).normalized() * 0.014 * noise.noise(q * 2.3 + off)
        return q
    grade = [[ponto(u, k) for k in range(-4, 5)] for u in (0.0, 0.55, 1.0)]
    base = casco_r(sem, topo=0.2, g=0.15 + 0.05 * ((sem * 7) % 3 - 1))

    def fn(co, nr):
        c = base(co, nr)
        u = IA.limite((zf - co.z) / (zf - zt))
        return (c[0] - 0.3 * (1.0 - O.suave(0.0, 0.3, u)), IA.limite(c[1] - 0.12 * (1.0 - O.suave(0.0, 0.35, u))
                                                                   + 0.28 * O.suave(0.7, 1.0, u)), c[2], c[3])
    IA.casca(no_, grade, lambda z: CR_CENTRO(z) - HC, 0.04, PELE, fn, borda=0.22, smooth=False, liso_dentro=True)
    if luz and not ultima:
        for lado in (-1, 1):
            g = [[], []]
            for k in (1, 2, 3, 4):
                zk = zb + CR_ZIG[k]
                g[0].append(cr_dorso(zk + 0.03, lado * k, 0.007))
                g[1].append(cr_dorso(zk - 0.05 - 0.035, lado * k, 0.007))
            folha1(no_, g, BRASA, IA.luz_fn, lambda p: V((p.x, 0.2, -0.3)))
    return grade


def cr_abd(z, th, sobe=0.0):
    """O abdome em z, a `th` do alto (radianos; π é a quilha), `sobe` metros para fora."""
    c, rv = 0.5 * (CR_AT(z) + CR_AF(z)), 0.5 * (CR_AT(z) - CR_AF(z))
    s_ = math.sin(th)
    p = GC(CR_AW(z) * math.copysign(abs(s_) ** 0.7, s_), c + rv * math.cos(th), z)
    if sobe:
        p += (p - GC(0.0, c, z)).normalized() * sobe
    return p


def coxa_c(nome, L, sem):
    """A coxa: da junta baixa ao joelho alto; o gomo escuro de quinas, a placa por cima, os espinhos de osso embaixo,
    perto da junta, e a brasa no joelho."""
    co = O.no(nome)
    sg = IA.segmento(co, L, 0.066, 0.072, PELE, casco_r(sem, topo=0.1, g=0.05), arco=0.04, bojo=0.4, lados=6,
                     secao=(1.15, 0.92), n=5, smooth=False)
    sc = sg.secao
    IA.placa(co, 0.1, L * 0.9, 0.095 * sc[1], 0.1 * sc[0], 0.086 * sc[1], 0.09 * sc[0], sg.y, PELE,
             casco_r(sem + 1, topo=0.15, g=0.12), arco=190.0, esp=0.022, n=3, m=5, aba=0.015, sem=sem, borda=0.2,
             smooth=False)
    anel_r(co, L - 0.035, 0.082, sec=(1.15, 0.92))
    for k, (z, c) in enumerate(((0.1, 0.1), (0.21, 0.085), (0.32, 0.065))):
        cr_espinho(co, (0.0, -0.04, z), (0.0, -0.05 - c, z - 0.04), 0.022, sem=sem + k)
    return co


def canela_c(nome, L, sem, junta=0.56):
    """A canela: a caneleira grossa de quinas, com os espinhos de osso que sobem acima do joelho e a fresta de brasa,
    até a junta acesa; dali, a garra longa de osso até o chão, com a espora."""
    ca = O.no(nome)
    Lc = L * junta
    sg = IA.segmento(ca, Lc, 0.068, 0.046, PELE, casco_r(sem, topo=0.1, g=0.06), arco=0.03, bojo=0.2, lados=6,
                     secao=(1.0, 1.05), n=5, smooth=False)
    sc = sg.secao
    IA.placa(ca, -0.02, Lc * 0.92, 0.076 * sc[1], 0.082 * sc[0], 0.05 * sc[1], 0.054 * sc[0], sg.y, PELE,
             casco_r(sem + 3, topo=0.15, g=0.14), arco=150.0, esp=0.024, n=3, m=5, aba=0.0, sem=sem, borda=0.22,
             smooth=False)
    zs = (0.16, 0.25, 0.36, 0.47)  # a fresta de brasa, no dorso da caneleira
    def yf(z):
        u = (z + 0.02) / (Lc * 0.92 + 0.02)
        return sg.y(z) + (0.082 + (0.054 - 0.082) * u) * sc[0] + 0.005
    folha1(ca, [[V((-hw, yf(z), z)) for z, hw in zip(zs, (0.0, 0.016, 0.014, 0.0))],
                [V((hw, yf(z), z)) for z, hw in zip(zs, (0.0, 0.016, 0.014, 0.0))]], BRASA, IA.luz_fn, V((0.0, 1.0, 0.0)))
    cr_espinho(ca, (0.0, 0.05, 0.04), (0.0, 0.15, -0.24), 0.034, sem=sem, dobra=0.05)
    cr_espinho(ca, (0.0, 0.08, 0.12), (0.0, 0.22, -0.02), 0.026, sem=sem + 1)
    cr_espinho(ca, (0.0, 0.07, 0.31), (0.0, 0.16, 0.25), 0.02, sem=sem + 2)
    anel_r(ca, Lc + 0.012, 0.049, larg=0.018)
    zg = L - Lc
    pts = [(0.0, 0.0, Lc), (0.0, 0.022, Lc + zg * 0.35), (0.0, 0.018, Lc + zg * 0.72), (0.0, -0.03, L)]
    IA.tubo(ca, pts, lambda u: 0.044 * (1.0 - u) ** 0.7 + 0.004, PELE, osso_r(pts[0], pts[-1], 0.88, sem), n=7,
            lados=6, secao=(1.0, 0.75), ponta=True, smooth=False)
    cr_espinho(ca, (0.0, -0.035, Lc + 0.02), (0.0, -0.075, Lc + 0.17), 0.018, sem=sem + 3)
    return ca


def braco_c(L, sem):
    """O braço da foice: curto, do ombro ao cotovelo, com os espinhos de osso no cotovelo."""
    b = O.no("braco")
    sg = IA.segmento(b, L, 0.066, 0.06, PELE, casco_r(sem, topo=0.1, g=0.05), arco=0.05, bojo=0.3, lados=6,
                     secao=(1.1, 0.9), n=4, smooth=False)
    sc = sg.secao
    IA.placa(b, 0.06, L * 0.9, 0.08 * sc[1], 0.086 * sc[0], 0.075 * sc[1], 0.08 * sc[0], sg.y, PELE,
             casco_r(sem + 1, topo=0.15, g=0.12), arco=190.0, esp=0.022, n=3, m=5, aba=0.012, sem=sem, borda=0.2,
             smooth=False)
    anel_r(b, L - 0.035, 0.072, sec=(1.1, 0.9))
    cr_espinho(b, (0.0, 0.05, L - 0.07), (0.0, 0.2, L + 0.08), 0.03, sem=sem)
    cr_espinho(b, (0.0, 0.06, L - 0.18), (0.0, 0.17, L - 0.22), 0.022, sem=sem + 1)
    return b


def foice_c(L, sem):
    """A foice: a lâmina grande de osso, em crescente (o dorso para o lado do cotovelo, +Y; o gume serrilhado para
    dentro da dobra), do soquete escuro no cotovelo à ponta."""
    f = O.no("foice")
    n = 12
    aneis = []
    for i in range(n):
        u = i / (n - 1.0)
        ys = 0.035 + 0.1 * math.sin(math.pi * min(1.0, u * 1.08)) ** 0.9 * (1.0 - 0.25 * u) - 0.035 * u
        larg = 0.19 * min(1.0, (u + 0.04) / 0.16) * (1.0 - u) ** 0.75 + 0.012 * (1.0 - u)
        dente = 0.03 * (1.0 - 0.5 * u) if (i % 2 == 0 and 2 <= i <= 9) else 0.0
        g = 0.036 * (1.0 - u ** 1.5) + 0.004
        ym = ys - larg * 0.35
        aneis.append([V((0.0, ys, L * u)), V((g, ym, L * u)), V((0.0, ys - larg - dente, L * u)), V((-g, ym, L * u))])
    aneis.append([V((0.0, -0.004, L + 0.03))] * 4)
    O.aneis(f, aneis, PELE, osso_r((0.0, 0.0, 0.0), (0.0, 0.0, L), 0.78, sem), smooth=False)
    IA.tubo(f, [(0.0, 0.0, -0.02), (0.0, 0.012, 0.11)], lambda u: 0.064 - 0.014 * u, PELE,
            casco_r(sem + 2, topo=0.1, g=0.06), n=2, lados=6, smooth=False)
    cr_brasa(f, (0.0, 0.012, 0.1), (0.0, 0.014, 0.135), 0.05)
    cr_espinho(f, (0.0, 0.05, 0.06), (0.0, 0.17, -0.1), 0.03, sem=sem + 3)
    return f


def presa_c(nome, s, sem, raiz):
    """A presa grande de osso: sai do canto da cabeça para fora e para a frente e fecha em gancho para baixo e para
    dentro, com a serra no gume de dentro."""
    m = O.no(nome)
    pts = [GC(s * 0.17, 1.9, 0.93), GC(s * 0.34, 1.92, 1.1), GC(s * 0.43, 1.83, 1.26), GC(s * 0.41, 1.66, 1.38),
           GC(s * 0.33, 1.48, 1.43)]
    n = 11
    cs = O.catmull(pts, n)
    meio = GC(s * 0.16, 1.6, 1.12)
    aneis = []
    for i, p in enumerate(cs):
        u = i / (n - 1.0)
        d = (cs[min(n - 1, i + 1)] - cs[max(0, i - 1)]).normalized()
        den = meio - p
        den = (den - d * den.dot(d)).normalized()
        lado = d.cross(den).normalized()
        w = 0.072 * (1.0 - u ** 1.7) + 0.006
        dente = 1.0 + (0.8 if i in (3, 5, 7) else 0.0) * (1.0 - 0.3 * u)
        g = 0.046 * (1.0 - u ** 1.4) + 0.005
        aneis.append([p + den * w * dente, p + lado * g, p - den * w * 0.8, p - lado * g])
    aneis.append([cs[-1] + (cs[-1] - cs[-2]).normalized() * 0.03] * 4)
    O.aneis(m, aneis, PELE, osso_r(pts[0], pts[-1], 0.75, sem), smooth=False)
    d0 = (cs[1] - cs[0]).normalized()
    IA.tubo(m, [cs[0] - d0 * 0.08, cs[0] + d0 * 0.05], 0.068, PELE, carne_r(sem, g=0.2), n=2, lados=6, smooth=False)
    bmesh.ops.translate(m.bm, vec=-V(raiz), verts=m.bm.verts)
    m.bm.transform(Matrix.Rotation(CR_CABECA, 4, "X"))
    m.bm.transform(Matrix.Rotation(-s * CR_BOCA, 4, "Y"))
    return m


def cabeca_c(pivo_):
    """A cabeça: a cunha blindada em duas chapas de quinas (de frente, o escudo que fecha no focinho), com as frestas
    de brasa em V; por baixo, a carne, a boca escura com os dentes e as duas lâminas serrilhadas do queixo."""
    c = O.no("cabeca")
    W = curva([(0.0, 0.045), (0.3, 0.13), (0.62, 0.24), (0.85, 0.3), (1.0, 0.27)])

    def pt(t, k, lev=0.0):
        """O capuz: `t` do focinho (0) à nuca (1); `k` da beira esquerda (−2) à crista (0) e à direita (2)."""
        zc, hc = 1.14 - 0.46 * t, 1.93 + 0.37 * t ** 0.9
        hb = 1.86 + 0.09 * t
        a = abs(k) / 2.0
        p = GC(math.copysign(W(t) * a ** 0.8, k), hc + (hb - hc) * a ** 1.5, zc - 0.06 * a)
        return p + V((0.0, 0.8, -0.6)) * lev

    def sobe(u, k):
        return 0.035 * u * u * (1.0 if k == 0 else 0.5)
    for i, (ta, tb) in enumerate(((0.0, 0.56), (0.5, 1.0))):
        grade = []
        for u in (0.0, 0.5, 1.0):
            t = ta + (tb - ta) * u
            grade.append([pt(t + (0.07 * u * u if k == 0 else 0.0), k, sobe(u, k)) for k in (-2, -1, 0, 1, 2)])
        IA.casca(c, grade, lambda z: 1.88 - HC, 0.035, PELE, casco_r(90 + i, topo=0.2, g=0.2), borda=0.25, smooth=False,
                 liso_dentro=True)
    for s_ in (-1, 1):  # as frestas de brasa em V e os cornos da bochecha
        ts = (0.12, 0.27, 0.42, 0.53)
        g = [[pt(t, s_ * 0.9, 0.007 + sobe(t / 0.56, 1)) for t in ts],
             [pt(t, s_ * (0.9 + w_), 0.007 + sobe(t / 0.56, 1)) for t, w_ in zip(ts, (0.08, 0.42, 0.46, 0.14))]]
        folha1(c, g, BRASA, IA.luz_fn, lambda p: V((p.x * 0.3, 1.0, 0.3)))
        a_ = pt(0.82, s_ * 2)
        cr_espinho(c, a_ - V((s_ * 0.05, 0.0, 0.0)), a_ + V((s_ * 0.07, 0.03, -0.09)), 0.04, sem=95 + s_,
                   fn=casco_r(96, topo=0.2, g=0.2))
    # a carne debaixo do capuz, o queixo e a boca escura
    IA.tubo(c, [GC(0, 1.97, 0.6), GC(0, 1.95, 0.84), GC(0, 1.9, 1.07)], lambda u: 0.17 - 0.1 * u, PELE, carne_r(70),
            n=4, lados=8, secao=(0.75, 1.15), smooth=False)
    IA.tubo(c, [GC(0, 1.86, 0.64), GC(0, 1.78, 0.84), GC(0, 1.7, 0.98)], lambda u: 0.1 - 0.04 * u, PELE,
            carne_r(71, g=0.1), n=3, lados=6, secao=(0.7, 1.5), smooth=False)
    boca_c = GC(0.0, 1.795, 1.0)
    e2 = V((0.0, 0.8, 0.6))
    anel_boca = [boca_c + V((0.1 * math.cos(a), 0.0, 0.0)) + e2 * 0.075 * math.sin(a) for a in
                 (k * math.tau / 8.0 for k in range(9))]
    leque(c, anel_boca, boca_c - V((0.0, -0.024, 0.032)), PELE, IA.pinta(r=0.0, g=0.0), V((0.0, -0.6, 0.8)))
    for s_ in (-1, 1):  # os dentes de cima, na beira do focinho
        for k, t in enumerate((0.05, 0.14, 0.24)):
            q = pt(t, s_ * 2) + V((0.0, -0.005, 0.0))
            tp = q + V((0.0, -0.075 + 0.01 * k, 0.02))
            cr_espinho(c, q, tp, 0.016, sem=72 + k, fn=osso_r(q, tp, 0.9))
        q = GC(s_ * 0.028, 1.875, 1.1)
        tp = GC(s_ * 0.034, 1.77, 1.125)
        cr_espinho(c, q, tp, 0.018, sem=76, fn=osso_r(q, tp, 0.9))
    for s_ in (-1, 1):  # as lâminas do queixo: descem do canto da boca e avançam, com a serra em cima
        pts = [GC(s_ * 0.11, 1.86, 0.8), GC(s_ * 0.125, 1.74, 0.89), GC(s_ * 0.13, 1.63, 0.97),
               GC(s_ * 0.12, 1.55, 1.08), GC(s_ * 0.1, 1.5, 1.22)]
        n = 8
        cs = O.catmull(pts, n)
        aneis = []
        for i, p in enumerate(cs):
            u = i / (n - 1.0)
            d = (cs[min(n - 1, i + 1)] - cs[max(0, i - 1)]).normalized()
            den = V((0.0, 0.75, 0.65))
            den = (den - d * den.dot(d)).normalized()
            w = 0.042 * (1.0 - u ** 1.6) + 0.005
            dente = 1.0 + (0.9 if i in (3, 5) else 0.0)
            g = 0.02 * (1.0 - u) + 0.004
            aneis.append([p + den * w * dente, p + V((g, 0.0, 0.0)), p - den * w * 0.9, p - V((g, 0.0, 0.0))])
        aneis.append([cs[-1] + (cs[-1] - cs[-2]).normalized() * 0.03] * 4)
        O.aneis(c, aneis, PELE, osso_r(pts[0], pts[-1], 0.75, 80 + s_), smooth=False)
    pivo(c, pivo_)
    c.bm.transform(Matrix.Rotation(CR_CABECA, 4, "X"))
    return c


def corredor():
    cab_p = GC(0.0, 1.98, 0.68)
    abd_p = GC(0.0, 1.6, -0.1)
    rc = Matrix.Rotation(CR_CABECA, 3, "X")
    ombro = GC(*CR_OMBRO)
    raizes = [GC(s_ * 0.17, 1.9, 0.93) for s_ in (1, -1)]
    # (o polo do braço: dá o cotovelo da guarda, mas puxado para longe da linha do ombro à ponta da foice: quando
    # ela sobe para a erguida, a ponta passa quase na direção do cotovelo e, com o polo nela, o cotovelo virava)
    polo_b = ((GC(*CR_COTOVELO) - ombro).normalized() - 0.6 * (GC(*CR_GUARDA) - ombro).normalized()).normalized()
    esq = {"escala": round(1.0 / 1.22, 4), "altura": HC, "raio": 0.88, "voa": False,
           "cabeca": [round(v, 4) for v in cab_p], "abdomen": [round(v, 4) for v in abd_p],
           "mandibulas": [[round(v, 4) for v in cab_p + rc @ (r_ - cab_p)] for r_ in raizes],
           "pernas": [],
           "bracos": {"ombro": [round(v, 4) for v in ombro], "l1": CR_BRACO, "l2": CR_FOICE,
                      "guarda": [round(v, 4) for v in GC(*CR_GUARDA)], "golpe": [round(v, 4) for v in GC(*CR_GOLPE)],
                      "erguida": [round(v, 4) for v in GC(*CR_ERGUIDA)],
                      "polo": [round(v, 4) for v in polo_b]}}
    for k, (q, pe, l1, l2, dobra) in enumerate(CR_PATAS):
        q, pe = GC(*q), GC(*pe)
        j, polo = I.ik(q, pe, l1, l2, V(dobra))
        print("  pata %d: o joelho a (%.2f, %.2f, %.2f) do chão" % (k, j.x, j.y + HC, j.z))
        esq["pernas"].append({"par": k, "quadril": [round(v, 4) for v in q], "l1": l1, "l2": l2,
                              "pe": [round(v, 4) for v in pe], "polo": [round(v, 4) for v in polo.normalized()]})
    pc = {}
    # ---- o tórax: o miolo de quilha, o pescoço, as chapas do peito em V com a brasa, as telhas do lombo com os
    # espinhos, os ombros e os tocos das patas
    t = O.no("torax")
    O.aneis(t, [cr_anel(*m_) for m_ in CR_MIOLO], PELE, carne_r(1, g=0.14), smooth=False)
    IA.tubo(t, [GC(0, 1.9, 0.7), GC(0, 1.93, 0.88)], 0.13, PELE, carne_r(2), n=2, lados=6, secao=(0.85, 1.2),
            smooth=False)
    cz = [0.62, 0.47, 0.32, 0.17, 0.02]
    cols = (-1.0, -0.8, -0.45, 0.0, 0.45, 0.8, 1.0)

    def eixo_m(z):
        return 0.5 * (CR_MT(z) + CR_MF(z)) - HC
    for i in range(4):
        grade = [[cr_peito(cz[i], a, 0.012) for a in cols], [cr_peito(cz[i + 1] - 0.045, a, 0.042) for a in cols]]
        IA.casca(t, grade, eixo_m, 0.035, PELE, casco_r(20 + i, topo=0.05, g=0.1), borda=0.2, smooth=False,
                 liso_dentro=True)
        if i in (0, 1, 2):
            g = [[cr_peito(cz[i + 1] + 0.012, a, 0.02) for a in (-0.85, -0.45, 0.0, 0.45, 0.85)],
                 [cr_peito(cz[i + 1] - 0.085, a, 0.034) for a in (-0.85, -0.45, 0.0, 0.45, 0.85)]]
            folha1(t, g, BRASA, IA.luz_fn, lambda p: V((p.x, -0.5, 0.5)))
    dz = [0.7, 0.5, 0.29, 0.08, -0.16]
    for i in range(4):
        cr_chapa(t, dz[i], dz[i + 1], 1 + i, 0.07, primeira=i == 0, ultima=i == 3)
    # os espinhos de osso do lombo: a fila do meio (o maior a 2,66 m) e os pares em leque
    for k, (z, tp, larg) in enumerate(((0.6, (0, 2.5, 0.47), 0.05), (0.38, (0, 2.66, 0.03), 0.085),
                                       (0.2, (0, 2.43, -0.17), 0.07), (0.07, (0, 2.14, -0.2), 0.056),
                                       (-0.03, (0, 1.95, -0.16), 0.045))):
        cr_espinho(t, cr_dorso(z, 0, -0.03), GC(*tp), larg, sem=40 + k, dobra=0.05)
    for s_ in (-1, 1):
        for k, (z, kk, tp, larg) in enumerate(((0.32, 0.9, (0.16, 2.47, 0.12), 0.055),
                                               (0.22, 1.7, (0.32, 2.22, -0.02), 0.055),
                                               (0.5, 1.3, (0.22, 2.3, 0.4), 0.042),
                                               (0.03, 1.8, (0.31, 2.03, -0.15), 0.042))):
            cr_espinho(t, cr_dorso(z, s_ * kk, -0.03), GC(s_ * tp[0], tp[1], tp[2]), larg, sem=50 + k, dobra=0.04)
        # o ombro: o bojo de quinas no flanco e o toco que desce até onde o braço gira, com a brasa
        om = CR_OMBRO
        pts = [GC(s_ * 0.18, om[1] + 0.07, om[2] - 0.03), GC(s_ * 0.3, om[1] + 0.05, om[2] - 0.01), GC(s_ * om[0], om[1], om[2])]
        IA.tubo(t, pts, lambda u: 0.125 - 0.04 * u, PELE, casco_r(60, topo=0.15, g=0.1), n=4, lados=6,
                secao=(1.15, 1.0), smooth=False)
        cr_espinho(t, GC(s_ * 0.27, om[1] + 0.1, om[2] - 0.06), GC(s_ * 0.37, om[1] + 0.2, om[2] - 0.22), 0.06, sem=61,
                   fn=casco_r(61, topo=0.2, g=0.2))
        cr_brasa(t, GC(s_ * (om[0] - 0.045), om[1] + 0.008, om[2]), GC(s_ * (om[0] - 0.012), om[1] + 0.002, om[2]), 0.093)
        # os tocos das patas: descem do corpo até a junta baixa, onde a coxa gira; a brasa em cima e na junta
        for k, pata in enumerate(CR_PATAS):
            q = pata[0]
            zq = q[2] + (0.03 if k == 0 else 0.15)
            pts = [GC(s_ * 0.19, q[1] + 0.47, zq), GC(s_ * 0.27, q[1] + 0.26, 0.5 * (zq + q[2])), GC(s_ * q[0], q[1], q[2])]
            IA.tubo(t, pts, lambda u: 0.105 - 0.035 * u, PELE, casco_r(64 + k, topo=0.1, g=0.06), n=4, lados=6,
                    smooth=False)
            a_, b_ = V(pts[0]).lerp(V(pts[1]), 0.62), V(pts[0]).lerp(V(pts[1]), 0.78)
            cr_brasa(t, a_, b_, 0.099)
            a_, b_ = V(pts[1]).lerp(V(pts[2]), 0.76), V(pts[1]).lerp(V(pts[2]), 0.9)
            cr_brasa(t, a_, b_, 0.079)
    pc["torax"] = t
    # ---- o abdome: a cunha que sobe para trás; as telhas de cima com os espinhos, as de baixo, a treliça de brasa
    # entre elas nos flancos e o espinho grande do rabo
    ab = O.no("abdomen")
    O.aneis(ab, [[cr_abd(z, R(22.5 + 45.0 * j), -0.035) for j in range(8)] for z in
                 (-0.06, -0.2, -0.4, -0.6, -0.78, -0.9, -0.96)], PELE, carne_r(3, g=0.1), smooth=False)

    def eixo_a(z):
        return 0.5 * (CR_AT(z) + CR_AF(z)) - HC
    au = [-0.12, -0.36, -0.56, -0.74, -0.9]
    for i in range(4):
        grade = []
        for u in (0.0, 0.6, 1.0):
            linha = []
            for a in (-94, -62, -30, 0, 30, 62, 94):
                th = R(a)
                alto = max(0.0, math.cos(th)) ** 2
                zf = au[i] - (0.012 if i else 0.0)
                zt = au[i + 1] + 0.015 - 0.075 * alto
                linha.append(cr_abd(zf + (zt - zf) * u, th, 0.05 * alto * u * u))
            grade.append(linha)
        IA.casca(ab, grade, eixo_a, 0.03, PELE, casco_r(5 + i, topo=0.2, g=0.16), borda=0.22, smooth=False,
                 liso_dentro=True)
    al = [-0.14, -0.3, -0.48, -0.66, -0.82, -0.93]
    for i in range(5):
        grade = [[cr_abd(al[i] - 0.012, R(a), 0.0) for a in (102, 141, 180, 219, 258)],
                 [cr_abd(al[i + 1] + 0.012, R(a), 0.018) for a in (102, 141, 180, 219, 258)]]
        IA.casca(ab, grade, eixo_a, 0.03, PELE, casco_r(12 + i, topo=0.05, g=0.08), borda=0.2, smooth=False,
                 liso_dentro=True)
    for s_ in (-1, 1):  # a treliça de brasa: a linha do flanco e os ramos nas costuras
        zs = [-0.13 - 0.77 * k / 7.0 for k in range(8)]
        folha1(ab, [[cr_abd(z, s_ * R(93.0), -0.01) for z in zs], [cr_abd(z, s_ * R(103.0), -0.01) for z in zs]], BRASA,
               IA.luz_fn, lambda p: V((p.x, 0.0, 0.0)))
        for z in au[1:4]:
            ths = [s_ * R(a) for a in (48, 72, 95)]
            folha1(ab, [[cr_abd(z + 0.024, th, -0.01) for th in ths], [cr_abd(z - 0.022, th, -0.01) for th in ths]],
                   BRASA, IA.luz_fn, lambda p: V((p.x, 0.1, 0.0)))
        for z in al[1:5]:
            ths = [s_ * R(a) for a in (101, 126, 150)]
            folha1(ab, [[cr_abd(z + 0.02, th, -0.01) for th in ths], [cr_abd(z - 0.02, th, -0.01) for th in ths]],
                   BRASA, IA.luz_fn, lambda p: V((p.x, -0.2, 0.0)))
    for k, (z, tp, larg) in enumerate(((-0.33, (0, 1.87, -0.42), 0.035), (-0.5, (0, 1.97, -0.62), 0.045),
                                       (-0.69, (0, 1.9, -0.75), 0.03))):
        cr_espinho(ab, cr_abd(z, 0.0, -0.01), GC(*tp), larg, sem=30 + k, dobra=0.05)
    cr_espinho(ab, GC(0, 1.72, -0.84), GC(0, 1.93, -1.1), 0.075, sem=34, lados=5, esp=0.105)
    pivo(ab, abd_p)
    ab.bm.transform(Matrix.Rotation(-CR_ABDOME, 4, "X"))
    pc["abdomen"] = ab
    pc["cabeca"] = cabeca_c(cab_p)
    pc["mandibula_e"] = presa_c("mandibula_e", 1, 85, raizes[0])
    pc["mandibula_d"] = presa_c("mandibula_d", -1, 86, raizes[1])
    for p in esq["pernas"]:
        k = p["par"]
        pc["coxa_%d" % k] = coxa_c("coxa_%d" % k, p["l1"], 10 * k + 1)
        pc["canela_%d" % k] = canela_c("canela_%d" % k, p["l2"], 10 * k + 5)
    pc["braco"] = braco_c(CR_BRACO, 120)
    pc["foice"] = foice_c(CR_FOICE, 130)
    return pc, esq


# ================================================================ o cuspidor da folha dele (relatório §293)
# A folha `tools/capturas/conceito/cuspidor_conceito.jpg` (350 px por metro): 2,09 m de pata a pata, 2,34 m da ponta
# das mandíbulas à curva de fora da cauda, o casco a 1,6 m, a barriga a 0,8 m, o bocal a 2,2 m, o espinho mais alto da
# cauda a 2,65 m. Dois pares de patas em zigue-zague (as do corredor), o casco em telhas com a brasa nas costuras, a
# cabeça baixa com o elmo em ponta e as duas mandíbulas serrilhadas, e a cauda: o canhão de ácido, em seis gomos
# blindados com o ácido entre eles, que sobe por trás e vira para a frente por cima do corpo.
# O jogo (o C++ 2026121201): o abdome é a metade de trás do casco, com a cauda presa nele; a cauda dobra em duas
# juntas (`rabo`), depois do quinto gomo e no pescoço do bocal, cada uma numa bolha de ácido (a esfera fecha a junta em
# qualquer ângulo). As juntas ficam no alto porque cada uma curva 0,3 rad no tiro: na base, o bocal descia na cabeça.
HU = 1.1  # a altura da origem do tórax
CU_CABECA = 0.13  # a cabeça nasce com o focinho baixo: o jogo a ergue 0,12 rad no descanso (o Blender, 0,15)
CU_ABDOME = 0.07  # e o abdome, 0,06 (o Blender, 0,08)
CU_BOCA = 0.18  # as mandíbulas nascem fechadas: o jogo as abre 0,15 rad no descanso (o Blender, 0,18)
CU_CENTRO_JOGO = 1.05  # o `centro` do cuspidor no C++: a `boca` do esqueleto (a saída do cuspe) conta dali, do chão
# o miolo (a barriga, com os quadris): (z, o alto, o fundo, a meia largura)
CU_MIOLO = ((0.74, 1.12, 0.92, 0.14), (0.55, 1.2, 0.84, 0.24), (0.3, 1.25, 0.8, 0.29), (0.0, 1.26, 0.78, 0.3),
            (-0.3, 1.24, 0.8, 0.29), (-0.55, 1.18, 0.86, 0.24), (-0.7, 1.1, 0.94, 0.14))
CU_MT = curva([(z, a) for z, a, f, w in CU_MIOLO])
CU_MF = curva([(z, f) for z, a, f, w in CU_MIOLO])
CU_MW = curva([(z, w) for z, a, f, w in CU_MIOLO])
# o casco do corpo (atrás do elmo da cabeça): o alto, a meia largura e a altura da beira, até a bolsa de ácido
CU_TOPO = curva([(0.8, 1.3), (0.6, 1.45), (0.4, 1.57), (0.24, 1.6), (0.0, 1.57), (-0.3, 1.5), (-0.5, 1.49),
                 (-0.66, 1.44), (-0.72, 1.4)])
CU_W = curva([(0.8, 0.33), (0.6, 0.39), (0.3, 0.42), (0.0, 0.42), (-0.3, 0.41), (-0.6, 0.36), (-0.72, 0.3)])
CU_BEIRA = curva([(0.8, 1.16), (0.5, 1.2), (0.0, 1.22), (-0.5, 1.22), (-0.72, 1.22)])
# as patas: (o quadril, na junta baixa; o pé; a coxa; a canela com a garra; para onde o joelho dobra)
CU_PATAS = (((0.43, 0.9, 0.16), (1.0, 0.0, 0.96), 0.72, 1.3, (0.6, 1.0, 0.5)),
            ((0.46, 0.88, -0.21), (0.97, 0.0, -0.97), 0.72, 1.3, (0.6, 1.0, -0.5)))
# a cauda: o eixo, (z, alto), da bolsa de ácido na base ao bocal
CU_RABO = ((-0.74, 1.33), (-0.74, 1.66), (-0.69, 1.96), (-0.49, 2.19), (-0.16, 2.35), (0.26, 2.31), (0.61, 2.22),
           (0.74, 2.19))
CU_GOMO0 = 0.17  # onde o primeiro gomo começa, pelo eixo (antes, a bolsa)
CU_GOMOS = 6
CU_FOLGA = 0.07  # a faixa de ácido entre dois gomos
CU_JUNTAS = (4, 5)  # a cauda dobra depois destes gomos (contados da base)
CU_BALANCO = 0.12


def GU(x, h, z):
    """O ponto a `h` metros do chão, no espaço do tórax do cuspidor."""
    return V((x, h - HU, z))


def cu_anel(z, topo, fundo, w):
    c, rv = 0.5 * (topo + fundo), 0.5 * (topo - fundo)
    meio = [GU(w * fx, c + rv * fy, z) for fx, fy in CR_FORMA]
    return meio + [V((-p.x, p.y, p.z)) for p in reversed(meio[1:-1])]


def cu_flanco(z, i, lado, sobe=0.0):
    """O miolo em z, no ponto `i` do perfil (0 no alto, 5 na quilha), do `lado`, `sobe` metros para fora."""
    c, rv = 0.5 * (CU_MT(z) + CU_MF(z)), 0.5 * (CU_MT(z) - CU_MF(z))
    fx, fy = CR_FORMA[i]
    p = GU(lado * CU_MW(z) * fx, c + rv * fy, z)
    return p + (p - GU(0.0, c, z)).normalized() * sobe


def cu_dorso(z, k, sobe=0.0):
    """O casco em z: `k` da beira esquerda (−4) à crista (0) e à beira direita (4), em facetas."""
    w, yc = CU_W(z), CU_BEIRA(z)
    alto = CU_TOPO(z) - yc
    a = min(4.0, abs(k))
    i = min(3, int(a))
    f = a - i
    fx = CR_DF[i][0] + (CR_DF[i + 1][0] - CR_DF[i][0]) * f
    fy = CR_DF[i][1] + (CR_DF[i + 1][1] - CR_DF[i][1]) * f
    p = GU(math.copysign(w * fx, k), yc + alto * fy, z)
    if sobe:
        p += (p - GU(0.0, yc - 0.1, z)).normalized() * sobe
    return p


def cu_chapa(no_, za, zb, sem, degrau, primeira=False, ultima=False, luz=(1, 2, 3, 4)):
    """Uma telha do casco, de `za` (a frente) a `zb`: a beira de trás levanta `degrau` e passa por cima da seguinte;
    a brasa vaza debaixo dela (`luz`: em que facetas; com a 0, a faixa cruza a crista: o chevron do escudo)."""
    zf = za + (0.0 if primeira else 0.03)
    zt = zb - (0.0 if ultima else 0.05)
    off = V((sem * 1.7, sem * 3.3, 0.0))

    def ponto(u, k):
        fy = CR_DF[min(4, abs(k))][1]
        z = zf + (zt - zf) * u + CR_ZIG[abs(k)] * (0.4 + 0.6 * u)
        lev = 0.0 if ultima else degrau * (0.45 + 0.55 * max(0.0, fy)) * u * u
        if k == 0:
            lev += 0.03 * u * u
        q = cu_dorso(z, k, lev)
        if 0 < abs(k) < 4 and u > 0.0:
            q += V((q.x, 0.4, 0.0)).normalized() * 0.014 * noise.noise(q * 2.3 + off)
        return q
    grade = [[ponto(u, k) for k in range(-4, 5)] for u in (0.0, 0.55, 1.0)]
    base = casco_r(sem, topo=0.2, g=0.15 + 0.05 * ((sem * 7) % 3 - 1))

    def fn(co, nr):
        c = base(co, nr)
        u = IA.limite((zf - co.z) / (zf - zt))
        return (c[0] - 0.3 * (1.0 - O.suave(0.0, 0.3, u)), IA.limite(c[1] - 0.12 * (1.0 - O.suave(0.0, 0.35, u))
                                                                   + 0.28 * O.suave(0.7, 1.0, u)), c[2], c[3])
    IA.casca(no_, grade, lambda z: CU_BEIRA(z) - HU, 0.04, PELE, fn, borda=0.22, smooth=False, liso_dentro=True)
    if luz and not ultima:
        ks = [k for k in luz if k]
        lados = ([[-k for k in reversed(ks)] + [0] + ks] if 0 in luz else [[-k for k in ks], ks])
        for cols in lados:
            g = [[cu_dorso(zb + CR_ZIG[abs(k)] + 0.03, k, 0.007) for k in cols],
                 [cu_dorso(zb + CR_ZIG[abs(k)] - 0.085, k, 0.007) for k in cols]]
            folha1(no_, g, BRASA, IA.luz_fn, lambda p: V((p.x, 0.2, 0.3 if 0 in luz else -0.3)))


class Rabo:
    """O eixo da cauda pelo comprimento: `em(s)` dá o ponto, a direção e o lado de fora da curva (no espaço do
    tórax). Os gomos, as faixas de ácido e as juntas saem daqui."""

    def __init__(self):
        self.p = O.catmull([GU(0.0, h, z) for z, h in CU_RABO], 161)
        self.s = [0.0]
        for a, b in zip(self.p, self.p[1:]):
            self.s.append(self.s[-1] + (b - a).length)
        self.L = self.s[-1]
        self.gomo = (self.L - CU_GOMO0 - CU_FOLGA * (CU_GOMOS - 1)) / CU_GOMOS

    def ponto(self, s):
        s = max(0.0, min(self.L, s))
        for i in range(len(self.s) - 1):
            if s <= self.s[i + 1]:
                u = (s - self.s[i]) / max(1e-9, self.s[i + 1] - self.s[i])
                return self.p[i].lerp(self.p[i + 1], u)
        return self.p[-1].copy()

    def em(self, s):
        t = (self.ponto(s + 0.02) - self.ponto(s - 0.02)).normalized()
        if s > self.L - 0.02:  # (além da ponta, em linha reta)
            return self.p[-1] + t * (s - self.L), t, t.cross(V((1.0, 0.0, 0.0)))
        return self.ponto(s), t, t.cross(V((1.0, 0.0, 0.0)))

    def raio(self, s):
        return 0.19 - 0.035 * s / self.L

    def faixa(self, i):
        """Onde o gomo `i` (de 0, na base) começa e acaba."""
        s0 = CU_GOMO0 + i * (self.gomo + CU_FOLGA)
        return s0, s0 + self.gomo

    def junta(self, k):
        """O meio da faixa de ácido depois do gomo CU_JUNTAS[k]."""
        return self.faixa(CU_JUNTAS[k] - 1)[1] + 0.5 * CU_FOLGA

    def anel(self, s, r, lados=8):
        c, t, n = self.em(s)
        x = V((1.0, 0.0, 0.0))
        return [c + x * r * math.cos((k + 0.5) * math.tau / lados) + n * r * math.sin((k + 0.5) * math.tau / lados)
                for k in range(lados)]


def cu_gomo(no_, rb, i, sem, espinho=0.17, lateral=0.08, dentro=0.0, r=None, s1=None):
    """Um gomo blindado da cauda: a manga de quinas, os losangos de osso (um de cada lado e um nas costas da curva) e
    os espinhos de osso (o grande nas costas da curva, deitado para a base; os pequenos dos lados)."""
    s0, s1_ = rb.faixa(i)
    s1 = s1 or s1_
    r = r or rb.raio(0.5 * (s0 + s1))
    sm = s0 + 0.45 * (s1 - s0)
    O.aneis(no_, [rb.anel(s0 + 0.012, 0.7 * r), rb.anel(s0, 0.95 * r), rb.anel(sm, 1.05 * r), rb.anel(s1, 0.97 * r),
                  rb.anel(s1 - 0.012, 0.7 * r)], PELE, casco_r(sem, topo=0.15, g=0.12 + 0.04 * (i % 3)),
            tampa0=False, tampa1=False, smooth=False)
    c, t, n = rb.em(sm)
    x = V((1.0, 0.0, 0.0))
    for d, e in ((n, x), (x, n), (-x, n)):  # os losangos
        q = c + d * (1.06 * r * math.cos(math.pi / 8.0))
        pts = [q + t * 0.075, q + e * 0.034, q - t * 0.075, q - e * 0.034, q + t * 0.075]
        leque(no_, pts, q + d * 0.022, PELE, IA.pinta(r=0.5, a=0.9, sem=sem), d)
    se = s0 + 0.62 * (s1 - s0)
    c, t, n = rb.em(se)
    if espinho:
        cr_espinho(no_, c + n * r * 0.8 + t * 0.03, c + n * (r + espinho) - t * espinho * 0.35, 0.05, sem=sem + 1)
    if lateral:
        for lado in (1, -1):
            a = c + x * lado * r * 0.8 + n * r * 0.45
            cr_espinho(no_, a, a + x * lado * lateral + n * lateral * 0.7 - t * lateral * 0.3, 0.03, sem=sem + 2)
    if dentro:  # (o espinho pequeno de dentro da curva, nos gomos do alto)
        cr_espinho(no_, c - n * r * 0.8, c - n * (r + dentro) - t * dentro * 0.3, 0.03, sem=sem + 3)


def cu_acido(no_, rb, sa, sb):
    """A faixa de ácido entre dois gomos: o miolo aceso, um pouco para dentro das mangas."""
    r = rb.raio(0.5 * (sa + sb))
    O.aneis(no_, [rb.anel(sa - 0.03, 0.84 * r), rb.anel(0.5 * (sa + sb), 0.95 * r), rb.anel(sb + 0.03, 0.84 * r)],
            ACIDO, IA.luz_fn, tampa0=False, tampa1=False, smooth=False)


def cu_bocal(no_, rb, sem):
    """O bocal: o último gomo abre em anel, com o miolo de ácido aceso no fundo e os ganchos de osso em volta."""
    s0, s1 = rb.faixa(CU_GOMOS - 1)
    r = rb.raio(s1)
    O.aneis(no_, [rb.anel(s0 + 0.012, 0.7 * r), rb.anel(s0, 0.97 * r), rb.anel(s0 + 0.09, 1.12 * r),
                  rb.anel(s1 - 0.03, 1.4 * r), rb.anel(s1, 1.36 * r), rb.anel(s1 + 0.004, 1.12 * r),
                  rb.anel(s1 - 0.06, 0.98 * r)], PELE, casco_r(sem, topo=0.15, g=0.16), tampa0=False, tampa1=False,
            smooth=False)
    c, t, n = rb.em(s1 - 0.06)
    leque(no_, rb.anel(s1 - 0.06, 0.98 * r) + rb.anel(s1 - 0.06, 0.98 * r)[:1], c + t * 0.035, ACIDO, IA.luz_fn, t)
    c, t, n = rb.em(s1 - 0.05)
    x = V((1.0, 0.0, 0.0))
    # os ganchos: o de cima, comprido, e os dos lados e o de baixo, mais curtos, todos para a frente
    for d, comp, g in ((n, 0.3, 0.05), (x, 0.2, 0.04), (-x, 0.2, 0.04), (-n, 0.15, 0.04)):
        a = c + d * 1.25 * r - t * 0.05
        pts = [a, a + d * 0.07 + t * comp * 0.4, a + d * 0.075 + t * comp * 0.75, a + d * 0.03 + t * comp]
        IA.tubo(no_, pts, lambda u, g=g: g * (1.0 - u) ** 0.8 + 0.004, PELE, osso_r(pts[0], pts[-1], 0.85, sem), n=5,
                lados=4, ponta=True, smooth=False)
    # e os espinhos do anel, entre os ganchos
    for ang in (45, 135, 225, 315):
        d = x * math.cos(R(ang)) + n * math.sin(R(ang))
        a = c + d * 1.2 * r - t * 0.08
        cr_espinho(no_, a, a + d * 0.11 - t * 0.02, 0.032, sem=sem + ang)
    return rb.em(s1)[0]


def presa_u(nome, s, sem, raiz):
    """A mandíbula de osso: sai do canto da boca para fora e para a frente e fecha em gancho para dentro e para
    baixo, com a serra no gume de dentro."""
    m = O.no(nome)
    pts = [GU(s * 0.13, 0.9, 0.9), GU(s * 0.3, 0.88, 1.02), GU(s * 0.43, 0.82, 1.14), GU(s * 0.4, 0.74, 1.25),
           GU(s * 0.2, 0.68, 1.3)]
    n = 11
    cs = O.catmull(pts, n)
    meio = GU(s * 0.1, 0.74, 1.05)
    aneis = []
    for i, p in enumerate(cs):
        u = i / (n - 1.0)
        d = (cs[min(n - 1, i + 1)] - cs[max(0, i - 1)]).normalized()
        den = meio - p
        den = (den - d * den.dot(d)).normalized()
        lado = d.cross(den).normalized()
        w = 0.085 * (1.0 - u ** 1.7) + 0.006
        dente = 1.0 + (0.9 if i in (3, 5, 7) else 0.0) * (1.0 - 0.3 * u)
        g = 0.042 * (1.0 - u ** 1.4) + 0.005
        aneis.append([p + den * w * dente, p + lado * g, p - den * w * 0.8, p - lado * g])
    aneis.append([cs[-1] + (cs[-1] - cs[-2]).normalized() * 0.03] * 4)
    O.aneis(m, aneis, PELE, osso_r(pts[0], pts[-1], 0.75, sem), smooth=False)
    d0 = (cs[1] - cs[0]).normalized()
    IA.tubo(m, [cs[0] - d0 * 0.07, cs[0] + d0 * 0.05], 0.06, PELE, carne_r(sem, g=0.2), n=2, lados=6, smooth=False)
    bmesh.ops.translate(m.bm, vec=-V(raiz), verts=m.bm.verts)
    m.bm.transform(Matrix.Rotation(CU_CABECA, 4, "X"))
    m.bm.transform(Matrix.Rotation(-s * CU_BOCA, 4, "Y"))
    return m


def cabeca_u(pivo_):
    """A cabeça: o elmo de quinas em ponta (de frente, a cunha debaixo do chevron de brasa), em duas chapas; por
    baixo, a carne castanha, a boca escura aberta com os dentes e as barbatanas da bochecha."""
    c = O.no("cabeca")
    W = curva([(0.0, 0.04), (0.3, 0.15), (0.65, 0.26), (1.0, 0.31)])

    def pt(t, k, lev=0.0):
        """O elmo: `t` do focinho (0) à nuca (1); `k` da beira esquerda (−2) à crista (0) e à direita (2)."""
        zc, hc = 1.09 - 0.29 * t, 1.06 + 0.22 * t ** 0.9
        hb = 0.96 + 0.14 * t
        a = abs(k) / 2.0
        p = GU(math.copysign(W(t) * a ** 0.8, k), hc + (hb - hc) * a ** 1.5, zc - 0.05 * a)
        return p + V((0.0, 0.8, -0.6)) * lev

    def sobe(u, k):
        return 0.035 * u * u * (1.0 if k == 0 else 0.5)
    for i, (ta, tb) in enumerate(((0.0, 0.56), (0.5, 1.0))):
        grade = []
        for u in (0.0, 0.5, 1.0):
            t = ta + (tb - ta) * u
            grade.append([pt(t + (0.07 * u * u if k == 0 else 0.0), k, sobe(u, k)) for k in (-2, -1, 0, 1, 2)])
        IA.casca(c, grade, lambda z: 0.98 - HU, 0.035, PELE, casco_r(90 + i, topo=0.2, g=0.2), borda=0.25, smooth=False,
                 liso_dentro=True)
    # a carne debaixo do elmo, o queixo e a boca escura
    IA.tubo(c, [GU(0, 1.04, 0.66), GU(0, 1.0, 0.86), GU(0, 0.95, 1.02)], lambda u: 0.17 - 0.07 * u, PELE, carne_r(70),
            n=4, lados=8, secao=(1.1, 0.8), smooth=False)
    IA.tubo(c, [GU(0, 0.9, 0.7), GU(0, 0.85, 0.88), GU(0, 0.82, 1.0)], lambda u: 0.11 - 0.04 * u, PELE,
            carne_r(71, g=0.1), n=3, lados=6, secao=(1.2, 0.7), smooth=False)
    boca_c = GU(0.0, 0.885, 1.045)
    e2 = V((0.0, 0.94, 0.34))
    anel_boca = [boca_c + V((0.105 * math.cos(a), 0.0, 0.0)) + e2 * 0.07 * math.sin(a) for a in
                 (k * math.tau / 8.0 for k in range(9))]
    leque(c, anel_boca, boca_c - V((0.0, 0.0, 0.04)), PELE, IA.pinta(r=0.0, g=0.0), V((0.0, -0.3, 0.9)))
    for s_ in (-1, 1):
        for k, (x, comp) in enumerate(((0.03, 0.075), (0.075, 0.05))):  # os dentes de cima e os de baixo
            q = boca_c + V((s_ * x, 0.066, 0.02))
            cr_espinho(c, q, q + V((0.0, -comp, 0.015)), 0.016, sem=72 + k, fn=osso_r(q, q + V((0.0, -comp, 0.0)), 0.9))
            q = boca_c + V((s_ * (x + 0.012), -0.066, 0.0))
            cr_espinho(c, q, q + V((0.0, comp * 0.8, 0.02)), 0.014, sem=75 + k, fn=osso_r(q, q + V((0.0, comp, 0.0)), 0.9))
        # a barbatana da bochecha
        a_ = GU(s_ * 0.15, 0.95, 0.9)
        cr_espinho(c, a_, a_ + V((s_ * 0.1, 0.02, -0.1)), 0.05, sem=95 + s_, fn=carne_r(96, g=0.2), esp=0.02)
    pivo(c, pivo_)
    c.bm.transform(Matrix.Rotation(CU_CABECA, 4, "X"))
    return c


def cuspidor():
    cab_p = GU(0.0, 1.08, 0.72)
    abd_p = GU(0.0, 1.22, -0.06)
    rc = Matrix.Rotation(CU_CABECA, 3, "X")
    raizes = [GU(s_ * 0.13, 0.9, 0.9) for s_ in (1, -1)]
    rb = Rabo()
    m_ab = Matrix.Rotation(-CU_ABDOME, 4, "X") @ Matrix.Translation(-abd_p)  # (do tórax para o abdome parado)
    esq = {"escala": round(1.0 / 1.38, 4), "altura": HU, "raio": 0.86, "voa": False,
           "cabeca": [round(v, 4) for v in cab_p], "abdomen": [round(v, 4) for v in abd_p],
           "mandibulas": [[round(v, 4) for v in cab_p + rc @ (r_ - cab_p)] for r_ in raizes],
           "pernas": [], "rabo": [], "rabo_base": [], "rabo_balanco": CU_BALANCO}
    for k, (q, pe, l1, l2, dobra) in enumerate(CU_PATAS):
        q, pe = GU(*q), GU(*pe)
        j, polo = I.ik(q, pe, l1, l2, V(dobra))
        print("  pata %d: o joelho a (%.2f, %.2f, %.2f) do chão" % (k, j.x, j.y + HU, j.z))
        esq["pernas"].append({"par": k, "quadril": [round(v, 4) for v in q], "l1": l1, "l2": l2,
                              "pe": [round(v, 4) for v in pe], "polo": [round(v, 4) for v in polo.normalized()]})
    # as juntas da cauda: a posição e a base (o Z ao longo do eixo, o X de lado, o Y para fora da curva), no abdome
    quadros = []
    for k in range(len(CU_JUNTAS)):
        c, t, n = rb.em(rb.junta(k))
        f = m_ab @ Matrix.Translation(c) @ Matrix((V((1.0, 0.0, 0.0)), n, t)).transposed().to_4x4()
        quadros.append(f)
        esq["rabo"].append([round(v, 4) for v in f.translation])
        esq["rabo_base"].append([round(f[r][c_], 5) for c_ in range(3) for r in range(3)])  # (as colunas X, Y, Z)
    pc = {}
    # ---- o tórax: a barriga (com os quadris), o pescoço, as três telhas da frente (a brasa do chevron vaza debaixo
    # da nuca do elmo, na primeira) e os espinhos da crista
    t = O.no("torax")
    O.aneis(t, [cu_anel(*m_) for m_ in CU_MIOLO], PELE, carne_r(1, g=0.14), smooth=False)
    IA.tubo(t, [GU(0, 1.04, 0.58), GU(0, 1.03, 0.8)], 0.13, PELE, carne_r(2), n=2, lados=6, secao=(1.2, 0.85),
            smooth=False)
    tz = [0.8, 0.53, 0.24, -0.04]
    for i in range(3):
        cu_chapa(t, tz[i], tz[i + 1], 1 + i, 0.07, primeira=i == 0)
    # (o chevron: a faixa de brasa na frente da primeira telha, debaixo da beira de trás do elmo)
    folha1(t, [[cu_dorso(0.814 + CR_ZIG[abs(k)] * 0.4, k, -0.05) for k in (-3, -2, -1, 0, 1, 2, 3)],
               [cu_dorso(0.814 + CR_ZIG[abs(k)] * 0.4, k, 0.012) for k in (-3, -2, -1, 0, 1, 2, 3)]], BRASA,
           IA.luz_fn, V((0.0, 0.2, 1.0)))
    for k, (z, tp, larg) in enumerate(((0.27, (0, 1.74, 0.0), 0.07),)):
        cr_espinho(t, cu_dorso(z, 0, -0.03), GU(*tp), larg, sem=40 + k, dobra=0.05)
    for s_ in (-1, 1):
        for k, (z, kk, tp, larg) in enumerate(((0.56, 1.7, (0.33, 1.5, 0.44), 0.03), (0.27, 2.4, (0.47, 1.42, 0.16), 0.035))):
            cr_espinho(t, cu_dorso(z, s_ * kk, -0.03), GU(s_ * tp[0], tp[1], tp[2]), larg, sem=50 + k, dobra=0.04)
        # os tocos das patas: descem da barriga até a junta baixa, onde a coxa gira; a brasa em cima e na junta
        for k, pata in enumerate(CU_PATAS):
            q = pata[0]
            zq = q[2] * 0.6
            pts = [GU(s_ * 0.2, q[1] + 0.3, zq), GU(s_ * 0.3, q[1] + 0.16, 0.5 * (zq + q[2])), GU(s_ * q[0], q[1], q[2])]
            IA.tubo(t, pts, lambda u: 0.115 - 0.04 * u, PELE, casco_r(64 + k, topo=0.1, g=0.06), n=4, lados=6,
                    smooth=False)
            a_, b_ = V(pts[0]).lerp(V(pts[1]), 0.55), V(pts[0]).lerp(V(pts[1]), 0.75)
            cr_brasa(t, a_, b_, 0.108)
            a_, b_ = V(pts[1]).lerp(V(pts[2]), 0.74), V(pts[1]).lerp(V(pts[2]), 0.9)
            cr_brasa(t, a_, b_, 0.084)
    pc["torax"] = t
    # ---- o abdome: as telhas de trás do casco (com os espinhos da crista), o miolo debaixo delas, a bolsa de ácido
    # na base da cauda e os quatro primeiros gomos da cauda (até a primeira junta)
    ab = O.no("abdomen")
    IA.tubo(ab, [GU(0, 1.2, -0.2), GU(0, 1.24, -0.45), GU(0, 1.28, -0.66)], lambda u: 0.2 - 0.04 * u, PELE,
            carne_r(3, g=0.1), n=4, lados=8, secao=(1.3, 0.9), smooth=False)
    az = [-0.04, -0.33, -0.58, -0.72]
    for i in range(3):
        cu_chapa(ab, az[i], az[i + 1], 5 + i, 0.07, ultima=i == 2)
    for k, (z, tp, larg) in enumerate(((-0.24, (0, 1.6, -0.36), 0.045), (-0.5, (0, 1.62, -0.56), 0.035))):
        cr_espinho(ab, cu_dorso(z, 0, -0.03), GU(*tp), larg, sem=30 + k, dobra=0.05)
    for s_ in (-1, 1):
        for k, (z, kk, tp, larg) in enumerate(((-0.1, 2.4, (0.47, 1.42, -0.2), 0.035), (-0.4, 2.2, (0.42, 1.44, -0.5), 0.03))):
            cr_espinho(ab, cu_dorso(z, s_ * kk, -0.03), GU(s_ * tp[0], tp[1], tp[2]), larg, sem=34 + k, dobra=0.04)
    O.bolha(ab, rb.em(0.0)[0], (0.21, 0.22, 0.19), ACIDO, IA.luz_fn, sub=2, ruido=0.06)
    for i in range(CU_JUNTAS[0]):
        cu_gomo(ab, rb, i, 100 + 3 * i)
        if i:
            cu_acido(ab, rb, rb.faixa(i - 1)[1], rb.faixa(i)[0])
    pivo(ab, abd_p)
    ab.bm.transform(Matrix.Rotation(-CU_ABDOME, 4, "X"))
    pc["abdomen"] = ab
    # ---- a cauda que dobra: cada pedaço começa na bolha de ácido da junta dele
    limites = list(CU_JUNTAS) + [CU_GOMOS]
    boca_p = None
    for k in range(len(CU_JUNTAS)):
        cd = O.no("cauda_%d" % k)
        c, _, _ = rb.em(rb.junta(k))
        rj = 0.93 * rb.raio(rb.junta(k))
        O.bolha(cd, c, (rj, rj, rj), ACIDO, IA.luz_fn, sub=1, ruido=0.0)
        for i in range(limites[k], limites[k + 1]):
            if i == CU_GOMOS - 1:
                boca_p = cu_bocal(cd, rb, 100 + 3 * i)
            else:
                cu_gomo(cd, rb, i, 100 + 3 * i, dentro=0.07)
            if i > limites[k]:
                cu_acido(cd, rb, rb.faixa(i - 1)[1], rb.faixa(i)[0])
        cd.bm.transform(quadros[k].inverted() @ m_ab)
        pc["cauda_%d" % k] = cd
    # a saída do cuspe: no bocal parado (o C++ conta a `boca` do `centro` da espécie, a 1,05 m do chão)
    esq["boca"] = [0.0, round(boca_p.y + HU - CU_CENTRO_JOGO, 4), round(boca_p.z, 4)]
    pc["cabeca"] = cabeca_u(cab_p)
    pc["mandibula_e"] = presa_u("mandibula_e", 1, 85, raizes[0])
    pc["mandibula_d"] = presa_u("mandibula_d", -1, 86, raizes[1])
    for p in esq["pernas"]:
        k = p["par"]
        pc["coxa_%d" % k] = coxa_c("coxa_%d" % k, p["l1"], 10 * k + 1)
        pc["canela_%d" % k] = canela_c("canela_%d" % k, p["l2"], 10 * k + 5)
    return pc, esq


# ================================================================ o zumbidor da folha dele (relatório §294)
# A folha: tools/capturas/conceito/zumbidor_conceito.jpg, 348 px por metro. O voador: a vespa blindada (a cabeça em
# cunha, o colar de brasa, o tórax de três telhas com os espinhos de osso, o abdome grande caindo para trás até o
# ferrão), três pares de patas penduradas e dois pares de asas de membrana âmbar.
# O jogo (o C++ 2026121201): a `asa` é uma malha só para as quatro, sem espelho (o X da peça vira para trás numa
# asa e para a frente na outra) e sem esticar (o `comp` do esqueleto não muda o tamanho). Por isso a membrana fica no
# plano YZ da peça, pendurada da nervura grossa (o Y é o "para cima" do corpo nas duas), e a asa de baixo é a mesma
# malha com a raiz enfiada no tórax. As asas batem em volta do eixo do corpo, de −0,65 a 1,05 rad.
ZU_CABECA = 0.13  # a cabeça nasce com o focinho baixo: o jogo a ergue 0,12 rad no descanso (o Blender, 0,15)
ZU_ABDOME = 0.07  # e o abdome, 0,06 (o Blender, 0,08)
ZU_BOCA = 0.18  # as mandíbulas nascem fechadas: o jogo as abre 0,15 rad no descanso (o Blender, 0,18)
ZU_CAI = 0.35  # o quanto o abdome cai para trás (radianos)
ZU_CAUDA = -0.65  # o ferrão: o abdome sobe armando e desce para a frente, por baixo do corpo, no golpe
ZU_ASA = 1.5  # o comprimento da malha da asa
ZU_RAIZ = 0.25  # o quanto da asa de baixo fica dentro do tórax
ZU_BATE = 0.3  # a batida das asas na pose da folha
ZU_YA = -0.06  # a altura do eixo do abdome (antes de cair)
# o miolo do tórax: (z, o alto, o fundo, a meia largura)
ZU_MIOLO = ((0.31, 0.19, -0.22, 0.2), (0.2, 0.23, -0.26, 0.26), (0.05, 0.25, -0.27, 0.29), (-0.2, 0.23, -0.25, 0.27),
            (-0.3, 0.21, -0.22, 0.25), (-0.37, 0.16, -0.16, 0.18))
# o miolo do abdome, reto: (z, a meia altura, a meia largura)
ZU_ABD = ((-0.33, 0.14, 0.15), (-0.46, 0.24, 0.2), (-0.62, 0.3, 0.27), (-0.82, 0.31, 0.3), (-1.05, 0.27, 0.26),
          (-1.25, 0.17, 0.16), (-1.36, 0.06, 0.06))
# as patas penduradas: (o quadril, na ponta do toco; o joelho; a ponta da garra), no corpo
ZU_PATAS = (((0.26, -0.36, 0.24), (0.58, -0.2, 0.44), (0.74, -1.05, 0.36)),
            ((0.3, -0.42, 0.02), (0.6, -0.48, 0.02), (0.5, -1.5, -0.08)),
            ((0.28, -0.38, -0.14), (0.52, -0.42, -0.3), (0.4, -1.3, -0.55)))
# as asas: (onde sai do tórax, o ângulo de frente no descanso em graus, o quanto vai para trás, a raiz escondida)
ZU_ASAS = (((0.23, 0.24, -0.02), 28.0, -0.68, 0.0), ((0.23, 0.16, -0.24), 12.0, -0.85, ZU_RAIZ))


def zu_anel(z, topo, fundo, w):
    c, rv = 0.5 * (topo + fundo), 0.5 * (topo - fundo)
    meio = [V((w * fx, c + rv * fy, z)) for fx, fy in CR_FORMA]
    return meio + [V((-p.x, p.y, p.z)) for p in reversed(meio[1:-1])]


class Telhas:
    """O casco em telhas de quinas sobre um trecho do corpo. `topo`, `w` e `beira` são os nós das curvas de z (a
    crista, a meia largura e a altura da beira); `eixo`, a altura do meio do corpo (para onde vira a face de dentro)."""

    def __init__(self, topo, w, beira, eixo):
        self.topo, self.w, self.beira, self.eixo = curva(topo), curva(w), curva(beira), eixo

    def pt(self, z, k, sobe=0.0):
        """O casco em z: `k` da beira esquerda (−4) à crista (0) e à beira direita (4), em facetas."""
        w, yc = self.w(z), self.beira(z)
        alto = self.topo(z) - yc
        a = min(4.0, abs(k))
        i = min(3, int(a))
        f = a - i
        fx = CR_DF[i][0] + (CR_DF[i + 1][0] - CR_DF[i][0]) * f
        fy = CR_DF[i][1] + (CR_DF[i + 1][1] - CR_DF[i][1]) * f
        p = V((math.copysign(w * fx, k), yc + alto * fy, z))
        if sobe:
            p += (p - V((0.0, yc - 0.1, z))).normalized() * sobe
        return p

    def chapa(self, no_, za, zb, sem, degrau, primeira=False, ultima=False, luz=(1, 2, 3, 4), crista=0.03,
              faixa=0.085):
        """Uma telha, de `za` (a frente) a `zb`: a beira de trás levanta `degrau` e passa por cima da seguinte; a
        brasa vaza debaixo dela (`luz`: em que facetas; com a 0, a faixa cruza a crista, em chevron)."""
        zf = za + (0.0 if primeira else 0.03)
        zt = zb - (0.0 if ultima else 0.05)
        off = V((sem * 1.7, sem * 3.3, 0.0))

        def ponto(u, k):
            fy = CR_DF[min(4, abs(k))][1]
            z = zf + (zt - zf) * u + CR_ZIG[abs(k)] * (0.4 + 0.6 * u)
            lev = 0.0 if ultima else degrau * (0.45 + 0.55 * max(0.0, fy)) * u * u
            if k == 0:
                lev += crista * u * u
            q = self.pt(z, k, lev)
            if 0 < abs(k) < 4 and u > 0.0:
                q += V((q.x, 0.4, 0.0)).normalized() * 0.012 * noise.noise(q * 2.3 + off)
            return q
        grade = [[ponto(u, k) for k in range(-4, 5)] for u in (0.0, 0.55, 1.0)]
        base = casco_r(sem, topo=0.2, g=0.15 + 0.05 * ((sem * 7) % 3 - 1))

        def fn(co, nr):
            c = base(co, nr)
            u = IA.limite((zf - co.z) / (zf - zt))
            return (c[0] - 0.3 * (1.0 - O.suave(0.0, 0.3, u)), IA.limite(c[1] - 0.12 * (1.0 - O.suave(0.0, 0.35, u))
                                                                       + 0.28 * O.suave(0.7, 1.0, u)), c[2], c[3])
        IA.casca(no_, grade, lambda z: self.eixo, 0.035, PELE, fn, borda=0.22, smooth=False, liso_dentro=True)
        if luz and not ultima:
            ks = [k for k in luz if k]
            lados = ([[-k for k in reversed(ks)] + [0] + ks] if 0 in luz else [[-k for k in ks], ks])
            for cols in lados:
                g = [[self.pt(zb + CR_ZIG[abs(k)] + 0.03, k, 0.007) for k in cols],
                     [self.pt(zb + CR_ZIG[abs(k)] - faixa, k, 0.007) for k in cols]]
                folha1(no_, g, BRASA, IA.luz_fn, lambda p: V((p.x, 0.2, -0.3)))


def zu_escuro(sem):
    """As nervuras e os tocos: o casco escuro, quase sem a poeira do bioma."""
    return casco_r(sem, topo=0.05, g=0.04)


def canela_z(nome, L, sem, junta=0.5, arco=0.075):
    """A canela pendurada: a caneleira de quinas com os espinhos de osso no joelho e o losango de osso na face de
    fora, a junta acesa e a garra longa de osso, curva para dentro."""
    ca = O.no(nome)
    Lc = L * junta
    sg = IA.segmento(ca, Lc, 0.06, 0.042, PELE, casco_r(sem, topo=0.1, g=0.06), arco=0.03, bojo=0.2, lados=6,
                     secao=(1.0, 1.05), n=4, smooth=False)
    sc = sg.secao
    IA.placa(ca, -0.02, Lc * 0.9, 0.068 * sc[1], 0.074 * sc[0], 0.046 * sc[1], 0.05 * sc[0], sg.y, PELE,
             casco_r(sem + 3, topo=0.15, g=0.14), arco=150.0, esp=0.022, n=3, m=5, aba=0.0, sem=sem, borda=0.22,
             smooth=False)
    cr_espinho(ca, (0.0, 0.045, 0.03), (0.0, 0.15, -0.11), 0.032, sem=sem, dobra=0.05)
    cr_espinho(ca, (0.0, 0.07, 0.1), (0.0, 0.14, 0.03), 0.02, sem=sem + 1)
    zl = Lc * 0.42
    cr_espinho(ca, (0.0, sg.y(zl) + 0.062, zl), (0.0, sg.y(zl) + 0.085, zl + 0.2), 0.03, sem=sem + 2, esp=0.014)
    anel_r(ca, Lc + 0.012, 0.045, larg=0.018)
    zg = L - Lc
    pts = [(0.0, 0.0, Lc), (0.0, 0.02, Lc + zg * 0.3), (0.0, 0.01, Lc + zg * 0.68), (0.0, -0.03, L)]
    IA.tubo(ca, pts, lambda u: 0.042 * (1.0 - u) ** 0.7 + 0.004, PELE, osso_r(pts[0], pts[-1], 0.88, sem), n=7,
            lados=6, secao=(1.0, 0.75), ponta=True, smooth=False)
    for v in ca.bm.verts:  # a pata em arco: a canela desce para fora e a garra volta para dentro
        v.co.y += arco * L * math.sin(math.pi * IA.limite(v.co.z / L))
    return ca


def coxa_z(nome, L, sem):
    """A coxa curta e grossa, do toco ao joelho, com a brasa no joelho."""
    co = O.no(nome)
    sg = IA.segmento(co, L, 0.07, 0.062, PELE, casco_r(sem, topo=0.1, g=0.05), arco=0.03, bojo=0.4, lados=6,
                     secao=(1.1, 0.95), n=4, smooth=False)
    sc = sg.secao
    IA.placa(co, 0.06, L * 0.88, 0.09 * sc[1], 0.095 * sc[0], 0.075 * sc[1], 0.08 * sc[0], sg.y, PELE,
             casco_r(sem + 1, topo=0.15, g=0.12), arco=190.0, esp=0.02, n=3, m=5, aba=0.012, sem=sem, borda=0.2,
             smooth=False)
    anel_r(co, L - 0.03, 0.074, sec=(1.1, 0.95))
    return co


def asa_z(sem):
    """A asa de membrana: a nervura grossa em cima, ao longo de +z; a membrana pendurada dela no plano YZ da peça
    (para −y), em gota; as nervuras finas e o contorno escuro. Simétrica em x (a peça não é espelhada no jogo)."""
    a = O.no("asa")
    L = ZU_ASA

    def yv(u):  # a nervura da frente: reta, caindo para a ponta
        return -0.09 * max(0.0, (u - 0.62) / 0.38) ** 2

    def corda(u):
        v = (u - 0.24) / 0.76
        return 0.0 if v <= 0.0 else 0.31 * math.sin(math.pi * min(1.0, v) ** 0.9) ** 0.75

    def pt(u, f):
        return V((0.0, yv(u) - corda(u) * f, L * u))
    us = [0.26 + 0.74 * i / 9.0 for i in range(10)]
    folha1(a, [[pt(u, f) for f in (0.0, 0.5, 1.0)] for u in us], MEMB, IA.luz_fn, V((1.0, 0.0, 0.0)))
    esc = zu_escuro(sem)
    IA.tubo(a, [pt(u, 0.0) for u in (0.0, 0.2, 0.4, 0.6, 0.75, 0.88, 1.0)], lambda u: 0.036 * (1.0 - u) ** 0.8 + 0.007,
            PELE, esc, n=9, lados=5, ponta=True, smooth=False)
    IA.tubo(a, [pt(0.385, 0.0), pt(0.415, 0.0)], 0.034, PELE, esc, n=2, lados=5, smooth=False)  # (o nó da nervura)
    IA.tubo(a, [pt(u, 1.0) for u in us], 0.008, PELE, esc, n=10, lados=3, smooth=False)  # (o contorno de trás)
    for caminho in (((0.26, 0.0), (0.36, 0.45), (0.52, 0.62), (0.75, 0.6), (0.93, 0.5)),
                    ((0.3, 0.4), (0.4, 0.85), (0.52, 1.0)),
                    ((0.4, 0.0), (0.54, 0.3), (0.75, 0.3), (0.9, 0.25)),
                    ((0.55, 0.62), (0.6, 1.0)), ((0.72, 0.6), (0.78, 1.0)), ((0.62, 0.31), (0.66, 0.61)),
                    ((0.8, 0.3), (0.84, 0.56)), ((0.6, 0.0), (0.62, 0.31)), ((0.78, 0.0), (0.8, 0.3))):
        IA.tubo(a, [pt(u, f) for u, f in caminho], 0.0065, PELE, esc, n=max(2, 2 * len(caminho) - 3), lados=3,
                smooth=False)
    return a


def presa_z(nome, s, sem, raiz):
    """A mandíbula de osso: sai do canto da boca para fora e para a frente e fecha em gancho para dentro, com a serra
    no gume de dentro e de cima."""
    m = O.no(nome)
    pts = [V((s * 0.12, -0.22, 0.6)), V((s * 0.2, -0.26, 0.76)), V((s * 0.21, -0.33, 0.9)), V((s * 0.13, -0.39, 1.0)),
           V((s * 0.05, -0.42, 1.04))]
    n = 11
    cs = O.catmull(pts, n)
    meio = V((s * 0.04, -0.16, 0.84))
    aneis = []
    for i, p in enumerate(cs):
        u = i / (n - 1.0)
        d = (cs[min(n - 1, i + 1)] - cs[max(0, i - 1)]).normalized()
        den = meio - p
        den = (den - d * den.dot(d)).normalized()
        lado = d.cross(den).normalized()
        w = 0.06 * (1.0 - u ** 1.7) + 0.006
        dente = 1.0 + (0.9 if i in (3, 5, 7) else 0.0) * (1.0 - 0.3 * u)
        g = 0.03 * (1.0 - u ** 1.4) + 0.005
        aneis.append([p + den * w * dente, p + lado * g, p - den * w * 0.8, p - lado * g])
    aneis.append([cs[-1] + (cs[-1] - cs[-2]).normalized() * 0.03] * 4)
    O.aneis(m, aneis, PELE, osso_r(pts[0], pts[-1], 0.75, sem), smooth=False)
    d0 = (cs[1] - cs[0]).normalized()
    IA.tubo(m, [cs[0] - d0 * 0.07, cs[0] + d0 * 0.05], 0.055, PELE, carne_r(sem, g=0.2), n=2, lados=6, smooth=False)
    bmesh.ops.translate(m.bm, vec=-V(raiz), verts=m.bm.verts)
    m.bm.transform(Matrix.Rotation(ZU_CABECA, 4, "X"))
    m.bm.transform(Matrix.Rotation(-s * ZU_BOCA, 4, "Y"))
    return m


def cabeca_z(pivo_):
    """A cabeça: a cunha blindada de quinas, em duas chapas, do focinho baixo à nuca alta; por baixo, a carne, a boca
    escura e os dentes de osso."""
    c = O.no("cabeca")
    W = curva([(0.0, 0.035), (0.3, 0.12), (0.65, 0.2), (1.0, 0.225)])

    def pt(t, k, lev=0.0):
        """O elmo: `t` do focinho (0) à nuca (1); `k` da beira esquerda (−2) à crista (0) e à direita (2)."""
        zc, hc = 0.82 - 0.38 * t, -0.13 + 0.31 * t ** 0.9
        hb = -0.2 + 0.05 * t
        a = abs(k) / 2.0
        p = V((math.copysign(W(t) * a ** 0.7, k), hc + (hb - hc) * a ** 2.2, zc - 0.05 * a))
        return p + V((0.0, 0.8, -0.6)) * lev

    def sobe(u, k):
        return 0.03 * u * u * (1.0 if k == 0 else 0.5)
    for i, (ta, tb) in enumerate(((0.0, 0.56), (0.5, 1.0))):
        grade = []
        for u in (0.0, 0.5, 1.0):
            t = ta + (tb - ta) * u
            grade.append([pt(t + (0.07 * u * u if k == 0 else 0.0), k, sobe(u, k)) for k in (-2, -1, 0, 1, 2)])
        IA.casca(c, grade, lambda z: -0.1, 0.03, PELE, casco_r(90 + i, topo=0.2, g=0.2), borda=0.25, smooth=False,
                 liso_dentro=True)
    IA.tubo(c, [(0, -0.03, 0.4), (0, -0.1, 0.58), (0, -0.17, 0.74)], lambda u: 0.16 - 0.08 * u, PELE, carne_r(70),
            n=4, lados=8, secao=(1.1, 0.85), smooth=False)
    IA.tubo(c, [(0, -0.2, 0.44), (0, -0.25, 0.6), (0, -0.27, 0.7)], lambda u: 0.1 - 0.04 * u, PELE,
            carne_r(71, g=0.1), n=3, lados=6, secao=(1.2, 0.7), smooth=False)
    boca_c = V((0.0, -0.245, 0.735))
    e2 = V((0.0, 0.94, 0.34))
    anel_boca = [boca_c + V((0.09 * math.cos(a), 0.0, 0.0)) + e2 * 0.06 * math.sin(a) for a in
                 (k * math.tau / 8.0 for k in range(9))]
    leque(c, anel_boca, boca_c - V((0.0, 0.0, 0.04)), PELE, IA.pinta(r=0.0, g=0.0), V((0.0, -0.3, 0.9)))
    for s_ in (-1, 1):
        for k, (x, comp) in enumerate(((0.025, 0.07), (0.062, 0.045))):  # os dentes de cima e os de baixo
            q = boca_c + V((s_ * x, 0.056, 0.02))
            cr_espinho(c, q, q + V((0.0, -comp, 0.015)), 0.014, sem=72 + k, fn=osso_r(q, q + V((0.0, -comp, 0.0)), 0.9))
            q = boca_c + V((s_ * (x + 0.012), -0.056, 0.0))
            cr_espinho(c, q, q + V((0.0, comp * 0.7, 0.02)), 0.012, sem=75 + k, fn=osso_r(q, q + V((0.0, comp, 0.0)), 0.9))
    pivo(c, pivo_)
    c.bm.transform(Matrix.Rotation(ZU_CABECA, 4, "X"))
    return c


def zu_asas():
    """As asas do esqueleto: a base (a de baixo, dentro do tórax) e a direção no descanso da batida."""
    out = []
    for sai, ang, tras, raiz in ZU_ASAS:
        r = math.sqrt(1.0 - tras * tras)
        d = V((r * math.cos(R(ang)), r * math.sin(R(ang)), tras))
        out.append((V(sai) - d * raiz, d))
    return out


def zumbidor():
    cab_p = V((0.0, 0.0, 0.4))
    abd_p = V((0.0, -0.02, -0.33))
    rc = Matrix.Rotation(ZU_CABECA, 3, "X")
    raizes = [V((s_ * 0.12, -0.22, 0.6)) for s_ in (1, -1)]
    esq = {"escala": round(1.0 / 1.27, 4), "altura": 0.0, "raio": 0.63, "voa": True, "cauda": ZU_CAUDA,
           "cabeca": [round(v, 4) for v in cab_p], "abdomen": [round(v, 4) for v in abd_p],
           "mandibulas": [[round(v, 4) for v in cab_p + rc @ (r_ - cab_p)] for r_ in raizes],
           "asas": [{"base": [round(v, 4) for v in b], "dir": [round(v, 4) for v in d], "comp": ZU_ASA,
                     "fase": 0.0} for k, (b, d) in enumerate(zu_asas())],
           "pernas": []}
    for k, (q, j, pe) in enumerate(ZU_PATAS):
        q, j, pe = V(q), V(j), V(pe)
        esq["pernas"].append({"par": k, "quadril": [round(v, 4) for v in q], "l1": round((j - q).length, 4),
                              "l2": round((pe - j).length, 4), "pe": [round(v, 4) for v in pe],
                              "polo": [round(v, 4) for v in (j - q).normalized()]})
    pc = {}
    # ---- o tórax: o miolo, o colar de brasa do pescoço, as três telhas, os espinhos de osso, os soquetes das asas
    # e os tocos das patas (com o anel de brasa)
    t = O.no("torax")
    O.aneis(t, [zu_anel(*m_) for m_ in ZU_MIOLO], PELE, carne_r(1, g=0.12), smooth=False)
    IA.tubo(t, [(0, -0.01, 0.26), (0, -0.01, 0.45)], 0.15, BRASA, IA.luz_fn, n=2, lados=8, secao=(1.0, 1.05))
    O.bolha(t, abd_p, (0.19, 0.2, 0.17), PELE, zu_escuro(4), sub=1, ruido=0.0)
    ZT = Telhas([(0.31, 0.22), (0.2, 0.29), (0.05, 0.31), (-0.15, 0.3), (-0.36, 0.23)],
                [(0.31, 0.28), (0.2, 0.33), (0.0, 0.35), (-0.2, 0.34), (-0.36, 0.28)], [(0.31, -0.05), (-0.36, -0.05)],
                -0.02)
    tz = [0.31, 0.1, -0.12, -0.36]
    for i in range(3):
        ZT.chapa(t, tz[i], tz[i + 1], 1 + i, 0.06, primeira=i == 0, luz=None)
    for s_ in (-1, 1):
        for k, (z, kk, tp, larg) in enumerate(((0.26, 0.9, (0.15, 0.38, 0.2), 0.05), (0.11, 0.9, (0.16, 0.46, 0.0), 0.062),
                                               (-0.1, 0.9, (0.16, 0.45, -0.22), 0.058),
                                               (0.16, 2.6, (0.42, 0.14, 0.1), 0.036))):
            cr_espinho(t, ZT.pt(z, s_ * kk, -0.03), V((s_ * tp[0], tp[1], tp[2])), larg, sem=40 + k, dobra=0.05)
        for k, (sai, ang, tras, raiz) in enumerate(ZU_ASAS):
            O.bolha(t, V((s_ * sai[0], sai[1], sai[2])), (0.075, 0.075, 0.075), PELE, zu_escuro(50 + k), sub=1, ruido=0.0)
        for k, (q, j, pe) in enumerate(ZU_PATAS):
            pts = [V((s_ * 0.16, -0.2, q[2] * 0.85)), V((s_ * (q[0] - 0.03), q[1] + 0.12, q[2] * 0.95)),
                   V((s_ * q[0], q[1], q[2]))]
            IA.tubo(t, pts, lambda u: 0.088 - 0.026 * u, PELE, casco_r(64 + k, topo=0.1, g=0.06), n=4, lados=6,
                    smooth=False)
            cr_brasa(t, pts[0].lerp(pts[1], 0.56), pts[0].lerp(pts[1], 0.74), 0.084)
    pc["torax"] = t
    # ---- o abdome: o miolo (a barriga, com as duas linhas de brasa), o colar de brasa da junta, as cinco telhas com a
    # brasa em chevron debaixo de cada beira e o ferrão de osso; feito reto e depois caído em volta da junta
    ab = O.no("abdomen")
    aneis_ab = [zu_anel(z, ZU_YA + hh, ZU_YA - hh, hw) for z, hh, hw in ZU_ABD]
    O.aneis(ab, aneis_ab, PELE, carne_r(3, g=0.14), smooth=False)
    for s_ in (-1, 1):
        linhas = []
        for r in aneis_ab[1:-1]:
            tres = [r[5].lerp(r[4], 0.8), r[4], r[4].lerp(r[3], 0.12)]
            linhas.append([V((s_ * p.x, p.y, p.z)) + (V((s_ * p.x, p.y - ZU_YA, 0.0))).normalized() * 0.008
                           for p in tres])
        folha1(ab, linhas, BRASA, IA.luz_fn, V((s_ * 0.4, -1.0, 0.0)))
    ZA = Telhas([(z, ZU_YA + hh + 0.03) for z, hh, hw in ZU_ABD], [(z, hw + 0.03) for z, hh, hw in ZU_ABD],
                [(-0.33, ZU_YA - 0.1), (-1.36, ZU_YA - 0.1)], ZU_YA)
    ks = (-3, -2, -1, 0, 1, 2, 3)
    folha1(ab, [[ZA.pt(-0.34 + CR_ZIG[abs(k)] * 0.4, k, 0.004) for k in ks],
                [ZA.pt(-0.47 + CR_ZIG[abs(k)] * 0.4, k, 0.012) for k in ks]], BRASA, IA.luz_fn, V((0.0, 1.0, 0.2)))
    az = [-0.44, -0.62, -0.8, -0.98, -1.15, -1.33]
    for i in range(5):
        ZA.chapa(ab, az[i], az[i + 1], 5 + i, 0.035, primeira=i == 0, ultima=i == 4, luz=(0, 1, 2, 3), crista=0.012,
                 faixa=0.068)
    pf = [(0.0, ZU_YA - 0.06, -1.3), (0.0, ZU_YA - 0.2, -1.43), (0.0, ZU_YA - 0.37, -1.52)]
    IA.tubo(ab, pf, lambda u: 0.07 * (1.0 - u) ** 0.8 + 0.004, PELE, osso_r(pf[0], pf[-1], 0.8, 30), n=6, lados=6,
            ponta=True, smooth=False)
    pivo(ab, abd_p)
    ab.bm.transform(Matrix.Rotation(-(ZU_CAI + ZU_ABDOME), 4, "X"))
    pc["abdomen"] = ab
    pc["cabeca"] = cabeca_z(cab_p)
    pc["mandibula_e"] = presa_z("mandibula_e", 1, 85, raizes[0])
    pc["mandibula_d"] = presa_z("mandibula_d", -1, 86, raizes[1])
    for p in esq["pernas"]:
        k = p["par"]
        pc["coxa_%d" % k] = coxa_z("coxa_%d" % k, p["l1"], 10 * k + 1)
        pc["canela_%d" % k] = canela_z("canela_%d" % k, p["l2"], 10 * k + 5)
    pc["asa"] = asa_z(80)
    return pc, esq


# ================================================================ o couraçado da folha dele (relatório §294)
# A folha `tools/capturas/conceito/couracado_conceito.jpg` (348 px por metro): 2,28 m de pata a pata, 2,37 m da ponta
# das mandíbulas ao fim do casco, o alto do casco a 1,84 m e o espinho mais alto a 2,11 m, a beira do casco a 1 m, os
# quadris a 0,82 m. O domo em faixas blindadas que se cobrem como telhas a partir da mais alta (para a frente e para
# trás), com a brasa nas costuras; na frente, o escudo em chevron e a cabeça baixa debaixo dele, com as duas
# mandíbulas de osso serrilhadas; três pares de patas curtas e grossas, em coluna: a coxa quase deitada, do quadril
# (a bola com o anel de brasa, debaixo da beira do casco) ao joelho, e a canela blindada quase a prumo, com os
# espinhos de osso e o pé largo de garras curtas. As medidas estão em metros do chão (`GK`); o esqueleto fica em
# metros (a `escala` desfaz o TAMANHO de 1,6) e a origem do tórax a HK.
# O jogo (o C++ 2026121201): o tórax leva o escudo, as três faixas da frente, a barriga e os quadris; o abdome, as
# faixas de trás (ele balança de lado com o passo e levanta quando o bicho empina: as faixas dele entram por baixo
# da última do tórax); a cabeça gira na beira de trás do capuz, debaixo do escudo.
HK = 1.1  # a altura da origem do tórax (o `centro` do jogo, onde o tiro mira: o meio do casco)
CO_CABECA = 0.13  # a cabeça nasce com o focinho baixo: o jogo a ergue 0,12 rad no descanso (o Blender, 0,15)
CO_ABDOME = 0.07  # e o abdome, 0,06 (o Blender, 0,08)
CO_BOCA = 0.18  # as mandíbulas nascem fechadas: o jogo as abre 0,15 rad no descanso (o Blender, 0,18)
CO_VEL = 3.8  # a velocidade dele no C++ (m/s): o pé sobe 0,2 + 0,02 por m/s
CO_QUADRIL_FOLGA = 0.3  # o raio em volta do quadril onde a coxa encaixa na bola (fora da conta dos toques)


def co_lin(nos):
    """A função em linha reta de nó a nó (z, valor)."""
    nos = sorted(nos)

    def f(z):
        if z <= nos[0][0]:
            return nos[0][1]
        for (za, va), (zb, vb) in zip(nos, nos[1:]):
            if z <= zb:
                return va + (vb - va) * (z - za) / (zb - za)
        return nos[-1][1]
    return f


# o casco: o alto, a meia largura e a altura da linha mais larga (dali para baixo, a aba), por z
CO_TOPO = co_lin([(0.9, 1.3), (0.8, 1.44), (0.68, 1.59), (0.58, 1.68), (0.45, 1.75), (0.3, 1.79), (0.17, 1.8),
                  (0.0, 1.79), (-0.18, 1.75), (-0.35, 1.69), (-0.5, 1.6), (-0.62, 1.5), (-0.8, 1.28), (-0.95, 1.07),
                  (-1.04, 0.97)])
CO_W = co_lin([(0.9, 0.4), (0.8, 0.48), (0.68, 0.57), (0.5, 0.66), (0.36, 0.71), (0.1, 0.74), (-0.2, 0.74),
               (-0.45, 0.69), (-0.7, 0.57), (-0.9, 0.4), (-1.04, 0.23)])
CO_BEIRA = co_lin([(0.9, 1.03), (0.66, 1.08), (0.3, 1.12), (-0.5, 1.12), (-0.8, 1.06), (-1.04, 0.95)])
CO_COLS = (-1.2, -1.0, -0.78, -0.54, -0.28, 0.0, 0.28, 0.54, 0.78, 1.0, 1.2)
CO_ZIG = (0.0, 0.028, -0.022, 0.03, -0.012, 0.02)  # a costura em zigue-zague, da crista (0) à aba (5)
# as faixas: (a frente, o fim, a beira que levanta e cobre a vizinha, se a brasa vaza debaixo dela)
CO_FAIXAS_T = ((0.8, 0.64, "frente", False), (0.64, 0.376, "frente", True), (0.376, 0.02, "ambas", True),
               (0.02, -0.35, "tras", True))
CO_FAIXAS_A = ((-0.35, -0.61, "tras", True), (-0.61, -0.8, "tras", True), (-0.8, -0.95, "tras", True),
               (-0.95, -1.04, "tras", False))
# a barriga, debaixo do casco: (z, o alto, o fundo, a meia largura)
CO_MIOLO = ((0.8, 1.0, 0.8, 0.14), (0.64, 1.08, 0.62, 0.3), (0.36, 1.1, 0.52, 0.42), (0.0, 1.1, 0.5, 0.44),
            (-0.4, 1.1, 0.52, 0.42), (-0.7, 1.05, 0.6, 0.32), (-0.9, 0.98, 0.72, 0.18))
# as patas: (o quadril, onde o pé pisa, a coxa, a canela, para onde o joelho dobra). A coxa é mais longa que a do
# desenho (0,35 m): andando, o jogo leva o pé até uns 0,35 m à frente do descanso (e mais ao arrancar), e com ela
# curta a pata da frente não alcançava. O pé da frente pisa um pouco mais perto do corpo que no desenho, pelo mesmo
# motivo.
CO_PATAS = (((0.44, 0.75, 0.36), (0.89, 0.0, 0.54), 0.46, 0.72, (1.0, 0.0, 0.3)),
            ((0.48, 0.75, -0.03), (0.9, 0.0, -0.2), 0.43, 0.72, (1.0, 0.0, 0.0)),
            ((0.44, 0.75, -0.5), (0.83, 0.0, -0.92), 0.45, 0.72, (1.0, 0.0, -0.3)))


def GK(x, h, z):
    """O ponto a `h` metros do chão, no espaço do tórax do couraçado."""
    return V((x, h - HK, z))


def co_dorso(z, a, sobe=0.0, aba=0.1):
    """O casco em z: `a` da linha mais larga esquerda (−1) à crista (0) e à direita (1), `sobe` metros para fora;
    além de 1 (até 1,2), a aba que desce `aba` metros e entra. No meio a seção é em arco; na frente e atrás, em
    telhado (de frente, as beiras das faixas em chevron)."""
    w, yb = CO_W(z), CO_BEIRA(z)
    alto = CO_TOPO(z) - yb
    aa = abs(a)
    if aa <= 1.0:
        m = O.suave(0.56, 0.72, z) + O.suave(-0.74, -0.92, z)
        fx = math.sin(aa * math.pi / 2.0) * (1.0 - m) + aa * m
        fy = math.cos(aa * math.pi / 2.0) * (1.0 - m) + (1.0 - aa ** 1.5) * m
        p = GK(math.copysign(w * fx, a), yb + alto * fy, z)
    else:
        e = (aa - 1.0) / 0.2
        p = GK(math.copysign(w * (1.0 - 0.1 * e), a), yb - aba * e, z)
    if sobe:
        p += (p - GK(0.0, yb - 0.25, z)).normalized() * sobe
    return p


def co_espinho(no_, a, b, larg, sem=0, cima=None, dobra=0.0, fn=None, lados=4, esp=None):
    """O espinho barato de osso (a base, o meio e o bico), com o meio saindo `dobra` do comprimento para `cima`."""
    a, b = V(a), V(b)
    eixo = b - a
    z = eixo.normalized()
    c = V(cima) if cima is not None else (V((0.0, 1.0, 0.0)) if abs(z.y) < 0.9 else V((0.0, 0.0, 1.0)))
    x = z.cross(c).normalized()
    y = x.cross(z)
    esp = esp or larg
    t = bmesh.new()
    aneis = []
    for f, r, sai in ((0.0, 1.0, 0.0), (0.5, 0.62, dobra)):
        ce = a + eixo * f + y * sai * eixo.length
        aneis.append([t.verts.new(ce + x * math.cos(k * math.tau / lados + 0.785) * larg * r
                                  + y * math.sin(k * math.tau / lados + 0.785) * esp * r) for k in range(lados)])
    bico = t.verts.new(b)
    for k in range(lados):
        k2 = (k + 1) % lados
        t.faces.new((aneis[0][k], aneis[0][k2], aneis[1][k2], aneis[1][k]))
        t.faces.new((aneis[1][k], aneis[1][k2], bico))
    t.faces.new(list(reversed(aneis[0])))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    O.anexar(no_, t, PELE, fn or osso_r(a, b, 0.82, sem), False)


def co_faixa(no_, za, zb, sem, cobre="tras", degrau=0.06, brasa=True, aba=0.1):
    """Uma faixa do casco, de `za` (a frente) a `zb`, da aba de um lado à do outro por cima da crista. A beira que
    `cobre` (a de trás, nas faixas de trás da mais alta; a da frente, nas da frente) levanta `degrau` e passa por
    cima da vizinha; a outra afunda e entra por baixo. A `brasa` vaza debaixo da beira levantada."""
    tras = cobre != "frente"
    zf = za + (0.03 if cobre == "tras" else 0.05)
    zt = zb - (0.03 if cobre == "frente" else 0.05)
    off = V((sem * 1.7, sem * 3.3, 0.0))

    def sobe(u):
        """(0 na beira que entra, 1 na que cobre; a faixa mais alta cobre as duas vizinhas)"""
        if cobre == "ambas":
            return abs(2.0 * u - 1.0), 0.0
        v = u if tras else 1.0 - u
        return v, 0.03 * (1.0 - v) ** 2

    def ponto(u, j):
        a = CO_COLS[j]
        zig = CO_ZIG[abs(j - 5)]
        z = zf + (zt - zf) * u + zig
        v, entra = sobe(u)
        lev = degrau * v * v - entra
        if abs(a) > 1.0:
            lev *= 0.5
        q = co_dorso(z, a, lev, aba)
        if 0 < j < len(CO_COLS) - 1 and 0.0 < u < 1.0:
            q += V((q.x, 0.4, 0.0)).normalized() * 0.018 * noise.noise(q * 2.1 + off)
        return q
    grade = [[ponto(u, j) for j in range(len(CO_COLS))] for u in (0.0, 0.5, 1.0)]
    # (pouca poeira nas faces de cima: o domo é quase todo virado para o céu, e com ela o casco saía areia clara)
    base = casco_r(sem, topo=0.07, g=0.1 + 0.04 * ((sem * 7) % 3 - 1))

    def fn(co, nr):
        # (cada faixa lida sozinha: mais escura onde entra debaixo da vizinha, gasta na beira que cobre)
        c = base(co, nr)
        v = sobe(IA.limite((zf - co.z) / (zf - zt)))[0]
        return (c[0] - 0.3 * (1.0 - O.suave(0.0, 0.3, v)), IA.limite(c[1] - 0.12 * (1.0 - O.suave(0.0, 0.35, v))
                                                                   + 0.2 * O.suave(0.7, 1.0, v)), c[2], c[3])
    IA.casca(no_, grade, lambda z: CO_BEIRA(z) - 0.3 - HK, 0.045, PELE, fn, borda=0.22, smooth=False, liso_dentro=True)
    if brasa:
        zc = zb if tras else za  # (a costura; a brasa fica na vizinha, da beira que cobre para fora)
        s_ = -1.0 if tras else 1.0
        js = range(1, len(CO_COLS) - 1)
        g = [[co_dorso(zc + CO_ZIG[abs(j - 5)] - s_ * 0.03, CO_COLS[j] * 0.97, 0.004) for j in js],
             [co_dorso(zc + CO_ZIG[abs(j - 5)] + s_ * 0.085, CO_COLS[j] * 0.97, 0.012) for j in js]]
        folha1(no_, g, BRASA, IA.luz_fn, lambda p: V((p.x, 0.5, s_ * 0.4)))
    return grade


def co_espinho_casco(no_, z, a, comp, larg, sem, tras=0.2, baixo=0.0):
    """O espinho de osso do casco: sai do ponto (z, a) para fora, deitado `tras` para trás e `baixo` para baixo."""
    base = co_dorso(z, a, -0.025)
    d = ((co_dorso(z, a, 0.2) - base).normalized() + V((0.0, -baixo, -tras))).normalized()
    co_espinho(no_, base, base + d * comp, larg, sem=sem)


def co_anel(z, topo, fundo, w):
    c, rv = 0.5 * (topo + fundo), 0.5 * (topo - fundo)
    meio = [GK(w * fx, c + rv * fy, z) for fx, fy in CR_FORMA]
    return meio + [V((-p.x, p.y, p.z)) for p in reversed(meio[1:-1])]


def coxa_k(nome, L, sem):
    """A coxa: o gomo curto e grosso, quase deitado, do quadril ao joelho; o anel de brasa perto do quadril e a
    placa por cima."""
    co = O.no(nome)
    IA.tubo(co, [(0.0, 0.0, 0.0), (0.0, 0.012, L * 0.5), (0.0, 0.0, L)], lambda u: 0.104 + 0.01 * math.sin(math.pi * u),
            PELE, casco_r(sem, topo=0.1, g=0.05), n=3, lados=8, smooth=False)
    cr_brasa(co, (0.0, 0.0, 0.085), (0.0, 0.0, 0.125), 0.118)
    IA.placa(co, 0.15, L - 0.04, 0.124, 0.126, 0.12, 0.122, lambda z: 0.006, PELE, casco_r(sem + 1, topo=0.08, g=0.11),
             arco=210.0, esp=0.022, n=2, m=5, aba=0.012, sem=sem, borda=0.22, smooth=False)
    return co


def canela_k(nome, L, sem):
    """A canela: a coluna blindada, do joelho ao chão. Em cima, a bola do joelho; por fora (+Y) e pelos lados, a
    caneleira em escudo, com o espinho grande de osso no alto e os pequenos na face; embaixo, a segunda chapa, o
    casco do pé e as garras curtas de osso em leque."""
    ca = O.no(nome)
    O.bolha(ca, (0.0, 0.0, 0.0), (0.125, 0.125, 0.125), PELE, casco_r(sem, topo=0.1, g=0.05), sub=1, ruido=0.0)
    for f in ca.bm.faces:
        f.smooth = False
    IA.tubo(ca, [(0.0, 0.0, 0.0), (0.0, 0.0, L * 0.45), (0.0, 0.0, L - 0.16)], lambda u: 0.125 - 0.03 * u, PELE,
            casco_r(sem, topo=0.1, g=0.06), n=3, lados=6, secao=(1.0, 1.1), smooth=False)

    def chapa(zs, rs, angs, topo, sem_, borda=0.24, ergue=0.0):
        """Uma chapa em volta do eixo: os ângulos a partir de +Y; `topo`: o quanto a primeira linha sobe em cada
        ângulo (o bico do escudo, do lado de fora); `ergue`: a beira de baixo abre."""
        grade = []
        for i, (z, r) in enumerate(zip(zs, rs)):
            linha = []
            for j, ang in enumerate(angs):
                rr = r * (1.08 if ang == 0 else 1.0) + (ergue if i == len(zs) - 1 else 0.0)
                zz = z - (topo[j] if i == 0 else 0.0)
                linha.append(V((rr * 1.08 * math.sin(R(ang)), rr * math.cos(R(ang)), zz)))
            grade.append(linha)
        IA.casca(ca, grade, 0.0, 0.03, PELE, casco_r(sem_, topo=0.08, g=0.12), borda=borda, smooth=False,
                 liso_dentro=True)
    angs = (-128, -84, -42, 0, 42, 84, 128)
    q = L - 0.2  # (onde o casco do pé começa)
    chapa((0.03, 0.03 + 0.22 * q, 0.03 + 0.48 * q, 0.03 + 0.68 * q), (0.165, 0.178, 0.162, 0.138), angs,
          (-0.06, 0.0, 0.05, 0.1, 0.05, 0.0, -0.06), sem + 1)
    chapa((0.7 * q, 0.85 * q, q), (0.13, 0.132, 0.122), (-110, -55, 0, 55, 110), (0.0,) * 5, sem + 2, ergue=0.016)
    # os espinhos de osso: o grande no alto, para cima e para fora; dois na face de cima, um no meio
    co_espinho(ca, (0.0, 0.15, 0.06), (0.0, 0.215, -0.2), 0.052, sem=sem + 3, cima=(0.0, 1.0, 0.0))
    for s_ in (-1, 1):
        a_ = V((s_ * 0.115, 0.125, 0.06 + 0.24 * q))
        co_espinho(ca, a_, a_ + V((s_ * 0.04, 0.05, -0.065)), 0.028, sem=sem + 4)
    co_espinho(ca, (0.0, 0.165, 0.07 + 0.45 * q), (0.0, 0.23, 0.01 + 0.45 * q), 0.028, sem=sem + 5)
    # o pé: o casco largo e as garras
    zp = L - 0.2
    IA.tubo(ca, [(0.0, 0.0, zp), (0.0, 0.005, L - 0.09), (0.0, 0.01, L)], lambda u: 0.105 + 0.05 * O.suave(0.0, 0.75, u)
            - 0.012 * O.suave(0.8, 1.0, u), PELE, carne_r(sem + 6, g=0.18), n=4, lados=8, secao=(1.0, 1.08),
            smooth=False)
    for ang in (-50, 0, 50):
        dx, dy = math.sin(R(ang)) * 1.08, math.cos(R(ang))
        a_ = V((dx * 0.125, dy * 0.125 + 0.01, L - 0.1))
        b_ = V((dx * 0.245, dy * 0.245 + 0.01, L + 0.005))
        co_espinho(ca, a_, b_, 0.058, sem=sem + 7, cima=(0.0, 0.0, -1.0), dobra=0.14, esp=0.05)
    return ca


def presa_k(nome, s, sem, raiz):
    """A mandíbula de osso: a lâmina larga que sai do canto da boca para fora e para a frente e fecha para dentro
    (de frente, curva para dentro; de lado, aponta para a frente e um pouco para baixo), com a serra no gume de
    dentro."""
    m = O.no(nome)
    pts = [GK(s * 0.2, 0.74, 0.9), GK(s * 0.34, 0.7, 1.0), GK(s * 0.43, 0.62, 1.13), GK(s * 0.39, 0.53, 1.26),
           GK(s * 0.2, 0.46, 1.32)]
    n = 11
    cs = O.catmull(pts, n)
    meio = GK(s * 0.1, 0.6, 1.02)
    aneis = []
    for i, p in enumerate(cs):
        u = i / (n - 1.0)
        d = (cs[min(n - 1, i + 1)] - cs[max(0, i - 1)]).normalized()
        den = meio - p
        den = (den - d * den.dot(d)).normalized()
        lado = d.cross(den).normalized()
        w = 0.11 * (1.0 - u ** 1.7) + 0.006
        dente = 1.0 + (0.75 if i in (3, 5, 7) else 0.0) * (1.0 - 0.3 * u)
        g = 0.045 * (1.0 - u ** 1.4) + 0.005
        aneis.append([p + den * w * dente, p + lado * g, p - den * w * 0.8, p - lado * g])
    aneis.append([cs[-1] + (cs[-1] - cs[-2]).normalized() * 0.035] * 4)
    O.aneis(m, aneis, PELE, osso_r(pts[0], pts[-1], 0.75, sem), smooth=False)
    d0 = (cs[1] - cs[0]).normalized()
    IA.tubo(m, [cs[0] - d0 * 0.09, cs[0] + d0 * 0.05], 0.075, PELE, carne_r(sem, g=0.2), n=2, lados=6, smooth=False)
    bmesh.ops.translate(m.bm, vec=-V(raiz), verts=m.bm.verts)
    m.bm.transform(Matrix.Rotation(CO_CABECA, 4, "X"))
    m.bm.transform(Matrix.Rotation(-s * CO_BOCA, 4, "Y"))
    return m


def cabeca_k(pivo_):
    """A cabeça: o capuz de quinas em bico (de frente, o escudo de baixo do chevron: largo em cima, a ponta
    embaixo), que sai de baixo do escudo do tórax; por baixo dele, a carne castanha, a boca escura com as presas e
    o queixo."""
    c = O.no("cabeca")

    def pt(t, k, lev=0.0):
        """O capuz: `t` da nuca (0) ao bico (1); `k` da beira esquerda (−2) à crista (0) e à direita (2)."""
        zc = 0.7 + 0.43 * t
        hc = 1.25 - 0.4 * t ** 1.2
        hb = 0.99 - 0.07 * t - 0.1 * t * t
        w = 0.4 * (1.0 - t ** 2.2) + 0.02
        a = abs(k) / 2.0
        p = GK(math.copysign(w * a ** 0.85, k), hc + (hb - hc) * a ** 1.3, zc - 0.1 * (1.0 - t) * a ** 1.5)
        return p + V((0.0, 0.8, 0.6)) * lev
    for i, (ta, tb) in enumerate(((0.0, 0.5), (0.44, 1.0))):
        grade = []
        for u in (0.0, 0.5, 1.0):
            t = ta + (tb - ta) * u
            grade.append([pt(t, k, 0.03 * u * u if i == 0 else 0.0) for k in (-2, -1, 0, 1, 2)])
        IA.casca(c, grade, lambda z: 0.9 - HK, 0.04, PELE, casco_r(90 + i, topo=0.08, g=0.14), borda=0.25, smooth=False,
                 liso_dentro=True)
    # a carne debaixo do capuz, o queixo e a boca escura
    IA.tubo(c, [GK(0, 0.98, 0.7), GK(0, 0.93, 0.86), GK(0, 0.86, 1.0)], lambda u: 0.22 - 0.07 * u, PELE, carne_r(70),
            n=4, lados=8, secao=(0.75, 1.2), smooth=False)
    IA.tubo(c, [GK(0, 0.72, 0.72), GK(0, 0.62, 0.88), GK(0, 0.56, 1.0)], lambda u: 0.13 - 0.04 * u, PELE,
            carne_r(71, g=0.1), n=3, lados=6, secao=(0.7, 1.4), smooth=False)
    boca_c = GK(0.0, 0.67, 1.035)
    e2 = V((0.0, 0.97, 0.24))
    anel_boca = [boca_c + V((0.14 * math.cos(a), 0.0, 0.0)) + e2 * 0.105 * math.sin(a) for a in
                 (k * math.tau / 8.0 for k in range(9))]
    leque(c, anel_boca, boca_c - V((0.0, 0.0, 0.05)), PELE, IA.pinta(r=0.0, g=0.0), V((0.0, -0.2, 0.9)))
    for s_ in (-1, 1):
        for k, (x, comp) in enumerate(((0.035, 0.1), (0.095, 0.07))):  # os dentes de cima e os de baixo
            q = boca_c + V((s_ * x, 0.1, 0.03))
            co_espinho(c, q, q + V((0.0, -comp, 0.015)), 0.02, sem=72 + k, fn=osso_r(q, q + V((0.0, -comp, 0.0)), 0.9))
            q = boca_c + V((s_ * (x + 0.012), -0.1, 0.0))
            co_espinho(c, q, q + V((0.0, comp * 0.75, 0.025)), 0.018, sem=75 + k,
                       fn=osso_r(q, q + V((0.0, comp, 0.0)), 0.9))
        # a presa grande do canto, em gancho
        pts = [GK(s_ * 0.15, 0.75, 1.02), GK(s_ * 0.165, 0.66, 1.06), GK(s_ * 0.15, 0.56, 1.05)]
        IA.tubo(c, pts, lambda u: 0.03 * (1.0 - u) ** 0.8 + 0.004, PELE, osso_r(pts[0], pts[-1], 0.9, 80 + s_), n=4,
                lados=4, ponta=True, smooth=False)
    pivo(c, pivo_)
    c.bm.transform(Matrix.Rotation(CO_CABECA, 4, "X"))
    return c


def couracado():
    cab_p = GK(0.0, 1.15, 0.78)
    abd_p = GK(0.0, 1.25, -0.3)
    rc = Matrix.Rotation(CO_CABECA, 3, "X")
    raizes = [GK(s_ * 0.2, 0.74, 0.9) for s_ in (1, -1)]
    # (`_longas`: as patas já nascem no tamanho da folha, fora da PERNAS_LONGAS; `_carcaca`: a altura do tórax da
    # carcaça, de costas, com o alto do casco no chão; os dois saem do esqueleto no `montar`)
    esq = {"escala": round(1.0 / 1.6, 4), "altura": HK, "raio": 1.15, "voa": False,
           "cabeca": [round(v, 4) for v in cab_p], "abdomen": [round(v, 4) for v in abd_p],
           "mandibulas": [[round(v, 4) for v in cab_p + rc @ (r_ - cab_p)] for r_ in raizes],
           "pernas": [], "_longas": True, "_carcaca": 0.76}
    for k, (q, pe, l1, l2, dobra) in enumerate(CO_PATAS):
        q, pe = GK(*q), GK(*pe)
        j, polo = I.ik(q, pe, l1, l2, V(dobra))
        print("  pata %d: o joelho a (%.2f, %.2f, %.2f) do chão" % (k, j.x, j.y + HK, j.z))
        esq["pernas"].append({"par": k, "quadril": [round(v, 4) for v in q], "l1": l1, "l2": l2,
                              "pe": [round(v, 4) for v in pe], "polo": [round(v, 4) for v in polo.normalized()]})
    pc = {}
    # ---- o tórax: a barriga com as bolas dos quadris, o escudo da frente e as três faixas da frente do domo, com
    # os espinhos
    t = O.no("torax")
    O.aneis(t, [co_anel(*m_) for m_ in CO_MIOLO], PELE, carne_r(1, g=0.14), smooth=False)
    for s_ in (-1, 1):
        for k, pata in enumerate(CO_PATAS):
            q = pata[0]
            pts = [GK(s_ * (q[0] - 0.24), q[1] + 0.05, q[2]), GK(s_ * (q[0] - 0.1), q[1] + 0.02, q[2]),
                   GK(s_ * (q[0] + 0.02), q[1], q[2])]
            IA.tubo(t, pts, lambda u: 0.15 + 0.03 * O.suave(0.3, 1.0, u), PELE, casco_r(64 + k, topo=0.1, g=0.05),
                    n=3, lados=8, smooth=False)
    for i, (za, zb, cobre, brasa) in enumerate(CO_FAIXAS_T):
        co_faixa(t, za, zb, 1 + i, cobre, brasa=brasa, aba=(0.03, 0.04, 0.04, 0.03)[i])
    # (a brasa do segundo chevron: a faixa acesa debaixo da beira do escudo, por cima do capuz da cabeça)
    js = range(1, len(CO_COLS) - 1)
    folha1(t, [[co_dorso(0.85 + CO_ZIG[abs(j - 5)], CO_COLS[j] * 0.97, 0.015) for j in js],
               [co_dorso(0.835 + CO_ZIG[abs(j - 5)], CO_COLS[j] * 0.97, -0.06) for j in js]], BRASA, IA.luz_fn,
           V((0.0, 0.0, 1.0)))
    # (a parede escura da frente, atrás da cabeça, debaixo do escudo)
    arco = [co_dorso(0.77, a, -0.05) for a in CO_COLS]
    leque(t, arco, GK(0.0, 0.98, 0.7), PELE, IA.pinta(r=0.15, g=0.0), V((0.0, 0.0, 1.0)))
    for k, (z, tp, larg) in enumerate(((0.52, (0, 1.96, 0.47), 0.06), (0.2, (0, 2.11, 0.1), 0.085),
                                       (-0.16, (0, 2.0, -0.36), 0.08))):
        co_espinho(t, co_dorso(z, 0.0, -0.03), GK(*tp), larg, sem=40 + k, cima=(0.0, 0.0, 1.0), dobra=0.04)
    for s_ in (-1, 1):
        for k, (z, a, comp, larg, tras, baixo) in enumerate((
                (0.72, 0.55, 0.14, 0.04, -0.2, 0.0), (0.53, 0.42, 0.2, 0.05, 0.0, 0.0), (0.5, 0.68, 0.17, 0.045, 0.0, 0.0),
                (0.2, 0.36, 0.22, 0.055, 0.15, 0.0), (0.2, 0.62, 0.2, 0.05, 0.15, 0.0), (-0.14, 0.52, 0.2, 0.05, 0.5, 0.0),
                (0.26, 0.86, 0.13, 0.04, 0.4, -0.3), (-0.17, 0.9, 0.2, 0.055, 1.2, 0.3))):
            co_espinho_casco(t, z, s_ * a, comp, larg, 50 + k, tras, baixo)
    pc["torax"] = t
    # ---- o abdome: as faixas de trás do domo (de costas, os arcos de brasa), o fecho, o bico de osso de baixo e
    # os espinhos
    ab = O.no("abdomen")
    for i, (za, zb, cobre, brasa) in enumerate(CO_FAIXAS_A):
        g0 = co_faixa(ab, za, zb, 5 + i, cobre, brasa=brasa, aba=0.04 - 0.01 * (i % 2))
    leque(ab, g0[-1], GK(0.0, 0.86, -1.06), PELE, casco_r(9, g=0.2), V((0.0, 0.0, -1.0)))
    a_, b_ = GK(0.0, 0.93, -1.0), GK(0.0, 0.62, -1.09)  # o bico de osso de trás (de costas, o V claro embaixo)
    co_espinho(ab, a_, b_, 0.13, sem=61, esp=0.05, cima=(0.0, 0.0, -1.0))
    for k, (z, tp, larg) in enumerate(((-0.47, (0, 1.74, -0.66), 0.06), (-0.71, (0, 1.45, -0.87), 0.045))):
        co_espinho(ab, co_dorso(z, 0.0, -0.03), GK(*tp), larg, sem=30 + k, cima=(0.0, 0.0, 1.0), dobra=0.04)
    for s_ in (-1, 1):
        for k, (z, a, comp, larg, tras, baixo) in enumerate((
                (-0.47, 0.5, 0.18, 0.045, 0.5, 0.0), (-0.5, 0.9, 0.18, 0.05, 1.2, 0.3),
                (-0.7, 0.9, 0.15, 0.045, 1.2, 0.3), (-0.97, 0.75, 0.12, 0.04, 1.2, 0.6))):
            co_espinho_casco(ab, z, s_ * a, comp, larg, 34 + k, tras, baixo)
    pivo(ab, abd_p)
    ab.bm.transform(Matrix.Rotation(-CO_ABDOME, 4, "X"))
    pc["abdomen"] = ab
    pc["cabeca"] = cabeca_k(cab_p)
    pc["mandibula_e"] = presa_k("mandibula_e", 1, 85, raizes[0])
    pc["mandibula_d"] = presa_k("mandibula_d", -1, 86, raizes[1])
    for p in esq["pernas"]:
        k = p["par"]
        pc["coxa_%d" % k] = coxa_k("coxa_%d" % k, p["l1"], 10 * k + 1)
        pc["canela_%d" % k] = canela_k("canela_%d" % k, p["l2"], 10 * k + 5)
    return pc, esq


def passo_patas(esp):
    """Confere o passo do bicho só de patas (o couraçado), na conta do C++: as patas contra o casco (o tórax e o
    abdome, que balança de lado), a cabeça e as mandíbulas, parado, olhando para os lados, empinado e no golpe;
    cada pata contra as vizinhas do mesmo lado, com um grupo no ar e o outro no chão; e a cabeça e as mandíbulas
    contra o escudo e as patas (fora o encaixe do pescoço). O pé vai de −0,5 a 0,9 m do
    descanso para a frente, ±0,15 m para o lado e do chão a 0,28 m erguido (a 3,8 m/s o jogo o leva de uns 0,2 a
    0,35 m à frente e o ergue 0,28 m). Conta os triângulos que se cruzam, fora os do encaixe da coxa no quadril."""
    from mathutils.bvhtree import BVHTree
    d, esq = montar(esp)
    esq1 = dict(esq, escala=1.0)
    cf = PATAS_CONTA.get(esp, {})
    ergue = round(0.2 + cf.get("vel", CO_VEL) * 0.02, 2)

    def posto(nome, mg):
        t = d[nome].copy()
        t.transform(mg)
        t.faces.ensure_lookup_table()
        return t, BVHTree.FromBMesh(t)

    def toques(a, b, fora=()):
        """Os centros dos triângulos de `b` que cruzam `a`, fora os que ficam a menos de r de um ponto de `fora`."""
        out = []
        for ia, ib in a[1].overlap(b[1]):
            ca, cb = a[0].faces[ia].calc_center_median(), b[0].faces[ib].calc_center_median()
            if not any((ca - p).length < r or (cb - p).length < r for p, r in fora):
                out.append(cb)
        return out

    def caixa_txt(cs_):
        return "x %.2f a %.2f, alto %.2f a %.2f, z %.2f a %.2f" % (
            min(q.x for q in cs_), max(q.x for q in cs_), min(q.y for q in cs_), max(q.y for q in cs_),
            min(q.z for q in cs_), max(q.z for q in cs_))

    def pes_em(mexe):
        """Os pés: `mexe(par, lado)` dá (dx, sobe, dz) de cada um, a partir do descanso."""
        pes = []
        for perna in esq["pernas"]:
            for li, lado in enumerate((1, -1)):
                pl = V(perna["pe"])
                dx, sobe, dz = mexe(perna["par"], li)
                pes.append(V(((pl.x + dx) * lado, sobe, pl.z + dz)))
        return pes

    caixa = [V((1e9, 1e9, 1e9)), V((-1e9, -1e9, -1e9))]
    for nome, mg, lado in pose_jogo(esq1):
        for v in d[nome].verts:
            p = mg @ v.co
            for c in range(3):
                caixa[0][c], caixa[1][c] = min(caixa[0][c], p[c]), max(caixa[1][c], p[c])
    print("TAMANHO %s: largura %.2f, altura %.2f, comprimento %.2f (z de %.2f a %.2f)" % (
        esp, caixa[1].x - caixa[0].x, caixa[1].y, caixa[1].z - caixa[0].z, caixa[0].z, caixa[1].z))

    # ---- 1. as patas contra o corpo
    corpos = [("parado", dict(), [x * 0.1 for x in range(-4, 7)], (0.0, 0.1, 0.19, ergue)),
              ("olhando e balançando", dict(olhar=0.6, balanco=0.11, boca=0.45), [x * 0.2 for x in range(-2, 4)], (0.0, ergue)),
              ("olhando e balançando", dict(olhar=-0.6, balanco=-0.11, boca=0.45), [x * 0.2 for x in range(-2, 4)], (0.0, ergue)),
              ("empinado", dict(erg=1.0, boca=1.0), [x * 0.1 for x in range(-4, 6)], (0.0, 0.14)),
              ("no golpe", dict(erg=0.35, golpe=1.0, boca=0.5, olhar=0.3), [x * 0.1 for x in range(-4, 6)], (0.0, 0.14))]
    total, ruins, pares, alcance = 0, 0, {}, {}
    for cena_, kw, dzs, sobes in corpos:
        fixo = pose_jogo(esq1, **kw)
        corpo = [(nome, posto(nome, mg)) for nome, mg, lado in fixo if not nome.startswith(("coxa", "canela"))]
        for dz in dzs:
            for dx in (-0.15, 0.0, 0.15):
                for sobe in sobes:
                    pes = pes_em(lambda par, li: (dx, sobe, dz))
                    pose = pose_jogo(esq1, pes=pes, **kw)
                    quadris = {(nome.split("_")[-1], lado): mg.translation.copy() for nome, mg, lado in pose
                               if nome.startswith("coxa")}
                    n, k = 0, 0
                    for nome, mg, lado in pose:
                        if not nome.startswith(("coxa", "canela")):
                            continue
                        if nome.startswith("canela"):  # (o quanto falta para a garra chegar onde o pé pisa)
                            falta = (mg @ V((0.0, 0.0, esq["pernas"][int(nome[-1])]["l2"])) - pes[k]).length
                            if falta > 0.02:
                                alcance.setdefault((cena_, nome), []).append((falta, dz, dx, sobe))
                            k += 1
                        fora = [(quadris[(nome.split("_")[-1], lado)], cf.get("folga", CO_QUADRIL_FOLGA))]
                        pt = posto(nome, mg)
                        for nb, pb in corpo:
                            cs_ = toques(pt, pb, fora)
                            if cs_:
                                n += len(cs_)
                                pares.setdefault((cena_, nome, nb), []).append(
                                    "dz %.1f dx %.2f sobe %.2f lado %d (%d): %s" % (dz, dx, sobe, lado, len(cs_),
                                                                                    caixa_txt(cs_)))
                        pt[0].free()
                    total += 1
                    ruins += 1 if n else 0
        for _, p_ in corpo:
            p_[0].free()
    print("PASSO %s: %d poses, %d com a pata cruzando o casco, a cabeça ou as mandíbulas" % (esp, total, ruins))
    for (cena_, a, b), n in sorted(pares.items()):
        print("  %s: %s em %s: %d poses" % (cena_, a, b, len(n)))
        if "detalhe" in ARGS:
            for q in n[:: max(1, len(n) // 6)]:
                print("      " + q)
    for (cena_, nome), fs in sorted(alcance.items()):
        pior = max(fs)
        print("  ALCANCE %s, %s: em %d poses a garra não chega ao chão (falta até %.2f m, com dz %.1f dx %.2f sobe %.2f; "
              "a partir de dz %.1f)" % (cena_, nome, len(fs), pior[0], pior[1], pior[2], pior[3], min(f[1] for f in fs)))

    # ---- 2. cada pata contra as vizinhas: um grupo (em diagonal, como no C++) no ar e adiantado, o outro no chão
    total, ruins, pares = {}, {}, {}
    for grupo in (0, 1):
        for dz_ar in [x * 0.1 for x in range(-3, 7)]:
            for dz_chao in [x * 0.1 for x in range(-3, 7)]:
                if abs(dz_ar - dz_chao) > 0.55:
                    continue  # (os dois grupos não se afastam mais que um passo)
                # (andando a 3,8 m/s os dois grupos ficam a menos de 0,25 m um do outro, de 0,15 a 0,4 m à frente do
                # descanso; mais que isso, só arrancando e parando)
                fase = "andando" if abs(dz_ar - dz_chao) < 0.26 and min(dz_ar, dz_chao) > -0.05 else "arrancando ou parando"
                for sobe in (0.0, ergue):
                    pes = pes_em(lambda par, li: (0.0, sobe, dz_ar) if (par + li) % 2 == grupo else (0.0, 0.0, dz_chao))
                    pose = [q for q in pose_jogo(esq1, pes=pes) if q[0].startswith(("coxa", "canela"))]
                    postos = [(nome, lado, posto(nome, mg)) for nome, mg, lado in pose]
                    n = 0
                    for i, (na, la, pa) in enumerate(postos):
                        for nb, lb, pb in postos[i + 1:]:
                            if la != lb or na[-1] == nb[-1]:
                                continue  # (só as vizinhas do mesmo lado; a coxa e a canela da mesma pata se encaixam)
                            cs_ = toques(pa, pb)
                            if cs_:
                                n += len(cs_)
                                pares.setdefault((fase, na, nb), []).append(
                                    "grupo %d no ar a dz %.1f sobe %.2f, o outro a dz %.1f, lado %d (%d): %s" % (
                                        grupo, dz_ar, sobe, dz_chao, la, len(cs_), caixa_txt(cs_)))
                    for _, _, p_ in postos:
                        p_[0].free()
                    total[fase] = total.get(fase, 0) + 1
                    ruins[fase] = ruins.get(fase, 0) + (1 if n else 0)
    for fase in total:
        print("PATAS %s, %s: %d poses, %d com uma pata cruzando a vizinha" % (esp, fase, total[fase], ruins[fase]))
    for (fase, a, b), n in sorted(pares.items()):
        print("  %s: %s em %s: %d poses" % (fase, a, b, len(n)))
        if "detalhe" in ARGS:
            for q in n[:: max(1, len(n) // 6)]:
                print("      " + q)

    # ---- 3. a cabeça e as mandíbulas contra o escudo e as patas: olhando, mastigando, empinado e no golpe
    cenas = [("olhando", dict(olhar=o, boca=bo, balanco=b)) for o in (-0.6, -0.3, 0.0, 0.3, 0.6) for bo in (0.05, 0.45)
             for b in (-0.11, 0.11)]
    cenas += [("empinando", dict(erg=e, olhar=o, boca=1.0)) for e in (0.25, 0.5, 0.75, 1.0) for o in (-0.6, 0.0, 0.6)]
    cenas += [("golpe", dict(erg=e, golpe=g, boca=bo, olhar=o)) for e, g, bo in linha_do_golpe()[::2] for o in (-0.6, 0.0, 0.6)]
    conta, pares = {}, {}
    for cena_, kw in cenas:
        pose = pose_jogo(esq1, **kw)
        postos = [(nome, lado, posto(nome, mg)) for nome, mg, lado in pose]
        pescoco = [(next(mg for nome, mg, _ in pose if nome == "torax") @ cf.get("pescoco", GK(0.0, 0.95, 0.75)),
                    cf.get("pescoco_r", 0.42))]
        n = 0
        for na, la, pa in postos:
            if na not in ("cabeca", "mandibula_e", "mandibula_d"):
                continue
            for nb, lb, pb in postos:
                if nb == na or nb == "abdomen":
                    continue
                if na.startswith("mandibula") and nb in ("cabeca", "mandibula_e", "mandibula_d") and (
                        nb == "cabeca" or nb < na):
                    continue  # (a raiz da mandíbula encaixa na cabeça; o par de mandíbulas, uma vez só)
                if na == "cabeca" and nb.startswith("mandibula"):
                    continue
                cs_ = toques(pa, pb, pescoco if nb == "torax" else ())
                if cs_:
                    n += len(cs_)
                    pares.setdefault((cena_, na, nb), []).append(
                        " ".join("%s %.2f" % (k_, v_) for k_, v_ in kw.items()) + " (%d): %s" % (len(cs_), caixa_txt(cs_)))
        for _, _, p_ in postos:
            p_[0].free()
        tot, ruim = conta.get(cena_, (0, 0))
        conta[cena_] = (tot + 1, ruim + (1 if n else 0))
    for cena_, (tot, ruim) in conta.items():
        print("CABEÇA %s, %s: %d poses, %d com a cabeça ou as mandíbulas cruzando outra peça" % (
            esp, cena_, tot, ruim))
    for (cena_, a, b), n in sorted(pares.items()):
        print("  %s: %s em %s: %d poses" % (cena_, a, b, len(n)))
        if "detalhe" in ARGS:
            for q in n[:: max(1, len(n) // 6)]:
                print("      " + q)
    if "sofotos" in ARGS or "semfotos" not in ARGS:
        fotos_das_patas(esp)


def fotos_das_patas(esp):
    """As fotos da folha do passo do bicho só de patas, na conta do jogo: quatro fases do passo (os dois grupos em
    diagonal) e o golpe (parado, empinado e mordendo), de três quartos e de lado."""
    os.makedirs(SAIDA, exist_ok=True)
    K.limpar_cena()
    sc = cena("deserto")
    sc.cycles.samples = 32
    sc.render.resolution_x, sc.render.resolution_y = 780, 620
    sc.render.film_transparent = True
    for o in list(sc.collection.objects):
        if o.type == "MESH":
            bpy.data.objects.remove(o)
    obs, esq, _ = construir_foto(esp)
    esq1 = dict(esq, escala=1.0)
    cf = PATAS_CONTA.get(esp, {})
    ergue = round(0.2 + cf.get("vel", CO_VEL) * 0.02, 2)

    def foto(nome, **kw):
        vistos = []
        for peca, mg, _ in pose_jogo(esq1, **kw):
            ob = bpy.data.objects.new(peca + "_v", obs[peca].data)
            sc.collection.objects.link(ob)
            ob.matrix_world = I.G2B @ mg @ I.G2B_INV
            vistos.append(ob)
        IA.render(sc, nome)
        for o in vistos:
            bpy.data.objects.remove(o)
    IA.camera(sc, *cf.get("cam34", ((3.5, 2.5, 3.9), (0.0, 0.92, 0.1))), 40.0)
    for n, (grupo, dz_ar, sobe, dz_chao) in enumerate(((0, 0.3, ergue, 0.25), (0, 0.6, 0.08, 0.2), (1, 0.3, ergue, 0.25),
                                                       (1, -0.2, ergue, 0.3))):
        pes = []
        for perna in esq["pernas"]:
            for li, lado in enumerate((1, -1)):
                pl = V(perna["pe"])
                no_ar = (perna["par"] + li) % 2 == grupo
                pes.append(V((pl.x * lado, sobe if no_ar else 0.0, pl.z + (dz_ar if no_ar else dz_chao))))
        foto("passo_%s_%d" % (esp, n + 1), pes=pes)
    linha = linha_do_golpe()
    arma = max(linha, key=lambda q: q[0])
    bate = max(linha, key=lambda q: q[1])
    for nome, kw in (("parado", {}), ("empinado", dict(erg=arma[0], golpe=arma[1], boca=arma[2])),
                     ("golpe", dict(erg=bate[0], golpe=bate[1], boca=bate[2]))):
        IA.camera(sc, *cf.get("cam34g", ((3.5, 2.2, 4.1), (0.0, 0.95, 0.2))), 40.0)
        foto("golpe_%s_%s_34" % (esp, nome), **kw)
        IA.camera(sc, *cf.get("lado", ((7.2, 1.2, 0.2), (0.0, 1.0, 0.2))), 40.0)
        foto("golpe_%s_%s_lado" % (esp, nome), **kw)
    if "crias" in cf:  # (onde o jogo solta as crias: o círculo no chão e o ponto do aviso)
        z_, r_, h_ = cf["crias"]
        mat = bpy.data.materials.new("_marca")
        mat.use_nodes = True
        nt = mat.node_tree
        nt.nodes.clear()
        em, sai = nt.nodes.new("ShaderNodeEmission"), nt.nodes.new("ShaderNodeOutputMaterial")
        em.inputs[0].default_value, em.inputs[1].default_value = (0.25, 1.0, 0.45, 1.0), 4.0
        nt.links.new(em.outputs[0], sai.inputs[0])
        bpy.ops.mesh.primitive_torus_add(major_radius=r_, minor_radius=0.018, major_segments=64, minor_segments=6,
                                         location=(I.G2B @ Matrix.Translation(V((0.0, 0.02, z_)))).translation)
        anel = bpy.context.object
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.07, location=(I.G2B @ Matrix.Translation(V((0.0, h_, z_)))).translation)
        bola = bpy.context.object
        for o in (anel, bola):
            o.data.materials.append(mat)
        IA.camera(sc, (9.6, 1.6, -0.5), (0.0, 1.2, -0.5), 40.0)
        foto("crias_%s_lado" % esp)
        IA.camera(sc, (4.2, 3.0, -5.4), (0.0, 1.0, -0.8), 40.0)
        foto("crias_%s_34" % esp)
        for o in (anel, bola):
            bpy.data.objects.remove(o)


# ================================================================ a matriarca da folha dele (relatório §296)
# A folha `tools/capturas/conceito/matriz_conceito.jpg` (348 px por metro): 2,16 m de pata a pata, 2,43 m da ponta das
# mandíbulas ao fim do abdome, o alto do casco a 2,36 m e o espinho mais alto a 2,68 m. O tórax em telhas com a brasa
# nas costuras e os espinhos grandes de osso no alto; a cabeça em cunha debaixo do capuz, com a linha de brasa em V,
# a boca de dentes e as duas mandíbulas de osso serrilhadas; atrás, o saco de crias: a bolsa acesa em favo, com as
# chapas em chevron descendo por cima e por trás dela; quatro pares de patas compridas, do quadril debaixo do tórax
# ao joelho alto de espinhos e daí à garra longa de osso. As medidas estão em metros do chão (`GM`); o esqueleto fica
# em metros (a `escala` desfaz o TAMANHO de 1,71) e a origem do tórax a HM.
# O jogo (o C++ 2026121201): o saco e as chapas dele são o abdome (balança de lado com o passo e levanta quando ela
# empina); as crias saem a 1,4 m atrás do centro, no chão, e o aviso a 1 m de altura (`cuidar_matrizes`).
HM = 1.6  # a altura da origem do tórax (o `centro` do jogo, onde o tiro mira)
MA_CABECA = 0.13  # a cabeça nasce com o focinho baixo: o jogo a ergue 0,12 rad no descanso (o Blender, 0,13)
MA_ABDOME = 0.07  # e o abdome, 0,06 (o Blender, 0,08)
MA_BOCA = 0.18  # as mandíbulas nascem fechadas: o jogo as abre 0,15 rad no descanso (o Blender, 0,18)
MA_VEL = 2.8  # a velocidade dela no C++ (m/s): o pé sobe 0,2 + 0,02 por m/s
MA_SACO = ((0.0, 1.25, -0.75), (0.385, 0.45, 0.44))  # o saco: o centro (do chão) e os raios
# o miolo do tórax: (z, o alto, o fundo, a meia largura), do chão
MA_MIOLO = ((0.74, 2.0, 1.55, 0.24), (0.5, 2.18, 1.38, 0.36), (0.2, 2.28, 1.32, 0.4), (-0.1, 2.24, 1.32, 0.4),
            (-0.35, 2.08, 1.38, 0.36), (-0.52, 1.9, 1.5, 0.22))
# as patas: o quadril (x, a altura, z); o pé (x, z); o joelho (a distância do quadril, a altura). A pata dobra, no
# jogo, no tornozelo (o anel aceso): o joelho alto é um canto rígido da peça de cima
MA_PATAS = (((0.38, 1.34, 0.42), (0.8, 0.8), (0.5, 1.75)),
            ((0.38, 1.33, 0.16), (0.86, 0.19), (0.44, 1.56)),
            ((0.38, 1.33, -0.1), (0.82, -0.49), (0.5, 1.75)),
            ((0.38, 1.34, -0.4), (0.8, -1.0), (0.46, 1.55)))
MA_TORNOZELO = (0.16, 0.72)  # o tornozelo: o quanto fica para fora do pé e a altura
# as chapas do saco: (de onde, até onde, a meia largura), em graus em volta do saco (0 no alto, 90 atrás)
MA_CHAPAS = ((-38, -12, 50), (-9, 17, 58), (20, 44, 55), (47, 70, 46), (73, 96, 40), (99, 120, 36), (123, 142, 30))


def GM(x, h, z):
    """O ponto a `h` metros do chão, no espaço do tórax."""
    return V((x, h - HM, z))


def ma_saco(phi, psi, k=1.0):
    """O ponto do saco: `phi` em volta dele, do alto (0) para trás (90°) e para baixo; `psi` para o lado; `k` vezes
    o raio (as chapas ficam por fora)."""
    c, r = MA_SACO
    return GM(c[0] + r[0] * k * math.sin(psi), c[1] + r[1] * k * math.cos(psi) * math.cos(phi),
              c[2] - r[2] * k * math.cos(psi) * math.sin(phi))


def ma_laje(no_, fa, fb, larg, sem, bico=4.0, lev=0.05, k0=1.07, esp=0.045, m=7):
    """Uma chapa blindada sobre o saco, de `fa` a `fb` (graus): grossa, em chevron (o meio adiantado `bico` graus), a
    beira de trás levantada `lev`."""
    fa, fb, larg, bico = R(fa), R(fb), R(larg), R(bico)

    def ponto(u, j, dentro):
        f = j / (m - 1.0) * 2.0 - 1.0
        phi = fa + (fb - fa) * u + bico * (1.0 - abs(f)) * (0.4 + 0.6 * u)
        return ma_saco(phi, larg * f, k0 + lev * u * u - (esp if dentro else 0.0))
    us = (0.0, 0.5, 1.0)
    t = bmesh.new()
    fora = [[t.verts.new(ponto(u, j, False)) for j in range(m)] for u in us]
    den = [[t.verts.new(ponto(u, j, True)) for j in range(m)] for u in us]
    for i in range(len(us) - 1):
        for j in range(m - 1):
            t.faces.new((fora[i][j], fora[i + 1][j], fora[i + 1][j + 1], fora[i][j + 1]))
            t.faces.new((den[i][j], den[i][j + 1], den[i + 1][j + 1], den[i + 1][j]))
        for j in (0, m - 1):
            t.faces.new((fora[i][j], fora[i + 1][j], den[i + 1][j], den[i][j]))
    for j in range(m - 1):
        for i in (0, len(us) - 1):
            t.faces.new((fora[i][j], fora[i][j + 1], den[i][j + 1], den[i][j]))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    O.anexar(no_, t, PELE, casco_r(sem, topo=0.2, g=0.15 + 0.05 * ((sem * 7) % 3 - 1)), False)


def ma_favo(no_, sem, larg=0.011):
    """O favo do saco: as paredes escuras das células (o dual de uma esfera de triângulos: pentágonos e hexágonos),
    em fitas deitadas na bolsa acesa. Fora as de cima, que ficam debaixo das chapas."""
    c, r = MA_SACO
    ico = bmesh.new()
    bmesh.ops.create_icosphere(ico, subdivisions=3, radius=1.0)
    ico.faces.ensure_lookup_table()
    t = bmesh.new()

    def no_saco(u, k):
        return GM(c[0] + r[0] * k * u.x, c[1] + r[1] * k * u.y, c[2] + r[2] * k * u.z)
    for e in ico.edges:
        if len(e.link_faces) != 2:
            continue
        a, b = (f.calc_center_median().normalized() for f in e.link_faces)
        meio = (a + b).normalized()
        if meio.y > 0.62 and meio.z > -0.75:
            continue
        lado = (b - a).cross(meio).normalized() * larg
        pa, pb = no_saco(a, 1.012), no_saco(b, 1.012)
        vs = [t.verts.new(p) for p in (pa - lado, pb - lado, pb + lado, pa + lado)]
        f = t.faces.new(vs)
        f.normal_update()
        if f.normal.dot(V((meio.x * r[0], meio.y * r[1], meio.z * r[2]))) < 0.0:
            f.normal_flip()
    ico.free()
    O.anexar(no_, t, PELE, zu_escuro(sem), False)


def ma_brasa_losango(no_, a, b, larg, cima):
    """A fresta de brasa: o losango aceso de `a` a `b`, virado para `cima`."""
    a, b, cima = V(a), V(b), V(cima)
    lado = (b - a).cross(cima).normalized() * larg
    meio = (a + b) * 0.5
    leque(no_, [a, meio + lado, b, meio - lado, a], meio + cima * 0.004, BRASA, IA.luz_fn, cima)


def ma_pata(k):
    """Os pontos da pata `k`, no espaço do tórax: o quadril, o joelho, o tornozelo e a ponta da garra. O joelho e o
    tornozelo ficam no plano a prumo que passa pelo quadril e pelo pé."""
    q3, pe2, (rk, hk) = MA_PATAS[k]
    q, pe = GM(*q3), GM(pe2[0], 0.0, pe2[1])
    u = V((pe.x - q.x, 0.0, pe.z - q.z))
    dist = u.length
    u.normalize()
    j = q + u * rk + V((0.0, hk - q3[1], 0.0))
    a = q + u * (dist + MA_TORNOZELO[0]) + V((0.0, MA_TORNOZELO[1] - q3[1], 0.0))
    return q, j, a, pe


def coxa_m(nome, k, sem):
    """A pata de cima, rígida, do quadril ao tornozelo (onde ela dobra no jogo): a coxa grossa sobe até o joelho alto,
    com os espinhos de osso, e a canela comprida desce até o anel aceso do tornozelo; as frestas de brasa nos lados.
    No espaço da peça: +z do quadril ao tornozelo, +y para o lado do joelho."""
    q, j, a, pe = ma_pata(k)
    L = (a - q).length
    ez = (a - q) / L
    kz = (j - q).dot(ez)
    ey = ((j - q) - ez * kz).normalized()
    K, A = V((0.0, (j - q).dot(ey), kz)), V((0.0, 0.0, L))
    up = V((0.0, ey.y, ez.y)).normalized()  # (o "para cima" do mundo, no plano da peça)
    co = O.no(nome)
    esc = casco_r(sem, topo=0.1, g=0.06)
    IA.tubo(co, [V((0.0, 0.0, 0.0)), K * 0.5, K], lambda u_: 0.092 + 0.012 * u_ + 0.02 * math.sin(math.pi * u_), PELE, esc, n=4,
            lados=6, cima=(1.0, 0.0, 0.0), smooth=False)
    O.bolha(co, K, (0.122, 0.122, 0.122), PELE, casco_r(sem + 1, topo=0.2, g=0.14), sub=1, ruido=0.0)
    d = (A - K).normalized()
    fora = V((0.0, d.z, -d.y))
    meio = K.lerp(A, 0.5) + fora * 0.03

    def raio(u_):
        return 0.112 - 0.048 * u_ ** 0.8
    IA.tubo(co, [K, meio, A], raio, PELE, casco_r(sem + 2, topo=0.1, g=0.08), n=6, lados=6, cima=(1.0, 0.0, 0.0),
            smooth=False)
    t_ = K.normalized()
    nt = V((0.0, t_.z, -t_.y))
    if nt.dot(up) < 0.0:
        nt = -nt
    cr_espinho(co, K + up * 0.07, K + up * 0.29 + fora * 0.05, 0.05, sem=sem, dobra=0.04)
    b = K + d * 0.15 + fora * 0.08
    cr_espinho(co, b, b + up * 0.19 + fora * 0.07, 0.038, sem=sem + 1, dobra=0.04)
    b = K + d * 0.33 + fora * 0.085
    cr_espinho(co, b, b + up * 0.12 + fora * 0.06, 0.028, sem=sem + 3)
    b = K * 0.62 + nt * 0.09
    cr_espinho(co, b, b + nt * 0.12 + t_ * 0.07, 0.03, sem=sem + 2)
    for s_ in (-1, 1):
        ma_brasa_losango(co, K * 0.3 + V((s_ * 0.112, 0.0, 0.0)), K * 0.78 + V((s_ * 0.112, 0.0, 0.0)), 0.016,
                         (s_, 0.0, 0.0))
        p1, p2 = K.lerp(A, 0.1) + fora * 0.01, K.lerp(A, 0.42) + fora * 0.02
        ma_brasa_losango(co, p1 + V((s_ * (raio(0.1) + 0.006), 0.0, 0.0)), p2 + V((s_ * (raio(0.42) + 0.006), 0.0, 0.0)),
                         0.014, (s_, 0.0, 0.0))
    cr_brasa(co, A - d * 0.06, A - d * 0.012, 0.072, cima=(1.0, 0.0, 0.0))
    return co


def canela_m(nome, L, sem):
    """A garra longa de osso, do tornozelo ao chão, curva para dentro, com o punho escuro em cima."""
    ca = O.no(nome)
    IA.tubo(ca, [(0.0, 0.0, -0.03), (0.0, 0.0, 0.07)], 0.07, PELE, zu_escuro(sem), n=2, lados=6, smooth=False)
    pts = [(0.0, 0.0, 0.04), (0.0, 0.035, L * 0.35), (0.0, 0.025, L * 0.7), (0.0, -0.05, L)]
    IA.tubo(ca, pts, lambda u_: 0.06 * (1.0 - u_) ** 0.75 + 0.005, PELE, osso_r(pts[0], pts[-1], 0.88, sem), n=8,
            lados=6, secao=(1.0, 0.75), ponta=True, smooth=False)
    return ca


def presa_m(nome, s, sem, raiz):
    """A mandíbula de osso: sai do canto da boca para fora e para a frente e fecha em gancho para dentro, com a serra
    no gume de dentro."""
    m = O.no(nome)
    pts = [GM(s * 0.18, 1.6, 0.86), GM(s * 0.28, 1.54, 1.0), GM(s * 0.3, 1.47, 1.12), GM(s * 0.23, 1.41, 1.2),
           GM(s * 0.11, 1.37, 1.23)]
    n = 11
    cs = O.catmull(pts, n)
    meio = GM(0.0, 1.52, 0.96)
    aneis = []
    for i, p in enumerate(cs):
        u = i / (n - 1.0)
        d = (cs[min(n - 1, i + 1)] - cs[max(0, i - 1)]).normalized()
        den = meio - p
        den = (den - d * den.dot(d)).normalized()
        lado = d.cross(den).normalized()
        w = 0.078 * (1.0 - u ** 1.7) + 0.008
        dente = 1.0 + (0.9 if i in (3, 5, 7) else 0.0) * (1.0 - 0.3 * u)
        g = 0.04 * (1.0 - u ** 1.4) + 0.006
        aneis.append([p + den * w * dente, p + lado * g, p - den * w * 0.8, p - lado * g])
    aneis.append([cs[-1] + (cs[-1] - cs[-2]).normalized() * 0.04] * 4)
    O.aneis(m, aneis, PELE, osso_r(pts[0], pts[-1], 0.75, sem), smooth=False)
    d0 = (cs[1] - cs[0]).normalized()
    IA.tubo(m, [cs[0] - d0 * 0.09, cs[0] + d0 * 0.06], 0.07, PELE, carne_r(sem, g=0.2), n=2, lados=6, smooth=False)
    bmesh.ops.translate(m.bm, vec=-V(raiz), verts=m.bm.verts)
    m.bm.transform(Matrix.Rotation(MA_CABECA, 4, "X"))
    m.bm.transform(Matrix.Rotation(-s * MA_BOCA, 4, "Y"))
    return m


def cabeca_m(pivo_):
    """A cabeça: a cunha blindada de quinas, em duas chapas, do focinho à nuca (que entra debaixo do capuz), com a
    linha de brasa em V entre elas; por baixo, a carne, a boca escura e os dentes de osso."""
    c = O.no("cabeca")
    W = curva([(0.0, 0.06), (0.3, 0.16), (0.65, 0.23), (1.0, 0.25)])

    def pt(t, k, lev=0.0):
        """O elmo: `t` do focinho (0) à nuca (1); `k` da beira esquerda (−2) à crista (0) e à direita (2)."""
        zc, hc = 1.03 - 0.36 * t, 1.72 + 0.33 * t ** 0.9 - HM
        hb = 1.6 + 0.08 * t - HM
        a = abs(k) / 2.0
        p = V((math.copysign(W(t) * a ** 0.7, k), hc + (hb - hc) * a ** 2.2, zc - 0.06 * a))
        return p + V((0.0, 0.8, -0.6)) * lev

    def sobe(u, k):
        return 0.035 * u * u * (1.0 if k == 0 else 0.5)
    ks = (-2, -1, 0, 1, 2)
    for i, (ta, tb) in enumerate(((0.0, 0.56), (0.5, 1.0))):
        grade = []
        for u in (0.0, 0.5, 1.0):
            t = ta + (tb - ta) * u
            grade.append([pt(t + (0.07 * u * u if k == 0 else 0.0), k, sobe(u, k)) for k in ks])
        IA.casca(c, grade, lambda z: 1.72 - HM, 0.035, PELE, casco_r(90 + i, topo=0.2, g=0.2), borda=0.25, smooth=False,
                 liso_dentro=True)
    folha1(c, [[pt(0.55 + (0.07 if k == 0 else 0.0), k, 0.012) for k in ks],
               [pt(0.63 + (0.07 if k == 0 else 0.0), k, 0.008) for k in ks]], BRASA, IA.luz_fn, V((0.0, 0.8, 0.6)))
    IA.tubo(c, [GM(0, 1.84, 0.66), GM(0, 1.75, 0.84), GM(0, 1.67, 0.98)], lambda u: 0.2 - 0.1 * u, PELE, carne_r(70),
            n=4, lados=8, secao=(1.1, 0.85), smooth=False)
    IA.tubo(c, [GM(0, 1.6, 0.68), GM(0, 1.52, 0.84), GM(0, 1.48, 0.95)], lambda u: 0.13 - 0.05 * u, PELE,
            carne_r(71, g=0.1), n=3, lados=6, secao=(1.2, 0.7), smooth=False)
    boca_c = GM(0.0, 1.565, 0.975)
    e2 = V((0.0, 0.94, 0.34))
    anel_boca = [boca_c + V((0.12 * math.cos(a), 0.0, 0.0)) + e2 * 0.085 * math.sin(a) for a in
                 (k * math.tau / 8.0 for k in range(9))]
    leque(c, anel_boca, boca_c - V((0.0, 0.0, 0.05)), PELE, IA.pinta(r=0.0, g=0.0), V((0.0, -0.3, 0.9)))
    for s_ in (-1, 1):
        for k, (x, comp) in enumerate(((0.03, 0.11), (0.075, 0.08), (0.11, 0.05))):  # os dentes de cima e os de baixo
            q = boca_c + V((s_ * x, 0.078, 0.03))
            cr_espinho(c, q, q + V((0.0, -comp, 0.02)), 0.018, sem=72 + k, fn=osso_r(q, q + V((0.0, -comp, 0.0)), 0.9))
            if k < 2:
                q = boca_c + V((s_ * (x + 0.02), -0.078, 0.0))
                cr_espinho(c, q, q + V((0.0, comp * 0.7, 0.03)), 0.016, sem=75 + k,
                           fn=osso_r(q, q + V((0.0, comp, 0.0)), 0.9))
    pivo(c, pivo_)
    c.bm.transform(Matrix.Rotation(MA_CABECA, 4, "X"))
    return c


def matriz():
    cab_p = GM(0.0, 1.85, 0.7)
    abd_p = GM(0.0, 1.75, -0.45)
    rc = Matrix.Rotation(MA_CABECA, 3, "X")
    raizes = [GM(s_ * 0.18, 1.6, 0.86) for s_ in (1, -1)]
    # (`_longas`: as patas já nascem no tamanho da folha, fora da PERNAS_LONGAS; `_carcaca`: a altura do tórax da
    # carcaça, de costas sobre o casco)
    esq = {"escala": round(1.0 / 1.71, 4), "altura": HM, "raio": 1.1, "voa": False,
           "cabeca": [round(v, 4) for v in cab_p], "abdomen": [round(v, 4) for v in abd_p],
           "mandibulas": [[round(v, 4) for v in cab_p + rc @ (r_ - cab_p)] for r_ in raizes],
           "pernas": [], "_longas": True, "_carcaca": 0.85}
    for k in range(len(MA_PATAS)):
        q, j, a, pe = ma_pata(k)
        esq["pernas"].append({"par": k, "quadril": [round(v, 4) for v in q], "l1": round((a - q).length, 4),
                              "l2": round((pe - a).length, 4), "pe": [round(v, 4) for v in pe],
                              "polo": [round(v, 4) for v in (j - q).normalized()]})
    pc = {}
    # ---- o tórax: o miolo, as cinco telhas (a primeira é o capuz da cabeça) com a brasa nas costuras, os espinhos
    # de osso e os tocos dos quadris (com o anel de brasa)
    t = O.no("torax")
    O.aneis(t, [zu_anel(z, a - HM, f - HM, w) for z, a, f, w in MA_MIOLO], PELE, carne_r(1, g=0.12), smooth=False)
    O.bolha(t, abd_p, (0.26, 0.24, 0.2), PELE, zu_escuro(4), sub=1, ruido=0.0)

    def hm(nos):
        return [(z, h - HM) for z, h in nos]
    ZT = Telhas(hm([(0.78, 2.12), (0.6, 2.24), (0.4, 2.32), (0.15, 2.36), (-0.1, 2.3), (-0.3, 2.14), (-0.5, 1.98)]),
                [(0.78, 0.3), (0.55, 0.4), (0.2, 0.455), (-0.1, 0.455), (-0.35, 0.42), (-0.5, 0.36)],
                hm([(0.78, 1.94), (0.4, 1.96), (-0.1, 1.96), (-0.5, 1.92)]), 1.85 - HM)
    tz = [0.78, 0.56, 0.3, 0.02, -0.24, -0.5]
    for i in range(5):
        ZT.chapa(t, tz[i], tz[i + 1], 1 + i, 0.06, primeira=i == 0, ultima=i == 4, luz=(1, 2, 3), crista=0.02)
    # (a parede escura da frente do capuz, por cima da cabeça, e a linha de brasa debaixo da beira dele)
    leque(t, [ZT.pt(0.765, k * 0.5, -0.04) for k in range(-8, 9)], GM(0.0, 1.9, 0.7), PELE, IA.pinta(r=0.15, g=0.0),
          V((0.0, 0.0, 1.0)))
    folha1(t, [[ZT.pt(0.785, k * 0.5, -0.004) for k in range(-6, 7)], [ZT.pt(0.772, k * 0.5, -0.07) for k in range(-6, 7)]],
           BRASA, IA.luz_fn, V((0.0, 0.0, 1.0)))
    for k, (z, tp, larg) in enumerate(((0.45, (0.0, 2.5, 0.36), 0.05), (0.16, (0.0, 2.68, -0.04), 0.085),
                                       (-0.34, (0.0, 2.2, -0.58), 0.05))):
        cr_espinho(t, ZT.pt(z, 0.0, -0.03), GM(*tp), larg, sem=40 + k, dobra=0.05)
    for s_ in (-1, 1):
        for k, (z, kk, tp, larg) in enumerate(((-0.12, 1.0, (0.36, 2.52, -0.38), 0.075), (0.4, 0.9, (0.18, 2.42, 0.36), 0.045),
                                               (0.08, 2.2, (0.5, 2.24, -0.04), 0.05), (0.66, 1.6, (0.26, 2.09, 0.84), 0.034))):
            cr_espinho(t, ZT.pt(z, s_ * kk, -0.03), GM(s_ * tp[0], tp[1], tp[2]), larg, sem=44 + k, dobra=0.05)
        for k, (z, kk, d, larg) in enumerate(((0.36, 2.9, (0.12, 0.04, 0.03), 0.032), (-0.05, 3.0, (0.1, 0.05, -0.07), 0.034),
                                              (-0.3, 3.0, (0.08, 0.04, -0.1), 0.03))):
            b = ZT.pt(z, s_ * kk, -0.02)
            cr_espinho(t, b, b + V((s_ * d[0], d[1], d[2])), larg, sem=50 + k)
        for k, (q, pe, j) in enumerate(MA_PATAS):
            pts = [GM(s_ * 0.2, 1.48, q[2] * 0.9), GM(s_ * (q[0] - 0.03), q[1] + 0.06, q[2] * 0.97), GM(s_ * q[0], q[1], q[2])]
            IA.tubo(t, pts, lambda u: 0.12 - 0.03 * u, PELE, casco_r(64 + k, topo=0.1, g=0.06), n=4, lados=6,
                    smooth=False)
            cr_brasa(t, pts[0].lerp(pts[1], 0.55), pts[0].lerp(pts[1], 0.75), 0.112)
    pc["torax"] = t
    # ---- o abdome: o saco de crias aceso, com o favo; a cintura escura; as chapas em chevron por cima e por trás, as
    # do peito na frente; os espinhos de osso
    ab = O.no("abdomen")
    c_, r_ = MA_SACO
    O.bolha(ab, GM(*c_), r_, BRASA, IA.luz_fn, sub=2, ruido=0.0)
    ma_favo(ab, 20)
    IA.tubo(ab, [GM(0, 1.74, -0.4), GM(0, 1.66, -0.52), GM(0, 1.56, -0.62)], lambda u: 0.2 + 0.06 * u, PELE,
            carne_r(3, g=0.14), n=3, lados=8, smooth=False)
    for i, (fa, fb, larg) in enumerate(MA_CHAPAS):
        ma_laje(ab, fa, fb, larg, 5 + i)
    for i, (fa, fb, larg) in enumerate(((-126, -106, 20), (-104, -84, 26), (-82, -62, 30))):  # o peito, em V para baixo
        ma_laje(ab, fa, fb, larg, 14 + i, bico=-5.0, lev=0.0, k0=1.06, esp=0.04, m=5)
    for k, (phi, comp, larg, tras) in enumerate(((-24, 0.2, 0.05, 0.0), (6, 0.22, 0.055, 0.5), (33, 0.2, 0.05, 0.5),
                                                 (60, 0.14, 0.045, 0.4), (86, 0.08, 0.04, 0.2), (111, 0.1, 0.036, -0.2),
                                                 (134, 0.16, 0.04, -0.6))):
        b = ma_saco(R(phi), 0.0, 1.08)
        d = (b - GM(*c_)).normalized()
        d = (d + V((0.0, 0.25 * tras, -0.5 * abs(tras)))).normalized()
        cr_espinho(ab, b, b + d * comp, larg, sem=30 + k, dobra=0.04)
    for s_ in (-1, 1):
        for k, (phi, psi, comp, larg) in enumerate(((4, 50, 0.07, 0.03), (32, 48, 0.07, 0.03), (58, 44, 0.1, 0.03),
                                                    (84, 38, 0.11, 0.03), (109, 34, 0.1, 0.028))):
            b = ma_saco(R(phi), s_ * R(psi), 1.09)
            d = (b - GM(*c_)).normalized()
            cr_espinho(ab, b, b + (d + V((0.0, 0.0, -0.4))).normalized() * comp, larg, sem=38 + k)
        b = ma_saco(R(168), s_ * R(14), 1.0)  # (os dois de baixo)
        cr_espinho(ab, b, b + V((s_ * 0.02, -0.13, -0.03)), 0.03, sem=46)
    pivo(ab, abd_p)
    ab.bm.transform(Matrix.Rotation(-MA_ABDOME, 4, "X"))
    pc["abdomen"] = ab
    pc["cabeca"] = cabeca_m(cab_p)
    pc["mandibula_e"] = presa_m("mandibula_e", 1, 85, raizes[0])
    pc["mandibula_d"] = presa_m("mandibula_d", -1, 86, raizes[1])
    for p in esq["pernas"]:
        k = p["par"]
        pc["coxa_%d" % k] = coxa_m("coxa_%d" % k, k, 10 * k + 1)
        pc["canela_%d" % k] = canela_m("canela_%d" % k, p["l2"], 10 * k + 5)
    return pc, esq


# o `passo_patas` de cada espécie só de patas: a velocidade no C++, a folga do encaixe da coxa no quadril, o pescoço
# (o ponto no tórax e o raio do encaixe da cabeça), as câmeras das fotos e, na matriarca, onde as crias saem
PATAS_CONTA = {
    "matriz": {"vel": MA_VEL, "folga": 0.26, "pescoco": GM(0.0, 1.9, 0.72), "pescoco_r": 0.5,
               "cam34": ((4.4, 3.2, 5.0), (0.0, 1.3, -0.1)), "cam34g": ((4.4, 3.0, 5.2), (0.0, 1.35, 0.0)),
               "lado": ((9.6, 1.6, -0.1), (0.0, 1.3, -0.1)), "crias": (-1.4, 0.9, 1.0)},
}


ESPECIES = {"rastejador": rastejador, "corredor": corredor, "cuspidor": cuspidor, "zumbidor": zumbidor,
            "couracado": couracado, "matriz": matriz}
# os triângulos de cada peça (o desbaste só passa de 1,25 vez isto)
ALVO = {
    "rastejador": {"torax": 1700, "abdomen": 1400, "cabeca": 700, "mandibula": 260, "coxa": 220, "canela": 320},
    "corredor": {"torax": 2400, "abdomen": 1500, "cabeca": 1000, "mandibula": 260, "coxa": 260, "canela": 360,
                 "braco": 220, "foice": 360},
    "cuspidor": {"torax": 2200, "abdomen": 2400, "cabeca": 900, "mandibula": 240, "coxa": 260, "canela": 360,
                 "cauda": 900},
    "zumbidor": {"torax": 1700, "abdomen": 1700, "cabeca": 700, "mandibula": 200, "coxa": 200, "canela": 280,
                 "asa": 400},
    "couracado": {"torax": 2600, "abdomen": 1800, "cabeca": 900, "mandibula": 240, "coxa": 420, "canela": 420},
    "matriz": {"torax": 2400, "abdomen": 3000, "cabeca": 800, "mandibula": 240, "coxa": 300, "canela": 380},
}
CARCACA_FACES = 750
TAMANHO = {"corredor": 1.22, "zumbidor": 1.27, "couracado": 1.6, "cuspidor": 1.38, "rastejador": 1.44,
           "matriz": 1.71}  # (o `EnxameNo.TAMANHO`)


def alvo(esp, peca):
    a = ALVO[esp]
    for k in (peca, peca.split("_")[0]):
        if k in a:
            return a[k]
    return 600


# ================================================================ do Blender para o jogo

def rabo_quadros(esq, giros=None, curvas=None):
    """As matrizes dos pedaços da cauda no espaço do abdome, na conta do C++ (`enxame_corpo.cpp`): cada pedaço gira na
    junta dele, em cima do anterior, `giros` de lado e `curvas` para a frente (radianos, por junta)."""
    out, tr, ant, b_ant = [], Matrix.Identity(4), V((0.0, 0.0, 0.0)), Matrix.Identity(3)
    for k, rk in enumerate(esq.get("rabo", [])):
        b = esq["rabo_base"][k]
        bk = Matrix([[b[c * 3 + r] for c in range(3)] for r in range(3)])
        inv = b_ant.transposed()
        r = inv @ bk @ Matrix.Rotation(giros[k] if giros else 0.0, 3, "Y") @ Matrix.Rotation(curvas[k] if curvas else 0.0, 3, "X")
        tr = tr @ (Matrix.Translation(inv @ (V(rk) - ant)) @ r.to_4x4())
        ant, b_ant = V(rk), bk
        out.append(("cauda_%d" % k, tr.copy()))
    return out


_MONTADOS = {}


def montar(esp):
    """As peças prontas (bmesh triangulado, com a oclusão), o esqueleto e a carcaça (guardadas: a cena do Cycles
    apaga as malhas a cada bioma)."""
    global _ESP_ATUAL
    if esp in _MONTADOS:
        return _MONTADOS[esp]
    _ESP_ATUAL = esp
    pc, esq = ESPECIES[esp]()
    alongar(esq)  # (a espécie sem `patas`)
    esq.pop("_longas", None)
    d = {}
    for nome, no_ in pc.items():
        d[nome] = IA.acabar(no_, alvo(esp, nome))
    # a carcaça: de costas, as patas encolhidas, numa malha só (o chão em y = 0), barata
    s = esq["escala"]
    alt = 0.22 * s if not esq.get("voa") else 0.18
    car = bmesh.new()
    car.verts.layers.float_color.new(O.COL)
    rola = math.pi * 0.92
    if "rabo" in esq:  # (o de cauda alta morre de lado: de costas, a cauda ficava enterrada)
        rola, alt = 1.62, 0.4 * s
    if esp == "zumbidor":  # (de costas sobre os espinhos do tórax, que ficavam enterrados)
        alt = 0.36
    if "_carcaca" in esq:  # (o de domo alto: de costas, com o alto do casco no chão)
        alt = esq.pop("_carcaca") * s
    lista = list(I.pose(esq, I.corpo_em(0, alt, 0.0, alt, rola=rola), boca=0.8, morto=True, levanta=-0.5))
    for nome, mg in list(lista):
        if nome == "abdomen":
            lista += [(n_, mg @ f) for n_, f in rabo_quadros(esq)]
    for nome, mg in lista:
        if nome not in d:
            continue
        me = bpy.data.meshes.new("_tmp")
        d[nome].to_mesh(me)
        me.transform(mg)
        car.from_mesh(me)
        bpy.data.meshes.remove(me)
    if len(car.faces) > CARCACA_FACES:
        c2 = KA.leve(car, CARCACA_FACES / len(car.faces))
        car.free()
        car = c2
    d["carcaca"] = car
    _MONTADOS[esp] = (d, esq)
    return d, esq


def para_objeto(nome, t, prefixo="", facetas=False):
    """O bmesh (Godot) num objeto do Blender, com os materiais do jogo (couraca, brasa, acido, asa) compactos.
    `facetas` (o jogo): as faces chapadas saem lisas, marcadas no U = 1, e o shader refaz a normal chapada pela derivada
    da posição; assim os vértices são divididos entre as faces (eram três por triângulo e custavam o dobro)."""
    t = t.copy()
    if facetas:
        uv = t.loops.layers.uv.new("UVMap")
        for f in t.faces:
            u = 0.0 if f.smooth else 1.0
            for lo in f.loops:
                lo[uv].uv = (u, 0.0)
            f.smooth = True
    bmesh.ops.transform(t, matrix=K.G2B.to_4x4(), verts=t.verts)
    usados = []
    for f in t.faces:
        n = EXPORTA.get(K.MATS[f.material_index], "couraca")
        if n not in usados:
            usados.append(n)
        f.material_index = usados.index(n)
    me = bpy.data.meshes.new(prefixo + nome)
    t.to_mesh(me)
    t.free()
    for n in usados:
        me.materials.append(bpy.data.materials.get(n) or bpy.data.materials.new(n))
    ob = bpy.data.objects.new(prefixo + nome, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def contar(d):
    tri = {k: len(t.faces) for k, t in d.items()}
    dobro = sum(v for k, v in tri.items() if k.startswith(("coxa", "canela", "braco", "foice")))
    return sum(v for k, v in tri.items() if k != "carcaca") + dobro + 3 * tri.get("asa", 0), tri


def exportar():
    K.limpar_cena()
    caminho_j = os.path.join(INSETOS, "esqueletos.json")
    with open(caminho_j) as f:
        esqs = json.load(f)
    for esp in ESPECIES:
        d, esq = montar(esp)
        total, tri = contar(d)
        obs = [para_objeto(nome, t, facetas=True) for nome, t in d.items()]
        bpy.ops.object.select_all(action="DESELECT")
        for ob in obs:
            ob.select_set(True)
        bpy.context.view_layer.objects.active = obs[0]
        caminho = os.path.join(INSETOS, esp + ".glb")
        bpy.ops.export_scene.gltf(filepath=caminho, export_format="GLB", use_selection=True, export_apply=False,
                                  export_yup=True, export_image_format="NONE", export_vertex_color="NAME",
                                  export_vertex_color_name=O.COL)
        for ob in obs:
            me, nome_ob = ob.data, ob.name
            bpy.data.objects.remove(ob)
            if esp != "rastejador" and nome_ob in ("coxa_2", "canela_2"):
                # (as malhas do terceiro par de patas saem do Blender, menos as do rastejador, o primeiro: com elas,
                # as das espécies seguintes mudavam de nome dentro do .glb (o zumbidor da §294, o couraçado da §295),
                # e o arquivo mudava sem nada mudar no bicho)
                bpy.data.meshes.remove(me)
        esqs[esp] = esq
        print("INSETO %s: %d triângulos vivos, carcaça %d (%s)" % (esp, total, tri["carcaca"],
                                                                 ", ".join("%s %d" % kv for kv in sorted(tri.items()))))
    with open(caminho_j, "w") as f:
        json.dump(esqs, f, indent=1)
    print("OK", os.path.relpath(caminho_j, RAIZ))


# ================================================================ a foto (o Cycles, com a conta do jogo)

def material_pele(bioma):
    """A pele no Cycles com a mesma conta do `inseto_corpo.gdshader` (o tipo 3): o pacote em caixa no espaço do
    objeto, tingido canal a canal e misturado pela cor dos vértices."""
    b = BIOMAS[bioma]
    md = medias(bioma)
    m = bpy.data.materials.get("couraca") or bpy.data.materials.new("couraca")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    p = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(p.outputs[0], nt.nodes.new("ShaderNodeOutputMaterial").inputs["Surface"])
    co = nt.nodes.new("ShaderNodeTexCoord").outputs["Object"]
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (1.0 / T_PELE,) * 3
    nt.links.new(co, mp.inputs["Vector"])

    def img(nome):
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(os.path.join(PELE_DIR, "%s_%s.png" % (bioma, nome)), check_existing=True)
        t.image.colorspace_settings.name = "Non-Color"
        t.image.alpha_mode = "CHANNEL_PACKED"
        t.projection = "BOX"
        t.projection_blend = 0.35
        nt.links.new(mp.outputs["Vector"], t.inputs["Vector"])
        return t
    tc = img("cor")
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(tc.outputs["Color"], sep.inputs["Color"])
    canais = {"a": sep.outputs["Red"], "b": sep.outputs["Green"], "c": sep.outputs["Blue"], "pe": tc.outputs["Alpha"]}
    cor = {}
    for k, saida in canais.items():
        dv = nt.nodes.new("ShaderNodeMath")
        dv.operation = "MULTIPLY"
        dv.inputs[1].default_value = 1.0 / max(0.02, md[k])
        nt.links.new(saida, dv.inputs[0])
        pw = nt.nodes.new("ShaderNodeMath")
        pw.operation = "POWER"
        pw.inputs[1].default_value = CONTRASTE[k]
        nt.links.new(dv.outputs["Value"], pw.inputs[0])
        mu = nt.nodes.new("ShaderNodeMix")
        mu.data_type = "RGBA"
        mu.blend_type = "MULTIPLY"
        mu.inputs["Factor"].default_value = 1.0
        nt.links.new(pw.outputs["Value"], mu.inputs[6])
        mu.inputs[7].default_value = (*O.linear(O.rgb(b["cor_" + k])), 1.0)
        cor[k] = mu.outputs[2]
    vc = nt.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = O.COL
    sv = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(vc.outputs["Color"], sv.inputs["Color"])
    corpo = KA._mix(nt, sv.outputs["Red"], cor["a"], cor["b"])
    corpo = KA._mix(nt, sv.outputs["Green"], corpo, cor["c"])
    tudo = KA._mix(nt, vc.outputs["Alpha"], corpo, cor["pe"])
    meia = nt.nodes.new("ShaderNodeMapRange")
    meia.inputs["To Min"].default_value = 0.4
    nt.links.new(sv.outputs["Blue"], meia.inputs["Value"])
    esc = nt.nodes.new("ShaderNodeMix")
    esc.data_type = "RGBA"
    esc.blend_type = "MULTIPLY"
    esc.inputs["Factor"].default_value = 1.0
    nt.links.new(tudo, esc.inputs[6])
    nt.links.new(meia.outputs["Result"], esc.inputs[7])
    nt.links.new(esc.outputs[2], p.inputs["Base Color"])
    tr = img("rel")
    sr = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(tr.outputs["Color"], sr.inputs["Color"])
    rm = nt.nodes.new("ShaderNodeMath")
    rm.operation = "MULTIPLY"
    rm.inputs[1].default_value = ASPERO
    nt.links.new(sr.outputs["Blue"], rm.inputs[0])
    nt.links.new(KA._mix(nt, vc.outputs["Alpha"], rm.outputs["Value"], nt.nodes.new("ShaderNodeValue").outputs[0],
                         "FLOAT"), p.inputs["Roughness"])
    p.inputs["Coat Weight"].default_value = 0.12
    p.inputs["Coat Roughness"].default_value = 0.35
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.9
    bump.inputs["Distance"].default_value = 0.02
    nt.links.new(sep.outputs["Green"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], p.inputs["Normal"])
    return m


def materiais_foto(bioma):
    material_pele(bioma)
    for nome, cor, forca in (("brasa", "#ff5a14", 5.0), ("acido", "#6cff2e", 4.0)):
        m = bpy.data.materials.new(nome)
        m.use_nodes = True
        p = m.node_tree.nodes["Principled BSDF"]
        c = O.linear(O.rgb(cor))
        p.inputs["Base Color"].default_value = (*c, 1.0)
        p.inputs["Emission Color"].default_value = (*c, 1.0)
        p.inputs["Emission Strength"].default_value = forca
    m = bpy.data.materials.new("asa")
    m.use_nodes = True
    p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = (*O.linear(O.rgb("#6a3a26")), 1.0)
    p.inputs["Alpha"].default_value = 0.5
    p.inputs["Roughness"].default_value = 0.3


def construir_foto(esp):
    d, esq = montar(esp)
    obs = {}
    for nome, t in d.items():
        ob = para_objeto(nome, t, "%s_" % esp)
        ob.location = (0.0, 0.0, -900.0)
        obs[nome] = ob
    total, _ = contar(d)
    return obs, esq, total


def por(obs, esq, x, z, rumo, s, **kw):
    """O bicho posado (Godot), na escala do jogo `s` (escala do esqueleto × tamanho)."""
    if esq.get("voa"):
        esq2 = dict(esq, escala=s)
        kw.pop("andando", None)
        c = I.corpo_em(x, z, rumo, kw.pop("voo", 2.6))
        pes = []
        for perna in esq["pernas"]:  # (no ar, os pés ficam no descanso deles, como no C++)
            for lado in (1, -1):
                pl = V(perna["pe"])
                pl.x *= lado
                pes.append(c @ (pl * s))
        vistos = []
        for nome, mg in I.pose(esq2, c, pes=pes, **kw):
            ob = bpy.data.objects.new(nome + "_v", obs[nome].data)
            bpy.context.scene.collection.objects.link(ob)
            ob.matrix_world = I.G2B @ mg @ I.G2B_INV
            vistos.append(ob)
        return vistos
    kw.pop("voo", None)
    vistos = IA.por(obs, esq, x, z, rumo, s, **kw)
    for ab in [o for o in vistos if o.data == obs["abdomen"].data] if "rabo" in esq else ():
        for nome, f in rabo_quadros(esq):  # (a cauda em juntas, parada, em cima do abdome)
            ob = bpy.data.objects.new(nome + "_v", obs[nome].data)
            bpy.context.scene.collection.objects.link(ob)
            ob.matrix_world = ab.matrix_world @ (I.G2B @ f @ I.G2B_INV)
            vistos.append(ob)
    return vistos


AMB_FOTO = {
    "deserto": dict(KA.AMBIENTES["deserto"], sol_rumo=35.0, sol_alto=38.0),
    "gelo": dict(KA.AMBIENTES["gelo"], sol_rumo=35.0, sol_alto=34.0),
    "floresta": dict(KA.AMBIENTES["floresta"], sol_rumo=35.0, sol_alto=40.0),
    "alagado": dict(KA.AMBIENTES["alagado"], sol_rumo=35.0, sol_alto=38.0),
}
FILA = [("rastejador", -7.4, 3.6, 30), ("corredor", -3.8, 1.8, 30), ("cuspidor", 1.4, 0.6, 22),
        ("zumbidor", 5.0, 4.4, 35), ("couracado", 9.2, -0.6, 25), ("matriz", 17.0, -8.5, 28)]


def escala_jogo(esp, esq):
    return esq["escala"] * TAMANHO[esp]


def cena(bioma):
    amb = AMB_FOTO[bioma]
    sc = KA._cena_base(amb)
    if RAPIDO:
        sc.cycles.samples = 16
        sc.render.resolution_x, sc.render.resolution_y = 960, 540
    KA._chao(amb)
    materiais_foto(bioma)
    return sc


def estudo(esp, bioma):
    os.makedirs(SAIDA, exist_ok=True)
    sc = cena(bioma)
    sc.cycles.samples = 16 if RAPIDO else 32
    obs, esq, total = construir_foto(esp)
    s = escala_jogo(esp, esq)
    print("ESTUDO %s: %d triângulos vivos, escala %.2f" % (esp, total, s))
    v = por(obs, esq, 0.0, 0.0, R(30), s, boca=0.7, erguer=0.35, levanta=0.15, voo=1.6 * s)
    alto = (esq["altura"] + 0.4) * s if not esq.get("voa") else 1.6 * s
    d = 4.2 * s
    IA.camera(sc, (d * 0.75, alto + d * 0.35, d), (0.0, alto * 0.75, 0.2 * s), 30.0)
    IA.render(sc, "estudo_%s_%s_34" % (esp, bioma))
    IA.camera(sc, (d * 1.45, alto * 0.9, -d * 0.2), (0.0, alto * 0.7, 0.0), 32.0)
    IA.render(sc, "estudo_%s_%s_lado" % (esp, bioma))
    IA.camera(sc, (-d * 0.2, alto * 0.6, d * 1.3), (0.0, alto * 0.65, 0.0), 30.0)
    IA.render(sc, "estudo_%s_%s_frente" % (esp, bioma))
    for o in v:
        bpy.data.objects.remove(o)


# as molduras das folhas de conceito dele: os pixels por metro, a altura do recorte, a altura do meio do recorte e,
# por vista, (o nome, o z do meio, a largura); e as câmeras de três quartos e da cara (de, para, lente)
CONCEITO = {
    # (de frente e de costas, 60 px a mais de cada lado que o recorte dele: os joelhos abrem mais)
    "rastejador": {"px": 337.0, "alto": 520, "h": 0.564,
                   "vistas": (("frente", 0.0, 900), ("costas", 0.0, 900), ("lado", 0.104, 820)),
                   "c34": ((1.7, 1.5, 2.3), (0.0, 0.6, 0.25), 38.0), "cara": ((0.55, 0.95, 2.4), (0.0, 0.6, 0.85), 30.0)},
    "corredor": {"px": 270.0, "alto": 770, "h": 1.348,
                 "vistas": (("frente", 0.0, 620), ("costas", 0.0, 620), ("lado", 0.17, 720)),
                 "c34": ((3.3, 2.7, 4.3), (0.0, 1.45, 0.2), 38.0), "cara": ((1.1, 2.3, 3.4), (0.0, 1.85, 0.95), 32.0)},
    "cuspidor": {"px": 350.0, "alto": 1000, "h": 1.349,
                 "vistas": (("frente", 0.0, 780), ("costas", 0.0, 780), ("lado", 0.129, 880)),
                 "c34": ((3.3, 2.7, 4.3), (0.0, 1.35, 0.1), 38.0), "cara": ((1.0, 1.5, 3.2), (0.0, 1.0, 0.9), 32.0)},
    # (o voador: o corpo a 1,497 m da linha do chão da folha, as asas na batida do desenho)
    "zumbidor": {"px": 348.0, "alto": 1000, "h": 1.325, "pose": {"voo": 1.497, "bate": ZU_BATE},
                 "vistas": (("frente", 0.0, 780), ("costas", 0.0, 780), ("lado", -0.201, 880)),
                 "c34": ((3.3, 2.9, 4.3), (0.0, 1.3, -0.1), 38.0), "cara": ((1.0, 1.75, 3.0), (0.0, 1.35, 0.6), 32.0)},
    "couracado": {"px": 348.0, "alto": 830, "h": 1.063,
                  "vistas": (("frente", 0.0, 810), ("costas", 0.0, 810), ("lado", 0.138, 860)),
                  "c34": ((3.2, 2.5, 4.2), (0.0, 0.95, 0.1), 38.0), "cara": ((1.1, 1.25, 3.5), (0.0, 0.8, 0.95), 32.0)},
    "matriz": {"px": 348.0, "alto": 1020, "h": 1.336,
               "vistas": (("frente", 0.0, 790), ("costas", 0.0, 790), ("lado", 0.0, 880)),
               "c34": ((4.0, 3.2, 5.0), (0.0, 1.35, -0.1), 38.0), "cara": ((1.3, 2.1, 3.9), (0.0, 1.6, 0.95), 32.0)},
}


def conceito(esp, bioma):
    """As três vistas da folha de conceito dele (relatório §290), sem perspectiva e na escala da folha (os px por
    metro dela, o chão na mesma linha): de frente, de costas e de lado com a cabeça à esquerda."""
    os.makedirs(SAIDA, exist_ok=True)
    cf = CONCEITO[esp]
    sc = cena(bioma)
    sc.cycles.samples = 32
    sc.render.resolution_x, sc.render.resolution_y = 780, cf["alto"]
    sc.render.film_transparent = True
    for o in list(sc.collection.objects):
        if o.type == "MESH":
            bpy.data.objects.remove(o)
    sol = next(o for o in sc.collection.objects if o.type == "LIGHT")
    obs, esq, total = construir_foto(esp)
    s = escala_jogo(esp, esq)
    print("CONCEITO %s: %d triângulos vivos, escala %.3f" % (esp, total, s))
    por(obs, esq, 0.0, 0.0, 0.0, s, boca=0.3, **cf.get("pose", {}))
    h = cf["h"]
    for nome, zc, larg in cf["vistas"]:
        de = {"frente": (0.0, h, 30.0), "costas": (0.0, h, -30.0), "lado": (30.0, h, zc)}[nome]
        para = (0.0, h, zc if nome == "lado" else 0.0)
        sc.render.resolution_x = larg
        IA.camera(sc, de, para, 50.0)
        olho = (V(de) - V(para)).normalized()
        luz = (olho + V((0.0, 1.1, 0.0)) + olho.cross(V((0.0, 1.0, 0.0))) * 0.5).normalized()
        sol.rotation_euler = (K.G2B @ luz).to_track_quat("Z", "Y").to_euler()
        sc.camera.data.type = "ORTHO"
        sc.camera.data.ortho_scale = max(larg, cf["alto"]) / cf["px"]  # (o Blender mede o lado maior)
        IA.render(sc, "conceito_%s_%s" % (esp, nome))
    sc.render.resolution_x, sc.render.resolution_y = 780, 520
    de, para, lente = cf["c34"]
    IA.camera(sc, de, para, lente)
    olho = (V(de) - V(para)).normalized()
    sol.rotation_euler = (K.G2B @ (olho + V((0.0, 0.6, 0.0)) + V((-0.25, 0.0, 0.2))).normalized()).to_track_quat(
        "Z", "Y").to_euler()
    sc.camera.data.type = "PERSP"
    IA.render(sc, "conceito_%s_34" % esp)
    de, para, lente = cf["cara"]
    IA.camera(sc, de, para, lente)
    IA.render(sc, "conceito_%s_cara" % esp)


def passo(esp):
    """Confere o passo (a 2ª volta dele: "a pata entrar no corpo quando ele anda"): as patas na conta do jogo, com o
    pé de −0,7 a 1,1 m do descanso para a frente, de −0,15 a 0,15 m para o lado e do chão a 0,39 m erguido, contra o tórax
    e o abdome. Conta os triângulos das patas que cruzam o corpo (fora os da junta do próprio quadril)."""
    if montar(esp)[1].get("voa"):
        return passo_voo(esp)
    if esp in ("couracado", "matriz"):
        return passo_patas(esp)
    if "rabo" in montar(esp)[1]:
        return passo_rabo(esp)
    if "bracos" in montar(esp)[1]:
        return passo_bracos(esp)
    from mathutils.bvhtree import BVHTree
    d, esq = montar(esp)
    esq1 = dict(esq, escala=1.0)
    corpo = Matrix.Identity(4)
    base = {nome: mg for nome, mg in I.pose(esq1, corpo)}
    alvo = bmesh.new()
    for nome in ("torax", "abdomen"):
        me = bpy.data.meshes.new("_tmp")
        d[nome].to_mesh(me)
        me.transform(base[nome])
        alvo.from_mesh(me)
        bpy.data.meshes.remove(me)
    alvo.faces.ensure_lookup_table()
    arv = BVHTree.FromBMesh(alvo)
    pior, casos, ruins, onde = 0, 0, [], {}
    for dz in [x * 0.1 for x in range(-7, 12)]:
        for dx in (-0.15, 0.0, 0.15):
            for sobe in (0.0, 0.13, 0.26, 0.39):
                pes, quadris = [], []
                for perna in esq["pernas"]:
                    for lado in (1, -1):
                        pl = V(perna["pe"])
                        pl.x = (pl.x + dx) * lado
                        pes.append(pl + V((0.0, sobe, dz)))
                        q = V(perna["quadril"])
                        q.x *= lado
                        quadris.append(q)
                k, n = 0, 0
                for nome, mg in I.pose(esq1, corpo, pes=pes):
                    if not nome.startswith(("coxa", "canela")):
                        continue
                    t = d[nome].copy()
                    t.transform(mg)
                    for _, fi in BVHTree.FromBMesh(t).overlap(arv):
                        cm = alvo.faces[fi].calc_center_median()
                        if (cm - quadris[k // 2]).length > 0.2:
                            n += 1
                            onde.setdefault(nome, []).append(cm)
                    t.free()
                    k += 1
                casos += 1
                if n:
                    ruins.append((round(dz, 1), dx, sobe, n))
                pior = max(pior, n)
    print("PASSO %s: %d poses, %d com a pata cruzando o corpo, pior %d triângulos" % (esp, casos, len(ruins), pior))
    for r in ruins[:40]:
        print("  dz %.1f dx %.2f sobe %.2f: %d" % r)
    for nome, cs in sorted(onde.items()):  # (onde no corpo cada peça encosta: o meio e a caixa dos toques, do chão)
        mx = [min(abs(c.x) for c in cs), max(abs(c.x) for c in cs)]
        my = [min(c.y for c in cs) + H0, max(c.y for c in cs) + H0]
        mz = [min(c.z for c in cs), max(c.z for c in cs)]
        print("  %s: %d toques, |x| %.2f a %.2f, alto %.2f a %.2f, z %.2f a %.2f" % (nome, len(cs), *mx, *my, *mz))
    # as fotos do passo: quatro fases na conta do jogo, de três quartos por cima (o vão entre a coxa e o casco). Os
    # dois grupos de patas em diagonal, como no C++: (o grupo no ar: quanto à frente, quanto erguido; o do chão)
    os.makedirs(SAIDA, exist_ok=True)
    K.limpar_cena()
    sc = cena("deserto")
    sc.cycles.samples = 32
    sc.render.resolution_x, sc.render.resolution_y = 780, 520
    sc.render.film_transparent = True
    for o in list(sc.collection.objects):
        if o.type == "MESH":
            bpy.data.objects.remove(o)
    obs, esq, _ = construir_foto(esp)
    corpo = I.corpo_em(0.0, 0.0, 0.0, esq["altura"])
    IA.camera(sc, (2.0, 2.5, 2.3), (0.0, 0.42, 0.0), 40.0)
    for n, (grupo, dz_ar, sobe, dz_chao) in enumerate(((0, 0.25, 0.39, -0.2), (0, 0.6, 0.12, -0.45),
                                                       (1, 0.25, 0.39, -0.2), (1, -0.35, 0.39, 0.3))):
        pes = []
        for perna in esq["pernas"]:
            for li, lado in enumerate((1, -1)):
                pl = V(perna["pe"])
                pl.x *= lado
                no_ar = (perna["par"] + li) % 2 == grupo
                pes.append(V((pl.x, sobe if no_ar else 0.0, pl.z + (dz_ar if no_ar else dz_chao))))
        vistos = []
        for nome, mg in I.pose(esq1, corpo, pes=pes, boca=0.3):
            ob = bpy.data.objects.new(nome + "_v", obs[nome].data)
            sc.collection.objects.link(ob)
            ob.matrix_world = I.G2B @ mg @ I.G2B_INV
            vistos.append(ob)
        IA.render(sc, "passo_%s_%d" % (esp, n + 1))
        for o in vistos:
            bpy.data.objects.remove(o)


def pose_jogo(esq, pes=None, erg=0.0, golpe=0.0, boca=0.25, olhar=0.0, vai=0.0, balanco=0.0, encolhe=False,
              arma=0.0, anda=0.0, fase=0.0):
    """As peças na conta do C++ (`enxame_corpo.cpp`), na escala 1 e com o chão em y = 0: (o nome, a matriz, o lado).
    `erg`: o quanto empina (armando o golpe ou ameaçando); `golpe`: a descida da foice; `vai`: o balanço da guarda;
    `encolhe`: as patas encolhidas (tonto no ar, ou cavando)."""
    def rx(a):
        return Matrix.Rotation(a, 4, "X")

    def ry(a):
        return Matrix.Rotation(a, 4, "Y")
    B = rx(-(0.38 * erg - 0.22 * golpe))
    cs = Matrix.Translation(V((0.0, esq["altura"] * (0.75 if encolhe else 1.0) + 0.12 * erg, 0.28 * golpe))) @ B
    rot = B.to_3x3()
    out = [("torax", cs, 0)]
    cab = cs @ Matrix.Translation(V(esq["cabeca"])) @ ry(olhar) @ rx(-0.12 - 0.35 * erg + 0.3 * golpe)
    out.append(("cabeca", cab, 0))
    for k, nome in enumerate(("mandibula_e", "mandibula_d")):
        out.append((nome, cab @ Matrix.Translation(V(esq["mandibulas"][k]) - V(esq["cabeca"]))
                    @ ry((1 if k == 0 else -1) * boca * 0.6), 0))
    ta = cs @ Matrix.Translation(V(esq["abdomen"])) @ ry(balanco) @ rx(
        0.06 + 0.3 * erg + esq.get("cauda", 0.0) * (golpe - 0.35 * arma))
    out.append(("abdomen", ta, 0))
    if esq.get("rabo"):  # (a cauda em juntas: `arma` é o recuo antes do tiro; `anda` e `fase`, o balanço em onda)
        giros, curvas = [], []
        for k in range(len(esq["rabo"])):
            onda, lento = fase * math.tau - 0.9 * k, fase * math.tau - 0.7 * k
            giros.append(esq.get("rabo_balanco", 0.0) * (anda * math.sin(onda) + (1.0 - anda) * 0.45 * math.sin(lento)))
            curvas.append(0.05 * anda * math.sin(2.0 * onda) + 0.3 * golpe - 0.12 * arma + 0.06 * erg)
        out += [(nome, ta @ f, 0) for nome, f in rabo_quadros(esq, giros, curvas)]
    k = 0
    for perna in esq["pernas"]:
        for lado in (1, -1):
            q, pl, polo = V(perna["quadril"]), V(perna["pe"]), V(perna["polo"])
            q.x *= lado
            pl.x *= lado
            polo.x *= lado
            hw = cs @ q
            if encolhe:
                fw = cs @ (q + V(((pl.x - q.x) * 0.8, (pl.y - q.y) * 0.45, (pl.z - q.z) * 0.8)))
            else:
                fw = V(pes[k]) if pes else V((pl.x, 0.0, pl.z))
            j, perp = I.ik(hw, fw, perna["l1"], perna["l2"], rot @ polo)
            out.append(("coxa_%d" % perna["par"], I.base_seg(hw, j, perp), lado))
            out.append(("canela_%d" % perna["par"], I.base_seg(j, j + (fw - j).normalized() * perna["l2"], perp), lado))
            k += 1
    b = esq.get("bracos")
    if b:
        for lado in (1, -1):
            def esp_(v):
                v = V(v)
                v.x *= lado
                return v
            alvo = esp_(b["guarda"]) + V((0.0, vai * lado, vai * 0.5 * lado))
            alvo = alvo.lerp(esp_(b["erguida"]), erg * (1.0 - golpe)).lerp(esp_(b["golpe"]), golpe)
            ow, aw = cs @ esp_(b["ombro"]), cs @ alvo
            cot, perp = I.ik(ow, aw, b["l1"], b["l2"], rot @ esp_(b["polo"]))
            out.append(("braco", I.base_seg(ow, cot, perp), lado))
            out.append(("foice", I.base_seg(cot, cot + (aw - cot).normalized() * b["l2"], perp), lado))
    return out


def linha_do_golpe(n=80, com_arma=False):
    """O golpe do C++ quadro a quadro (60 por segundo): (o quanto empina, a descida da foice, a boca)."""
    def suave(t):
        t = max(0.0, min(1.0, t))
        return t * t * (3.0 - 2.0 * t)
    out, erg, boca, an, dt = [], 0.0, 0.25, 1.0, 1.0 / 60.0
    for _ in range(n):
        an = max(0.0, an - dt / 0.55)
        arma = golpe = 0.0
        if an > 0.0:
            t = 1.0 - an
            arma = suave(t / 0.45) if t < 0.45 else 1.0 - suave((t - 0.45) / 0.12)
            golpe = 0.0 if t < 0.45 else (suave((t - 0.45) / 0.15) if t < 0.6 else 1.0 - suave((t - 0.6) / 0.4))
        erg += (arma - erg) * min(1.0, dt * (7.0 if arma > erg else 3.0))
        alvo = max(0.25, arma)
        if golpe > 0.3:
            alvo = 0.3
        boca += (alvo - boca) * min(1.0, dt * 12.0)
        out.append((erg, golpe, boca, arma) if com_arma else (erg, golpe, boca))
    return out


def passo_bracos(esp):
    """Confere o passo e as foices do bicho de foices (o corredor), na conta do C++: as patas no passo da corrida
    contra o corpo, a cabeça e as foices em guarda; e as foices em guarda, erguidas e no golpe contra o corpo, a
    cabeça, as presas e as patas. Conta os triângulos que se cruzam (fora os da junta de cada peça)."""
    from mathutils.bvhtree import BVHTree
    d, esq = montar(esp)
    esq1 = dict(esq, escala=1.0)

    def posto(nome, mg):
        t = d[nome].copy()
        t.transform(mg)
        t.faces.ensure_lookup_table()
        return t, BVHTree.FromBMesh(t)

    def cruza(a, b, fora=()):
        """Quantos pares de triângulos de `a` e `b` se cruzam, fora os que ficam a menos de r de um ponto de `fora`."""
        n = 0
        for ia, ib in a[1].overlap(b[1]):
            ca, cb = a[0].faces[ia].calc_center_median(), b[0].faces[ib].calc_center_median()
            if not any((ca - p).length < r or (cb - p).length < r for p, r in fora):
                n += 1
        return n

    def juntas(pose):
        """Onde cada pata e cada braço gira (o quadril e o joelho; o ombro e o cotovelo), por (nome, lado)."""
        j = {}
        for nome, mg, lado in pose:
            if nome.startswith(("coxa", "braco")):
                j[(nome.split("_")[-1] if "_" in nome else "b", lado)] = [mg.translation.copy()]
            elif nome.startswith(("canela", "foice")):
                j[(nome.split("_")[-1] if "_" in nome else "b", lado)].append(mg.translation.copy())
        return j

    def livre(postos):
        for t, _ in postos:
            t.free()

    # o tamanho do bicho parado
    caixa = [V((1e9, 1e9, 1e9)), V((-1e9, -1e9, -1e9))]
    for nome, mg, lado in pose_jogo(esq1):
        for v in d[nome].verts:
            p = mg @ v.co
            for c in range(3):
                caixa[0][c], caixa[1][c] = min(caixa[0][c], p[c]), max(caixa[1][c], p[c])
    print("TAMANHO %s: largura %.2f, altura %.2f, comprimento %.2f (z de %.2f a %.2f)" % (
        esp, caixa[1].x - caixa[0].x, caixa[1].y, caixa[1].z - caixa[0].z, caixa[0].z, caixa[1].z))

    # ---- 1. as patas no passo: o pé de −1,1 a 1,2 m do descanso para a frente, ±0,15 m para o lado, do chão a 0,36 m
    total, ruins, onde = 0, [], {}
    for erg, dzs, sobes in ((0.0, [x * 0.1 for x in range(-11, 13)], (0.0, 0.12, 0.24, 0.36)),
                            (1.0, [x * 0.1 for x in range(-5, 6)], (0.0, 0.2))):
        fixo = pose_jogo(esq1, erg=erg)
        corpo = [(nome, lado, posto(nome, mg)) for nome, mg, lado in fixo if not nome.startswith(("coxa", "canela"))]
        for dz in dzs:
            for dx in (-0.15, 0.0, 0.15):
                for sobe in sobes:
                    if sobe > 0.15 and not -0.65 < dz < 0.75:
                        continue  # (o pé sobe e desce perto de onde pisa: lá na ponta do passo ele está baixo)
                    pes = []
                    for perna in esq["pernas"]:
                        for lado in (1, -1):
                            pl = V(perna["pe"])
                            pes.append(V(((pl.x + dx) * lado, sobe, pl.z + dz)))
                    pose = pose_jogo(esq1, pes=pes, erg=erg)
                    jt = juntas(pose)
                    n = 0
                    for nome, mg, lado in pose:
                        if not nome.startswith(("coxa", "canela")):
                            continue
                        quadril = jt[(nome.split("_")[-1], lado)][0]
                        pt = posto(nome, mg)
                        for nb, lb, pb in corpo:
                            c = cruza(pt, pb, [(quadril, 0.34)])
                            if c:
                                n += c
                                onde[(nome, nb)] = onde.get((nome, nb), 0) + 1
                                if "detalhe" in ARGS:
                                    cs_ = [pb[0].faces[ib].calc_center_median() for _, ib in pt[1].overlap(pb[1])]
                                    print("      %s em %s, lado %d: x %.2f a %.2f, alto %.2f a %.2f, z %.2f a %.2f" % (
                                        nome, nb, lado, min(q.x for q in cs_), max(q.x for q in cs_),
                                        min(q.y for q in cs_), max(q.y for q in cs_), min(q.z for q in cs_),
                                        max(q.z for q in cs_)))
                        pt[0].free()
                    total += 1
                    if n:
                        ruins.append((erg, round(dz, 1), dx, sobe, n))
        livre([p for _, _, p in corpo])
    print("PASSO %s: %d poses, %d com a pata cruzando o corpo, a cabeça ou as foices" % (esp, total, len(ruins)))
    for r in ruins[:30]:
        print("  empina %.0f dz %.1f dx %.2f sobe %.2f: %d" % r)
    for (a, b), n in sorted(onde.items()):
        print("  %s em %s: %d poses" % (a, b, n))

    # ---- 2. as foices: em guarda (balançando, a cabeça olhando para os lados), ameaçando (empinado) e no golpe
    cenas = [("guarda", dict(vai=v, olhar=o, boca=bo)) for v in (-0.06, 0.0, 0.06) for o in (-0.35, 0.0, 0.35)
             for bo in (0.05, 0.45)]
    cenas += [("ameaça", dict(erg=e, olhar=o, boca=0.45)) for e in (0.25, 0.5, 0.75, 1.0) for o in (-0.35, 0.0, 0.35)]
    cenas += [("guarda, a cabeça virada de todo", dict(vai=v, olhar=o)) for v in (-0.06, 0.06) for o in (-0.6, 0.6)]
    cenas += [("golpe", dict(erg=e, golpe=g, boca=bo, olhar=o)) for e, g, bo in linha_do_golpe()[::2]
              for o in (-0.3, 0.0, 0.3)]
    cenas += [("golpe, a cabeça virada de todo", dict(erg=e, golpe=g, boca=bo, olhar=o))
              for e, g, bo in linha_do_golpe()[::2] for o in (-0.6, 0.6)]
    cenas += [("encolhido", dict(golpe=g, encolhe=True)) for g in (0.0, 0.5, 1.0)]
    conta, pares = {}, {}
    for cena_, kw in cenas:
        pose = pose_jogo(esq1, **kw)
        jt = juntas(pose)
        postos = [(nome, lado, posto(nome, mg)) for nome, mg, lado in pose]
        n = 0
        for na, la, pa in postos:
            if na not in ("braco", "foice"):
                continue
            ombro, cot = jt[("b", la)]
            for nb, lb, pb in postos:
                if nb == na and lb == la or (nb in ("braco", "foice") and (lb == la or (nb, lb) < (na, la))):
                    continue
                fora = [(cot, 0.14)] if na == "foice" else [(ombro, 0.24), (cot, 0.14)]
                c = cruza(pa, pb, fora)
                if c:
                    n += c
                    pares.setdefault((cena_, na, nb), []).append(
                        " ".join("%s %.2f" % (k_, v_) for k_, v_ in kw.items() if not isinstance(v_, bool)) + " (%d)" % c)
        livre([p for _, _, p in postos])
        tot, ruim = conta.get(cena_, (0, 0))
        conta[cena_] = (tot + 1, ruim + (1 if n else 0))
    for cena_, (tot, ruim) in conta.items():
        print("FOICES %s, %s: %d poses, %d com a foice ou o braço cruzando outra peça" % (esp, cena_, tot, ruim))
    for (cena_, a, b), n in sorted(pares.items()):
        print("  %s: %s em %s: %d poses" % (cena_, a, b, len(n)))
        if "detalhe" in ARGS:
            for q in n[:: max(1, len(n) // 8)]:
                print("      " + q)
    if "sofotos" in ARGS or "semfotos" not in ARGS:
        fotos_do_passo(esp)


def passo_rabo(esp):
    """Confere o passo, a cauda e o tiro do bicho de cauda em juntas (o cuspidor), na conta do C++: as patas no passo
    contra o corpo, a cabeça e a cauda parada; e a cauda (os pedaços que dobram e o abdome, que leva a base dela)
    balançando, na ameaça, no tiro quadro a quadro e encolhido, contra o casco, a cabeça, as mandíbulas e as patas.
    Conta os triângulos que se cruzam (fora os da junta de cada peça) e mede o quanto o bocal se afasta da saída do
    cuspe (a `boca` do esqueleto, fixa no corpo)."""
    from mathutils.bvhtree import BVHTree
    d, esq = montar(esp)
    esq1 = dict(esq, escala=1.0)

    def posto(nome, mg):
        t = d[nome].copy()
        t.transform(mg)
        t.faces.ensure_lookup_table()
        return t, BVHTree.FromBMesh(t)

    def cruza(a, b, fora=()):
        n = 0
        for ia, ib in a[1].overlap(b[1]):
            ca, cb = a[0].faces[ia].calc_center_median(), b[0].faces[ib].calc_center_median()
            if not any((ca - p).length < r or (cb - p).length < r for p, r in fora):
                n += 1
        return n

    def onde_(a, b, fora=()):
        cs_ = [b[0].faces[ib].calc_center_median() for ia, ib in a[1].overlap(b[1])
               if not any((b[0].faces[ib].calc_center_median() - p).length < r for p, r in fora)]
        return "x %.2f a %.2f, alto %.2f a %.2f, z %.2f a %.2f" % (
            min(q.x for q in cs_), max(q.x for q in cs_), min(q.y for q in cs_), max(q.y for q in cs_),
            min(q.z for q in cs_), max(q.z for q in cs_)) if cs_ else ""

    def livre(postos):
        for t, _ in postos:
            t.free()

    caixa = [V((1e9, 1e9, 1e9)), V((-1e9, -1e9, -1e9))]
    parado = pose_jogo(esq1)
    for nome, mg, lado in parado:
        for v in d[nome].verts:
            p = mg @ v.co
            for c in range(3):
                caixa[0][c], caixa[1][c] = min(caixa[0][c], p[c]), max(caixa[1][c], p[c])
    print("TAMANHO %s: largura %.2f, altura %.2f, comprimento %.2f (z de %.2f a %.2f)" % (
        esp, caixa[1].x - caixa[0].x, caixa[1].y, caixa[1].z - caixa[0].z, caixa[0].z, caixa[1].z))

    # ---- 1. as patas no passo: o pé de −0,9 a 0,9 m do descanso para a frente, ±0,15 m para o lado, do chão a 0,32 m
    # (o cuspidor anda a 5 m/s, até 5,75: ergue o pé 0,2 + 0,02 por m/s)
    total, ruins, pares = 0, [], {}
    for erg, dzs, sobes in ((0.0, [x * 0.1 for x in range(-9, 10)], (0.0, 0.11, 0.22, 0.32)),
                            (1.0, [x * 0.1 for x in range(-5, 6)], (0.0, 0.2))):
        fixo = pose_jogo(esq1, erg=erg)
        corpo = [(nome, posto(nome, mg)) for nome, mg, lado in fixo if not nome.startswith(("coxa", "canela"))]
        for dz in dzs:
            for dx in (-0.15, 0.0, 0.15):
                for sobe in sobes:
                    if sobe > 0.15 and not -0.65 < dz < 0.75:
                        continue  # (o pé sobe e desce perto de onde pisa: lá na ponta do passo ele está baixo)
                    pes = []
                    for perna in esq["pernas"]:
                        for lado in (1, -1):
                            pl = V(perna["pe"])
                            pes.append(V(((pl.x + dx) * lado, sobe, pl.z + dz)))
                    pose = pose_jogo(esq1, pes=pes, erg=erg)
                    quadris = {(nome.split("_")[-1], lado): mg.translation.copy() for nome, mg, lado in pose
                               if nome.startswith("coxa")}
                    n = 0
                    for nome, mg, lado in pose:
                        if not nome.startswith(("coxa", "canela")):
                            continue
                        fora = [(quadris[(nome.split("_")[-1], lado)], 0.34)]
                        pt = posto(nome, mg)
                        for nb, pb in corpo:
                            c = cruza(pt, pb, fora)
                            if c:
                                n += c
                                pares.setdefault((nome, nb), []).append(
                                    "empina %.0f dz %.1f dx %.2f sobe %.2f lado %d (%d): %s" % (
                                        erg, dz, dx, sobe, lado, c, onde_(pt, pb, fora)))
                        pt[0].free()
                    total += 1
                    if n:
                        ruins.append(n)
        livre([p for _, p in corpo])
    print("PASSO %s: %d poses, %d com a pata cruzando o corpo, a cabeça ou a cauda" % (esp, total, len(ruins)))
    for (a, b), n in sorted(pares.items()):
        print("  %s em %s: %d poses" % (a, b, len(n)))
        if "detalhe" in ARGS:
            for q in n[:: max(1, len(n) // 6)]:
                print("      " + q)

    # ---- 2. a cauda: balançando (andando e parada), na ameaça (empinado), no tiro quadro a quadro e encolhida
    cenas = [("andando", dict(anda=1.0, fase=f / 8.0, balanco=0.11 * math.sin(f * math.tau / 8.0), olhar=o))
             for f in range(8) for o in (-0.35, 0.35)]
    cenas += [("parada", dict(fase=f / 6.0, balanco=b, olhar=o, boca=bo)) for f in range(6) for b in (-0.04, 0.04)
              for o, bo in ((-0.6, 0.05), (0.6, 0.45))]
    cenas += [("ameaça", dict(erg=e, olhar=o, boca=0.45, fase=0.25)) for e in (0.25, 0.5, 0.75, 1.0)
              for o in (-0.6, 0.0, 0.6)]
    cenas += [("tiro", dict(erg=e, golpe=g, boca=bo, arma=a, olhar=o, fase=f)) for e, g, bo, a in
              linha_do_golpe(com_arma=True)[::2] for o, f in ((-0.6, 0.25), (0.0, 0.0), (0.6, 0.75))]
    cenas += [("encolhida", dict(golpe=g, encolhe=True)) for g in (0.0, 0.5, 1.0)]
    nr = len(esq["rabo"])
    ultimo = "cauda_%d" % (nr - 1)
    m0 = next(mg for nome, mg, _ in parado if nome == ultimo)
    saida = V((0.0, CU_CENTRO_JOGO + esq["boca"][1], esq["boca"][2]))  # (a saída do cuspe, no corpo parado)
    bocal = m0.inverted() @ saida
    longe = {}
    conta, pares = {}, {}
    for cena_, kw in cenas:
        pose = pose_jogo(esq1, **kw)
        mats = {nome: mg for nome, mg, lado in pose if lado == 0}
        juntas = [mats["cauda_%d" % k].translation.copy() for k in range(nr)]
        postos = [(nome, lado, posto(nome, mg)) for nome, mg, lado in pose]
        if cena_ in ("parada", "andando"):
            longe[cena_] = max(longe.get(cena_, 0.0), (mats[ultimo] @ bocal - saida).length)
        if cena_ == "tiro" and kw["olhar"] == 0.0:
            b_ = mats["torax"].inverted() @ (mats[ultimo] @ bocal)  # (o bocal no corpo)
            if b_.y < longe.get("tiro", (9.0,))[0]:
                longe["tiro"] = (b_.y, b_.z, kw["golpe"], kw["erg"],
                                 (mats["torax"].inverted() @ juntas[-1]).y, (mats["torax"].inverted() @ juntas[-1]).z)
        n = 0
        for na, la, pa in postos:
            if not (na.startswith("cauda") or na == "abdomen"):
                continue
            for nb, lb, pb in postos:
                if nb == na or (na == "abdomen" and nb == "torax"):
                    continue  # (o abdome encaixa no tórax: as telhas se cobrem)
                if nb.startswith("cauda") and (na == "abdomen" or nb < na):
                    continue  # (cada par uma vez só)
                fora = []
                if na.startswith("cauda"):
                    ka = int(na[-1])
                    if nb == ("abdomen" if ka == 0 else "cauda_%d" % (ka - 1)):
                        fora = [(juntas[ka], 0.3)]
                    if nb.startswith("cauda") and int(nb[-1]) == ka + 1:
                        fora = [(juntas[ka + 1], 0.3)]
                if na == "abdomen" and nb.startswith(("coxa", "canela")):
                    continue  # (as patas contra o corpo: no passo, acima)
                c = cruza(pa, pb, fora)
                if c:
                    n += c
                    pares.setdefault((cena_, na, nb), []).append(
                        " ".join("%s %.2f" % (k_, v_) for k_, v_ in kw.items() if not isinstance(v_, bool))
                        + " (%d): %s" % (c, onde_(pa, pb, fora)))
        livre([p for _, _, p in postos])
        tot, ruim = conta.get(cena_, (0, 0))
        conta[cena_] = (tot + 1, ruim + (1 if n else 0))
    for cena_, (tot, ruim) in conta.items():
        print("CAUDA %s, %s: %d poses, %d com a cauda cruzando outra peça" % (esp, cena_, tot, ruim))
    for (cena_, a, b), n in sorted(pares.items()):
        print("  %s: %s em %s: %d poses" % (cena_, a, b, len(n)))
        if "detalhe" in ARGS:
            for q in n[:: max(1, len(n) // 6)]:
                print("      " + q)
    print("SAÍDA DO CUSPE %s: a %.2f m do chão, %.2f m à frente do centro; o bocal se afasta dela até %.2f m parado "
          "(quando cospe) e %.2f m andando" % (esp, saida.y, saida.z, longe.get("parada", 0.0), longe.get("andando", 0.0)))
    if "tiro" in longe:
        print("  no tiro o bocal desce até %.2f m do chão, %.2f m à frente (golpe %.2f, empina %.2f); o pescoço, a %.2f "
              "e %.2f" % (longe["tiro"][0] + esq["altura"], longe["tiro"][1], longe["tiro"][2], longe["tiro"][3],
                          longe["tiro"][4] + esq["altura"], longe["tiro"][5]))
    if "sofotos" in ARGS or "semfotos" not in ARGS:
        fotos_do_passo(esp)


def pose_voo(esq, erg=0.0, golpe=0.0, arma=0.0, boca=0.25, olhar=0.0, balanco=0.0, bat=None, tempo=0.0):
    """O voador na conta do C++ (`enxame_corpo.cpp`), na escala 1 e com o corpo na origem: (o nome, a matriz, o lado,
    o número da pata ou do par de asas). `bat`: o ângulo de cada par de asas (no voo vai de −0,65 a 1,05; tonto,
    −0,6); `tempo`: o balanço das patas penduradas."""
    def rx(a):
        return Matrix.Rotation(a, 4, "X")

    def ry(a):
        return Matrix.Rotation(a, 4, "Y")
    B = rx(-(0.38 * erg - 0.22 * golpe))
    cs = Matrix.Translation(V((0.0, 0.12 * erg, 0.28 * golpe))) @ B
    rot = B.to_3x3()
    out = [("torax", cs, 0, 0)]
    cab = cs @ Matrix.Translation(V(esq["cabeca"])) @ ry(olhar) @ rx(-0.12 - 0.35 * erg + 0.3 * golpe)
    out.append(("cabeca", cab, 0, 0))
    for k, nome in enumerate(("mandibula_e", "mandibula_d")):
        out.append((nome, cab @ Matrix.Translation(V(esq["mandibulas"][k]) - V(esq["cabeca"]))
                    @ ry((1 if k == 0 else -1) * boca * 0.6), 0, k))
    out.append(("abdomen", cs @ Matrix.Translation(V(esq["abdomen"])) @ ry(balanco) @ rx(
        0.06 + 0.3 * erg + esq.get("cauda", 0.0) * (golpe - 0.35 * arma)), 0, 0))
    k = 0
    for perna in esq["pernas"]:
        for lado in (1, -1):
            q, pl, polo = V(perna["quadril"]), V(perna["pe"]), V(perna["polo"])
            q.x *= lado
            pl.x *= lado
            polo.x *= lado
            hw = cs @ q
            fw = cs @ (pl + V((0.0, 0.05 * math.sin(tempo * 3.0 + k), 0.0)))
            j, perp = I.ik(hw, fw, perna["l1"], perna["l2"], rot @ polo)
            out.append(("coxa_%d" % perna["par"], I.base_seg(hw, j, perp), lado, k))
            out.append(("canela_%d" % perna["par"], I.base_seg(j, j + (fw - j).normalized() * perna["l2"], perp), lado, k))
            k += 1
    for n, w in enumerate(esq.get("asas", [])):
        for lado in (1, -1):
            base, dr = V(w["base"]), V(w["dir"]).normalized()
            base.x *= lado
            dr.x *= lado
            dr = Matrix.Rotation(lado * (bat[n] if bat else 0.2), 3, "Z") @ dr
            bw = cs @ base
            out.append(("asa", I.base_seg(bw, bw + rot @ dr * w["comp"], rot @ V((0.0, 1.0, 0.0))), lado, n))
    return out


def bats_voo(esq, f):
    """A batida de cada par de asas na fase `f` (0 a 1) do ciclo, como no C++."""
    return [0.85 * math.sin(f * math.tau + w.get("fase", 0.0) * 6.28) + 0.2 for w in esq["asas"]]


def passo_voo(esp):
    """Confere o voador (o zumbidor) na conta do C++: as asas batendo (o ciclo todo), as patas penduradas balançando,
    a cabeça virando, o abdome balançando e o golpe quadro a quadro (o abdome sobe armando e desce com o ferrão), e
    tonto (as asas dobradas). Conta os triângulos que se cruzam entre todas as peças, fora os de cada junta."""
    from mathutils.bvhtree import BVHTree
    d, esq = montar(esp)
    esq1 = dict(esq, escala=1.0)
    raizes = [r for _, _, _, r in ZU_ASAS]

    def posto(nome, mg):
        t = d[nome].copy()
        t.transform(mg)
        t.faces.ensure_lookup_table()
        return t, BVHTree.FromBMesh(t)

    def toques(a, b, fora=()):
        cs_ = []
        for ia, ib in a[1].overlap(b[1]):
            ca, cb = a[0].faces[ia].calc_center_median(), b[0].faces[ib].calc_center_median()
            if not any((ca - p).length < r or (cb - p).length < r for p, r in fora):
                cs_.append(ca)
        return cs_

    caixa = [V((1e9, 1e9, 1e9)), V((-1e9, -1e9, -1e9))]
    corpo = [V((1e9, 1e9, 1e9)), V((-1e9, -1e9, -1e9))]
    for nome, mg, lado, n in pose_voo(esq1, bat=[ZU_BATE] * len(esq["asas"])):
        for v in d[nome].verts:
            p = mg @ v.co
            for c in range(3):
                caixa[0][c], caixa[1][c] = min(caixa[0][c], p[c]), max(caixa[1][c], p[c])
                if nome in ("torax", "abdomen", "cabeca"):
                    corpo[0][c], corpo[1][c] = min(corpo[0][c], p[c]), max(corpo[1][c], p[c])
    print("TAMANHO %s: envergadura %.2f, altura %.2f (de %.2f a %.2f do corpo), comprimento %.2f (z de %.2f a %.2f); "
          "o corpo sem asas nem patas: %.2f de largura, %.2f de altura" % (
              esp, caixa[1].x - caixa[0].x, caixa[1].y - caixa[0].y, caixa[0].y, caixa[1].y, caixa[1].z - caixa[0].z,
              caixa[0].z, caixa[1].z, corpo[1].x - corpo[0].x, corpo[1].y - corpo[0].y))
    cenas = []
    for f in range(16):
        cenas.append(("voando", dict(bat=bats_voo(esq, f / 16.0), olhar=(-0.6, 0.0, 0.6, 0.0)[f % 4],
                                     balanco=0.11 * math.sin(f * 0.9), tempo=f * 0.41, boca=(0.05, 0.45)[f % 2])))
    for n, (e, g, bo, a) in enumerate(linha_do_golpe(com_arma=True)[::2]):
        cenas.append(("golpe", dict(erg=e, golpe=g, boca=bo, arma=a, olhar=(-0.6, 0.0, 0.6)[n % 3],
                                    bat=bats_voo(esq, n * 0.244), tempo=n * 0.033, balanco=0.04 * math.sin(n * 0.7))))
    for o in (-0.35, 0.0, 0.35):
        for b in (-0.04, 0.04):
            cenas.append(("tonto", dict(bat=[-0.6] * len(esq["asas"]), olhar=o, balanco=b)))
    conta, pares = {}, {}
    for cena_, kw in cenas:
        pose = pose_voo(esq1, **kw)
        postos = [(nome, lado, n, mg.translation.copy(), posto(nome, mg)) for nome, mg, lado, n in pose]
        ruim = 0
        for ia in range(len(postos)):
            for ib in range(ia + 1, len(postos)):
                na, la, ka, oa, pa = postos[ia]
                nb, lb, kb, ob, pb = postos[ib]
                ta, tb = na.split("_")[0], nb.split("_")[0]
                fora = []
                if ta in ("coxa", "canela") and tb in ("coxa", "canela") and la == lb and ka == kb:
                    continue  # (a mesma pata: o joelho)
                if ta == "mandibula" and tb == "mandibula":
                    continue  # (as pontas das mandíbulas se fecham uma na outra)
                if na == "torax":
                    if tb == "coxa":
                        fora = [(ob, 0.22)]
                    elif tb == "abdomen":
                        fora = [(ob, 0.36)]
                    elif tb == "cabeca":
                        fora = [(ob, 0.3)]
                    elif tb == "asa":
                        fora = [(ob, raizes[kb] + 0.2)]
                if {ta, tb} == {"cabeca", "mandibula"}:
                    fora = [(ob if tb == "mandibula" else oa, 0.16)]
                cs_ = toques(pa, pb, fora)
                if cs_:
                    ruim = 1
                    quem = " ".join("%s %s" % (k_, ("%.2f" % v_) if isinstance(v_, float) else
                                               "/".join("%.2f" % q for q in v_)) for k_, v_ in kw.items())
                    pares.setdefault((cena_, na if ta != "asa" else "asa %d" % ka, nb if tb != "asa" else "asa %d" % kb),
                                     []).append("%s lados %d %d (%d): x %.2f a %.2f, alto %.2f a %.2f, z %.2f a %.2f" % (
                                         quem, la, lb, len(cs_), min(q.x for q in cs_), max(q.x for q in cs_),
                                         min(q.y for q in cs_), max(q.y for q in cs_), min(q.z for q in cs_),
                                         max(q.z for q in cs_)))
        for _, _, _, _, p in postos:
            p[0].free()
        tot, r_ = conta.get(cena_, (0, 0))
        conta[cena_] = (tot + 1, r_ + ruim)
    for cena_, (tot, r_) in conta.items():
        print("VOO %s, %s: %d poses, %d com alguma peça cruzando outra" % (esp, cena_, tot, r_))
    for (cena_, a, b), n in sorted(pares.items()):
        print("  %s: %s em %s: %d poses" % (cena_, a, b, len(n)))
        if "detalhe" in ARGS:
            for q in n[:: max(1, len(n) // 4)]:
                print("      " + q)
    if "sofotos" in ARGS or "semfotos" not in ARGS:
        fotos_do_voo(esp)


def fotos_do_voo(esp):
    """As fotos da folha do voo, na conta do jogo: as asas no alto, no meio e embaixo da batida, de três quartos e
    de frente; o golpe (armado e com o ferrão), de três quartos e de lado; e tonto, com as asas dobradas."""
    os.makedirs(SAIDA, exist_ok=True)
    K.limpar_cena()
    sc = cena("deserto")
    sc.cycles.samples = 32
    sc.render.resolution_x, sc.render.resolution_y = 780, 620
    sc.render.film_transparent = True
    for o in list(sc.collection.objects):
        if o.type == "MESH":
            bpy.data.objects.remove(o)
    obs, esq, _ = construir_foto(esp)
    esq1 = dict(esq, escala=1.0)
    alto = Matrix.Translation(V((0.0, 1.6, 0.0)))  # (o corpo a 1,6 m do chão da cena)

    def foto(nome, **kw):
        vistos = []
        for peca, mg, _, _ in pose_voo(esq1, **kw):
            ob = bpy.data.objects.new(peca + "_v", obs[peca].data)
            sc.collection.objects.link(ob)
            ob.matrix_world = I.G2B @ alto @ mg @ I.G2B_INV
            vistos.append(ob)
        IA.render(sc, nome)
        for o in vistos:
            bpy.data.objects.remove(o)
    c34, lado, frente = ((3.3, 2.7, 4.3), (0.0, 1.35, -0.15), 40.0), ((7.8, 1.5, -0.2), (0.0, 1.4, -0.2), 40.0), \
        ((0.0, 1.7, 7.8), (0.0, 1.4, 0.0), 40.0)
    na = len(esq["asas"])
    for nome, b in (("alto", 1.05), ("meio", 0.2), ("baixo", -0.65)):
        IA.camera(sc, *c34)
        foto("voo_%s_%s_34" % (esp, nome), bat=[b] * na)
        IA.camera(sc, *frente)
        foto("voo_%s_%s_frente" % (esp, nome), bat=[b] * na)
    linha = linha_do_golpe(com_arma=True)
    arma = max(linha, key=lambda q: q[3])
    bate = max(linha, key=lambda q: q[1])
    for nome, kw in (("armado", dict(erg=arma[0], golpe=arma[1], boca=arma[2], arma=arma[3], bat=bats_voo(esq, 0.15))),
                     ("golpe", dict(erg=bate[0], golpe=bate[1], boca=bate[2], arma=bate[3], bat=bats_voo(esq, 0.15))),
                     ("tonto", dict(bat=[-0.6] * na))):
        IA.camera(sc, *c34)
        foto("voo_%s_%s_34" % (esp, nome), **kw)
        IA.camera(sc, *lado)
        foto("voo_%s_%s_lado" % (esp, nome), **kw)


def fotos_do_passo(esp):
    """As fotos da folha do passo, na conta do jogo: quatro fases do passo da corrida e as foices em guarda,
    erguidas e no golpe."""
    os.makedirs(SAIDA, exist_ok=True)
    K.limpar_cena()
    sc = cena("deserto")
    sc.cycles.samples = 32
    sc.render.resolution_x, sc.render.resolution_y = 780, 620
    sc.render.film_transparent = True
    for o in list(sc.collection.objects):
        if o.type == "MESH":
            bpy.data.objects.remove(o)
    obs, esq, _ = construir_foto(esp)
    esq1 = dict(esq, escala=1.0)

    def foto(nome, **kw):
        vistos = []
        for peca, mg, _ in pose_jogo(esq1, **kw):
            ob = bpy.data.objects.new(peca + "_v", obs[peca].data)
            sc.collection.objects.link(ob)
            ob.matrix_world = I.G2B @ mg @ I.G2B_INV
            vistos.append(ob)
        IA.render(sc, nome)
        for o in vistos:
            bpy.data.objects.remove(o)
    # o passo: os dois grupos de patas em diagonal, como no C++ (o grupo no ar: quanto à frente, quanto erguido; o
    # do chão)
    IA.camera(sc, (3.6, 3.4, 4.2), (0.0, 1.25, 0.1), 40.0)
    alto = 0.36 if "bracos" in esq else 0.32
    for n, (grupo, dz_ar, sobe, dz_chao) in enumerate(((0, 0.35, alto, -0.1), (0, 1.0 if "bracos" in esq else 0.6, 0.1, -0.3),
                                                       (1, 0.35, alto, -0.1), (1, -0.3, alto, 0.3))):
        pes = []
        for perna in esq["pernas"]:
            for li, lado in enumerate((1, -1)):
                pl = V(perna["pe"])
                no_ar = (perna["par"] + li) % 2 == grupo
                pes.append(V((pl.x * lado, sobe if no_ar else 0.0, pl.z + (dz_ar if no_ar else dz_chao))))
        foto("passo_%s_%d" % (esp, n + 1), pes=pes)
    if "rabo" in esq:  # a cauda: parada, armada (o recuo) e no tiro (a curva para a frente)
        linha = linha_do_golpe(com_arma=True)
        arma = max(linha, key=lambda q: q[3])
        bate = max(linha, key=lambda q: q[1])
        for nome, kw in (("parada", {}), ("armada", dict(erg=arma[0], golpe=arma[1], boca=arma[2], arma=arma[3])),
                         ("tiro", dict(erg=bate[0], golpe=bate[1], boca=bate[2], arma=bate[3])),
                         ("balanco", dict(anda=1.0, fase=0.25, balanco=0.11))):
            IA.camera(sc, (3.6, 2.6, 4.4), (0.0, 1.4, 0.2), 40.0)
            foto("cauda_%s_%s_34" % (esp, nome), **kw)
            IA.camera(sc, (7.5, 1.5, 0.2), (0.0, 1.4, 0.2), 40.0)
            foto("cauda_%s_%s_lado" % (esp, nome), **kw)
        return
    linha = linha_do_golpe()
    arma = max(linha, key=lambda q: q[0])
    bate = max(linha, key=lambda q: q[1])
    for nome, kw in (("guarda", {}), ("erguida", dict(erg=arma[0], golpe=arma[1], boca=arma[2])),
                     ("golpe", dict(erg=bate[0], golpe=bate[1], boca=bate[2]))):
        IA.camera(sc, (3.6, 2.6, 4.4), (0.0, 1.5, 0.35), 40.0)
        foto("foices_%s_%s_34" % (esp, nome), **kw)
        IA.camera(sc, (7.5, 1.6, 0.4), (0.0, 1.5, 0.4), 40.0)
        foto("foices_%s_%s_lado" % (esp, nome), **kw)


def heroi(esp, bioma):
    """Uma espécie de três quartos, de perto."""
    sc = cena(bioma)
    obs, esq, total = construir_foto(esp)
    s = escala_jogo(esp, esq)
    por(obs, esq, 0.0, 0.0, R(-28), s, boca=0.7, erguer=0.3, levanta=0.1, voo=1.4 * s)
    alto = (esq["altura"] + 0.4) * s if not esq.get("voa") else 1.4 * s
    d = 4.6 * s
    IA.camera(sc, (d * 0.8, alto + d * 0.32, d), (0.0, alto * 0.7, 0.15 * s), 30.0)
    IA.render(sc, "heroi_%s_%s" % (esp, bioma))


def foto_bioma(bioma):
    """As seis na fila, de três quartos, com a sonda atrás (a escala), no chão do bioma."""
    sc = cena(bioma)
    IA.sonda(-1.0, -9.0, 205.0)
    vis = []
    for esp, x, z, rumo in FILA:
        obs, esq, total = construir_foto(esp)
        s = escala_jogo(esp, esq)
        vis += por(obs, esq, x, z, R(rumo), s, boca=0.5, erguer=0.25 if esp == "corredor" else 0.0, andando=True,
                   voo=3.2)
    IA.camera(sc, (5.0, 7.5, 31.0), (4.6, 2.6, -2.5), 33.0)
    IA.render(sc, "fila_%s" % bioma)
    for o in vis:
        bpy.data.objects.remove(o)


def folha(fotos):
    chrome = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
    L, A = 1180, 664
    h = ["<html><body style='margin:0;background:#16191e;font:15px Helvetica,sans-serif;color:#e8e2d6'>",
         "<div style='padding:14px 18px 4px;font-size:23px;letter-spacing:1px'>A couraça em alta: as seis e a pele de "
         "cada bioma <span style='font-size:14px;color:#9aa'>(Cycles com a conta do jogo; no tamanho do jogo, com a "
         "sonda atrás)</span></div><div style='display:flex;flex-wrap:wrap;gap:8px;padding:8px 18px'>"]
    for nome, rot in fotos:
        h.append("<div style='position:relative'><img src='file://%s/%s.png' style='width:%dpx;height:%dpx;"
                 "display:block;border-radius:4px'><div style='position:absolute;left:10px;bottom:8px;font-size:17px;"
                 "color:#fff;text-shadow:0 1px 3px #000'>%s</div></div>" % (SAIDA, nome, L, A, rot))
    h.append("</div></body></html>")
    saida = os.path.join(SAIDA, "folha.png")
    with open(saida + ".html", "w") as f:
        f.write("".join(h))
    W, H = 2 * L + 52, 64 + ((len(fotos) + 1) // 2) * (A + 8) + 16
    subprocess.run([chrome, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--screenshot=" + saida, "--window-size=%d,%d" % (W, H),
                    "file://" + saida + ".html"], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    os.remove(saida + ".html")
    print("FOLHA", saida)


NOME_BIOMA = {"deserto": "deserto", "gelo": "gelo", "floresta": "floresta", "alagado": "alagado"}

if __name__ == "__main__" and ARGS:
    MODO = ARGS[0]
    if MODO == "pele":
        for _b in BIOMAS:
            pacote(_b)
        gravar_peles_gd()
    elif MODO == "exportar":
        exportar()
    elif MODO == "estudo":
        _esp = ARGS[1] if len(ARGS) > 1 and ARGS[1] in ESPECIES else "corredor"
        _bi = next((a for a in ARGS[1:] if a in BIOMAS), "deserto")
        K.limpar_cena()
        estudo(_esp, _bi)
    elif MODO == "passo":
        passo(ARGS[1] if len(ARGS) > 1 and ARGS[1] in ESPECIES else "rastejador")
    elif MODO == "conceito":
        _esp = ARGS[1] if len(ARGS) > 1 and ARGS[1] in ESPECIES else "rastejador"
        K.limpar_cena()
        conceito(_esp, next((a for a in ARGS[1:] if a in BIOMAS), "deserto"))
    elif MODO == "folha":
        os.makedirs(SAIDA, exist_ok=True)
        _so = [a for a in ARGS[1:] if a in BIOMAS] or list(BIOMAS)
        for _b in _so:
            foto_bioma(_b)
        _fotos = [("fila_%s" % _b, NOME_BIOMA[_b]) for _b in _so]
        if "herois" in ARGS:
            for _e in ESPECIES:
                K.limpar_cena()
                heroi(_e, _so[0])
                _fotos.append(("heroi_%s_%s" % (_e, _so[0]), _e))
        folha(_fotos)
