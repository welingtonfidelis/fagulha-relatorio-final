#!/usr/bin/env python3
"""Folha 2D do rastejador esguio (relatório §258): três caminhos com as patas maiores e o corpo fino.

O pedido dele (2026-12-11), jogando a couraça no PC: "estão gordinhos demais, nao passam a sensacao de medo ou terror
ao ver uma horda. rascunha o rastejador de maneira q ele fique com pernas maiores e corpo mais esguio". Antes, ele
tinha escolhido patas maiores para a estatura (em vez de tudo maior) e notou que o couraçado também tem as pernas
pequenas.

Os três seguem na família A (a couraça, §256): o escudo em placas com brasa nas frestas, os olhos na beira, a boca de
quatro garras e as patas que acabam em lâmina. Muda a proporção:
- A. O pernalta: o corpo fino lá em cima, sobre seis patas retas como estacas.
- B. O ceifeiro: o corpo-dardo baixo, pendurado entre seis patas em arco que passam muito acima dele.
- C. O bote: anda em quatro patas, as de trás com o joelho para trás; as da frente viram duas lanças erguidas.

Na folha: os três ao lado do rastejador de hoje e da sonda, na mesma escala; cada um de três quartos, de frente e de
cima; e uma horda de nove vindo, para julgar o medo.

    python3 tools/rascunhos_rastejador.py
    -> tools/capturas/rastejador/folha.png

Metros, como em rascunhos_aliens: y para cima, z para a frente (a cara em +z), o chão em y = 0.
"""
import math
import os
import random

import proposta_sonda as ps
import rascunhos_aliens as ra
import rascunhos_base as rb
import rascunhos_lugares as rl
import recon02 as r
from rascunhos_base import mover

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "rastejador")
ra.SAIDA = SAIDA  # (o `ra.svg` e o `ra.foto` gravam ali)
ra.LARG = 2000
QA = ra.QA
corpo, escudo, cadeia, cone, bola, par, seg = ra.corpo, ra.escudo, ra.cadeia, ra.cone, ra.bola, ra.par, ra.seg
a_pata, a_rosto, a_mandibulas, a_quilha, serrote = ra.a_pata, ra.a_rosto, ra.a_mandibulas, ra.a_quilha, ra.serrote


# ================================================================ o corpo fino em placas

def casco(secs, cortes, sob=0.82, degrau=0.035, fresta=0.05):
    """O corpo fino pelas seções (z, y, raio de lado, raio de cima), da frente para trás: a carne escura por baixo
    e o escudo em placas que se cortam em `cortes` (z). Cada placa começa um pouco mais baixa que a de trás termina
    (o degrau que sobe para trás) e, na fresta entre duas, a brasa."""
    def em(z):
        for a, b in zip(secs, secs[1:]):
            if b[0] <= z <= a[0]:
                t = (a[0] - z) / (a[0] - b[0])
                return tuple(a[i] + (b[i] - a[i]) * t for i in range(4))
        return secs[0] if z > secs[0][0] else secs[-1]

    o = [corpo([(s[0], s[1] - s[3] * 0.15, s[2] * sob, s[3] * sob) for s in secs], QA["sob"])]
    zs = [secs[0][0]] + list(cortes) + [secs[-1][0]]
    for k in range(len(zs) - 1):
        za, zb = zs[k] - (fresta * 0.5 if k else 0.0), zs[k + 1] + (fresta * 0.5 if k < len(zs) - 2 else 0.0)
        pts = [za] + [s[0] for s in secs if zb < s[0] < za] + [zb]
        seccoes = []
        for i, z in enumerate(pts):
            s = em(z)
            lev = -degrau if i == 0 and k else 0.0  # a beira da frente de cada placa entra debaixo da anterior
            seccoes.append((z, s[1] + lev, s[2], s[3]))
        o.append(escudo(seccoes, QA["casco"] if k % 2 == 0 else QA["casco2"], arco=118))
    for z in cortes:  # a brasa nas frestas
        s = em(z)
        o.append(corpo([(z + fresta * 0.6, s[1], s[2] * 0.93, s[3] * 0.93), (z - fresta * 0.6, s[1], s[2] * 0.93,
                                                                               s[3] * 0.93)],
                       QA["brasa"], a0=-112, a1=112, emite=True))
    return o


def pata_fina(q, j, p, rc=0.055, rk=0.042, dentes=3, espora=None):
    """A pata fina: a canela quase redonda (a da couraça era uma tábua larga), a placa justa só na metade de cima,
    a serra curta e a lâmina comprida na ponta."""
    o = ra.pata(q, j, p, rc, rk, QA["carne"], QA["casco2"], QA["osso"], fl=1.25, ponta=0.4, espora=espora)
    d = ps.norm(ps.menos(p, j))
    o.append(seg(ra.lerp(j, p, 0.04), ra.lerp(j, p, 0.42), rk * 1.3, rk * 0.95, QA["casco"], fl=1.35, n=6))
    zz = (0.0, 0.0, 1.0 if p[2] >= q[2] - 0.05 else -1.0)
    t = ps.norm(ps.menos(zz, ps.vez(d, sum(zz[i] * d[i] for i in range(3)))))
    o += serrote(ra.lerp(j, p, 0.1), ra.lerp(j, p, 0.55), dentes, rk * 2.0, rk * 0.4, t, QA["osso"])
    return o


def cabeca(z, y, larg=0.14, alto=0.1, comp=0.32, abre=0.8):
    """A cabeça em cunha, mais larga que o pescoço: a aba de casco por cima, os três olhos em brasa na beira e a
    boca de quatro garras na frente."""
    o = [corpo([(z + comp, y - 0.03, larg * 0.35, alto * 0.4), (z + comp * 0.55, y, larg, alto),
                (z, y + 0.01, larg * 0.8, alto * 0.85)], QA["sob"]),
         escudo([(z + comp + 0.04, y, larg * 0.45, alto * 0.45), (z + comp * 0.55, y + 0.05, larg * 1.12, alto),
                 (z - 0.02, y + 0.07, larg * 0.95, alto * 0.95)], QA["casco2"], arco=120)]
    o += a_rosto(z + comp * 0.62, y - 0.02, larg * 1.1, 3, 0.036)
    o += a_mandibulas((larg * 0.4, y - 0.06, z + comp * 0.8), comp * 1.5, abre, 0.034)
    return o


# ================================================================ hoje e os três caminhos

def hoje():
    """O rastejador de hoje (a couraça da §256 no tamanho do jogo: 1,0 m de alto e 2,3 m de comprido)."""
    return mover(ra.a_rastejador(), (0.0, 0.0, 0.0), 0.0, 1.1)


def a_pernalta():
    Y = 1.3
    o = casco([(0.72, Y + 0.02, 0.13, 0.1), (0.45, Y + 0.08, 0.21, 0.16), (0.05, Y + 0.13, 0.25, 0.19),
               (-0.45, Y + 0.09, 0.2, 0.15), (-0.95, Y - 0.02, 0.1, 0.07), (-1.25, Y - 0.1, 0.015, 0.015)],
              [0.3, -0.22, -0.72])
    o += cabeca(0.66, Y - 0.02)
    o += a_quilha([(0, Y + 0.3, 0.3), (0, Y + 0.33, -0.1), (0, Y + 0.25, -0.5)], 0.17)
    o += par([cone((0.15, Y + 0.05, z), (0.3, Y - 0.12, z - 0.12), 0.03, QA["osso"]) for z in (0.55, 0.05, -0.45)])
    for q, j, p in (((0.13, Y - 0.04, 0.42), (0.55, Y + 0.48, 0.82), (0.95, 0.0, 1.38)),
                    ((0.16, Y - 0.04, 0.0), (0.66, Y + 0.52, 0.04), (1.2, 0.0, 0.1)),
                    ((0.13, Y - 0.04, -0.42), (0.55, Y + 0.46, -0.84), (0.95, 0.0, -1.32))):
        o += par(pata_fina(q, j, p, espora=(0.05, 0.22, -0.08)))
    return o


def b_ceifeiro():
    Y = 0.68
    o = casco([(0.8, Y, 0.12, 0.08), (0.55, Y + 0.03, 0.19, 0.13), (0.1, Y + 0.05, 0.23, 0.15),
               (-0.5, Y + 0.03, 0.18, 0.12), (-1.05, Y, 0.09, 0.07), (-1.55, Y - 0.02, 0.02, 0.02)],
              [0.38, -0.15, -0.7], degrau=0.03)
    o += cabeca(0.74, Y - 0.02, 0.13, 0.09, 0.34, 0.9)
    # o rabo-chicote: fino, baixo, com a serra por cima
    o += cadeia([(0, Y - 0.01, -1.5), (0, Y - 0.12, -2.0), (0, Y - 0.32, -2.45)], [0.035, 0.022, 0.004], QA["casco2"])
    o += serrote((0, Y + 0.02, -1.5), (0, Y - 0.25, -2.35), 4, 0.1, 0.018, (0, 1, -0.3), QA["osso"])
    o += a_quilha([(0, Y + 0.2, 0.35), (0, Y + 0.22, -0.05), (0, Y + 0.18, -0.45), (0, Y + 0.12, -0.9)], 0.14)
    for q, j, p in (((0.14, Y - 0.02, 0.5), (0.85, Y + 1.25, 0.95), (1.5, 0.0, 1.5)),
                    ((0.17, Y - 0.02, 0.05), (1.0, Y + 1.35, 0.08), (1.8, 0.0, 0.15)),
                    ((0.14, Y - 0.02, -0.45), (0.85, Y + 1.2, -0.95), (1.45, 0.0, -1.55))):
        o += par(pata_fina(q, j, p, 0.045, 0.036, dentes=4, espora=(0.0, 0.25, 0.0)))
    return o


def c_bote():
    o = casco([(0.62, 1.22, 0.12, 0.09), (0.4, 1.2, 0.2, 0.15), (0.0, 1.07, 0.23, 0.18), (-0.45, 0.9, 0.19, 0.14),
               (-0.95, 0.76, 0.1, 0.08), (-1.35, 0.68, 0.02, 0.02)], [0.22, -0.25, -0.75])
    o += cabeca(0.56, 1.2)
    o += a_quilha([(0, 1.42, 0.25), (0, 1.3, -0.2), (0, 1.12, -0.62)], 0.18)
    # as lanças: as patas da frente erguidas, o antebraço em lâmina que desce para a frente
    o += par(cadeia([(0.12, 1.15, 0.5), (0.38, 1.78, 0.92)], [0.05, 0.045], QA["carne"]) +
             [bola((0.38, 1.78, 0.92), 0.05, QA["casco2"])] +
             cadeia([(0.38, 1.78, 0.92), (0.34, 1.5, 1.35), (0.26, 1.05, 1.78)], [0.045, 0.03, 0.004], QA["osso"],
                    fl=3.0, cores=[QA["casco2"], QA["osso"]]) +
             serrote((0.37, 1.7, 1.02), (0.29, 1.15, 1.68), 4, 0.1, 0.02, (0, -0.5, -1), QA["osso"]))
    # as do meio, altas, e as de trás com o joelho para trás
    o += par(pata_fina((0.15, 1.02, 0.08), (0.75, 1.68, 0.28), (1.25, 0.0, 0.55), espora=(0.05, 0.22, 0.0)))
    o += par(pata_fina((0.13, 0.82, -0.6), (0.6, 1.3, -1.35), (0.95, 0.0, -0.95), 0.06, 0.045,
                       espora=(0.0, 0.2, -0.15)))
    return o


CAMINHOS = [
    ("a", "A. O pernalta", a_pernalta,
     "O corpo fino lá em cima, sobre seis patas retas como estacas. A horda vira uma floresta de lanças que anda; "
     "a barriga fica na altura do canhão da sonda."),
    ("b", "B. O ceifeiro", b_ceifeiro,
     "O corpo-dardo baixo, pendurado entre seis patas em arco que passam muito acima dele. Na horda, os joelhos "
     "fecham o horizonte; o rabo-chicote arrasta atrás."),
    ("c", "C. O bote", c_bote,
     "Anda em quatro patas, as de trás com o joelho para trás, sempre agachado para saltar. As patas da frente viram "
     "duas lanças erguidas que descem no golpe."),
]


# ================================================================ a folha

ESC_FILA = 70.0  # px por metro na fila de lado (a mesma em todos)


def medidas(pecas):
    alto, comp, larg = ra.medidas(pecas)
    barriga = min(q[1] for q in pecas[0].pts)  # a carne de baixo é a primeira peça
    return alto, barriga, comp, larg


def vista_ajustada(pecas, vista, L, A, nome, margem=0.3):
    u0, u1, v0, v1 = ra.extensao(pecas, vista)
    esc = min(L / (u1 - u0 + 2 * margem), A / (v1 - min(v0, 0.0) + 2 * margem))
    return ra.svg(pecas, vista, esc, nome, margem=margem, chao=vista != "topo")


def horda(fn, chave):
    """Nove vindo para quem olha, de três quartos e um pouco de cima (como a câmera do jogo atrás da sonda)."""
    rnd = random.Random(7)
    pecas = []
    for k in range(9):
        fil, col = k // 3, k % 3
        x = (col - 1) * 2.6 + rnd.uniform(-0.7, 0.7) + fil * 0.6
        z = -fil * 3.0 + rnd.uniform(-0.6, 0.6)
        pecas += mover(fn(), (x, 0.0, z), rnd.uniform(-28.0, 18.0), rnd.uniform(0.92, 1.08))
    return vista_ajustada(pecas, "horda", 860, 430, "horda_%s.svg" % chave, margem=0.4)


CSS = ("body{margin:0;background:#16191e;color:#e8e4da;font-family:-apple-system,Helvetica,Arial,sans-serif;"
       "width:2000px}h1{font-size:32px;margin:24px 30px 4px}.sub{color:#a8acb3;font-size:16px;margin:0 30px 14px;"
       "max-width:1900px;line-height:1.45}.bloco{margin:8px 30px 22px;padding:14px 18px;background:#20242b;"
       "border-radius:10px}.bloco h2{font-size:28px;margin:0 0 4px;color:#f0a060}.bloco p{font-size:16px;"
       "line-height:1.45;color:#c9ccd2;margin:0 0 8px}.lin{display:flex;gap:14px;align-items:flex-end}"
       ".c{display:flex;flex-direction:column;align-items:center}.c i{font-size:13px;color:#8f949c;font-style:normal;"
       "margin-top:4px}.m{font-size:15px;color:#e8e4da;margin-top:6px}.fila{display:flex;gap:34px;"
       "align-items:flex-end;justify-content:center;border-bottom:2px solid #3b342e;padding-bottom:0}"
       ".fila .c i{margin-top:8px}")


def main():
    ps.VISTAS["h34"] = lambda p: rb._tres_quartos(p, 38.0, 12.0)
    ps.VISTAS["horda"] = lambda p: rb._tres_quartos(p, 24.0, 24.0)
    os.makedirs(SAIDA, exist_ok=True)

    # a fila de lado, na mesma escala: a sonda, o de hoje e os três
    ps.NOS.clear()
    ps.MARCAS.clear()
    fila = [("sonda", "a sonda (4,2 m)", mover(r.sonda(r.COMECO, com_drone=True), (0.0, 0.0, 0.0), 0.0)),
            ("hoje", "hoje", hoje())] + [(c, t, fn()) for c, t, fn, _ in CAMINHOS]
    h = ['<div class="bloco"><h2>Na mesma escala, de lado</h2><div class="fila">']
    for chave, titulo, pecas in fila:
        nome, L, A = ra.svg(pecas, "direita", ESC_FILA, "lado_%s.svg" % chave, margem=0.25)
        rot = titulo
        if chave != "sonda":
            alto, barriga, comp, _ = medidas(pecas)
            rot = "%s · %.1f m de alto · barriga a %.1f m" % (titulo.split(".")[0], alto, barriga)
        h.append('<div class="c"><img src="%s"><i>%s</i></div>' % (nome, rot))
    h.append("</div></div>")

    for chave, titulo, fn, texto in CAMINHOS:
        alto, barriga, comp, larg = medidas(fn())
        her = vista_ajustada(fn(), "h34", 560, 430, "heroi_%s.svg" % chave)[0]
        fr = vista_ajustada(fn(), "frente", 300, 210, "frente_%s.svg" % chave)[0]
        to = vista_ajustada(fn(), "topo", 300, 210, "topo_%s.svg" % chave)[0]
        ho = horda(fn, chave)[0]
        h.append('<div class="bloco"><h2>%s</h2><p>%s</p><div class="lin">'
                 '<div class="c"><img src="%s"><div class="m">%.1f m de alto · barriga a %.1f m · %.1f m de comprido · '
                 '%.1f m de patas abertas</div></div>'
                 '<div class="c"><img src="%s"><i>de frente</i><img src="%s"><i>de cima</i></div>'
                 '<div class="c"><img src="%s"><i>a horda vindo</i></div></div></div>'
                 % (titulo, texto, her, alto, barriga, comp, larg, fr, to, ho))

    sub = ("O pedido: patas maiores e o corpo esguio, para a horda dar medo. Os três seguem a couraça (o escudo em "
           "placas com brasa nas frestas, os olhos na beira, a boca de garras, as patas em lâmina); muda a "
           "proporção. O de hoje tem 1,0 m de alto com a barriga a 0,2 m. O caminho escolhido dá a regra das patas "
           "para os outros (o corredor e o couraçado também ganham estatura).")
    pagina = ('<html><head><meta charset="utf-8"><style>%s</style></head><body><h1>O rastejador esguio: três '
              'caminhos</h1><div class="sub">%s</div>%s</body></html>' % (CSS, sub, "".join(h)))
    ra.foto(pagina, "folha", 2350)


if __name__ == "__main__":
    main()
