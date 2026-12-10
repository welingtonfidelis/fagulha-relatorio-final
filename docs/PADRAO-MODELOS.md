# O padrão dos modelos 3D

A régua de acabamento dos modelos do jogo. Ela saiu da base refeita em Blender (relatório §221), que ele aprovou
("um trabalho muito bom na mudança da textura e detalhes", 2026-12-10). As peças, os materiais e a exportação estão
no kit comum `tools/kit_blender.py` (relatório §222); `tools/base_blender.py` é o exemplo completo de uso.

## 1. Quando vale

- **Modelo novo:** nasce no kit. O chanfro e o painel saem de graça das peças, então não é "lustrar antes da hora".
  A forma continua passando antes pela folha 2D com três caminhos.
- **Modelo que já existe:** só é refeito nesta régua quando ele liberar o acabamento daquela coisa. A regra dele
  segue: diversão antes de lustrar, a arte por último (P6).
- **Fora daqui:** a RECON-02 (`tools/recon02_glb.py`, cor e aspereza nos vértices) e os lugares de estudo
  (`tools/lugares_glb.py`) têm o pipeline deles. Passam para o kit só quando forem refeitos: os marcos dos biomas
  já passaram, pelo kit orgânico (§6).

## 2. Como rodar

```
/Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python tools/<gerador>.py
```

O gerador importa o kit (`sys.path.insert(0, pasta de tools)` e `from kit_blender import *`), monta uma lista de
`NoBuilder` e chama `exportar_modelo(nome, construir, pasta)`. O resumo impresso traz nós, polígonos, superfícies e
o tamanho do arquivo.

- **Coordenadas:** as do Godot (Y para cima, -Z é a frente, +X a direita). O kit converte na exportação.
- **Um nó por parte que se move** (porta, pata, braço, antena que gira), com o pivô no eixo. As marcas que o jogo
  procura pelo nome (jatos, pés, bicos) são nós vazios (`vazio=True`).
- **O que não se move fica num nó só.** Cada material usado num nó é uma superfície, e cada superfície é uma chamada
  de desenho no jogo (mais outra na sombra).

## 3. A régua

**Toda peça passa pelo kit** (`box`, `cyl`, `prism`, `strut`, `loft_rings`, `esfera`, `torre_trelica`,
`prato_parabolico`). Nada de cubo cru.

| O quê | Como |
|---|---|
| Quina chanfrada | bevel de 1 segmento nas arestas acima de ~35° (cilindro 45°, prisma 40°): 1–2 cm em luzes e tubos finos, 3 cm por padrão, 4–6 cm nos volumes grandes. O kit limita a 42% do lado menor. |
| Painel de chapa | `inset` de 0,14–0,20 m nas faces acima de 0,4–0,6 m², 2 cm para dentro: dá as linhas de painel. |
| Quinas duras, curvas lisas | a exportação separa as arestas acima de 48°; cilindros e esferas lisos com as tampas retas. |
| Silhueta em camadas | volume principal + cinta de acabamento (ouro, grafite ou laranja) + faixa de luz. Nada de face lisa sem função. |
| Toda face grande tem um papel | porta, radiador com aletas, tanque, painel de serviço, janela. A nave: a frente é a porta, os lados são radiadores, as diagonais tanques com manta dourada, as costas o painel de serviço. |
| Detalhe secundário | tubos (`cyl` de 9 cm em metal), aletas, tanques esféricos, treliças, antenas, pistões. |
| Proporção | as peças finas (pernas, escoras, tubos) são finas de verdade: é o que separa "industrial" de "bloco". |

**Os materiais são os nomes do `Andador._material`** (scripts/jogo/andador.gd). O jogo troca cada um pela chapa
dele; as cores do kit são só a prévia no Blender.

- **Chapa:** casco, escuro, grafite, laranja, metal, ouro, solar, vidro, furo, borracha, ferrugem.
- **Faixa listrada:** listras.
- **Luz:** luz_azul, luz_fogo, luz_RRGGBB (qualquer cor), cristal.
- **Da base:** impresso (a casca dos prédios, trocada pelo `impresso.gdshader`).

Um material novo entra nos dois lugares: no `MATS`/`CORES_PREVIA` do kit e no `match` do `Andador._material`.

**Nada de textura em atlas nem de cor assada em imagem.** O teste da nave caída com atlas (2026-12-10) foi
recusado e desfeito. A cor vem do material e do shader da chapa, que já cuida da sujeira, da poeira e do desgaste.

## 4. O orçamento

- **Triângulos:** até 15 mil por modelo (o mesmo teto dos lugares, VISUAL-LUGARES §10). A base toda tem uns 45 mil.
- **Superfícies:** até ~20 por modelo. Acima disso, juntar as peças paradas num nó só. O extrator (53, três no mapa)
  e a nave (40) já passam. Os 60 fps no PC (com o L8, relatório §220–§221) ficam para quando os
  modelos forem refeitos em maior qualidade (ele, 2026-12-10).
- **Conferir:** o resumo do kit na exportação, e no jogo o bot `--foto-sonda --custo-lugares` (chamadas e
  triângulos por vista).

## 5. Como conferir

- **Antes e depois no jogo:** o bot de fotos do modelo (`--foto-sonda --base`, `--lugares`...) nas duas versões, no
  mesmo planeta (`--bioma=deserto --semente=12`: sol forte, os detalhes aparecem). Cada versão numa cópia do
  projeto, como na §221.
- **A forma:** o resumo da exportação. Refazer com o kit tem que dar os mesmos nós, posições e contagens por
  material; os bytes do .glb mudam a cada exportação, mesmo sem mudança nenhuma.

## 6. O kit orgânico (os lugares de estudo)

Os bichos, as pedras, o barro, o gelo e a areia não são hard-surface: o chanfro e o painel não servem. O par do kit
para eles é `tools/kit_organico.py` (relatório §236), usado por `tools/marcos_blender.py`.

- **A forma:** `tubo` (o tubo por uma curva, com o raio de cada ponto, a seção achatada e o bico: osso, costela,
  chifre, garra, cipó), `aneis` (o loft com ruído: o crânio, a torre de barro, o monólito), `bolha` (a pedra, o
  torrão), `monte` (a areia e a neve que o vento empurrou, que chegam ao chão sem degrau), `lamina` (o caco pontudo
  de gelo, a folha), `laje` (a placa quebrada). As curvas: `catmull` e `bezier`.
- **A cor vai nos vértices** (o atributo "Col", na cor da folha, com a aspereza no alfa), no material `pecas`, como
  no resto dos lugares; o que brilha sempre vai em `luz_<cor>`, o que acende de noite em `noite_<cor do dia>` (com o
  brilho da noite da folha no material). `cor_fn` dá a pintura comum: a cor da folha do bioma, o gasto pelo ruído, a
  terra subindo do chão e a poeira ou a neve nas faces de cima.
- **A sombra de contato** (`sombrear`): cada vértice escurece pela parte do céu que outra peça ou o chão tapa. É o que
  separa a peça do chão e dá fundo às órbitas, às tocas e às juntas, e o jogo não tem isso nos lugares.
- **O lugar continua dividido:** o chão pintado e o enfeite comum do bioma (as árvores, os fungos, os juncos, a água)
  saem do `tools/lugares_glb.py`; o marco sai do Blender em `<bioma>/marco.glb`, e o jogo junta os dois. No jogo o
  marco deita no relevo e ganha o corpo sólido como o resto do lugar.
- **O orçamento** é o dos lugares: 15 mil triângulos no lugar todo (o marco do Blender e o arquivo do lugar juntos),
  conferidos pelo bot `--foto-sonda --lugares --tipo=<tipo>`, que nos marcos tira também a vista de perto do ponto de
  leitura.

## 7. Os marcos em alta: texturas de foto (relatório §238)

Ele liberou os marcos das regras de cima ("está livre das regras técnicas", 2026-12-10). Disse que a qualidade
anterior era culpa da trava e aprovou a ossada em alta. Para os marcos (dois por planeta), vale:
- **Texturas de foto de licença CC0**, como as do Poly Haven e do ambientCG, em 1k:
  - a fonte fica em `tools/texturas/<nome>/`, fora do Godot, com o `LICENCA.txt`;
  - a cópia do jogo fica em `assets/lugares/texturas/` (cor, relevo `nor_gl` e aspereza), importada com a compressão
    de vídeo, os mipmaps e o relevo como mapa de normal.
  - A textura não usa UV: o shader `marco_alto.gdshader` a projeta pelos três eixos no espaço do modelo. Nada de
    atlas nem de cor assada numa imagem.
- **A malha densa:** o kit orgânico com mais lados, a subdivisão e o relevo do ruído aplicados no Blender, depois o
  desbaste (Decimate) para uns 100 mil triângulos. O LOD da importação faz o resto.
- **As máscaras na cor dos vértices** (`Col`):
  - R mistura as duas texturas;
  - G são as manchas;
  - B é a oclusão pelos raios;
  - A é a areia, no pé e em cima.
- **O tingimento:** cada textura é dividida pelo brilho médio dela e multiplicada pela cor do jogo, então a foto dá
  o desenho e a paleta dá a cor. A areia usa a cor do chão do planeta.
- **O corpo sólido à parte:** o nó `Colisao` é a forma sem subdivisão, com 1/4 dos triângulos, e não se desenha. A
  malha densa tem nome terminado em `_alto` e o `LugaresVisual.solido` a pula.
- **Montes de areia ficam fora do jogo:** a cor deles nunca bate com a do chão do planeta, e a borda vira mancha. O
  pé do osso é que se cobre de areia pela máscara A.
- **A folha:** três caminhos renderizados no Cycles, com as mesmas texturas, a sonda para a escala e três vistas cada
  (`tools/ossada_alta.py`). O caminho escolhido vai ao jogo pelo mesmo arquivo (`-- jogo`).

Custo da ossada no Mac (`--custo-lugares`, deserto, semente 12): +1,3 ms no quadro com ela à vista (6,3 contra 5,0).
