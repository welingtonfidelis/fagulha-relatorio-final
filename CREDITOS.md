# Créditos

O que é do próprio projeto (código, insetos, sonda, as texturas do chão feitas por `tools/texturas_chao.gd` e textos) está sob a licença MIT: veja `LICENSE`. O material
de terceiros segue a licença dele.

## Código e ferramentas

- **Godot Engine** 4.7 (https://godotengine.org), licença MIT. As licenças da Godot e dos componentes dela vão
  junto da build.
- **godot-cpp** (https://github.com/godotengine/godot-cpp), licença MIT: a ligação do enxame em C++ com a
  Godot.
- **Terrain3D** 1.1.0, de Cory Petkovsek, Roope Palmroos e colaboradores
  (https://github.com/TokisanGames/Terrain3D), licença MIT: o chão. A licença fica em
  `addons/terrain_3d/LICENSE.txt`.

## Do Fagulha

A câmera, os efeitos das armas e a interface vêm do jogo *Fagulha: Em Busca do Sossego*, do mesmo autor, sob a
licença MIT (o robô de lá saiu do jogo). Os sons e as texturas de terceiros que vieram com eles estão listados abaixo.

### Sons com crédito obrigatório (CC-BY)

Os sons vieram prontos do Fagulha (`assets/sons/`), montados lá por `tools/montar_sons.py` a partir destas
gravações do [OpenGameArt](https://opengameart.org), baixadas em 2026-11-15:

| Obra | Autor | Licença | Onde entra |
|---|---|---|---|
| [Wind Loop](https://opengameart.org/content/wind-loop) | AntumDeluge, a partir de uma gravação de InspectorJ | [CC-BY 3.0](https://creativecommons.org/licenses/by/3.0/) | `vento_loop.wav`, o vento da descida |
| [Nature Sounds Pack](https://opengameart.org/content/nature-sounds-pack) | Antoine Goumain (Antoinemax) | [CC-BY 4.0](https://creativecommons.org/licenses/by/4.0/) | o capim em `pouso_pesado.wav` |

### Sons de domínio público (CC0), com agradecimento

| Obra | Autor | Onde entra |
|---|---|---|
| [Rocket Engine](https://opengameart.org/content/rocket-engine) | theMinesAreShakin | o ronco de `motor_loop.wav` |
| [Sci-Fi Sounds](https://opengameart.org/content/sci-fi-sounds) | Kenney (kenney.nl) | os chiados de propulsor em `motor_loop.wav`; o grave e o metal de `golpe_chao` e `pouso_pesado.wav` |
| [Metal Impact Sounds](https://opengameart.org/content/metal-impact-sounds) | BMacZero | o baque de `pouso_pesado.wav` e `golpe_chao.wav` |
| [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2) | rubberduck | a pedra de `golpe_chao.wav` |

Os outros sons do Fagulha são dele mesmo, feitos por síntese, sem gravação de terceiros: o `religar`
(`tools/gerar_sons.py` de lá) e os de arma `missil_sai`, `explosao_*`, `trava` e `sem_municao` (`tools/sons_arena.py`
de lá).

### Modelos e imagens

- O andador pesado (`assets/armaduras/andador.glb`) é do próprio projeto, modelado por script no Blender
  (`tools/andador.py`).
- Os lugares de pesquisa (`assets/lugares/sonda.glb`, `ossada.glb`, `cristal.glb`, `ninho.glb`, `pedra.glb` e
  `resina.glb`) são do próprio projeto, modelados por script no Blender (`tools/lugares.py`), sem nada baixado.
- Partículas de explosão, clarão e laser (`assets/fx/kenney/`): Kenney Particle Pack, de Kenney
  (www.kenney.nl), licença Creative Commons Zero (CC0).
- Imagens dos botões do controle, do teclado e do mouse (`assets/ui/botoes/`): Input Prompts 1.5a, de Kenney
  (www.kenney.nl), CC0. Baixado de https://kenney.nl/assets/input-prompts em 2026-11-19.

## Sons baixados para a sonda

Gravações do [OpenGameArt](https://opengameart.org), baixadas em 2026-12-08 e montadas por
`tools/sons_de_fora.py` (cortadas, niveladas e, no coro da onda, desaceleradas e somadas; `docs/SONS.md` §10).

### Com crédito obrigatório (CC-BY)

| Obra | Autor | Licença | Onde entra |
|---|---|---|---|
| [Transmission](https://opengameart.org/content/transmission) | needforbleed | [CC-BY 3.0](https://creativecommons.org/licenses/by/3.0/) | `transmissao.wav`: o começo e o fim da transmissão |
| [Spider Chattering](https://opengameart.org/content/spider-chattering) | spookymodem | [CC-BY 3.0](https://creativecommons.org/licenses/by/3.0/) | o coro de `onda_chega_1.wav` e `onda_chega_2.wav`, a onda que chega |

### Domínio público (CC0), com agradecimento

| Obra | Autor | Onde entra |
|---|---|---|
| [Electricity Sound Effects](https://opengameart.org/content/electricity-sound-effects-0) | BMacZero | `drone_dano_1.wav` e `drone_dano_2.wav`: as faíscas do drone mordido |
| [Electricity Game Sound Pack](https://opengameart.org/content/electricity-game-sound-pack) | faxcorp | `drone_dano_3.wav` e `drone_dano_4.wav`: os golpes elétricos do drone mordido |
| [Short alarm](https://opengameart.org/content/short-alarm) | yd | `drone_alarme.wav`: o drone quase caindo |
| [Interface Sounds](https://opengameart.org/content/interface-sounds) | Kenney (kenney.nl) | `drone_ferido.wav` (o `error_005`): o drone abaixo de metade da vida |
| [Alarm](https://opengameart.org/content/alarm-1) | EZduzziteh | `sonda_alarme.wav`: a sonda quase caindo |
| [Insect or alien scream](https://opengameart.org/content/insect-or-alien-scream) | qubodup | o guincho de `onda_chega_1.wav` e `onda_chega_2.wav` |

## As vozes dos insetos

Gravações do [Freesound](https://freesound.org), todas de domínio público (CC0), escolhidas e ouvidas antes em
2026-12-16, baixadas como prévia de 128 kbps e montadas por `tools/vozes_insetos.py` (cortadas, niveladas e, por
espécie, em outro tom; relatório §343). Os arquivos são `assets/sons/voz_<inseto>_<fala>_<n>.wav`.

| Obra | Autor | Onde entra |
|---|---|---|
| [Calls Beyond Earth](https://freesound.org/people/Resaural/sounds/466871/) | Resaural | o grito de longe e o ganido do corredor |
| [Snarling Alien](https://freesound.org/people/el_boss/sounds/631985/) | el_boss | a ameaça de perto do corredor |
| [Monster screech](https://freesound.org/people/Khrinx/sounds/565024/) | Khrinx | o grito de longe e o ganido do couraçado |
| [CyclopsMonster](https://freesound.org/people/jonccox/sounds/191809/) | jonccox | a ameaça de perto do couraçado e da matriz |
| [grazer_call](https://freesound.org/people/slugzilla/sounds/157818/) | slugzilla | o grito de longe e o ganido da matriz |
| [Alien Monster Digital Scream](https://freesound.org/people/CVLTIV8R/sounds/847651/) | CVLTIV8R | as vozes do zumbidor |
| [Creature Monster Alien Vocal FX](https://freesound.org/people/CVLTIV8R/sounds/803044/) | CVLTIV8R | as vozes do cuspidor |
| [Spider Call](https://freesound.org/people/taure/sounds/362780/) | taure | as vozes do rastejador |

## Os trovões

Gravações do [Freesound](https://freesound.org), todas de domínio público (CC0), escolhidas e ouvidas antes em
2026-12-18, baixadas como prévia de 128 kbps e montadas por `tools/trovoes.py` (relatório §357.1). Cada uma dá três
trovões: de perto (inteira), de meia distância (abafada e com eco) e de longe (só o ronco grave). Os arquivos são
`assets/sons/trovao_<distância>_<n>.wav`.

| Obra | Autor | Onde entra |
|---|---|---|
| [th_loud](https://freesound.org/people/Pingel/sounds/2689/) | Pingel | `trovao_*_1.wav` |
| [Closeup Thunder Strike 01](https://freesound.org/people/loganzsound/sounds/840628/) | loganzsound | `trovao_*_2.wav` |
| [Thunder, crack, pretty close](https://freesound.org/people/TRP/sounds/616992/) | TRP | `trovao_*_3.wav` |

## As músicas de travessia

Seis músicas de [Scott Buckley](https://www.scottbuckley.com.au), todas sob a
[Creative Commons Atribuição 4.0](https://creativecommons.org/licenses/by/4.0/). Ele escolheu as seis em 2026-12-16,
e elas foram baixadas das páginas da biblioteca do autor. Entram como estão (MP3), em `assets/musica/`, e tocam
quando a sonda anda um tempo sem luta (relatório §345).

| Obra | Autor | Licença |
|---|---|---|
| ['Memories Of Stone'](https://www.scottbuckley.com.au/library/memories-of-stone/) | Scott Buckley | CC BY 4.0 |
| ['Hymn to the Dawn'](https://www.scottbuckley.com.au/library/hymn-to-the-dawn/) | Scott Buckley | CC BY 4.0 |
| ['Monomyth – The Distant Sun'](https://www.scottbuckley.com.au/library/the-distant-sun/) | Scott Buckley | CC BY 4.0 |
| ['Hiraeth'](https://www.scottbuckley.com.au/library/hiraeth/) | Scott Buckley | CC BY 4.0 |
| ['Shadows and Dust'](https://www.scottbuckley.com.au/library/shadows-and-dust/) | Scott Buckley | CC BY 4.0 |
| ['Permafrost'](https://www.scottbuckley.com.au/library/permafrost/) | Scott Buckley | CC BY 4.0 |

## Deste projeto

Os insetos (a malha em `scripts/enxame/inseto_malha.gd` e o shader `inseto.gdshader`) e o enxame em C++
(`enxame/src/`) são do próprio projeto. A lógica do enxame é um porte do *Outpost 7*, do mesmo autor.

Os sons da Etapa 1 também são do projeto, sintetizados por `tools/sons_etapa1.py` (só Python, sem gravação):
o fim de uma obra (`obra_pronta.wav`) e o sinal perdido da derrota (`sinal_perdido.wav`). Os prédios, o coletor e o drone são feitos de formas simples,
montadas por código (`scripts/jogo/`).

Os sons da Etapa 2 também são do projeto, sintetizados por `tools/sons_etapa2.py`: o ácido do cuspidor
(`acido.wav`), o lança-chamas (`chama.wav`), o escâner (`escaner.wav` e `escaneado.wav`) e a solda do cilindro
(`solda.wav`). A transmissão da antena feita lá soava como telefone e foi trocada por uma gravação (veja "Sons
baixados para a sonda"). Os prédios novos são formas simples montadas por código (os lugares do planeta também eram, até
a §51 do doc).

Os sons e a música do doc §48 também são do projeto, sintetizados por `tools/sons_etapa4.py` (só Python, sem
gravação de terceiros): o estampido da metralhadora das torres (`metralha_*`), o tilintar das cápsulas
(`capsula_*`), os insetos (`enxame_loop`, `zumbido_loop`, `inseto_morre_*`, `inseto_grito_*`, `mordida_*`), a
bala na carne (`carne_*`) e as duas músicas (`musica_calma` e `musica_horda`). Do doc §51, no mesmo arquivo: o
raio do escâner estudando um lugar (`estudo_loop`), o estudo que se perdeu (`estudo_perdido`) e a munição que o
módulo repõe (`municao_repor`).

As imagens do impacto visceral (doc §49) também são do projeto, feitas por código em `tools/texturas_visceral.py`:
as manchas de gosma (`assets/fx/visceral/gosma.png`), as marcas de bala (`marca.png`) e a gota (`gota.png`).
