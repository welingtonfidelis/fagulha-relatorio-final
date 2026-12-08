#!/usr/bin/env python3
"""Os sons de fora escolhidos por ele em 2026-12-08 (docs/SONS.md §8 a §10): a transmissão nova (no lugar do trinado
que soava como telefone), o dano no drone, os alarmes de vida baixa do drone e da sonda e o coro da onda que chega.

As gravações são do OpenGameArt (créditos em CREDITOS.md) e ficam fora do git. Para refazer:

  1. baixar das páginas (os nomes de arquivo são os do site):
     - opengameart.org/content/transmission: transmissionStart.wav e transmissionEnd.wav (CC-BY 3.0, needforbleed)
     - opengameart.org/content/electricity-sound-effects-0: spark.wav e continuousspark.wav (CC0, BMacZero)
     - opengameart.org/content/electricity-game-sound-pack: groundhit.wav e shieldhit.wav (CC0, faxcorp)
     - opengameart.org/content/short-alarm: alarm_0.ogg (CC0, yd)
     - opengameart.org/content/interface-sounds: kenney_interfaceSounds.zip, o Audio/error_005.ogg (CC0, Kenney)
     - opengameart.org/content/alarm-1: alarm_2.ogg (CC0, EZduzziteh)
     - opengameart.org/content/spider-chattering: Spider Chattering.wav (CC-BY 3.0, spookymodem)
     - opengameart.org/content/insect-or-alien-scream: insectoralien.flac (CC0, qubodup)
  2. passar para WAV de 16 bits:
     - os .ogg: godot --headless --path <projeto> -s tools/decodificar_sons.gd -- <pasta dos ogg> <saída>;
     - o .flac: afconvert -f WAVE -d LEI16@44100 insectoralien.flac insectoralien.wav.
  3. pôr numa pasta com os nomes de `BRUTOS` e rodar:  python3 -I tools/sons_de_fora.py <pasta>

Grava em assets/sons/ (WAV mono, 16 bits, 44,1 kHz).
"""

import math
import os
import struct
import sys
import wave

TAXA = 44100
SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sons")
BRUTOS = {
    "inicio": "T1_transmissionStart.wav", "fim": "T1_transmissionEnd.wav",
    "faisca": "D1_spark.wav", "faisca_continua": "D1_continuousspark.wav",
    "golpe": "D2_groundhit.wav", "escudo": "D2_shieldhit.wav",
    "alarme_curto": "A1_alarm.wav", "erro": "A2_error_005.wav", "alarme_nave": "B1_alarm.wav",
    "aranhas": "O1_spider_chattering.wav", "guincho": "O3_insectoralien.wav",
}


def ler(pasta, chave):
    """Mono, em -1..1."""
    w = wave.open(os.path.join(pasta, BRUTOS[chave]))
    n, ch = w.getnframes(), w.getnchannels()
    assert w.getsampwidth() == 2 and w.getframerate() == TAXA, BRUTOS[chave]
    d = struct.unpack("<%dh" % (n * ch), w.readframes(n))
    return [sum(d[i * ch:(i + 1) * ch]) / ch / 32768.0 for i in range(n)]


def db(v):
    return 20.0 * math.log10(max(v, 1e-9))


def pico(s):
    return max(abs(a) for a in s)


def rms(s):
    return math.sqrt(sum(a * a for a in s) / len(s))


def ganho(s, g_db):
    g = 10 ** (g_db / 20.0)
    return [a * g for a in s]


def nivelar(s, rms_db, pico_max=-1.0):
    """Leva o volume médio a `rms_db`, sem o pico passar de `pico_max`."""
    return ganho(s, min(rms_db - db(rms(s)), pico_max - db(pico(s))))


def aparar(s, limiar_db=-50.0):
    """Tira o silêncio do começo e do fim."""
    lim = 10 ** (limiar_db / 20.0)
    a = next((i for i, v in enumerate(s) if abs(v) > lim), 0)
    b = next((i for i in range(len(s) - 1, -1, -1) if abs(s[i]) > lim), len(s) - 1)
    return s[max(0, a - 44):b + 1]


def janela(s, de, ate, entra=0.01, sai=0.05):
    """O trecho de `de` a `ate` s, com rampas de entrada e de saída."""
    s = s[int(de * TAXA):int(ate * TAXA)]
    ne, ns = max(1, int(entra * TAXA)), max(1, int(sai * TAXA))
    return [v * min(1.0, i / ne) * min(1.0, (len(s) - 1 - i) / ns) for i, v in enumerate(s)]


def devagar(s, k):
    """Toca `k` vezes mais devagar: mais grave e mais longo (interpolação linear)."""
    n = int(len(s) * k)
    out = []
    for i in range(n):
        x = i / k
        j = int(x)
        f = x - j
        out.append(s[j] * (1 - f) + s[min(j + 1, len(s) - 1)] * f)
    return out


def somar(base, s, em, g=1.0):
    i0 = int(em * TAXA)
    if i0 + len(s) > len(base):
        base.extend([0.0] * (i0 + len(s) - len(base)))
    for i, v in enumerate(s):
        base[i0 + i] += v * g
    return base


def gravar(nome, s):
    caminho = os.path.join(SAIDA, nome + ".wav")
    with wave.open(caminho, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(TAXA)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1.0, min(1.0, a)) * 32767)) for a in s))
    print("%-16s %5.2f s  pico %6.1f dB  rms %6.1f dB" % (nome, len(s) / TAXA, db(pico(s)), db(rms(s))))


def main(pasta):
    br = {k: ler(pasta, k) for k in BRUTOS}

    # a transmissão: o estalo de abrir, um respiro e o fim; no volume médio da antiga (-11 dB), para os dB do código
    # (`ModoSonda.transmitir` a -12, `_pedir_final` a -8) continuarem valendo
    t = br["inicio"] + [0.0] * int(0.1 * TAXA) + br["fim"]
    gravar("transmissao", nivelar(t, -11.0))

    # o dano no drone: quatro variações curtas, no mesmo volume médio (o escudo cortado em 0,55 s)
    escudo = janela(br["escudo"], 0.0, 0.55, 0.002, 0.15)
    for k, s in enumerate([br["faisca"], br["faisca_continua"], br["golpe"], escudo]):
        gravar("drone_dano_%d" % (k + 1), nivelar(aparar(s), -24.0))

    # os avisos de vida baixa: o drone ferido (o erro do Kenney), o drone quase caindo (o alarme curto) e a sonda
    # quase caindo (o alarme de nave, muito comprimido: pelo volume médio, não pelo pico)
    gravar("drone_ferido", nivelar(aparar(br["erro"]), -16.0))
    gravar("drone_alarme", nivelar(aparar(br["alarme_curto"]), -16.0))
    gravar("sonda_alarme", nivelar(aparar(br["alarme_nave"]), -16.0))

    # a onda que chega: as aranhas mais graves (1,35 vez mais devagar, como ele ouviu) e o guincho por cima, em duas
    # variações (trechos diferentes das aranhas; o guincho mais cedo e no tom, ou mais tarde e mais grave)
    aranhas = devagar(br["aranhas"], 1.35)
    guincho = br["guincho"]
    for k, (de, ate, g_em, g_tom) in enumerate([(0.55, 3.55, 0.15, 1.0), (2.7, 5.7, 0.4, 1.12)]):
        coro = janela(aranhas, de, ate, 0.15, 0.6)
        coro = ganho(coro, -db(pico(coro)))
        gr = devagar(guincho, g_tom)
        gr = ganho(gr, -4.0 - db(pico(gr)))
        gravar("onda_chega_%d" % (k + 1), nivelar(somar(coro, gr, g_em), 0.0))


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    main(sys.argv[1])
