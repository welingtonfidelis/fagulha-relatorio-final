"""As imagens do impacto visceral (doc §49), feitas por código, só com Python (sem download):

- assets/fx/visceral/gosma.png: quatro manchas de gosma numa folha 2×2 (o miolo, os respingos em ponta e as gotas
  soltas em volta), brancas, para a cor da espécie tingir;
- assets/fx/visceral/marca.png: quatro marcas de bala 2×2 (o furo escuro, a fuligem e, em duas, as trincas);
- assets/fx/visceral/gota.png: uma gota com brilho, para as partículas do esguicho;
- assets/fx/visceral/cratera.png: quatro crateras de tiro no chão 2×2 (P6): o fundo escuro e torto, a borda de terra
  revirada e os raios da terra jogada para fora, para a cor do chão tingir.

    python3 tools/texturas_visceral.py
"""
import math
import os
import random
import struct
import zlib

PASTA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "fx", "visceral")


def gravar(caminho, w, h, px):
    """px: lista de linhas de (r, g, b, a) em 0..1."""
    raw = bytearray()
    for linha in px:
        raw.append(0)
        for r, g, b, a in linha:
            raw.extend(int(max(0.0, min(1.0, c)) * 255 + 0.5) for c in (r, g, b, a))

    def bloco(t, c):
        return struct.pack(">I", len(c)) + t + c + struct.pack(">I", zlib.crc32(t + c) & 0xFFFFFFFF)

    with open(caminho, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + bloco(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
                + bloco(b"IDAT", zlib.compress(bytes(raw), 9)) + bloco(b"IEND", b""))
    print("%s: %dx%d" % (os.path.relpath(caminho), w, h))


def suave(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def mancha(rnd, n):
    """Uma mancha n×n: devolve alpha e brilho por pixel (listas n×n)."""
    c = n / 2.0
    r0 = n * rnd.uniform(0.19, 0.24)
    harm = [(k, rnd.uniform(0.04, 0.12) / k ** 0.6, rnd.uniform(0, math.tau)) for k in range(2, 9)]
    pontas = [(rnd.uniform(0, math.tau), r0 * rnd.uniform(1.25, 1.85), rnd.uniform(0.13, 0.3)) for _ in range(rnd.randint(5, 9))]
    gotas = []
    for _ in range(rnd.randint(12, 22)):
        a = rnd.uniform(0, math.tau)
        d = r0 * rnd.uniform(1.25, 2.25)
        gotas.append((c + math.cos(a) * d, c + math.sin(a) * d, rnd.uniform(1.5, 5.5) * n / 256))
    alpha = [[0.0] * n for _ in range(n)]
    brilho = [[0.0] * n for _ in range(n)]
    for y in range(n):
        for x in range(n):
            dx, dy = x + 0.5 - c, y + 0.5 - c
            d = math.hypot(dx, dy)
            th = math.atan2(dy, dx)
            borda = r0 * (1.0 + sum(p * math.sin(k * th + f) for k, p, f in harm))
            for ang, comp, larg in pontas:
                dif = abs((th - ang + math.pi) % math.tau - math.pi)
                if dif < larg:
                    # a ponta afina até o fim, com uma gota na ponta
                    borda = max(borda, r0 + (comp - r0) * (1.0 - dif / larg) ** 1.15)
            a = suave(-1.2, 1.2, borda - d)
            for gx, gy, gr in gotas:
                a = max(a, suave(-1.0, 1.0, gr - math.hypot(x + 0.5 - gx, y + 0.5 - gy)))
            alpha[y][x] = a
            # o miolo mais grosso e claro (molhado), a borda um pouco mais escura
            brilho[y][x] = 0.78 + 0.22 * (1.0 - min(1.0, d / max(borda, 1.0)) ** 2)
    return alpha, brilho


def marca(rnd, n, trincas):
    c = n / 2.0
    furo = n * 0.045
    fuligem = n * rnd.uniform(0.3, 0.42)
    linhas = [(rnd.uniform(0, math.tau), n * rnd.uniform(0.18, 0.36)) for _ in range(rnd.randint(4, 7))] if trincas else []
    alpha = [[0.0] * n for _ in range(n)]
    brilho = [[0.0] * n for _ in range(n)]
    for y in range(n):
        for x in range(n):
            dx, dy = x + 0.5 - c, y + 0.5 - c
            d = math.hypot(dx, dy)
            th = math.atan2(dy, dx)
            mancha_f = (1.0 - suave(0.0, fuligem * (1.0 + 0.15 * math.sin(5 * th + 1.3)), d)) * 0.75
            a = max(mancha_f, suave(-1.0, 1.0, furo - d))
            b = 0.55 + 0.45 * suave(furo, fuligem, d)
            for ang, comp in linhas:
                dif = abs((th - ang + math.pi) % math.tau - math.pi)
                largura = 1.1 + 1.6 * (1.0 - d / comp) if d < comp else 0.0
                if largura > 0.0 and d * math.sin(dif) < largura and dif < math.pi / 2:
                    a = max(a, 0.9 * (1.0 - d / comp))
                    b = min(b, 0.3)
            if d < furo * 1.6:
                b = 0.05 + 0.4 * suave(furo, furo * 1.6, d)
            alpha[y][x] = a
            brilho[y][x] = b
    return alpha, brilho


def cratera(rnd, n):
    c = n / 2.0
    r0 = n * rnd.uniform(0.17, 0.21)
    harm = [(k, rnd.uniform(0.05, 0.13) / k ** 0.7, rnd.uniform(0, math.tau)) for k in range(2, 8)]
    raios = [(rnd.uniform(0, math.tau), r0 * rnd.uniform(1.7, 2.5), rnd.uniform(0.06, 0.16)) for _ in range(rnd.randint(6, 11))]
    torroes = []
    for _ in range(rnd.randint(14, 26)):
        a = rnd.uniform(0, math.tau)
        d = r0 * rnd.uniform(1.3, 2.4)
        torroes.append((c + math.cos(a) * d, c + math.sin(a) * d, rnd.uniform(1.5, 4.5) * n / 256))
    alpha = [[0.0] * n for _ in range(n)]
    brilho = [[0.0] * n for _ in range(n)]
    for y in range(n):
        for x in range(n):
            dx, dy = x + 0.5 - c, y + 0.5 - c
            d = math.hypot(dx, dy)
            th = math.atan2(dy, dx)
            borda = r0 * (1.0 + sum(p * math.sin(k * th + f) for k, p, f in harm))
            # o fundo: escuro no meio, clareando até a borda
            fundo = suave(-1.5, 1.5, borda - d)
            b_fundo = 0.12 + 0.35 * suave(0.0, borda, d) ** 2
            # a borda revirada: um anel de terra logo fora do fundo
            anel = math.exp(-((d - borda * 1.18) / (borda * 0.22)) ** 2) * 0.85
            # os raios da terra jogada, que afinam para fora
            jogada = 0.0
            for ang, comp, larg in raios:
                dif = abs((th - ang + math.pi) % math.tau - math.pi)
                if dif < larg and borda < d < comp:
                    jogada = max(jogada, 0.55 * (1.0 - dif / larg) * (1.0 - (d - borda) / (comp - borda)))
            em_volta = max(anel, jogada, 0.3 * (1.0 - suave(borda, borda * 2.2, d)))
            for gx, gy, gr in torroes:
                em_volta = max(em_volta, 0.8 * suave(-1.0, 1.0, gr - math.hypot(x + 0.5 - gx, y + 0.5 - gy)))
            a = max(fundo, em_volta)
            alpha[y][x] = a
            brilho[y][x] = b_fundo * fundo + 0.9 * (1.0 - fundo)
    return alpha, brilho


def folha(celulas, n):
    px = [[(0.0, 0.0, 0.0, 0.0)] * (2 * n) for _ in range(2 * n)]
    for k, (al, br) in enumerate(celulas):
        ox, oy = (k % 2) * n, (k // 2) * n
        for y in range(n):
            for x in range(n):
                v = br[y][x]
                px[oy + y][ox + x] = (v, v, v, al[y][x])
    return px


def gota(n):
    c = n / 2.0
    r = n * 0.4
    px = []
    for y in range(n):
        linha = []
        for x in range(n):
            d = math.hypot(x + 0.5 - c, y + 0.5 - c)
            a = suave(-1.0, 1.0, r - d)
            luz = math.hypot(x + 0.5 - c * 0.7, y + 0.5 - c * 0.7)
            v = 0.72 + 0.28 * (1.0 - suave(0.0, r * 0.7, luz))
            linha.append((v, v, v, a))
        px.append(linha)
    return px


def main():
    os.makedirs(PASTA, exist_ok=True)
    rnd = random.Random(49)
    n = 256
    gravar(os.path.join(PASTA, "gosma.png"), 2 * n, 2 * n, folha([mancha(rnd, n) for _ in range(4)], n))
    gravar(os.path.join(PASTA, "marca.png"), 2 * n, 2 * n, folha([marca(rnd, n, k >= 2) for k in range(4)], n))
    gravar(os.path.join(PASTA, "gota.png"), 64, 64, gota(64))
    rc = random.Random(1206)  # (a sua semente: as três de antes não mudam)
    gravar(os.path.join(PASTA, "cratera.png"), 2 * n, 2 * n, folha([cratera(rc, n) for _ in range(4)], n))


if __name__ == "__main__":
    main()
