# A defesa do posto: o plano da missão que tem que ser divertida

> **Parado na M1 (2026-12-07).** Depois de jogar a M1 ele decidiu mudar a ideia do jogo: o plano novo é
> `docs/PLANO-SONDA.md` (relatório §148). O que ele gostou daqui fica: o tom escuro e a horda grande.

Escrito em 2026-12-07, depois do que ele disse ao ver o RECON-01 L1 (relatório §145):

> "a movimentação do robô ficou boa. mas [...] o jogo não está legal. Não está divertido de se jogar, ainda parece
> feio e amador demais."

As referências dele: a cena do filme Tropas Estelares em que os soldados defendem uma base contra milhares de
insetos, e o Helldivers 2, com o jogador enfrentando hordas. O nosso jogo não lembra nenhuma das duas.

**A ideia deste plano:** parar de abrir frentes e fazer **uma missão só, de uns 10 minutos**, a defesa de um posto à
noite, até ela ser divertida e bonita. O resto do jogo fica congelado até lá. Cada etapa termina numa build que ele
joga e julga.

## 1. Por que o jogo não lembra as referências

### 1.1 O que faz aquelas cenas funcionarem

A sensação, não o visual: nada de nomes, personagens, desenho ou história delas (relatório §2, "Referências").

- **A massa.** Uma parede de insetos descendo por um lugar só, subindo uns nos outros. A ameaça se vê de longe, antes
  de chegar.
- **A linha para segurar.** Muro, portão e torres, com os aliados atirando do lado. Dá medo de a linha cair, e ela
  cai em algum ponto.
- **Cada tiro pesa.** A arma coice, o inseto reage, perde pedaço, espirra e cai, com som forte e tremor.
- **O caos que o jogador chama.** Bombardeio, fogo, reforço: o botão que vira a luta.
- **Uma cara só.** Noite, holofote, sinalizador, fogo, poeira e fumaça. Pouca cor, mas forte.

### 1.2 O que as fotos de hoje mostram

- **De perto, a horda tampa a tela** (`tools/capturas/carga_pc_robo.png`). O corredor é mais alto que o robô de
  1,25 m, e a câmera fica a uns 2,5 m dele. No meio da luta, não se lê nada.
- **De longe, a horda é um bolo parado numa planície vazia** (`tools/capturas/estagio4_3_tiro.png`). A luz é de dia,
  chapada, e não há crista, vale ou muro entre ela e o jogador.
- **A tela tem uns 20 elementos** (`tools/capturas/estagio3_12_tela.png`): metal, biomassa, energia, coletores, o
  relógio, o estágio, os marcos, o túnel, o módulo. Na hora da luta quase nada disso importa.

### 1.3 O que falta, pelo levantamento do código

- **Não tem noite.** Cada planeta tem um sol parado, e quase toda luz é material que brilha, sem luz de verdade. Não
  há holofote nem sinalizador.
- **A maior horda tem uns 1.000 insetos.** Eles saem de cinco ninhos a 165–225 m, ao longo de minutos, esperam em
  arco e só então investem. Ficam no máximo 1.200 vivos ao mesmo tempo. O C++ aguenta 20 mil; o limite é o
  desenho, porque cada inseto é um corpo inteiro, com as patas por IK, sem versão barata de longe.
- **Os insetos não sobem no muro nem uns nos outros.** Só o saltador pula, quando cinco empurram o mesmo trecho.
- **Não existe chamado da nave.** As "ordens da nave" são a lista do começo do jogo, não um ataque.
- **O tiro do robô não tem coice no braço nem marca de acerto.** Os sons das armas são sintetizados e têm nome de
  laser (`laser_pistola`), o que não combina mais com arma de fogo. Só a pistola do L1 está animada na mão.
- **Nada no mapa leva a horda por um caminho.** Não há vale ou funil perto da base.
- **Os modelos são feitos por código:** o posto, o muro, as torres e os ninhos com caixas no Godot; os insetos, o
  robô e a tropa por script no Blender. Não há modelo de terceiros fora as partículas da Kenney.

### 1.4 O que está bom e fica

- **O enxame em C++:**
  - 20 passos por segundo, em 16 lotes;
  - o campo de caminho que acha o ponto fraco do muro;
  - as mordidas com espera visível.
- **As mortes:** o tombo, o arremesso pela explosão e a queima, com a carcaça que se debate.
- **O acerto:** o tranco do acerto no inseto, a gosma na cor da espécie, os pedaços de casca e as faíscas de metal na
  couraça.
- **A defesa:** o muro (400 de vida por trecho), o portão, as torres (leve, pesada e antiaérea) e as cápsulas que
  saltam das metralhadoras.
- **A tropa:** de quatro patas, com postos de guarda.
- **A música:** em camadas, crescendo com os insetos perto.
- **O movimento do robô:** ele aprovou em 2026-12-07.

### 1.5 A minha parte

Passei semanas nos detalhes do robô (falanges, pistões, coldre) e em sistemas largos sem avisar que o centro, atirar
na horda e segurar a linha, ainda não estava divertido. Daqui para a frente, antes de detalhar qualquer coisa, a
pergunta é: isso serve às três frases-guia (§2)? Se não serve, eu aviso e fica para depois.

## 2. As três frases-guia

Tudo o que entra na missão tem que servir a pelo menos uma delas. O que não serve fica congelado.

1. **A horda é uma parede.** Centenas, depois milhares, vistos de longe, descendo pelo vale e subindo o muro. O
   jogador tem que olhar e pensar "não vai dar".
2. **Cada tiro pesa.** Apertar o gatilho é gostoso sozinho: coice, clarão, rastro, o inseto que sente o tiro, cai e
   se desmancha, o som e o tremor.
3. **Segurar a linha, junto.** O posto tem muro, portão e torres. A tropa atira do muro ao lado do robô. Um trecho
   cai, o jogador corre para tapar, chama a nave e recua para o anel de dentro se precisar.

## 3. A missão

Um posto avançado num platô, à noite. A nave de resgate chega em 10 minutos. Até lá, o posto tem que ficar de pé.

### 3.1 O lugar

- Um mapa pequeno, uns 400 × 400 m, feito à mão (não o de 2 km sorteado).
- **O platô:** o posto em cima, com um muro em anel, um portão, quatro torres nos cantos e um anel de dentro, menor,
  em volta do módulo (o último recuo).
- **O vale:** a horda desce por um vale largo na frente do portão, que afunila no pé do muro. Um segundo caminho,
  mais estreito, abre no meio da missão, pelo lado, para obrigar a correr.
- **A crista:** do muro se vê a crista do vale a uns 200 m. É por cima dela que a parede de insetos aparece.
- **Do alto:** o jogador luta de cima do muro na maior parte do tempo, olhando a horda de cima e de longe. De perto e
  no chão só quando a linha quebra.

### 3.2 O roteiro (10 minutos)

| Tempo | O que acontece | Para quê |
|---|---|---|
| 0:00 | Chegada ao posto ao anoitecer. Um minuto para pôr duas ou três coisas (torre, mina, holofote) | Mostrar o lugar; uma escolha rápida |
| 1:00 | Primeira onda: umas dezenas, devagar, pelo vale | Ensinar a mirar e o coice das armas |
| 2:30 | Segunda onda: centenas de corredores, com os sinalizadores iluminando o vale | O primeiro "uau" da massa |
| 4:30 | O caminho do lado abre; os escavadores saem de dentro do posto | Obrigar a correr e escolher onde defender |
| 6:00 | **A parede:** milhares por cima da crista, os insetos sobem uns nos outros e no muro | O momento da referência; os chamados da nave |
| 7:30 | Um trecho do muro cai; recuo para o anel de dentro | O medo de a linha cair |
| 9:00 | O grandão (a matriz ou um bicho novo) e a última investida | O fim, a última carga |
| 10:00 | A nave chega com as luzes e o fogo de cima; os sobreviventes embarcam | O alívio; a nota da missão |

Perder: o módulo cai, ou o robô cai sem metal para reconstruir.

## 4. As etapas

Cada etapa termina numa build no PC que ele joga uns 10 minutos e responde a três perguntas:
- Quis jogar de novo?
- Teve um momento "uau"? Qual?
- Teve um momento chato? Qual?

A meta de desempenho continua: 60 fps no PC Bazzite. O tamanho é o do plano de antes: P (pequeno), M (médio) e G
(grande).

### M0. O antes e as referências (P)

- **Eu:** gravo um minuto de combate de hoje, o "antes", para comparar no fim.
- **Ele:** manda de 5 a 10 imagens ou trechos de vídeo do que quer sentir (a luz, a massa, o tiro, o muro, a tela).
  Não precisa explicar: "quero isto" basta.
- **Juntos:** respondemos às decisões da §6.
- **Feito (relatório §147):** o "antes" são as fotos e o filme da §145; as decisões estão respondidas. Faltam as
  imagens dele.

### M1. O lugar, em cinza, com a luz da noite (M)

- **O modo novo:** **Missão** no menu e `--missao` na linha de comando. O jogo grande fica como está.
- **O mapa da §3.1 em blocos cinza:** o platô, o muro, as torres, o vale e a crista. O caminho da horda é o campo de
  hoje, com o vale como o único caminho barato.
- **A noite, desde já:**
  - céu escuro e névoa baixa no vale;
  - holofotes de verdade nas torres, seguindo a horda;
  - sinalizadores que o robô atira e que descem devagar, iluminando o vale;
  - o fogo das explosões iluminando o chão.

  Mesmo em cinza, tem que dar clima.
- **A horda de hoje,** solta da crista por `soltar_frente`, sem ninhos e sem a espera em arco.
- **A câmera em cima do muro,** um pouco mais alta e mais longe, para ver a horda de cima.
- **Ele julga:** o tamanho do lugar, a altura do muro, a distância da crista e a câmera.
- **Feito (relatório §147):** o modo Missão, o lugar, o posto com a passarela no muro, a noite, as ondas e a câmera
  no muro. Os sinalizadores caem sozinhos (o robô chamar fica para a M4) e o fogo no chão fica para a M3.

### M2. A parede (G)

- **Milhares visíveis:**
  - os insetos longe da câmera viram uma versão barata (o corpo sem as patas por IK, ou um cartão);
  - o teto de vivos sobe de 1.200 para o que o PC aguentar a 60 fps, com 4.000 como meta;
  - mede-se com o `--prova-carga`.
- **A pilha:** no pé do muro, os que empurram sobem nos de baixo e formam uma rampa viva. Os de cima passam por cima
  do muro. É C++ novo; o pulo do saltador é o começo.
- **O muro:** cai por trecho, com o pedaço que desmorona e a poeira.
- **O som da massa:** um ronco que cresce com a quantidade de insetos.
- **Ele julga:** dá o "não vai dar"?

### M3. O tiro (G)

- **As três armas do L1** (a pistola, o fuzil e a pesada), com munição, recarga e a troca no disco das costas. O
  fuzil e a pesada vêm por cima do ombro direito, com as duas mãos.
- **O coice:** na câmera e no braço, o clarão, o rastro, a cápsula que salta e a fumaça do cano.
- **O acerto:**
  - a marca de acerto e a de morte na mira;
  - o som de acerto e o de morte;
  - o tremor do controle.
- **O som das armas:** troca de "laser" por arma de fogo, com eco no vale à noite (decisão D4).
- **O inseto que sente o tiro:** sobre o tranco e a gosma de hoje, as patas que saem e o corpo que parte com arma
  forte (decisão D2).
- **Ele julga:** atirar é gostoso sozinho, sem objetivo?

Se ele preferir, M3 vem antes de M2: é o que mais muda a sensação de segundo a segundo.

### M4. Juntos na linha (M)

- **A tropa no muro,** em fila, atirando ao lado do robô, com os postos de guarda de hoje. As mortes animadas da
  tropa (a H3 que ficou para depois) entram aqui.
- **As torres de hoje,** com os holofotes.
- **Os chamados da nave,** que são novos:
  - o bombardeio numa linha;
  - o fogo no vale;
  - a caixa de munição;
  - o reforço da tropa.

  Cada um tem espera, um sinal no chão e uma explosão grande, com o arremesso das carcaças.
- **Ele julga:** dá vontade de chamar a nave? Dá medo de perder o muro?

### M5. A cara (G)

- **A direção de arte:** uma paleta, um jeito de luz e um jeito de modelar (decisão D3). Uma folha de referência
  aprovada por ele antes de mudar qualquer modelo, como o rascunho 2D de sempre.
- **O posto:** o muro, as torres, as caixas, os sacos de areia, as luzes e o chão com modelos de verdade, não com
  caixas feitas por código.
- **Os insetos revistos com a mesma régua:** silhueta clara de longe e detalhe de perto, na escala da decisão D5.
- **A tela limpa:** na missão, só o que importa: a vida, a munição, a arma, o tempo da nave e o muro.
- **O pós-processo:** névoa de volume, brilho e cor tratada.
- **Ele julga:** dá orgulho de mostrar uma foto?

### M6. O roteiro (M)

- **O roteiro da §3.2 inteiro,** com a música subindo com a luta (as camadas de hoje).
- **O fim:** a nave chegando com as luzes e o fogo de cima, e a nota da missão (o tempo, as mortes, o muro que
  sobrou).
- **Ele julga:** jogou de novo para fazer melhor?

## 5. O que fica congelado

Nada é apagado. Fica no jogo grande, sem mexer, até a missão ser divertida:
- a órbita, a descida e os planetas;
- a economia: os coletores, o extrator, a energia e a fábrica;
- a pesquisa, o estudo △ e as espécies;
- as máquinas pilotáveis (o leve, o andador, o cerco e o caça);
- os menus do drone, o save e os ajustes novos;
- a lista §53.4 e as folhas que esperam escolha (a K6, a H9, a K1 com a K4 e a G6).

Depois, cada coisa volta uma por vez, com a pergunta "deixa a missão mais divertida?". O cerco, por exemplo, pode
voltar como um chamado da nave.

## 6. As decisões dele

**Respondidas em 2026-12-07** (relatório §147): ele concordou com as recomendações, menos a altura do robô:
"acho que podemos aumentar pra 1.70m ou dar a impressão de que os 1.25m do robô é mais alto". Ficou assim:
- **D1:** robôs no muro.
- **D2:** os insetos perdem patas e partem.
- **D3:** a arte vem de pacotes livres, com o ok dele a cada download.
- **D4:** os sons de arma de fogo vêm de pacotes livres, com o mesmo ok.
- **D5:** **o robô tem 1,70 m**, a altura de um soldado. Os insetos comuns ficam na altura do peito dele (uns
  1,2 m), e os grandes continuam grandes.
- **D6:** a missão é um modo à parte.

As recomendações, como foram propostas:

- **D1. Quem segura o muro.** O robô e a tropa de robôs, como hoje, ou entram soldados de gente? **Recomendo
  robôs.** A história é de uma sonda sozinha num planeta. A tropa ganha mais presença: em fila no muro, com luzes e
  vozes de rádio.
- **D2. Até onde o inseto se desmancha.** O relatório §2 diz "violência com peso, sem gore explícito". Hoje sai
  gosma e casca, sem perder pata. **Recomendo** patas que saem e corpos que partem com arma forte, só nos insetos.
  O robô e a tropa soltam faísca e óleo, nunca sangue.
- **D3. De onde vem a arte.**
  - (a) pacotes prontos de licença livre (Quaternius, Kenney e outros);
  - (b) pacotes pagos;
  - (c) continuar modelando por código.

  **Recomendo (a)** para o posto e os objetos, e (b) onde não bastar. O robô e os insetos continuam nossos, com a
  régua nova. Cada download pede o ok dele, com o nome, a origem e o tamanho.
- **D4. O som das armas.** **Recomendo** pacotes de sons livres (CC0) de arma de fogo, com o mesmo ok para baixar.
  Os sintetizados ficam para os insetos e as máquinas.
- **D5. A escala.** O robô tem 1,25 m e o corredor é mais alto que ele. De perto, a horda tampa a tela. **Recomendo**
  os insetos comuns na altura do peito do robô, para a massa ser lida como massa, e os grandes (o couraçado, a
  matriz) continuando grandes, para assustar quando aparecem.
- **D6. Missão à parte.** A missão é um modo separado e o jogo grande fica congelado (§5)? **Recomendo sim:** dá para
  mexer à vontade sem quebrar o que existe.

## 7. O que eu preciso dele

- As imagens ou trechos de vídeo da M0.
- As respostas da §6.
- O ok para cada download de pacote (arte ou som), quando chegar a hora.
- Jogar cada build e responder às três perguntas da §4.
