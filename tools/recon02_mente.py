#!/usr/bin/env python3
"""A fase visual (docs/VISUAL-SONDA.md §8): três caminhos para a mente (o drone) da RECON-02, em 2D.

Ele achou (2026-12-08) que a esfera da 2ª versão "parece uma bola com alguns detalhes": não parece feita por gênios e
mandada a outro planeta. Abriu a porta para o estilo de hélices, se a esfera destoar dos drones de apoio. Três
caminhos, cada um nas vistas retas e encaixado no peito:
- A. Casco de chapas: a esfera do rascunho dele, mas montada de chapas com folga entre elas (o miolo escuro aparece),
  o olho num tubo de lente, as bochechas com grade e o cinto de blocos embaixo;
- B. Quatro hélices: o corpo alongado com o olho numa bola de cardã no nariz e quatro hélices em dutos, que se dobram
  junto do corpo para encaixar (o parente nobre dos drones de apoio);
- C. Olho no anel: a esfera do olho presa por dois pinos dentro de um anel que gira, com quatro dutos pequenos.

Usa o desenhista de tools/proposta_sonda.py e o detalhe colado de tools/recon02.py.
Saída: tools/capturas/recon02_mente/*.svg. Rodar: python3 tools/recon02_mente.py
Metros; x para a direita, y para cima, z para a frente.
"""
import math
import os

import proposta_sonda as ps
import recon02 as r
from proposta_sonda import Peca, cilindro, esfera, loft, menos, norm, soma, vez
from recon02 import COR, UP, bloco, chapa, cola, parafuso, sulco, viga

SAIDA = os.path.join(r.AQUI, "capturas", "recon02_mente")
G = "mente"


def unit(lat, lon):
    la, lo = math.radians(lat), math.radians(lon)
    return (math.cos(la) * math.cos(lo), math.sin(la), math.cos(la) * math.sin(lo))


def gomo_esf(c, R, lat0, lat1, lon0, lon1, nla=4, nlo=6, **kw):
    """Uma chapa de esfera: o pedaço de R entre as latitudes e as longitudes dadas (graus; longitude 90 = a frente),
    fechado por trás pelas cordas (é convexo)."""
    aneis = []
    for i in range(nla + 1):
        la = lat0 + (lat1 - lat0) * i / nla
        aneis.append([soma(c, vez(unit(la, lon0 + (lon1 - lon0) * j / nlo), R)) for j in range(nlo + 1)])
    return Peca(loft(aneis), **kw)


def toro(c, eixo, R, a, b, gomos=32, ch=0.0, de=0.0, ate=360.0, **kw):
    """Um anel de seção retangular (meia-largura `a` para fora, meia-altura `b` ao longo do eixo), em gomos convexos."""
    e, u, v = ps.base_de(eixo)
    cc = min(ch, a * 0.45, b * 0.45)
    if cc > 0:
        q = [(-a + cc, -b), (a - cc, -b), (a, -b + cc), (a, b - cc), (a - cc, b), (-a + cc, b), (-a, b - cc), (-a, -b + cc)]
    else:
        q = [(-a, -b), (a, -b), (a, b), (-a, b)]
    out = []
    liso = object() if kw.get("contorno", True) else None
    for k in range(gomos):
        secs = []
        for t in (de + (ate - de) * k / gomos, de + (ate - de) * (k + 1) / gomos):
            t = math.radians(t)
            rad = soma(vez(u, math.cos(t)), vez(v, math.sin(t)))
            ctr = soma(c, vez(rad, R))
            secs.append([soma(ctr, soma(vez(rad, x), vez(e, y))) for x, y in q])
        pc = Peca(loft(secs), **kw)
        pc.liso = liso
        out.append(pc)
    return out


def lente(P, host, c, eixo, raios, cores, emite, passo=0.004):
    """Discos encaixados um sobre o outro ao longo de `eixo` (o primeiro colado em `host`): aros, lente, íris, pupila."""
    e = norm(eixo)
    base = host
    f = c
    for rr, cor, em in zip(raios, cores, emite):
        d = cilindro(f, soma(f, vez(e, passo)), rr, n=28, cor=cor, emite=em, grupo=G)
        cola(P, d, base, e, False)
        base = d
        f = soma(f, vez(e, passo))
    return base, f


def brilho(P, host, c, eixo, desvio, r):
    e = norm(eixo)
    q = soma(c, desvio)
    cola(P, cilindro(q, soma(q, vez(e, 0.003)), r, n=12, cor="#f2fdff", emite=True, grupo=G), host, e, False)


# ---------------------------------------------------------------- A. casco de chapas

R_A = 0.26


def mente_a(c, doca=False, pulso=True):
    """A esfera do rascunho dele, mas de chapas: a coroa, a testa sobre o olho, as bochechas com a grade, a placa de trás
    com os jatos e o cinto de blocos grafite, todos com folga; o miolo escuro aparece nas folgas. O olho é um tubo de
    lente que sai da frente."""
    P = []
    R = R_A
    voa = not doca
    ant = ps.no("Mente", None, c)  # (o modelo do jogo: tools/recon02_glb.py)

    def na(lat, lon, rr=R):
        return soma(c, vez(unit(lat, lon), rr))
    miolo = esfera(c, R - 0.016, n=32, m=16, cor=COR["escuro"], grupo=G, vies=-2.0)
    P.append(miolo)
    # a coroa, com o sulco em volta e a placa laranja da missão
    coroa = esfera(c, R, 52.0, 90.0, n=32, m=5, cor=COR["casco"], grupo=G, tag=1 if voa else None, ancora=na(70, 200, R + 0.04))
    P.append(coroa)
    for k in range(32):
        l0, l1 = 360.0 * k / 32, 360.0 * (k + 1) / 32
        sulco(P, coroa, COR["casco"], na(70, l0), na(70, l1), unit(70, (l0 + l1) / 2), (0, 1, 0), larg=0.010)
    cola(P, chapa(na(78, 90), unit(78, 90), (0, 0, -1), 0.06, 0.05, esp=0.005, cor=COR["laranja"], grupo=G), coroa,
         unit(78, 90))
    # a testa sobre o olho
    testa = gomo_esf(c, R, 19.0, 49.0, 52.0, 128.0, nla=4, nlo=8, cor=COR["casco"], grupo=G)
    P.append(testa)
    for lon in (70.0, 110.0):
        parafuso(P, testa, na(42, lon, R + 0.001), unit(42, lon), r=0.009, cor=COR["prata"])
    # as bochechas: as chapas dos lados com a grade funda e o sensor
    for lon0, lon1, mid in ((-48.0, 49.0, 0.0), (131.0, 228.0, 180.0)):
        bo = gomo_esf(c, R, -13.0, 49.0, lon0, lon1, nla=6, nlo=10, cor=COR["casco"], grupo=G)
        P.append(bo)
        # a grade: o rebaixo escuro com as lâminas
        nm = unit(8, mid)
        grade = gomo_esf(c, R + 0.002, -4.0, 22.0, mid - 26.0, mid + 26.0, nla=3, nlo=6, cor=COR["grafite"], grupo=G)
        cola(P, grade, bo, nm)
        for k in range(5):
            la = -1.0 + k * 5.0
            sulco(P, grade, COR["grafite"], na(la, mid - 22.0, R + 0.004), na(la, mid + 22.0, R + 0.004), unit(la, mid),
                  (0, -1, 0), larg=0.012)
        # o sensor no alto da bochecha
        q = na(34, mid + (14 if mid == 0 else -14), R)
        nm2 = unit(34, mid + (14 if mid == 0 else -14))
        sens = cola(P, cilindro(q, soma(q, vez(nm2, 0.012)), 0.032, n=18, cor=COR["grafite"], grupo=G), bo, nm2)
        lente(P, sens, soma(q, vez(nm2, 0.012)), nm2, (0.024, 0.014), (COR["laranja"], COR["vidro"]), (False, False))
        for lat in (-6.0, 40.0):
            for dl in (-38.0, 38.0):
                parafuso(P, bo, na(lat, mid + dl, R + 0.001), unit(lat, mid + dl), r=0.008, cor=COR["prata"])
    # a placa de trás (a antena saiu: ele escolheu a A sem ela, 2026-12-08)
    tras = gomo_esf(c, R, -13.0, 49.0, 232.0, 308.0, nla=6, nlo=8, cor=COR["cinza"], grupo=G)
    P.append(tras)
    for k in range(4):
        la = 6.0 + k * 9.0
        sulco(P, tras, COR["cinza"], na(la, 250, R + 0.002), na(la, 290, R + 0.002), unit(la, 270), (0, -1, 0), larg=0.010)
    # o cinto de blocos grafite embaixo, cada um com o entalhe
    for k in range(12):
        l0 = 360.0 * k / 12 + 1.6
        l1 = 360.0 * (k + 1) / 12 - 1.6
        bl = gomo_esf(c, R + 0.006, -50.0, -17.0, l0, l1, nla=4, nlo=4, cor=COR["grafite"], grupo=G)
        P.append(bl)
        lm = (l0 + l1) / 2
        cola(P, gomo_esf(c, R + 0.009, -40.0, -27.0, lm - 6.0, lm + 6.0, nla=2, nlo=2, cor=COR["escuro"], grupo=G), bl,
             unit(-33, lm))
    # o fundo com o escâner
    fundo = esfera(c, R, -90.0, -54.0, n=32, m=5, cor=COR["cinza"], grupo=G)
    P.append(fundo)
    q = soma(c, (0, -R + 0.01, 0.0))
    esc = cilindro(q, soma(q, (0, -0.03, 0)), 0.07, n=24, cor=COR["escuro"], grupo=G, tag=4 if voa else None,
                   ancora=soma(q, (0, -0.04, 0)))
    P.append(esc)
    lente(P, esc, soma(q, (0, -0.03, 0)), (0, -1, 0), (0.06, 0.04), (COR["prata"], COR["mente"]), (False, True))
    P[-1].mat = "olho"  # o escâner acende com o olho (e fica vermelho com ele)
    # a faixa do pulso: a folga entre as bochechas e o cinto, acesa com a melhoria
    luz = pulso and voa
    y = R * math.sin(math.radians(-15.0))
    for k, sg in enumerate(ps.anel_deitado(soma(c, (0, y, 0)), R * math.cos(math.radians(-15.0)) - 0.012,
                                            R * math.cos(math.radians(-15.0)) + 0.002, -0.008, 0.008, 32,
                                            cor=COR["mente"] if luz else COR["escuro"], emite=luz, grupo=G)):
        a = 2 * math.pi * (k + 0.5) / 32
        if k == 4 and voa:
            sg.tag, sg.ancora = 6, soma(c, (0.25, y, 0.10))
        sg.sobre, sg.fora = miolo, (math.cos(a), 0.0, math.sin(a))
        sg.mat = "pulso"  # o jogo acende com a melhoria
        P.append(sg)
    # o olho: o tubo de lente que sai da frente, o aro prata e a lente funda em degraus
    zf = R + 0.045
    tubo = cilindro(soma(c, (0, 0.0, R - 0.09)), soma(c, (0, 0.0, zf)), 0.10, n=28, cor=COR["grafite"], grupo=G,
                    tag=2 if voa else None, ancora=soma(c, (0.0, 0.0, zf + 0.02)))
    P.append(tubo)
    gola = cilindro(soma(c, (0, 0.0, R - 0.03)), soma(c, (0, 0.0, R - 0.005)), 0.118, n=28, cor=COR["escuro"], grupo=G)
    P.append(gola)
    for k in range(6):
        a = math.radians(30 + 60 * k)
        q = soma(c, (0.109 * math.cos(a), 0.109 * math.sin(a), R - 0.005))
        parafuso(P, gola, q, (0, 0, 1), r=0.007, cor=COR["prata"])
    n0 = len(P)
    topo_lente, f = lente(P, tubo, soma(c, (0, 0, zf)), (0, 0, 1), (0.098, 0.084, 0.072, 0.060, 0.042, 0.020),
                          (COR["prata"], COR["escuro"], COR["grafite"], COR["mente"], "#2fb6d8", COR["pupila"]),
                          (False, False, False, True, True, True))
    for p in P[n0:]:
        if p.emite:
            # o jogo pinta de vermelho quando ele está ferido
            p.mat = {COR["mente"]: "olho", COR["pupila"]: "pupila"}.get(p.cor, "olho_fundo")
    brilho(P, topo_lente, f, (0, 0, 1), (0.024, 0.026, 0), 0.012)
    # os dois jatos embaixo e atrás, nas naceles com o aro laranja
    for s in (-1, 1):
        lon = 270 + s * 32
        b0 = na(-24, lon, R - 0.02)
        b1 = soma(b0, (s * 0.03, -0.07, -0.10))
        nac = cilindro(b0, b1, 0.048, 0.042, n=16, cor=COR["grafite"], grupo=G, tag=3 if (s > 0 and voa) else None,
                       ancora=soma(b1, (s * 0.04, -0.03, -0.02)))
        P.append(nac)
        P.append(cilindro(soma(b0, vez(menos(b1, b0), 0.35)), soma(b0, vez(menos(b1, b0), 0.45)), 0.052, n=16,
                          cor=COR["laranja"], grupo=G))
        P.append(cilindro(b1, soma(b1, vez(menos(b1, b0), 0.12)), 0.044, 0.038, n=16, cor=COR["prata"], grupo=G))
        if voa:
            p0 = soma(b1, vez(menos(b1, b0), 0.12))
            ps.no("Chamas", "Mente", c)
            P.append(cilindro(p0, soma(p0, vez(menos(b1, b0), 0.7)), 0.032, 0.008, n=12, cor=COR["mente"], emite=True,
                              grupo=G))
            ps.no("Mente")
    ps.volta(ant)
    return P


# ---------------------------------------------------------------- B. quatro hélices


def mente_b(c, doca=False, pulso=True):
    """O corpo alongado (branco em cima, grafite embaixo), o olho numa bola de cardã debaixo do nariz e quatro hélices
    em dutos nos braços. Na doca os braços se dobram e os dutos ficam de pé junto do corpo."""
    P = []
    voa = not doca
    # o corpo: seções de frente para trás (z, meia-largura, alto, fundo)
    secoes = [(-0.24, 0.07, 0.045, 0.035), (-0.18, 0.12, 0.080, 0.060), (-0.06, 0.145, 0.098, 0.072),
              (0.07, 0.14, 0.094, 0.068), (0.16, 0.115, 0.074, 0.055), (0.21, 0.07, 0.046, 0.034)]

    def sec(z, w, ht, hb, de, ate, n=10):
        pts = []
        for j in range(n + 1):
            a = math.radians(de + (ate - de) * j / n)
            ca, sa = math.cos(a), math.sin(a)
            # superelipse: quinas cheias
            x = w * (abs(ca) ** 0.6) * (1 if ca >= 0 else -1)
            h = ht if sa >= 0 else hb
            y = h * (abs(sa) ** 0.6) * (1 if sa >= 0 else -1)
            pts.append(soma(c, (x, y, z)))
        return pts
    cima = Peca(loft([sec(z, w, ht, hb, 0, 180) for z, w, ht, hb in secoes]), COR["casco"], grupo=G,
                tag=1 if voa else None, ancora=soma(c, (-0.10, 0.12, -0.04)))
    baixo = Peca(loft([sec(z, w, ht, hb, 180, 360) for z, w, ht, hb in secoes]), COR["grafite"], grupo=G)
    P += [cima, baixo]
    # a espinha de cima com a faixa da mente (o pulso) e os sulcos das chapas
    esp = bloco(soma(c, (0, 0.097, -0.15)), soma(c, (0, 0.097, 0.10)), (0, 0, 1), UP, 0.008, 0.035, ch=0.004,
                cor=COR["grafite"], grupo=G)
    cola(P, esp, cima, UP)
    luz = pulso and voa
    cola(P, bloco(soma(c, (0, 0.106, -0.13)), soma(c, (0, 0.106, 0.08)), (0, 0, 1), UP, 0.002, 0.012,
                  cor=COR["mente"] if luz else COR["escuro"], emite=luz, grupo=G, tag=6 if voa else None,
                  ancora=soma(c, (0.0, 0.13, -0.02))), esp, UP, False)
    for s in (-1, 1):
        for z0, z1 in ((-0.17, -0.06), (0.0, 0.14)):
            sulco(P, cima, COR["casco"], soma(c, (s * 0.10, 0.068, z0)), soma(c, (s * 0.10, 0.068, z1)),
                  norm((s * 0.6, 0.8, 0)), (0, 1, 0), larg=0.008)
        parafuso(P, cima, soma(c, (s * 0.07, 0.088, 0.12)), norm((s * 0.4, 0.9, 0.2)), r=0.007, cor=COR["prata"])
    # as luzes de navegação atrás e a grade da traseira
    for s in (-1, 1):
        P.append(esfera(soma(c, (s * 0.06, 0.02, -0.235)), 0.012, n=8, m=4, cor=COR["laranja"], emite=True, grupo=G))
    gr = bloco(soma(c, (0, -0.005, -0.24)), soma(c, (0, -0.005, -0.255)), (0, 0, -1), UP, 0.025, 0.05, ch=0.008,
               cor=COR["escuro"], grupo=G)
    P.append(gr)
    # o olho na bola de cardã debaixo do nariz
    olho_c = soma(c, (0, -0.055, 0.175))
    for s in (-1, 1):
        P.append(bloco(soma(c, (s * 0.085, -0.02, 0.17)), soma(c, (s * 0.085, -0.085, 0.175)), UP, (0, 0, 1), 0.03,
                       0.008, ch=0.004, cor=COR["grafite"], grupo=G))
        P.append(cilindro(soma(olho_c, (s * 0.077, 0, 0)), soma(olho_c, (s * 0.092, 0, 0)), 0.022, n=12,
                          cor=COR["laranja"], grupo=G))
    bola = esfera(olho_c, 0.072, n=24, m=12, cor=COR["casco"], grupo=G, tag=2 if voa else None,
                  ancora=soma(olho_c, (0.0, -0.09, 0.03)))
    P.append(bola)
    aro = cilindro(soma(olho_c, (0, 0, 0.045)), soma(olho_c, (0, 0, 0.078)), 0.056, n=24, cor=COR["grafite"], grupo=G)
    P.append(aro)
    topo_lente, f = lente(P, aro, soma(olho_c, (0, 0, 0.078)), (0, 0, 1), (0.052, 0.044, 0.034, 0.016),
                          (COR["prata"], COR["mente"], "#2fb6d8", COR["pupila"]), (False, True, True, True))
    brilho(P, topo_lente, f, (0, 0, 1), (0.015, 0.016, 0), 0.008)
    # o escâner na barriga
    q = soma(c, (0, -0.07, -0.04))
    esc = cilindro(q, soma(q, (0, -0.018, 0)), 0.05, n=20, cor=COR["escuro"], grupo=G, tag=4 if voa else None,
                   ancora=soma(q, (0.06, -0.03, 0)))
    P.append(esc)
    lente(P, esc, soma(q, (0, -0.018, 0)), (0, -1, 0), (0.04, 0.026), (COR["prata"], COR["mente"]), (False, True))
    # os quatro braços e os dutos
    for sx in (-1, 1):
        for sz in (-1, 1):
            raiz = soma(c, (sx * 0.12, 0.01, sz * 0.09 - 0.02))
            if voa:
                ctr = soma(c, (sx * 0.31, 0.03, sz * 0.25 - 0.02))
                eixo = UP
            else:
                ctr = soma(c, (sx * (0.165 + (0.03 if sz > 0 else 0.0)), 0.0, sz * 0.10 - 0.02))
                eixo = (sx, 0.0, 0.0)
            braco = bloco(raiz, ctr, menos(ctr, raiz), UP, 0.02, 0.026, 0.014, 0.018, ch=0.006, cor=COR["grafite"],
                          grupo=G)
            P.append(braco)
            dut = toro(ctr, eixo, 0.112, 0.014, 0.034, gomos=28, ch=0.006, cor=COR["casco"], grupo=G)
            if sx > 0 and sz > 0 and voa:
                dut[7].tag, dut[7].ancora = 3, soma(ctr, (0.13, 0.05, 0.06))
            P += dut
            e = norm(eixo)
            P += toro(soma(ctr, vez(e, 0.036)), eixo, 0.112, 0.016, 0.004, gomos=28, cor=COR["laranja"], grupo=G)
            # a hélice: o disco do giro, as duas pás, o cubo
            disco = cilindro(soma(ctr, vez(e, -0.004)), soma(ctr, vez(e, 0.004)), 0.094, n=28, cor="#4a5058", grupo=G)
            P.append(disco)
            _, uu, vv = ps.base_de(e)
            for ang in (20.0, 200.0):
                a = math.radians(ang + (30 if sz > 0 else 0))
                dirp = soma(vez(uu, math.cos(a)), vez(vv, math.sin(a)))
                cola(P, viga(soma(ctr, vez(e, 0.006)), soma(soma(ctr, vez(e, 0.006)), vez(dirp, 0.09)), e, 0.003, 0.012,
                             cor=COR["escuro"], grupo=G), disco, e, False)
            cola(P, cilindro(soma(ctr, vez(e, 0.004)), soma(ctr, vez(e, 0.016)), 0.018, n=12, cor=COR["prata"], grupo=G),
                 disco, e, False)
            # o motor embaixo do duto
            P.append(cilindro(soma(ctr, vez(e, -0.004)), soma(ctr, vez(e, -0.045)), 0.026, n=12, cor=COR["grafite"],
                              grupo=G))
    return P


# ---------------------------------------------------------------- C. olho no anel

R_ANEL = 0.25


def mente_c(c, doca=False, pulso=True):
    """A esfera do olho presa por dois pinos dentro de um anel branco que gira; quatro dutos pequenos nas diagonais do
    anel dão o voo. O lado de dentro do anel é a faixa do pulso."""
    P = []
    voa = not doca
    if doca:
        c = soma(c, (0.0, 0.0, 0.11))  # o anel senta na frente do encaixe
    Ra = R_ANEL
    Z3 = (0.0, 0.0, 1.0)
    # o anel em gomos: branco, com quatro marcas laranja e os sulcos
    gomos = toro(c, Z3, Ra, 0.034, 0.052, gomos=48, ch=0.012, cor=COR["casco"], grupo=G)
    for k, gm in enumerate(gomos):
        if k % 12 in (5, 6):
            gm.cor = COR["laranja"]
    gomos[30].tag, gomos[30].ancora = (1 if voa else None), soma(c, (-Ra - 0.06, 0.12, 0.0))
    P += gomos
    for k in range(4):
        a = math.radians(90 * k)
        rad = (math.cos(a), math.sin(a), 0.0)
        for zz in (-0.053, 0.053):
            nm = (0, 0, 1 if zz > 0 else -1)
            p0 = soma(c, (rad[0] * (Ra - 0.03), rad[1] * (Ra - 0.03), zz))
            p1 = soma(c, (rad[0] * (Ra + 0.03), rad[1] * (Ra + 0.03), zz))
            g = gomos[(12 * k) % 48]
            cola(P, viga(p0, p1, nm, 0.002, 0.005, cor=ps.tom(COR["casco"], 0.42), grupo=G), g, nm, False)
    # a faixa do pulso no lado de dentro do anel
    luz = pulso and voa
    for k, gm in enumerate(toro(c, Z3, Ra - 0.037, 0.003, 0.022, gomos=48, cor=COR["mente"] if luz else COR["escuro"],
                                emite=luz, grupo=G)):
        a = 2 * math.pi * (k + 0.5) / 48
        gm.sobre, gm.fora = gomos[k], (-math.cos(a), -math.sin(a), 0.0)
        if k == 40 and voa:
            gm.tag, gm.ancora = 6, soma(c, (0.12, -0.20, 0.0))
        P.append(gm)
    # a esfera do olho: branca em cima, grafite embaixo, com o sulco do meio
    Ro = 0.15
    cima = esfera(c, Ro, 0.0, 90.0, n=32, m=8, cor=COR["casco"], grupo=G)
    baixo = esfera(c, Ro, -90.0, 0.0, n=32, m=8, cor=COR["grafite"], grupo=G)
    P += [cima, baixo]
    for k in range(32):
        l0, l1 = 360.0 * k / 32, 360.0 * (k + 1) / 32
        sulco(P, cima, COR["casco"], soma(c, vez(unit(38, l0), Ro)), soma(c, vez(unit(38, l1), Ro)),
              unit(38, (l0 + l1) / 2), (0, 1, 0), larg=0.008)
    # os pinos e os cubos laranja por fora do anel
    for s in (-1, 1):
        pino = cilindro(soma(c, (s * (Ro - 0.01), 0, 0)), soma(c, (s * (Ra - 0.03), 0, 0)), 0.026, n=14, cor=COR["prata"],
                        grupo=G)
        P.append(pino)
        P.append(cilindro(soma(c, (s * (Ro - 0.005), 0, 0)), soma(c, (s * (Ro + 0.02), 0, 0)), 0.042, n=16,
                          cor=COR["grafite"], grupo=G))
        f = soma(c, (s * (Ra + 0.034), 0, 0))
        cubo = cilindro(f, soma(f, (s * 0.014, 0, 0)), 0.046, n=18, cor=COR["laranja"], grupo=G)
        P.append(cubo)
        cola(P, cilindro(soma(f, (s * 0.014, 0, 0)), soma(f, (s * 0.020, 0, 0)), 0.02, n=12, cor=COR["grafite"], grupo=G),
             cubo, (s, 0, 0), False)
    # o olho grande na frente da esfera
    zf = Ro + 0.012
    aro = cilindro(soma(c, (0, 0, Ro - 0.05)), soma(c, (0, 0, zf)), 0.095, n=28, cor=COR["grafite"], grupo=G,
                   tag=2 if voa else None, ancora=soma(c, (0.0, -0.11, zf)))
    P.append(aro)
    topo_lente, f = lente(P, aro, soma(c, (0, 0, zf)), (0, 0, 1), (0.090, 0.078, 0.066, 0.046, 0.022),
                          (COR["prata"], COR["escuro"], COR["mente"], "#2fb6d8", COR["pupila"]),
                          (False, False, True, True, True))
    brilho(P, topo_lente, f, (0, 0, 1), (0.024, 0.026, 0), 0.012)
    # atrás da esfera: a tampa com a grade e o escâner embaixo
    tampa = cilindro(soma(c, (0, 0, -Ro + 0.03)), soma(c, (0, 0, -Ro - 0.012)), 0.08, n=24, cor=COR["grafite"], grupo=G)
    P.append(tampa)
    for k in range(4):
        y = -0.045 + 0.03 * k
        cola(P, bloco(soma(c, (-0.06, y, -Ro - 0.013)), soma(c, (0.06, y, -Ro - 0.013)), (1, 0, 0), (0, 0, -1), 0.002,
                      0.007, cor=COR["escuro"], grupo=G), tampa, (0, 0, -1), False)
    q = soma(c, (0, -Ro + 0.01, 0.03))
    esc = cilindro(q, soma(q, (0, -0.02, 0)), 0.045, n=20, cor=COR["escuro"], grupo=G, tag=4 if voa else None,
                   ancora=soma(q, (0.0, -0.05, 0.04)))
    P.append(esc)
    lente(P, esc, soma(q, (0, -0.02, 0)), (0, -1, 0), (0.036, 0.022), (COR["prata"], COR["mente"]), (False, True))
    # os quatro dutos nas diagonais do anel, de boca para baixo
    for k in range(4):
        a = math.radians(45 + 90 * k)
        rad = (math.cos(a), math.sin(a), 0.0)
        raiz = soma(c, vez(rad, Ra + 0.03))
        ctr = soma(c, vez(rad, Ra + 0.10))
        P.append(bloco(raiz, ctr, rad, (0, 0, 1), 0.03, 0.016, 0.03, 0.012, ch=0.006, cor=COR["grafite"], grupo=G))
        dut = toro(ctr, UP, 0.058, 0.01, 0.026, gomos=20, ch=0.004, cor=COR["casco"], grupo=G)
        if k == 3 and voa:
            dut[0].tag, dut[0].ancora = 3, soma(ctr, (0.08, -0.04, 0.0))
        P += dut
        P += toro(soma(ctr, (0, 0.027, 0)), UP, 0.058, 0.011, 0.003, gomos=20, cor=COR["laranja"], grupo=G)
        disco = cilindro(soma(ctr, (0, -0.004, 0)), soma(ctr, (0, 0.004, 0)), 0.047, n=20, cor="#4a5058", grupo=G)
        P.append(disco)
        cola(P, cilindro(soma(ctr, (0, 0.004, 0)), soma(ctr, (0, 0.012, 0)), 0.012, n=10, cor=COR["prata"], grupo=G),
             disco, UP, False)
        if voa:
            P.append(cilindro(soma(ctr, (0, -0.03, 0)), soma(ctr, (0, -0.07, 0)), 0.034, 0.012, n=16, cor="#9fefff",
                              emite=True, grupo=G, vies=-0.5))
    # a antena no alto do anel
    q = soma(c, (0, Ra + 0.034, -0.02))
    P.append(cilindro(q, soma(q, (0, 0.07, -0.02)), 0.009, n=8, cor=COR["grafite"], grupo=G, tag=5 if voa else None,
                      ancora=soma(q, (-0.05, 0.08, 0))))
    P.append(esfera(soma(q, (0, 0.075, -0.021)), 0.014, n=10, m=5, cor=COR["laranja"], emite=True, grupo=G))
    return P


CAMINHOS = {"a": mente_a, "b": mente_b, "c": mente_c}

# os números de cada caminho (na frente e de lado) e para onde eles saem
TAGS = {"frente": {2, 3, 4}, "direita": {1, 5, 6}}
DESLOCA = {"a": {("frente", 3): (-10, 0), ("direita", 1): (0, 0)},
           "b": {("frente", 3): (0, -10), ("frente", 4): (-34, 0), ("frente", 2): (26, 8), ("direita", 6): (12, -6),
                 ("direita", 1): (-44, 6)},
           "c": {("frente", 3): (0, 0), ("frente", 2): (40, -30), ("direita", 1): (0, 0)}}


def peito(mente):
    """O peito da sonda de perto, com a mente encaixada: as peças da sonda perto do encaixe."""
    tudo = r.sonda(set(), mente=mente)
    return [p for p in tudo if all(abs(q[0]) <= 0.60 and 1.10 <= q[1] <= 2.30 for q in p.pts)]


def main():
    os.makedirs(SAIDA, exist_ok=True)
    for f in os.listdir(SAIDA):
        if f.endswith(".svg"):
            os.remove(os.path.join(SAIDA, f))
    D = 300.0
    tam = {}
    for k, fn in CAMINHOS.items():
        P = fn((0, 0, 0))
        ps.TAGS_EM.clear()
        ps.TAGS_EM.update(TAGS)
        ps.DESLOCA.clear()
        ps.DESLOCA.update(DESLOCA[k])
        for v in ("frente", "direita", "topo", "costas"):
            svg, t = ps.desenhar(P, v, D, margem=0.12, chao=False, tags=v in TAGS)
            nome = "%s_%s" % (k, v)
            with open(os.path.join(SAIDA, nome + ".svg"), "w") as arq:
                arq.write(svg)
            tam[nome] = t
        ps.TAGS_EM.clear()
        svg, t = ps.desenhar(peito(fn), "frente", 190.0, margem=0.06, chao=False, tags=False)
        with open(os.path.join(SAIDA, "%s_peito.svg" % k), "w") as arq:
            arq.write(svg)
        tam["%s_peito" % k] = t
        larg = max(q[0] for p in P for q in p.pts) - min(q[0] for p in P for q in p.pts)
        comp = max(q[2] for p in P for q in p.pts) - min(q[2] for p in P for q in p.pts)
        alto = max(q[1] for p in P for q in p.pts) - min(q[1] for p in P for q in p.pts)
        tam["%s_medidas" % k] = (larg, comp, alto)
    with open(os.path.join(SAIDA, "medidas.txt"), "w") as arq:
        for k, v in tam.items():
            if k.endswith("_medidas"):
                arq.write("%s largura %.2f comprimento %.2f altura %.2f\n" % (k, v[0], v[1], v[2]))
            else:
                arq.write("%s %.0f %.0f\n" % (k, v[0], v[1]))
    print("MENTE", SAIDA)


if __name__ == "__main__":
    main()
