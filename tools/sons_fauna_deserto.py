#!/usr/bin/env python3
"""Os sons da fauna do deserto (relatório §318, a lista nova dele), feitos por código com as ferramentas da
`sons_etapa4.py`. O susto de cada bando (`fauna_<id>`, tocado pela `Fauna` no meio dele) e os do comportamento
(tocados pela espécie):

- `fauna_monolito_roda`: as seis placas de pedra batendo uma na outra ao fechar, o miolo acendendo (o zumbido que
  sobe) e a roda rolando na areia; `fauna_monolito_roda_abre`: as placas soltando, devagar, e os roletes descendo;
  `fauna_monolito_roda_bate`: a batida surda no chão e o pulso grave de quem escuta a vibração.
- `fauna_prisma_solar`: o vidro da vela fechando (dois estalos de vidro, um de cada metade, e o tinido que fica) e
  a areia engolindo o tripé; `fauna_prisma_solar_sai`: a areia escorrendo e o vidro abrindo.
- `fauna_tripode_pistao`: os estalos de um bando inteiro e o sopro dos pistões;
  `fauna_tripode_pistao_estalo`: o estalo seco de metal da trava, antes de cada salto.
- `fauna_fita_sismica`: o ronco do chão que cresce e o zumbido da membrana de energia, quando a fita sai da areia;
  `fauna_fita_sismica_mergulho`: o baque das lajes e a chuva de areia da volta.

Grava em assets/sons/ (WAV mono, 16 bits, 44,1 kHz).

    python3 tools/sons_fauna_deserto.py [parte do nome]
"""
import math
import random
import sys

from sons_etapa4 import TAXA, TAU, gravar, passa_alta, passa_baixa, ping, ressoa, ruido, saturar, vazio


def por(dest, fonte, quando, ganho=1.0):
    """Soma `fonte` em `dest` a partir de `quando` segundos (o que passa do fim se perde)."""
    i0 = int(quando * TAXA)
    n = len(dest)
    for i, a in enumerate(fonte):
        k = i0 + i
        if 0 <= k < n:
            dest[k] += a * ganho


def sopro(dur, rnd, forma):
    """Um ruído de `dur` s com o envelope `forma(0..1)`."""
    n = int(dur * TAXA)
    return [a * forma(i / n) for i, a in enumerate(ruido(n, rnd))]


def tom(f0, f1, dur, forma, mod=0.0, prof=0.0, harm=()):
    """Um tom que vai de f0 a f1, com vibrato (`mod` Hz, `prof` da frequência) e harmônicos [(múltiplo, ganho)]."""
    n = int(dur * TAXA)
    fase = 0.0
    out = []
    for i in range(n):
        t = i / n
        f = f0 + (f1 - f0) * t
        fase += TAU * f * (1.0 + prof * math.sin(TAU * mod * i / TAXA)) / TAXA
        a = math.sin(fase)
        for m, g in harm:
            a += g * math.sin(fase * m)
        out.append(a * forma(t))
    return out


def clique(rnd, f, decai=0.004, dur=0.03, chiado=0.5):
    """O estalo da quitina: um ping curto em `f` e um grão de ruído."""
    s = ping(f, dur, decai)
    k = int(0.004 * TAXA)
    grao = passa_alta([a * math.exp(-i / (0.0012 * TAXA)) for i, a in enumerate(ruido(k, rnd))], 1500.0)
    for i, a in enumerate(grao):
        s[i] += a * chiado
    return s


def fim_suave(s, dur=0.03):
    k = int(dur * TAXA)
    for i in range(k):
        s[-1 - i] *= i / k
    return s


# ---------------------------------------------------------------- o monólito-roda

def _pedra(rnd, f=1.0, peso=1.0):
    """Uma placa de pedra batendo na outra: o estalo curto, o corpo grave e o grão."""
    n = int(0.16 * TAXA)
    s = [0.0] * n
    por(s, clique(rnd, 760.0 * f, 0.009, 0.06, 0.8), 0.0, 0.9)
    por(s, ping(214.0 * f, 0.14, 0.03), 0.0, 0.8 * peso)
    por(s, ping(331.0 * f, 0.1, 0.018), 0.0, 0.4)
    por(s, passa_baixa(sopro(0.07, rnd, lambda u: (1.0 - u) ** 2), 900.0), 0.0, 0.5 * peso)
    return s


def fauna_monolito_roda():
    rnd = random.Random(4101)
    s = vazio(1.7)
    # as seis placas fechando em volta do anel: cada vez mais juntas
    t = 0.0
    for k in range(6):
        por(s, _pedra(rnd, 0.9 + 0.045 * k), t, 0.95)
        t += 0.058 - 0.006 * k
    # o miolo acende: o zumbido que sobe
    por(s, tom(140.0, 290.0, 0.5, lambda u: math.sin(math.pi * u) ** 0.7 * (0.4 + 0.6 * u), 23.0, 0.02,
               ((2.0, 0.35), (3.0, 0.18))), 0.2, 0.3)
    # a roda rolando: o ronco grave com o tranco de cada placa que passa
    rolar = sopro(1.2, rnd, lambda u: math.sin(math.pi * u) ** 0.6 * (0.7 + 0.3 * math.sin(TAU * 9.0 * u * (1.0 + 0.7 * u))))
    por(s, passa_baixa(rolar, 210.0), 0.42, 1.7)
    por(s, ressoa(sopro(1.1, rnd, lambda u: (1.0 - u) ** 1.5), 1500.0, 1.2), 0.45, 0.1)
    return fim_suave(s)


def fauna_monolito_roda_abre():
    rnd = random.Random(4102)
    s = vazio(1.0)
    t = 0.02
    for k in range(6):
        por(s, _pedra(rnd, 1.25 - 0.06 * k, 0.6), t, 0.55 - 0.04 * k)
        t += 0.085 + 0.02 * k
    # os três roletes descendo: três tiques
    for k, t0 in enumerate((0.72, 0.79, 0.86)):
        por(s, clique(rnd, 1900.0 + 150.0 * k, 0.004, 0.02, 0.5), t0, 0.4)
    por(s, passa_baixa(sopro(0.6, rnd, lambda u: math.sin(math.pi * u) ** 2), 500.0), 0.1, 0.2)
    return fim_suave(s)


def fauna_monolito_roda_bate():
    rnd = random.Random(4103)
    s = vazio(1.3)
    # a batida surda da roda no chão
    n = int(0.35 * TAXA)
    fase = 0.0
    baque = []
    for i in range(n):
        fase += TAU * (92.0 - 40.0 * i / n) / TAXA
        baque.append(math.sin(fase) * math.exp(-i / (0.08 * TAXA)))
    por(s, baque, 0.0, 1.0)
    por(s, passa_baixa(sopro(0.12, rnd, lambda u: (1.0 - u) ** 2), 600.0), 0.0, 0.5)
    # o pulso de quem escuta: seis batidas graves que correm em volta do anel
    for k in range(6):
        por(s, ping(118.0 + 9.0 * k, 0.16, 0.05), 0.2 + 0.13 * k, 0.32 - 0.03 * k)
    return fim_suave(s, 0.1)


# ---------------------------------------------------------------- o prisma-solar

def _vidro(rnd, f=1.0):
    """O estalo do vidro vulcânico: três parciais que não se afinam e o grão."""
    n = int(0.5 * TAXA)
    s = [0.0] * n
    por(s, clique(rnd, 3900.0 * f, 0.002, 0.012, 0.8), 0.0, 0.9)
    for m, g, dec in ((1.0, 1.0, 0.11), (2.71, 0.55, 0.07), (4.37, 0.3, 0.04), (6.1, 0.15, 0.025)):
        por(s, ping(1480.0 * f * m, 0.45, dec), 0.0, g * 0.5)
    return s


def fauna_prisma_solar():
    rnd = random.Random(4104)
    s = vazio(1.5)
    # as duas metades da vela fechando, uma logo depois da outra, e as do resto do bando
    for t, f, g in ((0.0, 1.0, 1.0), (0.05, 1.12, 0.85), (0.16, 0.9, 0.5), (0.24, 1.22, 0.45), (0.33, 1.05, 0.35)):
        por(s, _vidro(rnd, f), t, g)
    # a areia engolindo: o chiado que desce
    chia = sopro(0.9, rnd, lambda u: math.sin(math.pi * min(1.0, u * 3.0)) * (1.0 - u) ** 1.2)
    por(s, passa_baixa(passa_alta(chia, 600.0), 3000.0), 0.3, 0.8)
    por(s, ressoa(sopro(0.8, rnd, lambda u: (1.0 - u) ** 2), 1100.0, 1.5), 0.35, 0.3)
    return fim_suave(s)


def fauna_prisma_solar_sai():
    rnd = random.Random(4105)
    s = vazio(1.2)
    # a areia escorrendo: grãos finos que rareiam
    por(s, passa_baixa(passa_alta(sopro(0.8, rnd, lambda u: math.sin(math.pi * min(1.0, u * 2.5)) * (1.0 - u) ** 1.3), 900.0), 4200.0), 0.0, 0.8)
    # o vidro abrindo: dois tinidos baixos
    por(s, _vidro(rnd, 0.8), 0.6, 0.3)
    por(s, _vidro(rnd, 0.92), 0.68, 0.25)
    return fim_suave(s)


# ---------------------------------------------------------------- o trípode-pistão

def _estalo(rnd, f=1.0):
    """O estalo seco de metal da trava: a batida dura, dois parciais de chapa curtos e o repique."""
    n = int(0.12 * TAXA)
    s = [0.0] * n
    por(s, clique(rnd, 3400.0 * f, 0.0015, 0.012, 1.0), 0.0, 1.0)
    por(s, ping(2230.0 * f, 0.05, 0.007), 0.0005, 0.75)
    por(s, ping(1310.0 * f, 0.06, 0.011), 0.001, 0.6)
    por(s, ping(5270.0 * f, 0.03, 0.004), 0.0, 0.35)
    por(s, ping(640.0 * f, 0.05, 0.008), 0.001, 0.4)
    # o repique da trava: um segundo estalinho, mais fraco
    por(s, clique(rnd, 2700.0 * f, 0.0012, 0.01, 0.6), 0.024, 0.3)
    return s


def fauna_tripode_pistao_estalo():
    rnd = random.Random(4106)
    return fim_suave(_estalo(rnd), 0.01)


def fauna_tripode_pistao():
    rnd = random.Random(4107)
    s = vazio(1.3)
    # os estalos do bando, um atrás do outro
    for t in (0.0, 0.07, 0.16, 0.2, 0.31, 0.4, 0.52):
        por(s, _estalo(rnd, rnd.uniform(0.88, 1.15)), t + rnd.uniform(0.0, 0.015), rnd.uniform(0.6, 1.0))
    # os pistões disparando: sopros curtos de ar, cada um mais agudo no fim
    for t in (0.1, 0.24, 0.36, 0.58):
        sp = sopro(0.22, rnd, lambda u: math.sin(math.pi * u ** 0.5) ** 1.5)
        por(s, ressoa(passa_alta(sp, 500.0), rnd.uniform(1500.0, 2300.0), 1.6), t, 0.55)
    return fim_suave(s)


# ---------------------------------------------------------------- a fita-sísmica

def fauna_fita_sismica():
    rnd = random.Random(4108)
    s = vazio(3.8)
    # o ronco do chão: o grave que cresce, com o tremor das lajes passando
    n = int(3.4 * TAXA)
    fase = 0.0
    ronco = []
    for i in range(n):
        u = i / n
        fase += TAU * (38.0 + 22.0 * u) / TAXA
        treme = 0.7 + 0.3 * math.sin(TAU * (3.0 + 5.0 * u) * i / TAXA)
        ronco.append((math.sin(fase) + 0.5 * math.sin(fase * 2.0) + 0.25 * math.sin(fase * 3.01)) * treme *
                     math.sin(math.pi * u) ** 0.7)
    por(s, ronco, 0.0, 0.9)
    por(s, passa_baixa(sopro(3.2, rnd, lambda u: math.sin(math.pi * u) ** 0.6), 170.0), 0.0, 1.4)
    # a membrana de energia: o zumbido elétrico que sobe e fica
    harm = ((2.0, 0.6), (3.0, 0.45), (4.0, 0.3), (5.0, 0.2), (7.0, 0.1))
    por(s, saturar(tom(92.0, 138.0, 2.6, lambda t: math.sin(math.pi * t) ** 0.9, 31.0, 0.012, harm), 1.6), 0.6, 0.22)
    por(s, tom(552.0, 828.0, 2.2, lambda t: math.sin(math.pi * t) ** 1.6, 7.0, 0.01, ((2.0, 0.2),)), 0.9, 0.07)
    # a areia escorrendo das lajes
    por(s, passa_baixa(passa_alta(sopro(3.3, rnd, lambda u: math.sin(math.pi * u) ** 0.6), 300.0), 2400.0), 0.2, 0.2)
    return fim_suave(passa_baixa(s, 5000.0), 0.3)


def fauna_fita_sismica_mergulho():
    rnd = random.Random(4109)
    s = vazio(2.8)
    # o baque da primeira laje na areia e os das que vêm atrás
    for k in range(5):
        n = int(0.5 * TAXA)
        fase = 0.0
        baque = []
        for i in range(n):
            fase += TAU * (70.0 - 30.0 * i / n + 4.0 * k) / TAXA
            baque.append(math.sin(fase) * math.exp(-i / (0.13 * TAXA)))
        por(s, baque, 0.24 * k, 1.0 - 0.16 * k)
        por(s, passa_baixa(sopro(0.4, rnd, lambda u: (1.0 - u) ** 2), 420.0), 0.24 * k, 1.0 - 0.17 * k)
    # a onda de areia e a chuva dela caindo depois
    por(s, passa_baixa(passa_alta(sopro(1.8, rnd, lambda u: math.sin(math.pi * min(1.0, u * 4.0)) * (1.0 - u) ** 1.6), 250.0), 2800.0), 0.05, 0.8)
    por(s, passa_alta(sopro(2.0, rnd, lambda u: math.sin(math.pi * u) ** 1.2 * (0.6 + 0.4 * rnd.random())), 2600.0), 0.7, 0.1)
    return fim_suave(s, 0.3)


SONS = [fauna_monolito_roda, fauna_monolito_roda_abre, fauna_monolito_roda_bate, fauna_prisma_solar,
        fauna_prisma_solar_sai, fauna_tripode_pistao, fauna_tripode_pistao_estalo, fauna_fita_sismica,
        fauna_fita_sismica_mergulho]


def main():
    filtro = sys.argv[1] if len(sys.argv) > 1 else ""
    for f in SONS:
        if filtro in f.__name__:
            gravar(f.__name__, f())


if __name__ == "__main__":
    main()
