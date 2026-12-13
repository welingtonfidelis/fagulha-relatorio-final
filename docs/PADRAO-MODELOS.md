# O padrão dos modelos 3D

A régua de acabamento dos modelos do jogo. Ela saiu da base refeita em Blender (relatório §221), que ele aprovou
("um trabalho muito bom na mudança da textura e detalhes", 2026-12-10). As peças, os materiais e a exportação estão
no kit comum `tools/kit_blender.py` (relatório §222); `tools/base_blender.py` é o exemplo completo de uso.

## 1. Quando vale

- **Modelo novo:** nasce no kit. O chanfro e o painel saem de graça das peças, então não é "lustrar antes da hora".
  A forma continua passando antes pela folha 2D com três caminhos.
- **Modelo que já existe:** só é refeito nesta régua quando ele liberar o acabamento daquela coisa. A regra dele
  segue: diversão antes de lustrar, a arte por último (P6).
- **Fora daqui:** a RECON-02 (`tools/recon02_glb.py`, cor e aspereza nos vértices; as peças da sonda da folha
  dele vêm do `tools/sonda_fable.py`, relatório §298 e §299) e os lugares de estudo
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
- **A fauna** (relatório §310) usa o mesmo kit, um script por bioma: `tools/fauna_<bioma>.py` faz um `.glb` por
  bicho em `assets/fauna/<bioma>/<id>.glb`, com um nó por parte que mexe, e `tools/sons_fauna_<bioma>.py` faz os sons.
  O jeito de cada bicho é um script em `scripts/mundo/fauna/<id>.gd` (herda `EspecieFauna`); o jogo veste os
  materiais pelo `LugaresVisual._material_bioma`. Bot: `--foto-sonda --fauna-especie --especie=<id>`.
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
- **As peles** (relatório §239–§240): cada material `alto_*` junta quatro texturas. O `tools/kit_alta.py` as
  declara (`PELES`) e gera o `scripts/jogo/peles_alto.gd` com as médias medidas, que o `LugaresVisual` lê.
- **As máscaras na cor dos vértices** (`Col`):
  - R mistura as duas texturas do corpo (`a` e `b`);
  - G põe a terceira (`c`: as manchas, o musgo, o limo, a geada);
  - B é a oclusão pelos raios;
  - A é o pé (`pe`: a areia, a lama, a neve).
- **O tingimento:** cada textura é dividida pelo brilho médio dela e multiplicada pela cor do jogo, então a foto dá
  o desenho e a paleta dá a cor. O pé usa a cor do chão do planeta.
- **As peças miúdas chapadas:** a exportação guarda o liso de cada face. Os sinais e as placas de gelo saem
  chapados; lisos, os sinais finos pareciam varetas.
- **O fundo dos furos vem escuro de dia** na cor dos vértices: o jogo não tem a sombra do Cycles lá dentro. O brilho
  da noite é o do nome do material (`noite_*`).
- **O corpo sólido à parte:** o nó `Colisao` é a forma sem subdivisão, com 1/4 dos triângulos, e não se desenha. A
  malha densa tem nome terminado em `_alto` e o `LugaresVisual.solido` a pula.
- **Montes de areia ficam fora do jogo:** a cor deles nunca bate com a do chão do planeta, e a borda vira mancha. O
  pé do osso é que se cobre de areia pela máscara A.
- **A folha:** três caminhos renderizados no Cycles, com as mesmas texturas, a sonda para a escala e três vistas cada
  (`tools/ossada_alta.py`). O caminho escolhido vai ao jogo pelo mesmo arquivo (`-- jogo`).
- **O kit** (`tools/kit_alta.py`, relatório §239): as peles, o `Marco` com as partes e as máscaras, a cena de cada
  bioma no Cycles, a folha e a exportação. Os marcos novos usam o kit (`tools/marcos_alta.py`); a ossada ficou no
  arquivo dela.
- **Os furos** (tocas, bocas): a malha furada de verdade e o fundo como a metade de trás de uma bola, virada do
  avesso, para que o fundo fique na própria sombra. Uma bola inteira no furo aparece como um disco.

Custo no Mac (`--foto-sonda --custo-lugares`, semente 12), no quadro com o marco à vista:
- a ossada: +1,3 ms (6,3 contra 5,0);
- a catedral: +0,3 ms;
- o círculo: +0,5 ms;
- a cabeça: +0,6 ms (relatório §240).

## 8. Os lugares de estudo em alta (relatório §242)

Os achados e as perguntas seguem o §7, com estas diferenças:
- **Os arquivos:**
  - `tools/achados_alta.py` monta e exporta;
  - `tools/achados_comuns.py` tem os sete comuns, com a rocha trocada pelo bioma;
  - `tools/achados_biomas.py` tem os próprios do gelo, da floresta e do alagado;
  - os do deserto saem das folhas do §241 (`ESCOLHA`).
- **Os comandos** (Blender em segundo plano, `--python tools/achados_alta.py --`):
  - `previa <bioma> [tipos]` faz a foto no Cycles de cada um, em `tools/capturas/achados_alta/<bioma>/`;
  - `jogo <bioma> [tipos]` exporta `assets/lugares/<bioma>/<tipo>_alto.glb` e as medidas em
    `tools/achados_alta.json`.
  - Depois, rode `python3 tools/lugares_glb.py`. Ele mexe sem motivo nos `alagado/nave_*.glb`: volte esses três
    com o `git checkout`.
  - Por fim, importe no Godot.
- **O orçamento:** 22 mil triângulos (`Marco.alvo`): o kit desbasta todas as partes na mesma razão até caber. A
  colisão tem 5 mil (`col_alvo`).
- **O que fica do glb antigo:** o chão pintado. O vapor da noite e o gás ficam só onde o modelo pede (`manter`).
- **Ver através:** o material `transl_<cor>` sai com o alfa (`ALFA`, 0,45 por padrão) e a mistura ligada, como o
  bloco de gelo do inseto preso.
- **Conferir no jogo:** `--foto-sonda --lugares --bioma=<b> --semente=12 --tipo=a,b,c` fotografa vários de uma vez.

## 9. Os ninhos e a queda em alta (relatório §243)

Seguem o §7 e o §8, com estas diferenças:
- **Os ninhos da horda** (`tools/ninhos_alta.py`):
  - `previa [tipos]` faz a foto no Cycles em `tools/capturas/ninhos_alta/`;
  - `jogo [tipos]` exporta `assets/ninhos/<tipo>_<v>.glb`, duas variações de cada tipo (toca, colmeia, planta);
  - o modelo é feito com o ângulo do ninho em 0, e o `Ninhos` gira pelo `ang`;
  - a cratera das bocas é a do `Mundo.cratera`, a mesma conta; na prévia ela vem no chão da folha
    (`KA.RELEVO_EXTRA`);
  - o que acende é `luz_ff611f`, trocado no jogo pelo `ninho_brasa.gdshader`, que acorda com o ninho;
  - as peles `alto_ninho_*` são tingidas pelo bioma no jogo (`Ninhos._tintas`);
  - o caído escurece pelo `morto` do `marco_alto.gdshader`;
  - o corpo sólido sai da `Colisao` (a toca não tem).
- **A queda** (`tools/quedas_alta.py`):
  - `jogo [biomas]` exporta o chão em volta dos destroços (`assets/destrocos/<bioma>_<v>.glb`, duas variações) e o
    da nave (`assets/lugares/<bioma>/nave_<q>_alto.glb`), e põe as medidas da nave no `tools/achados_alta.json`;
  - o destroço é feito com a sonda no meio e a frente em -Z; o jogo gira pelo rumo dela e deita no relevo;
  - o glb do lugar da nave guarda o enfeite do bioma e perde só o grupo "queda" (`manter` com "enfeite");
  - depois, rode `python3 tools/lugares_glb.py`; agora os `alagado/nave_*.glb` mudam de verdade.
- **As peles novas:** a carne, a quitina, o barro, a casca e a folha dos ninhos; a terra, a lama, a sucata e o chão
  queimado da queda. A sucata usa duas texturas CC0 novas do Poly Haven: `rusty_metal_02` e `rust_coarse_01`.

## 10. O chão e a flora em alta (relatório §244)

- **O chão** (`tools/chao_alta.py`, no Blender em segundo plano):
  - são quatro texturas de foto por bioma (CC0, Poly Haven), nas camadas `plano`, `mancha`, `cascalho` e `rocha`;
  - elas são passadas ao formato do Terrain3D em `assets/chao/<bioma>/<camada>_albedo.webp` (a cor quase sem tinta,
    com a altura no alfa) e `_normal.webp` (a aspereza no alfa);
  - o mapa de cor do planeta continua pintando por cima, como no chão antigo;
  - o tamanho de cada textura no chão vai em `scripts/mundo/chao_alto.gd` (`ChaoAlto.D`), escrito pela ferramenta;
  - quem escolhe a camada de cada ponto é o `Mundo.textura`, pelas mesmas manchas do mapa de cor, de 2 em 2 m;
  - as `.import` das texturas do chão precisam de `mipmaps/generate=true` e `detect_3d/compress_to=0`: o Terrain3D
    junta todas num arranjo e pede o mesmo formato.
- **A flora** (`tools/flora_alta.py`):
  - `jogo [bioma ou bioma/tipo]` exporta `assets/flora/<bioma>/<tipo>.glb`, uma malha só por modelo (`Flora`), uma
    superfície por pele ou luz, sem a `Colisao`;
  - os tipos têm os nomes do `Flora` (`"nome"` em cada `_espalhar`); `Flora.APELIDOS` reaproveita um modelo (as
    costelas grandes, a árvore da serra, o cristal da serra, as pedras da serra);
  - o tamanho é o da malha antiga, que a colisão sai da caixa do desenho;
  - as peles são as dos lugares de estudo do mesmo bioma, e as luzes (`luz_*`) ficam sempre acesas, como antes;
  - os miúdos (seixos, folhas, juncos, lírios, bulbos, raízes) ficam abaixo de 450 triângulos, que vão às dezenas de
    milhares pelo mapa;
  - o LOD é o da importação do Godot, escolhido por bloco do `MultiMesh`.
- **O bot:** `--foto-sonda --paisagem --bioma=<b>` fotografa o chão de perto e de longe, a encosta, a vista, cada
  tipo de planta (a cópia mais perto da base) e a noite, e conta as cópias e os triângulos de cada tipo.

## 11. A pele da sonda e do drone (relatório §248)

A sonda e os drones saem do `tools/recon02_glb.py` (a cor e a aspereza nos vértices). A pele vai **por cima** disso,
sem trocar a cor das peças:
- **A foto:** uma textura CC0 de chapa pintada (`assets/armaduras/texturas`, a fonte em `tools/texturas`) projetada
  pelos três eixos no espaço da máquina parada (`chapa_pele.gdshader`). O brilho dela dividido pela média multiplica
  a cor da peça; a aspereza e o relevo também vêm dela.
- **As quinas gastas, sem imagem assada:** o exportador grava no UV a distância até a quina viva (`QUINAS`). Cada face
  vira um leque do centro; não contam a emenda com outra peça, a dobra suave nem o degrau baixo (§248).
- Hoje estão em `QUINAS` a sonda, o drone escaneador e os destacáveis. Um modelo novo entra pelo nome ali, e o
  `Andador.vestir` veste a pele sozinho em toda peça que traz as quinas no UV.


## 12. A fenda das fissuras (relatório §251–§252)

Um modelo que **abre o chão**. O Terrain3D é furado em cima dele (o bit 2 do controle) e o modelo traz o resto:
- **A saia:** cobre a beira do furo, porque o Terrain3D tira os triângulos em volta de cada ponto furado, até 1,42 m.
  Ela é sólida.
- **A tampa:** a parte `SoColisao*`, que só entra no corpo sólido.
- **O pé das peles** vira a textura do chão do bioma no jogo (`Base._fenda_saia`).
- **A borda da saia** some em manchas (`fenda_saia.gdshader`, a variante do `marco_alto` com `discard`). O `discard`
  fica só nela: custaria a todos os modelos em alta.
- Os planos que passam por baixo do chão (o gelo e a água dos lagos) precisam do furo também
  (`fendas.gdshaderinc`).
