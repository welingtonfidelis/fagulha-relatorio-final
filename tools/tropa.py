# A tropa de quatro patas (doc §135): o caminho U2 da folha da §134 ("um chassi, cinco cargas"), que ele escolheu,
# do rascunho dele dos robôs utilitários (docs/rascunhos/h9_robos_utilitarios_dele.jpg). O mesmo chassi para os
# cinco: o corpo octogonal branco com o visor e as duas lentes na frente, as faixas laranja dos lados e quatro patas
# de duas partes (a coxa sobe até o joelho alto, a canela desce até o pé redondo laranja). A função é a carga de
# cima, que a fábrica monta:
#   atirador   o canhão comprido com a ótica em cima
#   antiaereo  a torre com os dois canhões de três canos para o alto e o radar que gira
#   chama      os dois tanques deitados e o bocal embaixo do nariz
#   pesado     o mesmo chassi 1,3 vez maior, com as placas dos lados e os dois morteiros
#   reparador  o guindaste, o braço de solda na frente e o kit laranja atrás
#
#   blender -b --factory-startup -P tools/tropa.py -- exportar assets/tropa
#   blender -b --factory-startup -P tools/tropa.py -- previa /caminho/folha.png
#
# Sai um .glb por tipo, com uma malha por peça, cada uma com a origem na própria junta (o pivô), na hierarquia em
# que o jogo mexe (`TropaPatas`):
#   Casco                    o chassi e o que não mexe da carga (os tanques, as placas, a torre, o guindaste)
#     Coxa_XX                a junta do quadril (o jogo gira para o lado e dobra; XX: FE, FD, TE, TD:
#                            frente/trás, esquerda/direita)
#       Canela_XX            o joelho
#         Pe_XX              o tornozelo (o pé fica reto no chão)
#     Arma                   a carga que mira (sobe e desce): o canhão, os canhões antiaéreos, o bocal, os
#                            morteiros, o braço de solda
#     Radar                  o antiaéreo: o radar, que gira
#     Boca, Boca_2           marcas (sem malha) de onde sai o tiro, presas na Arma
# Coordenadas da Godot (y para cima, a frente em -Z, a direita em +X); a origem é o chão embaixo do meio.
# Materiais por nome (o jogo junta tudo numa malha de cor nos vértices): casco, cinza, escuro, laranja, metal,
# vidro, borracha, e as luzes luz_azul e luz_fogo.
import math
import os
import sys

sys.dont_write_bytecode = True  # sem __pycache__ em tools/
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pecas3d  # noqa: E402
from pecas3d import (AZUL, BORRACHA, CASCO, ESCURO, FOGO, LARANJA, METAL, V, Peca, caixa, casca,  # noqa: E402
                     cilindro, esfera, exportar_glb, montar, viga)

# as cores a mais da tropa (no fim da lista: os índices das outras não mudam)
pecas3d.MATS += ["cinza", "vidro"]
pecas3d.CORES["cinza"] = ((0.62, 0.63, 0.65), 0.5, 0.45, 0.0)
pecas3d.CORES["vidro"] = ((0.1, 0.15, 0.24), 0.6, 0.15, 0.0)
CINZA = pecas3d.MATS.index("cinza")
VIDRO = pecas3d.MATS.index("vidro")

argv = sys.argv[sys.argv.index("--") + 1:]
MODO = argv[0]
SAIDA = os.path.abspath(argv[1])
TIPOS = ["atirador", "antiaereo", "chama", "pesado", "reparador"]
R = math.radians
UP = V(0, 1, 0)

# ---------------------------------------------------------------- as medidas do chassi (as da folha U2)
CORPO_Y = 0.7  # o meio do corpo
CORPO = (0.72, 0.36, 0.92)  # largura, altura e comprimento
CHANFRO = 0.1
QUADRIL = (0.32, 0.66, 0.32)  # x, y e z dos quatro quadris
ALCANCE = 0.56  # do quadril ao pé, no chão
JOELHO = 0.24  # o quanto o joelho fica acima do quadril
ABRE = 0.8  # o pé vai para o lado e um pouco para a frente (ou para trás)
G = 0.1  # a grossura da pata
TORNOZELO = 0.09
PATAS = [("FE", -1, -1), ("FD", 1, -1), ("TE", -1, 1), ("TD", 1, 1)]


class Escala:
    """O pesado é o mesmo chassi 1,3 vez maior: tudo o que se desenha passa por `k`."""
    k = 1.0


def s(v):
    return v * Escala.k


def sv(x, y, z):
    return V(x, y, z) * Escala.k


def pata(lx, lz):
    """O quadril, o joelho, o tornozelo, a direção da pata (no chão) e o lado dela (o eixo das juntas)."""
    H = sv(lx * QUADRIL[0], QUADRIL[1], lz * QUADRIL[2])
    d = V(lx, 0, lz * ABRE).normalized()
    K = H + d * s(ALCANCE * 0.45) + V(0, s(JOELHO), 0)
    A = H + d * s(ALCANCE)
    A.y = s(TORNOZELO)
    lado = UP.cross(d).normalized()
    return H, K, A, d, lado


# ---------------------------------------------------------------- o chassi
def fazer_chassi(pc):
    w, h, c = s(CORPO[0]) / 2, s(CORPO[1]) / 2, s(CORPO[2]) / 2
    ch = s(CHANFRO)
    y = s(CORPO_Y)
    perfil = [(-w + ch, -h), (w - ch, -h), (w, -h + ch), (w, h - ch), (w - ch, h), (-w + ch, h), (-w, h - ch),
              (-w, -h + ch)]
    pts = [V(px, y + py, z) for px, py in perfil for z in (-c, c)]
    casca(pc, pts, CASCO, s(0.018), s(0.022), s(0.18) ** 2)
    # a cara: a placa cinza, o visor e as duas lentes; atrás, a placa cinza com a grade escura
    for z, sinal in ((-c, -1), (c, 1)):
        casca(pc, [V(px * 0.86, y + py * 0.82, z + sinal * q) for px, py in perfil for q in (0.0, s(0.012))], CINZA,
              s(0.008))
    caixa(pc, V(0, y, -c - s(0.018)), sv(0.32, 0.12, 0.02), VIDRO, s(0.01))
    for lx in (-1, 1):
        cilindro(pc, V(lx * s(0.09), y, -c - s(0.02)), V(lx * s(0.09), y, -c - s(0.034)), s(0.026), AZUL, 12)
    caixa(pc, V(0, y - s(0.02), c + s(0.016)), sv(0.3, 0.1, 0.012), ESCURO, s(0.004))
    # as faixas laranja dos lados e a barriga escura
    for lx in (-1, 1):
        caixa(pc, V(lx * (w + s(0.004)), y - s(0.02), 0), sv(0.02, 0.08, 0.6), LARANJA, s(0.006))
    caixa(pc, V(0, y - h - s(0.012), 0), sv(0.46, 0.03, 0.66), ESCURO, s(0.008))
    # o berço da carga, em cima: os dois trilhos escuros onde a fábrica prende o módulo
    for lx in (-1, 1):
        caixa(pc, V(lx * s(0.17), y + h + s(0.008), 0), sv(0.05, 0.02, 0.62), ESCURO, s(0.005))


# ---------------------------------------------------------------- as patas
def fazer_coxa(pc, lx, lz):
    H, K, A, d, lado = pata(lx, lz)
    u = (K - H).normalized()
    cilindro(pc, H - lado * s(0.078), H + lado * s(0.078), s(0.064), ESCURO, 14, s(0.008))
    cilindro(pc, H - lado * s(0.086), H + lado * s(0.086), s(0.03), METAL, 10)
    viga(pc, H + u * s(0.03), K - u * s(0.02), (s(G), s(G * 1.25)), (s(G * 0.92), s(G * 1.1)), CASCO, lado, s(0.014))
    # um pistão por baixo, do quadril ao joelho
    n = u.cross(lado).normalized()
    if n.y > 0:
        n = -n
    cilindro(pc, H + n * s(0.05) + u * s(0.05), K + n * s(0.045) - u * s(0.06), s(0.016), METAL, 8)


def fazer_canela(pc, lx, lz):
    H, K, A, d, lado = pata(lx, lz)
    u = (A - K).normalized()
    cilindro(pc, K - lado * s(0.07), K + lado * s(0.07), s(0.06), ESCURO, 14, s(0.008))
    for q in (-1, 1):
        cilindro(pc, K + lado * q * s(0.068), K + lado * q * s(0.08), s(0.034), LARANJA, 12)
    viga(pc, K + u * s(0.04), A - u * s(0.03), (s(G * 0.85), s(G)), (s(G * 0.7), s(G * 0.8)), CASCO, lado, s(0.012))
    viga(pc, K.lerp(A, 0.62), K.lerp(A, 0.7), (s(G * 0.8), s(G * 0.93)), (s(G * 0.78), s(G * 0.9)), LARANJA, lado,
         s(0.005))


def fazer_pe(pp, lx, lz):
    H, K, A, d, lado = pata(lx, lz)
    cilindro(pp, A - lado * s(0.045), A + lado * s(0.045), s(0.036), ESCURO, 10)
    cilindro(pp, V(A.x, A.y, A.z), V(A.x, s(0.06), A.z), s(0.03), METAL, 8)
    cilindro(pp, V(A.x, s(0.015), A.z), V(A.x, s(0.065), A.z), s(G * 1.25), LARANJA, 16, s(0.008))
    cilindro(pp, V(A.x, 0.0, A.z), V(A.x, s(0.016), A.z), s(G * 1.18), BORRACHA, 16)


# ---------------------------------------------------------------- as cargas
def _boca(pecas, nome, ponto, arma):
    pecas.append(Peca(nome, ponto, arma))


def carga_atirador(casco, pecas):
    arma = Peca("Arma", sv(0, 0.95, 0), casco)
    caixa(arma, sv(0, 0.94, 0), sv(0.3, 0.12, 0.5), CINZA, s(0.02), painel=s(0.015))
    caixa(arma, sv(0, 1.003, 0.02), sv(0.22, 0.012, 0.36), ESCURO, s(0.004))
    cilindro(arma, sv(0, 0.95, -0.24), sv(0, 0.95, -1.0), s(0.05), METAL, 14)
    cilindro(arma, sv(0, 0.95, -0.24), sv(0, 0.95, -0.4), s(0.068), CINZA, 14, s(0.008))
    cilindro(arma, sv(0, 0.95, -0.5), sv(0, 0.95, -0.57), s(0.06), LARANJA, 14)
    cilindro(arma, sv(0, 0.95, -0.98), sv(0, 0.95, -1.14), s(0.078), ESCURO, 14, s(0.008))
    cilindro(arma, sv(0, 0.95, -1.13), sv(0, 0.95, -1.145), s(0.04), FOGO, 10)
    # a ótica em cima, com a lente para a frente
    caixa(arma, sv(0, 1.06, 0.1), sv(0.24, 0.1, 0.16), CINZA, s(0.015))
    cilindro(arma, sv(0, 1.06, 0.02), sv(0, 1.06, -0.005), s(0.04), AZUL, 12)
    for lx in (-1, 1):
        caixa(arma, sv(lx * 0.08, 1.012, 0.1), sv(0.03, 0.02, 0.1), ESCURO, s(0.004))
    pecas.append(arma)
    _boca(pecas, "Boca", sv(0, 0.95, -1.16), arma)


def _canhao_aa(arma, lx, y, larg, ang):
    d = V(0, math.sin(ang), -math.cos(ang))
    a = sv(lx * larg, y, 0)
    b = a + d * s(0.42)
    cilindro(arma, a, b, s(0.085), CASCO, 16, s(0.01))
    cilindro(arma, a - d * s(0.08), a, s(0.07), LARANJA, 14)
    c = b + d * s(0.36)
    e1 = V(1, 0, 0)
    e2 = d.cross(e1).normalized()
    for k in range(3):
        g = math.tau * k / 3
        off = (e1 * math.cos(g) + e2 * math.sin(g)) * s(0.03)
        cilindro(arma, b + off - d * s(0.02), c + off, s(0.016), ESCURO, 8)
    cilindro(arma, c - d * s(0.06), c, s(0.055), ESCURO, 14)
    return c + d * s(0.02)


def carga_antiaereo(casco, pecas):
    y = 1.1
    # a torre baixa (não mexe: quem vira é o corpo), com o anel escuro e o visor
    cilindro(casco, sv(0, 0.875, 0), sv(0, 0.95, 0), s(0.26), ESCURO, 24, s(0.008))
    w, h, c, ch = s(0.22), s(0.13), s(0.2), s(0.06)
    perfil = [(-w + ch, -h), (w - ch, -h), (w, -h + ch), (w, h - ch), (w - ch, h), (-w + ch, h), (-w, h - ch),
              (-w, -h + ch)]
    casca(casco, [V(px, s(1.08) + py, z) for px, py in perfil for z in (-c, c)], CASCO, s(0.014), s(0.018),
          s(0.12) ** 2)
    caixa(casco, sv(0, 1.1, -0.205), sv(0.26, 0.06, 0.02), VIDRO, s(0.008))
    for lx in (-1, 1):
        caixa(casco, sv(lx * 0.225, y, 0), sv(0.03, 0.1, 0.12), ESCURO, s(0.006))  # os munhões
    arma = Peca("Arma", sv(0, y, 0), casco)
    ang = R(38)
    bocas = [_canhao_aa(arma, lx, y, 0.29, ang) for lx in (-1, 1)]
    cilindro(arma, sv(-0.3, y, 0), sv(0.3, y, 0), s(0.03), METAL, 10)  # o eixo que liga os dois
    pecas.append(arma)
    _boca(pecas, "Boca", bocas[0], arma)
    _boca(pecas, "Boca_2", bocas[1], arma)
    # o radar, atrás, que gira
    base = sv(0, 1.21, 0.14)
    cilindro(casco, base - V(0, s(0.02), 0), base + V(0, s(0.03), 0), s(0.05), ESCURO, 12)
    radar = Peca("Radar", base, casco)
    topo = base + sv(0, 0.3, 0.0)
    cilindro(radar, base, topo, s(0.025), CINZA, 8)
    caixa(radar, topo + sv(0, 0.1, 0), sv(0.42, 0.24, 0.03), CASCO, s(0.01), giro=(R(-12), 0, 0))
    caixa(radar, topo + sv(0, 0.1, -0.025), sv(0.36, 0.18, 0.02), CINZA, s(0.006), giro=(R(-12), 0, 0))
    caixa(radar, topo + sv(0, 0.1, -0.05), sv(0.05, 0.05, 0.05), ESCURO, s(0.008))
    cilindro(radar, topo + sv(0, 0.1, -0.07), topo + sv(0, 0.1, -0.085), s(0.016), AZUL, 8)
    pecas.append(radar)


def carga_chama(casco, pecas):
    for lx in (-1, 1):
        x = s(lx * 0.15)
        a, b = V(x, s(1.03), s(0.44)), V(x, s(1.03), s(-0.2))
        cilindro(casco, a, b, s(0.15), CASCO, 20, s(0.03))
        cilindro(casco, a + V(0, 0, s(0.012)), a - V(0, 0, s(0.03)), s(0.11), CINZA, 16)  # a tampa de trás
        cilindro(casco, V(x, s(1.03), s(0.2)), V(x, s(1.03), s(0.14)), s(0.158), LARANJA, 20)
        cilindro(casco, V(x, s(1.03), s(-0.2)), V(x, s(1.03), s(-0.25)), s(0.05), METAL, 10)  # a válvula
        # a mangueira, do tanque ao bocal embaixo do nariz, pelas quinas da cara (sem tapar o visor)
        p0 = V(lx * s(0.2), s(0.96), s(-0.24))
        p1 = V(lx * s(0.3), s(0.86), s(-0.49))
        p2 = V(lx * s(0.29), s(0.6), s(-0.5))
        p3 = V(lx * s(0.08), s(0.55), s(-0.5))
        for a, b in ((p0, p1), (p1, p2), (p2, p3)):
            cilindro(casco, a, b, s(0.02), ESCURO, 8)
        for q in (p1, p2):
            esfera(casco, q, s(0.022), ESCURO, 8)
    # as cintas que prendem os tanques no berço
    for z in (0.3, -0.08):
        caixa(casco, sv(0, 0.9, z), sv(0.5, 0.03, 0.04), ESCURO, s(0.005))
    arma = Peca("Arma", sv(0, 0.55, -0.44), casco)
    caixa(arma, sv(0, 0.55, -0.47), sv(0.16, 0.12, 0.08), ESCURO, s(0.012))
    cilindro(arma, sv(0, 0.55, -0.5), sv(0, 0.55, -0.74), s(0.06), CINZA, 16, s(0.008))
    cilindro(arma, sv(0, 0.55, -0.6), sv(0, 0.55, -0.64), s(0.066), LARANJA, 16)
    cilindro(arma, sv(0, 0.55, -0.72), sv(0, 0.55, -0.82), s(0.08), ESCURO, 16, s(0.01), r2=s(0.07))
    cilindro(arma, sv(0, 0.55, -0.82), sv(0, 0.55, -0.83), s(0.05), FOGO, 12)
    esfera(arma, sv(0, 0.49, -0.8), s(0.018), AZUL, 8)  # a chama piloto, embaixo da boca
    pecas.append(arma)
    _boca(pecas, "Boca", sv(0, 0.55, -0.86), arma)


def carga_pesado(casco, pecas):
    # as placas dos lados, no meio (entre as patas, para a coxa não passar por dentro delas)
    for lx in (-1, 1):
        caixa(casco, sv(lx * 0.4, 0.66, 0), sv(0.05, 0.36, 0.3), CASCO, s(0.012), painel=s(0.014))
        caixa(casco, sv(lx * 0.405, 0.5, 0), sv(0.055, 0.06, 0.3), LARANJA, s(0.008))
        for z in (-0.1, 0.1):
            cilindro(casco, sv(lx * 0.43, 0.76, z), sv(lx * 0.44, 0.76, z), s(0.018), METAL, 8)
    caixa(casco, sv(0, 0.89, 0.1), sv(0.42, 0.04, 0.3), ESCURO, s(0.008))  # a base do caixote
    arma = Peca("Arma", sv(0, 0.94, 0.1), casco)
    caixa(arma, sv(0, 0.94, 0.1), sv(0.5, 0.1, 0.34), ESCURO, s(0.02))
    ang = R(58)
    d = V(0, math.sin(ang), -math.cos(ang))
    bocas = []
    for lx in (-1, 1):
        a = sv(lx * 0.15, 0.96, 0.16)
        b = a + d * s(0.46)
        cilindro(arma, a - d * s(0.04), b, s(0.1), CASCO, 20, s(0.012))
        cilindro(arma, b - d * s(0.11), b - d * s(0.03), s(0.106), LARANJA, 20)
        cilindro(arma, b - d * s(0.012), b + d * s(0.002), s(0.07), ESCURO, 16)  # a boca escura
        bocas.append(b + d * s(0.03))
    pecas.append(arma)
    _boca(pecas, "Boca", bocas[0], arma)
    _boca(pecas, "Boca_2", bocas[1], arma)


def carga_reparador(casco, pecas):
    # o kit laranja atrás
    caixa(casco, sv(0, 0.74, 0.52), sv(0.3, 0.2, 0.12), LARANJA, s(0.015), painel=s(0.012))
    caixa(casco, sv(0, 0.74, 0.585), sv(0.2, 0.08, 0.01), CINZA, s(0.003))
    # o guindaste
    cilindro(casco, sv(0.14, 0.87, 0.2), sv(0.14, 0.9, 0.2), s(0.07), ESCURO, 14)
    cilindro(casco, sv(0.14, 0.88, 0.2), sv(0.14, 1.2, 0.2), s(0.035), CINZA, 10)
    viga(casco, sv(0.14, 1.18, 0.24), sv(0.14, 1.46, -0.36), (s(0.055), s(0.07)), (s(0.05), s(0.06)), CASCO,
         V(1, 0, 0), s(0.01))
    viga(casco, sv(0.14, 1.4, -0.22), sv(0.14, 1.47, -0.38), (s(0.062), s(0.078)), (s(0.06), s(0.075)), LARANJA,
         V(1, 0, 0), s(0.008))
    cilindro(casco, sv(0.14, 1.44, -0.37), sv(0.14, 1.1, -0.37), s(0.007), ESCURO, 6)
    caixa(casco, sv(0.14, 1.08, -0.37), sv(0.045, 0.06, 0.045), ESCURO, s(0.006))
    # o braço de solda, na frente, do lado esquerdo
    ombro = sv(-0.2, 0.74, -0.42)
    arma = Peca("Arma", ombro, casco)
    cilindro(arma, ombro - V(s(0.05), 0, 0), ombro + V(s(0.05), 0, 0), s(0.045), ESCURO, 12)
    cot = sv(-0.36, 0.9, -0.6)
    punho = sv(-0.42, 0.7, -0.8)
    viga(arma, ombro, cot, (s(0.055), s(0.065)), (s(0.05), s(0.06)), CASCO, V(1, 0, 0), s(0.01))
    esfera(arma, cot, s(0.04), ESCURO, 10)
    viga(arma, cot, punho, (s(0.045), s(0.055)), (s(0.04), s(0.05)), CASCO, V(1, 0, 0), s(0.008))
    ponta = sv(-0.44, 0.64, -0.88)
    cilindro(arma, punho, ponta, s(0.022), LARANJA, 10)
    esfera(arma, ponta + (ponta - punho).normalized() * s(0.01), s(0.016), AZUL, 8)
    pecas.append(arma)
    _boca(pecas, "Boca", ponta + (ponta - punho).normalized() * s(0.03), arma)


CARGAS = {"atirador": carga_atirador, "antiaereo": carga_antiaereo, "chama": carga_chama, "pesado": carga_pesado,
          "reparador": carga_reparador}


# ---------------------------------------------------------------- montar e exportar
def construir(tipo, prefixo=""):
    Escala.k = 1.3 if tipo == "pesado" else 1.0
    casco = Peca("Casco", sv(0, CORPO_Y, 0))
    pecas = [casco]
    fazer_chassi(casco)
    CARGAS[tipo](casco, pecas)
    for nome, lx, lz in PATAS:
        H, K, A, d, lado = pata(lx, lz)
        c = Peca("Coxa_" + nome, H, casco)
        fazer_coxa(c, lx, lz)
        k = Peca("Canela_" + nome, K, c)
        fazer_canela(k, lx, lz)
        p = Peca("Pe_" + nome, A, k)
        fazer_pe(p, lx, lz)
        pecas += [c, k, p]
    # as marcas sem malha não têm faces: o glTF as guarda como nós vazios
    if prefixo:
        for pc in pecas:
            pc.nome = prefixo + pc.nome
    return pecas


def exportar():
    import bpy
    for tipo in TIPOS:
        for ob in list(bpy.data.objects):
            bpy.data.objects.remove(ob)
        for me in list(bpy.data.meshes):
            bpy.data.meshes.remove(me)
        exportar_glb(montar(construir(tipo)), os.path.join(SAIDA, tipo + ".glb"))


def previa():
    """Os cinco lado a lado (EEVEE) com o robô do jogador na ponta: quatro vistas numa folha."""
    from pecas3d import previa_folha
    todas = []
    for i, tipo in enumerate(TIPOS):
        pecas = construir(tipo, tipo + "_")
        for pc in pecas:
            if pc.pai is None:
                pc.mover(V((i - 1.5) * 1.9, 0, 0))
        # as filhas guardam o pivô no mundo: anda com a raiz
        for pc in pecas:
            if pc.pai is not None:
                pc.mover(V((i - 1.5) * 1.9, 0, 0))
        todas += pecas
    montar(todas)
    vistas = [("frente", V(-3.5, 2.6, -7.5), V(0.6, 0.7, 0), 34),
              ("tres_quartos_costas", V(6.0, 3.0, 6.5), V(0.6, 0.7, 0), 34),
              ("lado", V(-9.5, 1.1, -1.2), V(0.6, 0.7, 0), 36),
              ("cima", V(0.6, 9.0, -5.0), V(0.6, 0.4, 0), 34)]
    previa_folha(SAIDA, vistas, robo=V(-4.2, 0, 0))


if MODO == "exportar":
    exportar()
elif MODO == "previa":
    previa()
