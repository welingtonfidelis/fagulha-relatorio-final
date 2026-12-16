#!/usr/bin/env python3
"""As vozes dos insetos com gravações do Freesound (relatório §343), para ele ouvir antes de entrar no jogo.

Ele as escolheu em 2026-12-16, depois da síntese da §337 ter ficado ruim. Todas são CC0 (conferidas na página de cada
uma). Foram baixadas como prévia mp3 de 128 kbps (o original pede login) e passadas para WAV com
`afconvert -f WAVE -d LEI16@44100`. Ficam fora do git, em ~/Builds/relatorio-final/vozes-freesound/wav:

  V06 Calls Beyond Earth, Resaural (466871)     V01 Monster screech, Khrinx (565024)
  V22 grazer_call, slugzilla (157818)           V25 High Quality Monster Screech, NaturesTemper (518297)
  V28 Creature Monster Alien Vocal FX, CVLTIV8R (803044)
  V30 CyclopsMonster, jonccox (191809)          V31 Spider Call, taure (362780)
  V32 Snarling Alien, el_boss (631985)          V34 Alien Monster Digital Scream, CVLTIV8R (847651)

São cinco famílias pelo porte, cada inseto num tom: os médios (corredor, ferrão, escavador) no V06 e no V32; os grandes
(couraçado, matriz) no V01, no V22 e no V30; os voadores (zumbidor, vespa-bomba) no V34 e no V25; os pequenos
(rastejador, saltador) no V31 e no V32; o cuspidor no V28. Cada um tem três falas: o grito de longe, a ameaça de perto e
o ganido ao levar tiro.

  python3 -I tools/vozes_insetos.py <pasta dos wav> <saída>
  python3 -I tools/vozes_insetos.py <pasta dos wav> --jogo

Com --jogo, grava em assets/sons as falas dos seis que estão no jogo (`voz_<inseto>_<fala>_<n>.wav`, mono, 16 bits,
44,1 kHz), que o `SonsJogo` toca. Sem, grava na saída um WAV por inseto (as falas em fila: 2 gritos, 2 ameaças, 2 ganidos) e a `0_horda.wav`, uma cena de 32 s
com o deserto, a música da horda, a metralhadora e as vozes nos limites propostos (no máximo 3 vozes juntas).
"""

import math
import os
import struct
import sys
import wave

TAXA = 44100
SONS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sons")
BRUTOS = {
    "chamado": "V06_466871_calls_beyond_earth.wav", "grito": "V01_565024_monster_screech.wav",
    "trombeta": "V22_157818_grazer_call.wav", "guincho": "V25_518297_monster_screech_hq.wav",
    "garganta": "V28_803044_creature_alien_vocal.wav", "ciclope": "V30_191809_cyclops.wav",
    "aranha": "V31_362780_spider_call.wav", "rosnado": "V32_631985_snarling_alien.wav",
    "digital": "V34_847651_digital_scream.wav",
}

# Os trechos de cada gravação (s), achados pelo volume e pelo brilho de 100 em 100 ms.
CHAMADOS = [(0.0, 3.3), (5.4, 9.0), (10.8, 14.3), (16.3, 19.9), (22.0, 26.0)]
TROMBETAS = [(0.05, 3.35), (3.45, 6.35), (6.6, 9.5), (9.9, 11.9), (12.0, 14.35)]
CICLOPE = [(1.6, 4.1), (6.1, 8.4), (9.3, 11.1), (13.3, 16.1), (18.5, 22.1)]
CLIQUES = [(5.45, 6.9), (14.4, 15.8), (23.35, 24.75)]
RONRONOS = [(7.05, 8.5), (1.2, 2.75), (10.75, 12.55)]

# inseto -> as falas: [(gravação, de, até, tom, passa-baixa em Hz ou 0)]
INSETOS = {
    "corredor": {
        "longe": [("chamado", *CHAMADOS[0], 1.0, 0), ("chamado", *CHAMADOS[2], 1.0, 0),
                  ("chamado", *CHAMADOS[3], 0.96, 0)],
        "perto": [("rosnado", 0.0, 0.9, 1.05, 0), ("rosnado", 1.0, 2.1, 1.05, 0)],
        "ganido": [("chamado", 10.8, 11.35, 1.45, 0), ("chamado", 0.0, 0.5, 1.5, 0)],
    },
    "ferrao": {
        "longe": [("chamado", *CHAMADOS[3], 1.12, 0), ("chamado", *CHAMADOS[1], 1.12, 0)],
        "perto": [("rosnado", 2.0, 3.06, 1.2, 0), ("rosnado", 0.0, 0.9, 1.25, 0)],
        "ganido": [("chamado", 16.3, 16.8, 1.7, 0), ("chamado", 5.4, 5.9, 1.65, 0)],
    },
    "escavador": {
        "longe": [("chamado", *CHAMADOS[4], 0.82, 2600), ("chamado", *CHAMADOS[1], 0.8, 2600)],
        "perto": [("rosnado", 1.0, 2.1, 0.85, 3000), ("rosnado", 2.0, 3.06, 0.82, 3000)],
        "ganido": [("chamado", 22.0, 22.6, 1.2, 0), ("chamado", 16.3, 16.8, 1.25, 0)],
    },
    "couracado": {
        "longe": [("grito", 2.4, 5.2, 0.85, 0), ("grito", 2.4, 5.2, 0.8, 0)],
        "perto": [("ciclope", *CICLOPE[0], 1.0, 0), ("ciclope", *CICLOPE[2], 1.0, 0)],
        "ganido": [("grito", 2.45, 3.05, 1.0, 0), ("grito", 2.45, 2.95, 1.1, 0)],
    },
    "matriz": {
        "longe": [("trombeta", *TROMBETAS[1], 0.78, 0), ("trombeta", *TROMBETAS[2], 0.75, 0)],
        "perto": [("ciclope", *CICLOPE[1], 0.85, 0), ("ciclope", *CICLOPE[3], 0.85, 0)],
        "ganido": [("trombeta", 0.05, 0.6, 0.95, 0), ("trombeta", 3.45, 4.0, 1.0, 0)],
    },
    "zumbidor": {
        "longe": [("digital", 0.0, 1.65, 1.15, 0), ("digital", 1.6, 4.2, 1.15, 0)],
        "perto": [("digital", 1.85, 2.6, 1.3, 0), ("digital", 0.35, 1.0, 1.3, 0)],
        "ganido": [("digital", 1.9, 2.25, 1.45, 0), ("digital", 0.4, 0.75, 1.5, 0)],
    },
    "vespa_bomba": {
        "longe": [("guincho", 0.3, 2.4, 1.0, 0), ("guincho", 8.1, 10.4, 1.0, 0)],
        "perto": [("guincho", 11.0, 12.6, 1.1, 0), ("guincho", 2.4, 3.6, 1.1, 0)],
        "ganido": [("guincho", 0.35, 0.8, 1.3, 0), ("guincho", 11.2, 11.6, 1.3, 0)],
    },
    "rastejador": {
        "longe": [("aranha", *RONRONOS[0], 1.0, 0), ("aranha", *RONRONOS[2], 1.0, 0)],
        "perto": [("aranha", *CLIQUES[0], 1.0, 0), ("aranha", *CLIQUES[1], 1.05, 0)],
        "ganido": [("aranha", 7.05, 7.45, 1.6, 0), ("aranha", 8.0, 8.45, 1.6, 0)],
    },
    "saltador": {
        "longe": [("rosnado", 1.0, 3.06, 1.35, 0), ("rosnado", 0.0, 0.9, 1.4, 0)],
        "perto": [("aranha", *CLIQUES[2], 1.25, 0), ("aranha", *CLIQUES[0], 1.3, 0)],
        "ganido": [("rosnado", 0.1, 0.45, 1.6, 0), ("rosnado", 2.3, 2.7, 1.7, 0)],
    },
    "cuspidor": {
        "longe": [("garganta", 1.4, 4.0, 1.0, 0), ("garganta", 1.4, 4.0, 0.92, 0)],
        "perto": [("garganta", 2.9, 3.95, 1.1, 0), ("garganta", 1.45, 2.5, 1.1, 0)],
        "ganido": [("garganta", 3.3, 3.75, 1.4, 0), ("garganta", 2.2, 2.6, 1.45, 0)],
    },
}
## Os que estão no jogo (relatório §254: o saltador, o ferrão, o escavador e a vespa-bomba saíram; as vozes deles ficam
## aqui para se voltarem).
NO_JOGO = ["corredor", "zumbidor", "couracado", "cuspidor", "rastejador", "matriz"]
ORDEM = ["corredor", "ferrao", "escavador", "couracado", "matriz", "zumbidor", "vespa_bomba", "rastejador",
         "saltador", "cuspidor"]
NIVEL = {"longe": -16.0, "perto": -17.0, "ganido": -16.0}  # rms em dB de cada fala, seca


def ler(caminho):
    """Mono, em -1..1, na TAXA."""
    w = wave.open(caminho)
    n, ch, sr = w.getnframes(), w.getnchannels(), w.getframerate()
    assert w.getsampwidth() == 2, caminho
    d = struct.unpack("<%dh" % (n * ch), w.readframes(n))
    s = [sum(d[i * ch:(i + 1) * ch]) / ch / 32768.0 for i in range(n)]
    return tom(s, sr / TAXA) if sr != TAXA else s


def gravar(caminho, s):
    w = wave.open(caminho, "w")
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(TAXA)
    w.writeframes(struct.pack("<%dh" % len(s), *[max(-32767, min(32767, int(a * 32767))) for a in s]))
    w.close()


def tom(s, k):
    """Toca `k` vezes mais rápido (mais agudo e mais curto)."""
    n = int(len(s) / k)
    out = []
    for i in range(n):
        x = i * k
        j = int(x)
        f = x - j
        a = s[j] if j < len(s) else 0.0
        b = s[j + 1] if j + 1 < len(s) else 0.0
        out.append(a + (b - a) * f)
    return out


def passa_baixa(s, fc):
    a = math.exp(-2.0 * math.pi * fc / TAXA)
    for _ in range(2):
        y = 0.0
        o = []
        for x in s:
            y = (1.0 - a) * x + a * y
            o.append(y)
        s = o
    return s


def passa_alta(s, fc):
    a = math.exp(-2.0 * math.pi * fc / TAXA)
    y = 0.0
    xa = 0.0
    o = []
    for x in s:
        y = a * (y + x - xa)
        xa = x
        o.append(y)
    return o


def janela(s, entra=0.01, sai=0.08):
    s = list(s)
    ne = max(1, int(entra * TAXA))
    ns = max(1, int(sai * TAXA))
    for i in range(min(ne, len(s))):
        s[i] *= i / ne
    for i in range(min(ns, len(s))):
        s[-1 - i] *= i / ns
    return s


def rms(s):
    return math.sqrt(sum(a * a for a in s) / max(1, len(s)))


def ganho(s, g_db):
    g = 10.0 ** (g_db / 20.0)
    return [a * g for a in s]


def nivelar(s, rms_db, pico_db=-1.0):
    """O volume das partes que soam (acima de -30 dB do pico) em `rms_db`, sem passar de `pico_db`."""
    p = max(abs(a) for a in s) or 1.0
    vivos = [a for a in s if abs(a) > p * 0.03] or s
    g = 10.0 ** (rms_db / 20.0) / max(rms(vivos), 1e-9)
    g = min(g, 10.0 ** (pico_db / 20.0) / p)
    return [a * g for a in s]


def eco(s, molhado, cauda=1.6, sala=1.0):
    """Um reverb de Schroeder (4 pentes e 2 passa-tudo): o descampado longe."""
    s = list(s) + [0.0] * int(cauda * TAXA)
    w = [0.0] * len(s)
    for ms, g in [(29.7, 0.80), (37.1, 0.79), (41.1, 0.78), (43.7, 0.77)]:
        d = int(ms * sala * TAXA / 1000.0)
        b = [0.0] * d
        k = 0
        for i, x in enumerate(s):
            y = b[k]
            b[k] = x + y * g
            k = (k + 1) % d
            w[i] += y * 0.25
    for ms, g in [(5.0, 0.7), (1.7, 0.7)]:
        d = int(ms * TAXA / 1000.0)
        b = [0.0] * d
        k = 0
        o = []
        for x in w:
            y = b[k]
            b[k] = x + y * g
            o.append(y - g * x)
            k = (k + 1) % d
        w = o
    return [a * (1.0 - molhado) + c * molhado for a, c in zip(s, w)]


def somar(base, s, em, g_db=0.0):
    g = 10.0 ** (g_db / 20.0)
    i0 = int(em * TAXA)
    if i0 + len(s) > len(base):
        base.extend([0.0] * (i0 + len(s) - len(base)))
    for i, a in enumerate(s):
        base[i0 + i] += a * g
    return base


def fala(brutos, f, papel):
    nome, de, ate, k, fc = f
    s = brutos[nome][int(de * TAXA):int(ate * TAXA)]
    s = passa_alta(s, 70.0)
    s = tom(s, k)
    if fc:
        s = passa_baixa(s, fc)
    s = janela(s, 0.008, 0.12 if papel == "ganido" else 0.25)
    return nivelar(s, NIVEL[papel])


def longe(s, quanto):
    """`quanto` de 0 (perto) a 1 (no horizonte): mais baixo, mais abafado e mais eco."""
    s = passa_baixa(s, 9000.0 - 7000.0 * quanto)
    return ganho(eco(s, 0.15 + 0.45 * quanto), -8.0 * quanto)


def laco(s, dura, g_db=0.0, entra=0.0):
    n = int(dura * TAXA)
    o = [s[i % len(s)] for i in range(n)]
    if entra > 0:
        ne = int(entra * TAXA)
        for i in range(min(ne, n)):
            o[i] *= i / ne
    return ganho(o, g_db)


def jogo(pasta):
    brutos = {k: ler(os.path.join(pasta, v)) for k, v in BRUTOS.items()}
    for i in NO_JOGO:
        for p in ("longe", "perto", "ganido"):
            for n, f in enumerate(INSETOS[i][p]):
                s = fala(brutos, f, p)
                gravar(os.path.join(SONS, "voz_%s_%s_%d.wav" % (i, p, n + 1)), s)
                print("voz_%s_%s_%d  %.2f s" % (i, p, n + 1, len(s) / TAXA))


def main(pasta, saida):
    if saida == "--jogo":
        jogo(pasta)
        return
    os.makedirs(saida, exist_ok=True)
    brutos = {k: ler(os.path.join(pasta, v)) for k, v in BRUTOS.items()}
    falas = {}
    for n, i in enumerate(ORDEM):
        falas[i] = {p: [fala(brutos, f, p) for f in INSETOS[i][p]] for p in ("longe", "perto", "ganido")}
        fila = []
        t = 0.3
        for p, pausa in (("longe", 0.6), ("perto", 0.4), ("ganido", 0.35)):
            for s in falas[i][p]:
                somar(fila, s, t)
                t += len(s) / TAXA + pausa
            t += 0.8
        gravar(os.path.join(saida, "%d_%s.wav" % (n + 1, i)), janela(fila + [0.0] * int(0.3 * TAXA), 0.0, 0.1))
        print("%-11s %4.1f s" % (i, len(fila) / TAXA))
    horda(falas, saida)


def horda(falas, saida):
    """A cena: o deserto, gritos de longe chegando, a massa, a metralhadora e as vozes de perto."""
    dura = 32.0
    cena = laco(ler(os.path.join(SONS, "amb_deserto_loop.wav")), dura, -13.0)
    musica = ler(os.path.join(SONS, "musica_horda.wav"))[:int(18.5 * TAXA)]
    somar(cena, janela(musica, 3.0, 1.0), 13.5, -9.0)
    somar(cena, laco(ler(os.path.join(SONS, "enxame_loop.wav")), 19.0, -5.0, 6.0), 12.5)
    # os gritos de longe: um por vez, no máximo um a cada 3,5 s
    for t, i, k, q in [(1.0, "corredor", 0, 0.9), (4.6, "matriz", 0, 0.85), (8.2, "zumbidor", 1, 0.8),
                       (11.6, "ferrao", 0, 0.55), (15.0, "cuspidor", 0, 0.45)]:
        somar(cena, longe(falas[i]["longe"][k], q), t)
    # a metralhadora em rajadas, com os insetos morrendo
    rajada = ler(os.path.join(SONS, "metralha_loop.wav"))
    morre = [ler(os.path.join(SONS, "inseto_morre_%d.wav" % n)) for n in range(1, 5)]
    for de, ate in [(17.0, 19.6), (21.0, 24.2), (25.6, 29.4)]:
        somar(cena, janela(laco(rajada, ate - de), 0.01, 0.15), de, -11.0)
        t = de + 0.4
        n = 0
        while t < ate:
            somar(cena, morre[n % 4], t, -16.0)
            t += 0.55 + 0.17 * (n % 3)
            n += 1
    # as vozes de perto: os 1 ou 2 mais perto, uma a cada 2 a 3 s, e os ganidos raros
    for t, i, p, k, g in [(17.8, "rastejador", "perto", 0, 1.0), (19.3, "corredor", "ganido", 0, -1.0),
                          (20.4, "corredor", "perto", 0, 1.0), (22.0, "rastejador", "ganido", 0, -3.0),
                          (22.9, "couracado", "perto", 0, 1.0), (24.6, "zumbidor", "ganido", 0, -3.0),
                          (25.3, "saltador", "perto", 0, 1.0), (27.2, "escavador", "perto", 1, 1.0),
                          (28.3, "couracado", "ganido", 0, -1.0), (29.9, "corredor", "longe", 1, -4.0)]:
        somar(cena, longe(falas[i][p][k], 0.12), t, g)
    cena = janela(cena[:int(dura * TAXA)], 0.5, 1.5)
    gravar(os.path.join(saida, "0_horda.wav"), nivelar(cena, -18.0, -1.0))
    print("horda       %4.1f s" % dura)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
