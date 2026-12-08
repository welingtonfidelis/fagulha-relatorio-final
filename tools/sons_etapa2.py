#!/usr/bin/env python3
"""Os sons novos da Etapa 2, sintetizados (só a biblioteca padrão do Python): o ácido do cuspidor, o lança-chamas,
o arco elétrico, o morteiro, o escâner (a onda e a leitura), a transmissão da antena, a Forja e a solda do
cilindro. Grava em assets/sons/ (WAV mono, 16 bits, 44,1 kHz).

    python3 tools/sons_etapa2.py
"""
import math
import os
import random

from sons_etapa1 import TAXA, PASTA, gravar, eco

random.seed(23)


def ruido_filtrado(n, corte):
    """Ruído branco num passa-baixa de um polo (`corte` de 0 a 1: quanto mais perto de 1, mais grave)."""
    s = []
    y = 0.0
    for _ in range(n):
        y = y * corte + random.uniform(-1, 1) * (1.0 - corte)
        s.append(y)
    return s


def acido():
    """Um chiado molhado que borbulha: ruído agudo caindo, com estalinhos de bolha."""
    dur = 0.7
    n = int(dur * TAXA)
    r = ruido_filtrado(n, 0.55)
    s = []
    for i in range(n):
        t = i / TAXA
        env = math.exp(-t * 4.5) * min(1.0, t / 0.01)
        bolha = 0.0
        if random.random() < 0.004:
            bolha = random.uniform(0.5, 1.0)
        s.append(r[i] * env * 1.6 + bolha * env * math.sin(2 * math.pi * 900 * t))
    return s


def chama():
    """Uma lufada de fogo: ruído grave que sobe e desce, com crepitar (0,4 s; o tiro repete)."""
    dur = 0.42
    n = int(dur * TAXA)
    r = ruido_filtrado(n, 0.82)
    s = []
    for i in range(n):
        t = i / TAXA
        env = math.sin(math.pi * t / dur) ** 0.7
        crepita = random.uniform(-1, 1) if random.random() < 0.01 else 0.0
        s.append(r[i] * 3.0 * env + crepita * 0.5 * env)
    return s


def arco():
    """O arco elétrico: um zumbido áspero de 120 Hz cheio de harmônicos, picotado, com estalos."""
    dur = 0.38
    n = int(dur * TAXA)
    s = []
    fase = 0.0
    for i in range(n):
        t = i / TAXA
        f = 120.0 + 40.0 * math.sin(2 * math.pi * 31 * t)
        fase += 2 * math.pi * f / TAXA
        serra = (fase / math.pi) % 2.0 - 1.0
        picote = 1.0 if (int(t * 90) % 3) else 0.35
        estalo = random.uniform(-1, 1) * (1.0 if random.random() < 0.02 else 0.15)
        env = math.exp(-t * 6.0) * min(1.0, t / 0.003)
        s.append((serra * 0.8 + estalo) * picote * env)
    return s


def morteiro():
    """O tubo do ombro: um baque grave com o sopro de saída."""
    dur = 0.6
    n = int(dur * TAXA)
    r = ruido_filtrado(n, 0.7)
    s = []
    fase = 0.0
    for i in range(n):
        t = i / TAXA
        f = 70.0 + 90.0 * math.exp(-t * 18.0)
        fase += 2 * math.pi * f / TAXA
        s.append(math.sin(fase) * math.exp(-t * 9.0) * min(1.0, t / 0.002) + r[i] * math.exp(-t * 14.0) * 1.5)
    return s


def escaner():
    """A onda do escâner: uma varredura que sobe de 300 a 1800 Hz em 1,1 s, suave, com eco curto."""
    dur = 1.1
    n = int(dur * TAXA)
    s = []
    fase = 0.0
    for i in range(n):
        t = i / TAXA
        f = 300.0 * (6.0 ** (t / dur))
        fase += 2 * math.pi * f / TAXA
        env = min(1.0, t / 0.05) * (1.0 - t / dur) ** 0.6
        s.append((math.sin(fase) + 0.2 * math.sin(2 * fase)) * env * 0.6)
    return eco(s, 0.09, 0.3, 2)


def escaneado():
    """A leitura que rendeu: três notas subindo, limpas."""
    dur = 0.75
    n = int(dur * TAXA)
    s = [0.0] * n
    for inicio, f in ((0.0, 784.0), (0.09, 988.0), (0.18, 1319.0)):
        for i in range(int(inicio * TAXA), n):
            t = i / TAXA - inicio
            s[i] += math.exp(-t * 7.0) * min(1.0, t / 0.003) * math.sin(2 * math.pi * f * t)
    return s


def transmissao():
    """A antena mandou: um trinado de rádio (bips alternados) e um tom longo que some."""
    dur = 1.6
    n = int(dur * TAXA)
    s = []
    for i in range(n):
        t = i / TAXA
        if t < 0.7:
            f = 1200.0 if int(t * 16) % 2 else 1600.0
            env = 0.6
        else:
            f = 880.0
            env = math.exp(-(t - 0.7) * 3.0)
        v = math.sin(2 * math.pi * f * t) + 0.25 * math.sin(2 * math.pi * f * 3 * t)
        s.append(v * env * min(1.0, t / 0.01) + random.uniform(-1, 1) * 0.06)
    return eco(s, 0.18, 0.25, 2)


def forja():
    """A Forja: dois golpes de martelo metálicos e o chiado da peça na água."""
    dur = 1.3
    n = int(dur * TAXA)
    s = [0.0] * n
    for inicio in (0.0, 0.28):
        for i in range(int(inicio * TAXA), n):
            t = i / TAXA - inicio
            env = math.exp(-t * 10.0) * min(1.0, t / 0.001)
            v = sum(math.sin(2 * math.pi * f * t) * a for f, a in ((523.0, 1.0), (1410.0, 0.5), (2270.0, 0.3), (3170.0, 0.2)))
            s[i] += v * env * 0.5
    r = ruido_filtrado(n, 0.3)
    for i in range(int(0.62 * TAXA), n):
        t = i / TAXA - 0.62
        s[i] += r[i] * math.exp(-t * 3.5) * min(1.0, t / 0.05) * 0.9
    return s


def solda():
    """A solda dos braços do cilindro: um chiado elétrico picotado (0,45 s)."""
    dur = 0.45
    n = int(dur * TAXA)
    r = ruido_filtrado(n, 0.2)
    s = []
    for i in range(n):
        t = i / TAXA
        picote = 0.4 + 0.6 * (1.0 if random.random() < 0.6 else 0.0)
        zumbido = math.sin(2 * math.pi * 100.0 * t)
        env = min(1.0, t / 0.02) * min(1.0, (dur - t) / 0.05)
        s.append((r[i] * picote + 0.2 * zumbido) * env)
    return s


if __name__ == "__main__":
    os.makedirs(PASTA, exist_ok=True)
    gravar("acido", acido())
    gravar("chama", chama())
    gravar("arco", arco())
    gravar("morteiro", morteiro())
    gravar("escaner", escaner())
    gravar("escaneado", escaneado())
    # a transmissão de hoje vem de tools/sons_de_fora.py (docs/SONS.md: esta soava como telefone)
    gravar("forja", forja())
    gravar("solda", solda())
