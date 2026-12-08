#!/usr/bin/env python3
"""A sonda e o drone de hoje em vistas retas (docs/VISUAL-SONDA.md): junta as fotos do bot em duas folhas.

Antes: godot --path . -- --foto-sonda --vistas  (as fotos e as medidas em tools/capturas/vistas/)
Rodar: python3 tools/folha_vistas.py  ->  tools/capturas/vistas_sonda.png e vistas_drone.png
"""
import json
import os
import subprocess

AQUI = os.path.dirname(os.path.abspath(__file__))
PASTA = os.path.join(AQUI, "capturas", "vistas")
SAIDA = os.path.join(AQUI, "capturas")
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
VISTAS = [("frente", "Frente"), ("costas", "Costas"), ("topo", "Topo (a frente para cima)"),
          ("direita", "Direita (a frente à direita)"), ("esquerda", "Esquerda (a frente à esquerda)")]
QUADRO = 420
MARGEM = 24

CSS = """
body { margin: 0; background: #1b1e23; color: #d9dde3; font-family: -apple-system, 'Helvetica Neue', sans-serif; }
.folha { padding: %dpx; }
h1 { font-size: 30px; margin: 0 0 4px 0; font-weight: 700; }
.sub { font-size: 16px; color: #9aa3ad; margin-bottom: 18px; }
h2 { font-size: 19px; margin: 14px 0 8px 0; font-weight: 600; }
h2 span { color: #9aa3ad; font-weight: 400; font-size: 15px; }
.linha { display: flex; gap: 12px; }
.quadro { width: %dpx; }
.foto { width: %dpx; height: %dpx; background: #2f343b; position: relative; overflow: hidden; border-radius: 6px; }
.foto img { position: absolute; left: 50%%; top: 50%%; transform: translate(-50%%, -50%%); }
.regua { position: absolute; left: 14px; bottom: 14px; font-size: 13px; color: #c8ced6; }
.regua div { height: 6px; background: #e8a33c; margin-bottom: 4px; border-radius: 1px; }
.nome { font-size: 16px; margin-top: 6px; }
""" % (MARGEM, QUADRO, QUADRO, QUADRO)


def medida(m):
    return ("%.2f" % m).replace(".", ",") + " m"


def linha(prefixo, lado, lado_quadro, regua_m):
    """Cinco vistas; `lado` é o lado da foto em metros, `lado_quadro` o do quadro (a mesma escala nas linhas)."""
    px = QUADRO * lado / lado_quadro
    por_m = QUADRO / lado_quadro
    regua = "%s" % (("%d cm" % round(regua_m * 100)) if regua_m < 1 else ("%d m" % regua_m))
    html = ['<div class="linha">']
    for vista, nome in VISTAS:
        html.append('<div class="quadro"><div class="foto"><img src="%s_%s.png" width="%d" height="%d">'
                    '<div class="regua"><div style="width:%dpx"></div>%s</div></div>'
                    '<div class="nome">%s</div></div>' % (prefixo, vista, px, px, round(por_m * regua_m), regua, nome))
    html.append("</div>")
    return "\n".join(html)


def dimensoes(c):
    # a caixa no quadro da sonda: x largura, y altura, z comprimento
    return "%s de comprimento × %s de largura × %s de altura" % (medida(c[2]), medida(c[0]), medida(c[1]))


def salvar(nome, corpo, largura, altura):
    html_caminho = os.path.join(PASTA, nome + ".html")
    png = os.path.join(SAIDA, nome + ".png")
    with open(html_caminho, "w") as arq:
        arq.write('<!doctype html><html><head><meta charset="utf-8"><style>%s</style></head><body>'
                  '<div class="folha">%s</div></body></html>' % (CSS, corpo))
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", f"--screenshot={png}", f"--window-size={largura},{altura}",
                    "file://" + html_caminho], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("FOLHA", png)


def main():
    with open(os.path.join(PASTA, "vistas.json")) as arq:
        m = json.load(arq)
    largura = MARGEM * 2 + QUADRO * 5 + 12 * 4
    # a sonda: as duas linhas na mesma escala (a do quadro maior)
    cr, co, dr = m["sonda_crua"], m["sonda_completa"], m["drone"]
    lado = max(cr["lado"], co["lado"])
    corpo = ['<h1>A sonda hoje</h1><div class="sub">Vistas retas, sem perspectiva, tiradas do jogo com luz de '
             'estúdio; as duas linhas na mesma escala (a régua laranja). O drone vai encaixado no peito.</div>',
             '<h2>Como começa <span>uma metralhadora na torre · %s</span></h2>' % dimensoes(cr["caixa"]),
             linha("sonda_crua", cr["lado"], lado, 1.0),
             '<h2>Com tudo instalado <span>2ª metralhadora, foguetes, canhão, morteiros, minas, lança-chamas, '
             'aranha e drones de apoio · %s</span></h2>' % dimensoes(co["caixa"]),
             linha("sonda_completa", co["lado"], lado, 1.0)]
    salvar("vistas_sonda", "\n".join(corpo), largura, 1172)
    corpo = ['<h1>O drone hoje</h1><div class="sub">Vistas retas, sem perspectiva, com a mesma luz: a mente A '
             'da prancha (casco de chapas, sem a antena), o olho no tubo de lente na frente, os dois jatos atrás '
             'embaixo e o escâner no fundo; %s.</div>' % dimensoes(dr["caixa"]),
             linha("drone", dr["lado"], dr["lado"], 0.2)]
    salvar("vistas_drone", "\n".join(corpo), largura, 600)


if __name__ == "__main__":
    main()
