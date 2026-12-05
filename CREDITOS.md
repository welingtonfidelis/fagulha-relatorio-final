# Créditos

O que é do próprio projeto (código, insetos, robô, as texturas do chão feitas por `tools/texturas_chao.gd` e textos) está sob a licença MIT: veja `LICENSE`. O material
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

O robô, a câmera, as armas e a interface vêm do jogo *Fagulha: Em Busca do Sossego*, do mesmo autor, sob a
licença MIT. Os sons e as texturas de terceiros que vieram com eles estão listados abaixo.

### Sons com crédito obrigatório (CC-BY)

Os sons vieram prontos do Fagulha (`assets/sons/`), montados lá por `tools/montar_sons.py` a partir destas
gravações do [OpenGameArt](https://opengameart.org), baixadas em 2026-11-15:

| Obra | Autor | Licença | Onde entra |
|---|---|---|---|
| [Wind Loop](https://opengameart.org/content/wind-loop) | AntumDeluge, a partir de uma gravação de InspectorJ | [CC-BY 3.0](https://creativecommons.org/licenses/by/3.0/) | `vento_loop.wav`, o vento do voo |
| [Jet Engine Takeoff](https://opengameart.org/content/jet-engine-takeoff) | dklon | [CC-BY 3.0](https://creativecommons.org/licenses/by/3.0/) | `decolagem.wav` |
| [Nature Sounds Pack](https://opengameart.org/content/nature-sounds-pack) | Antoine Goumain (Antoinemax) | [CC-BY 4.0](https://creativecommons.org/licenses/by/4.0/) | o capim em `pouso_leve.wav` e `pouso_pesado.wav` |

### Sons de domínio público (CC0), com agradecimento

| Obra | Autor | Onde entra |
|---|---|---|
| [Rocket Engine](https://opengameart.org/content/rocket-engine) | theMinesAreShakin | o ronco de `motor_loop.wav` e `arrancada_loop.wav` |
| [Sci-Fi Sounds](https://opengameart.org/content/sci-fi-sounds) | Kenney (kenney.nl) | os chiados de propulsor em `motor_loop`, `arrancada_loop`, `pulo_duplo` e `esquiva.wav`; o grave e o metal de `golpe_chao` e `pouso_pesado.wav` |
| [Metal footsteps on concrete](https://opengameart.org/content/metal-footsteps-on-concrete) | Thimras | a pisada metálica de `pouso_leve.wav` |
| [Metal Impact Sounds](https://opengameart.org/content/metal-impact-sounds) | BMacZero | o baque de `pouso_pesado.wav` e `golpe_chao.wav` |
| [Machine shutting down](https://opengameart.org/content/machine-shutting-down) | Cough-E | `motor_apaga.wav` |
| [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2) | rubberduck | os sopros de `pulo_duplo.wav` e `esquiva.wav`, a pedra de `golpe_chao.wav` |

Os outros sons são do próprio Fagulha, feitos por síntese, sem gravação de terceiros: as pisadas
(`passo_1` a `passo_6.wav`, `tools/sons_sinteticos.py`), os avisos (`alarme_calor`, `marcar` e `religar`,
`tools/gerar_sons.py`) e as armas e a roda (`laser_*`, `canhao_*`, `missil_sai`, `granada_sai`, `explosao_*`,
`espada_*`, `trava`, `sem_municao`, `roda_abre` e `roda_troca`, `tools/sons_arena.py`).

### Modelos e imagens

- O robô (`assets/vale/robo_v2.glb`) e as armas (`assets/vale/armas.glb`) são do próprio Fagulha, modelados
  por script no Blender.
- O andador pesado (`assets/armaduras/andador.glb`) é do próprio projeto, modelado por script no Blender
  (`tools/andador.py`).
- Os lugares de pesquisa (`assets/lugares/sonda.glb`, `ossada.glb`, `cristal.glb`, `ninho.glb`, `pedra.glb` e
  `resina.glb`) são do próprio projeto, modelados por script no Blender (`tools/lugares.py`), sem nada baixado.
- Partículas de explosão, clarão e laser (`assets/fx/kenney/`): Kenney Particle Pack, de Kenney
  (www.kenney.nl), licença Creative Commons Zero (CC0).
- Imagens dos botões do controle, do teclado e do mouse (`assets/ui/botoes/`): Input Prompts 1.5a, de Kenney
  (www.kenney.nl), CC0. Baixado de https://kenney.nl/assets/input-prompts em 2026-11-19.

## Deste projeto

Os insetos (a malha em `scripts/enxame/inseto_malha.gd` e o shader `inseto.gdshader`) e o enxame em C++
(`enxame/src/`) são do próprio projeto. A lógica do enxame é um porte do *Outpost 7*, do mesmo autor.

Os sons da Etapa 1 também são do projeto, sintetizados por `tools/sons_etapa1.py` (só Python, sem gravação):
a sirene do aviso (`sirene.wav`), o tiro da torre (`torre_tiro.wav`), o fim de uma obra (`obra_pronta.wav`) e
o sinal perdido da derrota (`sinal_perdido.wav`). Os prédios, o coletor e o drone são feitos de formas simples,
montadas por código (`scripts/jogo/`).

Os sons da Etapa 2 também são do projeto, sintetizados por `tools/sons_etapa2.py`: o ácido do cuspidor
(`acido.wav`), o lança-chamas (`chama.wav`), o arco elétrico (`arco.wav`), o morteiro (`morteiro.wav`), o
escâner (`escaner.wav` e `escaneado.wav`), a transmissão da antena (`transmissao.wav`), a Forja (`forja.wav`) e
a solda do cilindro (`solda.wav`). O interior do cilindro de montagem (`scripts/jogo/interior_cilindro.gd`)
veio do Fagulha; os prédios novos são formas simples montadas por código (os lugares do planeta também eram, até
a §51 do doc).

Os sons e a música do doc §48 também são do projeto, sintetizados por `tools/sons_etapa4.py` (só Python, sem
gravação de terceiros): o estampido da metralhadora das torres (`metralha_*`), o tilintar das cápsulas
(`capsula_*`), os insetos (`enxame_loop`, `zumbido_loop`, `inseto_morre_*`, `inseto_grito_*`, `mordida_*`), a
bala na carne (`carne_*`) e as duas músicas (`musica_calma` e `musica_horda`). Do doc §51, no mesmo arquivo: o
raio do escâner estudando um lugar (`estudo_loop`), o estudo que se perdeu (`estudo_perdido`) e a munição que o
módulo repõe (`municao_repor`).

As imagens do impacto visceral (doc §49) também são do projeto, feitas por código em `tools/texturas_visceral.py`:
as manchas de gosma (`assets/fx/visceral/gosma.png`), as marcas de bala (`marca.png`) e a gota (`gota.png`).
