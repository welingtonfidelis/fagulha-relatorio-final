# O caça da Etapa 5, refeito pelo rascunho do usuário (doc §82: "veículo voador de reconhecimento (leve)"). O
# desenho é nosso, com a pintura da base: chapa clara com chanfro e painéis rebaixados, juntas escuras, faixas
# laranja, listras de aviso e luzes. (O C1 · Gavião da §79 e o buggy S1 saíram na §82.)
#
#   blender -b --factory-startup -P tools/veiculos.py -- exportar assets/armaduras
#   blender -b --factory-startup -P tools/veiculos.py -- previa /caminho/folha.png
#
# Sai um .glb com uma malha por peça, cada uma com a origem na própria junta (o pivô), na hierarquia em que o jogo
# vai mexer. A origem da cena é o chão embaixo do meio do caça, pousado nos esquis; a frente é -Z, como o robô.
#
# Pelo rascunho: o casco facetado e leve, com o nariz chanfrado até a cara dos sensores (as duas óticas na moldura
# laranja); a arma leve no queixo; os dois propulsores VTOL em duto, um de cada lado no meio do casco, que basculam
# (em pé para pairar, deitados para a frente para cruzar); a traseira escura com o bocal da propulsão principal; as
# duas derivas para cima e as duas asas compactas para baixo, em X, com as pontas laranja; os dois esquis de pouso,
# que recolhem para a barriga no voo. Do jogo: os casulos dos mísseis nos painéis de baixo dos lados (quatro bocas em
# cada um) e a rampa embaixo da traseira, por onde o robô entra.
#   Casco                  o casco, as derivas, as asas, os casulos, os mancais dos dutos, a antena e o bocal
#     Rotor_E, Rotor_D     o duto inteiro, que bascula em volta do mancal (x)
#       Helice_E, _D       as pás e o cubo, que giram no eixo do duto
#     Torre                o berço da arma, embaixo do queixo (gira em y)
#       Canhao             a caixa da arma (sobe e desce em volta do munhão)
#         Canos_D          o cano, que recua no tiro
#     Porta                a rampa (a dobradiça na frente dela; abre baixando a ponta de trás até o chão)
#     Esqui_E, Esqui_D     os esquis com as duas pernas, que sobem para a barriga ao recolher
import math
import os
import sys

import bmesh

sys.dont_write_bytecode = True  # sem __pycache__ em tools/
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pecas3d import (AZUL, CASCO, DENTRO, ESCURO, FOGO, LARANJA, LISTRAS, METAL, POTENCIA, G2B,  # noqa: E402
                     Peca, V, caixa, casca, cilindro, esfera, exportar_glb, montar, pose, previa_folha, torno, viga)

argv = sys.argv[sys.argv.index("--") + 1:]
MODO = argv[0]
SAIDA = os.path.abspath(argv[1])
TIPO = "caca"
X = V(1, 0, 0)
Y = V(0, 1, 0)
Z = V(0, 0, 1)


def _lerp_tab(tab, s):
    """Interpola uma tabela [(s, a, b, ...)] em `s` (fora dela, a ponta)."""
    if s <= tab[0][0]:
        return tab[0][1:]
    for p0, p1 in zip(tab[:-1], tab[1:]):
        if s <= p1[0]:
            t = (s - p0[0]) / (p1[0] - p0[0])
            return tuple(a + (b - a) * t for a, b in zip(p0[1:], p1[1:]))
    return tab[-1][1:]


# ================================================================ as medidas
# As medidas abaixo são as do primeiro modelo (§82.4). Ele achou o caça "pouco mais alto que o robo" e pediu maior
# (§82.8): o modelo inteiro sai `ESCALA` vezes maior, em volta da origem (o chão embaixo do meio). O jogo multiplica
# pelo mesmo número (`Veiculo.CACA_ESCALA`).
ESCALA = 1.35
# o casco: (z, a barriga, o teto, a meia largura), da cara dos sensores ao fim da traseira (o bocal passa dela)
FUSO = [(-2.30, 0.80, 1.20, 0.30), (-2.20, 0.75, 1.28, 0.35), (-1.55, 0.64, 1.50, 0.52), (-0.90, 0.62, 1.63, 0.60),
        (0.00, 0.62, 1.66, 0.62), (0.75, 0.64, 1.62, 0.60), (1.10, 0.70, 1.55, 0.53), (1.55, 0.84, 1.42, 0.40),
        (1.70, 0.92, 1.34, 0.32)]
GOMOS = [(-2.30, -1.50, CASCO), (-1.46, 0.12, CASCO), (0.16, 1.05, CASCO), (1.09, 1.70, ESCURO)]
CASCO_C = V(0, 1.15, 0)  # o pivô do casco (ele inclina em volta daqui)
DUTO_C = V(1.52, 1.2, 0.2)  # o meio do duto da direita (o da esquerda, espelhado)
DUTO_R = 0.68
TORRE_C = V(0, 0.68, -1.8)  # o berço da arma, embaixo do queixo
CANHAO_C = V(0, 0.5, -1.8)  # o munhão
CANO_C = CANHAO_C + V(0, 0, -0.2)  # o pivô do cano (recua daqui)
CANO_L = 1.0  # do pivô do cano até a boca
RAMPA = (0.45, 1.45)  # z da dobradiça e da ponta
RAMPA_M = (0.30, 0.26)  # a meia largura da rampa (na dobradiça, na ponta)
CASULO = V(0.71, 0.86, -1.29)  # o meio das quatro bocas do casulo da direita
ESQUI_X = 0.46
ESQUI_PERNAS = (-0.78, 0.42)  # z das duas pernas de cada esqui
BOCAL_C = V(0, 1.13, 1.62)


def fuso(s):
    return _lerp_tab(FUSO, s)


def cantos(s):
    """Os quatro cantos do lado direito da seção em `s`: a barriga, a quina de baixo, a de cima e o teto. O chanfro
    de cima é largo, como no rascunho."""
    yb, yt, w = fuso(s)
    h = yt - yb
    return [(0.70 * w, yb), (w, yb + 0.25 * h), (w, yb + 0.55 * h), (0.58 * w, yt)]


def secao(s, k=1.0, lados=(-1, 1)):
    yb, yt, w = fuso(s)
    yc = (yb + yt) * 0.5
    pts = []
    for x, y in cantos(s):
        for sx in lados:
            pts.append(V(sx * x * k, yc + (y - yc) * k, s))
    return pts


def ponto_perim(s, u, sx=1, saliente=0.0):
    """Um ponto no contorno da seção em `s`, do lado `sx`: `u` corre de 0 (a barriga) a 3 (o teto) pelos cantos;
    `saliente` o empurra para fora (pela normal do trecho), em m."""
    c = cantos(s)
    i = min(int(u), 2)
    t = u - i
    (x0, y0), (x1, y1) = c[i], c[i + 1]
    x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
    nx, ny = (y1 - y0), -(x1 - x0)
    n = math.hypot(nx, ny)
    return V(sx * (x + nx / n * saliente), y + ny / n * saliente, s)


def estacoes(s0, s1):
    return [s0] + [q[0] for q in FUSO if s0 < q[0] < s1] + [s1]


def faixa(pc, s0, s1, u0, u1, mat, sal=(0.004, 0.016), lados=(-1, 1), k=0.006):
    """Uma tira colada no contorno do casco, de `s0` a `s1` e de `u0` a `u1` (ver `ponto_perim`), saliente de
    `sal[0]` a `sal[1]`. Um pedaço por trecho entre as estações, para acompanhar o casco."""
    ss = estacoes(s0, s1)
    for sx in lados:
        for a, b in zip(ss[:-1], ss[1:]):
            pts = []
            for s in (a, b):
                for u in (u0, u1):
                    for e in sal:
                        pts.append(ponto_perim(s, u, sx, e))
            casca(pc, pts, mat, k)


def faixa_baixo(pc, s0, s1, fora, dentro=None, mat=DENTRO, sal=(0.003, 0.007), k=0.003):
    """Uma tira colada na barriga, de `s0` a `s1`. `fora` e `dentro` são as meias larguras (no começo, no fim):
    sem `dentro`, uma tira só no meio; com ele, uma de cada lado."""
    ss = estacoes(s0, s1)

    def lin(par, s):
        return par[0] + (par[1] - par[0]) * (s - s0) / (s1 - s0)

    for sx in ((1,) if dentro is None else (-1, 1)):
        for a, b in zip(ss[:-1], ss[1:]):
            pts = []
            for s in (a, b):
                yb = fuso(s)[0]
                xs = (-lin(fora, s), lin(fora, s)) if dentro is None else (sx * lin(dentro, s), sx * lin(fora, s))
                for x in xs:
                    for e in sal:
                        pts.append(V(x, yb - e, s))
            casca(pc, pts, mat, k)


# ================================================================ o casco
def fazer_casco_liso(pc):
    # os quatro gomos (a traseira escura), com as juntas escuras afundadas entre eles
    for s0, s1, mat in GOMOS:
        pts = []
        for s in estacoes(s0, s1):
            pts += secao(s)
        casca(pc, pts, mat, 0.03, 0.03, area=0.05)
    for (_, a, _m), (b, _, _m2) in zip(GOMOS[:-1], GOMOS[1:]):
        casca(pc, secao(a - 0.02, 0.97) + secao(b + 0.02, 0.97), ESCURO, 0.01)
    # a faixa laranja do lado, logo acima da quina de cima, do nariz até o meio (como no rascunho)
    faixa(pc, -2.1, -1.52, 2.04, 2.16, LARANJA)
    faixa(pc, -1.44, -0.05, 2.04, 2.16, LARANJA)
    # a tira escura da quina de baixo, na traseira clara (a borda dos painéis de blindagem)
    faixa(pc, 0.2, 1.0, 0.95, 1.05, ESCURO, (0.003, 0.01))


def quadro_perim(s, u, sx=1):
    """O ponto do contorno em `s`, `u` (ver `ponto_perim`), com a direção ao longo do contorno (de `u` crescendo) e a
    normal para fora, no plano da seção."""
    c = cantos(s)
    i = min(int(u), 2)
    (x0, y0), (x1, y1) = c[i], c[i + 1]
    t = V(sx * (x1 - x0), y1 - y0, 0).normalized()
    n = V(sx * (y1 - y0), -(x1 - x0), 0).normalized()
    return ponto_perim(s, u, sx), t, n


def fazer_nariz(pc):
    """A cara dos sensores: a moldura laranja, a placa escura e as duas óticas; a seta laranja do nariz."""
    casca(pc, secao(-2.2, 1.035) + secao(-2.33, 1.035), LARANJA, 0.012)
    casca(pc, secao(-2.335, 0.86) + secao(-2.345, 0.84), ESCURO, 0.008)
    for y, r in ((1.06, 0.06), (0.9, 0.05)):
        c = V(0.03, y, -2.345)
        cilindro(pc, c, c + V(0, 0, -0.04), r + 0.02, ESCURO, 24, 0.006)
        cilindro(pc, c + V(0, 0, -0.04), c + V(0, 0, -0.046), r, FOGO, 24)
        cilindro(pc, c + V(0, 0, -0.046), c + V(0, 0, -0.05), r * 0.4, DENTRO, 16)
    caixa(pc, V(-0.15, 1.0, -2.352), V(0.05, 0.03, 0.016), AZUL, 0.005)  # a lâmpada do lado das óticas
    # a seta laranja no chanfro de cima do nariz (a marca do rascunho), apontando para a frente
    for sx in (-1, 1):
        p, t, n = quadro_perim(-1.8, 2.5, sx)
        pts = []
        for q in (p + Z * -0.06, p + Z * 0.03 + t * 0.04, p + Z * 0.03 - t * 0.04):
            pts += [q + n * 0.002, q + n * 0.008]
        casca(pc, pts, LARANJA, 0.0)


def fazer_dorso(pc):
    """A caixa do dorso (a escotilha de cima), com as três frestas e a antena atrás."""
    pts = []
    for z, y0, y1, m in ((-0.85, 1.62, 1.66, 0.16), (-0.62, 1.62, 1.78, 0.2), (0.08, 1.65, 1.78, 0.2),
                         (0.16, 1.65, 1.72, 0.18)):
        for sx in (-1, 1):
            pts += [V(sx * m, y0, z), V(sx * m * 0.85, y1, z)]
    casca(pc, pts, CASCO, 0.02, 0.018, area=0.03)
    # a janela, na frente inclinada da caixa (de z -0,85 a -0,62, subindo 0,12)
    inc = 0.12 / 0.23
    nj = V(0, 1.0, -inc).normalized()
    pts = []
    for z in (-0.8, -0.67):
        q = V(0, 1.66 + (z + 0.85) * inc, z)
        for sx in (-1, 1):
            pts += [q + V(sx * 0.14, 0, 0) + nj * 0.002, q + V(sx * 0.14, 0, 0) + nj * 0.008]
    casca(pc, pts, DENTRO, 0.0)
    for i in range(3):  # as três frestas do lado esquerdo
        caixa(pc, V(-0.188, 1.72, -0.36 + i * 0.09), V(0.012, 0.07, 0.03), ESCURO, 0.003)
    caixa(pc, V(0, 1.785, -0.25), V(0.2, 0.012, 0.36), LARANJA, 0.004)
    # a antena: o pé e a vareta inclinada para trás
    caixa(pc, V(-0.24, 1.66, 0.62), V(0.1, 0.06, 0.12), ESCURO, 0.012)
    cilindro(pc, V(-0.24, 1.66, 0.62), V(-0.31, 2.45, 0.92), 0.012, METAL, 8)
    cilindro(pc, V(-0.31, 2.45, 0.92), V(-0.315, 2.5, 0.94), 0.02, FOGO, 8)
    # a segunda antena, curta, do outro lado
    cilindro(pc, V(0.22, 1.58, 0.9), V(0.25, 1.9, 1.05), 0.01, METAL, 8)


def fazer_casulos(pc):
    """Os casulos dos mísseis nos painéis de baixo dos lados (a caixa escura de moldura laranja do rascunho), com as
    quatro bocas na frente."""
    for sx in (-1, 1):
        x0, x1 = 0.45, 0.86
        pts = []
        for z, ya, yb_, xm in ((-1.29, 0.72, 1.0, x1), (-1.2, 0.71, 1.01, x1 + 0.01), (-0.62, 0.72, 1.0, x1),
                               (-0.5, 0.76, 0.96, x1 - 0.06)):
            for x in (x0, xm):
                pts += [V(sx * x, ya, z), V(sx * x, yb_, z)]
        casca(pc, pts, ESCURO, 0.025, 0.018, area=0.03)
        # a moldura laranja da frente e o friso de cima
        casca(pc, [V(sx * x, y, z) for x in (x0 + 0.02, x1 + 0.016) for y in (0.703, 1.017) for z in (-1.25, -1.16)],
              LARANJA, 0.008)
        caixa(pc, V(sx * (x1 - 0.06), 1.012, -0.86), V(0.1, 0.012, 0.6), LARANJA, 0.004)
        c0 = CASULO * V(sx, 1, 1)
        for dx in (-0.07, 0.07):
            for dy in (-0.07, 0.07):
                c = c0 + V(dx, dy, 0)
                cilindro(pc, c + V(0, 0, 0.02), c - V(0, 0, 0.012), 0.052, DENTRO, 14)
                cilindro(pc, c, c - V(0, 0, 0.06), 0.04, LARANJA, 12, r2=0.008)


def fazer_mancais(pc):
    """Os mancais dos dutos: a caixa do mecanismo no lado do casco e o cilindro onde o pino do duto gira."""
    for sx in (-1, 1):
        c = DUTO_C * V(sx, 1, 1)
        caixa(pc, V(sx * 0.62, c.y, c.z), V(0.16, 0.34, 0.42), ESCURO, 0.025, painel=0.015, area=0.02)
        a = V(sx * 0.62, c.y, c.z)
        b = V(sx * (DUTO_C.x - DUTO_R - 0.05), c.y, c.z)
        cilindro(pc, a, b, 0.13, ESCURO, 24, 0.012)
        cilindro(pc, a.lerp(b, 0.55), a.lerp(b, 0.75), 0.137, LARANJA, 24)
        caixa(pc, V(sx * 0.66, c.y + 0.19, c.z), V(0.08, 0.03, 0.08), AZUL if sx > 0 else FOGO, 0.006)


def fazer_traseira(pc):
    """O bocal da propulsão principal (o calor acende a luz de dentro), as frestas de calor e as derivas e as asas
    em X, com as pontas laranja."""
    c = BOCAL_C
    perfil = [(0.27, -0.06, ESCURO), (0.27, 0.16, METAL), (0.265, 0.2, ESCURO), (0.255, 0.3, ESCURO),
              (0.24, 0.34, ESCURO), (0.2, 0.34, DENTRO), (0.19, 0.12, DENTRO), (0.2, -0.06, ESCURO)]
    torno(pc, c, Z, perfil, 32)
    cilindro(pc, c + V(0, 0, 0.12), c + V(0, 0, 0.14), 0.19, POTENCIA, 24)
    cilindro(pc, c + V(0, 0, 0.13), c + V(0, 0, 0.26), 0.06, ESCURO, 14, r2=0.03)  # o cone de dentro
    for i in range(4):  # as frestas de calor nos lados da traseira
        for sx in (-1, 1):
            caixa(pc, ponto_perim(1.18 + i * 0.09, 1.55, sx, 0.004), V(0.012, 0.13, 0.035), POTENCIA, 0.003)
    # as derivas, para cima e para fora (35° da vertical), e as asas compactas, para baixo (20°)
    for sx in (-1, 1):
        fin = math.radians(35)
        asa = math.radians(20)
        aleta(pc, V(sx * 0.3, 1.47, 0), V(sx * math.sin(fin), math.cos(fin), 0), 0.74, (1.0, 1.58), (1.46, 1.8), 0.05)
        aleta(pc, V(sx * 0.42, 0.86, 0), V(sx * math.cos(asa), -math.sin(asa), 0), 0.5, (0.98, 1.48), (1.32, 1.6),
              0.045)


def _perfil_aleta(p, n, za, zb, e, mais=0.0):
    """A seção de uma aleta em `p` (só x e y contam): o bordo de ataque em `za`, o mais grosso a 30%, o de fuga em
    `zb`; `mais` engorda tudo (para a capa da ponta)."""
    q = V(p.x, p.y, 0)
    m = za + (zb - za) * 0.3
    return [q + Z * (za - mais) + n * (e * 0.3 + mais), q + Z * (za - mais) - n * (e * 0.3 + mais),
            q + Z * m + n * (e + mais), q + Z * m - n * (e + mais),
            q + Z * (zb + mais) + n * (0.006 + mais), q + Z * (zb + mais) - n * (0.006 + mais)]


def aleta(pc, raiz, d, env, z_raiz, z_ponta, esp):
    """Uma aleta da raiz `raiz` para fora pela direção `d` (no plano da seção), com `env` m, a corda de `z_raiz` a
    `z_ponta` (enflechada) e a ponta laranja."""
    n = V(d.y, -d.x, 0).normalized()  # a espessura
    ponta = raiz + d * env
    casca(pc, _perfil_aleta(raiz, n, *z_raiz, esp) + _perfil_aleta(ponta, n, *z_ponta, esp * 0.6), CASCO, 0.012)
    f = (env - 0.17) / env
    zc = tuple(a + (b - a) * f for a, b in zip(z_raiz, z_ponta))
    casca(pc, _perfil_aleta(raiz + d * (env - 0.17), n, *zc, esp * (1.0 - 0.4 * f), 0.006) +
          _perfil_aleta(ponta + d * 0.012, n, *z_ponta, esp * 0.6, 0.006), LARANJA, 0.006)


def fazer_casco_caca(pc):
    fazer_casco_liso(pc)
    fazer_nariz(pc)
    fazer_dorso(pc)
    fazer_casulos(pc)
    fazer_mancais(pc)
    fazer_traseira(pc)
    # o anel do berço da arma, embaixo do queixo
    cilindro(pc, TORRE_C + V(0, -0.02, 0), TORRE_C + V(0, 0.05, 0), 0.18, ESCURO, 28, 0.01)
    # os pés das pernas dos esquis, na barriga
    for sx in (-1, 1):
        for z in ESQUI_PERNAS:
            caixa(pc, V(sx * 0.36, fuso(z)[0] - 0.01, z), V(0.12, 0.05, 0.18), ESCURO, 0.012)
    # o escuro da rampa (aparece com ela aberta) e a moldura de listras
    faixa_baixo(pc, RAMPA[0] + 0.01, RAMPA[1] - 0.01, RAMPA_M)
    faixa_baixo(pc, RAMPA[0] - 0.02, RAMPA[1], (RAMPA_M[0] + 0.03, RAMPA_M[1] + 0.03),
                (RAMPA_M[0] + 0.006, RAMPA_M[1] + 0.006), LISTRAS, (0.002, 0.009))


# ================================================================ as peças que mexem
def fazer_rampa(pp):
    """A rampa: a chapa embaixo da traseira, com os degraus por dentro e a ponta de listras."""
    a, b = RAMPA
    pts = []
    for s, m in zip(RAMPA, RAMPA_M):
        yb = fuso(s)[0]
        for sx in (-1, 1):
            pts += [V(sx * m, yb - 0.012, s), V(sx * m, yb - 0.06, s)]
    casca(pp, pts, CASCO, 0.012, 0.02, area=0.05)
    ya, yb_ = fuso(a)[0], fuso(b)[0]
    for i in range(4):  # os degraus, por dentro (aparecem com ela aberta)
        t = 0.2 + i * 0.2
        s = a + (b - a) * t
        y = ya + (yb_ - ya) * t
        m = RAMPA_M[0] + (RAMPA_M[1] - RAMPA_M[0]) * t
        caixa(pp, V(0, y - 0.008, s), V(m * 1.6, 0.014, 0.03), METAL, 0.004)
    t = 0.92
    casca(pp, [V(sx * m, y + e, s) for sx in (-1, 1) for (s, y, m) in
               ((a + (b - a) * t, ya + (yb_ - ya) * t, RAMPA_M[1] + 0.012), (b + 0.005, yb_, RAMPA_M[1] + 0.002))
               for e in (-0.065, -0.008)], LISTRAS, 0.006)
    cilindro(pp, V(-0.22, ya - 0.035, a), V(0.22, ya - 0.035, a), 0.03, ESCURO, 12, 0.004)


def fazer_rotor(pr, sx):
    """O duto (o anel claro com a cinta escura e as duas placas laranja), o estator em cruz com o cubo do motor e o
    pino que entra no mancal."""
    c = DUTO_C * V(sx, 1, 1)
    r = DUTO_R
    perfil = [(r, -0.18, CASCO), (r + 0.01, -0.05, ESCURO), (r + 0.01, 0.05, CASCO), (r, 0.14, CASCO),
              (r - 0.02, 0.18, CASCO), (r - 0.06, 0.195, ESCURO), (r - 0.1, 0.17, ESCURO), (r - 0.1, -0.16, ESCURO),
              (r - 0.07, -0.18, ESCURO)]
    torno(pr, c, Y, perfil, 48)
    # as duas placas laranja da borda (na frente e para fora, como no rascunho)
    for ang in (math.radians(-60), math.radians(30)):
        d = V(math.cos(ang) * sx, 0, math.sin(ang))
        caixa(pr, c + d * (r + 0.012) + V(0, 0.06, 0), V(0.03, 0.1, 0.22), LARANJA, 0.006,
              (0, -math.atan2(d.z, d.x), 0))
    # o estator em cruz e o cubo do motor
    cilindro(pr, c + V(0, -0.16, 0), c + V(0, 0.06, 0), 0.13, ESCURO, 20, 0.015)
    for i in range(4):
        a = math.radians(45 + 90 * i)
        d = V(math.cos(a), 0, math.sin(a))
        viga(pr, c + d * 0.11 + V(0, -0.1, 0), c + d * (r - 0.09) + V(0, -0.1, 0), (0.03, 0.05), (0.025, 0.045),
             ESCURO, Y, 0.006)
    # o pino, na parede do lado do casco, e a luz de fora (de fogo à esquerda, azul à direita)
    a = c + V(-sx * (r - 0.02), 0, 0)
    cilindro(pr, a + V(-sx * 0.08, 0, 0), a + V(sx * 0.02, 0, 0), 0.09, METAL, 20, 0.008)
    caixa(pr, c + V(sx * (r + 0.012), -0.02, 0), V(0.02, 0.05, 0.1), FOGO if sx < 0 else AZUL, 0.006)


def fazer_helice(ph, sx):
    c = DUTO_C * V(sx, 1, 1)
    for i in range(6):
        a = i * math.tau / 6 + 0.3
        r0, r1 = 0.11, DUTO_R - 0.12
        m = (r0 + r1) * 0.5
        caixa(ph, c + V(math.cos(a) * m, 0.02, -math.sin(a) * m), V(r1 - r0, 0.02, 0.12), METAL, 0.008,
              (sx * 0.42, a, 0))
    cilindro(ph, c + V(0, -0.02, 0), c + V(0, 0.08, 0), 0.11, CASCO, 20, 0.01)
    esfera(ph, c + V(0, 0.08, 0), 0.1, CASCO, 16)  # a cúpula do meio, do rascunho
    cilindro(ph, c + V(0, 0.17, 0), c + V(0, 0.19, 0), 0.03, LARANJA, 10)


def fazer_torre(pt):
    c = TORRE_C
    cilindro(pt, c + V(0, -0.06, 0), c + V(0, -0.02, 0), 0.16, ESCURO, 24, 0.01)
    for sx in (-1, 1):
        caixa(pt, V(sx * 0.12, (c.y - 0.04 + CANHAO_C.y) * 0.5, c.z), V(0.04, c.y - 0.04 - CANHAO_C.y + 0.06, 0.14),
              ESCURO, 0.01)
        cilindro(pt, CANHAO_C + V(sx * 0.13, 0, 0), CANHAO_C + V(sx * 0.145, 0, 0), 0.045, LARANJA, 14)


def fazer_canhao(pc):
    c = CANHAO_C
    caixa(pc, c + V(0, 0, 0.02), V(0.17, 0.15, 0.46), ESCURO, 0.025, painel=0.012, area=0.01)  # a caixa da arma
    cilindro(pc, c + V(-0.14, 0, 0), c + V(0.14, 0, 0), 0.035, METAL, 12)  # o munhão
    caixa(pc, c + V(0, -0.1, 0.08), V(0.12, 0.07, 0.2), CASCO, 0.015)  # a caixa da munição
    caixa(pc, c + V(0, 0.085, -0.04), V(0.04, 0.04, 0.14), METAL, 0.006)  # a mira
    cilindro(pc, c + V(0, 0.085, -0.11), c + V(0, 0.085, -0.115), 0.015, FOGO, 10)
    cilindro(pc, c + V(0, 0, -0.2), c + V(0, 0, -0.24), 0.06, ESCURO, 16, 0.006)  # a boca da caixa


def fazer_cano(pc):
    c = CANO_C
    cilindro(pc, c, c + V(0, 0, -CANO_L + 0.08), 0.028, METAL, 12)
    cilindro(pc, c + V(0, 0, -0.04), c + V(0, 0, -0.44), 0.048, ESCURO, 16, 0.006)  # a camisa de refrigeração
    for i in range(4):  # os furos da camisa
        caixa(pc, c + V(0, 0.046, -0.1 - i * 0.09), V(0.02, 0.01, 0.045), DENTRO, 0.002)
    cilindro(pc, c + V(0, 0, -0.5), c + V(0, 0, -0.54), 0.036, LARANJA, 12)
    caixa(pc, c + V(0, 0, -CANO_L + 0.05), V(0.075, 0.06, 0.12), ESCURO, 0.012)  # o freio de boca
    caixa(pc, c + V(0, 0, -CANO_L + 0.05), V(0.08, 0.02, 0.04), DENTRO, 0.003)


def fazer_esqui(pe, sx):
    """O esqui: o patim com a ponta virada para cima e as duas pernas, com o pistão."""
    x = sx * ESQUI_X
    z0, z1 = -1.18, 0.82
    viga(pe, V(x, 0.035, z0), V(x, 0.035, z1), (0.08, 0.06), (0.08, 0.06), ESCURO, X, 0.015)
    viga(pe, V(x, 0.035, z0 + 0.02), V(x, 0.17, z0 - 0.2), (0.08, 0.06), (0.07, 0.05), ESCURO, X, 0.015)
    caixa(pe, V(x, 0.07, z0 + 0.25), V(0.085, 0.012, 0.12), LISTRAS, 0.003)
    for z in ESQUI_PERNAS:
        topo = V(sx * 0.36, fuso(z)[0] - 0.03, z)
        pe_ = V(x, 0.06, z + 0.04)
        viga(pe, topo, pe_, (0.07, 0.07), (0.06, 0.06), CASCO, X, 0.012)
        j = topo.lerp(pe_, 0.5)
        cilindro(pe, j + V(-0.045, 0, 0), j + V(0.045, 0, 0), 0.04, METAL, 12, 0.004)
        cilindro(pe, topo.lerp(pe_, 0.1) + V(0, 0, 0.06), topo.lerp(pe_, 0.75) + V(0, 0, 0.06), 0.018, METAL, 8)
        caixa(pe, pe_ + V(0, -0.005, 0), V(0.1, 0.05, 0.14), ESCURO, 0.012)  # a garra no patim


def construir_caca():
    casco = Peca("Casco", CASCO_C)
    fazer_casco_caca(casco)
    pecas = [casco]
    for sx, ld in ((-1, "E"), (1, "D")):
        c = DUTO_C * V(sx, 1, 1)
        rotor = Peca("Rotor_" + ld, c, casco)
        fazer_rotor(rotor, sx)
        helice = Peca("Helice_" + ld, c, rotor)
        fazer_helice(helice, sx)
        pecas += [rotor, helice]
    torre = Peca("Torre", TORRE_C, casco)
    fazer_torre(torre)
    canhao = Peca("Canhao", CANHAO_C, torre)
    fazer_canhao(canhao)
    cano = Peca("Canos_D", CANO_C, canhao)
    fazer_cano(cano)
    pecas += [torre, canhao, cano]
    rampa = Peca("Porta", V(0, fuso(RAMPA[0])[0] - 0.035, RAMPA[0]), casco)
    fazer_rampa(rampa)
    pecas.append(rampa)
    for sx, ld in ((-1, "E"), (1, "D")):
        esqui = Peca("Esqui_" + ld, V(sx * 0.36, 0.6, -0.18), casco)
        fazer_esqui(esqui, sx)
        pecas.append(esqui)
    for pc in pecas:  # o tamanho final (ver `ESCALA`)
        bmesh.ops.scale(pc.bm, vec=V(ESCALA, ESCALA, ESCALA), verts=pc.bm.verts)
        pc.pivo = pc.pivo * ESCALA
    return pecas


# ================================================================ exportar e a prévia
def exportar():
    exportar_glb(montar(construir_caca()), os.path.join(SAIDA, TIPO + ".glb"))


ESQUI_SOBE = 0.5 * ESCALA  # m: o esqui recolhido (o jogo usa o mesmo, `Veiculo.CACA_ESQUI_SOBE`)
ABRE = 0.77  # rad: a rampa aberta, com a ponta no chão (`Andador.ABRE`)


def previa():
    obs = montar(construir_caca())
    k = ESCALA
    vistas = [("frente", V(-4.6, 2.4, -5.4) * k, V(0.3, 0.95, -0.5) * k, 35),
              ("costas", V(3.6, 1.1, 5.2) * k, V(0.0, 0.7, 0.6) * k, 35),
              ("lado", V(-8.0, 1.2, -0.3) * k, V(0, 1.0, -0.3) * k, 35),
              ("voando", V(-4.2, 1.4, -4.6) * k, V(0, 2.75, -0.2) * k, 30)]
    piv = {nome: ob.location.copy() for nome, ob in obs.items()}

    def pose_da_vista(i):
        voa = i == 3
        obs["Casco"].location = piv["Casco"] + G2B @ V(0, 1.9 if voa else 0.0, 0)
        pose(obs["Casco"], X, -0.06 if voa else 0.0)
        for ld in ("E", "D"):
            pose(obs["Rotor_" + ld], X, -1.45 if voa else 0.0)
            pose(obs["Helice_" + ld], Y, 0.7 if ld == "E" else -0.4)
            obs["Esqui_" + ld].location = piv["Esqui_" + ld] + G2B @ V(0, ESQUI_SOBE if voa else 0.0, 0)
        pose(obs["Porta"], X, ABRE if i == 1 else 0.0)
        pose(obs["Torre"], Y, 0.35 if i in (0, 3) else 0.0)
        pose(obs["Canhao"], X, 0.12 if voa else 0.0)

    previa_folha(SAIDA, vistas, robo=V(1.4, 0, -4.7), antes_da_vista=pose_da_vista)


if MODO == "exportar":
    exportar()
elif MODO == "previa":
    previa()
