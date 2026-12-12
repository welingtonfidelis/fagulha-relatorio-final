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
# rastejador de 4 pares, §290, já nasce com as dele e saiu daqui): por
# espécie, (o comprimento da coxa e da canela, a abertura do pé para o lado e para a frente, a descida do pé). O
# quadril fica; o pé desce mais e o corpo sobe junto (a `altura`). O couraçado, de pernas curtas, ganha mais.
PERNAS_LONGAS = {"corredor": (1.2, 1.1, 1.3), "cuspidor": (1.3, 1.1, 1.5),
                 "zumbidor": (1.25, 1.25, 1.25), "couracado": (1.55, 1.2, 1.9), "matriz": (1.15, 1.05, 1.25)}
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


# ---------------------------------------------------------------- o rastejador de quatro pares (relatório §290)
# Do conceito dele ("O RASTEJADOR (CONCEITO DE REVISÃO) • INFANTARIA OPERÁRIA"), na escala da folha: 2,25 m da ponta
# das mandíbulas ao fim do casco, o alto do casco a 1,26 m, 2,2 m de pata a pata. O esqueleto fica em metros (a
# `escala` desfaz o TAMANHO de 1,44) e a origem do tórax no quadril, a H0 do chão.
H0 = 0.62


def _y(h):
    """A altura do chão (m) no espaço do tórax."""
    return h - H0


def anel(no_, z, r, larg=0.022, sec=(1.0, 1.0)):
    """O anel de brasa da junta, em volta do eixo z da peça (a luz entre dois gomos da pata)."""
    IA.tubo(no_, [(0.0, 0.0, z - larg), (0.0, 0.0, z + larg)], r, BRASA, IA.luz_fn, n=3, lados=8, secao=sec)


def manga_dura(no_, sg, z0, z1, r0, r1, sem, arco=210.0, aba=0.0, esp=0.022, m=7):
    """A placa facetada por cima do gomo (as do conceito são de quinas vivas)."""
    sc = sg.secao
    IA.placa(no_, z0, z1, r0 * sc[1] * 1.12, r0 * sc[0] * 1.12, r1 * sc[1] * 1.12, r1 * sc[0] * 1.12, sg.y, PELE,
             casco(sem), arco=arco, esp=esp, n=3, m=m, aba=aba, sem=sem, borda=0.12, smooth=False)


def coxa4(nome, L, r0, r1, sem):
    """A coxa: sobe do quadril (debaixo do escudo) ao joelho alto, blindada, com a brasa nas duas juntas e a quina
    do joelho para cima."""
    co = O.no(nome)
    sg = IA.segmento(co, L, r0, r1, PELE, casco(sem), arco=0.06, bojo=0.22, lados=6, secao=(1.15, 0.85), n=6,
                     smooth=False)
    manga_dura(co, sg, 0.05, L * 0.9, r0 * 1.05, r1 * 1.05, sem, aba=r0 * 0.15)
    anel(co, 0.015, r0 * 0.85)
    anel(co, L - 0.01, r1 * 0.9)
    b = sg.borda(0.95, (0, 1))
    IA.espinho(co, b - V((0, 0.02, 0.04)), b + V((0.0, r1 * 1.3, r1 * 0.5)), r1 * 0.9, PELE, fn=casco(sem + 2), lados=4,
               sem=sem + 2)
    return co


def canela4(nome, L, r0, sem, junta=0.5):
    """A canela: o gomo blindado até a junta acesa e a garra longa de osso até o pé (curva para dentro na ponta)."""
    ca = O.no(nome)
    Lc = L * junta
    sg = IA.segmento(ca, Lc, r0, r0 * 0.68, PELE, casco(sem), arco=0.03, bojo=0.3, lados=6, secao=(1.12, 0.85),
                     n=6, smooth=False)
    manga_dura(ca, sg, 0.0, Lc * 0.9, r0 * 1.12, r0 * 0.74, sem + 3, aba=r0 * 0.12)
    anel(ca, Lc + 0.005, r0 * 0.68)
    zg = L - Lc
    pts = [(0.0, 0.0, Lc - 0.03), (0.0, 0.004, Lc + zg * 0.35), (0.0, -0.012, Lc + zg * 0.72), (0.0, -0.05, L)]
    IA.tubo(ca, pts, lambda u: r0 * 0.7 * (1.0 - u) ** 0.65 + 0.004, PELE,
            IA.ponta_fn(pts[0], pts[-1], a0=0.82, a1=1.0, de=0.0, r=0.5, rn=0.2, sem=sem), n=9, lados=6,
            secao=(1.0, 0.78), ponta=True, smooth=False)
    return ca


def domo(no_, pf, cortes, sem, degrau=0.07, sobre=0.09, esp=0.05, m=13, passo=0.09, ruido=0.018, telhado=False,
         fim=False, luz=(0.0, 0.95), alto=0.0, flanco=0.25, avanca=0.0, inclina=0.0):
    """As chapas do casco pelo perfil `pf`, de corte em corte (da frente para trás), cada uma passando `sobre` metros
    por cima da vizinha (não abre janela para dentro). Sem `telhado`, a beira da frente de cada uma levanta `degrau`
    sobre a de trás da anterior (o tórax: os degraus sobem para o alto); com ele, a de trás levanta sobre a da frente
    da seguinte, como telha (o abdome: de costas, a brasa aparece debaixo de cada uma). `fim`: a última levanta atrás
    também (a beira que cobre a peça seguinte). `alto` > 0: a beira da frente sobe mais no alto (cos^alto do ângulo,
    `flanco` dela nos lados), o serrote do lombo visto de lado. A brasa fica debaixo de cada beira levantada, só na
    faixa `luz` (de 0 no alto a 1 no pé da chapa; o tórax só nos flancos). `avanca`: a beira levantada vem para a
    frente no alto (o dente aponta para a frente, como no desenho de lado); `inclina`: o pé de cada costura vem para
    a frente (inclina·(1 − cos) do ângulo), as costuras em diagonal no flanco."""
    tmax = R(pf.tmax)

    def zi(z, th):
        return z + inclina * (1.0 - math.cos(th))
    off = V((sem * 1.7, sem * 3.3, 0.0))
    nc = len(cortes) - 1

    def kf(th):
        if alto <= 0.0:
            return 1.0
        return flanco + (1.0 - flanco) * max(0.0, math.cos(th)) ** alto

    def faixa(zs, lev):
        for lado in (-1, 1):
            g = []
            for z in zs:
                linha = []
                for c in range(m // 2 + 1):
                    th = lado * tmax * (luz[0] + (luz[1] - luz[0]) * c / (m // 2))
                    linha.append(pf.ponto(zi(z, th), th, 0.4 * lev * kf(th) / max(0.2, pf.h(z))))
                g.append(linha)
            IA.casca(no_, g, pf.y, 0.008, BRASA, IA.luz_fn, borda=0.0)

    for i, (za, zb) in enumerate(zip(cortes, cortes[1:])):
        frente = 0.0 if telhado else (degrau if i > 0 else 0.0)
        tras = degrau if (telhado and i + 1 < nc) or (fim and i + 1 == nc) else 0.0
        zf = za + (sobre if frente else 0.0)
        zt = zb - (sobre if tras else 0.0)
        n = max(3, int(abs(zf - zt) / passo) + 2)
        grade = []
        for r in range(n):
            u = r / (n - 1)
            z = zf + (zt - zf) * u
            linha = []
            for c in range(m):
                th = -tmax + 2.0 * tmax * c / (m - 1)
                ua = max(0.0, 1.0 - (zf - z) / max(0.05, 2.0 * sobre))  # (a beira sobe nos primeiros 2·sobre)
                ub = max(0.0, 1.0 - (z - zt) / max(0.05, 2.0 * sobre))
                sobe = (frente * ua * ua * kf(th) + tras * ub * ub) / max(0.2, pf.h(z))
                q = pf.ponto(zi(z, th), th, sobe)
                if frente and avanca:
                    q.z += avanca * ua * ua * max(0.0, math.cos(th)) ** 2
                q += (q - V((0.0, pf.y(z), z))).normalized() * ruido * noise.noise(q * 2.5 + off)
                linha.append(q)
            grade.append(linha)
        IA.casca(no_, grade, pf.y, esp, PELE, casco(sem + i), borda=0.15, smooth=False, liso_dentro=True)
        if frente:
            faixa((za + sobre * 0.85, za - 0.01), frente)
        if tras:
            faixa((zb + 0.01, zb - sobre * 0.85), tras)


def tampa(no_, pf, z0, z1, sem, k=0.97, m=11):
    """O fundo escuro da boca do casco (a carne debaixo da aba, atrás da viseira): o miolo que fecha a abertura."""
    tmax = R(pf.tmax)
    aneis = [[pf.ponto(z, -tmax + 2.0 * tmax * c / (m - 1), k - 1.0) for c in range(m)] for z in (z0, z1)]
    O.aneis(no_, aneis, PELE, carne(sem), smooth=False)


def viseira_v(no_, topo, R0, Lz, chev, inclina, arco, sem, esp=0.045, n=3, m=5, quilha=0.04, fundo=0.12):
    """O escudo da cara, de frente um V (relatório §290): a casca curva em volta de um eixo que desce pela frente,
    larga no alto, com a beira de cima em chevron (as pontas mais baixas) e a brasa logo acima dela, e fechando num
    bico embaixo, onde fica a boca. `topo`: o meio da beira de cima; `inclina`: graus que o pé vem para a frente.
    O V fecha só na largura: o meio fica a R0 do eixo de cima a baixo e os lados recuam `fundo` (a curva)."""
    tmp = O.no("_viseira")
    a = R(arco / 2.0)
    grade, luz = [], [[], []]
    for i in range(n):
        u = i / (n - 1)
        linha = []
        for k in range(m):
            v = -1.0 + 2.0 * k / (m - 1)
            th = a * v
            z0 = chev * abs(v) ** 1.3
            z = z0 + (Lz - z0) * u
            larg = R0 * (1.0 - 0.9 * u ** 1.25)
            y = R0 - fundo * (1.0 - math.cos(th)) + quilha * max(0.0, 1.0 - 2.0 * abs(v)) * (1.0 - u)
            linha.append(V((larg * math.sin(th), y, z)))
            if i == 0:
                for j, dz in enumerate((0.015, -0.1)):
                    luz[j].append(V((R0 * 0.97 * math.sin(th), R0 - 0.025 - fundo * (1.0 - math.cos(th)), z0 + dz)))
        grade.append(linha)
    IA.casca(tmp, grade, 0.0, esp, PELE, casco(sem), borda=0.25, smooth=False)
    IA.casca(tmp, luz, 0.0, 0.012, BRASA, IA.luz_fn, borda=0.0)
    t = R(inclina)
    M = Matrix(((1.0, 0.0, 0.0), (0.0, math.sin(t), -math.cos(t)), (0.0, math.cos(t), math.sin(t)))).to_4x4()
    M.translation = V(topo) - R0 * V((0.0, math.sin(t), math.cos(t)))
    bmesh.ops.transform(tmp.bm, matrix=M, verts=tmp.bm.verts)
    no_.anexar(tmp.bm)


def mandibula4(nome, s, sem):
    """A pinça de osso de lado da boca: sai para fora e para a frente e volta para dentro em gancho, com a serra no
    gume de fora (de frente, as duas abraçam a boca)."""
    m = O.no(nome)
    pts = [(0.0, 0.0, 0.0), (s * 0.15, -0.01, 0.08), (s * 0.25, -0.07, 0.17), (s * 0.22, -0.16, 0.26),
           (s * 0.08, -0.21, 0.31)]
    IA.tubo(m, pts, lambda u: 0.05 * (1.0 - u ** 1.6) + 0.006, PELE,
            IA.ponta_fn(pts[0], pts[-1], a0=0.3, a1=1.0, de=0.0, r=0.5, rn=0.2, sem=sem), n=12, lados=6,
            secao=(1.15, 0.4), ponta=True, smooth=False)
    cs = O.catmull([V(q) for q in pts], 12)
    meio = V((s * 0.1, -0.1, 0.17))  # (o centro do C: a serra aponta para longe dele)
    for k, j in enumerate((3, 5, 7, 9)):
        p = cs[j]
        d = (cs[j + 1] - cs[j - 1]).normalized()
        fora = p - meio
        fora = (fora - d * fora.dot(d)).normalized()
        IA.espinho(m, p, p + fora * (0.06 - 0.008 * k) + d * 0.03, 0.024, PELE,
                   fn=IA.ponta_fn(p, p + fora * 0.06, a0=0.6, de=0.0), lados=4, sem=sem + k)
    IA.placa(m, -0.02, 0.12, 0.05, 0.035, 0.045, 0.03, lambda z: 0.0, PELE, casco(sem), arco=200.0, esp=0.012, n=3,
             m=6, gira=s * 30.0, borda=0.1, smooth=False)
    return m


def rastejador():
    esq = {"escala": round(1.0 / 1.44, 4), "altura": H0, "raio": 0.58, "voa": False,
           "cabeca": [0.0, _y(0.44), 0.86], "abdomen": [0.0, 0.05, -0.12],
           "mandibulas": [[0.12, _y(0.42), 0.93], [-0.12, _y(0.42), 0.93]],
           "pernas": [
               {"par": 0, "quadril": [0.3, -0.04, 0.4], "l1": 0.62, "l2": 0.95, "pe": [0.86, -H0, 0.86], "polo": [0.3, 1.0, 0.25]},
               {"par": 1, "quadril": [0.36, -0.04, 0.14], "l1": 0.62, "l2": 0.95, "pe": [1.02, -H0, 0.3], "polo": [0.3, 1.0, 0.05]},
               {"par": 2, "quadril": [0.36, -0.04, -0.13], "l1": 0.62, "l2": 0.95, "pe": [1.02, -H0, -0.3], "polo": [0.3, 1.0, -0.05]},
               {"par": 3, "quadril": [0.3, -0.04, -0.4], "l1": 0.62, "l2": 0.95, "pe": [0.88, -H0, -0.86], "polo": [0.3, 1.0, -0.25]}]}
    pc = {}
    # o casco inteiro num perfil só: (z, meia largura, meia altura, centro), com o alto do conceito de lado
    nos = [(0.78, 0.38, 0.95, 0.7), (0.6, 0.43, 1.03, 0.72), (0.4, 0.46, 1.1, 0.74), (0.2, 0.47, 1.18, 0.75),
           (0.0, 0.48, 1.2, 0.76), (-0.3, 0.48, 1.17, 0.76), (-0.58, 0.43, 1.06, 0.73), (-0.8, 0.34, 0.9, 0.68),
           (-0.97, 0.18, 0.68, 0.6)]
    cr = 0.04
    PF = Perfil([(z, w, topo - c - cr, _y(c)) for z, w, topo, c in nos], p=1.85, crista=cr, tmax=122.0)
    t = O.no("torax")
    miolo(t, [(0, _y(0.6), 0.8), (0, _y(0.62), 0.4), (0, _y(0.62), -0.18)], lambda u: 0.27 + 0.05 * math.sin(math.pi * u),
          (0.75, 1.25), 1)
    domo(t, PF, [0.78, 0.56, 0.33, 0.1, -0.12], 1, degrau=0.075, fim=True, luz=(0.55, 0.88), alto=1.4, avanca=0.05,
         inclina=0.1, flanco=0.15)
    tampa(t, PF, 0.77, 0.66, 8)
    viseira_v(t, (0.0, _y(0.92), 0.8), 0.31, 0.43, 0.13, 34.0, 150.0, 9)
    barriga(t, [(0.78, -0.16, 0.26, 0.17, 0.3, 0.2, _y(0.6))], 40)
    pc["torax"] = t
    ab = O.no("abdomen")
    miolo(ab, [(0, _y(0.62), -0.05), (0, _y(0.62), -0.5), (0, _y(0.58), -0.9)], lambda u: 0.29 * (1.0 - 0.55 * u) + 0.03,
          (0.75, 1.25), 2)
    domo(ab, PF, [-0.1, -0.36, -0.6, -0.8, -1.0], 5, degrau=0.06, telhado=True, inclina=0.1)
    tampa(ab, PF, -0.9, -0.985, 9)
    barriga(ab, [(-0.1, -0.82, 0.3, 0.2, 0.18, 0.12, _y(0.6))], 50)
    b = V((0.0, _y(0.56), -0.9))  # o bico de osso de trás (de costas, o V claro embaixo)
    IA.espinho(ab, b, b + V((0.0, -0.1, -0.2)), 0.13, PELE, fn=IA.ponta_fn(b, b + V((0, -0.1, -0.2)), a0=0.5, de=0.0),
               lados=4, sem=61)
    pivo(ab, esq["abdomen"])
    pc["abdomen"] = ab
    c = O.no("cabeca")
    boca_c = V((0.0, _y(0.39), 0.97))
    IA.tubo(c, [(0, _y(0.45), 0.76), (0, _y(0.42), 0.9), boca_c], lambda u: 0.14 * (1.0 - 0.3 * u), PELE, carne(70),
            lados=10, secao=(0.8, 1.0))
    for k in range(4):  # as presas de cima e de baixo, e as duas grandes do canto
        x = (k - 1.5) * 0.036
        q = V((x, _y(0.46), 1.0 - 0.01 * abs(k - 1.5)))
        IA.espinho(c, q, q + V((0.0, -0.065 + 0.01 * abs(k - 1.5), 0.015)), 0.016, PELE,
                   fn=IA.ponta_fn(q, q + V((0, -0.08, 0)), a0=0.85, de=0.0), lados=5, sem=71 + k)
    for k in range(3):
        x = (k - 1) * 0.04
        q = V((x, _y(0.32), 0.99))
        IA.espinho(c, q, q + V((0.0, 0.055, 0.015)), 0.015, PELE, fn=IA.ponta_fn(q, q + V((0, 0.06, 0)), a0=0.85, de=0.0),
                   lados=5, sem=76 + k)
    for s_ in (-1, 1):
        q = V((s_ * 0.075, _y(0.46), 0.98))
        IA.espinho(c, q, q + V((s_ * 0.012, -0.21, 0.05)), 0.02, PELE, fn=IA.ponta_fn(q, q + V((0, -0.2, 0)), a0=0.85, de=0.0),
                   lados=5, sem=80 + s_)
    pivo(c, esq["cabeca"])
    pc["cabeca"] = c
    pc["mandibula_e"] = mandibula4("mandibula_e", 1, 85)
    pc["mandibula_d"] = mandibula4("mandibula_d", -1, 86)
    for p in esq["pernas"]:
        k = p["par"]
        pc["coxa_%d" % k] = coxa4("coxa_%d" % k, p["l1"], 0.072, 0.056, 10 * k + 1)
        pc["canela_%d" % k] = canela4("canela_%d" % k, p["l2"], 0.052, 10 * k + 5)
    return pc, esq


def corredor():
    esq = {"escala": 1.0, "altura": 1.0, "raio": 0.72, "voa": False, "cabeca": [0.0, -0.12, 0.62],
           "abdomen": [0.0, 0.0, -0.42], "mandibulas": [[0.13, -0.17, 0.84], [-0.13, -0.17, 0.84]],
           "pernas": [
               {"par": 0, "quadril": [0.34, -0.1, 0.24], "l1": 0.95, "l2": 1.75, "pe": [1.3, -1.0, 1.05], "polo": [0.3, 1.0, 0.1]},
               {"par": 1, "quadril": [0.34, -0.1, -0.3], "l1": 1.0, "l2": 1.8, "pe": [1.3, -1.0, -1.25], "polo": [0.3, 1.0, -0.15]}],
           "bracos": {"ombro": [0.26, -0.16, 0.5], "l1": 0.55, "l2": 1.35, "guarda": [0.36, 0.28, 1.12],
                      "golpe": [0.15, -0.95, 1.75], "erguida": [0.55, 1.15, 0.75], "polo": [0.45, 1.0, -0.5]}}
    pc = {}
    t = O.no("torax")
    miolo(t, [(0, -0.12, 0.72), (0, -0.07, 0.3), (0, -0.05, -0.05), (0, -0.08, -0.45)],
          lambda u: 0.2 + 0.1 * math.sin(math.pi * u), (0.85, 1.25), 1)
    # o escudo do tórax: a viseira em proa (baixa e estreita), e duas chapas que sobem para trás
    PT = Perfil([(1.06, 0.12, 0.05, -0.16), (0.86, 0.3, 0.18, -0.1), (0.55, 0.46, 0.36, -0.04),
                 (0.15, 0.54, 0.48, 0.0), (-0.48, 0.56, 0.5, 0.0)], p=2.6, crista=0.06, tmax=122.0)
    carapaca(t, PT, [1.06, 0.6, 0.1, -0.48], 2, degrau=0.07)
    olhos_beira(t, PT, (0.9, 0.8, 0.7), (0.032, 0.028, 0.025))
    esporas(t, PT, (0.42, 0.22, -0.05, -0.3), 0.27, 0.05, 20)
    viseira(t, (1.06, 0.6, 0.12, 0.05, 0.4, 0.3, PT.y, 0.0), 0.46, 0.065, 5)
    quilha(t, [((0, 0.5, 0.42), 0.22, 0.12), ((0, 0.6, 0.02), 0.34, 0.18), ((0, 0.6, -0.34), 0.3, 0.18)], 40)
    barriga(t, [(0.5, -0.4, 0.24, 0.12, 0.28, 0.14, -0.12)], 45)
    pc["torax"] = t
    ab = O.no("abdomen")
    miolo(ab, [(0, -0.05, -0.36), (0, 0.0, -0.75), (0, -0.02, -1.1), (0, -0.08, -1.42)],
          lambda u: 0.22 + 0.14 * math.sin(math.pi * min(1.0, u * 1.2)), (0.85, 1.2), 2)
    PA = Perfil([(-0.36, 0.5, 0.46, 0.0), (-0.72, 0.58, 0.54, 0.04), (-1.05, 0.5, 0.44, 0.02),
                 (-1.35, 0.3, 0.24, -0.02), (-1.58, 0.07, 0.05, -0.05)], p=2.6, crista=0.06, tmax=120.0)
    carapaca(ab, PA, [-0.36, -0.76, -1.12, -1.58], 6, degrau=0.07)
    esporas(ab, PA, (-0.55, -0.9, -1.2), 0.27, 0.05, 50)
    quilha(ab, [((0, 0.6, -0.56), 0.34, 0.2), ((0, 0.58, -0.94), 0.3, 0.18), ((0, 0.36, -1.26), 0.2, 0.12)], 80)
    barriga(ab, [(-0.4, -1.3, 0.24, 0.12, 0.1, 0.06, -0.1)], 85)
    IA.espinho(ab, (0, -0.04, -1.5), (0, 0.12, -1.9), 0.07, PELE, sem=90, de=0.2)
    pivo(ab, esq["abdomen"])
    pc["abdomen"] = ab
    c = O.no("cabeca")
    cara(c, 0.48, 0.92, 0.15, 0.11, -0.14, [(0.135, -0.11, 0.66), (0.12, -0.135, 0.76), (0.095, -0.155, 0.85)],
         [0.034, 0.029, 0.024], [(0.06, -0.24, 0.82), (0.08, -0.36, 0.98), (0.02, -0.42, 1.1)], 0.042, 100)
    pivo(c, esq["cabeca"])
    pc["cabeca"] = c
    boca(pc, esq, 0.44, 0.055, 110)
    patas(pc, esq, (0.12, 0.085), 0.1, dentes=5)
    pc["braco"] = braco(0.55, 0.085, 120)
    pc["foice"] = foice(1.35, 0.13, 130)
    return pc, esq


def cuspidor():
    esq = {"escala": 1.0, "altura": 0.8, "raio": 0.62, "voa": False, "cabeca": [0.0, -0.12, 0.85],
           "abdomen": [0.0, 0.2, -0.55], "mandibulas": [[0.16, -0.19, 1.03], [-0.16, -0.19, 1.03]],
           "pernas": [
               {"par": 0, "quadril": [0.45, -0.09, 0.42], "l1": 0.95, "l2": 1.4, "pe": [1.5, -0.8, 1.25], "polo": [0.3, 1.0, 0.1]},
               {"par": 1, "quadril": [0.45, -0.09, -0.45], "l1": 0.95, "l2": 1.45, "pe": [1.5, -0.8, -1.4], "polo": [0.3, 1.0, -0.15]}]}
    pc = {}
    t = O.no("torax")
    miolo(t, [(0, -0.1, 0.84), (0, -0.04, 0.25), (0, -0.06, -0.55)], lambda u: 0.26 + 0.1 * math.sin(math.pi * u),
          (0.72, 1.3), 1)
    PT = Perfil([(1.16, 0.14, 0.06, -0.15), (0.92, 0.38, 0.22, -0.09), (0.5, 0.62, 0.42, -0.03),
                 (0.0, 0.7, 0.48, 0.0), (-0.62, 0.66, 0.44, 0.0)], p=2.7, crista=0.06, tmax=122.0)
    carapaca(t, PT, [1.16, 0.62, 0.02, -0.62], 1, degrau=0.08, esp=0.065)
    olhos_beira(t, PT, (1.0, 0.9, 0.79), (0.034, 0.03, 0.026))
    esporas(t, PT, (0.62, 0.36, 0.08, -0.22, -0.46), 0.28, 0.05, 10)
    viseira(t, (1.16, 0.62, 0.14, 0.06, 0.5, 0.36, PT.y, 0.0), 0.5, 0.07, 5)
    quilha(t, [((0, 0.36, 0.78), 0.16, 0.08), ((0, 0.5, 0.3), 0.24, 0.12)], 40)
    barriga(t, [(0.7, -0.5, 0.28, 0.1, 0.32, 0.12, -0.12)], 45)
    pc["torax"] = t
    ab = O.no("abdomen")
    # a bolsa da carga, acesa, presa embaixo do cano, e o cano por cima do corpo
    O.bolha(ab, (0, 0.28, -0.88), (0.34, 0.3, 0.34), ACIDO, IA.luz_fn, sub=2, ruido=0.1)
    placa(ab, -0.55, -1.2, 0.38, 0.34, 0.3, 0.26, 0.3, 50, aba=0.05, arco=200.0, esp=0.05)
    boca_c = canhao(ab, [(0, 0.15, -0.6), (0, 0.75, -0.98), (0, 1.35, -0.78), (0, 1.66, -0.2), (0, 1.74, 0.45),
                         (0, 1.74, 0.9)], lambda u: 0.27 - 0.06 * math.sin(math.pi * u), 60, aneis=4)
    pivo(ab, esq["abdomen"])
    pc["abdomen"] = ab
    esq["boca"] = [round(boca_c.x, 3), round(boca_c.y, 3), round(boca_c.z, 3)]
    c = O.no("cabeca")
    cara(c, 0.7, 1.1, 0.17, 0.12, -0.12, [(0.15, -0.09, 0.9), (0.13, -0.115, 1.0), (0.1, -0.135, 1.08)],
         [0.034, 0.028, 0.023], [(0.07, -0.22, 1.02), (0.09, -0.34, 1.17), (0.025, -0.4, 1.28)], 0.042, 100)
    pivo(c, esq["cabeca"])
    pc["cabeca"] = c
    boca(pc, esq, 0.4, 0.05, 110)
    patas(pc, esq, (0.12, 0.09), 0.1, dentes=5, espora=0.7)
    return pc, esq


def zumbidor():
    esq = {"escala": 1.1, "altura": 0.0, "raio": 0.45, "voa": True, "cabeca": [0.0, -0.06, 0.5],
           "abdomen": [0.0, 0.0, -0.2], "mandibulas": [[0.075, -0.11, 0.66], [-0.075, -0.11, 0.66]],
           "asas": [{"base": [0.12, 0.17, 0.18], "dir": [1.0, 0.18, 0.3], "comp": 1.5, "fase": 0.0},
                    {"base": [0.12, 0.15, -0.02], "dir": [1.0, 0.1, -0.35], "comp": 1.5, "fase": 0.25}],
           "pernas": [
               {"par": 0, "quadril": [0.12, -0.12, 0.2], "l1": 0.38, "l2": 0.55, "pe": [0.3, -0.55, 0.35], "polo": [0.5, 1.0, 0.6]},
               {"par": 1, "quadril": [0.12, -0.12, -0.05], "l1": 0.4, "l2": 0.58, "pe": [0.32, -0.6, -0.4], "polo": [0.5, 1.0, -0.4]}],
           "bracos": {"ombro": [0.12, -0.12, 0.42], "l1": 0.38, "l2": 0.85, "guarda": [0.14, -0.42, 0.66],
                      "golpe": [0.1, -0.95, 1.25], "erguida": [0.3, 0.2, 0.95], "polo": [0.4, 1.0, -0.6]}}
    pc = {}
    t = O.no("torax")
    miolo(t, [(0, -0.05, 0.52), (0, -0.01, 0.12), (0, -0.03, -0.24)], lambda u: 0.12 + 0.05 * math.sin(math.pi * u),
          (0.9, 1.1), 1)
    PT = Perfil([(0.78, 0.07, 0.04, -0.08), (0.56, 0.2, 0.14, -0.04), (0.2, 0.27, 0.21, 0.0),
                 (-0.26, 0.25, 0.19, 0.0)], p=2.5, crista=0.03, tmax=118.0)
    carapaca(t, PT, [0.78, 0.32, -0.26], 1, degrau=0.035, esp=0.03, fenda=0.022)
    olhos_beira(t, PT, (0.64, 0.56, 0.48), (0.026, 0.023, 0.02))
    esporas(t, PT, (0.42, 0.0), 0.12, 0.022, 10, desce=0.5)
    viseira(t, (0.78, 0.32, 0.07, 0.04, 0.24, 0.18, PT.y, 0.0), 0.2, 0.03, 5)
    quilha(t, [((0, 0.24, 0.1), 0.14, 0.08)], 20)
    pc["torax"] = t
    ab = O.no("abdomen")
    miolo(ab, [(0, -0.01, -0.18), (0, 0.01, -0.6), (0, -0.03, -1.05), (0, -0.11, -1.36)],
          lambda u: 0.12 + 0.06 * math.sin(math.pi * min(1.0, u * 1.3)), (0.85, 1.05), 2)
    PA = Perfil([(-0.14, 0.22, 0.17, 0.0), (-0.5, 0.25, 0.19, 0.02), (-0.92, 0.17, 0.13, -0.02),
                 (-1.34, 0.04, 0.035, -0.07)], p=2.5, crista=0.03, tmax=116.0)
    carapaca(ab, PA, [-0.14, -0.5, -0.9, -1.34], 5, degrau=0.035, esp=0.03, fenda=0.022)
    quilha(ab, [((0, 0.22, -0.36), 0.12, 0.07), ((0, 0.2, -0.72), 0.1, 0.07)], 30)
    IA.espinho(ab, (0, -0.1, -1.3), (0, -0.32, -1.78), 0.045, PELE, sem=35, de=0.2)
    pivo(ab, esq["abdomen"])
    pc["abdomen"] = ab
    c = O.no("cabeca")
    cara(c, 0.4, 0.72, 0.11, 0.085, -0.06, [(0.1, -0.04, 0.52), (0.085, -0.065, 0.6)], [0.03, 0.024],
         [(0.04, -0.15, 0.66), (0.05, -0.23, 0.78), (0.012, -0.26, 0.86)], 0.024, 40)
    pivo(c, esq["cabeca"])
    pc["cabeca"] = c
    boca(pc, esq, 0.22, 0.028, 50)
    patas(pc, esq, (0.04, 0.032), 0.034, dentes=0, espora=0.4)
    pc["braco"] = braco(0.38, 0.05, 60)
    pc["foice"] = foice(0.85, 0.075, 70, dentes=6, desce=0.26)
    pc["asa"] = asa(1.5, 0.3, 80)
    return pc, esq


def couracado():
    esq = {"escala": 1.15, "altura": 0.8, "raio": 0.95, "voa": False, "cabeca": [0.0, -0.32, 1.55],
           "abdomen": [0.0, 0.0, -0.6], "mandibulas": [[0.22, -0.42, 1.74], [-0.22, -0.42, 1.74]],
           "pernas": [
               {"par": 0, "quadril": [0.62, -0.22, 0.75], "l1": 0.52, "l2": 0.66, "pe": [1.05, -0.8, 1.1], "polo": [0.4, 1.0, 0.3]},
               {"par": 1, "quadril": [0.62, -0.22, -0.7], "l1": 0.52, "l2": 0.68, "pe": [1.05, -0.8, -1.2], "polo": [0.4, 1.0, -0.2]}]}
    pc = {}
    t = O.no("torax")
    miolo(t, [(0, -0.2, 1.4), (0, -0.08, 0.5), (0, -0.07, -0.6)], lambda u: 0.42 + 0.14 * math.sin(math.pi * u),
          (0.75, 1.25), 1)
    # o aríete: a proa grossa que desce e cobre a cara; atrás, as chapas da corcova
    PT = Perfil([(2.1, 0.18, 0.08, -0.42), (1.8, 0.55, 0.36, -0.27), (1.3, 0.86, 0.7, -0.06),
                 (0.6, 0.98, 0.98, 0.14), (-0.66, 0.94, 0.92, 0.14)], p=2.8, crista=0.1, tmax=114.0)
    carapaca(t, PT, [2.1, 1.22, 0.25, -0.66], 1, degrau=0.12, esp=0.1, fenda=0.05, passo=0.13)
    olhos_beira(t, PT, (1.85, 1.68, 1.5), (0.05, 0.045, 0.04))
    esporas(t, PT, (1.45, 1.1, 0.7, 0.3, -0.1, -0.45), 0.42, 0.08, 10, desce=0.55)
    viseira(t, (2.1, 1.22, 0.18, 0.08, 0.8, 0.62, PT.y, 0.0), 0.62, 0.1, 5)
    quilha(t, [((0, 0.3, 1.7), 0.22, 0.1), ((0, 0.78, 1.15), 0.4, 0.18), ((0, 1.16, 0.5), 0.5, 0.22),
               ((0, 1.14, -0.2), 0.46, 0.22)], 40)
    for s_ in (-1, 1):  # as presas
        IA.tubo(t, [(s_ * 0.46, -0.44, 1.5), (s_ * 0.62, -0.44, 1.95), (s_ * 0.58, -0.22, 2.35)],
                lambda u: 0.12 * (1.0 - u) + 0.01, PELE, osso((s_ * 0.46, -0.44, 1.5), (s_ * 0.58, -0.22, 2.35), de=0.15),
                n=10, lados=9, ponta=True)
    barriga(t, [(1.3, -0.6, 0.5, 0.2, 0.55, 0.22, -0.22)], 55)
    pc["torax"] = t
    ab = O.no("abdomen")
    miolo(ab, [(0, -0.06, -0.55), (0, -0.02, -1.2), (0, -0.12, -1.95)], lambda u: 0.44 * (1.0 - 0.6 * u) + 0.06,
          (0.8, 1.2), 2)
    PA = Perfil([(-0.52, 0.88, 0.88, 0.12), (-1.0, 0.8, 0.7, 0.02), (-1.45, 0.52, 0.42, -0.08),
                 (-1.85, 0.08, 0.07, -0.16)], p=2.8, crista=0.1, tmax=114.0)
    carapaca(ab, PA, [-0.52, -1.15, -1.85], 5, degrau=0.1, esp=0.09, fenda=0.05, passo=0.13)
    esporas(ab, PA, (-0.8, -1.3, -1.6), 0.38, 0.07, 60)
    quilha(ab, [((0, 1.02, -0.82), 0.4, 0.2), ((0, 0.72, -1.3), 0.32, 0.16)], 90)
    pivo(ab, esq["abdomen"])
    pc["abdomen"] = ab
    c = O.no("cabeca")
    cara(c, 1.3, 1.78, 0.24, 0.17, -0.34, [(0.22, -0.3, 1.5), (0.2, -0.33, 1.62), (0.16, -0.36, 1.72)],
         [0.045, 0.038, 0.032], [(0.1, -0.52, 1.72), (0.13, -0.68, 1.95), (0.04, -0.74, 2.1)], 0.06, 100)
    pivo(c, esq["cabeca"])
    pc["cabeca"] = c
    boca(pc, esq, 0.5, 0.08, 110)
    patas(pc, esq, (0.2, 0.17), 0.17, dentes=3, espora=0.8, placa_ate=0.45)
    return pc, esq


def matriz():
    esq = {"escala": 1.9, "altura": 1.42, "raio": 0.85, "voa": False, "cabeca": [0.0, -0.2, 1.0],
           "abdomen": [0.0, 0.0, -0.45], "mandibulas": [[0.2, -0.3, 1.22], [-0.2, -0.3, 1.22]],
           "pernas": [
               {"par": 0, "quadril": [0.48, -0.1, 0.5], "l1": 1.1, "l2": 2.2, "pe": [1.55, -1.42, 1.2], "polo": [0.3, 1.0, 0.1]},
               {"par": 1, "quadril": [0.52, -0.1, 0.0], "l1": 1.1, "l2": 2.2, "pe": [1.75, -1.42, 0.0], "polo": [0.3, 1.0, 0.0]},
               {"par": 2, "quadril": [0.48, -0.1, -0.5], "l1": 1.12, "l2": 2.25, "pe": [1.55, -1.42, -1.25], "polo": [0.3, 1.0, -0.15]}]}
    pc = {}
    t = O.no("torax")
    miolo(t, [(0, -0.14, 1.0), (0, -0.02, 0.3), (0, -0.02, -0.48)], lambda u: 0.46 + 0.12 * math.sin(math.pi * u),
          (0.78, 1.18), 1)
    PT = Perfil([(1.34, 0.24, 0.12, -0.18), (1.02, 0.62, 0.48, -0.08), (0.5, 0.84, 0.7, 0.02),
                 (-0.1, 0.9, 0.76, 0.06), (-0.52, 0.86, 0.72, 0.06)], p=2.7, crista=0.09, tmax=118.0)
    carapaca(t, PT, [1.34, 0.66, 0.08, -0.52], 1, degrau=0.1, esp=0.09, fenda=0.05, passo=0.13)
    olhos_beira(t, PT, (1.18, 1.06, 0.94, 0.82), (0.055, 0.05, 0.045, 0.04))
    esporas(t, PT, (0.9, 0.6, 0.3, 0.0, -0.3), 0.4, 0.07, 10)
    viseira(t, (1.34, 0.66, 0.24, 0.12, 0.66, 0.52, PT.y, 0.0), 0.6, 0.09, 5)
    quilha(t, [((0, 0.6, 0.98), 0.3, 0.14), ((0, 0.86, 0.42), 0.5, 0.25), ((0, 0.92, -0.16), 0.52, 0.26)], 40)
    for s_ in (-1, 1):
        for k in range(3):  # os chifres de lado
            b = V((s_ * 0.86, 0.36 + 0.05 * k, 0.45 - 0.3 * k))
            IA.espinho(t, b, b + V((s_ * 0.5, 0.32, -0.25)), 0.07, PELE, sem=50 + 3 * k + s_, de=0.25)
    barriga(t, [(0.8, -0.4, 0.42, 0.18, 0.5, 0.22, -0.22)], 55)
    pc["torax"] = t
    ab = O.no("abdomen")
    miolo(ab, [(0, -0.06, -0.42), (0, -0.01, -0.95), (0, -0.06, -1.5), (0, -0.16, -1.82)],
          lambda u: 0.5 * (1.0 - 0.6 * u) + 0.08, (0.8, 1.15), 2)
    # a bolsa das crias: acesa embaixo, vista entre as costelas da barriga
    O.bolha(ab, (0, -0.36, -1.0), (0.36, 0.28, 0.56), BRASA, IA.luz_fn, sub=2, ruido=0.12)
    for k in range(5):
        z = -0.52 - 0.22 * k
        placa(ab, z, z - 0.16, 0.5, 0.42, 0.48, 0.4, -0.26, 60 + k, aba=0.0, arco=150.0, esp=0.05, baixo=True,
              borda=0.1, fn=IA.pinta(r=0.4, rn=0.3, g=0.05, gn=0.2, sem=60 + k))
    PA = Perfil([(-0.38, 0.84, 0.72, 0.06), (-0.86, 0.88, 0.74, 0.06), (-1.32, 0.66, 0.54, 0.0),
                 (-1.9, 0.1, 0.08, -0.08)], p=2.7, crista=0.09, tmax=112.0)
    carapaca(ab, PA, [-0.38, -0.88, -1.34, -1.9], 5, degrau=0.1, esp=0.09, fenda=0.05, passo=0.13)
    esporas(ab, PA, (-0.66, -1.12, -1.55), 0.36, 0.065, 70)
    quilha(ab, [((0, 0.88, -0.66), 0.48, 0.25), ((0, 0.76, -1.12), 0.4, 0.2), ((0, 0.52, -1.55), 0.3, 0.16)], 95)
    pivo(ab, esq["abdomen"])
    pc["abdomen"] = ab
    c = O.no("cabeca")
    cara(c, 0.78, 1.32, 0.26, 0.18, -0.22, [(0.24, -0.17, 0.92), (0.22, -0.2, 1.04), (0.19, -0.23, 1.15),
                                            (0.15, -0.25, 1.24)], [0.05, 0.044, 0.038, 0.032],
         [(0.1, -0.4, 1.22), (0.14, -0.6, 1.48), (0.04, -0.68, 1.66)], 0.065, 100)
    pivo(c, esq["cabeca"])
    pc["cabeca"] = c
    boca(pc, esq, 0.62, 0.075, 110)
    patas(pc, esq, (0.13, 0.095), 0.12, dentes=7, espora=0.9)
    return pc, esq


ESPECIES = {"rastejador": rastejador, "corredor": corredor, "cuspidor": cuspidor, "zumbidor": zumbidor,
            "couracado": couracado, "matriz": matriz}
# os triângulos de cada peça (o desbaste só passa de 1,25 vez isto)
ALVO = {
    "rastejador": {"torax": 1500, "abdomen": 1100, "cabeca": 300, "mandibula": 160, "coxa": 170, "canela": 200},
    "corredor": {"torax": 1700, "abdomen": 1500, "cabeca": 800, "mandibula": 220, "coxa": 380, "canela": 380,
                 "braco": 260, "foice": 420},
    "cuspidor": {"torax": 1600, "abdomen": 2600, "cabeca": 800, "mandibula": 220, "coxa": 380, "canela": 380},
    "zumbidor": {"torax": 900, "abdomen": 1200, "cabeca": 500, "mandibula": 160, "coxa": 180, "canela": 180,
                 "braco": 200, "foice": 320, "asa": 420},
    "couracado": {"torax": 2600, "abdomen": 1800, "cabeca": 900, "mandibula": 240, "coxa": 420, "canela": 420},
    "matriz": {"torax": 2600, "abdomen": 2800, "cabeca": 1100, "mandibula": 260, "coxa": 420, "canela": 480},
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
    for nome, mg in I.pose(esq, I.corpo_em(0, alt, 0.0, alt, rola=math.pi * 0.92), boca=0.8, morto=True,
                           levanta=-0.5):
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
            bpy.data.objects.remove(ob)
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
    return IA.por(obs, esq, x, z, rumo, s, **kw)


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


def conceito(esp, bioma):
    """As três vistas da folha de conceito dele (relatório §290), sem perspectiva e na escala da folha (337 px por
    metro, o chão na mesma linha): de frente, de costas e de lado com a cabeça à esquerda."""
    os.makedirs(SAIDA, exist_ok=True)
    sc = cena(bioma)
    sc.cycles.samples = 32
    sc.render.resolution_x, sc.render.resolution_y = 780, 520
    sc.render.film_transparent = True
    for o in list(sc.collection.objects):
        if o.type == "MESH":
            bpy.data.objects.remove(o)
    sol = next(o for o in sc.collection.objects if o.type == "LIGHT")
    obs, esq, total = construir_foto(esp)
    s = escala_jogo(esp, esq)
    print("CONCEITO %s: %d triângulos vivos, escala %.3f" % (esp, total, s))
    por(obs, esq, 0.0, 0.0, 0.0, s, boca=0.3)
    h = 0.564
    for nome, de, para in (("frente", (0.0, h, 30.0), (0.0, h, 0.0)), ("costas", (0.0, h, -30.0), (0.0, h, 0.0)),
                           ("lado", (30.0, h, 0.12), (0.0, h, 0.12))):
        IA.camera(sc, de, para, 50.0)
        olho = (V(de) - V(para)).normalized()
        luz = (olho + V((0.0, 1.1, 0.0)) + olho.cross(V((0.0, 1.0, 0.0))) * 0.5).normalized()
        sol.rotation_euler = (K.G2B @ luz).to_track_quat("Z", "Y").to_euler()
        sc.camera.data.type = "ORTHO"
        sc.camera.data.ortho_scale = 780.0 / 337.0
        IA.render(sc, "conceito_%s_%s" % (esp, nome))
    IA.camera(sc, (1.7, 1.5, 2.3), (0.0, 0.6, 0.25), 38.0)
    olho = V((1.7, 0.9, 2.05)).normalized()
    sol.rotation_euler = (K.G2B @ (olho + V((0.0, 1.1, 0.0)) + V((-0.4, 0.0, 0.3))).normalized()).to_track_quat(
        "Z", "Y").to_euler()
    sc.camera.data.type = "PERSP"
    IA.render(sc, "conceito_%s_34" % esp)
    IA.camera(sc, (0.55, 0.95, 2.4), (0.0, 0.6, 0.85), 30.0)
    IA.render(sc, "conceito_%s_cara" % esp)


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
