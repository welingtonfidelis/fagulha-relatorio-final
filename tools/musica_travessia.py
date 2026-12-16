"""As músicas de travessia (relatório §345): copia os MP3 do Scott Buckley para assets/musica/ e mede a força de cada
um, para o `MUSICAS` de scripts/jogo/musica_travessia.gd.

Os MP3 (CC-BY 4.0, escolhidos por ele em 2026-12-16) foram baixados das páginas de scottbuckley.com.au/library/ para
uma pasta fora do projeto (~/Builds/relatorio-final/musica-buckley/mp3). Eles entram no jogo como estão (320 kbps,
estéreo): o Godot lê MP3 e aqui não há como regravar em menos.

A força é a média da energia em blocos de 400 ms, sem os blocos de silêncio (abaixo de -50 dB, e depois 10 dB abaixo da
média), parecida com a LUFS sem o filtro do ouvido. A referência é a `musica_calma` velha, que tocava a -5 dB.

Uso: python3 -I tools/musica_travessia.py ~/Builds/relatorio-final/musica-buckley/mp3
"""

import array
import math
import os
import shutil
import subprocess
import sys
import tempfile
import wave

AQUI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DESTINO = os.path.join(AQUI, "assets", "musica")
REFERENCIA = os.path.join(AQUI, "assets", "sons", "musica_calma.wav")
REFERENCIA_DB = -5.0  # o volume em que a calma velha tocava (sons_jogo.gd, MUSICA_DB)

# arquivo baixado -> nome no jogo
MUSICAS = {
    "MemoriesOfStone.mp3": "memories_of_stone",
    "HymnToTheDawn.mp3": "hymn_to_the_dawn",
    "sb_monomyth_1_thedistantsun.mp3": "the_distant_sun",
    "sb_hiraeth.mp3": "hiraeth",
    "ShadowsAndDust.mp3": "shadows_and_dust",
    "Permafrost.mp3": "permafrost",
}


def mono(caminho, pasta):
    """O som em mono, 11025 Hz, 16 bits (afconvert), como lista de amostras de -1 a 1."""
    saida = os.path.join(pasta, os.path.basename(caminho) + ".wav")
    subprocess.run(["afconvert", "-f", "WAVE", "-d", "LEI16@11025", "-c", "1", caminho, saida], check=True)
    with wave.open(saida) as w:
        taxa = w.getframerate()
        a = array.array("h")
        a.frombytes(w.readframes(w.getnframes()))
    return taxa, a


def forca(taxa, a):
    """A força em dB (a média da energia dos blocos que soam) e o pico."""
    bloco = int(taxa * 0.4)
    energias = []
    for i in range(0, len(a) - bloco, bloco):
        s = 0
        for x in a[i:i + bloco]:
            s += x * x
        energias.append(s / bloco / 32768.0 ** 2)
    def db(e):
        return 10.0 * math.log10(max(e, 1e-12))
    soam = [e for e in energias if db(e) > -50.0]
    media = sum(soam) / len(soam)
    soam = [e for e in soam if db(e) > db(media) - 10.0]
    pico = max(abs(x) for x in a) / 32768.0
    return db(sum(soam) / len(soam)), 20.0 * math.log10(max(pico, 1e-9)), len(a) / taxa


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    origem = os.path.expanduser(sys.argv[1])
    os.makedirs(DESTINO, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        ref, _, _ = forca(*mono(REFERENCIA, tmp))
        alvo = ref + REFERENCIA_DB
        print("referência: a calma velha tem %.1f dB; tocando a %.0f dB, soava a %.1f" % (ref, REFERENCIA_DB, alvo))
        medidas = {}
        for arquivo, nome in MUSICAS.items():
            caminho = os.path.join(origem, arquivo)
            f, pico, dur = forca(*mono(caminho, tmp))
            medidas[nome] = f
            shutil.copyfile(caminho, os.path.join(DESTINO, nome + ".mp3"))
            print("%-18s %5.0f s  força %6.1f dB  pico %5.1f dB" % (nome, dur, f, pico))
        meio = sorted(medidas.values())[len(medidas) // 2]
        print("\nganho para a força do meio (%.1f dB); DB para soar como a calma velha: %.1f" % (meio, alvo - meio))
        for nome, f in medidas.items():
            print('\t"%s": %.1f,' % (nome, meio - f))


if __name__ == "__main__":
    main()
