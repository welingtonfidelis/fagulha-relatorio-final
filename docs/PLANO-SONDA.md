# A sonda: o plano do jogo novo

O que o jogo é hoje está no `docs/GDD.md` (relatório §158); este plano guarda a história da virada e as etapas.

Escrito em 2026-12-07, depois de ele jogar a M1 da defesa do posto (relatório §147) e decidir mudar a ideia do
jogo (relatório §148). Este plano toma o lugar de `docs/PLANO-DEFESA-DO-POSTO.md`, que fica parado na M1.

Do que ele gostou na M1: o tom escuro, "mais adulto", e a horda grande. O que ele quer largar: o robô humanoide e a
defesa de um lugar fixo.

**A ideia em uma frase:** uma sonda aranha anda por um planeta que ninguém pisou, estuda o que encontra e segura a
horda que cada estudo acorda.

## 1. A história

A Terra mandou naves para vários planetas. Cada nave solta o equipamento de uma base que se constrói e trabalha
sozinha, para estudar o planeta e dizer se um dia ele pode receber gente. Cada partida é uma dessas naves, num
planeta novo.

- **A base** pousa num lugar sorteado, numa região segura. Robôs operários saem atrás de recursos e voltam; prédios
  novos aparecem conforme a sonda ganha experiência. O jogador não manda em nada disso. A base nunca é atacada.
- **A sonda** é o jogador: um robô aranha de seis patas, o andador de hoje, sem lugar para outro robô entrar. Ela
  anda pelo planeta e estuda lugares, coisas e criaturas.
- **O drone escaneador** sai do corpo da sonda para estudar: voa em volta do que está sendo lido. É a mente da sonda,
  a "fagulha" que dá nome ao jogo: quando o corpo cai, ele volta à base e entra num corpo novo; quando ele cai, a
  sonda acaba.
- **As criaturas** se sentem ameaçadas pelo estudo e atacam em hordas.

## 2. As decisões dele (2026-12-07)

- **A sonda é o andador** (seis patas, corpo R1, relatório §57–§59), sem a cabine. As pontas das patas ficam como a
  imagem que ele mandou: a perna afina e termina num bloco retangular, cor de ferrugem, sem garras
  (`docs/referencias/pe_sonda.png`).
- **A base** fica num lugar sorteado a cada partida e planeta, é autônoma e nunca é atacada. No começo não há nada
  para fazer nela; ele pode voltar para ver como está. Prédios de personalização podem vir depois.
- **O estudo:** perto de um lugar, a sonda solta o drone, que voa em volta escaneando. As criaturas atacam em hordas.
  A sonda segura a posição e protege o drone até o fim; depois foge ou vence e vai embora.
- **Os lugares** ficam longe uns dos outros. Cada um tem o seu tempo de estudo e os seus inimigos. Não há ordem
  certa, mas um lugar pode ser forte demais para o nível da sonda, e ela volta depois.
- **Dia e noite** passam durante a partida. Alguns lugares só aparecem de dia, outros só de noite.
- **O clima:** as lutas tensas e assustadoras; a exploração quase sempre em paz, para contemplar o lugar, com sinais
  no caminho, e um bando pequeno de vez em quando, só à noite.
- **As armas** se abrem com a experiência. Começa com uma metralhadora rotativa; depois a segunda metralhadora,
  mísseis, morteiros, granadas e outras (o plano das armas é à parte, com ele).
- **As melhorias:** o botão que hoje mostra a vista do drone mostra a sonda de lado, com o que dá para pedir. O custo
  é só experiência. Drones de manutenção vêm da base até a sonda e instalam a peça ou mudam o corpo (defesa,
  velocidade).
- **A morte:** se o corpo cai, a carcaça fica e o drone volta à base para entrar num corpo novo. Se o drone cai, a
  partida acaba.
- **O que fica entre partidas:** o que já foi enviado à Terra fica e abre coisas na próxima partida.
- **Um planeta por partida.** O jogo novo começa em outro planeta; quem perde pode recomeçar em outro planeta.

## 3. As propostas que vieram na conversa

Ele viu e não recusou; mudam se ele quiser, jogando.

- **Cada espécie tem um papel contra o drone:** a massa vem na sonda, os saltadores pulam no drone, os voadores
  caçam o drone, os cuspidores atiram nele. Proteger o drone é escolher em quem atirar primeiro.
- **Segurar, não limpar.** Uma sonda sozinha não mata milhares. A horda não acaba enquanto o estudo corre. Quando o
  estudo termina, ela segue por um tempo e desiste se a sonda se afastar: fugir é parte da graça.
- **Chamar o drone de volta:** para o estudo no meio, perde o progresso, e a sonda foge. É a saída de quem escolheu
  um lugar forte demais.
- **O perigo se lê de longe:** cada lugar mostra o nível dele antes de começar. Perto da base é fácil, longe é
  difícil: o mapa é a curva de dificuldade.
- **Melhorias só fora da luta:** os drones de manutenção levam um tempo para chegar, e isso é um momento de calma.
- **Cada estudo transmite na hora.** O arquivo da Terra guarda as espécies (a próxima sonda já sabe o nome, o ponto
  fraco e a vida de cada uma; a que ninguém estudou aparece como "desconhecida"), os lugares e os projetos novos
  que a experiência pode comprar. O que se perde com o drone é a experiência da partida e o que foi comprado com ela.
- **O fim do planeta:** depois de estudar o bastante, abre o último estudo, o mais longo; a sonda segura a maior
  horda enquanto a transmissão final sobe. Depois, outro planeta. Uma partida de 1 a 2 horas.

## 4. O ciclo e os primeiros números

Números de partida, para ajustar jogando.

1. **Explorar** (em paz). A bússola mostra os lugares que os sensores pegam, com o nível de 1 a 5.
2. **Estudar.** △ perto do lugar: o drone sai e circula em volta dele, 2 m acima do chão (mais alto, só os
   voadores alcançam).
   - O estudo dura de 60 s (nível 1) a 180 s (nível 5).
   - Ele só anda com a sonda a menos de 25 m do lugar; longe, para e avisa.
   - △ de novo chama o drone de volta: o estudo para e perde o que fez.
3. **A horda.** Começa uns 8 s depois do drone sair, de dois ou três lados, em ondas a cada 15 a 25 s, maiores
   com o nível do lugar.
4. **O fim do estudo.** O drone volta ao corpo, a experiência entra (nível × 100) e o estudo é transmitido. A horda
   segue uns 20 s e desiste quando a sonda está a mais de 80 m.
5. **Consertar e melhorar**, fora da luta. O corpo não sara sozinho: o conserto é pedido e vem da base (§150).

- **O drone** tem 100 de vida e não se conserta no meio do estudo.
- **O corpo** tem 800 de vida (o andador de hoje) e leva 40% das mordidas. Morto, o drone voa sozinho até a base e um corpo novo sai em 20 s.
- **Os níveis pelo mapa:** nível 1 até uns 300 m da base, nível 5 perto da borda.

## 5. O que fica do jogo de hoje

- **Fica:** o mapa de 2 km com os planetas sorteados, o enxame em C++, as espécies e as mortes, o andador com o andar
  em tripé, a metralhadora e os foguetes, o estudo com △ e o raio, os coletores (viram os operários), os prédios
  (viram a base que se faz sozinha), os drones, os sons e a música, o save, os menus e os ajustes.
- **Sai:** o RECON-01, a construção pelo jogador, o metal, os créditos e os marcos, a tropa, as torres, as armaduras
  compradas, as hordas pelo relógio.
- **Nada se apaga.** O estado de hoje fica na marca `antes-da-sonda` do git. O Novo jogo antigo e a Missão ficam no
  menu até a sonda ficar no lugar deles.

## 6. As etapas

Cada etapa termina numa build no PC que ele joga e julga. Commit e push a cada etapa.

### P0. A virada (feita, commit 5dd2bca)

- A marca `antes-da-sonda` no git e este plano.

### P1. O ciclo em cinza (feita, relatório §149)

Para saber se é divertido antes de qualquer arte.

- "Sonda" no menu e `--sonda`.
- A sonda é o andador, direto, sem sair dele. Só a metralhadora rotativa.
- A base pronta e quieta num lugar sorteado, com os coletores saindo; nada a construir.
- Os lugares de estudo com nível, longe uns dos outros.
- O estudo pelo drone: sai do corpo, circula, tem vida; △ de novo chama de volta.
- A horda que vem ao lugar, ataca a sonda e o drone, e desiste quando a sonda se afasta.
- A morte do corpo: carcaça no chão, o drone voando para a base, o corpo novo.
- A morte do drone: a tela do fim, com recomeçar em outro planeta.
- A experiência e melhorias simples (a segunda metralhadora, os foguetes e a blindagem), instaladas na hora.

Ele julga: segurar o drone é divertido? A fuga? O tempo entre um lugar e outro?

### A regra da ordem (dele, 2026-12-07)

"Detalhes de acabamento, design de modelos e ambiente, ou coisas que não impactam diretamente a jogabilidade, devem
ficar por último e vir apenas antes de precisarmos tirar prints ou montar algo na história. A prioridade é fazer o
jogo divertido e interessante antes de lustrar." Por isso as etapas foram reordenadas: a arte, que era a P2, foi
para o fim (P6). Pedido que fira a regra: eu pergunto antes de fazer.

### P1.1. O retorno da P1 (feita, relatório §150)

- O saltador não gruda mais no drone escaneador: morde de baixo, como os outros (C++).
- O corpo não se conserta sozinho: o jogador pede, e dois drones de manutenção vêm da base e soldam com a sonda
  parada. Dá para seguir sem consertar. O drone escaneador segue se consertando guardado no corpo.

### P2. As armas e as melhorias (aprovada jogando no Mac, 2026-12-07)

- **O retorno dele:** "ficaram boas as armas e equipamentos, o desing está bem feio ainda, mas depois melhoramos".
  A força e os controles ficam como estão; a cara das peças vai para a P6.
- **A munição tem fim (pedido dele, relatório §157):** a metralhadora e o canhão levam muito; foguetes, morteiro,
  lança-chamas e minas levam pouco. A base repõe pelo pedido de conserto, fora da luta. Ele vai sentir jogando se
  atrapalha.

- Feito (relatório §151): os drones de manutenção trazem e instalam as melhorias, uma a uma, com a sonda parada.
  A luta interrompe; o pedido fica e a base manda de novo na calma. Melhorias novas: pernas rápidas, marcha de
  corrida, drone reforçado, escâner rápido.
- Decidido por ele (2026-12-07, relatório §154): entram todas as armas da tabela abaixo, e tudo se soma ("pra
  enfrentar os desafios mais difíceis futuros"). Antes de fazer, ele quis discutir os controles; eles estão logo
  depois da tabela.
- Feito (relatório §155): as dez armas, pelos controles abaixo, em cinza. O menu de conserto e melhorias ficou em
  duas colunas. O conserto também repõe as minas, a aranha e os drones de apoio. Esperando ele jogar.

#### As armas (aprovadas)

A pergunta de cada arma: que ameaça ao drone ela resolve? Hoje há a metralhadora rotativa e a pancada no começo, e a
segunda metralhadora e os foguetes para comprar.

| Arma | Custo | O que faz | Contra o quê |
|---|---|---|---|
| Metralhadora rotativa | começo | a linha de tiro principal, na torre | tudo, um de cada vez |
| Pancada | começo | as patas batem no chão e jogam longe quem encosta | quem morde a sonda |
| Segunda metralhadora | 150 | dobra o tiro (já no jogo) | a massa |
| Foguetes | 250 | rajada de 12 em área (já no jogo) | os grupos que chegam |
| Minas | 200 | a sonda espalha minas em volta do lugar nos 8 s antes da primeira onda | preparar o lugar |
| Morteiro | 300 | arco longo no ponto mirado; quebra a onda antes de ela chegar (o do cerco) | a onda que vem de um lado |
| Pulso do drone | 300 | o drone solta um anel de choque que joga longe quem chega nele; espera de 20 s | os saltadores e a massa no drone |
| Torre de guarda aranha | 350 | ideia dele (§153): uma aranha pequena guardada na traseira desce, anda até onde ele pedir, crava as patas e atira sozinha; sobe de volta quando ele mandar desmontar. Destruída, a base põe outra no conserto | o lado que a sonda não olha |
| Drones de apoio | 300 | ideia dele (§153): dois drones pequenos nas laterais de trás que lutam em volta da sonda com uma metralhadora leve; a energia acaba e eles voltam ao encaixe para carregar | os que chegam por trás e os saltadores |
| Lança-chamas | 250 | jato curto que queima a massa colada nas patas | rastejadores e corredores |
| Canhão | 300 | tiro pesado e lento que atravessa a fila (o do cerco) | os couraçados |

O rascunho de lugar, com todas, está na §153.

#### Os controles (aprovados por ele: "Serve, pode seguir"; feitos na §155)

As regras da proposta:

1. **Uma mira só.** A torre olha para onde a câmera olha (o analógico direito). Tudo o que atira ou vai a um lugar
   usa esse ponto.
2. **Cada tipo de ação tem o seu grupo de botões.** Gatilhos e ombros disparam as armas. As setas dão as ordens:
   aos aliados, às minas e ao pulso do drone. Os botões da frente cuidam do corpo de perto e do drone.
3. **Cada peça tem o seu botão desde o começo.** Comprar não muda um botão que ele já sabe. O botão sem peça não
   faz nada e não aparece na tela.
4. **O que não pede decisão acontece sozinho.** Os drones de apoio voltam sozinhos para carregar, e a aranha atira
   sozinha.

| Controle | Teclado e mouse | Peça | Como |
|---|---|---|---|
| R2 | clique esquerdo | Metralhadoras | segurar; a segunda atira junto (como hoje) |
| L2 | clique direito | Canhão | toque: um tiro pesado onde está a mira, com espera (o L2 do cerco) |
| R1 | G | Foguetes | segurar: a rajada de 12 (como hoje) |
| L1 | R | Morteiro | segurar: aparece no chão o círculo onde cai; soltar: os tubos disparam em arco |
| □ | X | Pancada | toque (como hoje) |
| ○ | C | Lança-chamas | segurar: um jato curto para a frente |
| △ | E | Drone escaneador | toque: solta perto de um lugar e chama de volta (como hoje) |
| seta ← | B | Pulso do drone | toque: o anel de choque em volta do drone; espera de 20 s |
| seta ↑ | Z | Drones de apoio | toque: saem e lutam; outro toque: voltam. Sem energia, voltam sozinhos |
| seta → | T | Torre de guarda aranha | toque: desce, anda até a mira e crava; outro toque: volta e sobe |
| seta ↓ | Q | Minas | toque: solta uma embaixo da sonda; leva 6 |
| X | espaço | Marcha de corrida | segurar andando para a frente, ou o analógico até o fim (como hoje) |
| Create / touchpad | M | Conserto e melhorias | como hoje |

O que se gasta a base repõe no conserto: as minas, a aranha destruída e o corpo. Os drones de manutenção trazem
tudo junto. Assim, parar para pedir o conserto também é reabastecer.

Na tela, a lista da direita fica com as armas dos gatilhos e dos ombros, cada uma com a sua barra. As ordens das
setas aparecem numa cruz pequena no canto, cada braço com a sua carga ou espera.

Os pontos para ele julgar:

- **As setas pedem o polegar esquerdo:** a sonda para por um instante. Para dar uma ordem, isso serve. As armas,
  que se usam andando, ficaram todas nos gatilhos e nos ombros.
- **O pulso pode ser sozinho:** ele sai quando o drone está cercado. A proposta é o botão, porque ver o drone
  apertado e salvá-lo é uma decisão boa.
- **O medidor de desempenho:** a conferência no código mostrou que, no jogo, o medidor já é só o F3. L1 e R1
  juntos só valem na tela do robô. Na sonda, nada conflita.
- **No teclado:** as setas ficaram com Z, B, Q e T no lugar de 1 a 4. São as teclas que as setas já tinham no robô,
  e só elas têm imagem de botão no jogo.

### P3. Dia e noite (feita, relatório §161; aprovada jogando, 2026-12-10)

- O tempo passando, com o céu, o sol e a lua: um dia de 20 min (12 de sol, 8 de noite).
- Lugares só de dia e só de noite: os da noite brilham e rendem 50% a mais.
- Os bandos pequenos à noite; a luz da sonda: holofote na torre, faróis e a luz do drone.

### A limpeza do jogo antigo (feita, relatório §162)

- Pedido dele antes da P4: o menu com Continuar e Novo jogo, só a sonda no jogo. O robô, a base que se constrói, a
  tropa, as máquinas e a missão saíram; o jogo antigo fica na marca `antes-da-limpeza`.
- O save da sonda ainda não existe (Continuar apagado): fica para depois, com ele.

### O save da sonda (feito, relatório §166; aprovado jogando, 2026-12-10)

O Continuar do menu volta à partida da sonda. Um save só, no mesmo arquivo de antes (`user://relatorio.save`, com a
cópia `.anterior`); os saves do jogo antigo não abrem.

1. **Quando grava:** só na calma (`ModoSonda.calma`: sem luta nem bando, drone guardado, os drones de manutenção
   parados e nenhum inseto a 60 m). Grava a cada 30 s de calma, logo no começo da partida, e ao sair pela pausa ou
   fechar a janela, se for calma. Fora da calma, sair volta ao último save, e a pausa diz de quando ele é.
2. **O que guarda:** o planeta; os lugares estudados e o último estudo pedido; a experiência, as compradas e as
   pendentes; os contadores da partida (estudos, corpos, mortos, tempo); as espécies vistas e lidas; os projetos
   abertos; onde a sonda está e para onde olha; a vida do corpo e do drone; a munição de todas as armas, as minas, a
   aranha e os drones de apoio (caídos ficam caídos, esperando o conserto); a hora do dia; os ninhos caídos e
   feridos; os destroços lidos e os lugares que eles mostraram.
3. **O que não guarda:** os insetos (a calma não tem nenhum perto), a sucata dos corpos de antes, as minas no chão
   (gastas, como se tivessem estourado), a aranha cravada (volta ao corpo).
4. **O fim da partida:** perdida, o save some (o Continuar apaga). Vencida, grava a sonda já ficando no planeta
   estudado: fechando o jogo na tela da vitória, o Continuar volta a ele. O próximo planeta e o Novo jogo apagam o
   save.
5. **O arquivo da Terra:** o Continuar segue no mesmo registro de partida (não conta uma sonda nova).
6. **O bot:** `--foto-sonda --save` joga um pouco, grava, monta o jogo de novo pelo save e confere que tudo voltou.

### P4. O arquivo da Terra e o fim do planeta (feita, relatório §163; aprovada jogando, 2026-12-10)

- A transmissão a cada estudo e o arquivo entre partidas: espécies, lugares, projetos.
- O estudo final e a transmissão que sobe.
- A tela do fim da partida e recomeçar em outro planeta.

**Os passos (2026-12-07, relatório §163).** Os números são primeiros chutes, para ele julgar jogando.

1. **O arquivo da Terra** (`ArquivoTerra`, em `user://arquivo_terra.json`, fora do save da partida). Ele fica de uma
   partida para a outra e é gravado na hora de cada transmissão. Guarda:
   - as espécies lidas, com o planeta e a data;
   - os lugares estudados de cada tipo;
   - os projetos abertos;
   - os planetas, um registro por partida (nome, bioma, estudos, experiência, mortos, corpos, se venceu);
   - quantas sondas a Terra já mandou.

   Os bots usam outro arquivo, zerado no começo.
2. **Ler uma carcaça:** é assim que uma espécie entra no arquivo.
   - **Quando:** com o drone guardado, sem estudo correndo e sem lugar perto, △ perto de uma carcaça (até 10 m) de
     uma espécie que o arquivo ainda não tem.
   - **A leitura:** o drone sai, para em cima da carcaça e a lê em 8 s. Não chamam ondas novas, mas a horda que
     ficou do estudo pode morder. Vale a mesma regra de longe do estudo (25 m), e △ de novo cancela.
   - **O fim:** a espécie entra no arquivo ("ESPÉCIE CATALOGADA", com a vida e o ponto fraco) e dá 50 de
     experiência.
   - **A dica:** perto de uma carcaça dessas, a tela diz "carcaça de uma espécie desconhecida · △ lê".
3. **A espécie na horda:** a primeira vez que cada espécie vem numa partida, a tela a apresenta.
   - **Lida:** o nome, a vida ("4 balas") e o ponto fraco.
   - **Não lida:** "espécie desconhecida · leia uma carcaça depois da luta".
4. **Os projetos da Terra:** o primeiro estudo de cada tipo de lugar, em qualquer partida, faz a Terra responder com
   um projeto.
   - **Onde aparece:** na hora na lista do conserto e das melhorias, e daí em diante em todas as partidas, comprado
     com a experiência da partida. Os ainda fechados aparecem apagados, com o tipo de lugar que os abre.
   - **Os seis:**

     | Lugar | Projeto | Custo | O que faz |
     |---|---|---|---|
     | Sonda antiga | Casco das sondas antigas | 200 | +25% de vida no corpo |
     | Ossada | Pontos fracos | 250 | +15% de dano das metralhadoras |
     | Cristal de veio | Bateria de cristal | 200 | +25% de vida no drone |
     | Ninho abandonado | Cheiro de ninho | 150 | os bandos da noite vêm com metade dos insetos |
     | Pedra marcada | Tripé firme | 250 | as mordidas tiram 15% menos do corpo |
     | Poça de resina | Solda de resina | 150 | o conserto e a reposição na metade do tempo |
5. **O último estudo:**
   - **Quando abre:** depois de 8 estudos na partida, a Terra pede o último. É o lugar não lido de nível mais alto,
     o mais longe da base, marcado na bússola com outra cor. Ele se lê a qualquer hora.
   - **Como é:** 180 s, com a horda do nível 5. Enquanto ele corre, um feixe sobe do lugar até o céu: é a
     transmissão final.
   - **Se perder:** com o drone chamado de volta ou o estudo perdido, o último estudo continua lá.
   - **Se vencer:** o planeta está estudado.
6. **A tela do fim:** a mesma para a vitória ("PLANETA ESTUDADO") e para a derrota ("SINAL PERDIDO").
   - **O resumo:** o planeta, o tempo, os estudos, a experiência, os mortos e os corpos perdidos.
   - **O que foi à Terra:** as espécies lidas e os projetos abertos nesta partida.
   - **Depois:** {pular} vai para o próximo planeta pelo salto e pela descida do menu.
7. **O arquivo no menu:** o botão "Arquivo da Terra", entre Novo jogo e Ajustes, mostra:
   - as sondas mandadas e os planetas;
   - as dez espécies (lidas com vida e ponto fraco; as outras como "desconhecida");
   - os lugares estudados por tipo;
   - os projetos, abertos e fechados.
8. **O bot:** `--foto-sonda --arquivo` confere tudo isso com fotos.

### P5. A calma (feita, relatório §165; aprovada jogando, 2026-12-10)

- Os sinais no caminho: rastros, sons longe, um inseto olhando de uma crista.
- Os destroços das sondas que vieram antes.

**Os passos (2026-12-07, relatório §165).** A regra: cada sinal diz alguma coisa a quem joga (para onde ir, o que
vem), não é só enfeite. Os números são primeiros chutes, para ele julgar jogando. O visual é em cinza, com o que já
existe; a cara fica para a P6.

1. **Os destroços das sondas que vieram antes:** a Terra já mandou sondas a este planeta, e elas caíram.
   - **Onde:** 4 por planeta, pela semente. Ficam entre os lugares, a mais de 150 m da base e a mais de 60 m dos
     lugares e dos ninhos.
   - **Como são:** o corpo da própria sonda (`andador.glb`), escuro de ferrugem, tombado e meio enterrado. Uma luz
     vermelha pisca devagar: de noite, ela se vê de longe e chama a explorar.
   - **Na bússola:** só depois de visto (a menos de 80 m), como um sinal apagado, diferente dos lugares.
   - **Ler a caixa-preta:** △ perto (até 10 m), com o drone guardado, sem estudo e sem lugar perto. O drone lê em 5 s,
     sem horda. Uma vez por destroço. O que dá:
     - **o diário dela:** uma linha do que ela viu, de uns 12 textos curtos (o planeta, os bichos, o medo do drone);
     - **o que sobrou nela:** a munição, as minas e o resto repostos na hora, sem chamar os drones da base;
     - **para onde ela ia:** o lugar mais perto que a sonda ainda não conhece aparece na bússola.
2. **Os rastros:** trilhas de pegadas no chão, que saem de cada ninho para os dois lugares mais perto dele.
   - Pares de marcas escuras, como passos de inseto, seguindo o chão; mais fortes perto do ninho.
   - Seguir uma trilha leva a um lugar, mesmo além do alcance dos sensores.
3. **Os sons de longe:** na calma (sem luta e com o drone guardado), a cada 25 a 50 s, um som de inseto vem da
   direção do lugar não lido ou do ninho vivo mais perto (até 350 m).
   - De dia é um estalo ou um zumbido fraco; de noite, um grito baixo.
   - Ele toca a uns 70 m da sonda, naquela direção: o ouvido aponta para onde há o que estudar.
4. **O vigia na crista:** de vez em quando, um inseto sozinho para num ponto alto, a 60–110 m da sonda, e fica
   olhando. Um estalo da direção dele avisa que apareceu; a tela não diz nada.
   - **Quando:** um a cada 3–5 min de calma andando; de noite, mais vezes.
   - **A espécie:** a do nível da área.
   - **Se a sonda chega a menos de 45 m, ou atira perto e não o mata,** ele grita e some.
   - **De noite, o grito chama um bando:** ele vem do lado do vigia, uns 10 s depois.
   - **Morto antes de gritar:** não chama nada, e a carcaça dele pode ser lida.
5. **O bot:** `--foto-sonda --calma` confere tudo isso com fotos: um destroço de dia e de noite, a leitura dele, os
   rastros, um som de longe e o vigia (o que foge e o que morre).

### P6. A cara (por último, antes dos prints e da história)

- **O impacto dos tiros** (ele, 2026-12-08; feito no relatório §169, aprovado jogando em 2026-12-10): a bala quase não deixava marca onde batia. Dá para melhorar, e não é
  limite da Godot nem falta de trabalho 3D dele: é um trabalho de efeitos.
  - **No chão e na pedra:** poeira e terra espirrando, lascas voando, faísca na pedra, uma marca escura no chão
    (decal), um clarão curto e o som do impacto. As armas grandes (canhão, morteiro, foguete) com cratera marcada e a
    câmera tremendo pela distância.
  - **No inseto:** um esguicho do líquido dele, o corpo trancando com a pancada, pedaços soltos na morte e o brilho
    rápido de acerto.
  - **Cavar o chão de verdade** (mudar o relevo do Terrain3D) dá, mas é caro e não combina com o enxame, que anda
    pela grade dele. A marca no chão (decal) dá a mesma impressão sem esse custo.
  - **A decisão dele (2026-12-08):** fica na P6. Como mexe no jogar (saber que acertou e onde), é o primeiro passo
    da P6, antes do que é só cara.
  - **Na água** (ele, 2026-12-08; feito no relatório §170): o respingo, o anel e a coluna d'água das explosões, na
    superfície e não no fundo do lago.
- O corpo da sonda: a cabine sai; o chassi fica 0,9 m mais comprido, com o drone num berço atrás da torre e o
  morteiro em ferradura em volta dele; a aranha na traseira e os encaixes dos drones de apoio nas laterais de trás
  (pedido dele, rascunho de lugar na §153). As pontas das patas já foram feitas (§149.1).
- O drone escaneador: folha 2D com três caminhos, depois o 3D. Os drones de manutenção.
- A tela da sonda vista de lado, no lugar da lista do conserto e das melhorias.
- As vistas e a arte do lugar, com as referências dele.
- ~~**A base viva**~~ (ele, 2026-12-08; feita, relatório §247, VISUAL-BASE §12, falta jogar): robôs extratores entrando e saindo com os recursos; outras máquinas e drones
  construindo e consertando; o chão em volta pisoteado e amassado; o lugar da base com mais cara de coisa feita.
  **Tudo só visual** (ele, 2026-12-08): "quando for reconstruir a base, não precisa contar nada, tudo é apenas
  visual". Os extratores, os coletores e o vai e vem não contam metal nem biomassa; o que sobrou das contas e dos
  prédios do jogo antigo (relatório §162.4) sai na reconstrução.
- ~~**A sonda se suja**~~ (ele, 2026-12-08; feito, relatório §227, falta jogar): ela começa limpa e vai pegando barro
  e restos de inseto com o tempo e com as lutas; passar numa poça de água limpa um pouco. Duas camadas nas chapas
  (`barro` e `gosma`, de 0 a 1): o barro sobe dos pés com o que ela anda (mais no alagado e na floresta), a gosma
  com os insetos esmagados, mortos pela descarga e mordendo; a água desce as duas devagar.
- ~~**O ícone do jogo**~~ (ele, 2026-12-10; feito, relatório §228): era a cabeça do robô do Fagulha antigo, e as
  builds saíam sem ícone. Da folha `tools/rascunhos_icone.py` ele escolheu o C, o emblema da missão:
  `python3 tools/icone_jogo.py` grava `assets/ui/icone.svg/.png` (o do projeto) e `icone_mac.svg/.png` (o do Mac, com
  a margem do Dock, ligado na exportação do macOS).
- ~~**A órbita do menu com a nave da base**~~ (ele, 2026-12-10; descartado, relatório §229): a ideia era trocar o
  módulo antigo da órbita pela nave da base fechada. Na folha (`tools/rascunhos_orbita.py`), a nave fechada ficou
  ruim ("a base detalhada ficou boa em solo, mas a versão fechada dela em órbita ficou ruim"). A órbita fica como
  está: o foguete e os painéis solares estão bons. Só a sombra da nave no planeta saiu.
- ~~**Uma tela de carga sem cara de tela de carga**~~ (ele, 2026-12-08; feito, relatório §228): no lugar da cortina de
  poeira com a barra, um vídeo gravado da sonda pousando e da base se montando, e uma passagem leve do vídeo para o
  jogo. **O vídeo saiu** (ele, 2026-12-10): ficaria defasado a cada mudança de modelo, e a descida já estava (o módulo
  que descia não era a nave da base). Da folha sem vídeo (`tools/rascunhos_carga.py`, §227) ele escolheu o C, o
  relatório: a descida e a cortina saíram; da órbita, um corte para a página do relatório do planeta, que a mente
  escreve enquanto o jogo carrega e monta (`Carga` e `PaginaCarga`). Falta jogar. O que vem abaixo fica como registro.
  - **Dá para fazer.** A Godot toca vídeo (Ogg Theora). O último quadro do vídeo pode ser igual ao primeiro do jogo
    (a mesma câmera, a base já montada), e a passagem vira um esmaecer.
  - **O porém:** hoje a montagem do jogo roda em etapas no processo principal, e o chão sozinho leva de 4 a 6 s
    parado. Um vídeo engasga nesses trechos. Para ficar liso, as partes pesadas têm de ir para outras threads (a
    descida já faz isso com as plantas e com a carga da cena), ou o vídeo tem de ser curto e cobrir só o que já roda
    solto.

### A fase visual (ele, 2026-12-08)

"Vamos entrar na fase de revisão e mudança de visual." Uma peça de cada vez, e só se passa à próxima quando a de
agora ficar realmente boa. Cada uma segue o caminho de sempre: um briefing de design, a folha 2D com três caminhos, a
escolha dele, os ajustes na folha até ele aprovar, e só então o 3D no jogo.

A ordem dele:

1. **A sonda e o drone escaneador** (o drone passa a maior parte do tempo encaixado nela): começada, briefing em
   `docs/VISUAL-SONDA.md`.
2. Os menus e o HUD.
3. A base (só visual, como acima).
4. Os lugares de estudo (os "itens de pesquisa"): começada, briefing em `docs/VISUAL-LUGARES.md`.
5. Por último, talvez os insetos mais assustadores.

O impacto dos tiros (§169 e §170) já foi feito antes da fase, porque mexe no jogar.

#### A ordem de agora (ele, 2026-12-10, depois da base viva)

"Vamos começar pela textura do drone, deixe anotado pra seguir depois pela textura da sonda, revestimento dos
prédios e aí por fim vem os insetos."

1. **A textura do drone** (feita, relatório §248; ele escolheu o B, a foto com as quinas gastas). Hoje a sonda e o drone têm só o material feito à mão (a cor
   por parte, o ruído de poeira, o barro e a gosma). Falta o detalhe miúdo: arranhão, tinta gasta, brilho que varia.
   A textura entra **por cima** do material de hoje, sem tirar a cor por parte (que a personalização das cores vai
   usar) nem o barro. Os caminhos: A, uma textura CC0 de metal pintado projetada presa ao modelo; B, a A mais o
   desgaste assado no Blender (a tinta gasta só nas quinas e o escuro nos cantos); C, uma textura pintada por peça
   (a melhor, mas cada mudança do modelo refaz tudo e a cor por parte fica difícil). A recomendação é a B, testada
   primeiro no drone, que é pequeno e rápido de comparar.
2. **A textura da sonda**, pelo B (feita, relatório §248, com os destacáveis; falta ele ver e jogar).
3. **O revestimento dos prédios da base.** A pergunta dele: se os drones imprimem uma sonda tão acabada, por que os
   prédios são rústicos? A proposta: a casca impressa com o chão do planeta é só a primeira fase da obra; depois os
   drones vestem cada prédio com placas do metal refinado, faixas e luzes, na língua da sonda, e isso cresce com o
   tempo e a experiência. A fábrica e a refinaria do começo já viriam vestidas; o hangar e a torre nascem rústicos e
   se vestem depois. Folha 2D com três jeitos de vestir antes de fazer; a textura do passo 1 serve às placas.
   Feito (relatório §249–§250): a folha com A chapas/B esqueleto/C carenagem; ele escolheu o B, o esqueleto por
   fora, que os drones soldam depois da impressão (VISUAL-BASE §14). Falta ele ver e jogar.
4. **Os insetos**, conversados com ele antes de fazer (as espécies só de um bioma e a cor por bioma da lista futura
   entram aqui).

## 7. Em aberto (decisões dele)

- O desenho do drone escaneador (P6, pela folha).
- ~~Os prédios de personalização da base~~: abandonado (ele, 2026-12-14, relatório §324).
- ~~Quantos planetas e quais~~: fechado (ele, 2026-12-13: "4 planetas esta bom, pode fechar esse ponto"). São os
  quatro biomas de hoje: o deserto, a floresta, o alagado e o gelo.

### A lista futura (pedidos dele para depois)

- **A história** (ele, 2026-12-11: "vamos pra historia, o restante pode ser depois"). Folha 2D feita
  (relatório §276, `tools/rascunhos_historia.py`): A a Arca (uma nave com gente dormindo; no fim, o destino), B o que
  guarda o planeta (a horda é um ser só; no fim, transmitir ou calar), C a mesma fagulha (as sondas de antes são a
  mesma mente; as suas quedas viram destroços; no fim, a Terra responde). Ele escolheu o A, com a vigia contando
  a vida dela, a sonda descobrindo que as caídas eram ela e o fim pesando as vidas e as sondas abandonadas, mais um
  depois do fim. Roteiro em `docs/HISTORIA.md` (relatório §277); a folha do fim e do depois
  (`tools/rascunhos_historia_a.py`) espera a escolha dele.
  A animação da Arca no espaço e do módulo indo ao planeta (ele, 2026-12-11): folha `tools/rascunhos_arca.py`
  (relatório §278), 1 o prólogo, 2 a viagem a cada planeta, 3 o menu na Arca; e a forma: A o fuso com o anel, B o
  cacho, C o escudo e o trem. Ele escolheu (2026-12-11: "historia 1, pos game 2. animacao vamos na 1 com nave c"):
  o fim 1, o protocolo; o depois 2, as sondas que ficaram; o prólogo com a Arca C. O motor da história já está no
  jogo (relatório §279; `scripts/jogo/historia.gd`, bot `--historia`). Falta: a Arca C no kit Blender, o prólogo,
  a folha das telas do relatório final e do arquivo, e depois o fim e o depois do fim. A Arca C e o prólogo entraram
  (relatório §280); a folha das telas (o relatório final, a conversa e a rede, `tools/rascunhos_telas_historia.py`,
  §281) espera a escolha dele. Ele escolheu "3,2,3" (a página do relatório, os capítulos, as vozes na partida), e
  entraram (relatório §282): o relatório final com as falas dos três fins, a rede com o resgate das sondas ligadas,
  a aba CONVERSA no arquivo, e ficar no meio da história sem o capítulo andar.
  Os pensamentos da sonda nas paradas, com o tom crescendo de quem contempla (relatório §283); a folha da pausa
  (a coluna passou da tela) e do jeito de mostrar o pensamento: ele escolheu "1,2", a pausa em duas colunas e o
  pensamento em legenda (relatório §284).

- ~~**Reimaginar a pancada do □**~~ (ele, 2026-12-08): feito, relatório §225. Ele escolheu o C, a descarga (folha
  em `tools/rascunhos_pancada.py`, §224), como defesa de última linha e não como arma: os pés cravam, um raio desce
  pelas patas e corre 5 m pelo chão, solta os grudados e deixa o bando tonto um instante; só o rastejador morre.
  O pisão dos pés caiu de 40 para 4 de dano (andar por cima do bando matava mais que atirar). Retorno dele
  (§226): recarga de 8 s e um raio azul no ícone da sonda quando está pronta. Falta jogar.
- ~~**Uma oficina na base para trocar o corpo da sonda**~~: abandonada (ele, 2026-12-14, relatório §324). (ele, 2026-12-08) Um lugar aonde o jogador leva a sonda para
  trocar de corpo. Os corpos são as outras propostas da folha do corpo (`docs/VISUAL-SONDA.md` §10: B casco de nave,
  C chassi aparente, e o liso de antes); o A é o de fábrica. O modelo já troca o corpo por uma função só (`CORPO` em
  `tools/recon02.py`).
- **Personalizar as cores** (ele, 2026-12-08): das patas, da torre, do corpo, das luzes e do drone, cada parte com a
  sua cor. Hoje a cor vai no vértice (`chapa_maquina`, `cor_vertice`); para trocar, cada parte precisa do seu tom no
  material. Feito (relatório §268–§269): as tintas por peça no shader e a pintura na oficina (o caminho A da
  folha), oito tintas que abrem aos poucos (§270: a noite com 5 estudos, a de cada bioma no marco dele, o alerta
  com o primeiro planeta vencido, a marinha com 30 estudos). As melhorias abrem com a ficha da colônia (§270).
- ~~**Insetos de cada bioma**~~: abandonado (ele, 2026-12-14, relatório §324). (ele, 2026-12-09) espécies que só existem num bioma, além das de todo planeta.
  A proposta (2026-12-11), deixada para outro momento ("os insetos atuais ja mudam de cor por bioma e por agora
  basta"): um nativo por bioma nos estágios altos, na couraça: o enterrado do deserto (sobe da areia), o patinador
  do gelo, o pendurado da floresta (cai das copas) e o nadador do alagado (anda na água funda).
- **A cor dos insetos muda com o bioma** (ele, 2026-12-09): a mesma espécie com outra cor em cada bioma.
- **Mais fauna nos planetas** (ele, 2026-12-11), para conversar depois: outros seres vivos de cada bioma, além dos
  insetos da horda, para o planeta parecer mais vivo. Não precisa ser um número gigante de espécies novas; a ideia
  é diversificar. Folha 2D feita (relatório §273, `tools/rascunhos_fauna.py`): A os gigantes de longe, B os que
  avisam (bandos que fogem e mostram de onde vem a onda), C a cadeia (a horda caça presas; o carniceiro come as
  carcaças). Ele escolheu começar pelo B (feito, relatório §274, `scripts/mundo/fauna.gd`, bot `--fauna`; falta
  jogar) e gostou dos outros: o A (um gigante por bioma, ao longe, e os piões no céu) e o C (as presas que a horda
  caça e o carniceiro das carcaças) ficavam para depois; abandonados (ele, 2026-12-14, relatório §324). A oficina de trocar o corpo ficou para outro momento (ele,
  2026-12-11).
- **A fábrica é a casa da sonda** (ele, 2026-12-08). A sonda sempre aparece no berço da mesma fábrica da base, no
  jogo novo e em cada corpo novo; é lá que vão ficar as trocas de corpo e as mudanças visuais (a oficina de cima).
  Feito desde a §183: `BaseNave.vaga()` é o berço da fábrica, que já está de pé quando o jogo começa.
- ~~**Reimaginar a plataforma onde a sonda é montada**~~ (feito, relatório §231: o berço de hoje, 8 m mais à frente,
  sem o arco e o pilar; a fábrica 6 m mais longe da nave) (ele, 2026-12-10; voltou para a lista, depois de a §223 tirar).
  O que mais incomoda é o prédio atrás dela, que tampa a visão inicial do jogador. No primeiro quadro depois da
  cortina, a câmera nasce atrás da sonda, dentro da fábrica: o teto cinza tampa o terço de baixo da tela, a viga
  laranja do pórtico cruza o meio e a sonda nem aparece (`tools/capturas/carga_hoje/inicio_9_pouso.png`). Caminho
  dele: uma plataforma mais limpa, ou afastada do prédio. Toca a oficina de trocar o corpo. Folha 2D feita
  (`tools/rascunhos_berco.py`, relatório §230): A o pátio aberto, B o casulo que abre, C o berço que gira. Ele
  notou que o A já é o berço do jogo e pediu só para adiantá-lo.
- **Os modelos dos lugares de estudo** (ele, 2026-12-10), começando pela nave de quem veio antes: ela passa a ser a
  nave da base, danificada por uma queda, com as pernas dobradas e o casco no chão (as pétalas são frágeis e não
  escoram nada). Folha 2D feita (`tools/rascunhos_nave_caida.py`, relatório §234): A de lado, B sentada e torta,
  C de cabeça para baixo. Ele pediu as três, sorteadas pela semente do planeta: feito no jogo (relatório §235,
  `tools/nave_caida.py`). Depois os quatro marcos dos biomas, em Blender pelo kit orgânico (relatório §236,
  `tools/kit_organico.py` + `tools/marcos_blender.py`). A ossada foi para o padrão em alta, com texturas CC0, a malha densa
  e o `marco_alto.gdshader` (relatório §237–§238, `tools/ossada_alta.py`, PADRAO-MODELOS §7); falta jogar. Os outros três marcos
  ganharam folhas de três caminhos em alta (relatório §239, `tools/kit_alta.py` + `tools/marcos_alta.py`); ele
  escolheu a catedral, o círculo e a cabeça, que já estão no jogo (relatório §240). Falta jogar. Os achados e as
  perguntas foram para a alta (relatório §241–§242, `tools/achados_alta.py`): ele pediu que eu escolhesse sem
  folhas, por serem muitos modelos. Os 44 lugares dos quatro biomas estão no jogo; a nave de quem veio antes ficou
  como está. Falta jogar. Depois os ninhos da horda, o chão dos destroços e o da nave foram para a alta (relatório
  §243, `tools/ninhos_alta.py` e `tools/quedas_alta.py`). Falta jogar. Depois o chão e a flora dos quatro biomas
  (ele: "chao e flora"; relatório §244, `tools/chao_alta.py` e `tools/flora_alta.py`, PADRAO-MODELOS §10): o chão
  em quatro texturas de foto por bioma, as plantas e as pedras em alta. Falta jogar. Do acabamento antigo sobram os
  insetos. Depois o clima (ele: o vento do deserto "com aquelas linhas horizontais se movendo"; relatório §245): o
  vento rente ao chão (`scripts/mundo/vento_chao.gdshader`: os fios de areia e de neve, a névoa baixa), os grãos que
  quicam, o respingo da chuva e as rajadas em todo bioma, com o som. Falta jogar.
- **As melhorias chegam pelos drones** (ele, 2026-12-08; feito, relatório §184). Quando o jogador pede a melhoria de um equipamento, os
  drones da base a trazem como trazem a munição (o drone de carga): um item por drone.
- **O conserto anda pela sonda** (ele, 2026-12-08; feito, relatório §184). Os drones de manutenção, consertando, passam por pontos
  diferentes da sonda (as patas, a torre, o corpo, as costas), soldando um pouco em cada um, em vez de ficar num
  ponto só.
- **O escaneamento mexe** (ele, 2026-12-08; feito, relatório §184). Escaneando um lugar, o drone sobe, desce, se aproxima de uns pontos e
  se afasta de outros ao acaso, para parecer um escaneamento de verdade.
- **A sonda escala** (ele, 2026-12-11, para discutir depois): "é possível ter um tipo de animacao e andar diferente
  enquanto a sonda sobe uma inclinacao maior (tipo montanhas ou morros) de uns 40 graus ou mais? estilo escalada, mas
  como uma maquina faria". Folha 2D feita (relatório §271, `tools/rascunhos_escalada.py`): A a garra (rente,
  uma pata por vez, o cravo), B a âncora (o arpão e o guincho), C o nível (o casco reto, como uma escavadeira
  aranha). A medida (`tools/rampas.gd`): no gelo, 24% do chão passa de 40°; no deserto, 6%. Ele escolheu juntar
  o C até 30° com a garra do A acima: feito (relatório §272, bot `--morro`). Falta jogar.
  Antes da folha: O que dá para propor: o corpo se inclina com o morro e chega
  perto do chão; as patas sobem uma de cada vez, cravando a ponta em vez de pisar plano; a passada fica curta e
  lenta; ganchos ou travas na ponta; e os pistões e as luzes mostram o esforço. O andar de hoje (o tripé de seis
  patas com IK) e o limite de rampa da física decidem até onde ela chega.

## 8. Os defeitos anotados (para quando houver espaço)

- **Trocar a build com o jogo aberto estraga o que ele ainda não leu** (PC, 2026-12-09): o Godot reabre o executável
  pelo nome a cada arquivo que lê do pacote, então, trocado o arquivo, ele lê a build nova nos endereços da velha
  ("Cannot parse shader: mancha.gdshader" com lixo em UTF-8). Não é defeito do jogo: copiar a build só com o jogo
  fechado.

- **A câmera treme atrás do drone voltando à base** (ele, 2026-12-07): consertado no relatório §168. O drone solto é
  desenhado entre os passos da física, como o foco da câmera.
- **No menu do começo, "Arquivo da Terra" fica sempre destacado** (ele, 2026-12-08): consertado no relatório §168. O
  destaque é só o do foco; o mouse parado num botão não o acende mais.
- **O marcador de alguns lugares de estudo fica muito acima do modelo** (ele, 2026-12-11): na chaminé de gás, por
  exemplo, o marcador fica bem mais alto que o topo do modelo. Ele precisou virar a câmera para cima até ver o
  marcador, e só então apareceu a ação △ estudar. Suspeita: a altura do marcador (e do teste "está na tela" que
  acende o △) vem de uma altura fixa ou do modelo antigo, não do topo do modelo em alta (§241–§242). Consertado
  no relatório §266: a altura contava as bolas do vapor, que não se desenham; o △ agora aparece com o lugar fora da
  tela; nos marcos, o farol fica no pé deles, onde o drone lê.
- **As pernas da sonda andando** (ele, 2026-12-15, para revisar depois):
  - **As de trás ficam muito para trás.** Dá a impressão de que estão sendo deixadas para trás.
  - **As da frente têm uma passada estranha.** Às vezes o pé troca rápido o lugar onde apoiou, como se o terreno ou
    a posição de andar tivesse dado defeito.

  Consertado no relatório §339: era a trava das patas vizinhas (`_separar`), que segurava o pé de trás no ar até
  27 cm e jogava o da frente 27–34 cm adiante ao subir, a cada passo, andando a toda. A passada no plano ficou em
  40 cm e a trava em 38 cm. Falta ele ver no controle, e a pose parada das patas de trás não mudou.
