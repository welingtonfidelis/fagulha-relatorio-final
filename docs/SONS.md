# Os sons do jogo

O levantamento dos sons como estão hoje, para a conversa sobre o som com ele. As decisões dele estão no §8.

Feito em 2026-12-08, depois do relatório §166.

- **As linhas citadas** são as de hoje. O `modo_sonda.gd` e o `jogo.gd` estão sendo mexidos por outra sessão,
  então neles vai o nome da função, que não anda.
- **"Cheio/alcance"** são os dois números do `Som.toque3d`. Até a distância "cheio", o som toca no volume da tabela.
  A cada vez que a distância dobra, ele cai 6 dB. Depois do "alcance", some.
- **A barra** é a do menu de ajustes: Música, Efeitos, Alertas ou Ambiente. Ela vem do nome do som
  (`Preferencias.bus_de`). Todas passam pelo volume geral e por um limitador no fim (`Som.limitador`, -0,5 dB).

## 1. Como o som está montado

- **`scripts/som.gd`** tem quatro atalhos:
  - `toque3d`: um toque num ponto do mundo. O tom é sorteado entre 0,94 e 1,06.
  - `laco3d`: um laço preso a um nó.
  - `ui`: um toque sem lugar no mundo, que também soa com o jogo em pausa.
  - `variacao`: sorteia `passo_1` a `passo_6`.

  Há também um teto por grupo (`LIMITE`): no máximo 7 metralhas, 7 mortes e 2 gritos soando juntos, por exemplo.
- **`scripts/jogo/sons_jogo.gd`**: a música, o chiado do enxame em volta, o zumbido dos que voam, as mordidas e os
  sons de acerto (a bala na carne, o ricochete, a morte).
- **`scripts/jogo/ambiente.gd`**: o som do planeta, que se cala na horda.
- **`scripts/jogo/sons_longe.gd`**: os sons de longe da calma (P5).
- **Os arquivos:** 122 WAV em `assets/sons/`, em mono e 16 bits. Os efeitos estão em 44,1 kHz e a música em
  22 kHz; na importação, todos viram QOA.
  - **A maioria é síntese em Python** do próprio projeto: `tools/sons_etapa1.py`, `sons_etapa2.py`, `sons_etapa4.py`,
    `sons_bloco_e.py`, `sons_bloco_g.py`, `sons_bloco_h.py` e `sons_bloco_i.py`.
  - **O resto veio pronto do Fagulha antigo.** As ferramentas desses ficaram lá, em `../fagulha/tools/`
    (`montar_sons.py`, `sons_arena.py` e outras).
  - **Só uns poucos têm gravação de terceiros**, todas do OpenGameArt (os créditos estão em `CREDITOS.md`):
    - com crédito obrigatório (CC-BY): `vento_loop`, `decolagem` e o capim do `pouso_leve` e do `pouso_pesado`;
    - de domínio público (CC0): o ronco do `motor_loop` e da `arrancada_loop`, os sopros e chiados do `pulo_duplo`
      e da `esquiva`, o metal do `golpe_chao` e do `pouso_pesado`, e o `motor_apaga`.

## 2. O que toca hoje na partida da sonda (80 arquivos)

### 2.1. A sonda

| Momento | Arquivo | Onde | Volume (dB) · cheio/alcance (m) | Origem |
|---|---|---|---|---|
| O motor, em laço: sobe andando e na corrida | `maquina_motor_loop` | `pilotagem.gd:650` (`_sons`) | -15 parada a -5 andando, +3 na corrida; tom 0,85 a 1,45 · 10/120 | síntese (etapa4) |
| A torre girando, em laço (era de -22 a -9 dB, relatório §344) | `torre_giro_loop` | `pilotagem.gd`, `SERVO_DB` | -27 a -14 pela velocidade do giro · 10/120 | síntese (etapa4) |
| Cada pé que pisa (o pisão) | `pouso_pesado`, tom 0,55 a 0,68 | `pilotagem.gd:471` | -8 · 9/80 | Fagulha (gravações) |
| Liga a marcha de corrida | `religar`, tom 1,4 | `pilotagem.gd:493` | -10 · 6/50 | Fagulha (síntese) |
| A pancada □: o começo | `trava`, tom 0,6 | `pilotagem.gd:533` | -4 · 10/80 | Fagulha (síntese) |
| A pancada □: o golpe no chão | `golpe_chao` (tom 0,62) e `pouso_pesado` (tom 0,5) | `pilotagem.gd:553` | +4 e +2 · 22/220 | Fagulha (gravações) |
| O corpo cai | `explosao_1` ou `_2` | `pilotagem.gd:590` | +4 · 20/240 | Fagulha (síntese) |
| O corpo novo chega | `religar` | `pilotagem.gd:643` | -2 · 10/90 | Fagulha (síntese) |
| A arma sem munição (um clique seco, no máximo um a cada 4 s por arma) | `sem_municao` | `sonda_armas.gd:397` e `:649` (a chama seca) | -3 · 8/90 | Fagulha (síntese) |

### 2.2. As armas

| Arma: momento | Arquivo | Onde | Volume (dB) · cheio/alcance (m) |
|---|---|---|---|
| Metralhadora: os canos pegando velocidade | `metralha_gira` | `pilotagem.gd:249` | -4 · 12/120 |
| Metralhadora: o fogo contínuo (um laço de 1 s com **14 tiros por segundo**; era 0 dB, relatório §343) | `metralha_loop` | `pilotagem.gd`, `METRALHA_DB` | -4 · 16/180 |
| Metralhadora: a cauda, ao soltar | `metralha_cauda` | `pilotagem.gd` | -7 · 14/160 |
| Metralhadora: fervendo | `metralha_ferve` | `pilotagem.gd:262` | -2 · 10/90 |
| Metralhadora: as cápsulas quicando | `capsula_1` a `_4` | `capsulas.gd:151` | -15 e 5 dB a menos a cada quique · 3/40 |
| A bala entra no inseto (no máximo uma a cada 45 ms) | `carne_1` a `_4` | `sons_jogo.gd:281` | -7 · 7/70 |
| A bala bate na couraça (uma a cada 70 ms) | `ricochete_1` a `_3` | `sons_jogo.gd:279` | -5 · 8/80 |
| O inseto morre (uma a cada 55 ms; até 6 dB a mais quando morrem muitos de uma vez) | `inseto_morre_1` a `_4` | `sons_jogo.gd:294` | -6 · 7/80 |
| Às vezes ele grita ao morrer (12%, um a cada 0,9 s): o ganido da espécie dele; num tiro de área, o grito de antes | `voz_<inseto>_ganido_1` ou `_2`; `inseto_grito_1` ou `_2` | `SonsJogo.morte` | 0 · 8/110; -8 · 8/110 |
| A bala entra e não mata: às vezes ele gane (20%, um a cada 0,9 s; relatório §343) | `voz_<inseto>_ganido_1` ou `_2` | `SonsJogo.acerto` | 0 · 8/80 |
| O grito de longe: o mais perto dos que vêm correndo para quem ouve, de 18 a 130 m; um a cada 3,5 a 5,5 s no mapa todo | `voz_<inseto>_longe_1` a `_2` (o corredor até `_3`) | `SonsJogo._vozes_de_longe` | +6 · 22/230 |
| A ameaça de perto: um dos dois mais perto de quem ouve, a até 12 m, um a cada 2 a 3 s | `voz_<inseto>_perto_1` ou `_2` | `SonsJogo._vozes_de_perto` | +4 · 9/70 |
| Foguetes: cada um que sai | `missil_sai` | `pilotagem.gd:382` | -2 · 12/150 |
| Foguetes, canhão e morteiro: o estouro | `explosao_1` ou `_2` | `pilotagem.gd:455` | +3 (foguete) ou +5 · 20/240 |
| Canhão: o tiro | `cerco_canhao` | `sonda_armas.gd:492` | +2 · 22/280 |
| Morteiro: cada tubo | `morteiro_tubo` | `sonda_armas.gd:574` | 0 · 16/200 |
| Lança-chamas: o jato, a cada 0,32 s | `chama` | `sonda_armas.gd:666` | -2 · 10/90 |
| Minas: soltar uma | `trava` | `sonda_armas.gd:872` | -8 · 8/60 |
| Minas: o estouro | `explosao_1` ou `_2` | `sonda_armas.gd:905` | +4 · 20/240 |
| Aranha: crava no chão | `ancora`, depois `trava` | `aranha_guarda.gd:151` e `:158` | -8 e -6 · 8/70 |
| Aranha: o tiro (a cada 2 balas, tom 1,2) | `metralha_1` a `_3` | `aranha_guarda.gd:299` | -9 · 10/120 |
| Aranha: cai | `explosao_1` ou `_2` | `aranha_guarda.gd:324` | -3 · 12/150 |
| Drones de apoio: saem | `religar` | `sonda_armas.gd:819` | -6 · 8/60 |
| Drones de apoio: o tiro (a cada 2 balas) | `metralha_1` a `_3` | `drone_apoio.gd:197` | -14 · 8/90 |
| Drones de apoio: caem | `explosao_1` ou `_2` | `drone_apoio.gd:219` | -6 · 10/120 |
| Pulso do drone | `golpe_chao` e `religar` | `sonda_armas.gd:755` e `:758` | +2 · 18/180 e -4 · 10/90 |
| Uma ordem que não pode agora (sem a peça, na espera) | `ui_negado` | `sonda_armas.gd`, várias | -8, sem lugar |

### 2.3. O drone escaneador e o estudo

| Momento | Arquivo | Onde (`modo_sonda.gd`, salvo outro) | Volume (dB) · cheio/alcance (m) |
|---|---|---|---|
| O drone sai para estudar | `escaner` | `_comecar_estudo` | -4 · 10/80 |
| O raio estudando, em laço no drone | `estudo_loop` | `_comecar_estudo` | -9 · 4/40 |
| O estudo acaba | `escaneado` **e, junto, `transmissao`** | `_concluir` → `transmitir` | -2 · 12/90; a transmissão -12, sem lugar |
| O estudo se perde (chamou de volta, ou o corpo caiu no meio) | `estudo_perdido` | `_chamar_de_volta`, `_corpo_caiu` | -4 · 10/80 |
| Lendo uma carcaça: sai, termina | `escaner`, depois `escaneado` e `transmissao` | `_comecar_leitura`, `_leu` | -6 · 10/60; -4 · 12/90; -12 |
| Lendo uma caixa-preta: sai, termina | `escaner`, depois `municao_repor` e `escaneado` | `_comecar_caixa`, `_leu_caixa` | -6 · 10/60; -4 · 10/60; -4 · 12/90 |
| A Terra pede o último estudo | `transmissao` | `_pedir_final` | -8, sem lugar |
| O drone é mordido | `mordida` (a mesma da sonda) | `sons_jogo.gd:261` | ver 2.5 |
| O drone cai | `explosao_1` ou `_2`, depois `sinal_perdido` | `_drone_mordido`; `jogo.gd` `_ao_acabar` | 0 · 14/160; -6 · 20/200 |
| O planeta estudado | `vinheta_relatorio` (na barra da música) | `_vencer` | -6, sem lugar |

### 2.4. A base e os drones dela

| Momento | Arquivo | Onde | Volume (dB) · cheio/alcance (m) |
|---|---|---|---|
| Conserto pedido | `ui_clique` | `modo_sonda.gd` `_chamar_manut` | -8, sem lugar |
| A solda, a cada 0,18 a 0,3 s | `solda` | `drone_manutencao.gd:123` | -15 · 6/40 |
| A caixa de munição entra na sonda | `municao_repor` | `drone_carga.gd:100` | -2 · 8/60 |
| Uma peça instalada, uma reposição feita | `obra_pronta` | `modo_sonda.gd` `_manutencao` (dois lugares) | -6 · 10/80 |

### 2.5. Os insetos

| Momento | Arquivo | Onde | Volume (dB) · cheio/alcance (m) |
|---|---|---|---|
| O chiado da massa no chão, em laço, a até 32 m | `enxame_loop` | `sons_jogo.gd:66` e `_olhar_enxame` | -14 a -3, pelo número · 10/57 |
| As asas dos que voam, em laço, no mais perto | `zumbido_loop` | `sons_jogo.gd:67` | -10 a -2 · 10/57 |
| As mordidas (na sonda, no drone, nos coletores), umas 8 por segundo no máximo | `mordida_1` a `_3` | `sons_jogo.gd:261` | -9 a -3 · 6/60 |
| O cuspidor vai cuspir (0,6 s antes) | `cuspidor_gorgolejo` | `enxame_no.gd:253` | -1 · 9/75 |
| O ácido caindo | `acido` | `enxame_no.gd:275` | -12 · 6/60 |
| A vespa começa o mergulho | `vespa_mergulho_1` ou `_2` | `enxame_no.gd:257` | +1 · 16/170 |
| A vespa-bomba estoura | `explosao_1` ou `_2` | `enxame_no.gd:238` | +3 · 20/220 |
| A matriz anda (as duas mais perto, a cada 0,75 s) | `matriz_passo_1` a `_3` | `sons_jogo.gd:144` | +2 · 14/110 |
| O ninho ferido | `acido` grave (tom 0,45 a 0,6) | `ninhos.gd:174` | -6 · 10/120 |
| O ninho cai | `explosao_2` | `ninhos.gd:206` | +2 · 25/300 |

### 2.6. A calma e a noite (P3 e P5)

| Momento | Arquivo | Onde | Volume (dB) · cheio/alcance (m) |
|---|---|---|---|
| Som de longe, de noite: um grito (tom 0,7 a 0,8) | `inseto_grito_1` ou `_2` | `sons_longe.gd:78` | -4 · 22/220 |
| Som de longe, de dia: um estalo (uma mordida bem grave, tom 0,5 a 0,65) | `mordida_1` a `_3` | `sons_longe.gd:83` | +2 · 22/200 |
| Som de longe, de dia: um zumbido (tom 0,8 a 0,95) | `zumbido_loop` | `sons_longe.gd:88` | -8 · 18/180 |
| O vigia olhando: um estalo a cada 9 a 15 s (tom 0,5 a 0,6) | `mordida_1` a `_3` | `vigia.gd:266` | +4 · 25/200 |
| O vigia grita e some | `inseto_grito_1` ou `_2` | `vigia.gd:285` | +6 · 30/300 |
| Um bando da noite chega | `inseto_grito_1` ou `_2` | `bando_noite.gd:162` | +4 · 30/260 |

### 2.7. O planeta e a música

| Momento | Arquivo | Onde | Volume (dB) |
|---|---|---|---|
| O laço do planeta, um por bioma, sem lugar no mundo (barra Ambiente) | `amb_deserto_loop`, `amb_alagado_loop`, `amb_gelo_loop`, `amb_floresta_loop` | `ambiente.gd:56` | -24 na base a -12 a 160 m dela; cai a -50 na horda |
| Os sons soltos do planeta: dois por bioma, a cada 6 a 16 s, de 5 lugares do mapa | `amb_deserto_pedras` e `_uivo`; `amb_alagado_bolhas` e `_gota`; `amb_gelo_estalo` e `_rangido`; `amb_floresta_canto` e `_galho` | `ambiente.gd:103` | -4 · 30/190 |
| A música da calma, um laço de 64 s | `musica_calma` | `sons_jogo.gd:62` | -5 |
| A música da horda, um laço de 32 s, com uma camada que sobe com os insetos a até 60 m | `musica_horda` e `musica_horda_mais` | `sons_jogo.gd:61` | -3,5; a camada até +1 |
| O alívio, quando a horda acaba | `musica_alivio` | `sons_jogo.gd:191` | -4 |

**Quando a música da horda toca:** só no estudo, porque é o `ModoSonda` que põe a partida na fase da horda.

**Desde 2026-12-08, as três estão desligadas** (§11).

### 2.8. A descida, o menu e o fim

| Momento | Arquivo | Onde | Volume (dB) |
|---|---|---|---|
| A descida, um ronco grave (tom 0,5) | `motor_loop` | `descida.gd:63`, `:151` e `:230` | de -30 a -6 e de volta a -30 (barra Ambiente) |
| A descida, o vento | `vento_loop` | `descida.gd:64` e `:231` | de -40 a -8, depois -22 (barra Ambiente) |
| A descida, os jatos no fim (tom 1,3) | `motor_loop` | `descida.gd:65` e `:232` | -8 (barra Ambiente) |
| O pouso | `pouso_pesado`, depois `trava` | `descida.gd:109` e `:131` | -4 e -6 · 20/200 |
| Os botões da pausa | `ui_clique` | `pausa.gd:60` | -8 |
| O menu da sonda: abrir, andar, não poder | `ui_clique`, `ui_clique` mais baixo, `ui_negado` | `modo_sonda.gd` `abrir_menu`, `_mover_sel`, `comprar` | -8, -14, -8 |
| A partida perdida | `sinal_perdido` | `jogo.gd` `_ao_acabar` | -6 |

## 3. Os 42 que ninguém tocava (apagados em 2026-12-08)

Ele mandou apagar (§8). Quase todos eram do jogo antigo, que saiu na limpeza do relatório §162. Continuam no git, na
marca `antes-da-limpeza`; os sintetizados também saem de novo pelas ferramentas `tools/sons_*.py`.

- **Os avisos do trilho da base** (bloco G): `alerta_tunel`, `alerta_muro`, `alerta_coletor`, `alerta_energia`,
  `alerta_modulo` e `alerta_vespa`.
- **O ciclo antigo:**
  - a `sirene` do aviso e a percussão dele (`musica_aviso`);
  - a vinheta do estágio (`vinheta_estagio`);
  - a Forja (`forja`) e o `marcar`;
  - o `escavador_ronco_loop`: o escavador está fora das ondas da sonda.
- **As armas do robô:** `laser_pistola`, `laser_duplo`, `laser_precisao`, `laser_rajada`, `canhao_tiro`,
  `canhao_carga`, `granada_sai`, `arco`, `morteiro` (o velho; o de agora é o `morteiro_tubo`), `espada_1` e `_2`,
  `roda_abre` e `roda_troca`.
- **O corpo do robô:** `passo_1` a `_6`, `pouso_leve`, `pulo_duplo`, `esquiva`, `arrancada_loop`, `decolagem`,
  `motor_apaga` e `alarme_calor`.
- **As outras máquinas:** `metralha_cerco_loop` (7 tiros por segundo) e `metralha_leve_loop` (9 por segundo).
- **Dois que tinham código morto:** o `alarme_predio` (`Base._ao_cair`: a base não é mais atacada) e o `torre_tiro`
  (`Predio`, a torre antiaérea: a base só monta o módulo). As duas chamadas saíram.

**Junto saíram:** os nomes velhos da lista `ALERTAS` (`preferencias.gd`) e do `LIMITE` (`som.gd`), e os créditos do
que não toca mais (`CREDITOS.md`: a `decolagem`, de dklon; a pisada de metal, de Thimras; o `motor_apaga`, de Cough-E).

## 4. O que já está anotado como aberto

1. **O "som de telefone" ao carregar no planeta** (§53.4, de 2026-12-07; lembrado na §163.10).
   - **O que achei agora:** a `transmissao` é, no desenho, um telefone tocando. São 0,7 s alternando 1.200 e
     1.600 Hz, 16 trocas por segundo, e depois um tom que morre (`tools/sons_etapa2.py:117`).
   - **O suspeito antigo** (`entrada_volta.gd`, no Continuar) saiu na limpeza.
   - **Hoje ela toca em três momentos:**
     - no fim de cada estudo, junto com o `escaneado`;
     - em cada carcaça lida;
     - no pedido do último estudo, mais alta.
   - **Falta ele confirmar** que o som que incomoda é esse.
2. **O volume dos sons de longe nunca foi conferido de ouvido** (§165.3 e §165.6).
   - **Na conta**, com a queda da Godot (o som cai pela razão entre "cheio" e a distância) e o som a 70 m:
     - o grito da noite chega a uns -14 dB;
     - o estalo do dia, a uns -8 dB;
     - o zumbido do dia, a uns -20 dB.
   - **Contra o laço do planeta**, que longe da base está a -12 dB, o zumbido provavelmente não se ouve.
   - **O estalo do vigia**, a 90 m, chega a uns -7 dB.
   - É conta, não ouvido.
3. **A música mais alta** (§53.5) foi conferida no jogo antigo. Hoje a música está a -5 dB; ninguém a ouviu de
   novo desde a sonda.

## 5. Os momentos sem som

### 5.1. Os que avisam o jogador (ajudam a jogar)

- **O drone apanhando.**
  - A mordida nele é o mesmo som da mordida na sonda.
  - Nada diz, pelo ouvido, que a mente está sendo comida, nem que a vida dele está baixa.
  - É o pilar 1 do GDD ("Proteger a mente").
- **A onda nova chegando.**
  - As ondas nascem a 85 m, de dois ou três lados, e não fazem som nenhum até chegarem a 32 m, quando entra o
    chiado.
  - O bando da noite chega com um grito; a onda do estudo, não.
- **A sonda com pouca vida:** só a tela avisa.
- **A metralhadora esquentando.**
  - Só há o som de quando ela já ferveu (`metralha_ferve`).
  - Antes disso, nada. O `alarme_calor` está no disco, sem uso.
- **A munição acabando:** o clique seco só vem quando ela zera.
- **A sonda longe do drone:** o estudo para, e só a tela avisa ("LONGE DO DRONE").
- **Uma espécie nova na horda:** o cartão aparece em silêncio.

### 5.2. Os de ambiente (acabamento)

- **Os drones mudos:**
  - o drone escaneador voando (sair, circular, voltar, pousar no berço) não faz som; só o laço do raio no estudo;
  - os drones de manutenção e o de carga chegam e vão embora sem som.
- **As máquinas da sonda:**
  - a aranha anda calada;
  - a mina arma calada.
- **Os sinais mudos:**
  - o destroço, com a luz que pisca;
  - o feixe do último estudo subindo.
- **A noite** tem o mesmo laço do planeta e a mesma música do dia.
- **O bando da noite** não tem música: a da horda só entra no estudo.
- **O menu do começo, a órbita e o salto:**
  - não há música;
  - os botões do menu e o Arquivo da Terra não fazem clique;
  - as barras dos ajustes não tocam um som de prova ao mexer.
- **O chão:** a sonda pisa igual na água, no gelo e na areia.

### 5.3. O que não casa

- **A metralhadora.** O laço tem 14 tiros por segundo, feito para o andador do jogo antigo.
  - A sonda atira 9,8 por segundo com uma metralhadora e 19,6 com as duas (`Num.SONDA_CADENCIA`).
  - O som é o mesmo com uma ou com duas.
  - O `metralha_leve_loop` (9 por segundo) está no disco sem uso.
- **O fim do estudo:** o `escaneado` e a transmissão tocam juntos.
- **A música da calma** é um laço de 64 s para uma partida de 1 a 2 horas.

## 6. As propostas

1. **Tirar o "telefone".**
   - Primeiro, ouvir juntos: toco a `transmissao` aqui no Mac (`afplay`) para ele confirmar que é ela.
   - Depois, um destes:
     - (a) tirar a transmissão do fim dos estudos e das leituras, deixando o `escaneado`;
     - (b) refazê-la por síntese como um chiado de rádio que sobe, sem o trinado.
2. **Uma escuta junto com ele.**
   - Antes, toco os sons um por um no Mac, para ele dizer o que fica e o que sai.
   - Depois, ele joga a build do Mac e eu anoto os volumes (os sons de longe, o vigia, a música, o pisão).
   - Para a noite, a build tem `--hora=0.8` e `--dia-rapido`.
3. **Os avisos que ajudam a jogar** (parte da diversão, não acabamento):
   - um som próprio do drone sendo mordido, vindo dele, e outro para a vida baixa dele;
   - a onda nova anunciada do lado de onde vem;
   - a vida baixa da sonda.
4. **A metralhadora no ritmo certo:** com uma, o `metralha_leve_loop` (9 por segundo), que já existe; com as duas, um
   laço novo de uns 20 por segundo. É barato.
5. **Acabamento, para quando ele disser:** a noite com som próprio, o voo dos drones, a música no menu, e o clique nos
   botões do menu do começo.
6. **A limpeza dos 42 sons sem uso.**
   - Eles continuam no git, na marca `antes-da-limpeza`.
   - Junto saem os nomes velhos da lista `ALERTAS` e os créditos do que não toca mais.
7. **O caminho do som.**
   - Hoje quase tudo é síntese em Python. Ela é barata, mas soa sintética.
   - Gravações de fora (CC0 ou CC-BY) soam mais de verdade, e cada download precisa do OK dele.
   - Ele achou o jogo "feio/amador" (2026-12-07), e o som pode ser parte disso.

**Um cuidado:** quase todos os sons do estudo moram no `modo_sonda.gd`, que outra sessão está mexendo. Mudar ali só
combinando.

## 7. As perguntas para ele

1. O "som de telefone" é a `transmissao`? Toco aqui para você ouvir.
2. O som entra agora ou fica para o acabamento? Pela regra "diversão antes de lustrar", eu começaria pelos avisos
   (o drone mordido, a onda chegando, a vida baixa) e pelo telefone. O resto esperaria.
3. Síntese, como hoje, ou gravações de fora, com o seu OK a cada uma?
4. Apago os 42 sons que ninguém toca?
5. A música: fica como está? O menu ganha música? A noite ganha outra?
6. Quer ouvir os sons de longe e o vigia comigo, numa partida, para acertar o volume?

## 8. As decisões dele (2026-12-08)

1. **A `transmissao` é o "som de telefone".** Muda o som.
2. **Agora, só o que atrapalha a diversão:** o telefone e os avisos (o drone mordido, a vida baixa do drone e da
   sonda, a onda chegando). As melhorias vêm depois.
3. **Os sons novos vêm de fora** (gravações CC0 ou CC-BY), com o OK dele a cada download.
4. **Apagar os 42 sem uso:** feito (§3).
5. **Música nova para o menu e para a noite:** ele gostou. É melhoria, então entra depois dos avisos.
6. **O volume dos sons de longe e do vigia** fica anotado: ele vai jogar mais tempo e volta com o retorno.

## 9. Os candidatos de fora (baixados com o OK dele)

Achados no OpenGameArt e no Kenney em 2026-12-08. **Ninguém ouviu ainda:** o "como soa" vem da página. Os do
Freesound pedem login para baixar, então ficam com ele, se quiser. O plano é baixar para uma pasta à parte, fora do
projeto, ouvir com ele e só então trazer os escolhidos para `assets/sons/` (WAV mono, 16 bits, 44,1 kHz), com os
créditos.

**Já no disco, sem baixar** (o pacote Sci-Fi Sounds do Kenney, CC0, que o Fagulha baixou em 2026-11-15):
`computerNoise_000` a `_003` (5 s cada, para cortar uma transmissão), `forceField_000` a `_004` e
`impactMetal_000` a `_004` (para o drone mordido).

| # | Para | Página | Arquivo | Tamanho | Licença, autor | Como soa (pela página) |
|---|---|---|---|---|---|---|
| T1 | transmissão | opengameart.org/content/transmission | `transmissionEnd.wav` e `transmissionStart.wav` | 90 KB e 8 KB | CC-BY 3.0, needforbleed | início e fim de uma transmissão; a página não diz mais |
| T2 | transmissão | opengameart.org/content/miscmenu-sci-fi-sounds | `hio.zip` (dentro: `walkie static.wav`) | 342 KB | CC0, HaelDB | chiado de rádio de 0,4 s |
| D1 | drone mordido | opengameart.org/content/electricity-sound-effects-0 | `spark.wav` e `continuousspark.wav` | 30 KB e 19 KB | CC0, BMacZero | faísca de verdade, gravada |
| D2 | drone mordido | opengameart.org/content/electricity-game-sound-pack | `groundhit.wav` e `shieldhit.wav` | 50 KB e 138 KB | CC0, faxcorp | golpe elétrico, estalo de circuito |
| A1 | drone com vida baixa | opengameart.org/content/short-alarm | `alarm.ogg` | 28 KB | CC0, yd | alarme curto de robô ou computador |
| A2 | drone com vida baixa | opengameart.org/content/interface-sounds | `kenney_interfaceSounds.zip` (dentro: `error_004`, `error_008`) | 835 KB | CC0, Kenney | "erro" de interface, curto e limpo |
| B1 | sonda com vida baixa | opengameart.org/content/alarm-1 | `alarm.ogg` | 34 KB | CC0, EZduzziteh | alarme de nave, "mayday" |
| B2 | sonda com vida baixa | opengameart.org/content/alarm-0 | `Alarm.wav` | 325 KB | CC-BY 3.0, Macro | dois pares de toques graves |
| B3 | sonda com vida baixa | opengameart.org/content/warning-noise | `warning.wav` | 882 KB | CC-BY 3.0, Jerimee | aviso sombrio de uns 2 s |
| B4 | sonda com vida baixa | opengameart.org/content/sound-effects-sfx024 | `Sound Effects FX024_BY_jalastram.zip` (dentro: FX231 a FX240) | 4,5 MB | OGA-BY 3.0, jalastram | 10 alertas de máquina, ressonantes |
| O1 | a onda chegando | opengameart.org/content/spider-chattering | `Spider Chattering.wav` | 809 KB | CC-BY 3.0, spookymodem | muitas aranhas andando e chiando |
| O2 | a onda chegando | opengameart.org/content/80-cc0-creture-sfx-2 | `80-CC0-creature-sfx-2.zip` (9 de inseto, 6 de alien) | 1,9 MB | CC0, rubberduck | chamados curtos, para sobrepor num coro |
| O3 | a onda chegando | opengameart.org/content/insect-or-alien-scream | `insectoralien.flac` | 457 KB | CC0, qubodup | um guincho de inseto ou alien |

**Baixados em 2026-12-08, com o OK dele** (os 13, uns 10 MB, com os tamanhos das páginas), para uma pasta fora do
projeto. Para ouvir, montei uma faixa por aviso com o nome de cada candidato falado antes dele, no mesmo volume de pico.
O O2 ganhou um coro de rascunho, montado com nove chamados mais graves, para ouvir a ideia. Os escolhidos estão na §10.

Juntos dão uns 10 MB. **Os melhores do Freesound** (login dele): o enxame de insetos de shatterstars (CC0, 10,6 MB,
57 s, freesound.org/s/732883), o klaxon vermelho de Kinoton (CC0, 4,8 MB, freesound.org/s/350508), os três bipes de
vida baixa de Qvantor (CC0, 724 KB, freesound.org/s/882941) e o chiado de rádio de JovianSounds (CC0, 315 KB,
freesound.org/s/524205).

## 10. O que entrou no jogo (2026-12-08)

**As escolhas dele:** o T1 inteiro (o começo e o fim), o D1 e o D2, o A1 (o alarme 1), o A2 (o erro 5), o B1, o O1
mais grave e o O3. Sobre o drone, ele pediu: os sons dele "não precisam ser altos", porque ele luta longe da sonda,
e ouvir o mesmo som repetido demais cansa.

Os WAV saem de `tools/sons_de_fora.py`. O passo a passo para baixar e refazer está no começo do arquivo, e as
gravações brutas ficam fora do git. Os créditos estão em `CREDITOS.md`, em "Sons baixados para a sonda". O
`tools/sons_etapa2.py` não grava mais a `transmissao`.

| Arquivo | Feito de | Quando toca | Como toca |
|---|---|---|---|
| `transmissao.wav` | T1: o começo, 0,1 s de silêncio e o fim (1,2 s) | onde a velha tocava; o código não mudou | com a força da velha (RMS -11 dB) |
| `drone_dano_1` a `_4` | D1 (`spark`, `continuousspark`) e D2 (`groundhit`, `shieldhit`, cortado em 0,55 s) | o drone mordido | vindo do drone, a -12 dB, cheio até 6 m e sumindo aos 60 m; um dos 4 sorteado, no máximo um a cada 1,2 s |
| `drone_ferido.wav` | A2 (`error_005`) | o drone abaixo de 50% da vida | a -12 dB, uma vez por descida; volta a valer quando ele sara acima de 60% |
| `drone_alarme.wav` | A1 | o drone abaixo de 25% | a -14 dB na hora; repete a cada 5 s, mas só se ele levou mordida desde o último |
| `sonda_alarme.wav` | B1 | a sonda abaixo de 30% | a -12 dB; repete a cada 8 s, mas só se ela levou dano desde o último; um corpo novo começa sem alarme |
| `onda_chega_1` e `_2` | O1 desacelerado 1,35 vez (mais grave), com o guincho do O3 4 dB abaixo (3 s) | a onda nasce, a 85 m do lugar | vindo de onde ela nasce, a +6 dB, cheio até 35 m e sumindo aos 320 m |

Quem decide é um nó novo, `AvisosSom` (`scripts/jogo/avisos_som.gd`). No `modo_sonda.gd` entraram só três coisas:
a criação do nó, o sinal `onda_nasceu(de)` e a emissão dele em `_ondas`.

Os alarmes e a onda tocam no barramento dos alertas (a lista `ALERTAS` em `preferencias.gd`), e o dano do drone no
dos efeitos. Cada aviso escreve uma linha `SONDA: aviso:` no log, para os bots.

Para mexer no volume, as constantes ficam no começo de `avisos_som.gd`.

## 11. As músicas desligadas (2026-12-08)

Ele pediu: "remove/desativa as musicas do jogo". A chave `COM_MUSICA` no começo de `sons_jogo.gd` está desligada.
Com ela desligada, a calma, a horda (com a camada que sobe) e o alívio não tocam e nem carregam. O menu e a descida
nunca tiveram música.

- **Os arquivos continuam lá:** `musica_calma`, `musica_horda`, `musica_horda_mais` e `musica_alivio`, em
  `assets/sons/`. Para a música velha voltar, basta ligar a chave. Quando vierem as músicas novas (o menu e a noite,
  §8), a velha pode ser apagada.
- **A vinheta da vitória ficou:** `vinheta_relatorio`, 2,6 s, quando o último estudo chega à Terra. É o único som da
  vitória (na derrota toca o `sinal_perdido`). Ela toca na barra Música, que continua no menu de ajustes.

## 12. A música de travessia (2026-12-16)

A calma começa sem música. Depois de 1 min de calma, andando ou parada, entra uma das seis do Scott Buckley
(CC-BY 4.0) que ele escolheu, devagar, e toca inteira. A luta a tira em 3 s. Quando ela acaba, mais 1 min de calma traz
a próxima. Enquanto ela toca, o motor e a torre da sonda (o barramento `Sonda`, dentro dos efeitos) baixam até 4 dB, na
proporção da barra da música. O como e o porquê estão no relatório §345 a §345.2; os números, no começo de
`scripts/jogo/musica_travessia.gd`.

| Arquivo | Duração | Ganho (dB) |
|---|---|---|
| `assets/musica/memories_of_stone.mp3` | 5:30 | -0,7 |
| `assets/musica/hymn_to_the_dawn.mp3` | 6:58 | -0,3 |
| `assets/musica/the_distant_sun.mp3` | 3:44 | +18,6 |
| `assets/musica/hiraeth.mp3` | 5:46 | 0 |
| `assets/musica/shadows_and_dust.mp3` | 6:48 | +1,2 |
| `assets/musica/permafrost.mp3` | 7:28 | +0,9 |

Todas tocam a -4 dB mais o ganho, na barra Música.

