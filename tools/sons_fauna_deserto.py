#!/usr/bin/env python3
"""Os sons da fauna do deserto (relatório §310), feitos por código com as ferramentas da `sons_etapa4.py`. O susto
de cada bando (`fauna_<id>`, tocado pela `Fauna` no meio dele) e os do comportamento (tocados pela espécie):

- `fauna_tatu_pedra`: o grunhido curto, os quatro gomos batendo um no outro ao fechar e a bola rolando na areia;
  `fauna_tatu_pedra_abre`: os gomos soltando, devagar; `fauna_tatu_pedra_fareja`: três fungadas no chão.
- `fauna_escorpiao_vela`: o chocalho das varetas da vela e a areia sendo cavada;
  `fauna_escorpiao_vela_sai`: a areia escorrendo de quem sai da toca.
- `fauna_gafanhoto_mola`: os estalos de um bando inteiro e o zumbido dos élitros;
  `fauna_gafanhoto_mola_estalo`: o estalo seco antes de cada salto.
- `fauna_arraia_dunas`: o chamado grave e lento do gigante ao sair da areia;
  `fauna_arraia_dunas_mergulho`: o baque e a chuva de areia da volta.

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


# ---------------------------------------------------------------- o tatu-pedra

def fauna_tatu_pedra():
    rnd = random.Random(3091)
    s = vazio(1.5)
    # o grunhido de alarme: dois tons graves e ásperos
    por(s, saturar(tom(230.0, 150.0, 0.1, lambda t: math.sin(math.pi * t) ** 0.6, 31.0, 0.1, ((2.0, 0.4), (3.0, 0.2))), 2.0), 0.0, 0.5)
    por(s, saturar(tom(280.0, 170.0, 0.09, lambda t: math.sin(math.pi * t) ** 0.6, 37.0, 0.12, ((2.0, 0.4),)), 2.0), 0.11, 0.45)
    # os quatro gomos batendo ao fechar: cada vez mais agudos e juntos
    t = 0.24
    for k in range(4):
        por(s, clique(rnd, 620.0 + 170.0 * k, 0.012, 0.07, 0.6), t, 0.9)
        por(s, ping(210.0 + 30.0 * k, 0.08, 0.02), t, 0.6)
        t += 0.062 - 0.008 * k
    # a bola rolando: o ronco grave com os trancos de cada volta
    rolar = sopro(1.05, rnd, lambda u: math.sin(math.pi * u) ** 0.7 * (0.75 + 0.25 * math.sin(TAU * 7.0 * u * (1.0 + 0.6 * u))))
    por(s, passa_baixa(rolar, 240.0), 0.42, 1.6)
    por(s, ressoa(sopro(1.0, rnd, lambda u: (1.0 - u) ** 1.5), 1900.0, 1.2), 0.45, 0.12)
    return fim_suave(s)


def fauna_tatu_pedra_abre():
    rnd = random.Random(3092)
    s = vazio(0.75)
    t = 0.02
    for k in range(4):
        por(s, clique(rnd, 1050.0 - 150.0 * k, 0.01, 0.06, 0.4), t, 0.7 - 0.08 * k)
        por(s, ping(300.0 - 28.0 * k, 0.07, 0.02), t, 0.4)
        t += 0.11 + 0.03 * k
    por(s, passa_baixa(sopro(0.5, rnd, lambda u: math.sin(math.pi * u) ** 2), 500.0), 0.1, 0.25)
    return fim_suave(s)


def fauna_tatu_pedra_fareja():
    rnd = random.Random(3093)
    s = vazio(0.8)
    for k, t in enumerate((0.0, 0.17, 0.33)):
        f = ressoa(sopro(0.11, rnd, lambda u: math.sin(math.pi * u) ** 1.5), 950.0 + 140.0 * k, 2.2)
        por(s, f, t, 0.8)
    # o resfolego no fim
    por(s, passa_baixa(sopro(0.22, rnd, lambda u: math.sin(math.pi * u) ** 0.8 * (0.6 + 0.4 * math.sin(TAU * 9.0 * u))), 700.0), 0.5, 0.8)
    return fim_suave(s)


# ---------------------------------------------------------------- o escorpião-vela

def fauna_escorpiao_vela():
    rnd = random.Random(3094)
    s = vazio(1.3)
    # o chocalho das varetas: estalinhos secos que aceleram e sobem
    t = 0.0
    passo = 0.034
    k = 0
    while t < 0.5:
        por(s, clique(rnd, 2400.0 + 2600.0 * t + rnd.uniform(-200.0, 200.0), 0.0025, 0.014, 0.7), t,
            (0.45 + 0.5 * math.sin(math.pi * t / 0.5)) * rnd.uniform(0.7, 1.0))
        t += passo * rnd.uniform(0.85, 1.15)
        passo = max(0.014, passo * 0.95)
        k += 1
    # o silvo curto por cima
    por(s, ressoa(sopro(0.4, rnd, lambda u: math.sin(math.pi * u) ** 1.2), 5200.0, 3.0), 0.05, 0.5)
    # cavando: três raspadas de areia, cada vez mais abafadas
    for i, t0 in enumerate((0.5, 0.72, 0.93)):
        r = sopro(0.2, rnd, lambda u: math.sin(math.pi * u) ** 0.7 * (1.0 - 0.5 * u))
        por(s, passa_baixa(passa_alta(r, 500.0), 3200.0 - 800.0 * i), t0, 0.75 - 0.18 * i)
    return fim_suave(s)


def fauna_escorpiao_vela_sai():
    rnd = random.Random(3095)
    s = vazio(0.9)
    # a areia escorrendo: grãos finos que rareiam
    por(s, passa_baixa(passa_alta(sopro(0.8, rnd, lambda u: math.sin(math.pi * min(1.0, u * 2.5)) * (1.0 - u) ** 1.3), 900.0), 4200.0), 0.0, 0.8)
    for t in (0.12, 0.2, 0.31, 0.47):
        por(s, clique(rnd, rnd.uniform(2600.0, 3800.0), 0.003, 0.014, 0.5), t, 0.35)
    return fim_suave(s)


# ---------------------------------------------------------------- o gafanhoto-mola

def _estalo(rnd, f=1.0):
    """O estalo seco da mola: a batida dura, o corpo oco curto e nada de cauda."""
    n = int(0.09 * TAXA)
    s = [0.0] * n
    por(s, clique(rnd, 3100.0 * f, 0.0016, 0.012, 1.0), 0.0, 1.0)
    por(s, ping(1750.0 * f, 0.03, 0.004), 0.0005, 0.7)
    por(s, ping(820.0 * f, 0.05, 0.008), 0.001, 0.55)
    # o repique da mola: um segundo estalinho, mais fraco
    por(s, clique(rnd, 2500.0 * f, 0.0012, 0.01, 0.6), 0.021, 0.3)
    return s


def fauna_gafanhoto_mola_estalo():
    rnd = random.Random(3096)
    return fim_suave(_estalo(rnd), 0.01)


def fauna_gafanhoto_mola():
    rnd = random.Random(3097)
    s = vazio(1.3)
    # os estalos do bando, um atrás do outro
    for t in (0.0, 0.07, 0.16, 0.2, 0.31, 0.4, 0.52):
        por(s, _estalo(rnd, rnd.uniform(0.88, 1.15)), t + rnd.uniform(0.0, 0.015), rnd.uniform(0.6, 1.0))
    # os élitros vibrando: o zumbido áspero que sobe e some
    n = int(1.0 * TAXA)
    z = []
    fase = 0.0
    for i, a in enumerate(ruido(n, rnd)):
        u = i / n
        fase += TAU * (52.0 + 30.0 * u) / TAXA
        bate = max(0.0, math.sin(fase)) ** 3
        z.append(a * bate * math.sin(math.pi * u) ** 0.8)
    por(s, ressoa(passa_alta(z, 700.0), 2300.0, 1.4), 0.22, 0.9)
    return fim_suave(s)


# ---------------------------------------------------------------- a arraia-das-dunas

def fauna_arraia_dunas():
    rnd = random.Random(3098)
    s = vazio(3.6)
    # o chamado: dois tons graves que sobem e descem devagar, com o vibrato lento
    harm = ((2.0, 0.5), (3.0, 0.28), (5.0, 0.1))
    por(s, tom(62.0, 96.0, 1.5, lambda t: math.sin(math.pi * t) ** 0.8, 5.0, 0.03, harm), 0.1, 0.8)
    por(s, tom(98.0, 58.0, 2.1, lambda t: math.sin(math.pi * t ** 0.7) ** 0.9, 4.0, 0.04, harm), 1.3, 0.9)
    # a voz de cima: o canto fino que acompanha
    por(s, tom(390.0, 610.0, 1.2, lambda t: math.sin(math.pi * t) ** 1.5, 6.0, 0.02, ((2.0, 0.2),)), 0.5, 0.16)
    por(s, tom(600.0, 350.0, 1.6, lambda t: math.sin(math.pi * t) ** 1.5, 5.0, 0.03, ((2.0, 0.2),)), 1.6, 0.14)
    # a areia escorrendo das costas
    por(s, passa_baixa(passa_alta(sopro(3.2, rnd, lambda u: math.sin(math.pi * u) ** 0.6), 300.0), 2400.0), 0.0, 0.22)
    return fim_suave(passa_baixa(s, 5000.0), 0.3)


def fauna_arraia_dunas_mergulho():
    rnd = random.Random(3099)
    s = vazio(2.6)
    # o baque do corpo na areia
    n = int(0.6 * TAXA)
    fase = 0.0
    baque = []
    for i in range(n):
        fase += TAU * (74.0 - 34.0 * i / n) / TAXA
        baque.append(math.sin(fase) * math.exp(-i / (0.16 * TAXA)))
    por(s, baque, 0.0, 1.0)
    por(s, passa_baixa(sopro(0.5, rnd, lambda u: (1.0 - u) ** 2), 420.0), 0.0, 1.2)
    # a onda de areia e a chuva dela caindo depois
    por(s, passa_baixa(passa_alta(sopro(1.6, rnd, lambda u: math.sin(math.pi * min(1.0, u * 4.0)) * (1.0 - u) ** 1.6), 250.0), 2800.0), 0.05, 0.8)
    por(s, passa_alta(sopro(1.9, rnd, lambda u: math.sin(math.pi * u) ** 1.2 * (0.6 + 0.4 * rnd.random())), 2600.0), 0.6, 0.1)
    return fim_suave(s, 0.3)


SONS = [fauna_tatu_pedra, fauna_tatu_pedra_abre, fauna_tatu_pedra_fareja, fauna_escorpiao_vela,
        fauna_escorpiao_vela_sai, fauna_gafanhoto_mola, fauna_gafanhoto_mola_estalo, fauna_arraia_dunas,
        fauna_arraia_dunas_mergulho]


def main():
    filtro = sys.argv[1] if len(sys.argv) > 1 else ""
    for f in SONS:
        if filtro in f.__name__:
            gravar(f.__name__, f())


if __name__ == "__main__":
    main()
