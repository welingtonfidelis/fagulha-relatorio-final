# A história: a Arca

Escrita em 2026-12-11 (relatório §277), a partir da escolha dele na folha da §276.

> vamos na opcao A, queria tocar o "coração" do jogador no correr da história, talvez a vigia contando coisas
> pessoais pra sonda as vezes, porque esta acordada sozinha e sabe que o tempo gasto acordada nao tem volta e talvez
> ela nem chegue a ver o destino final da colonia. a nossa sonda vai entendendo que as caidas antes eram ela, de
> algum jeito, a ideia de cópia e continuidade se confrontam aqui. a decisao final deve pesar pela vida daqueles que
> vao descer na colonia, mas tambem pesar as sondas que foram enviadas e abandonadas de alguma forma, porque
> desenvolveram um tipo de sentimento ou medo com o passar do tempo.
> e também queria um endgame, pro jogador ficar se divertindo com os recursos que ganhou ou trocar de planeta e
> ficar jogando, mas ainda ter alguma conexao ou ligacao com a historia

Este documento é o roteiro: quem fala, o que diz e quando. As falas são o primeiro texto e se acertam jogando. A
escolha final e o depois do fim têm três caminhos cada um na folha `tools/rascunhos_historia_a.py`: as falas deles
se escrevem depois da escolha dele.

## 1. Quem é quem

- **A sonda** é o jogador. A mente é o drone; o corpo se troca. Ela não sabe, no começo, que é uma cópia. O número
  dela é o das sondas que a Terra já mandou: a primeira partida é a sonda 9 (vieram oito antes), e cada partida nova
  soma uma (`ArquivoTerra.dados.sondas`).
- **A Arca** é a nave-colônia, com 3.400 pessoas dormindo e 61 anos de viagem pela frente. Ela fala como sistema:
  pouco, frio e com números.
- **A vigia** é a única pessoa acordada a bordo. O turno dela é de vinte anos, e já se passaram onze. Quem dorme não
  envelhece; ela envelhece sozinha, pelos outros. Ela se chama Dalva, a estrela que aparece antes do dia, mas só diz
  o nome no meio da história (é uma proposta: o nome é dele para trocar).
- **As sondas de antes** são cópias da mesma mente, mandadas antes. Quando o drone de uma caía, a Terra mandava outra
  cópia, gravada antes da partida. Alguns corpos continuaram ligados por anos, sozinhos, transmitindo. O protocolo
  manda não responder a sonda descontinuada, e ninguém respondeu. Elas foram ficando com medo. As 12 linhas de hoje
  das caixas-pretas já são a voz delas.
- **O enxame** é o mesmo nos quatro planetas, só com a pele de cada um, porque não nasceu em nenhum deles. Outro
  povo passou por ali muito antes: os cofres, um em cada planeta, e as pedras marcadas são dele. O enxame é a guarda que
  esse povo deixou nos lugares, e por isso acorda quando o drone estuda. Os donos foram embora, e ninguém voltou para render a guarda
  (seção 14, a escolha dele de 2026-12-13).

## 2. O tema

- **Quem fica acordado para os outros dormirem.** A vigia e a sonda são a mesma coisa em duas formas. As duas
  trabalham por gente que dorme, sozinhas, e as duas são trocáveis: quando a sonda cai, mandam outra; quando a vigia
  morrer, acordam outra. A vigia percebe isso antes da sonda.
- **Cópia e continuidade.** Quando o corpo cai e o drone volta, a sonda continua. Quando o drone cai, começa outra
  igual, que lembra de tudo até a partida e de nada depois. A sonda lê, nas caixas-pretas, lembranças que também são
  dela, de lugares onde ela nunca esteve.
- **O peso da escolha.** No fim, de um lado estão as 3.400 vidas; do outro, as sondas que sentiram e ficaram para
  trás. As duas coisas são verdade, e nenhuma resposta é a certa.

## 3. Como se conta

Por onde a história fala:
- **A descida** (a tela de carga) mostra uma linha da Arca.
- **O aviso em cima à esquerda** (`HudJogo.alerta`, o mesmo do diário das caixas-pretas) mostra a vigia, a sonda e
  as caixas-pretas.
- **A tela do fim** mostra uma linha, na vitória e na derrota.
- **O Arquivo da Terra** ganha uma página nova com a conversa inteira, para reler. Essa página precisa de folha
  antes.

As regras:
- **A vigia só fala na calma:** nunca na luta, nem com bando perto. Fala uma vez a cada 5 min de calma, no máximo, e
  de 3 a 5 vezes por planeta.
- **Cada fala tem até umas 110 letras** e fica 16 s na tela, com um som baixo de rádio.
- **O arco anda pelos planetas vencidos** (`ArquivoTerra.vencidos()`): do 1º ao 4º, um por bioma. Perder uma
  partida não volta a história, mas a sonda nova é outra cópia (seção 5).
- **Fala vista não se repete.** Uma fala que não coube num planeta passa para o seguinte. Tudo fica gravado no
  arquivo, fora do save da partida.

## 4. O arco, planeta a planeta

Os gatilhos ficam entre colchetes. "Calma" quer dizer: na calma, na ordem da lista, uma de cada vez.

### Planeta 1: a espera

- **Descida (Arca):** "Arca para a sonda 9. São 3.400 dormindo e 61 anos de viagem. Aguardamos o seu relatório."
- **[primeiro estudo] Arca:** "Recebido."
- **Calma (vigia):**
  - "Aqui é a vigia. Li o seu relatório duas vezes. Faz tempo que nada novo acontece por aqui."
  - "Aqui dentro não tem dia. Eu inventei um: acendo as luzes do corredor às sete e apago às onze."
- **[primeira noite] vigia:** "Ficou escuro aí? Deixei uma luz acesa no corredor. Não ajuda você, mas eu me sinto
  melhor."
- **[fim, vitória] Arca:** "Ficha recebida. Planeta 1 de 4."
- **[fim, vitória] vigia:** "Guardei a sua ficha junto com as minhas coisas. Não é protocolo. Eu quis."

### Planeta 2: a vigia

- **Descida (Arca):** "Arca para a sonda. Segundo planeta. A viagem segue."
- **Calma (vigia):**
  - "Meu turno é de vinte anos. Já foram onze. Quem dorme não envelhece. Eu envelheço por eles."
  - "No módulo 9 tem uma menina que dorme abraçada num coelho de pano. Não sei o nome dela. Dei um nome ao coelho."
- **[o primeiro estudo] sonda:** "O mesmo enxame do primeiro planeta, com outra pele. Bicho não atravessa o espaço
  sozinho."
- **[a segunda caixa-preta lida] sonda:** "Essa caixa-preta usa a minha assinatura. Eu nunca estive aqui."
- **[depois dessa] vigia:** "Você perguntou das sondas que caíram. Procurei. Eram você: a mesma mente, gravada
  antes da partida. Você é a nona."
- **Calma (vigia):** "Meu nome é Dalva. Ninguém aqui me chama de nada faz onze anos."
- **[fim, vitória] vigia:** "Quando você cai, eles mandam outra igual. Quando eu cair, acordam outra vigia. A gente é
  parecida."

### Planeta 3: a pressa

- **Descida (Arca):** "Módulo 14: falha. 212 perdidos. A escolha do destino não pode esperar."
- **Calma (vigia):**
  - "O módulo 14 era o meu. Não tenho mais onde voltar a dormir."
  - "Fiz as contas. Chego aí com noventa anos, se chegar. Não fico triste. Fico com pressa."
- **[uma caixa-preta] sonda 2:** "Lembro do hangar e de uma mão no meu casco. Se você também lembra, a mão era a
  mesma."
- **[logo depois] sonda:** "Eu lembro da mão. Só uma de nós esteve lá."
- **Calma (vigia):** "Achei o protocolo das sondas antigas: não responder. Ninguém respondeu a elas. Desculpa. Eu
  teria respondido."
- **Calma (vigia),** depois do protocolo: "Comparei os seus relatórios. O enxame só acorda quando alguém mexe nos
  lugares. Ele não caça. Ele guarda."
- **[noite] vigia:** "Me conta o que você vê. Eu não vou ver."
- **[fim, vitória] vigia:** "Falta um. Depois, quem decide é você. Eu só assino embaixo."

### Planeta 4: o relatório

- **Descida (Arca):** "Último planeta da lista. O relatório final sai daqui."
- **[o estudo do cofre] sonda:** "O cofre mostrou os outros três, um em cada planeta da lista. O enxame não nasceu
  aqui. Alguém o fez e deixou de guarda." (Antes do cofre, §15, eram os sinais das pedras marcadas.)
- **[logo depois] vigia:** "Então os donos foram embora e os guardas ficaram. Ninguém voltou para render. Isso eu
  conheço."
- **Calma (vigia):** "Hoje acordei o médico do turno anterior por cinco minutos, só para ouvir outra voz. Ele não
  lembrava de mim."
- **[a caixa-preta de uma sonda ainda ligada] sonda 5:** "Ainda estou aqui. Faz trinta anos que ninguém responde. Se
  a Arca vier, não deixa me apagarem."
- **Calma (vigia):** a fala que põe o peso das sondas na escolha. Depende do caminho escolhido na folha; no caminho 1:
  "Li o protocolo de pouso. Quando eles descem, as sondas do planeta são desligadas. Todas. Eu não sabia como te
  contar."
- **[antes do último estudo] vigia:** "Se você escolher bem, eles descem. Eu não desço. Tudo bem. Alguém tem que
  ficar acordado para os outros dormirem. Você sabe como é."
- **O último estudo** carrega o relatório final: a escolha (seção 7).

## 5. Quando o drone cai

A derrota vira parte da história: é ali que cópia e continuidade se encontram.

- **[a tela do fim, derrota] vigia** (só depois de ela já ter falado): "Perdi o seu sinal. Vou ficar olhando para a
  tela mais um pouco."
- **[a descida seguinte] vigia:** "Mandaram a sonda 10. Eu sei que você não é a mesma. Vou falar com você do mesmo
  jeito." (O número é o da partida.)
- **A sua queda vira destroço.** O arquivo guarda onde e como o drone caiu: o bioma, a hora, o estudo, os corpos
  perdidos e o lugar para onde ia. Num planeta seguinte do mesmo bioma, um dos quatro destroços é essa sonda, e a
  caixa-preta dela tem a linha daquela partida:
  - "Sonda 9. Caí no alagado, de noite, no terceiro estudo. Perdi o corpo duas vezes. Ia para a torre de vapor."
- **[depois de ler] sonda:** "Essa era eu. Eu não lembro de cair."

## 6. As caixas-pretas

As 12 linhas de hoje (`Destrocos.DIARIO`) ficam e saem primeiro: já são as sondas de antes, e o medo aparece aos
poucos nelas ("Não sei quantas vezes mais ele volta", "Se o drone cair, não sobra nada de mim").

Do planeta 2 em diante entram as linhas que dizem quem elas eram, com o número da sonda (no jogo, elas saem antes
das 12 de hoje, duas por planeta):
- "Sonda 4. Faz três anos que ninguém responde. Continuo mandando, para o caso de alguém ler." (planeta 2)
- "Sonda 8. Eles não comem o que matam. Só arrastam para longe do que eu estudo." (planeta 2)
- "Sonda 6. Desliguei os faróis para economizar. No escuro eles não me acham. Eu também não me acho." (planeta 2)
- "Sonda 1. Os sinais da pedra acenderam quando eu li. O enxame veio logo depois, como se fosse chamado."
  (planeta 3)
- "Sonda 7. Tenho medo de cair. Não por mim: pela que vem depois e não vai saber de mim." (planeta 3)
- "Sonda 3. Se você está lendo isto, você sou eu. Cuidado com a noite. Eu não tive." (planeta 4)
- "Sonda 2. Lembro do hangar e de uma mão no meu casco. Se você também lembra, a mão era a mesma." (planeta 3)
- "Sonda 5. Ainda estou aqui. Faz trinta anos que ninguém responde. Se a Arca vier, não deixa me apagarem."
  (planeta 4: o destroço dela ainda pisca e responde ao drone)

## 7. O fim: a escolha

O relatório final sai no último estudo do 4º planeta (o pedido da Terra que já existe). Três jeitos de pôr os dois
pesos na escolha estão na folha `tools/rascunhos_historia_a.py`:

1. **O protocolo:** o destino, e cumprir ou não o protocolo que desliga as sondas no pouso.
2. **O relatório inteiro:** o destino, e mandar ou não os diários das sondas.
3. **A balança no destino:** uma escolha só; cada planeta mostra a chance da colônia e as sondas ainda ligadas
   nele.

Nos três, "nenhum" (seguir procurando) é uma saída legítima. As falas dos fins se escrevem depois da escolha dele.

## 8. O depois do fim

O jogo continua depois do relatório final, com tudo o que foi comprado. Os três caminhos estão na mesma folha:

1. **A colônia desce:** ficar no planeta escolhido, onde a descida das pessoas vira a luta nova.
2. **As sondas que ficaram:** ir de planeta em planeta buscar as sondas antigas ainda ligadas.
3. **A próxima vigia:** a Dalva sai de cena, e outra vigia acorda e pede planetas novos.

## 9. O que fazer no jogo

- **`Historia`** (`scripts/jogo/historia.gd`): as falas, como dados; os gatilhos; a fila da calma; e o que foi visto,
  a escolha e as quedas, gravados no `ArquivoTerra`.
- **Os canais:**
  - o aviso em cima à esquerda, com um ícone para a Arca, a vigia e a sonda, e o som de rádio;
  - a linha na descida;
  - a linha na tela do fim.
- **As caixas-pretas:** as linhas novas com o número da sonda; as quedas do jogador viram destroços (`Destrocos`).
- **Depois da escolha dele:**
  - a tela do relatório final, com folha;
  - o depois do fim;
  - a página da conversa no arquivo, com folha.
- **O bot `--historia`:** passa pelos quatro planetas com o arquivo de teste e confere cada gatilho.

## 10. As escolhas dele (2026-12-11)

- **A escolha final: o caminho 1, o protocolo.** O destino, e cumprir ou não o protocolo que desliga as sondas no
  pouso; "nenhum" segue valendo.
- **O depois do fim: o caminho 2, as sondas que ficaram.** Ir de planeta em planeta buscar as sondas antigas ainda
  ligadas; cada uma resgatada entra na rede e dá um presente.
- **A animação: o caminho 1, o prólogo** (~30 s, uma vez no primeiro jogo, para rever no arquivo), **com a Arca C, o
  escudo e o trem** (folha `tools/rascunhos_arca.py`, relatório §278).
- Ficam como estão, até ele dizer: o nome da vigia (Dalva) e os números (3.400 pessoas, 61 anos, o turno de vinte
  anos).
- **As telas (2026-12-11, "3,2,3"):** o relatório final é a página do relatório (3); a conversa no arquivo são os
  capítulos (2); a rede são as vozes na partida (3).
- **Ficar no meio da história:** o capítulo é o do planeta (os vencidos antes dele); ficando, a Dalva fala de quem
  ficou, e a revelação seguinte só vem no planeta seguinte.

## 11. O que já está no jogo (relatório §279)

- `Historia` (`scripts/jogo/historia.gd`): as falas dos quatro planetas, a fila da calma (a primeira fala da vigia
  depois de 60 s de partida; uma a cada 5 min, depois de 20 s de calma seguida; as falas com gatilho, 4 s de calma;
  7 s entre duas seguidas), o que foi visto no `ArquivoTerra` (`historia.vistas`), e a vigia vira "Dalva" depois de
  dizer o nome.
- O aviso com os ícones `arca` e `vigia` e o som `historia_radio` (`tools/sons_historia.py`).
- A linha da Arca no alto da página da carga; as linhas da Arca e da vigia na tela do fim.
- As caixas-pretas da história, com o número da sonda (as de antes são sempre menores que a desta); a queda do jogador
  vai para `historia.quedas` e vira o destroço 0 de uma partida seguinte do mesmo bioma, e a sonda responde.
- A vigia, na partida depois de uma queda: "Mandaram a sonda 10. Eu sei que você não é a mesma...".
- O bot `--historia` passa pelos quatro capítulos e confere cada gatilho.

## 12. O fim e o depois no jogo (relatório §282)

- Ficar: as falas `FICAR` (uma a cada 10 min), a despedida ao partir (`PARTIR`), a queda depois de ficar
  (`PERDI_FICOU`); o Continuar não muda o capítulo.
- O relatório final: `RelatorioFinal` (`scripts/jogo/relatorio_final.gd`), as respostas em `FINS` e `FIM_AQUI`; a
  escolha fica em `historia.escolha` e marca o depois do fim.
- A rede: `REDE` (oito sondas antigas, a primeira fala e as da calma), `DEPOIS` (a Dalva pelo tamanho da rede), o
  resgate como estudo (`Historia.TIPO_VIVA`), 250 de experiência; a fileira na pausa (`FileiraRede`).
- A conversa: a aba CONVERSA do arquivo da Terra (`Historia.conversa`, `conversa_depois`, `conversa_quedas`); rever o
  prólogo pela órbita.
- Os bots `--historia` (com ficar) e `--historia-final`.

## 13. Os pensamentos da sonda (relatório §283)

- Quem para para olhar ou ouvir o planeta lê a sonda pensar: um pensamento por parada (andou 8 m, parou 14 s na
  calma), nunca dois seguidos para o jogo largado.
- O tom cresce com as paradas no jogo todo: o registro (0), a curiosa (3), a pessoal (7), a sentida (13), a viva (21).
- Os pensamentos ligados à história: depois do nome da Dalva, de "eram você", do protocolo das sondas antigas, de
  uma queda (a cópia lembra do que não viveu) e do depois do fim.
- No arquivo: a aba CONVERSA, "os pensamentos". Na partida, uma legenda acima da sonda, na cor do tom (ele escolheu o
  caminho 2, relatório §284); o rádio e o pensamento esperam um pelo outro.

## 14. O enxame: a guarda do povo das pedras marcadas (relatório §311)

O pedido dele (2026-12-13): "precisamos de uma justificativa na historia pra explicar os insetos iguais espalhados
entre os planetas". Dos três caminhos (A os guardas de quem fez os marcos, B um ser só em muitos mundos, C a primeira
expedição levou os ovos), ele escolheu o A ("vamos na a").

- **O que é:** outro povo passou pelos quatro planetas muito antes da Terra. São dele:
  - as pedras marcadas, que existem em todo planeta e cujos sinais acendem quando lidos;
  - os monólitos afundados, o marco do alagado.

  A colmeia tomada pelo mato, o marco da floresta, era uma casa antiga do enxame. O enxame é a guarda que esse povo
  fez e soltou nos quatro mundos: o mesmo bicho, com a pele que cada planeta deu.
- **Por que ataca o estudo:** não é fome, é a ordem de proteger os lugares. O enxame não come o que mata; arrasta
  para longe.
- **O espelho:** os donos foram embora, e ninguém voltou para render a guarda. São como as sondas antigas e como a
  Dalva: quem fica de pé cumprindo, pelos outros, depois de todo mundo ir embora.
- **Como se conta:** só falas, sem mecânica nova e sem mudar o fim (o caminho 1, o protocolo).
  - Um pensamento planta a dúvida no 1º planeta.
  - A sonda nota o mesmo enxame no 2º.
  - A Dalva junta os relatórios no 3º.
  - A sonda lê os sinais das pedras marcadas no 4º, e a Dalva reconhece.
  - Duas caixas-pretas e uma fala da rede ajudam.
- **Os pensamentos ligados:**
  - "O enxame não se parece com nenhum bicho daqui. Anotado." (tom 0);
  - "O enxame mudou de cor com o planeta. A pele é daqui. O resto veio de outro lugar." (tom 2, depois do 2º
    planeta);
  - "Ninguém veio buscá-los. Eles continuam no posto. Conheço essa espera." (tom 3, depois da Dalva reconhecer);
  - "Quando a colônia descer, eles vão lutar até o último. Ninguém avisou a eles que acabou." (tom 4, idem).
- **Na rede, a sonda 1:** "Ninguém foi render os guardas lá embaixo. Ainda estão no posto, como eu estava."
- **Fora do roteiro, se ele quiser depois:**
  - os sinais das pedras marcadas com a forma da matriz no modelo;
  - o povo das pedras aparecendo em algum lugar de estudo.

## 15. Os cofres do povo antigo (relatório §325, §328)

O pedido dele (2026-12-15): um lugar maior que os outros, que conte a história do povo que fez o enxame. Ele escolheu o
caminho 2 da conversa, o cofre, com a luta no nível 4 ("a luta nao precisa ser tao dificil, pode ser nivel 4"), e a
forma B da folha, a flor fechada ("cofre b").

- **O que é:** em cada planeta, um cofre lacrado guarda amostras de tudo o que vive ali, em ordem. Quem fez o enxame
  catalogou cada mundo, como a Arca guarda a vida da Terra. É o espelho da missão: alguém fez antes o que a gente faz.
- **No jogo:** um por planeta, longe da base (de 380 m para fora) e longe dos marcos. Lê-se a qualquer hora, com a
  horda do nível 4, e rende 800 de experiência. Lido, as pétalas abrem um palmo e a luz de dentro acende.
- **As falas do cofre**, uma por planeta, na hora do estudo:
  - 1º, sonda: "Lá dentro há amostras de tudo o que vive aqui, guardadas em ordem. Alguém catalogou este mundo antes
    de nós."
  - 2º, sonda: "Outro cofre, o mesmo desenho, a mesma ordem. Quem guardou este guardou o do primeiro planeta."
  - 3º, vigia: "Os cofres guardam a vida de cada planeta, como a Arca guarda a nossa. Alguém fez o que a gente faz,
    muito antes."
  - 4º, sonda: "O cofre mostrou os outros três, um em cada planeta da lista. O enxame não nasceu aqui. Alguém o fez e
    deixou de guarda." Depois vem a da Dalva, que reconhece os guardas (seção 4, planeta 4).
- **A caixa-preta `c_1`** passa a falar do cofre: "O cofre acendeu quando eu li. O enxame veio logo depois, como se
  fosse chamado."
- As pedras marcadas continuam como achado, mas a história do povo sai delas.

