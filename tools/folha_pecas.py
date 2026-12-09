#!/usr/bin/env python3
"""O corpo da sonda sem as patas e a torre sozinha (ele, 2026-12-09, para rascunhar por cima): uma folha por peça,
com a foto de três quartos e as cinco vistas retas na mesma escala.

Antes: godot --path . -- --foto-sonda --pecas  (as fotos e as medidas em tools/capturas/pecas/)
Rodar: python3 tools/folha_pecas.py  ->  tools/capturas/pecas_conjunto.png (o corpo com a torre), pecas_corpo.png e
pecas_torre.png (e as _cru, de --pecas --cru: sem melhoria nenhuma)
"""
import json
import os
import subprocess

from folha_vistas import CHROME, CSS, MARGEM, QUADRO, SAIDA, dimensoes, linha

PASTA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "capturas", "pecas")
GRANDE = 760

MAIS = """
.topo { display: flex; gap: 28px; align-items: flex-start; margin-bottom: 8px; }
.grande { width: %dpx; height: %dpx; border-radius: 6px; overflow: hidden; background: #2f343b; }
.grande img { width: 100%%; height: 100%%; }
.texto { padding-top: 6px; max-width: 1100px; }
.texto p { font-size: 17px; color: #c8ced6; line-height: 1.5; margin: 0 0 10px 0; }
""" % (GRANDE, GRANDE)

PECAS = {
    "conjunto": ("O corpo com a torre", "Sem as patas (saíram dos quadris para baixo) e sem o drone; a torre na bola, "
                 "nivelada e para a frente. Com tudo instalado: as duas metralhadoras, o canhão e os foguetes na torre; "
                 "os morteiros atrás, o tambor das minas, a doca da aranha e a do drone de apoio no lado, o "
                 "lança-chamas embaixo da frente."),
    "conjunto_cru": ("O corpo com a torre, como começa", "Sem as patas e sem o drone; a torre na bola, nivelada e para "
                     "a frente. Sem melhoria nenhuma: uma metralhadora só (a da direita), o vão do canhão fechado."),
    "corpo": ("O corpo da sonda", "Sem as patas (saíram dos quadris para baixo), sem a torre e sem o drone. Com tudo "
              "instalado: os morteiros atrás, o tambor das minas, a doca da aranha e a do drone de apoio no lado, o "
              "lança-chamas embaixo da frente. Na frente, o encaixe do drone (o peito); em cima, a bola onde a torre "
              "gira e inclina (a parte de cima da bola fica dentro da torre)."),
    "corpo_cru": ("O corpo da sonda, como começa", "Sem as patas, sem a torre, sem o drone e sem melhoria nenhuma: "
                  "as chapas das costas no lugar dos morteiros, sem o tambor das minas, sem as docas da aranha e do "
                  "drone de apoio e sem o lança-chamas. Na frente, o encaixe do drone; em cima, a bola da torre."),
    "torre_cru": ("A torre, como começa", "Uma metralhadora só (a da direita), sem foguetes e sem canhão (o vão fechado "
                  "na frente). O berço da esquerda some até chegar a segunda metralhadora ou os foguetes; fica o pino "
                  "do lado, onde ele encaixa."),
    "torre": ("A torre", "Sozinha, com tudo instalado: as duas metralhadoras nos berços dos lados, o canhão no meio, "
              "as duas caixas de foguetes, o holofote, a antena e a parabólica. A faixa ciano é a da mente."),
}


def folha(nome, m):
    titulo, texto = PECAS[nome]
    corpo = ['<h1>%s</h1>' % titulo,
             '<div class="topo"><div class="grande"><img src="%s_tres_quartos.png"></div>'
             '<div class="texto"><p>%s</p><p>Medidas: %s.</p><p>As vistas de baixo são retas, sem perspectiva, tiradas '
             'do jogo com luz de estúdio; a régua laranja tem 1 m.</p></div></div>' % (nome, texto, dimensoes(m["caixa"])),
             linha(nome, m["lado"], m["lado"], 1.0)]
    largura = MARGEM * 2 + QUADRO * 5 + 12 * 4
    html_caminho = os.path.join(PASTA, "folha_%s.html" % nome)
    png = os.path.join(SAIDA, "pecas_%s.png" % nome)
    with open(html_caminho, "w") as arq:
        arq.write('<!doctype html><html><head><meta charset="utf-8"><style>%s%s</style></head><body>'
                  '<div class="folha">%s</div></body></html>' % (CSS, MAIS, "\n".join(corpo)))
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", f"--screenshot={png}", f"--window-size={largura},{GRANDE + 600}",
                    "file://" + html_caminho], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("FOLHA", png)


def main():
    with open(os.path.join(PASTA, "pecas.json")) as arq:
        m = json.load(arq)
    for nome in PECAS:
        if nome in m:
            folha(nome, m[nome])


if __name__ == "__main__":
    main()
