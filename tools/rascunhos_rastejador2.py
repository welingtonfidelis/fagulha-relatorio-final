#!/usr/bin/env python3
"""Folha 2D da proposta nova do rastejador (relatório §259), pela descrição dele, a partir do caminho C (o bote).

Ele gostou do C da folha anterior (§258), mas não do corpo, e mandou a descrição:
- silhueta e postura: agressiva, inclinada para a frente, sem olhos visíveis; o corpo compacto no centro e a crista
  dorsal pontiaguda, angulada para trás;
- cabeça e mandíbulas: sem rosto; a frente é tomada por mandíbulas enormes e alongadas em pinça horizontal, com
  fileiras de dentes serrilhados na beira de dentro, e uma mandíbula de baixo menor e espinhosa, curvada para cima;
- braços: dois, longos e articulados, dobrados sobre as costas, acabando em lâminas de foice;
- pernas: quatro, longas, finas e de várias juntas, acabando em ponta, sem pé nem dedo;
- cor: a quitina preta e brilhante, como molhada, cortada por listras serrilhadas laranja e âmbar nas juntas, nos lados
  da carapaça e na beira das mandíbulas.

A forma é nossa (as placas da couraça, a crista em lâminas, a pinça e a foice desenhadas aqui); nada vem da malha de
outro jogo.

    python3 tools/rascunhos_rastejador2.py
    -> tools/capturas/rastejador/proposta.png

Metros: y para cima, z para a frente (as mandíbulas em +z), o chão em y = 0.
"""
import math
import os
import random

import proposta_sonda as ps
import rascunhos_aliens as ra
import rascunhos_base as rb
import rascunhos_rastejador as rr
import recon02 as r
from rascunhos_base import mover

SAIDA = rr.SAIDA
corpo, escudo, cadeia, cone, bola, par, seg, chapa = (ra.corpo, ra.escudo, ra.cadeia, ra.cone, ra.bola, ra.par,
                                                       ra.seg, ra.chapa)
serrote, lerp = ra.serrote, ra.lerp

PRETO = "#1d1b21"
PRETO2 = "#2b2832"
SOB = "#110f13"
LARANJA = "#ff6a14"
AMBAR = "#ffb12e"
DENTE = "#e8cf98"
BRILHO = "#9897a8"
ESCALA = 0.92  # o bicho inteiro, para o rastejador seguir o menor dos seis (o corredor cresce depois)

# o corpo, da cabeça ao fim do abdome: (z, y do centro, raio de lado, raio de cima); a frente mais baixa
SECS = [(0.92, 0.92, 0.13, 0.1), (0.7, 0.97, 0.21, 0.16), (0.4, 1.07, 0.29, 0.22), (0.05, 1.18, 0.32, 0.25),
        (-0.3, 1.24, 0.3, 0.24), (-0.65, 1.2, 0.22, 0.18), (-0.9, 1.1, 0.1, 0.08), (-1.02, 1.04, 0.02, 0.02)]
CORTES = [0.55, 0.2, -0.15, -0.5]


def em(z):
    for a, b in zip(SECS, SECS[1:]):
        if b[0] <= z <= a[0]:
            t = (a[0] - z) / (a[0] - b[0])
            return tuple(a[i] + (b[i] - a[i]) * t for i in range(4))
    return SECS[0] if z > SECS[0][0] else SECS[-1]


def na_casca(z, ang, fora=1.03):
    """O ponto da casca na seção `z`, no ângulo `ang` (graus a partir do alto, para +x)."""
    s, a = em(z), math.radians(ang)
    return (s[2] * math.sin(a) * fora, s[1] + s[3] * math.cos(a) * fora, z)


# ================================================================ as partes

def carapaca():
    o = [corpo([(s[0], s[1] - s[3] * 0.2, s[2] * 0.85, s[3] * 0.8) for s in SECS], SOB)]
    zs = [SECS[0][0]] + CORTES + [SECS[-1][0]]
    for k in range(len(zs) - 1):
        za, zb = zs[k] - (0.025 if k else 0.0), zs[k + 1] + (0.025 if k < len(zs) - 2 else 0.0)
        pts = [za] + [s[0] for s in SECS if zb < s[0] < za] + [zb]
        sec = []
        for i, z in enumerate(pts):
            s = em(z)
            sec.append((z, s[1] - (0.03 if i == 0 and k else 0.0), s[2], s[3]))
        o.append(escudo(sec, PRETO if k % 2 == 0 else PRETO2, arco=116))
    for z in CORTES:  # a brasa fina nas frestas
        s = em(z)
        o.append(corpo([(z + 0.02, s[1], s[2] * 0.95, s[3] * 0.95), (z - 0.03, s[1], s[2] * 0.95, s[3] * 0.95)],
                       LARANJA, a0=-110, a1=110, emite=True))
    return o


def listras():
    """As listras serrilhadas nos lados da carapaça: dentes de serra irregulares, laranja e âmbar, subindo da beira
    de baixo de cada placa."""
    rnd = random.Random(3)
    o = []
    for z0, z1, n in ((0.52, 0.24, 4), (0.17, -0.12, 5), (-0.18, -0.47, 5), (-0.53, -0.85, 4)):
        for k in range(n):
            za, zb = lerp((0, 0, z0), (0, 0, z1), k / n)[2], lerp((0, 0, z0), (0, 0, z1), (k + 1) / n)[2]
            a, b = na_casca(za, 104), na_casca(zb, 104)
            ponta = na_casca((za + zb) / 2 + rnd.uniform(-0.03, 0.03), 104 - rnd.uniform(9, 22))
            o.append(chapa([a, b, ponta], 0.012, LARANJA if k % 3 else AMBAR, emite=True))
    return par(o)


def brilhos():
    """O brilho de quitina molhada: o risco claro no alto de cada placa, do lado da luz."""
    o = []
    for z0, z1 in ((0.52, 0.24), (0.17, -0.12), (-0.18, -0.47), (-0.53, -0.85)):
        pts = [na_casca(lerp((0, 0, z0), (0, 0, z1), t)[2], -38, 1.04) for t in (0.0, 0.5, 1.0)]
        o += cadeia(pts, [0.006, 0.014, 0.006], BRILHO)
    return o


def crista():
    """A crista dorsal: lâminas pontudas na linha do meio, mais altas no meio das costas, todas inclinadas para trás."""
    o = []
    for z, h in ((0.42, 0.16), (0.2, 0.3), (-0.02, 0.44), (-0.25, 0.54), (-0.48, 0.46), (-0.7, 0.3), (-0.88, 0.16)):
        s = em(z)
        topo = s[1] + s[3] * 0.98
        base_f, base_t = (0.0, topo - 0.02, z + 0.11), (0.0, topo - 0.02, z - 0.1)
        ponta = (0.0, topo + h, z - h * 0.85)
        o.append(chapa([base_f, base_t, ponta], 0.035, PRETO2))
    return o


def mandibulas():
    """As pinças: duas, enormes, achatadas na horizontal, curvando para dentro; os dentes de serra na beira de
    dentro e a beira de fora em laranja. Embaixo, a mandíbula menor, espinhosa, curvada para cima."""
    pts = [(0.15, 0.9, 0.85), (0.5, 0.95, 1.2), (0.47, 1.0, 1.62), (0.11, 0.98, 1.92)]
    raios = [0.13, 0.105, 0.065, 0.004]
    lado = cadeia(pts, raios, PRETO, fl=0.85, cores=[PRETO, PRETO2, PRETO2])
    beira = [(p[0] + raios[i] * 0.8, p[1] + raios[i] * 0.3, p[2] + (0.0 if i < 2 else raios[i] * 0.5))
             for i, p in enumerate(pts)]
    lado += cadeia(beira, [0.008, 0.009, 0.007, 0.003], LARANJA, emite=True)  # a beira de fora, acesa
    lado += serrote(lerp(pts[1], pts[2], 0.0), lerp(pts[2], pts[3], 0.8), 9, 0.13, 0.022, (-1.0, 0.0, 0.15), DENTE)
    lado += serrote(lerp(pts[0], pts[1], 0.35), lerp(pts[1], pts[2], 0.0), 3, 0.09, 0.02, (-1.0, 0.0, 0.4), DENTE)
    baixo = cadeia([(0.0, 0.8, 0.8), (0.0, 0.64, 1.05), (0.0, 0.68, 1.32), (0.0, 0.88, 1.48)],
                   [0.08, 0.06, 0.038, 0.004], PRETO2, fl=0.7)
    esp = [cone((0.04, 0.68 + 0.02 * k, 0.92 + 0.12 * k), (0.13, 0.86 + 0.03 * k, 0.94 + 0.13 * k), 0.018, DENTE)
           for k in range(4)]
    return par(lado + esp) + baixo


def anel(a, b, r_, cor=LARANJA):
    """A listra acesa numa junta: o anel curto, com a beira de serra."""
    o = [seg(lerp(a, b, 0.0), lerp(a, b, 0.07), r_ * 1.18, r_ * 1.18, cor, emite=True)]
    d = ps.norm(ps.menos(b, a))
    l, u = ra.quadro(d)
    for k in range(5):
        ang = 2.0 * math.pi * k / 5
        rad = ps.soma(ps.vez(l, math.cos(ang)), ps.vez(u, math.sin(ang)))
        c = ps.soma(lerp(a, b, 0.07), ps.vez(rad, r_ * 1.1))
        o.append(cone(c, ps.soma(c, ps.vez(d, r_ * 1.3)), r_ * 0.3, cor, n=4, emite=True))
    return o


def braco():
    """O braço dobrado sobre as costas: o úmero sobe do ombro para trás até o cotovelo, acima do meio das costas, e
    a foice volta por cima da cabeça, a ponta para baixo, pronta para descer. A serra na beira de baixo."""
    ombro, cotovelo = (0.24, 1.22, 0.45), (0.34, 1.98, -0.2)
    lamina = [cotovelo, (0.32, 2.2, 0.25), (0.29, 2.17, 0.62), (0.25, 1.98, 0.92), (0.2, 1.7, 1.06)]
    o = cadeia([ombro, cotovelo], [0.06, 0.05], PRETO2) + [bola(ombro, 0.075, PRETO), bola(cotovelo, 0.06, PRETO)]
    o += anel(cotovelo, lamina[1], 0.048, AMBAR) + anel(ombro, cotovelo, 0.06)
    o += cadeia(lamina, [0.05, 0.045, 0.035, 0.022, 0.004], PRETO, fl=2.3, cores=[PRETO, PRETO2, PRETO2, DENTE])
    o += serrote(lerp(lamina[1], lamina[2], 0.2), lerp(lamina[3], lamina[4], 0.5), 7, 0.09, 0.016, (0.0, -1.0, -0.3),
                 DENTE)
    return o


def perna(q, j, k, p):
    """A perna de aranha: três segmentos finos (o fêmur alto, a tíbia e a ponta), as juntas com a listra acesa e a
    ponta afiada, sem pé."""
    o = cadeia([q, j, k, p], [0.065, 0.05, 0.034, 0.004], PRETO, cores=[PRETO2, PRETO, PRETO])
    o += [bola(q, 0.07, PRETO), bola(j, 0.058, PRETO2), bola(k, 0.042, PRETO2)]
    o += anel(j, k, 0.05) + anel(k, p, 0.036, AMBAR) + anel(q, j, 0.06, AMBAR)
    o.append(seg(lerp(k, p, 0.78), p, 0.012, 0.003, DENTE))
    return o


def rastejador():
    o = carapaca() + listras() + brilhos() + crista() + mandibulas()
    o += par(braco())
    o += par(perna((0.26, 1.05, 0.32), (0.9, 1.9, 0.78), (1.28, 1.05, 1.15), (1.38, 0.0, 1.3)))
    o += par(perna((0.26, 1.1, -0.38), (0.92, 1.92, -0.88), (1.3, 1.0, -1.28), (1.4, 0.0, -1.55)))
    return mover(o, (0.0, 0.0, 0.0), 0.0, ESCALA)


# ================================================================ a folha

CSS = rr.CSS + (".vis{display:flex;gap:18px;align-items:flex-end;justify-content:center}.cor{display:flex;gap:10px;"
                "margin:6px 0 0}.cor span{display:inline-block;width:46px;height:22px;border-radius:4px}")


def main():
    ps.VISTAS["h34"] = lambda p: rb._tres_quartos(p, 38.0, 20.0)
    ps.VISTAS["h34b"] = lambda p: rb._tres_quartos(p, -140.0, 18.0)
    ps.VISTAS["horda"] = lambda p: rb._tres_quartos(p, 24.0, 24.0)
    os.makedirs(SAIDA, exist_ok=True)
    fn = rastejador
    alto, barriga, comp, larg = rr.medidas(fn())

    ps.NOS.clear()
    ps.MARCAS.clear()
    fila = [("sonda", "a sonda (4,2 m)", mover(r.sonda(r.COMECO, com_drone=True), (0.0, 0.0, 0.0), 0.0)),
            ("hoje", "hoje", rr.hoje()), ("c", "o C da folha anterior", rr.c_bote()), ("novo", "a proposta", fn())]
    h = ['<div class="bloco"><h2>Na mesma escala, de lado</h2><div class="fila">']
    for chave, titulo, pecas in fila:
        nome, _, _ = ra.svg(pecas, "direita", rr.ESC_FILA, "p_lado_%s.svg" % chave, margem=0.25)
        rot = titulo
        if chave != "sonda":
            a, b, _, _ = rr.medidas(pecas)
            rot = "%s · %.1f m de alto · barriga a %.1f m" % (titulo, a, b)
        h.append('<div class="c"><img src="%s"><i>%s</i></div>' % (nome, rot))
    h.append("</div></div>")

    her = rr.vista_ajustada(fn(), "h34", 760, 560, "p_heroi.svg")[0]
    tras = rr.vista_ajustada(fn(), "h34b", 520, 400, "p_tras34.svg")[0]
    ho = rr.horda(fn, "p")[0]
    h.append('<div class="bloco"><h2>A proposta</h2><p>Sem olhos: a frente é a pinça. As duas foices ficam dobradas '
             'por cima das costas, com a ponta sobre a cabeça, e descem no golpe. Anda em quatro patas de aranha, '
             'de três juntas, na ponta. A crista sobe em lâminas inclinadas para trás. A quitina é preta e molhada, '
             'com as listras de serra acesas nas juntas, nos lados e na beira das pinças.</p><div class="lin">'
             '<div class="c"><img src="%s"><div class="m">%.1f m de alto · barriga a %.1f m · %.1f m de comprido · '
             '%.1f m de patas abertas</div></div><div class="c"><img src="%s"><i>de trás, três quartos</i></div>'
             '</div></div>' % (her, alto, barriga, comp, larg, tras))
    vis = []
    for vista, rot, L, A in (("frente", "de frente", 420, 340), ("direita", "de lado", 520, 340),
                             ("costas", "de costas", 420, 340), ("topo", "de cima", 360, 400)):
        vis.append('<div class="c"><img src="%s"><i>%s</i></div>'
                   % (rr.vista_ajustada(fn(), vista, L, A, "p_%s.svg" % vista)[0], rot))
    h.append('<div class="bloco"><h2>As vistas</h2><div class="vis">%s</div></div>' % "".join(vis))
    h.append('<div class="bloco"><h2>A horda vindo</h2><div class="vis"><div class="c"><img src="%s"></div></div>'
             '<div class="cor"><span style="background:%s"></span><span style="background:%s"></span>'
             '<span style="background:%s"></span><span style="background:%s"></span><span style="background:%s">'
             '</span></div></div>' % (ho, PRETO, PRETO2, LARANJA, AMBAR, DENTE))

    sub = ("A partir do C (o bote) e da descrição dele: postura agressiva inclinada para a frente, sem olhos, o corpo "
           "compacto com a crista para trás, as pinças enormes com a serra por dentro e a mandíbula de baixo "
           "espinhosa, as duas foices dobradas sobre as costas, quatro patas finas de várias juntas e a quitina preta "
           "com listras de serra laranja e âmbar.")
    pagina = ('<html><head><meta charset="utf-8"><style>%s</style></head><body><h1>O rastejador: a proposta nova'
              '</h1><div class="sub">%s</div>%s</body></html>' % (CSS, sub, "".join(h)))
    ra.foto(pagina, "proposta", 2280)


if __name__ == "__main__":
    main()
