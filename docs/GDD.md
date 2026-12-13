# Fagulha: Relatório Final: o GDD

O documento de design do jogo **como ele é hoje**. Curto de propósito: diz o que o jogo é, não como chegamos aqui.

- **Este arquivo vale.** A cada decisão dele, ele muda junto. O que saiu do jogo sai daqui.
- **O diário** é o `docs/RELATORIO-FINAL.md`: o porquê de cada decisão, os números medidos, os erros. As seções §1 a
  §24 de lá são o GDD do jogo antigo (robô, base e tropa) e não valem mais desde a virada da §148.
- **O plano das etapas** é o `docs/PLANO-SONDA.md`.

Marcas: **(feito)** já está no jogo, em cinza; **(P3)** a **(P6)** é a etapa em que entra; **(aberto)** espera a
decisão dele.

Atualizado em 2026-12-08 (relatório §167).

## 1. A ideia

**Uma sonda aranha anda por um planeta que ninguém pisou, estuda o que encontra e segura a horda que cada estudo
acorda.**

- **Gênero:** ação em terceira pessoa com horda grande, exploração e progresso dentro da partida.
- **Partida:** um planeta, de 1 a 2 horas. Perder ou terminar leva a outro planeta.
- **Plataforma:** PC (a referência é o PC Bazzite com controle) e Mac. Joga-se com controle ou teclado e mouse.
- **Tom:** escuro e adulto. A exploração é calma e bonita; a luta é tensa e assusta.

## 2. Os pilares

1. **Proteger a mente.** O drone escaneador é a vida da partida. Toda luta é sobre mantê-lo inteiro enquanto o
   estudo corre. Escolher em quem atirar primeiro é a decisão central.
2. **Segurar, não limpar.** Uma sonda sozinha não mata milhares. A horda não acaba enquanto o estudo corre, e fugir
   faz parte do jogo.
3. **A calma e o susto.** Entre um lugar e outro há paz para olhar o planeta. A luta chega de vários lados e aperta.
4. **Crescer somando.** Cada estudo dá experiência. Cada peça comprada soma uma ferramenta nova: nada substitui
   nada.
5. **Escolher o perigo.** O nível de cada lugar aparece de longe. O jogador decide o que encarar e quando voltar.

## 3. A história e o mundo

A Terra mandou naves para vários planetas. Cada nave solta o equipamento de uma base que se monta e trabalha
sozinha, para estudar o planeta e dizer se um dia ele pode receber gente. Cada partida é uma dessas naves.

- **A base** fica num lugar seguro e nunca é atacada. O jogador não manda nela. Hoje ela é o módulo no meio do mapa,
  e os drones de manutenção saem dele **(feito)**. Os robôs operários (os coletores) moram nela, mas ainda não saem:
  não há extratores para eles buscarem. Um lugar sorteado a cada planeta e os prédios crescendo com a experiência
  vêm depois **(aberto)**.
- **A sonda** é o jogador: um robô aranha de seis patas.
- **O drone escaneador** sai do corpo da sonda para estudar. É a mente dela, a "fagulha" do nome: o corpo pode cair
  e ser trocado; o drone, não.
- **As criaturas** são insetos que se sentem ameaçados pelo estudo e atacam em hordas. São o mesmo enxame nos quatro
  planetas: a guarda deixada pelo povo das pedras marcadas (HISTORIA §14).
- **As sondas que vieram antes** **(feito)**: a Terra já mandou sondas ao planeta, e elas caíram. Os destroços delas
  ficam pelo caminho, com a caixa-preta ainda lendo.
- **O planeta** é sorteado a cada partida, com o bioma (gelo, floresta, alagado e outros) e um mapa de 2 km
  **(feito)**.
- **O dia e a noite** **(feito)**. Um dia inteiro leva 20 min: 12 de sol e 8 de noite. A partida começa de manhã, e
  a primeira noite vem em uns 11 min. O sol nasce, cruza o céu e se põe com o fim da tarde alaranjado. De noite, a
  luz vira um luar fraco e azulado, o céu fica quase preto e estrelado e o chão ainda se lê de perto.
- **As luzes da sonda** acendem sozinhas no escuro **(feito)**: um holofote em cima da torre que segue a mira
  (60 m), dois faróis, uma luz fraca em volta do casco e a luz do drone.

## 4. O ciclo de jogo

```
explorar (em paz) → achar um lugar → estudar (o drone sai, a horda vem) → segurar até o fim
   ↑                                                                          ↓
consertar, repor, melhorar (fora da luta) ← fugir ou vencer ← o estudo transmite e dá experiência
```

1. **Explorar.** A bússola mostra os lugares que os sensores pegam, com o nível e a distância **(feito)**.
2. **Estudar.** Perto do lugar, o drone sai e circula em volta dele, escaneando **(feito)**.
3. **Segurar.** A horda chega em ondas enquanto o estudo corre. A sonda fica perto e protege o drone **(feito)**.
4. **Terminar.** O drone volta ao corpo e a experiência entra. A horda que sobrou vem atrás da sonda e desiste se
   ela se afastar do lugar **(feito)**.
5. **Cuidar da sonda.** Fora da luta, o jogador pede à base o conserto, a reposição da munição e as peças novas
   **(feito)**.
6. **Fechar o planeta.** Com as seis perguntas da colônia respondidas (a ficha), a Terra pede o último estudo, no
   marco do bioma. Vencido, o planeta está estudado e vem outro **(feito)**.

**A calma** **(feito)**. Entre os lugares, cada sinal no caminho diz alguma coisa a quem joga:

- **Os destroços:** 4 por planeta, a mais de 150 m da base: o corpo de uma sonda como a nossa, enferrujado, tombado,
  meio enterrado e sem uma ou duas patas, com uma luz vermelha que pisca e se vê de longe à noite. Visto a menos de
  80 m, entra na bússola. △ perto lê a caixa-preta em 5 s, sem horda, uma vez por destroço: uma linha do diário dela
  (12 linhas, sem repetir), a munição reposta na hora, e o lugar para onde ela ia aparece na bússola.
- **Os rastros:** trilhas de pegadas saem de cada ninho para os dois lugares mais perto dele, fortes no ninho e
  sumindo perto do lugar. Seguir uma trilha leva a um lugar, mesmo além do alcance dos sensores.
- **Os sons de longe:** na calma, a cada 25 a 50 s, um som de inseto vem da direção do lugar não lido ou do ninho
  vivo mais perto (até 350 m): de dia um estalo ou um zumbido, de noite um grito baixo. Na luta, nada.
- **O vigia na crista:** a cada 3 a 5 min de calma andando (de noite, o dobro), um inseto sozinho aparece num ponto
  alto que a sonda vê, a 65–110 m, e fica olhando; um estalo da direção dele avisa. Se a sonda chega a menos de 58 m,
  ou um tiro passa perto e ele não morre em 2 s, ele grita e some. De noite, o grito chama um bando do lado dele,
  10 s depois. Morto calado, não chama nada, e a carcaça dele pode ser lida.

## 5. A sonda

- **O corpo:** o andador de seis patas, com andar em tripé e uma torre que gira 360°. A câmera é a mira.
- **A vida:** 800 (1.200 com a blindagem, 1.000 com o casco das sondas antigas, 1.400 com os dois). Leva 40% de cada mordida e não sara sozinha.
- **O andar:** 3,4 m/s, 4,6 m/s com as pernas rápidas, e corrida a 7 m/s com a marcha de corrida.
- **A pancada:** as patas batem no chão e jogam longe quem encosta.
- **Quando cai:** a carcaça fica onde caiu, o drone voa sozinho até a base e um corpo novo sai 20 s depois. O corpo
  novo já vem com as peças compradas e a munição cheia.

## 6. O drone escaneador

- **O estudo:** a menos de 12 m da beira do lugar, △ (ou E) solta o drone. Ele voa em volta do lugar a 2 m do chão:
  os insetos do chão alcançam, e quem voa também.
- **A sonda perto:** o estudo só anda com a sonda a menos de 25 m do meio do lugar. Mais longe, ele para e avisa.
- **Desistir:** △ de novo chama o drone de volta. O estudo se perde, e a sonda foge.
- **A vida:** 100 (150 com o drone reforçado, 125 com a bateria de cristal, 175 com os dois). Não se conserta no meio do estudo. Guardado no corpo, fora da luta,
  ele sara sozinho.
- **Quando cai:** a partida acaba.

## 7. Os lugares de estudo

- **O nível** vem da distância à base: perto é nível 1, longe é nível 4 **(feito)**. Pela distância, o nível 5 espera
  o mapa maior **(aberto)**; hoje só o último estudo vale nível 5.
- **O tempo do estudo:** 60 s no nível 1, 90 s no 2, 120 s no 3 e 150 s no 4 (180 s no 5). Com o escâner rápido,
  um quarto a menos.
- **A experiência:** o nível × 100.
- **Lugares só de dia ou só de noite** **(feito)**. Cada lugar é sempre, só de dia (20%) ou só de noite (30%),
  pela semente do planeta. O nível 1 é sempre. Um lugar fechado fica apagado na bússola e não deixa o drone sair;
  um estudo que começou não para se a hora virar. **Estudar um lugar da noite rende 50% a mais.**
- **As três famílias de lugares** (docs/VISUAL-LUGARES.md §8–§10) **(as regras feitas; os modelos a fazer)**:
  - **As seis perguntas da colônia** (água, ar, solo, energia, abrigo, perigo) movem a história. A difícil do bioma
    fica no lugar mais longe. No deserto é a água, e o poço só se lê de noite.
  - **Os achados** (o cristal, a pedra, a ossada do bioma e dois achados só dele) dão experiência e os projetos.
    São mais curtos (o tempo × 0,7), com a horda de um nível abaixo e 80 de experiência por nível.
  - **Os dois marcos** (a nave de quem veio antes e o marco do bioma) são as lutas grandes: a horda de um nível
    acima e a experiência × 1,5.
- **O primeiro estudo de cada tipo de lugar** (a nave de quem veio antes, a ossada, o cristal de veio, o ninho
  ativo, a pedra marcada, a árvore da resina), em qualquer partida, abre um projeto da Terra (§10) **(feito)**.
- **O último estudo do planeta** **(feito)**. Com a ficha da colônia completa, a Terra pede o último: no marco do
  bioma (lido ele, na nave; lidos os dois, no lugar não lido mais alto e mais longe), com outra cor na bússola e
  aberto a qualquer hora. Ele vale nível 5:
  180 s e a horda do nível 5. Enquanto ele corre, um feixe de luz sobe do lugar até o céu: é a transmissão final.
  Perdido, o pedido continua de pé; vencido, o planeta está estudado.

## 8. A horda

- **As ondas:** a primeira vem 8 s depois de o drone sair. As outras chegam a cada 15 a 22 s, nascem a 85 m do
  lugar e vêm de dois ou três lados **(feito)**.
- **O tamanho:** a primeira onda tem 12, 22, 36, 54 ou 75 insetos, conforme o nível. Cada onda seguinte tem 15% a
  mais. Era um quarto a mais até os bichos crescerem (relatório §254).
- **O fim:** acabado o estudo, a horda que sobrou vem atrás da sonda. Ela desiste quando a sonda se afasta 80 m do
  lugar, ou depois de 45 s **(feito)**.
- **A água:** os insetos atravessam a água rasa, até 1 m de fundo. Só a água mais funda fecha o caminho deles
  **(feito)**.
- **As espécies e a mistura** (relatório §254): seis espécies, menos tipos com mais acabamento. O nível do lugar é o
  tamanho do incômodo ao ninho. No pequeno vêm rastejadores e poucos corredores; o cuspidor e o couraçado entram no
  médio; a matriz só no extremo:

| Espécie | Quem é | Tamanho | A partir do nível |
|---|---|---|---|
| Rastejador | o menor e o mais comum: vem em matilha colado nas patas | ~1 m | 1 |
| Corredor | o soldado e o trabalhador do ninho: poucos no começo, a maioria nos ninhos e nas ondas grandes | ~2,8 m | 1 |
| Zumbidor | comum onde o ninho é a planta gigante (floresta e alagado); no resto, alguns acompanham o bando | ~1 m de corpo, 4 m de asa | 1 |
| Cuspidor | raro: só na ameaça média ou grande; para longe e cospe ácido | ~3 m | 3 |
| Couraçado | o macho alfa: um corredor maior e blindado (o modelo novo vem com a fase dos insetos) | ~3 m | 3 |
| Matriz | a mãe do ninho, rara: só no caso extremo; lenta, dura de frente, solta crias | ~7,5 m | 5 |

  O saltador, o ferrão, o escavador e a vespa-bomba saíram. O C++ ainda sabe fazê-los
  (`EnxameNo.FORA`).

- **O enxame** roda em C++ e aguenta 1.200 insetos vivos a 60 fps no PC.
- **Os bandos pequenos à noite** **(feito)**. De vez em quando, no caminho entre os lugares, um bando de 7, 10, 13
  ou 16 insetos (pelo nível da área) nasce no escuro a 75 m, atrás da câmera, e caça a sonda. Um grito e a notícia
  dizem de que lado. O primeiro vem 35 a 60 s depois de escurecer, os outros a cada 70 a 110 s. Só vem com o drone
  guardado, sem estudo, sem os drones de manutenção e a mais de 120 m da base.
- **Ler as espécies** **(feito)**. Uma espécie só se conhece lendo uma carcaça dela. Com o drone guardado, sem
  estudo e sem lugar perto, a tela avisa perto de uma carcaça de espécie nova ("△ lê"). O drone para em cima dela e
  a lê em 8 s: não vêm ondas novas, mas a horda que ficou ainda morde. A espécie entra no arquivo da Terra e dá 50 de
  experiência.
- **A espécie na horda** **(feito)**. Quando uma onda ou um bando traz uma espécie pela primeira vez na partida, um
  cartão à direita a apresenta: a lida com o nome, a vida em balas ("vida 8 · 4 balas") e o ponto fraco; as não
  lidas juntas, como "espécies desconhecidas".

## 9. As armas e a munição

Todas se somam, e cada uma tem o seu botão desde o começo. Sem a peça, o botão não faz nada e some da tela. A munição
tem fim: as armas de bala levam muito; as que estouram em área levam pouco. O que acaba, só a base repõe.

| Arma | Custo | Controle | O que faz | Munição |
|---|---|---|---|---|
| Metralhadora rotativa | começo | R2 / clique esquerdo | a linha de tiro principal; esquenta e ferve | 1.500 balas |
| Segunda metralhadora | 150 | junto da primeira | dobra o tiro | as mesmas 1.500 |
| Pancada | começo | □ / X | as patas jogam longe quem encosta | não gasta |
| Foguetes | 250 | segurar R1 / G | rajada de 12 em área | 12 nas caixas + 24 |
| Canhão | 300 | L2 / clique direito | tiro pesado e lento que atravessa a fila | 30 obuses |
| Morteiro | 300 | segurar L1 / R mostra onde cai; soltar dispara | seis tubos em arco longo | 6 nos tubos + 12 |
| Lança-chamas | 250 | segurar ○ / C | jato curto; quem pega fogo morre depois | tanque de 6 s + 24 s |
| Minas | 200 | seta ↓ / Q | solta uma embaixo da sonda; ela arma e estoura | 6 |
| Torre de guarda aranha | 350 | seta → / T | desce, anda até a mira, crava e atira sozinha (metade do dano da bala da sonda); outro toque, volta | 400 balas |
| Drones de apoio | 300 | seta ↑ / Z | dois drones lutam no alto até a energia acabar (metade do dano da bala da sonda) | 350 balas cada |
| Pulso do drone | 300 | seta ← / B | anel de choque em volta do drone; espera de 20 s | não gasta |

- **Uma mira só:** tudo o que atira ou vai a um lugar usa o ponto para onde a câmera olha.
- **O que anda e atira sozinho bate menos** (regra dele): a aranha e os drones de apoio fazem no máximo 50% do dano
  da bala da sonda. Hoje, a aranha faz 6 de dano por segundo e cada drone 5; uma metralhadora da sonda faz 19,6.
- **Os carregadores enchem sozinhos** (as caixas, os tubos, o tanque), mas da reserva da sonda.
- **Sem munição:** um clique seco e o aviso. A aranha sem balas segue cravada, mas não atira. Os drones de apoio sem
  balas voltam ao encaixe.
- **A força de cada arma** ficou boa para ele, jogando (2026-12-07). Se a munição atrapalha, ele vai sentir jogando
  **(aberto)**.

## 10. As melhorias

O custo é só experiência. Com tudo, armas e melhorias somam 3.350.

| Melhoria | Custo | O que faz |
|---|---|---|
| Blindagem | 150 | metade a mais de vida no corpo |
| Pernas rápidas | 150 | anda a 4,6 m/s e vira mais rápido |
| Marcha de corrida | 200 | corre a 7 m/s |
| Drone reforçado | 200 | metade a mais de vida no drone |
| Escâner rápido | 250 | o estudo leva um quarto a menos |

As melhorias do drone ficam com ele. As do corpo vão para cada corpo novo.

**Os projetos da Terra** **(feito)**. O primeiro estudo de cada tipo de lugar, em qualquer partida, abre um projeto.
Ele aparece na hora no menu, numa parte "Projetos da Terra", e fica aberto em todas as partidas seguintes, comprado
com a experiência da partida. Os fechados aparecem apagados, com o tipo de lugar que os abre.

| Lugar | Projeto | Custo | O que faz |
|---|---|---|---|
| Sonda antiga | Casco das sondas antigas | 200 | +25% de vida no corpo |
| Ossada | Pontos fracos | 250 | +15% de dano das metralhadoras |
| Cristal de veio | Bateria de cristal | 200 | +25% de vida no drone |
| Ninho abandonado | Cheiro de ninho | 150 | os bandos da noite vêm com metade dos insetos |
| Pedra marcada | Tripé firme | 250 | as mordidas tiram 15% menos do corpo |
| Poça de resina | Solda de resina | 150 | o conserto e a reposição na metade do tempo |

## 11. A base, o conserto e a reposição

- **Um menu só** ("Conserto e melhorias", no botão da vista do drone), em duas colunas: o conserto e as armas à
  esquerda, o corpo e o drone à direita.
- **Os drones de manutenção** vêm da base e trabalham com a sonda parada:
  - instalam cada peça comprada (5 s cada);
  - soldam o corpo (uns 18 s de vazio a cheio);
  - repõem a munição, as minas, a aranha e os drones de apoio caídos (3 s).
- **O drone de carga:** quando há o que repor, um terceiro drone, maior, vem junto com uma caixa de munição verde
  pendurada em quatro cabos. Ele desce a caixa sobre a traseira da sonda parada, a reposição corre, a caixa entra na
  sonda e ele volta vazio. A reposição só começa com a caixa embaixo **(feito, em cinza)**.
- **Só fora da luta** e com o drone guardado. Se a luta começa no meio, o pedido fica, e a base manda de novo quando
  acalma.
- **Sem custo:** o que custa é o tempo parado e a viagem dos drones. É o momento de calma entre as lutas.
- **A sonda escolhe quando parar:** dá para seguir ferida ou com pouca munição. A tela lembra quando algo está
  abaixo da metade.

## 12. O progresso

- **Na partida:** a experiência dos estudos e das carcaças lidas compra as armas, as melhorias e os projetos
  **(feito)**.
- **Entre partidas** **(feito)**: cada estudo e cada leitura transmitem na hora para o arquivo da Terra
  (`user://arquivo_terra.json`, fora do save da partida). Ele guarda as espécies lidas, os lugares estudados por
  tipo, os projetos abertos, um registro por planeta e quantas sondas a Terra já mandou. O que se perde com o drone é
  a experiência da partida e o que foi comprado com ela.
- **O fim do planeta** **(feito)**: com a ficha da colônia completa, o último estudo (§7). Vencido, vem outro planeta.

## 13. O começo, a derrota e o recomeço

- **O menu:** Continuar, Novo jogo, Arquivo da Terra, Ajustes e Sair. Novo jogo sorteia o planeta, salta até ele e
  desce; a descida é a tela de carga **(feito)**. Continuar desce no planeta do save e volta à partida **(feito)**.
- **O save** **(feito)**: um só. Grava na calma (sem luta nem bando, drone guardado, nenhum inseto a 60 m), a cada
  30 s e ao sair pela pausa ou fechar a janela. Fora da calma, sair volta ao último save, e a pausa diz de quando ele
  é. Guarda a partida inteira: os lugares estudados, a experiência, as compradas e as pendentes, onde a sonda está, a
  vida do corpo e do drone, a munição de cada arma, a hora, os ninhos caídos e os destroços lidos. Os insetos, a
  sucata e as minas no chão não voltam. A partida perdida apaga o save; a vencida grava a sonda ficando no planeta.
  O próximo planeta e o Novo jogo também apagam.
- **O Arquivo da Terra** no menu **(feito)**: as sondas mandadas, as dez espécies (lidas com a vida, as balas, onde e
  quando; as outras "desconhecida"), os lugares estudados por tipo, os seis projetos e os planetas.
- **O corpo cai:** a partida segue, com um corpo novo em 20 s **(feito)**.
- **O fim da partida** **(feito)**: o drone cai ("SINAL PERDIDO") ou o último estudo é vencido ("PLANETA
  ESTUDADO"). A tela é a mesma: o planeta, o tempo, os estudos, a experiência, os insetos mortos, os corpos perdidos
  e o que foi à Terra nesta partida (espécies lidas e projetos abertos). {pular} vai ao próximo planeta, de outro
  bioma, pelo salto e pela descida do menu.
- **Ficar no planeta estudado** **(feito)**: na vitória, {agir} fica no planeta. A partida segue com tudo o que foi
  comprado, os lugares que sobraram, as noites e os bandos; o feixe fica de pé como marco. No arquivo, o planeta já
  conta como estudado. "Partir para o próximo planeta", na pausa, traz de volta a tela do fim com o resumo de tudo.
  Se o drone cair depois, é o sinal perdido, mas o planeta segue estudado.

## 14. Os controles

| Controle | Teclado e mouse | O que faz |
|---|---|---|
| Analógico esquerdo | WASD | anda e vira |
| Analógico direito | mouse | a câmera e a mira |
| R2 | clique esquerdo | metralhadoras |
| L2 | clique direito | canhão |
| R1 | G | foguetes |
| L1 | R | morteiro (segurar mira, soltar dispara) |
| □ | X | pancada |
| ○ | C | lança-chamas |
| △ | E | solta e chama de volta o drone escaneador |
| X | espaço | marcha de corrida |
| Setas ← ↑ → ↓ | B, Z, T, Q | pulso, drones de apoio, aranha, minas |
| Create / touchpad | M | conserto e melhorias |

## 15. A tela

- **Em cima:** a bússola com os lugares, o nome e o nível do lugar perto, a experiência, a hora ("dia · a noite em
  6 min") e o drone.
- **Embaixo, à esquerda:** o quadro da sonda, com a vida e uma linha por arma (o calor, a carga, a munição).
- **Ao lado dele:** a cruz das ordens das setas, cada braço com o seu estado.
- **No meio, durante o estudo:** a barra do estudo, as ondas e os avisos.
- **À direita:** os cartões das espécies novas na horda.
- **A sonda vista de lado** no lugar da lista do menu **(P6)**.

## 16. O que vem

| Etapa | O que entra |
|---|---|
| **P6. A cara** | o corpo da sonda refeito (sem a cabine, o chassi 0,9 m mais comprido, as peças no lugar); o drone escaneador pela folha 2D; os drones de manutenção; a tela da sonda de lado; a arte dos lugares |

## 17. Em aberto (decisões dele)

- Se a munição contada atrapalha a diversão (ele vai sentir jogando).
- O desenho do drone escaneador (P6, pela folha 2D com três caminhos).
- A base num lugar sorteado e os prédios dela crescendo com a experiência; os prédios de personalização.
- O nível 5 e um mapa maior que 2 km.
- Os números da P4: a ficha completa até o último; o último com 180 s e a horda do nível 5; 8 s e 50 de experiência por
  carcaça; os custos e os efeitos dos seis projetos.
- Quantos planetas e quais.
- Os lugares em três famílias (as perguntas da colônia movem a história; os achados e os marcos dão experiência e
  diversão) e a cara de cada bioma: decidido o papel de cada família, falta a folha dos biomas
  (`docs/VISUAL-LUGARES.md` §8).

## 18. As regras de produção

- **Diversão antes de lustrar** (regra dele): acabamento, modelos e ambiente vêm por último, só antes de prints ou da
  história. Um pedido que fira a regra é questionado antes de ser feito.
- **Forma nova:** primeiro uma folha 2D com três caminhos; o 3D só depois da escolha dele.
- **Assets e sons de fora:** só com o ok dele, cada vez.
- **Desempenho:** o jogo fluido é 60 fps no PC Bazzite; o Mac é a referência de PC fraco.
- **Testes:** a bateria completa roda só quando ele fecha os pedidos e aprova.
- **Commit e push a cada etapa.** A build no PC só quando ele avisar que ligou.

## 19. A tecnologia

- **Motor:** Godot 4.7, GDScript.
- **O enxame:** uma extensão em C++ (`libenxame`) faz o campo de caminho, o movimento e as mordidas de milhares de
  insetos. Cada mudança nela pede refazer a biblioteca do Linux no PC.
- **O terreno:** uma extensão em C++ (`libterrain`).
- **Os bots de conferência:** `--foto-sonda` joga o ciclo sozinho e tira fotos; `--foto-sonda --armas` instala tudo
  e confere cada arma, a munição e a reposição; `--foto-sonda --noite` confere o céu nas horas, os lugares
  do dia e da noite, um bando e a experiência da noite. Para jogar: `--hora=0.8` começa de noite e `--dia-rapido`
  passa o dia 20 vezes mais rápido. `--foto-sonda --arquivo` confere o arquivo da Terra, a leitura de carcaça, os
  projetos, o último estudo e as telas do fim, num arquivo próprio dos bots (`user://arquivo_terra_bot.json`);
  `--foto-arquivo` fotografa a tela do arquivo no menu. `--foto-sonda --calma` confere os destroços, a caixa-preta,
  os rastros, os sons de longe e o vigia.
- **O jogo antigo** (o robô, a base que se constrói, a tropa, as máquinas e a missão) saiu na limpeza do relatório
  §162. Ele está inteiro na marca `antes-da-limpeza` do git.
- **O modo de teste:** o arquivo `user://tudo_liberado` (ou `--tudo-liberado`) dá experiência para comprar tudo na
  sonda.
