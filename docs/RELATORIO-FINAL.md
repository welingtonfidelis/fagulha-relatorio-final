# Fagulha: Relatório Final

**O GDD que vale é o `docs/GDD.md` (§158).** As §1 a §24 abaixo são o GDD do jogo antigo (robô, base e tropa),
que deixou de valer na virada para a sonda (§148). Este arquivo segue como o diário do projeto.

Documento único do projeto: ideia, decisões, desenho do jogo, tecnologia e etapas. Segue o jeito do
Fagulha (`../fagulha/docs/JOGO-VOO.md`) e do Outpost 7 (`../posto-avancado/docs/POSTO-AVANCADO.md`): uma
seção por assunto agora e, depois, uma seção nova por data. **A seção mais nova vale.**

O projeto nasceu como "Sonda" (nome provisório). O nome é do usuário, de 2026-12-02.

**Estado (2026-12-04):** Etapa 0 feita no Mac (§25). Etapa 1, o ciclo mínimo, feita no Mac e aprovada pelo
usuário jogando no Mac (§26). Etapa 2, o progresso, feita no Mac (§27). Depois de jogar a Etapa 2, o usuário pediu
a virada da §28: poucos insetos e fortes, corpos novos feitos no Blender, a horda em ondas que cercam, e um começo
mais apertado. Na §29 os corpos foram refeitos (patas em lâmina, serrilhadas) e vieram dois comuns para variar a
mesma horda: o rastejador e o ferrão, aprovados no PC. Na §30 o usuário mudou a ordem: antes da tropa vêm a
abertura com os planetas (Etapa A), o ambiente (B) e a base bonita (C). As Etapas A (§30.2), B (§31.2) e C (§32.2), o menu do drone com a reciclagem (§33) e a correção dos focos de luz
(§34) estão feitos no Mac e falta jogar. Na §37 o mapa foi para 2 km, os lugares de pesquisa se espalharam e a horda
passou a sair de cinco ninhos em volta da base, que o jogador pode destruir (feito no Mac, falta jogar). Na §39 o
coletor parou de dar pulos ao andar e passou a entregar o minério numa tremonha e a dormir numa garagem do módulo. Na
§40 sumiram as bolas brancas que piscavam no PC (um NaN nos shaders) e o jogo novo deixa escolher o bioma. Antes: GDD escrito; a Etapa 0 (§22) começou. As decisões da §2 seguem as recomendações
aprovadas pelo usuário ("Sim, escreva o GDD") e as respostas dele às perguntas da primeira versão; o que ainda
pede resposta está na §24.

## Sumário

1. Ideia (texto do usuário)
2. Decisões
3. Pilares
4. História e mundo
5. O ciclo de jogo
6. O robô
7. As armaduras grandes
8. A base e os prédios
9. Coletores e robôs de combate
10. Recursos e economia
11. Pesquisa e relatórios
12. O enxame
13. Pressão, estágios e o teto da horda
14. O mapa
15. Começo, meio e fim da partida
16. Morte, derrota e saves
17. Controles
18. Interface
19. Arte e som
20. Tecnologia
21. O que vem do Fagulha e do Outpost 7
22. Etapas
23. Riscos
24. Em aberto
25. Etapa 0: o teste técnico
26. Etapa 1: o ciclo mínimo
27. Etapa 2: o progresso
28. A horda nova: poucos e fortes
29. Os corpos refeitos e dois comuns novos
30. A nova ordem: acabamento antes da tropa
31. Etapa B: o ambiente
32. Etapa C: a base bonita
33. O menu do drone e a reciclagem
34. Os focos de luz no planeta de chuva
35. Ideias para depois: o mapa maior e os ninhos
36. A bússola, as colisões e o menu em tela pequena
37. O mapa de 2 km e os ninhos
38. As bombas nos ninhos, a base sem saída, o brilho e o conserto
39. O coletor sem pulo, a tremonha e a garagem
40. As bolas brancas e a escolha do planeta
41. Etapa 3: a tropa
42. A tela da fábrica, mais visual
43. Etapa 4: os rascunhos do andador pesado
44. O andador escolhido: o C, com 3 m
45. O C trabalhado: o andador no Blender
46. Como o robô cabe no andador: sentado ou deitado
47. O andar das quatro patas
48. Os sons, a música e as cápsulas das torres
49. O impacto visceral dos tiros
50. O andador pilotável
51. O estudo com △, o conserto pelo drone e os lugares novos
52. O primeiro retorno do andador: o tremor, a escada, o ○, a munição, a tropa e o volume
53. O segundo retorno: o golpe sem cor, o giro das torres, a tropa que segue, o drone pousado e a música
54. Os rascunhos de mais duas armaduras: o assalto e o cerco
55. Os rascunhos 2D: três caminhos para o assalto e três para o cerco
56. O aracnídeo de seis patas: o andador C com seis patas mecânicas
57. O andador de seis patas (F1) e o cerco de seis patas (F2)
58. Os rascunhos 2D de um corpo mais robótico para o seis patas
59. Os corpos novos: o R1 no andador e o R3 no cerco
60. O cerco volta a ser tanque
61. O cerco na partida: a vaga, a escotilha, o canhão e os morteiros
62. A horda presa nas ilhas do alagado
63. Os rascunhos 2D de um robô de rodas
64. Os rascunhos 2D de um buggy de três rodas
65. Os rascunhos 2D de um buggy de seis rodas
66. A Etapa 4 fechada: o hangar, a sucata, o conserto, os sons e os pés
67. A Etapa 4.1 no plano, a pancada das máquinas e a metralhadora do cerco
68. O leve: o mecha rápido e ágil, o primeiro a comprar
69. O leve refeito: aracnídeo, com as luzes da potência
70. A arma do leve no teto e os gatilhos do cerco trocados
71. A Etapa 4.1: as máquinas compradas
72. A Etapa 5 no plano e o primeiro passo: os anéis e o posto avançado
73. O passo 5.2: os caçadores, a horda contra a expansão
74. O passo 5.3: os rascunhos 2D do escavador, do bombardeiro e da matriz
75. O estágio 3 em 3D: a toupeira, a vespa-bomba e a rainha-sacola
76. O passo 5.4: o estágio 3 na partida
77. O plano antes da história
78. O passo 5.5: o estágio 4
79. O 5.6: o caça C1 e o buggy S1 em 3D
80. O 5.6: o buggy e o caça na partida
81. O objeto invisível e o último inseto
82. Sem o buggy, o leve no começo e o caça refeito
83. A base firme: a versão do enxame, as presas, a semente e a prova de carga
84. A B1: a carcaça barata
85. A B7: o desenho da vista do drone
86. A B6: mais insetos, com medida (e a B2)
87. A C7: a tela parada do pouso
88. A C5 e a C2: os insetos sem desenho e o polígono inválido
89. A C6: o save no meio da calma, a cópia anterior e a pausa
90. A C1: os insetos presos atrás da horda
91. O D1: o menu de ajustes
92. A C8: a arma nova fora da roda
93. A C9: o planeta volta a ser sorteado
94. O D2: a pausa útil
95. A E1: o calor e o som contínuo da metralhadora das máquinas
96. A E2 a E7: os estouros, o conserto, a torre, a granada, o drone na calma e a conta do marco 1
97. A F1: a lista de pouso, as ordens da nave
98. A F2 e a F3: as dicas da primeira vez e as espécies que se apresentam
99. A F4: os botões só do aparelho em uso
100. A G1: o texto da tela maior e mais forte
101. A G2: os ícones nos recursos, o que entra por minuto e a energia em barra
102. A G3: o trilho de alertas
103. A G4: o calor em arco e a munição em marquinhas
104. A G5: o quadro da máquina pilotada
105. A G7: a tela da antena no molde da Fábrica
106. A G9: os feixes azuis dos lugares só de perto ou com o escâner
107. A G10: a faixa do título do drone e o inseto colado na câmera
108. A G8: o mapa do planeta
109. A H1: a cor dos insetos na partida
110. A H2: a resposta de acerto
111. A H7: a poeira em cartões de fumaça
112. A H3: as mortes animadas
113. A H6: o monte do túnel
114. A H5: os postos de guarda da tropa pelo drone
115. A I1: o som de cada planeta
116. A I2: um som de aviso por espécie perigosa
117. A I3: os sons da interface e dos marcos
118. A I4: a música em camadas
119. A J2: a entrada do Continuar
120. A J4: o alagado mais claro
121. A J5: o gelo
122. A J3: o deserto perto da base
123. A J6: o chão da floresta
124. A J1: a serra irregular
125. A K2: uma regra por planeta
126. A K3: a pesquisa em faixas
127. A K4: os insetos mudam com o estágio
128. A K5: a morte mais cara no fim do jogo
129. A folha da K6: o prédio das máquinas em três caminhos
130. A folha da H9: a tropa e o robô em três caminhos
131. A folha da K1 e da K4: as silhuetas das espécies e as placas por estágio
132. A folha da G6: a tela de construção do drone em três caminhos
133. Os sensores sem botão: o escâner da seta para a direita saiu
134. As espécies pelo estudo de perto, a folha da tropa pelo rascunho dele e as fotos de todas as telas
135. As fotos do robô de hoje e a tropa de quatro patas (o U2) no jogo
136. O RECON-01: o robô do jogador pelo rascunho dele
137. O RECON-01 com as pernas de lobo, só as armas e o corpo mais leve
138. O robô sem voo: os jatos só no pulo duplo
139. O RECON-01 mais robusto: pescoço, pernas, pés, atuador do joelho, armas novas e o tiro que espera o braço
140. O modo de teste com tudo liberado e a build no PC
141. A mecânica do RECON-01 andando, correndo e pulando
142. A arma de perto do RECON-01: a folha 2D com três caminhos
143. O RECON-01 mais magro, com arma de verdade na mão: a folha 2D
144. O RECON-01 leve, de pernas de gente, com duas armas nas costas: a folha 2D
145. O L1 com o disco C2: o RECON-01 novo no jogo
146. A virada para a missão da defesa do posto
147. As decisões dele e a M1: o lugar da missão, em cinza, à noite
148. A virada para a sonda: o andador que estuda o planeta e segura a horda
149. A P1 da sonda: o ciclo em cinza e as patas novas
150. O retorno da P1: o saltador fora do drone, o conserto pedido e a regra da ordem
151. A P2 da sonda: as melhorias pelos drones de manutenção e a proposta das armas
152. A sonda com tudo instalado: o rascunho de lugar das armas
153. O chassi mais comprido, a torre de guarda aranha e os drones de apoio
154. Todas as armas, tudo se soma; a proposta dos controles
155. As armas novas da sonda, em cinza
156. O modo de teste da sonda, para jogar as armas no Mac
157. A munição da sonda tem fim
158. O GDD novo, da sonda
159. O drone de carga com a caixa de munição
160. As armas que andam sozinhas batem menos
161. P3: o dia e a noite
162. A limpeza do jogo antigo: só a sonda fica
163. P4: o arquivo da Terra e o fim do planeta
164. Ficar no planeta estudado
165. P5: a calma
166. O save da sonda
167. O retorno da jogada de 2026-12-08: a água, a horda que girava e o ✕ que fechou o jogo
168. O impacto dos tiros vai para a P6; a câmera atrás do drone e o destaque do menu
169. P6, o primeiro passo: o impacto dos tiros
170. Os tiros na água

---

## 1. Ideia (texto do usuário, 2026-12-02)

Mantido como veio.

> um robo chega em uma nave em um novo planeja, enviado pra explorar e enviar informaçoes sobre o planeta
> para possiveis futuras colonias. Mas o planeta é hostil, com formas de vidas insectoides muito agressivas e
> que existem aos milhoes. O robo precisa se defender, aumentar a sua base, construir outros robos que trazem
> recursos que vao ser usados pra aumentar e evoluir ainda mais a base e o proprio robo. Toda melhoria vem de
> prédios especificos que o robo entra pra ser atualizado, tambem há predios que constroem robos de ataque pra
> ajudar a base e tambem constroem armaduras maiores e com mais equipamentos que o nosso robo pode entrar e
> usar. Os inimigos vem em hordas grandes, cada vez maiores e mais fortes (mas com um limite pro jogador ainda
> ter capacidade de vencer), com variaçao de inimigos voadores, terrestres, residentes, rapidos, etc.

Pedido de tom: "um teor um pouco mais adulto" que o Fagulha.

## 2. Decisões

| Assunto | Decisão | Desde |
|---|---|---|
| Motor | Godot 4.7 com GDScript, como o Fagulha | 2026-12-02 |
| Enxame | Simulação numa **GDExtension em C++**, portando a lógica do Outpost 7. O resto em GDScript (§20) | 2026-12-02 |
| Projeto | **Pasta nova** (`games/fagulha-relatorio-final/`), copiando o que serve do Fagulha. Não é um modo do Fagulha, que é sossegado de propósito | 2026-12-02 |
| Câmera | **3ª pessoa de perto**, como no Fagulha. Uma **visão do drone**, de cima, só para construir e dar ordens (§8.1) | 2026-12-02 |
| Estrutura | **Um mapa grande com final**; depois do final, modo sem fim (§15) | 2026-12-02 |
| Plataforma | PC: o Bazzite do usuário (RTX 3060 Ti, Ryzen 5 5500, 16 GB, DualSense). Builds de Linux, Windows e Mac. Sem web | 2026-12-02 |
| Controle | DualSense primeiro; teclado e mouse também | 2026-12-02 |
| Tom | **Sem exagero, mas não infantil** (palavras do usuário). Violência com peso, sem gore explícito (§19.3) | 2026-12-02 |
| Nome | **Fagulha: Relatório Final**. Pasta `games/fagulha-relatorio-final/` | 2026-12-02 |
| Morte do robô | Reconstruir custa metal. **Sem metal para reconstruir, a partida acaba**, como quando o módulo cai (§16) | 2026-12-02 |
| Visão do drone | **O tempo corre mais devagar** enquanto ela está aberta (§8.1) | 2026-12-02 |
| Relevo | **Experimentar o Terrain3D** desta vez, se trouxer vantagem (§14.1) | 2026-12-02 |
| Repositório | **Público** no GitHub, como o Fagulha (§20.8) | 2026-12-02 |
| Referências | Gênero de The Riftbreaker (base e hordas num planeta) e de Earth Defense Force (insetos gigantes em massa). Nada de nomes, personagens, visual ou história de outro jogo ou filme, como já valeu no Outpost 7 (§A.5 de lá) | 2026-12-02 |

## 3. Pilares

1. **O robô é o herói.** A luta é de ação em 3ª pessoa, com o movimento e o voo do Fagulha. O jogador não
   comanda de longe: ele está no meio.
2. **A base é a vida.** Tudo o que deixa o robô mais forte sai de um prédio. Perder a base é perder o jogo.
3. **A horda é o clima.** Milhares de insetos de uma vez, com tipos que pedem respostas diferentes. Ela
   cresce, mas tem teto (§13).
4. **O planeta responde.** Explorar e transmitir é a missão e é o que faz o jogo andar. Cada relatório
   enviado muda o planeta e a história.

**O que não entra:** multiplayer, mapa procedural, comando de RTS com seleção em caixa, vários planetas,
versão web.

## 4. História e mundo

Rascunho para orientar arte e progressão. Os detalhes se decidem depois (§24).

**O nome liga este jogo ao Fagulha.** No Fagulha, o Faísca passou o que sabia para um corpo novo, "como a
fagulha que salta de um fogo e acende outro". Aqui a mesma ideia vira regra de jogo: cada corpo que o módulo
reconstrói é uma fagulha nova da mesma mente (§16). Se a sonda **é** o robô do Fagulha, mandado para longe,
ou só herda o nome, fica em aberto (§24).

- **A sonda.** Um robô de 1,2 m chega num módulo de pouso. A missão: mapear o planeta e transmitir para uma
  nave-colônia que ainda está a caminho, com gente dormindo a bordo. Os relatórios dela vão decidir se e onde
  a colônia pousa.
- **Ela não é a primeira.** É a sétima. As seis anteriores pararam de transmitir. Os destroços delas estão
  espalhados pelo mapa e guardam registros, como os cristais de memória do Fagulha: cada uma conta como caiu.
- **O enxame.** Insetoides de muitos tamanhos, aos milhões, debaixo da terra. Os relatórios vão revelando que
  eles são um organismo só, ligado por uma colmeia, e que ele reage à extração: quanto mais a base cava e faz
  barulho, mais ele responde (§13).
- **O final.** A sonda carrega a transmissão final e aguenta a última horda enquanto ela sobe. O conteúdo é
  escolha do jogador: "venham" ou "não venham". Os dois finais são legítimos; nenhum é o certo.
- **O robô sabe que é descartável.** Quando o corpo cai, o módulo reconstrói outro e carrega a última cópia da
  mente (§16). Isso dá tom sem precisar de cena: a sonda conta as próprias mortes nos relatórios.

## 5. O ciclo de jogo

### 5.1 Três escalas

| Escala | O que o jogador faz |
|---|---|
| Segundos | Mira, atira, voa, desvia, sacode o saltador que grudou, troca de arma, entra e sai da armadura |
| Um ciclo (12 a 20 min) | Calma → aviso → horda → rescaldo (abaixo) |
| Horas | Abrir pesquisa com relatórios, subir de estágio (§13), expandir para os anéis de fora do mapa, destruir ninhos, chegar ao final |

### 5.2 O ciclo

1. **Calma** (10 min no primeiro ciclo, depois de 6 a 8 min; números de partida). Explorar, escanear,
   achar jazidas, construir, mandar coletores, melhorar o robô, atacar um ninho.
2. **Aviso** (60 s). O radar pega a horda na borda do mapa e mostra de que lado ela vem; a sirene toca. Os
   coletores precisam voltar. O robô, se estiver longe, voa de volta: a 18 m/s, 1 km leva uns 55 s. O aviso é
   maior que os 20 s do Outpost 7 porque aqui o jogador está no mapa, não olhando de cima.
3. **Horda** (de 2 a 5 min). Defender. Ela acaba quando o último inseto morre ou recua.
4. **Rescaldo** (entra na calma seguinte). As carcaças ficam no chão e viram biomassa se os coletores as
   recolherem (§10). Consertar muros, contar as perdas.

**Noite.** O dia inteiro dura 30 min de jogo. A horda que cai de noite vem 30% maior, a vista fica curta e os
holofotes passam a importar.

## 6. O robô

### 6.1 Movimento (do Fagulha)

Tudo o que o robô do Fagulha faz entra como está: andar, correr, pular, pulo duplo, pairar, voo com
arrancada, freada e mergulho, esquiva, e o calor do motor que enche no voo e apaga o motor a 100%. Valores de
partida, os do Fagulha (o robô tem 1,2 m): andar 3 m/s, correr 7,5 m/s, voo 18 m/s, arrancada 22 m/s (28 com
os bocais), calor cheio em uns 3 min de voo reto. (A primeira versão deste doc dizia 2,6 m e 9/30/45 m/s: era
engano, corrigido na Etapa 0.)

O que muda:
- **O voo é forte, e por isso tem freio.** O zumbidor (§12) caça quem voa. Voar é a forma de chegar rápido e
  de ver a horda de cima, não de ficar a salvo no céu.
- **Esfriar.** No Fagulha, a água esfria o motor. Aqui não há água limpa: esfriam a sombra das cavernas, a
  chuva e um prédio de recarga na base. Isso se fecha na Etapa 2.
- **Nado:** fica no código, desligado, até o mapa pedir.

### 6.2 Armas

Do Fagulha vêm a roda de armas (L1), as granadas (R1), a espada de laser, o escudo e as armas: pistola, tiro
duplo, precisão, rajada, canhão com carga e mísseis com trava. Elas foram feitas para lutar com poucos robôs
por vez, na Fundição, não com 3 mil insetos. Por isso:

- **Matar insetos fracos tem que ser fácil.** Um tiro de pistola derruba um corredor. O desafio é a massa, não
  a vida de cada um.
- **Armas novas, para a massa:**
  - **lança-chamas:** cone curto, dano em área, esquenta rápido;
  - **arco elétrico:** o tiro pula de inseto em inseto, até 6;
  - **morteiro de ombro:** área grande, lento, bom contra a pilha no muro.
- **Encaixes.** O robô começa com duas armas na roda e ganha encaixes no cilindro (§6.3), até seis.
- **Munição e calor.** As armas leves só esquentam; as pesadas (mísseis, morteiro, granadas) gastam munição,
  feita na Forja (§8.2) com metal e biomassa.

### 6.3 Melhorias no cilindro

O robô entra no **cilindro de montagem** (o interior do Fagulha, `interior_cilindro.gd`) e sai melhorado. Os
braços do teto trocam as peças na frente do jogador. Cada melhoria pede pesquisa (§11) e recursos.

| Linha | O que melhora |
|---|---|
| Chassi | vida e blindagem |
| Motor | tempo de voo, velocidade, decolagem |
| Dissipador | quanto o voo e as armas esquentam |
| Encaixes | armas na roda (2 → 6) e o encaixe de ombro |
| Sensores | alcance do escâner, radar pessoal, quantos alvos o míssil trava |
| Cópia | custo e tempo de imprimir um corpo novo (§16) |

O corpo modular do Fagulha (`corpo.gd`, `tools/vale/robo_pecas.py`) mostra as melhorias por fora: cada degrau
de chassi e motor troca peças visíveis.

## 7. As armaduras grandes

O **hangar** fabrica armaduras de 5 a 8 m. O robô entra por trás, a armadura fecha e a câmera se afasta. Ela
tem vida própria. Quando ela cai, o robô é **ejetado**, com um tranco e o alarme, e volta a lutar a pé. A
armadura caída fica no chão como sucata: um coletor pode levá-la de volta ao hangar para o conserto, que sai
mais barato que uma nova.

Classes, nesta ordem de chegada:

| Classe | Tamanho | Papel | Armas | Movimento |
|---|---|---|---|---|
| Andador pesado | 6 m | segurar a brecha | metralhadora giratória, foguetes | lento; pisoteia corredores; não voa |
| Assalto | 5 m | furar a horda | lâminas, lança-chamas | rápido; salto longo com jatos |
| Cerco | 7 m | virar torre | morteiro, canhão | ancora no chão e vira uma torre que anda |
| Caça | 6 m | dono do céu | antiaérea, mísseis | voo pleno (a última, no estágio 4) |

- Só uma armadura vestida por vez. O hangar guarda até três prontas.
- Modelos de partida: `Mech_00` (modular, com armaduras, armas e mochila a jato) e o Animated Mech Pack, em
  `bibliotecas/`. O jeito de gerar os nossos no Blender, como o `robo_v2.py` do Fagulha, fica para a Etapa 4.

## 8. A base e os prédios

### 8.1 Construir: a visão do drone

- O drone colega do Fagulha vira o **construtor**. Uma tecla (§17) sobe a câmera para a visão dele: de cima,
  com uma grade de 2 m, o alcance da rede de energia e o custo de cada prédio.
- Na visão do drone o jogo **não para, mas o tempo corre mais devagar** (decisão do usuário, 2026-12-02; de
  partida, a 25%, para ajustar jogando). O robô fica parado onde estava, e um inseto ainda pode pegá-lo.
- Na horda, a visão do drone serve para remendar o muro e mudar ordens com calma, não para fugir da luta: o
  robô parado é alvo.
- Construir leva tempo. O drone voa até o lugar e monta. Mais drones construtores vêm por pesquisa.
- Os prédios só vão onde chega a rede de energia (postes) ou perto do módulo e dos postos avançados.
- Na mesma visão o jogador dá ordens aos robôs de combate (§9.2).

### 8.2 Os prédios

| Grupo | Prédio | O que faz |
|---|---|---|
| Núcleo | **Módulo de pouso** | o centro da base; guarda a cópia da mente; imprime corpos novos. Se cair, a partida acaba (§16) |
| Energia | Painel solar | barato; rende pouco de noite |
| | Gerador geotérmico | só em fissuras do mapa; rende sempre, faz muito barulho |
| | Bateria | guarda a sobra do dia para a noite |
| | Poste | leva a rede adiante |
| Extração | Extrator | em cima da jazida de metal; enche um depósito |
| | Digestor | transforma carcaças em biomassa |
| Produção | **Cilindro de montagem** | o robô entra e é melhorado (§6.3) |
| | Forja | armas novas, munição pesada, granadas |
| | Fábrica de coletores | coletores (§9.1) |
| | **Fábrica de combate** | robôs de ataque (§9.2) |
| | **Hangar** | as armaduras grandes (§7) |
| Pesquisa | **Antena** | transmite os relatórios (§11); a antena maior é o prédio do final |
| Defesa | Muro e portão | o muro segura e é escalado; o portão abre para os coletores |
| | Torre leve | metralhadora, barata |
| | Torre pesada | canhão de área |
| | Torre antiaérea | só contra voadores |
| | Lança-chamas de muro | curto alcance, contra a pilha encostada |
| | Mina e cerca elétrica | baratas, gastam com o uso |
| | Holofote | de noite, mostra o que está vindo |
| | Sensor sísmico | avisa onde o escavador vai sair |
| | Isca de feromônio | puxa a horda para um ponto: vira o caminho do enxame para a zona de matança (§12.3) |
| Logística | Posto avançado | uma base menor longe do módulo: rede, depósito, conserto (feito na §72: rede própria, garagem e tremonha, munição) |

## 9. Coletores e robôs de combate

### 9.1 Coletores (o ciclo do trabalhador do Outpost 7)

- Andam sozinhos entre os depósitos dos extratores e a base, recolhem carcaças no rescaldo e levam armaduras
  caídas ao hangar.
- Na sirene, voltam. Quem demora e fica fora quando a horda cruza o perímetro passa pela **rolagem de
  pânico** do Outpost 7 (`src/sim/panic.ts`): pela velocidade e pela distância do portão, chega inteiro,
  chega sem a carga ou é pego. A morte de um coletor é mostrada de perto, com os insetos em cima dele.
- Ficar com eles fora até o último segundo rende mais. É a aposta do jogador.

### 9.2 Robôs de combate

| Tipo | Papel |
|---|---|
| Atirador | barato, fuzil, o grosso da tropa |
| Chama | lança-chamas, contra a massa de perto |
| Antiaéreo | contra voadores |
| Pesado | escudo; segura a brecha |
| Reparador | conserta muros e prédios durante a horda |

- **Ordens simples:** seguir o robô, segurar este ponto, defender este prédio, voltar à base. Dadas pelas
  setas do controle (rápido) ou na visão do drone (preciso).
- **Teto de tropa:** começa em 8 e sobe com pesquisa até uns 40. Mais do que isso vira RTS, e o jogo não é
  isso.
- Eles são cenas da Godot (poucos), mas a mira deles pergunta ao enxame quem está perto (§20.4).

## 10. Recursos e economia

| Recurso | De onde vem | Para que serve |
|---|---|---|
| Metal | extratores nas jazidas; mais rico nos anéis de fora | quase tudo: prédios, robôs, armaduras, corpos novos |
| Energia | painéis, geotérmico, baterias | não se carrega: é a rede. Prédio sem energia para |
| Biomassa | carcaças da horda, pelo digestor | munição pesada, blindagem de quitina, isca de feromônio, consertos de armadura |
| Dados | escanear lugares, sondas antigas e espécies novas; amostras de ninho | os relatórios (§11), que abrem a pesquisa |

- **Lutar também é economia.** A horda deixa biomassa no chão. Recolher pede coletores no campo, e o campo
  é perigoso até a próxima sirene.
- **Explorar também é economia.** Os dados só vêm de ir lá. A pesquisa não anda com a sonda parada na base.
- Números iniciais ficam para a Etapa 1 e para o balanceador (§20.6).

## 11. Pesquisa e relatórios

- Os dados se juntam e, na antena, viram um **relatório**. Cada relatório enviado abre um degrau de
  pesquisa: a nave-colônia responde com projetos novos (prédios, armas, melhorias, armaduras).
- Alguns relatórios são **marcos**: contam uma parte da história e sobem o **estágio** do planeta (§13).
- O jogador escolhe quando mandar um marco. Isso é o controle de ritmo dele: quem quer firmar a base antes
  de a horda subir de estágio, espera.
- A árvore de pesquisa sai na Etapa 2. Ela segue as linhas do cilindro (§6.3), dos prédios (§8.2) e das
  armaduras (§7).

## 12. O enxame

### 12.1 Espécies

Desenhos nossos, inspirados em insetos de verdade (como no Outpost 7, §C.36 de lá). Cada espécie tem
silhueta, cor e som próprios, para ser lida no meio da massa. Os números são multiplicadores do corredor. Os
tamanhos são para o robô de 1,2 m: o corredor bate na cintura dele (a primeira versão media tudo contra um robô
de 2,6 m; as proporções ficaram).

| Espécie | Tamanho | Vida | Velocidade | Desde o estágio | Papel | Resposta |
|---|---|---|---|---|---|---|
| Corredor | 0,6 m | 1× | 1× | 1 | a massa | qualquer arma; área |
| Saltador | 0,7 m | 0,6× | 1,3× | 1 | bote até 6 m; **gruda no robô** e morde até ele se sacudir (esquiva); pula o muro | esquiva, tropa de perto |
| Zumbidor | 0,25 m | 0,3× | 1,6× (voa) | 1 (fim) | nuvem pequena que caça quem voa | rajada, arco elétrico, antiaérea |
| Couraçado | 1,6 m | 3× | 0,55× | 2 | frente blindada, costas fracas; abre brecha no muro | flanquear, canhão, armadura pesada |
| Cuspidor | 1,2 m | 1,3× | 0,75× | 2 | para a 8 m e cospe ácido: corrói blindagem e prédio | prioridade de mira, precisão |
| Escavador | 0,7 m | 1× | 1× | 3 | cava e abre um túnel dentro da base, com aviso | sensor sísmico, minas na saída |
| Bombardeiro | 1 m de asa | 1,5× | 1,2× (voa) | 3 | mergulha nos prédios e estoura | antiaérea, mísseis |
| Matriz (elite) | 3 m | 25× | 0,4× | 3 | lenta, solta crias enquanto vive | foco do robô, armadura |
| Colosso (chefe) | 7 a 9 m | — | 0,3× | 4 | um ninho que anda; pontos fracos que brilham | tudo junto |

Quatro delas já existem no Outpost 7, com comportamento e números de partida em
`posto-avancado/src/sim/config.ts`: o corredor, o saltador, o cuspidor e o besouro (aqui, o couraçado). Os
números de vida e velocidade da tabela são os de lá.

**Os "residentes".** Além da horda, o mapa tem **ninhos** com bichos que moram ali e não vêm na horda: eles
guardam as jazidas ricas e as sondas antigas. Destruir um ninho dá amostras (dados) e baixa a pressão (§13).

### 12.2 Comportamento (portado do Outpost 7)

- **Caminho:** um campo de fluxo até a base. O muro tem custo pela vida, então o enxame acha o ponto fraco
  sozinho.
- **Bandos:** a horda vem em bandos com líder e flanco, não em fila.
- **Caçadores:** uma parte da horda vai atrás de prédios de fora do muro.
- **Pilha no muro:** quem encosta ganha vaga numa pilha que sobe; cheia, o trecho fica passável.
- **Túnel:** evento com aviso; abre uma saída dentro da base.
- **Voadores:** novo aqui. Vão em linha reta com desvio, sem o campo do chão. O zumbidor mira o que está no
  ar; o bombardeiro, os prédios.
- **O robô é alvo.** Novo aqui: os insetos perto dele o atacam, e o saltador dá o bote nele.

### 12.3 A isca

A isca de feromônio entra no campo de fluxo como um alvo a mais. O enxame vai até ela antes da base. Com ela,
o jogador monta uma zona de matança. Custa biomassa e dura uma horda.

## 13. Pressão, estágios e o teto da horda

O pedido do usuário: hordas cada vez maiores e mais fortes, **com um limite para o jogador ainda poder
vencer**. Três peças fazem isso:

1. **Estágio** (de 1 a 5). Sobe quando o jogador envia um relatório marco (§11). Cada estágio tem um **teto**
   de tamanho de horda e abre espécies novas. **Sem enviar marco, a horda não passa do teto.**
2. **Crescimento dentro do estágio.** A cada ciclo a horda cresce uns 15% até o teto do estágio.
3. **Pressão.** Cada prédio faz barulho (extrator, geotérmico e fábricas mais). O barulho total e os ninhos
   vivos mudam o tamanho da horda entre −20% e +30% e decidem de que lado ela vem. Destruir ninhos baixa a
   pressão; eles voltam devagar, ciclos depois.

Números de partida (para o balanceador ajustar):

| Estágio | Horda inicial → teto | Entram |
|---|---|---|
| 1 | 80 → 600 | corredor, saltador; zumbidor no fim |
| 2 | → 1.500 | couraçado, cuspidor |
| 3 | → 3.500 | escavador, bombardeiro, matriz rara |
| 4 | → 7.000 | elites mais comuns; colosso de tempos em tempos |
| 5 (final) | horda final: 15.000 em 10 min | todos, em levas |

- Depois do teto, a horda muda a **mistura** (mais elites), não o tamanho.
- **Vivos ao mesmo tempo:** 12 mil no PC (ajustável por preset). O resto espera numa fila fora da vista e
  entra conforme os outros morrem. A horda final de 15 mil vem em levas por isso.

## 14. O mapa

- **Feito à mão**, como o Fagulha, com os lugares postos um a um. O relevo vai para o Terrain3D (§14.1).
- **Uns 2 km de lado.** Menor que a ilha de 3 km do Fagulha, porque a horda precisa atravessá-lo e o robô
  precisa voltar a tempo no aviso.
- **Em anéis a partir do pouso.** Perto é calmo e pobre. Longe estão as jazidas ricas, as fissuras
  geotérmicas, os ninhos e as sondas antigas. No fundo, a colmeia.
- **Lugares e paisagens (rascunho):** a planície do pouso (rocha ocre e poeira), a mata de fungos que brilham
  de noite, o pântano ácido, o cemitério de colossos (ossadas antigas, como os gigantes do Fagulha), os
  destroços das seis sondas e a colmeia.
- **Clima:** a chuva esfria o motor; tempestade de esporos tira a vista e o radar por um tempo.

### 14.1 Terrain3D

Decisão do usuário (2026-12-02): experimentar o Terrain3D desta vez, se trouxer vantagem e facilitar.

No Fagulha (§77 de lá) o Terrain3D empatou em desempenho e perdeu na aparência, e os custos eram reescrever o
shader do chão e levar uma extensão compilada em todas as builds. **Aqui esses dois custos quase somem:**
- o projeto é novo, então não há shader de chão para reescrever: o visual nasce no Terrain3D;
- o jogo já vai levar uma extensão compilada (o enxame, §20.2), então o caminho das builds com bibliotecas por
  sistema já tem que existir.

**O que ele traz:** chão com detalhe de 1 a 2 m no mapa todo, níveis de detalhe e colisão prontos, e esculpir
e pintar no editor. O relevo de partida pode sair de script, como no Fagulha, e entrar no Terrain3D como mapa
de alturas; o editor fica para os retoques.

**Com o enxame:** a simulação não lê o Terrain3D a cada tick. Ela recebe uma vez uma grade de alturas
amostrada dele (no Fagulha, amostrar a ilha a cada 2 m levou 0,6 s) e a refaz só se o chão mudar.

**Na Etapa 0** o chão de teste já é um Terrain3D pequeno, com morros. Se ele atrapalhar (build, colisão,
desempenho no PC), o relevo volta a ser por script e a decisão é registrada aqui.

O addon está em `bibliotecas/terrain3d/Terrain3D_v1.1.0-stable.zip` (MIT, Godot 4.5 a 4.8).

## 15. Começo, meio e fim da partida

- **Começo.** O pouso, curto e jogado: o módulo desce, a sonda sai, o drone acorda. Os comandos se ensinam
  como na simulação do Fagulha, mas no próprio mapa, durante a primeira calma, que é longa.
- **Meio.** Ciclos, relatórios, estágios, expansão para os anéis de fora, ninhos.
- **Fim.** Com o último marco, a antena maior pode ser erguida. Carregar a transmissão final leva 10 min, sob a
  horda final. Ao terminar, o jogador escolhe o conteúdo (§4).
- **Depois do fim:** modo sem fim no mesmo mapa, com o estágio 5 e o teto subindo devagar, e um placar de
  ciclos vencidos.
- **Duração alvo:** de 10 a 15 h até o final, perto de 40 hordas.

## 16. Morte, derrota e saves

Decisão do usuário (2026-12-02): reconstruir o robô custa metal, e sem metal a partida acaba.

- **O robô morre:** o módulo reconstrói o corpo em 15 s e cobra metal. As armas e as melhorias ficam (estão na
  cópia). A armadura que ele vestia fica caída onde estava.
- **Sem metal para reconstruir:** a partida acaba, como quando o módulo cai. O corpo não volta.
- **O módulo cai:** a partida acaba.
- **A reserva.** Como gastar o metal todo pode acabar a partida na próxima morte, a interface marca no contador
  de metal o custo de uma reconstrução. Construir algo que deixa o metal abaixo da marca pede confirmação
  (proposta; testar na Etapa 1).
- **O custo** começa baixo e sobe um pouco por estágio; a linha "Cópia" do cilindro (§6.3) o baixa.
- **Depois da derrota:** volta-se ao save automático do começo da última calma.
- **Saves:** um automático no começo de cada calma, mais o manual fora da horda. A pasta e o formato são os
  do Fagulha (`guardado.gd`).

## 17. Controles

Proposta. Tudo o que o Fagulha já faz fica no mesmo botão (`fagulha/scripts/controles.gd`). Lá as quatro
setas já têm uso: esquerda senta, baixo marca, cima acende a luz, direita liga o escâner. Aqui:
- **sentar sai** (não combina com o jogo);
- **a luz acende sozinha** no escuro;
- as duas setas que sobram viram as ordens rápidas;
- **a visão do drone vai para o touchpad**, e o mapa passa a ser essa mesma visão, afastada.

| Ação | DualSense | Teclado e mouse |
|---|---|---|
| Andar / correr | analógico esquerdo (até o fim corre) | WASD; Shift |
| Pular; segurar liga o voo | X | Espaço |
| Esquiva; sacudir o saltador | O | C |
| Mirar / atirar | L2 / R2 | botão direito / esquerdo |
| Roda de armas / granada / espada | L1 / R1 / quadrado | R / G / X |
| Entrar (cilindro, armadura, prédio) | triângulo no chão | E |
| Mergulho com impacto | triângulo no ar | V |
| Escâner | seta para a direita | T |
| Marcar ponto; com tropa perto, "ataquem aqui" | seta para baixo | Q |
| **Ordem rápida:** seguir / segurar aqui | seta para cima / para a esquerda | 1 / 2 |
| **Visão do drone** (construir, ordens, mapa) | touchpad (e Create) | M (era B; §26.2) |
| Pausa | Options | Esc |

**Na visão do drone:** analógico esquerdo move, direito gira e aproxima, L1/R1 trocam o grupo de prédios, X
põe, O cancela, triângulo gira o prédio, quadrado desmonta.

## 18. Interface

- **Sempre na tela:** vida e blindagem; calor; arma e munição; recursos no alto; o relógio do ciclo com a
  direção da próxima horda.
- **No aviso:** a seta da horda na bússola (a bússola do Fagulha), os coletores que ainda estão fora e a
  distância deles do portão.
- **Na horda:** quantos insetos faltam, a vida do módulo, e avisos por figura (como na Fundição do Fagulha):
  "túnel ao norte", "muro caindo a leste".
- **Visão do drone:** a grade, a rede de energia, os custos e as tropas com a ordem de cada uma.
- Letra grande e figuras, como nos menus revistos do Fagulha (§133 de lá).

## 19. Arte e som

### 19.1 Visual

- **Mesma família do Fagulha** (pintado, luz em faixas, névoa), com outra paleta: mais dura e mais fria, céu
  baço, poeira ocre de dia; de noite, a mata de fungos brilha e a base vira uma ilha de luz.
- **A base é limpa e humana**, o planeta não. Peças do Modular SciFi MegaKit e do Sci-Fi Essentials Kit
  (licença Quaternius Standard: repositório privado, como o Fagulha), do Factory Kit do Kenney (CC0) e da
  KayKit Space Base Bits (CC0).
- **Insetos:** nossos, feitos no Blender pelo caminho do artista do Fagulha (ficha, folha de silhuetas,
  bloco, forma, pintura). Para os testes das Etapas 0 e 1, provisórios: a aranha e a vespa do Easy Animated
  Enemy Pack (CC0) e os aliens do MegaKit.

### 19.2 Som

A sirene, o zumbido da massa chegando (cresce com o número de insetos perto), o estalo de casco partido, o
alarme da armadura antes da ejeção. O jeito de gerar e gravar sons é o do Fagulha (`tools/gerar_sons.py`,
créditos em `CREDITOS.md`).

### 19.3 O tom

Decisão do usuário (2026-12-02): "não precisa de exagero, só não quero um jogo infantil".

- **Peso, não gore.** O inseto acertado reage, o casco racha, ele tomba e solta fluido. A carcaça fica no
  chão até o rescaldo. Sem desmembramento em detalhe nem close gratuito.
- **Perda de verdade.** O coletor pego some debaixo dos insetos, com o som e o sinal dele apagando no rádio. A
  câmera não se demora.
- **O robô se estraga à vista:** blindagem marcada de ácido, faíscas e peças soltando antes de cair.
- Não há gente no planeta, então não há violência contra pessoas.
- **Sem cara de jogo infantil:** paleta séria, interface sóbria, sem bichos fofos, sem piada; a história é
  seca e ambígua (§4).

## 20. Tecnologia

### 20.1 Por que o enxame vai para C++

O Outpost 7 mediu (§A.0 de lá): o mesmo algoritmo de enxame em GDScript ficou **20 a 30 vezes mais lento**
que em JavaScript. Lá, 20 mil insetos custavam 2 ms por tick em JS. Em GDScript isso não cabe. O resto do jogo
(robô, prédios, interface, tropa) é pouco e fica em GDScript, aproveitando o Fagulha.

### 20.2 A simulação (GDExtension em C++)

- Uma classe `Enxame` exposta à Godot, com os dados em arrays contínuos (posição, velocidade, espécie, vida,
  estado, fase), sem um objeto por inseto.
- Tick fixo de 20 por segundo, numa thread própria. A tela interpola entre ticks.
- **Campo de fluxo** sobre uma grade do mapa (de partida, 4 m por célula: 500 × 500), refeito só quando um muro
  cai ou sobe, fatiado entre ticks se pesar.
- **Hash espacial** de 1 m para separar os vizinhos, com teto de vizinhos por inseto.
- **Altura do chão** lida de um mapa de alturas passado pela Godot uma vez.
- **Determinístico** (sem acaso fora do gerador próprio), para o balanceador e os testes.
- Porta direto do `posto-avancado/src/sim/`: `swarm.ts` (1.375 linhas), `path.ts`, `hash.ts`, `panic.ts`,
  `rng.ts` e os números de `config.ts`.

### 20.3 O desenho

- **A massa:** um `MultiMesh` por espécie e por nível de detalhe. O C++ escreve o buffer direto no
  `RenderingServer`. As patas e as asas mexem no vertex shader (como no `bugMesh.ts` do Outpost 7). Sombra de
  mancha embaixo, sem mapa de sombra.
- **Os de perto:** os 30 a 60 insetos mais perto da câmera viram cenas completas, com esqueleto, animação de
  ataque e uma morte com peso (§19.3). Quando se afastam, voltam para a massa. É a camada que dá peso à luta.
- **Carcaças:** um lote à parte que desbota devagar, até o coletor levar ou o tempo acabar.

### 20.4 Como o resto conversa com o enxame

| Chamada | Quem usa |
|---|---|
| `raio(origem, direção, alcance)` → inseto acertado | tiros do robô, das torres e da tropa |
| `area(centro, raio, dano)` | granada, canhão, morteiro, mina, estouro |
| `cone(origem, direção, ângulo, alcance, dano)` | lança-chamas |
| `perto(ponto, raio)` → lista | arco elétrico, espada, mira da tropa, camada de perto |
| `eventos()` → mordidas, mortes, túneis, pilhas | dano no robô e nos prédios, sons, avisos |
| `muro(célula, vida)`, `alvo(ponto, peso)` | prédios, muros e a isca mudam o campo |

As torres miram dentro do próprio C++ (hitscan, como no Outpost 7); o GDScript só desenha o tiro.

### 20.5 Orçamento

| Coisa | Alvo |
|---|---|
| Vivos ao mesmo tempo | 12 mil no PC (preset baixo: 5 mil) |
| Quadros | 60 fps em 1080p no PC do usuário, com a horda cheia |
| Simulação | até 4 ms por tick na thread do enxame |
| Mac M4 (desenvolvimento) | jogável; números medidos e anotados, sem meta |

A Etapa 0 mede tudo isso antes de qualquer outra coisa.

### 20.6 Testes e balanceador

- Baterias sem janela como as do Fagulha (`-- --teste`).
- **Balanceador:** o enxame em C++ roda sem janela com bases montadas por bots e um "robô médio" (um atirador
  com o dano e a mobilidade de um jogador comum). Mede em que ciclo cada bot cai, como o `npm run balance` do
  Outpost 7. Meta de partida: o bot médio chega ao estágio 4; o bot que só constrói sem lutar cai no 3.

### 20.7 Builds

- A GDExtension é compilada uma vez por sistema: Linux x86_64, Windows x86_64 e Mac universal. No Mac sai
  local; Linux e Windows pelo GitHub Actions (ou na própria máquina Bazzite, num contêiner).
- O resto segue o caminho do Fagulha: `export_presets.cfg`, `CREDITOS.md` junto da build, atualização pelo
  próprio jogo com pacote `.pck` assinado (§171 de lá). A GDExtension não vai no `.pck`: mudou o C++, é
  build inteira.

### 20.8 Repositório

Público no GitHub, como o Fagulha (decisão do usuário, 2026-12-02: privado só se não houver saída).

- Não há impedimento de licença. Os pacotes "Standard" da Quaternius (Modular SciFi MegaKit, Sci-Fi Essentials
  Kit) trazem no `License_Standard.txt` a licença CC0 1.0, e o Fagulha já é público com eles. A nota antiga do
  `bibliotecas/INDICE.md` que pedia repositório privado não vale para esses pacotes.
- Falta conferir: a licença do `Mech_00` (itch.io), antes de ele entrar na Etapa 4.
- Criar o repositório no GitHub é um passo do usuário (ou com a autorização dele), quando a Etapa 0 precisar
  das builds de Linux e Windows.

## 21. O que vem do Fagulha e do Outpost 7

| De lá | Para cá | Trabalho |
|---|---|---|
| `fagulha/scripts/armadura.gd` (1.500 linhas) | o robô: movimento, voo, calor | troca `ilha.altura()` pelo mapa novo; depende de `Ajustes`, `Melhorias` e `Arsenal`, que vêm juntos |
| `armadura_visual.gd`, `corpo.gd`, `tools/vale/robo_pecas.py` | o corpo do robô e as peças | quase direto |
| `camera_voo.gd` | a câmera | direto |
| `controles.gd`, `botoes.gd`, `texto_botoes.gd`, `vibra.gd` | DualSense, figuras dos botões, vibração | direto |
| `scripts/vale/tiro.gd`, `arsenal.gd` | armas, roda, granadas, mísseis | o tiro passa a perguntar ao `Enxame` (§20.4) |
| `scripts/vale/interior_cilindro.gd` | o cilindro de montagem | troca a única ligação com a `Oficina` |
| `pausa.gd`, `ajustes.gd`, `qualidade.gd`, `modo_tela.gd`, `carregando.gd`, `guardado.gd`, `som.gd`, `sons.gd`, `atualizacao.gd` | menus, ajustes, saves, som, atualização | direto ou quase |
| `hud.gd` | a interface | reescrever (está presa à Fundição, às rotas e aos acampamentos); aproveitar a bússola e os avisos por figura |
| `.claude/agents/` (game designer, level designer, artista 3D) | a equipe | copiar e trocar o jogo, a pasta e as seções |
| `posto-avancado/src/sim/swarm.ts`, `path.ts`, `hash.ts`, `panic.ts`, `rng.ts`, `config.ts` | o enxame em C++ | porte |
| `posto-avancado/src/render/bugMesh.ts` | patas no shader | referência |
| a ideia do `npm run balance` | o balanceador | refazer na Godot |

## 22. Etapas

Cada etapa termina com o usuário jogando no PC e aprovando.

| # | Etapa | Pronto quando |
|---|---|---|
| 0 | **Teste técnico.** Projeto novo com o robô, a câmera, os controles e o tiro do Fagulha num chão plano. `Enxame` em C++ com 10 a 20 mil corredores indo até um ponto, desenhados em `MultiMesh`. O robô atira e eles morrem. | Medido no Mac e no PC (fps, ms do tick, vivos). Se o PC não segurar 10 mil a 60 fps, o plano muda para menos insetos e maiores antes de seguir |
| 1 | **Ciclo mínimo.** Módulo, extrator, coletor, muro, portão, torre leve. Corredor, saltador e zumbidor. Calma → aviso → horda → rescaldo, derrota quando o módulo cai. Visão do drone simples. | Dá para jogar 5 ciclos seguidos e a tensão do aviso aparece |
| 2 | **Progresso.** Cilindro de montagem, os quatro recursos, dados e relatórios, estágios 1 e 2, couraçado e cuspidor, Forja e as armas da massa. | Uma partida de 2 h tem escolhas de verdade |
| 3 | **Tropa.** Fábrica de combate, os tipos de robô, as ordens. | A tropa ajuda sem pedir controle miúdo |
| 4 | **A primeira armadura.** Hangar, andador pesado, entrar, ejetar, sucata e conserto. | Vestir a armadura muda a luta |
| 4.1 | **As máquinas compradas** (§67.1, §68.4). O leve, o andador e o cerco deixam de vir prontos. O jogador compra nessa ordem: o leve primeiro, depois o andador (o médio) e por fim o cerco. A pesquisa destrava cada um, e o drone o constrói na vaga, com o guindaste. Uma de cada, bem mais cara que o conserto da sucata. **Feita na §71.** | Comprar a primeira máquina é uma escolha de verdade na partida |
| 5 | **O mapa inteiro.** Os anéis, postos avançados, ninhos, escavador, bombardeiro, matriz, estágios 3 e 4, as outras armaduras. As ideias do usuário da §35 entram aqui. Em seis passos (§72.2); **o 5.1, os anéis e o posto avançado, feito na §72; o 5.2, os caçadores, na §73; o 5.3, os rascunhos do estágio 3, nas §74 e §75 (ele escolheu G1, B1 e M1).** | O mapa pede expansão |
| 6 | **O fim.** Sondas antigas e a história, colosso, estágio 5, transmissão final, os dois finais, modo sem fim, balanceador. | Dá para zerar |
| 7 | **Acabamento.** Arte nossa dos insetos, som, tom adulto, desempenho, builds e créditos. | Versão 1.0 |

## 23. Riscos

| Risco | Como reduzir |
|---|---|
| O PC não segura a contagem | A Etapa 0 mede antes de tudo. Menos detalhe longe, teto de vivos por preset, horda total maior que os vivos |
| GDExtension complica as builds | Montar o caminho das três builds já na Etapa 0, com uma extensão mínima |
| Escopo: ação + base + tropa + armaduras + enxame | Etapas curtas, cada uma jogável. Tropa e armaduras só depois do ciclo mínimo estar bom |
| A luta de perto parecer "atirar em grama" | A camada de perto com esqueleto e morte em pedaços, o bote do saltador, o som da massa |
| O voo deixar tudo fácil | O zumbidor, o calor, a base que precisa do robô no chão |
| Construir em 3ª pessoa com controle ser chato | A visão do drone com grade, testada já na Etapa 1 |
| O teto da horda ser furado pelo modo sem fim | No sem fim o teto sobe devagar e o placar é de ciclos, não de vitória |
| O enxame parecer gosma | Bandos com flanco, variação de tamanho, cor, ritmo e fase (lição do Outpost 7) |

## 24. Em aberto

Respondidas em 2026-12-02 (agora na §2): o tom, o nome, a morte do robô, o tempo na visão do drone, o
Terrain3D e o repositório.

1. **A história** (§4). O rascunho tem três ideias, e cada uma pede um sim ou não:
   - a sonda é a sétima enviada; as seis anteriores pararam de transmitir, e os destroços delas pelo mapa
     contam como cada uma caiu;
   - o enxame é um organismo só, que reage à extração;
   - no final, o jogador escolhe o que transmite: "venham" ou "não venham".
2. **A ligação com o Fagulha** (§4): a sonda é o próprio robô do Fagulha, mandado para longe, ou só herda o
   nome e a ideia da fagulha que passa de um corpo para outro?

---

## 25. Etapa 0: o teste técnico (2026-12-02, falta o PC)

### 25.1 O enxame em C++

- **Onde fica:** `enxame/src/enxame.h` e `enxame/src/enxame.cpp` (classe `Enxame`), `enxame/SConstruct`,
  `bin/enxame.gdextension`. O godot-cpp é o da tag `godot-4.5-stable`, clonado em `enxame/godot-cpp` (fora do
  git; o `.gdignore` da pasta esconde o C++ da Godot). O SCons fica num `.venv` do projeto.
- **Compilar no Mac:**

  ```bash
  git clone --depth 1 --branch godot-4.5-stable https://github.com/godotengine/godot-cpp enxame/godot-cpp
  python3 -m venv .venv && .venv/bin/pip install scons==4.11.1
  cd enxame && ../.venv/bin/scons platform=macos arch=arm64 target=template_debug
  ```

  A primeira vez leva 1,5 min (o godot-cpp); depois, 3 s.
- **O que faz:** campo de fluxo de 8 vizinhos até os alvos (a ladeira custa mais, célula bloqueada não entra),
  hash espacial de 1,5 m, separação com teto de 12 vizinhos, perseguição do robô a até 22 m, mordida no robô
  (só se ele estiver a menos de 1,5 m do chão; o raio dele vem de `definir_raio_robo`) e no alvo, fila de
  saída, carcaças num anel e o desenho direto nos MultiMesh, interpolado entre os passos.
- **Fila, não tapete.** Quem encosta em outro perde a parte da velocidade que vai contra ele: para e escorrega
  de lado. Antes disso, o de trás seguia a toda contra o da frente, a separação só desfazia metade, e a massa
  em volta do robô virava um tapete de dois ou três insetos por lugar (um estouro de 3 m matava 308; agora,
  uns 150).
- **O corredor tem 0,6 m** (`especies_[0]`: raio 0,3, escala 0,5). A malha de perto tem 514 triângulos e a de
  longe, 156; a troca é a 16 m da câmera, com no máximo 1.000 de perto (só esses têm sombra).
- **Threads:** o movimento roda em 16 lotes no `WorkerThreadPool` da Godot. Cada inseto lê os vizinhos na
  posição do passo anterior e só escreve a própria vaga, então os lotes não se pisam. O acaso dentro do
  movimento vem de um ruído sem estado (inseto e número do passo), e o resultado é o mesmo a cada rodada: o
  teste deu os mesmos acertos e mortos com e sem threads.
- **Chamadas para o GDScript:** as da §20.4 (`segmento`, `area`, `cone`, `perto`), mais `primeiro` (o
  primeiro inseto no caminho, sem ferir, para a mira), `tirar_dano_robo`, `tirar_dano_alvo` e os números.
- **O tiro do robô** (`scripts/tiro.gd`) acha o enxame por `EnxameNo.atual`: a mira para no primeiro inseto
  da linha (contando a partir do robô, não da câmera); o projétil olha o trecho que andou a cada quadro e some
  no primeiro inseto (`segmento`, ou `primeiro` e um estouro nas armas de área); o estouro fere em volta
  (`area`), a espada em arco (`cone`), e a granada estoura ao passar rente a um inseto (`perto`).

### 25.2 Medidas no Mac (M4, sem janela)

`godot --headless --path . -s tools/bench_enxame.gd -- <n>`: n corredores saem de 8 pontos a 230 m, num chão
de 512 m com morros e um anel de muro com 4 vãos, e vão até o alvo no centro e até o robô; 70 s de jogo.

| Insetos | Atravessando o mapa | Amontoados no fim | Campo de fluxo (256 × 256) |
|---|---|---|---|
| 10 mil, sem threads | 1,5 ms por passo | 3,3 ms | 6,5 ms |
| 20 mil, sem threads | 4,7 ms (pico 27) | 7,0 ms | 6,5 ms |
| **12 mil, com threads** | **0,4 ms** | **0,9 ms (pico 1,5)** | 6,9 ms |
| **20 mil, com threads** | **0,8 ms** | **1,4 ms (pico 1,8)** | 6,8 ms |

(As linhas com threads são da segunda rodada, já com o corredor de 0,6 m e a fila.)

- A meta da §20.5 era até 4 ms por passo: com threads, 20 mil ficam em 1,4 ms no pior momento.
- 2.000 tiros de 60 m pela massa: 13 a 17 ms (7 a 9 µs cada). 200 estouros de 5 m: menos de 0,1 ms.
- **O campo de fluxo é o que pesa.** 7 ms para 256 × 256 células. O mapa de 2 km com células de 2 m teria
  1.000 × 1.000 e passaria de 100 ms. Antes da Etapa 5: célula de 4 m no campo (500 × 500), recálculo fora
  do passo (numa thread, trocando o campo pronto) e só quando um muro cair ou subir.

### 25.3 Em jogo, no Mac (M4, janela de 1600 × 900)

A cena de teste (`scenes/teste.tscn`, `scripts/teste.gd`) agora tem o chão no Terrain3D (512 m, montado em
0,4 s), o módulo falso no meio, o anel de muro, o enxame e hordas de 1.500 a cada 45 s (`HordaTeste`). O robô
nasce a 12 m do módulo olhando para fora. Na tela, os números do enxame; H solta a horda grande, J limpa, K
liga e desliga as automáticas.

`godot --path . --disable-vsync -- --medir --horda=<n>`: a horda inteira sai a 200 m na frente do robô, chega
em uns 30 s, cerca o robô e enche a base. Imprime a média de cada 5 s e fecha em 75 s com uma foto
(`tools/capturas/medir_<n>.png`).

| Insetos | Chegando (até 30 s) | Cercando o robô e enchendo a base |
|---|---|---|
| 10 mil | 75 fps (o teto da tela) | 75 fps; passo de 0,8 a 1,9 ms |
| 20 mil (perto a 28 m, até 1.500) | 75 fps | 55 a 58 fps |
| **20 mil (perto a 16 m, até 1.000)** | **75 fps** | **66 a 68 fps** (14,7 a 15,2 ms); passo de 2,7 a 3,6 ms |

- **O Mac prende o vsync na tela** (75 Hz), mesmo com `--disable-vsync`, e o Metal não mede o tempo da GPU:
  "75 fps" quer dizer "pelo menos 75". No PC, com Vulkan, as duas medidas valem.
- Em jogo o passo custa 2 a 3 vezes o do teste sem janela, porque o desenho disputa os núcleos com os lotes.
- **Pico de 100 a 120 ms aos 60 s**, nas duas primeiras rodadas: era o cochilo do robô parado (`Espera`, do
  Fagulha), não o enxame. Desligado na medição; no jogo, o robô mordido não deve cochilar.
- **A foto** (`godot --path . -- --foto`): 1.500 insetos a 20 m do robô, 8 tiros da pistola e um estouro de
  3 m. Os 8 tiros acertaram 8 insetos; o estouro matou uns 150.

### 25.4 Falta

- **O PC** (Ryzen 5 5500, RTX 3060 Ti, Bazzite), adiado. O repositório público
  (github.com/welingtonfidelis/fagulha-relatorio-final) foi criado em 2026-12-02, mas as builds ficam para
  quando o jogo estiver mais jogável: o `.github/workflows/builds.yml` só roda pelo botão "Run workflow" da aba
  Actions. Com a build do Linux em mãos: `./RelatorioFinal.x86_64 --disable-vsync -- --medir --horda=10000` e
  depois com 20000. Até lá, o risco da §23 ("o PC não segura a contagem") fica aberto: se 10 mil não
  passarem de 60 fps no PC, o plano muda (§22).
- Escolher se o robô fica com 1,2 m (os insetos da §12.1 já foram medidos contra ele) ou cresce para 2,6 m,
  o que pede uma passada no `ArmaduraVisual` e no `MelhoriasVisual`.

---

## 26. Etapa 1: o ciclo mínimo (2026-12-02, falta jogar no PC)

O jogo agora abre na partida (`scenes/jogo.tscn`, `scripts/jogo/`). A cena de teste da Etapa 0 continua
lá: `godot --path . -- --teste` (e as outras opções da §25) passa para ela.

### 26.1 O que tem

- **O ciclo** (`partida.gd`): calma (10 min na primeira, 7 nas outras), aviso (60 s), horda, e o rescaldo,
  que são os 25 s do começo da calma seguinte, com o resumo no alto da tela. A horda sai de um lado sorteado
  na sirene, a 210 m do módulo, em 3 bandos num leque de uns 50°, 5 s um do outro. Ela acaba quando o último
  inseto morre. Passados 4 min, quem sobrou recua para a borda e some.
- **O aviso** é onde a tensão aparece. A sirene toca no começo e de novo nos últimos 40%. No alto da tela
  aparecem "SIRENE · HORDA EM 0:42" pulsando e o lado da horda, com o número de insetos. A borda da tela
  pisca laranja, e uma seta na roda em volta da mira aponta para onde a horda vem. Os coletores que estavam
  fora voltam.
- **O tamanho da horda** segue a §13: 80 insetos na primeira, mais 15% por ciclo, com teto de 600. O
  saltador entra no 2º ciclo (8% da horda, mais 3% por ciclo, até 25%). O zumbidor entra no 4º (6%, mais 2%,
  até 15%).
- **Os prédios** (`predio.gd`, `num.gd`) são feitos de formas simples, montadas por código:

  | Prédio | Metal | Vida | Tamanho | Obra |
  |---|---|---|---|---|
  | Módulo | — | 2.500 | 8 × 8 m | — |
  | Muro | 3 por célula | 400 | 2 × 2 m | 1,2 s |
  | Portão | 15 | 300 | 6 × 2 m (gira) | 5 s |
  | Torre leve | 45 | 250 | 2 × 2 m | 8 s |
  | Extrator | 60 | 300 | 2 × 2 m, em cima da jazida | 10 s |

  - A torre dá 3 tiros por segundo, de 0,55 cada (dois tiros matam um corredor), com 22 m de alcance. Na
    primeira versão eram 6 tiros por segundo e 26 m: quatro torres limpavam a horda antes de ela encostar no
    muro.
  - O extrator tira 0,5 de metal por segundo da jazida e guarda até 60. São 10 jazidas, mais pobres perto do
    módulo e mais ricas longe: 3 de 400, 4 de 900 e 3 de 2.000.
  - Desmontar um prédio devolve metade do custo. Consertar custa 0,02 de metal por ponto de vida.
- **O drone construtor** voa até cada obra da fila e monta com um feixe. O prédio sobe como um holograma
  enquanto a obra anda.
- **Os coletores** (`coletor.gd`):
  - Custam 40 de metal e o módulo imprime cada um em 8 s. O limite é 12, e a partida começa com 2.
  - Saem pela porta do módulo e vão ao extrator com mais metal esperando, pela grade (A\*). Passam pelos
    portões, não pelo muro.
  - Carregam 15 de metal e têm 12 de vida.
  - Na sirene, voltam. Na visão do drone, a tecla C troca para "a aposta": eles trabalham até a horda sair.
- **O robô** tem 120 de vida e volta a ganhar 6 por segundo depois de 5 s sem mordida. Sem vida, cai. O
  módulo imprime um corpo novo em 15 s por 50 de metal, e ele sai pela porta. Sem 50 de metal, a partida acaba.
- **A derrota.** A partida acaba quando o módulo cai, ou quando o robô cai e não há metal para um corpo
  novo. Aparece a tela "SINAL PERDIDO", e X (ou Espaço) volta ao começo da última calma. O começo de cada
  calma é guardado na memória: os prédios com a vida, o metal, os coletores, o estoque das jazidas e o
  sorteio dos lados.
- **A visão do drone** (`vista_drone.gd`):
  - Abre com Create ou touchpad no controle e M no teclado.
  - O tempo corre a 25% e o robô fica parado.
  - A câmera fica no alto: o analógico ou WASD move, Q/E ou o analógico direito gira, e a roda do mouse
    aproxima.
  - A grade é a de 2 m do enxame. O fantasma do prédio fica verde ou vermelho, com o custo e o motivo.
  - O muro vai em linha: um clique no começo e outro no fim, e a linha continua do último ponto. Uma linha
    tem até 40 células.
  - Gastar abaixo de 50 de metal (o preço de um corpo novo) pede um segundo aperto (a reserva da §16).
  - R gira o prédio e X desmonta. F conserta tudo, H chama a horda agora e C troca a aposta dos coletores.
  - Uma barra mostra a vida dos prédios feridos e das obras, e cada jazida mostra o metal que resta.
- **O enxame** (`enxame/src/`, §25) ganhou o que a Etapa 1 pede:
  - **As três espécies.** O saltador e o zumbidor têm malha e cores próprias, e as asas batem no shader.
  - **Estruturas que se mordem.** O muro, o portão, os prédios e o módulo têm vida no C++. Até 3 insetos
    mordem cada célula; os de trás empurram. Uma célula sem vida cai.
  - **O campo de fluxo** cobra pela vida da estrutura, então a horda acha o trecho mais fraco sozinha. Com
    um portão de 300 de vida e muro de 400, ela vai no portão.
  - **O saltador** dá o bote a até 6 m e gruda no robô (até 6 grudados). A esquiva ou a manobra do voo o
    sacode, e a tela avisa "N grudados · O sacode". Ele pula o muro quando 5 empurram o mesmo trecho.
  - **O zumbidor** voa a 2,4 m, caça a até 120 m e prefere quem está no ar.
  - **Até 32 presas.** O robô e os coletores que estão fora.

### 26.2 O que mudou em relação ao doc

- **Os coletores fogem de verdade** em vez de passar pela rolagem de pânico do Outpost 7 (§9.1). Fora do
  muro, eles são presas do enxame: os insetos vão neles, e eles não correm mais que um corredor (4,5 m/s,
  3,8 carregados). A aposta continua: ficar fora rende mais e pode custar o coletor.
- **O portão** é sempre estrutura para o enxame: aberto ou fechado, os insetos não passam por ele, só o
  mordem. Ele abre para os coletores.
- **Ficaram para depois:**
  - a energia (postes, painéis);
  - o save em disco: a volta da derrota fica na memória;
  - o recolher de carcaças no rescaldo;
  - os robôs de combate;
  - a pausa.
- **A visão do drone no teclado** é M, não B (§17): as imagens de botão do Kenney que vieram do Fagulha não
  têm o B. No controle ficaram o touchpad e o Create.
- **O robô continua com 1,2 m** (§25.4).
- **A tela da Etapa 1** (`hud_jogo.gd`):
  - no alto, a fase e o relógio, o metal (laranja abaixo da reserva) e os coletores;
  - em cima, à direita, a vida do módulo; embaixo, à esquerda, a vida do robô;
  - as notícias da base ("muro caiu, a 24 m, ao norte do módulo", "coletor C-3 pego") e o vermelho da
    mordida.

  O fps e o estado do robô passaram para o F3.
- **Sons novos**, sintetizados por `tools/sons_etapa1.py`: a sirene, o tiro da torre, a obra pronta e o sinal
  perdido.

### 26.3 A bateria

`godot --headless --path . -- --teste-jogo` (`teste_jogo.gd`) monta na hora uma base de 102 prédios:
- um anel de muro a 24 m do módulo, com o portão ao sul;
- quatro torres;
- extratores nas três jazidas de perto;
- dois coletores a mais.

Depois ela joga 5 ciclos sozinha, com as calmas e os avisos curtos (`--rapido`: 45/35 s e 20 s) e o tempo a
4×. O robô fica parado na porta e não atira; quem defende são as torres. No rescaldo, a bateria conserta tudo,
como o jogador faria.

| Ciclo | Horda | Mortos | Pior trecho do muro | Saltos do muro | Prédios caídos | Metal entregue (acumulado) |
|---|---|---|---|---|---|---|
| 1 | 80 corredores, do norte | 80 | 46% | 0 | 0 | 44 |
| 2 | 85 + 7 saltadores | 92 | 49% | 0 | 0 | 104 |
| 3 | 94 + 12 saltadores | 106 | 42% | 2 | 0 | 164 |
| 4 | 98 + 17 saltadores + 7 zumbidores | 122 | 38% | 7 | 0 | 224 |
| 5 | 105 + 24 saltadores + 11 zumbidores | 140 | 0% | 15 | 1 (um trecho de muro) | 284 |

- O módulo não levou mordida em nenhum ciclo. Cada horda durou 54 a 61 s, quase tudo andando os 210 m.
- A bateria também confere quatro coisas:
  - **O corpo novo:** o robô cai, sai pela porta com a vida cheia e custa 50 de metal.
  - **A visão do drone:** desacelera o tempo, para o robô e devolve os dois ao fechar.
  - **A derrota:** depois do 5º ciclo, 40 corredores soltos dentro do muro derrubam o módulo (a vida dele vai
    a 5). A partida acaba com "O módulo caiu.".
  - **A volta:** ela refaz o ciclo, o metal, os mesmos 102 prédios e o módulo, sem insetos vivos.
- No fim: `JOGO OK (5 ciclos em 557 s de jogo, 284 de metal entregue, 1062 tiros das torres)`.
- As baterias da Etapa 0 continuam passando: `ENXAME OK` (`tools/teste_enxame.gd`, agora com o muro, o bote,
  o zumbidor e o recuo) e `ROBO OK (58 pontos)`.
- **Fotos:** `godot --path . -- --foto-jogo` salva `tools/capturas/jogo_horda.png` (a horda 4 chegando ao
  portão sul, vista da porta do módulo) e `jogo_drone.png` (a visão do drone: a fila de insetos no portão e o
  fantasma de uma torre).

### 26.4 Falta

- **Jogar no PC e aprovar** (§22). Isso pede a primeira build, que só sai pelo botão "Run workflow" da aba
  Actions (§25.4). Com ela dá para medir também o enxame no PC.
- **Ajustar jogando**, porque os números de partida estão todos em `scripts/jogo/num.gd`:
  - a força da torre;
  - o tamanho das primeiras hordas (80 é pouco para uma base de quatro torres);
  - o ritmo do metal;
  - os 25% do tempo na visão do drone;
  - se o muro alto (3 m) esconde demais a horda do robô no chão.

## 27. Etapa 2: o progresso (2026-12-02, falta jogar no PC)

O usuário jogou a Etapa 1 e aprovou ("joguei, está ok. pode continuar"), sem o PC ainda. A Etapa 2 traz o que
a §22 pede: o cilindro de montagem, os quatro recursos, os dados e os relatórios, os estágios 1 e 2, o
couraçado e o cuspidor, e a Forja com as armas da massa. As escolhas de desenho desta etapa foram minhas, sem
pergunta. Estão na §27.2 para o usuário confirmar jogando. Os números estão todos em `scripts/jogo/num.gd`.

### 27.1 O que tem

- **Prédios novos** (visão do drone, de 1 a 0 no teclado ou Tab / Shift+Tab):

  | Prédio | Metal | Vida | Energia | Barulho | Pede pesquisa |
  |---|---|---|---|---|---|
  | Painel solar | 30 | 150 | +6 | — | não |
  | Poste | 10 | 120 | — (leva a rede 20 m) | — | não |
  | Antena | 80 | 250 | −4 | — | não |
  | Cilindro de montagem | 100 | 600 | −5 | — | não |
  | Gerador geotérmico | 120 | 400 | +30, só numa fissura | 4 | sim |
  | Digestor | 90 | 350 | −4 | 1 | sim |
  | Forja | 120 | 450 | −6 | 2 | sim |

  A torre passou a gastar 2 de energia e o extrator 3 (com 1 de barulho). O módulo rende 12.
- **A energia** (`base.gd`) é uma rede, sem bateria e sem noite:
  - O módulo cobre 44 m em volta e cada poste 20 m. A rede anda de poste em poste. Um prédio fora dela não
    liga, e a visão do drone mostra os anéis e escreve "fora da rede" em cima dele.
  - Quando se gasta mais do que se rende, tudo trabalha na fração (18 de 24 é tudo a 75%: a torre atira mais
    devagar, o extrator tira menos). Abaixo de 25%, os prédios param.
  - Há fissuras acesas no chão perto da base. O geotérmico só vai em cima de uma, e cada uma aceita um.
- **A biomassa:**
  - Cada inseto morto deixa uma carcaça no chão por 10 min. A do couraçado vale 3 e a do cuspidor 2.
  - Com um digestor com espaço no tanque e nenhum extrator pronto para esvaziar, os coletores saem para as
    carcaças a até 70 m do módulo e juntam até 12 por viagem.
  - O digestor tem um tanque de 80 e faz 0,5 de biomassa por segundo, na fração da rede.
- **Os dados:**
  - O escâner (seta para a direita ou T) solta uma onda até o alcance dos sensores (25 m no começo).
  - Rendem dados os 15 lugares do planeta (`planeta.gd`), entre 12 perto e 40 longe, 381 ao todo. São sondas
    antigas, ossadas, cristais, ninhos abandonados, pedras marcadas e poças de resina. Cada um tem uma coluna
    de luz até ser lido.
  - A primeira leitura de cada espécie, viva ou carcaça, vale 25.
  - Cada horda vencida dá 8 mais 2 por ciclo.
- **Os relatórios** (a antena, triângulo ou E perto dela):
  - Um relatório custa 30 dados, mais 15 a cada um enviado. Ele transmite por 20 s e dá 1 crédito.
  - Cada crédito abre um projeto. São 12:
    - 3 prédios: geotérmico, digestor e Forja;
    - as 6 linhas do cilindro;
    - 3 armas da Forja.
- **O marco 1** custa 120 dados e pede 3 espécies lidas e 4 relatórios. Ele transmite por 40 s. Ele sobe o planeta para
  o estágio 2:
  - a horda × 1,35, com teto de 1.500;
  - o couraçado e o cuspidor (a partir de 5% e 4% da horda, crescendo até 12% e 10%).
  - O jogador escolhe quando mandar. O alto da tela mostra o estágio e o tamanho da próxima horda.
- **A pressão** (§13): cada prédio pronto soma o seu barulho, e a horda fica entre 0,85 e 1,3 do tamanho
  (0,85 mais 0,05 por ponto de barulho). O lado da horda puxa para onde o barulho está, com chance de
  0,08 por ponto, até 70%.
- **O cilindro de montagem** (`terminal.gd`, `montagem.gd`, `interior_cilindro.gd`):
  - O robô entra no berço e a câmera vai para dentro do tubo. A tela fica à direita.
  - Instalando, as peças se afastam e os braços do teto soldam por 2,6 s de verdade.
  - São 6 linhas de 3 níveis. Cada linha pede o projeto dela. Os níveis custam 60 de metal, depois 120 + 20
    de biomassa, depois 200 + 50:

    | Linha | Níveis |
    |---|---|
    | Chassi | vida 145 / 170 / 200 e blindagem 25 / 50 / 80 (vida 120 no começo) |
    | Motor | as peças do Fagulha: bocais (arrancada), molas (pulo), asas (planar) |
    | Dissipador | radiador de aletas (voa mais), células (esfria mais depressa no chão), radiador duplo |
    | Encaixes | armas na roda: 2 → 3 → 4 → 6 |
    | Sensores | escâner a 40 m; 60 m e a bússola dos lugares; 90 m e leitura fina (+25% de dados) |
    | Cópia | corpo novo: 50 de metal e 15 s → 40/12 → 30/9 → 20/7 |

  - A blindagem segura o dano antes da vida e volta a 10 por segundo depois de 8 s sem dano.
  - O tubo sobe acima do chão desigual: o piso de dentro fica sempre acima do terreno.
- **A Forja:**
  - Ela fabrica as armas do Fagulha: duplo, precisão, canhão e mísseis. Também fabrica as três da massa, que
    pedem projeto:

    | Arma | Custo (metal + biomassa) | O que faz |
    |---|---|---|
    | Lança-chamas | 80 + 15 | segure: cone de fogo de 9 m |
    | Arco elétrico | 90 + 20 | o raio pula de inseto em inseto, até 6, 6 m por salto |
    | Morteiro de ombro | 100 + 25 | estouro de 9 m de raio, lento, até 70 m; gasta morteiros |

  - Ela fabrica a munição em levas: granadas (3), mísseis (8) e morteiros (6).
  - Uma arma nova vai direto para a roda se houver encaixe livre; se não houver, fica guardada. A tela da
    Forja tira e põe armas na roda.
  - A partida começa com a pistola e a rajada na roda (2 encaixes), 3 granadas e a espada.
- **Os insetos do estágio 2** (`enxame/src/`):
  - **O couraçado** (1,6 m, 3× a vida de um corredor, lento):
    - leva só 25% do dano pela frente e 150% por trás;
    - a mordida dele vale 3× numa estrutura: abre brecha no muro.
  - **O cuspidor** (1,2 m):
    - para a 8 m da presa e cospe ácido em arco, a cada 2,4 s;
    - o ácido dá 5 de dano na presa, inclusive no ar, e 30 em cada estrutura no respingo;
    - no robô, o ácido come a blindagem em dobro.
- **Os terminais** (antena, cilindro e Forja) seguem a visão do drone: o mundo corre a 25%, o robô fica
  parado e ainda pode ser mordido. A tela da partida some enquanto o terminal está aberto.
- **A tela da partida** ganhou:
  - biomassa, dados e créditos;
  - a rede ("ENERGIA 18/24 · tudo a 75%");
  - a blindagem;
  - a transmissão da antena;
  - a bússola dos lugares;
  - o convite "usar" perto de um prédio.
- **A volta da derrota** guarda também os dados, a biomassa, a pesquisa, o estágio, as linhas do cilindro, o
  arsenal e os lugares lidos.
- **Sons novos**, sintetizados por `tools/sons_etapa2.py`: o ácido, a chama, o arco, o morteiro, o escâner e
  a leitura, a transmissão, a Forja e a solda do cilindro.

### 27.2 As escolhas (para o usuário confirmar jogando)

1. **A energia é só rede, sem bateria e sem noite.** A bateria da §10 só faz sentido com a noite, que ainda
   não existe. Faltar energia deixa tudo mais lento antes de parar, em vez de desligar prédio por prioridade.
2. **O geotérmico só vai em fissura e faz barulho.** É a energia barata que puxa a horda.
3. **Os coletores fazem as duas coisas**, metal e carcaça, em vez de um robô novo. Eles preferem o metal.
4. **Os dados vêm de três fontes:** lugares, espécies e hordas. Não há amostra de ninho, porque os ninhos são
   da Etapa 5.
5. **Um relatório, um crédito.** O jogador escolhe o projeto. Numa partida de 2 h, lendo o mapa todo, os dados
   dão uns 7 ou 8 relatórios além do marco. Com 12 projetos, não dá para abrir tudo: essa é a escolha de verdade que a §22 pede.
6. **O marco é separado dos relatórios** e tem requisitos. Ele pode esperar à vontade: sem marco, a horda fica
   no teto de 600.
7. **O barulho mexe pouco** (−15% a +30%) e puxa o lado da horda. Assim a base calada é mais fácil e mais
   pobre.
8. **A blindagem volta sozinha**, e o ácido a come em dobro. O cuspidor é a resposta à blindagem.
9. **Os sensores ganharam a bússola**, em vez do radar pessoal e da trava dos mísseis da §6.3.
10. **O dissipador mexe só no voo.** O calor das armas fica como está.
11. **O encaixe de ombro** da §6.3 não existe à parte. O morteiro é uma arma da roda, com munição própria.

### 27.3 Erros que as fotos acharam

As baterias passavam, mas as fotos mostraram três erros:
- **O interior do cilindro na origem do mapa.** `InteriorCilindro.montar` espera um transform global, e o
  prédio passava o local. O berço, o piso e a câmera estavam errados do mesmo jeito, então nada se queixava.
  Agora a bateria confere a posição do interior e a altura do piso sobre o terreno.
- **A câmera do cilindro** ficava pendurada no interior, que é refeito quando o prédio volta da derrota. Isso
  dava um RID vazando na saída e um travamento esperando para acontecer. Agora ela sai do interior quando o
  robô sai.
- **O lança-chamas e o arco** não se viam direito: um borrão branco e uns tracinhos. A chama agora usa a
  textura de fogo do Kenney com cor forte. O raio é feito de barras que piscam três vezes em ziguezague, com
  uma luz.

### 27.4 A bateria

`godot --headless --path . -- --teste-etapa2` (`teste_etapa2.gd`, uns 90 s) passa por tudo na ordem de uma
partida e termina com `ETAPA2 OK`:

| Parte | O que confere | Saiu |
|---|---|---|
| Energia | rede, fração, fora da rede, o poste liga, sem poste a torre não atira | 18/15; a torre longe deu 6 tiros com o poste |
| Escâner | lugar lido uma vez, o farol apaga, espécies | sonda 12; 3 espécies 75 |
| Antena | relatórios pelo terminal, créditos, projetos | 4 relatórios, 8 projetos, 177 dados |
| Geotérmico | só em fissura, uma por fissura | energia 48/15, barulho 4 (pressão 1,05) |
| Digestor | os coletores buscam carcaças, o tanque, a biomassa | 30 carcaças, 1 viagem, 12 entregues |
| Cilindro | o interior no lugar, o piso acima do chão, a instalação, os encaixes | piso a 0,89 m, chão a 0; vida 145, blindagem 25; 3 encaixes |
| Forja | fabricar, roda cheia, tirar e pôr, munição | roda pistola + lança-chamas + arco; 12 morteiros |
| Armas | as três da massa contra insetos de verdade | chamas 11 mortos; arco 6 tocados; morteiro 20 mortos |
| Ácido | a blindagem come em dobro, o resto passa; 6 cuspidores vivos | blindagem 15/25, vida 145 |
| Estágio 2 | o marco, a mistura, o tamanho da horda | horda de 130 (pressão 1,20) com couraçados e cuspidores |
| Volta | perder e tentar de novo refaz tudo | chassi 1, 11 morteiros, 11 prédios, estágio 2 |

- As outras baterias continuam passando:
  - `ENXAME OK`;
  - `ROBO OK (58 pontos)`;
  - `JOGO OK (5 ciclos em 564 s de jogo, 284 de metal entregue, 1062 tiros das torres)`.
- A base da bateria de 5 ciclos ganhou dois painéis, porque com a energia nova as quatro torres e os três
  extratores passam do que o módulo rende.
- **Fotos:** `godot --path . -- --foto-etapa2` salva 10 fotos em `tools/capturas/`:
  - `etapa2_drone.png`: a visão do drone com os anéis da rede;
  - `etapa2_escaner.png`: a onda;
  - `etapa2_antena.png`: o terminal da antena;
  - `etapa2_cilindro.png`: o robô no berço;
  - `etapa2_cilindro_instalando.png`: as peças afastadas;
  - `etapa2_forja.png`;
  - `etapa2_chamas.png`, `etapa2_arco.png` e `etapa2_morteiro.png`;
  - `etapa2_estagio2.png`: couraçados e cuspidores.

### 27.5 Falta

- **Jogar no PC e aprovar** (§22). Isso pede a primeira build, que o usuário pediu para deixar para quando o
  jogo estiver mais jogável. O "pronto quando" desta etapa ("uma partida de 2 h tem escolhas de verdade") só se
  confere jogando: nenhuma bateria joga 2 h nem escolhe projetos como uma pessoa.
- **Confirmar as escolhas da §27.2.**
- **Ajustar jogando:**
  - o preço dos relatórios;
  - o tamanho do marco;
  - a força do couraçado e do cuspidor;
  - o ritmo da biomassa;
  - os custos do cilindro e da Forja.
- **Os mísseis só travam em máquinas,** não em insetos, como no Fagulha.
- **Ficou para depois:**
  - a noite e a bateria;
  - a isca de feromônio e a blindagem de quitina (§10);
  - o conserto de armadura (Etapa 4);
  - a história dos lugares e do marco (§24).

## 28. A horda nova: poucos e fortes (2026-12-03, falta jogar)

O usuário jogou a Etapa 2 no Mac e pediu três mudanças:

1. "esta desbalanceado, na primeira rodada conseguu colocar muitas torres e desbloquear upgrades."
2. Inimigos menos comuns ("estilo formiga e besouro"), mais perto dos aracnídeos de guerra do cinema.
3. "esperava algo como enxame não enfileirado. os inimigos não precisam ser milhares, podem comecar nas
   dezenas e ir ate algumas centenas, mas serem mais fortes e melhores trabalhadas visualmente e em
   inteligência".

**Esta seção vale sobre a §12 (o enxame), a §13 (o teto da horda), a §20.3 (o desenho dos insetos) e os números
da §26 e da §27.** A horda deixa de ser milhares de bichos pequenos e passa a ser dezenas a centenas de bichos
grandes, cada um montado peça por peça.

### 28.1 Os corpos

- **Desenho próprio.** A família é a dos aracnídeos de guerra gigantes: patas mais altas que o corpo terminando
  em ponta, foices, casca escura com as frestas acesas em brasa (a "fagulha" do planeta).
  - Nada é copiado de filme ou jogo.
  - O usuário mandou modelos baixados (aracnídeos de *Starship Troopers* e Terminídeos de *Helldivers 2*). Eles
    não entram no jogo: são personagens de outras empresas, e o repositório é público. Serviram só para ver o
    gosto: patas em lâmina, casca serrilhada, placa frontal no bicho que investe, asas grandes nos voadores.
- **No Blender** (`tools/insetos.py`, Blender 5.3 sem janela):
  - O script monta as cinco espécies com primitivas (lofts, elipsoides, espinhos) e cor nos vértices.
  - Exporta um .glb por espécie em `assets/insetos/`, com uma malha por peça: tórax, abdome, cabeça, duas
    mandíbulas, coxa e canela de cada par de patas, braço e foice, asa, e a carcaça (de costas, patas
    encolhidas).
  - Exporta também o `esqueletos.json`, com as juntas de cada espécie.
  - `-- folha` desenha a folha de estudo com o robô para comparar o tamanho.
- **No jogo:**
  - Cada peça de cada espécie é um MultiMesh. O C++ (`enxame_corpo.cpp`) monta cada bicho a cada quadro.
  - As patas são por IK de dois ossos, com o pé preso no chão. O passo alterna em diagonal e sobe quando o pé
    fica para trás.
  - O corpo inclina com a ladeira e balança com o passo. A cabeça olha a presa e as mandíbulas mastigam.
  - Esperando, o bicho empina de vez em quando para ameaçar.
  - O golpe é armado à vista: a foice sobe, desce, e o dano só entra 0,3 s depois de começar. Dá para esquivar.
  - O zumbidor bate as asas.
- **Os materiais** (`inseto_corpo.gdshader`, `inseto_asa.gdshader`):
  - a casca com a cor dos vértices e verniz;
  - a brasa acesa, pulsando;
  - o ácido verde do cuspidor;
  - a asa translúcida.
  - O tiro acende o bicho por um instante. A carcaça escurece.
- **O tamanho:** os joelhos do guerreiro passam da cabeça do robô (1,2 m). O couraçado é o maior.

### 28.2 A horda em ondas

- **A onda** (`nova_onda` e `soltar_frente` no `Enxame`):
  - A horda sai numa frente de 70 m por 18 m de fundo, a 150 m do módulo. Não sai mais num círculo.
  - O lugar de cada bicho na frente decide o ponto dele num arco em volta da base. O arco fica a 30 m além da
    borda da base (8 m além do alcance da torre) e se abre uns ±55° para os lados; o saltador abre ±87°.
  - Os bichos vão a esse ponto e esperam ali, rodeando, de frente para a base.
- **A onda investe junta** quando qualquer uma destas acontece:
  - 75% dela esperando, contados pelo menos 10 s depois que o primeiro chegou;
  - 25 s depois que o primeiro chegou;
  - 150 s desde que saiu;
  - alguém atirou num bicho dela antes da hora. Provocada, ela investe na hora: atirar de longe na onda parada
    é uma escolha.
  - A tela avisa "A HORDA PAROU" e "INVESTEM".
- **Várias ondas:** a horda vem em uma onda nos dois primeiros ciclos, duas até o quinto e três depois.
  - As ondas saem a 45 s uma da outra.
  - A segunda e a terceira vêm de um flanco, a 60° a 110° da primeira.
- **Sem fila:**
  - Investindo, cada bicho vai mais reto para o módulo, do lado de onde veio. O campo de fluxo (só 8 direções)
    juntava todos na mesma linha; agora ele só puxa 30%, e manda sozinho só quando há pedra no caminho.
  - Encostado em alguém na frente, o bicho desvia de lado em vez de esperar atrás.
- **O cerco** em volta do robô (e de cada presa):
  - Só uns poucos têm a vez de atacar ao mesmo tempo: 3 guerreiros, 2 couraçados.
  - Quem tem a vez dá dois golpes e recua um pouco.
  - Os outros rodam numa roda a uns 5 a 8 m, virados para a presa, esperando a vez.
- **O cuspidor** recua quando chegam a menos de 6 m. Até 14 m, para e cospe.
- **O zumbidor** roda no alto em volta da presa, mergulha, acerta e sobe de novo. Com a onda, paira sobre o
  ponto dele.
- **O saltador** gruda no máximo de 3 em 3 (eram 6).

### 28.3 Os números

| Espécie | Vida (tiros de pistola) | Velocidade (m/s) | Golpe | Notas |
|---|---|---|---|---|
| Guerreiro (corredor) | 8 (era 1) | 7 | 6 | 3 com a vez; roda a 4,5 m |
| Saltador | 4 (era 0,6) | 8,5 | 2,5 grudado | flanqueia |
| Zumbidor | 2,5 (era 0,3) | 11 | 4 no mergulho | caça a até 45 m |
| Couraçado | 40 (era 3) | 3,8 | 10 | frente ×0,25, costas ×1,5; abre brecha |
| Cuspidor | 10 (era 1,3) | 5 | 3; ácido 8 | fica a 6 a 14 m |

- **A horda:**
  - 12 insetos no primeiro ciclo (eram 80), × 1,2 por ciclo;
  - teto de 150 no estágio 1 e 320 no estágio 2 (eram 600 e 1.500);
  - o estágio 2 multiplica por 1,3.
- **A mordida nas estruturas** caiu à metade por golpe (2 em vez de 4), porque cada golpe ficou 6 vezes mais forte.
- **O módulo** tem 4.000 de vida (eram 2.500).
- **O começo** (a queixa 1):

  | | Antes | Agora |
  |---|---|---|
  | Metal inicial | 300 | 150 |
  | Primeira calma | 600 s | 300 s |
  | Calmas seguintes | 420 s | 300 s |
  | Aviso | 60 s | 45 s |
  | Torre (metal) | 45 | 75 |
  | Extrator (metal; metal/s) | 60; 0,5 | 70; 0,35 |
  | Muro (célula) | 3 | 4 |
  | Antena | 80 | 120 |
  | Cilindro | 100 | 150 |
  | Níveis do cilindro | 60 / 120 / 200 | 90 / 160 / 260 (e bio 25 / 60) |
  | Relatório (dados) | 30, +15 | 50, +25 |
  | Marco 1 (dados) | 120 | 200 |
  | Cada espécie lida (dados) | 25 | 15 |
  | Cada horda vencida (dados) | 8 + 2 por ciclo | 10 + 3 por ciclo |

  Com 150 de metal dá um extrator e uma torre, ou duas torres sem economia. Na primeira calma não dá mais para
  abrir projeto.
- **A torre:** 1,6 de dano, 2,5 tiros por segundo (era 0,55 e 3).
- **As armas** (em tiros de pistola; a pistola segue 1):

  | Arma | Antes | Agora |
  |---|---|---|
  | Rajada | 0,34 | 0,5 |
  | Tiro duplo | 0,7 | 0,9 |
  | Canhão | 3,6 | 10 |
  | Precisão | 3,2 | 9 |
  | Mísseis | 3 | 7,5 |
  | Lança-chamas (por toque) | 0,35 | 0,9 |
  | Arco elétrico (por salto) | 1,2 | 3 |
  | Morteiro | 3 | 9 |
  | Granada | 2,6 | 7 |
  | Espada | 2 | 4 |

  A esquiva que sacode os grudados tira 2 (eram 0,35).

### 28.4 Como foi conferido

- **`tools/teste_enxame.gd`** (`ENXAME OK`) ganhou três provas:
  - **A onda:** chega, para em arco aberto em 134° em volta da base, ninguém espera ao alcance das torres,
    ela investe junta 10 s depois e chega ao módulo.
  - **A provocação:** um tiro num bicho que espera faz a onda investir.
  - **O cerco:** 20 guerreiros em volta do robô parado. No máximo 3 têm a vez, só 3 ficam colados e os outros
    rodeiam a até 9 m.
- **As outras baterias passam:**
  - `JOGO OK (5 ciclos em 594 s de jogo, 252 de metal entregue, 486 tiros das torres)`;
  - `ETAPA2 OK`;
  - `ROBO OK (58 pontos)`.
  - Na `--teste-etapa2`, o lança-chamas segura 1,6 s (o guerreiro aguenta quase um segundo de fogo).
- **Fotos** (`godot --path . -s tools/foto_enxame.gd` e `-- --foto-jogo`), em `tools/capturas/`:
  - `enxame_perfil.png`: as cinco espécies andando de lado;
  - `enxame_golpe.png`: o cerco visto de cima;
  - `enxame_longe.png`: a onda parada em arco;
  - `jogo_espera.png`: a onda na visão do drone.
- **Desempenho:** a cena de teste com 40 bichos perto do robô roda a 136 fps no Mac. O passo do enxame leva
  0,03 ms e o desenho 0,15 ms.
- **Um erro achado pelas fotos:** a cor dos vértices chega do importador em sRGB. O shader converte para linear;
  sem isso, a casca saía clara, cor de areia, e sumia no chão.

### 28.5 Falta

- **Jogar e aprovar:**
  - o tamanho e a força dos bichos;
  - o tempo de espera da onda;
  - o começo apertado;
  - o dano das armas.
- **Os desenhos podem puxar mais** para o gosto que o usuário mostrou: patas mais em lâmina, casca mais
  serrilhada, espinhos. É mexer no `tools/insetos.py` e exportar de novo. (Feito na §29.)
- **A torre não sabe da onda.** Ela atira em quem entra no alcance; a onda para fora dele. Uma torre de longo
  alcance (ou o morteiro) seria o jeito de mexer com a onda parada.
- **O campo de fluxo ainda decide o fim do caminho** quando há pedra. Num mapa cheio de rocha, a fila pode voltar
  em trechos.

## 29. Os corpos refeitos e dois comuns novos (2026-12-03, falta jogar)

O usuário mandou modelos baixados (§28.1) e pediu para usar ou alterar. Recusado: são personagens de outras
empresas, e alterar um pouco ainda é copiar. Ele então pediu: "sim refaz, mas adiciona mais 2 tipos que sejam
"comum" pra variar bastante os inimigos na mesma horda".

**Esta seção vale sobre a §28.1 (os corpos) e a mistura da horda da §12.1 e da §28.3.** O desenho continua nosso.
Os modelos baixados só mostraram o gosto do usuário; nada deles entrou no repositório.

### 29.1 Os corpos refeitos

O `tools/insetos.py` ganhou peças novas, usadas pelas sete espécies:

- **O fêmur** (`coxa`): achatado dos lados, com uma quilha serrilhada no lado de fora da dobra e um espigão que
  passa do joelho para o alto. Os joelhos ficam bem acima do corpo.
- **A canela em lâmina** (`lamina`): fina dos lados e larga no plano da pata, curva como uma foice. O fio de
  dentro é serrilhado, com os dentes virados para a ponta. Tem um gancho perto do joelho e termina em agulha.
- **As placas do dorso** (`placas_dorso`): o rebordo de trás de cada placa sai em dentes, e cada placa tem um
  espinho de cada lado.
- **O abdome** (`cauda_blindada`): espinhos maiores no dorso e um par de espinhos de lado em cada anel.

Por espécie:

| Espécie | O que mudou |
|---|---|
| Corredor | escala 0,8 → 1,0: o corpo a 1 m do chão, os joelhos perto de 2 m. Patas em lâmina de 2 m, crista serrilhada no elmo, chifres maiores, foice com mais dentes |
| Saltador | patas em lâmina; a coxa de pulo serrilhada; o chifre da frente serrilhado e dois chifres para trás |
| Zumbidor | escala 1,1; asas de 1,5 m (eram 1,15) com quatro nervuras; abdome comprido com as frestas acesas por baixo |
| Couraçado | escala 1,0 → 1,15. A cabeça virou um aríete: três lâminas grossas de osso sobrepostas como telhas, em proa, cada uma de rebordo serrilhado. Uma serra de dentes grandes na quilha, chifres nos cantos, presas embaixo, os olhos acesos no vão entre as lâminas. Três pares de patas em lâmina |
| Cuspidor | sobre pernas de pau: três pares de patas longas, o corpo a 1,05 m. O saco de artilharia é maior, cintado de anéis com espinhos, com três chaminés de ácido acesas. O bocal no fim do pescoço é largo e aceso por dentro |

O peso quase não mudou: o corredor tem 14,9 mil triângulos no .glb, contando a carcaça (eram 14,4 mil). A
espécie mais pesada é o ferrão, com 16 mil.

### 29.2 Os dois comuns

| | Rastejador | Ferrão |
|---|---|---|
| Ideia | pequeno, baixo e chato, rápido, em matilha | a cauda em arco que pica de mais longe |
| Corpo | carapaça larga e chata de rebordo serrilhado, três pares de patas abertas como de caranguejo, mandíbulas longas em gancho, quatro olhos acesos | casca puxando para o ferrugem, três pares de patas em lâmina, cabeça baixa sob um capuz serrilhado, seis olhos. A cauda tem sete gomos, sobe por trás e passa por cima do corpo; termina na glândula acesa e na agulha curva |
| Vida (tiros de pistola) | 3 | 10 |
| Velocidade (m/s) | 9,5 | 6 |
| Golpe | 3 | 7 |
| Com a vez | 4 ao mesmo tempo | 2 |
| Roda (cerco) | 2,5 m | 5 m |
| Alcance do golpe | 0,35 m além dos raios | 1 m além dos raios |
| Biomassa | 0,5 | 1,5 |

- **O golpe do ferrão:** o esqueleto tem `"cauda": 1.15`. O C++ gira o abdome inteiro para a frente nessa
  quantidade, em radianos, no golpe, e recua um pouco ao armar. A agulha desce por cima da cabeça até a presa, a
  1,5 m do corpo.
- **A carcaça do ferrão** fica com a cauda deitada para trás.
- **No código:**
  - `Enxame.RASTEJADOR = 5` e `Enxame.FERRAO = 6` (o C++ já tinha lugar para 8 espécies);
  - `EnxameNo.NOMES` e `CABE`;
  - `Escaner.NOMES_ESPECIE`: cada uma rende os dados de espécie lida.

### 29.3 A mistura

`Num.mistura` devolve sete números: [corredores, saltadores, zumbidores, couraçados, cuspidores, rastejadores,
ferrões].

- **O rastejador** vem desde a primeira horda.
  - Fica com 25% das vagas, mais 1,5% por ciclo, até 30%.
  - Cada vaga dele são **dois** bichos (`Num.MATILHA`). Ele é fraco; contado um por um, a horda ficaria mais
    fácil que a da §28.
- **O ferrão** entra no segundo ciclo: 8% das vagas, mais 2% por ciclo, até 15%.
- **O corredor** fica com o resto, nunca menos de 25% das vagas (`Num.CORREDOR_MIN`).
- O saltador, o zumbidor, o couraçado e o cuspidor seguem como na §28.

| Ciclo | Vagas | Corredor | Rastejador | Ferrão | Saltador | Zumbidor | Bichos |
|---|---|---|---|---|---|---|---|
| 1 | 12 | 9 | 6 | 0 | 0 | 0 | 15 |
| 2 | 14 | 8 | 8 | 1 | 1 | 0 | 18 |
| 3 | 17 | 8 | 10 | 2 | 2 | 0 | 22 |
| 4 | 21 | 8 | 12 | 3 | 3 | 1 | 27 |
| 5 | 25 | 7 | 16 | 4 | 4 | 2 | 33 |

- **Na primeira horda,** a vida somada fica perto da §28: 90 tiros de pistola, eram 96.
- **No estágio 2,** por exemplo no ciclo 7 com o marco no ciclo 6, a horda vem com 58 bichos de sete
  espécies: 12 corredores, 22 rastejadores, 6 ferrões, 9 saltadores, 5 zumbidores, 2 couraçados e 2 cuspidores.

### 29.4 Como foi conferido

- **`tools/teste_enxame.gd`** (`ENXAME OK`) ganhou a prova dos comuns:
  - 10 rastejadores em volta do robô: no máximo 4 têm a vez, e eles mordem;
  - um corredor e um ferrão sozinhos contra o robô parado: o corredor chega a 0,6 m e o ferrão para a 1,4 m.
    Os dois acertam.
- **A bateria de cinco ciclos** (`JOGO OK (5 ciclos em 583 s de jogo, 267 de metal entregue, 450 tiros das
  torres)`) agora exige rastejador e ferrão na horda:
  - as hordas foram de 15, 18, 22, 27 e 33 bichos;
  - nenhum prédio caiu e o módulo ficou inteiro;
  - o máximo vivo ao mesmo tempo foi 9 corredores, 8 rastejadores, 2 ferrões, 2 saltadores e 1 zumbidor.
- **As outras baterias:**
  - `ETAPA2 OK`. Ela confere que os comuns vêm como a mistura manda; no estágio 2 do teste, que chega no
    ciclo 1, ainda não há ferrão;
  - `ROBO OK (58 pontos)`.
- **Fotos:**
  - a folha do Blender (`-- folha`) com o robô para comparar o tamanho;
  - `tools/foto_enxame.gd`: o perfil das sete espécies, o cerco misturado e a onda;
  - `-- --foto-jogo`.
- **Um erro achado pela foto do jogo:** a asa maior do zumbidor, deitada na carcaça, virava um espelho branco
  contra o sol. A asa agora brilha menos, e a asa morta é fosca (`inseto_asa.gdshader`).
- **A cena de teste e a horda do H** (`--teste`) também saem misturadas: corredores, rastejadores e ferrões.

### 29.5 Falta

- **Jogar e aprovar:**
  - os desenhos novos;
  - a matilha de rastejadores, que pode ser fraca demais ou rápida demais;
  - o alcance do ferrão;
  - a mistura.
- **O cerco do ferrão** usa a roda comum. Um ferrão que fique de fora picando por cima dos outros seria o
  próximo passo, se o usuário gostar dele.
- **O peso no PC:** são de 6 a 9 mil triângulos por bicho vivo, e as carcaças pesam o mesmo. Com centenas na
  tela, talvez precise de uma malha mais simples de longe.

---

## 30. A nova ordem: acabamento antes da tropa (2026-12-03)

Depois de jogar a §29 no PC, o usuário aprovou os desenhos ("o design dos inimigos está legal") e o peso ("no pc
bazzite parece não pesar jogar com muitos inimigos"). Em vez da tropa, pediu um jogo "mais bem acabado, bonito e
divertido pra jogar", nesta ordem:

> o jogo carrega e abre com a pequena nave do robô na órbita do planeta, aí o menu mostra continuar, novo jogo
> (depois vamos ter mais opções). Ao escolher continuar carrega o jogo salvo ou se escolher novo carrega do zero,
> a tela de loading seria a nave descendo pela atmosfera (enquanto carrega as coisas pro jogo rodar de fundo).
> Cada descida de novo jogo o planeta seria diferente, deserto, floresta, chuvoso com lagos, etc, tudo com pegada
> alienígena. Depois dessa etapa queria trabalhar mais nos detalhes do ambiente, o mapa está muito simples e
> pequeno. As montanhas cercando o mapa quadrado está feio, mal acabado. Depois disso queria construções,
> minerais, robôs de extração mais trabalhados visualmente.

**Esta seção vale sobre a ordem da §22.** As etapas 3 a 6 continuam as mesmas, depois destas três:

| # | Etapa | Pronto quando |
|---|---|---|
| A | **A abertura e os planetas.** A nave na órbita com o menu, o save em disco, a descida pela atmosfera enquanto o jogo carrega, um planeta diferente a cada jogo novo | O usuário abre o jogo, começa, sai, continua, e cada jogo novo cai num planeta que parece outro |
| B | **O ambiente.** O mapa maior, a borda sem o quadrado de montanhas, mais detalhe no chão, nas pedras e nas plantas | O mapa dá vontade de andar por ele |
| C | **A base bonita.** Os prédios, as jazidas de minério e os coletores mais bem desenhados | A base parece de verdade |
| 3… | A tropa e o resto da §22 | |

### 30.1 A Etapa A: as escolhas (para o usuário confirmar jogando)

- **A nave da órbita é o módulo de pouso** preso a um estágio de órbita, com painéis e o motor grande. Na
  descida, o módulo se solta e desce sozinho; é o mesmo módulo que fica no meio da base.
- **O menu** fica na órbita, ao lado do planeta: **Continuar** (só com save; mostra o planeta e o ciclo),
  **Novo jogo** e **Sair**. As outras opções vêm depois. Funciona com o controle e com o mouse.
- **O save:** um só, gravado sozinho no começo de cada calma, o mesmo ponto da volta da derrota (§16). No meio
  da horda não grava. Continuar volta ao começo da última calma. Novo jogo com um save pede confirmação, porque o
  apaga. O save manual fora da horda (§16) fica para depois.
- **A pausa** (Options, ou Esc no teclado): voltar ao jogo, voltar à órbita, sair. Voltar à órbita não grava
  nada além do que a calma já gravou, e a tela avisa isso no meio da horda.
- **A descida** é a tela de carga: o módulo se solta, entra na atmosfera com o escudo em brasa, atravessa as
  nuvens do planeta e vê o chão. Enquanto isso, o jogo carrega por trás. No fim, uma nuvem cobre a tela, o jogo
  entra embaixo dela e ela se abre com o módulo já pousado.
- **O planeta** sai de uma semente: o bioma, o nome, o relevo, as cores, o céu, o clima e as plantas. A órbita
  mostra o planeta do save; sem save, o próximo. Novo jogo sorteia outro e não repete o bioma do anterior.
- **Os biomas**, todos estranhos:
  - **deserto:** dunas e mesas de pedra cor de ferrugem, arcos e agulhas de rocha, céu de poeira;
  - **floresta:** caules altos como tubos, chapéus de fungo, bulbos que brilham, chão de musgo roxo e névoa;
  - **alagado:** chuva quase sempre, lagos rasos entre morros baixos, juncos, céu fechado;
  - **gelo:** campos claros, agulhas de cristal que brilham por dentro, vento com neve.
- **Por enquanto o bioma só muda o desenho e o relevo,** não as regras. Os lagos fecham o chão para o enxame
  e o robô atravessa como no Fagulha.
- **As baterias** (`--teste-jogo` e as outras) seguem no relevo de sempre, para os números não mudarem;
  `--bioma=<nome>` escolhe outro.

### 30.2 A Etapa A feita (falta jogar)

- **A cena de entrada** agora é `scenes/inicio.tscn` (`Inicio`):
  - o planeta da vez fica embaixo e à direita, com continentes, mares, gelo nos polos, nuvens e o halo do ar,
    tudo na cor do bioma;
  - a nave (`Nave`) é o módulo de pouso preso ao estágio de órbita: casco dourado, painéis solares, antena grande
    e uma luz que pisca;
  - o menu fica à esquerda: FAGULHA / RELATÓRIO FINAL e o nome do planeta, depois **Continuar** (com a horda,
    o estágio e quando gravou), **Novo jogo** e **Sair**. A borda laranja marca o botão escolhido, e funciona
    com o controle e com o mouse;
  - Novo jogo com um save pergunta "Começar em outro planeta?". Se sim, a tela escurece, o planeta da órbita
    troca e aparece "NOVO DESTINO" antes da descida.
- **O save** (`Salvo`) é um arquivo só, `user://relatorio.save`:
  - guarda o planeta (a semente e o bioma) e o retrato da partida (§16) do começo da calma;
  - grava num arquivo novo e depois troca o velho, para nunca ficar pela metade;
  - Continuar desce no mesmo planeta e volta a base, o metal, o ciclo e o estágio.
- **A pausa** (`Pausa`: Options no controle, Esc no teclado) tem Voltar ao jogo, Voltar à órbita e Sair do jogo.
  Fora da calma, a primeira escolha só avisa que se perde a horda; a segunda confirma.
- **A descida** (`Descida`) dura uns 12 s e é a tela de carga:
  - o módulo se solta com os jatinhos de manobra, vira o escudo para o planeta e mergulha. O escudo esquenta, o
    plasma corre pelo casco e a borda da tela pega fogo;
  - num clarão, a cena passa para dentro do ar: o céu do planeta (com as luas e o anel), as nuvens, e o chão do
    bioma até o horizonte. A malha é fina no meio e vai até 9 km, por isso não tem borda;
  - o chão (`chao_descida.gdshader`) tem grão em três escalas e as plantas e pedras do lugar do pouso (a
    `Flora`, só de enfeite);
  - perto do chão os retrofoguetes acendem (chama e faísca), a poeira levanta e cobre a tela. O jogo entra embaixo
    dela e ela se abre com o módulo já pousado;
  - enquanto isso o jogo carrega:
    - os scripts, um por quadro, na linha principal (a lição do Fagulha);
    - os modelos, numa thread;
    - o relevo do Terrain3D (`TerrenoTeste.preparar`), numa thread;
    - a malha do chão da descida;
  - qualquer botão pula para a poeira; o jogo entra quando terminar de carregar.
- **O planeta** (`Mundo`) sai de uma semente: o bioma (sem repetir o do jogo anterior), um nome de catálogo
  ("Erythus III", "Zyrae c"), o relevo, as cores do chão, o céu (cores, sol, de uma a três luas, às vezes um
  gigante gasoso com anel), a névoa, o clima e as cores vistas da órbita.
- **Os quatro biomas** (`Mundo`, `Paisagem`, `Flora`, `ceu.gdshader`, `agua.gdshader`):
  - **deserto:** dunas compridas na direção do vento, mesas de topo chato, agulhas e arcos de rocha em faixas,
    costelas de bichos gigantes, bulbos espinhosos e uma tempestade de poeira leve;
  - **floresta:** chão roxo de musgo, árvores-tubo com a boca acesa e fios pendurados, fungos acesos por baixo,
    bulbos que brilham e esporos no ar;
  - **alagado:** lagos rasos entre morros baixos, com a água funda escura e anéis da chuva, juncos na beira,
    vitórias-régias de flor acesa, árvores de raiz em arco e chuva fina;
  - **gelo:** cristas afiadas, lagos congelados lisos, tufos de cristal acesos por dentro, agulhas de gelo e
    neve caindo.
- **O que fecha o chão:** as plantas e as pedras grandes têm colisão e fecham o chão para o enxame e para a grade
  da base. A água dos lagos fecha só para o enxame, e o robô atravessa como no Fagulha. O lugar do pouso, as
  jazidas, as fissuras e os lugares do planeta ficam sempre limpos e planos.
- **As baterias** seguem no relevo de sempre (`padrao`) e não gravam save. `--bioma=<nome>` e `--semente=<n>`
  escolhem o planeta; `--foto-mundo` fotografa um bioma, `--foto-orbita` a abertura inteira, e `--teste-inicio`
  testa o menu, o save e o Continuar.

### 30.3 Como foi conferido

- **`--teste-inicio` (`INICIO OK`)**, com um save de teste:
  1. sem save, o menu não mostra Continuar;
  2. Novo jogo desce e o jogo abre num planeta sorteado;
  3. a primeira calma grava o save com a semente;
  4. o metal muda e a calma grava de novo;
  5. Voltar à órbita mostra Continuar e o mesmo planeta;
  6. Continuar desce no mesmo planeta, com o metal do save e a base montada;
  7. a pausa pausa e solta.
- **As outras baterias, no relevo de sempre, seguem passando:**
  - `JOGO OK (5 ciclos em 583 s de jogo, 266 de metal entregue, 450 tiros das torres)`;
  - `ETAPA2 OK (10 dados, 4 relatórios, estágio 2, chassi 1, 3 armas na roda)`;
  - `ENXAME OK` e `ROBO OK (58 pontos)`.
- **As fotos:**
  - `--foto-mundo` dos quatro biomas, de quatro lados cada;
  - `--foto-orbita` da abertura inteira: o menu, a soltura, o mergulho, a brasa, o ar, as nuvens, o chão, os
    retrofoguetes e o pouso.
- **As fotos acharam e corrigiram:**
  - cores das plantas lavadas (a cor dos vértices agora é sRGB);
  - esporos e neve quadrados;
  - chuva grossa demais;
  - o chão da descida, que era um quadrado de 2,4 km solto no ar. Agora vai até o horizonte, com grão e com as
    plantas.
- **Um risco achado na revisão:** abrir o jogo direto (`--direto`, `--bioma=`) gravaria por cima do save de
  verdade. Agora só grava o jogo que desceu da órbita.

### 30.4 Falta

- **Jogar e aprovar** as escolhas da §30.1: a nave, o menu, a descida, os quatro biomas e o save.
- **O chão do jogo ainda é liso.** O Terrain3D usa só a cor, sem textura, e o chão da descida (com grão) ficou mais
  bonito que o do jogo. As texturas do chão são da Etapa B.
- **A borda quadrada** de paredões continua no jogo. Também é da Etapa B, com o mapa maior.
- **Mais opções no menu** (o usuário disse "depois vamos ter mais opções"): volume, sensibilidade, controles.
- **Medir no PC** se a descida carrega a tempo e quanto pesam a chuva e as plantas.

---

## 31. Etapa B: o ambiente (2026-12-03)

Depois do commit da Etapa A, o usuário pediu para seguir para a próxima. O pedido da §30 para esta etapa: "o mapa
está muito simples e pequeno. As montanhas cercando o mapa quadrado está feio, mal acabado."

### 31.1 As escolhas (para o usuário confirmar jogando)

- **O mapa dobra de lado:** 1 km (era 512 m), com o chão a cada metro como antes. A área onde se anda fica umas
  três vezes maior.
- **A borda é uma serra,** não um quadrado:
  - um anel de montanhas de 60 a 130 m em volta da base, a uns 360 a 450 m dela, torto como uma serra de verdade;
  - o jeito da serra é o do bioma: paredões em degraus no deserto, morros redondos na floresta, cristas no
    alagado e picos com neve no gelo.
- **O mundo não acaba na serra:**
  - atrás dela vem a paisagem ao longe, outra malha que vai até 8 km, com vales e outras serras sumindo na névoa;
  - a descida mostra o mesmo chão.
- **O limite é o sinal do módulo.** O robô não passa do pé da serra nem voando, e a tela avisa por quê. Os
  insetos também não sobem a serra.
- **O chão ganha textura:**
  - duas texturas feitas por código aqui mesmo (`tools/texturas_chao.gd`), sem baixar nada: grão com pedrinhas
    no plano e rocha em camadas nas encostas. O Terrain3D mistura as duas pela inclinação;
  - por cima vão a cor do bioma e manchas grandes de variação.
- **Mais coisa para achar longe:** lugares novos para escanear e jazidas ricas entre a base e a serra, valendo
  mais. Isso dá motivo para andar pelo mapa maior.
- **As plantas e as pedras** cobrem o mapa maior com a mesma densidade. Ficam em blocos, e as pequenas só aparecem
  perto da câmera, para não pesar.
- **As baterias** seguem no relevo de sempre perto da base. A serra fica longe de onde elas jogam.

### 31.2 Feito (falta jogar)

- **O mapa de 1 km.** O Terrain3D, a grade da base e a do enxame (512 × 512 células de 2 m) cobrem 1024 m. O relevo
  de sempre fica perto da base; os paredões quadrados saíram.
- **A serra** (`Mundo.serra`):
  - o raio muda com o ângulo, de 360 a 450 m, numa tabela de 720 direções;
  - ela sobe em uns 80 m de encosta;
  - o jeito é o do bioma: degraus de 16 m no deserto, morros na floresta, cristas no alagado e picos de 130 m no
    gelo;
  - a cor vira rocha nas encostas e neve no alto (gelo e padrão).
- **A paisagem ao longe** (`scripts/mundo/longe.gd`):
  - uma malha em anéis de 470 m a 8 km, com os mesmos relevo e cor do planeta;
  - atrás da serra vêm vales e outras serras;
  - por dentro do quadrado do Terrain3D ela afunda, então a emenda não aparece;
  - é calculada numa thread durante a descida e a descida mostra o mesmo chão.
- **O limite:**
  - o robô para no pé da serra e a velocidade para fora some. A tela avisa "o sinal do módulo não passa da
    serra", no máximo a cada 8 s;
  - para o enxame e para a base, o que fica além do pé da serra é chão fechado (`Jogo._fechar_serra`);
  - a câmera do drone também não passa.
- **As texturas do chão** (`tools/texturas_chao.gd`, gravadas em `assets/chao/`):
  - grão com pedrinhas no plano e rocha em camadas, com rachaduras, nas encostas;
  - o autoshader do Terrain3D mistura as duas pela inclinação, com manchas grandes de variação, e a cor do bioma
    vai por cima.
- **Mais para achar:** seis lugares novos (ninho, cristal, sonda, ossada, resina e pedra) entre 230 e 310 m da base,
  e três jazidas ricas, de 3000.
- **O save** passou para a versão 2. Um save do mapa de 512 m não serve no de 1 km e é ignorado.
- **As plantas:**
  - a quantidade cresce com a área: 2,2 vezes, e 3,3 vezes as miúdas;
  - ficam em blocos de 128 m, cada bloco com a sua distância de corte;
  - no pé da serra há pedregulhos de até 5 m. A floresta ganha árvores-tubo nas encostas e o gelo, cristais grandes.
- **A névoa** de cada bioma foi acertada para a serra aparecer e a paisagem sumir antes de acabar. A água do
  alagado vai até a serra.
- **O campo de fluxo do enxame numa thread:**
  - com a grade quatro vezes maior, o Dijkstra que leva os insetos à base subiu de 6,8 ms para 15,6 ms no Mac,
    contando a serra fechada;
  - ele é refeito a cada 3 s enquanto as estruturas apanham e a cada muro que cai. Na thread principal, isso
    engasgaria o jogo numa brecha;
  - agora ele roda numa thread do pool, a partir de cópias do chão fechado, das estruturas e dos alvos. O
    resultado entra no começo do passo seguinte, 50 ms depois, então o jogo continua igual de um teste para
    outro;
  - só o primeiro campo de cada grade sai na hora;
  - a extensão do Linux precisa ser compilada de novo no PC.

### 31.3 Como foi conferido

- **As baterias, com o mapa de 1 km e o campo na thread, seguem passando:**
  - `JOGO OK (5 ciclos em 583 s de jogo, 267 de metal entregue, 450 tiros das torres)`;
  - `ETAPA2 OK (10 dados, 4 relatórios, estágio 2, chassi 1, 3 armas na roda)`;
  - `ENXAME OK`, `INICIO OK` e `ROBO OK (58 pontos)`.
- **O campo de fluxo no bench do enxame** (`tools/bench_enxame.gd` com 1200 insetos):
  - na grade de 256 o campo leva 6,8 ms; na de 512 aberta, 29,6 ms; na de 512 com a serra fechada, como no jogo,
    15,6 ms;
  - com um anel de 16 muros de verdade sendo mordido e 30 ms entre um passo e outro, o código antigo teve 22 passos
    acima de 5 ms e um pior de 40,7 ms;
  - o novo teve 5 passos acima de 5 ms, o pior de 7,9 ms. Esses são o passo esperando a thread, porque com o Mac
    folgando entre os passos o campo leva 37 ms. No jogo a folga é de 50 ms.
- **Os tempos de montar no Mac:**
  - o Terrain3D de 1 km leva 2,7 s direto e 250 ms vindo da descida, que adianta o cálculo;
  - a paisagem ao longe leva 260 ms direto e 2 a 5 ms vindo da descida;
  - as plantas são 5.759 no deserto e 12.468 no alagado, montadas em 60 a 260 ms.
- **As fotos** (`--foto-mundo`, agora com sete vistas: a serra do alto, o pé da serra e o mapa de lado a lado).
  Elas acharam e corrigiram:
  - a paisagem ao longe mais clara que o Terrain3D (a cor dos vértices é sRGB e o shader agora converte);
  - pedrinhas do chão como bolinhas grandes (ficaram menores, mais raras e tortas);
  - rachaduras da rocha grandes e escuras demais (ficaram mais finas e leves).

### 31.4 Falta

- **Jogar e aprovar** as escolhas da §31.1: o tamanho do mapa, a serra, o aviso do limite e as texturas.
- **Compilar a extensão do enxame no PC** e mandar a build. O PC estava desligado nesta sessão, então nem a Etapa A
  chegou lá. Medir lá o Terrain3D de 1 km, a paisagem ao longe e as plantas.
- **Capim e folhas balançando ao vento**, e mais detalhe de perto no chão.
- **Texturas de verdade:** as feitas por código servem. Se o usuário quiser, texturas CC0 baixadas (pedir
  antes de baixar).
- **A Etapa C:** construções, minerais e robôs de extração mais trabalhados.

---

## 32. Etapa C: a base bonita (2026-12-03)

Depois do commit da Etapa B, o usuário pediu "começa a C". O pedido da §30 para esta etapa: "construções,
minerais, robôs de extração mais trabalhados visualmente".

### 32.1 As escolhas (para o usuário confirmar jogando)

- **Só o desenho muda.** Cada prédio ocupa as mesmas células, tem a mesma colisão e os mesmos números. As baterias
  não mudam.
- **O jeito da base é de posto avançado de sonda:**
  - placas claras e cinzentas aparafusadas, vigas, canos e cabos;
  - o laranja do módulo como cor de aviso, com listras nas bordas que importam;
  - tudo sujo de baixo para cima com a poeira do planeta, na cor do chão do bioma.
- **Um material só para os corpos dos prédios** (um shader), em vez de cor chapada:
  - juntas de placa e um tom diferente em cada placa;
  - a sujeira subindo do chão e escorrendo;
  - o estrago, que antes só escurecia, agora queima o prédio em manchas.
- **Os prédios redesenhados** com mais peças, cada um com o que faz à mostra:
  - o módulo com pernas de pouso, escotilhas, tanques e luzes;
  - o muro de placas blindadas com base e topo;
  - a torre numa base blindada, com dois canos;
  - o extrator vira uma sonda de perfuração: torre de treliça, a broca girando e batendo, a caçamba enchendo de
    minério, poeira enquanto trabalha;
  - os outros com o mesmo cuidado, sem mudar o que eles são.
- **Os postes ligados por cabos,** do módulo até o último poste da rede.
- **As jazidas viram afloramentos:**
  - rocha escura com veios e cristais de metal; o tamanho mostra a riqueza;
  - elas encolhem conforme o metal sai;
  - com extrator em cima, a rocha continua à mostra em volta da sonda.
- **Os coletores viram robôs de extração:**
  - seis rodas com suspensão, inclinando com o chão;
  - a caçamba mostrando os pedaços de minério (ou a biomassa) conforme a carga;
  - um braço que carrega na doca do extrator;
  - o mastro com luz e poeira atrás das rodas.
- **Desempenho:** o muro é a peça que mais se repete, então cada célula fica com poucas malhas.

### 32.2 Feito (falta jogar)

- **O material dos corpos** (`scripts/jogo/chapa.gdshader`, montado por `Acabamento.chapa`):
  - as juntas seguem os eixos do mundo (os prédios só giram de 90 em 90 graus). Cada placa tem um tom e parafusos
    nos cantos; as peças redondas não têm juntas;
  - a poeira tem a cor do chão do planeta em volta da base (`Acabamento.poeira`, que a `Base` acerta ao montar).
    Ela sobe uns 0,9 a 2 m do chão, escorre em faixas pelas paredes e assenta no alto;
  - o estrago abre manchas queimadas que crescem com a vida perdida, com fuligem em volta e brasa em pedaços na
    borda quando o prédio está quase caindo. O prédio caído fica todo carvão;
  - as listras de aviso (laranja e preto) usam o mesmo shader.
- **As peças** (`scripts/jogo/acabamento.gd`): caixas com as quinas chanfradas, que pegam luz na borda, e cilindros.
  As malhas iguais são feitas uma vez e repartidas.
- **Os prédios** (`scripts/jogo/predio.gd`), com as mesmas células, colisões e números:
  - **o módulo:** quatro pernas de pouso com sapata, o corpo com placas e a faixa laranja, a fileira de janelas
    acesas, tanques, blocos de manobra, a porta com a rampa listrada e luzes;
  - **o muro:** a sapata de concreto meio enterrada. No trecho reto vai o painel blindado com nervura e trilho
    (quatro malhas por célula). Nas pontas, nas quinas e a cada quatro células vai um pilar com lâmpada, com braços
    que encostam nos vizinhos. O desenho é refeito quando um vizinho chega ou cai;
  - **o portão:** pilares, a viga de cima listrada e a folha blindada com faixas. A lâmpada fica verde aberto,
    vermelha fechado e pisca laranja mexendo;
  - **a torre:** base blindada, a cabeça girando e dois canos que recuam um de cada vez a cada tiro;
  - **o extrator,** agora uma sonda de perfuração:
    - plataforma com macacos e a torre de treliça amarela, com a coroa e o farol;
    - a cabeça da broca desce girando e bate enquanto extrai;
    - o motor solta fumaça e a esteira leva o minério para a caçamba, onde os cristais sobem com o depósito;
    - poeira na boca do furo;
  - **o painel, o poste, o geotérmico, o digestor, a antena, a forja e o cilindro de montagem:** o mesmo cuidado,
    com vigas, canos, escadas, luzes e sapatas de concreto, sem mudar o que cada um é.
- **Os cabos** (`Base._ligar_cabos`):
  - cada poste pronto é ligado ao nó já ligado mais perto que o cobre (o módulo ou outro poste);
  - são dois cabos por ligação, caídos no meio conforme o vão;
  - são refeitos quando a rede muda.
- **As jazidas** (`Base._jazida`):
  - a borda é um anel de pedras facetadas a uns 2 a 2,7 m do meio, com cristais. Ela deixa uma folga de 110° do
    lado do módulo, onde o coletor encosta;
  - o núcleo é um morro com três pedras e os cristais grandes;
  - a rocha tem veios azuis acesos só em algumas zonas (`rocha_jazida.gdshader`) e os cristais brilham na borda
    (`cristal.gdshader`). Uma luz azul fraca fica em cima;
  - a jazida rica é maior, com mais pedras e cristais;
  - conforme o metal sai, os cristais encolhem até 30% e os veios e a luz apagam (`Base.ajustar_jazida`, também
    ao carregar o save);
  - debaixo do extrator, o núcleo some e a borda fica à mostra em volta da sonda.
- **Os coletores** (`scripts/jogo/coletor.gd`):
  - o robô de extração tem seis rodas em balancins que giram com o chão andado, o chassi amarelo e a cabeça com
    lentes;
  - ele inclina com o terreno debaixo e balança um pouco andando;
  - a caçamba mostra os pedaços de minério, ou as bolas de biomassa, subindo com a carga;
  - o braço de dois segmentos carrega na doca;
  - o mastro tem uma luz que fica vermelha quando ele é mordido. Ele levanta poeira atrás das rodas.
- **O drone** da base também foi refeito: corpo chanfrado com a faixa laranja, quatro braços com hélices girando,
  o olho aceso e o facho.
- **O peso** (`Acabamento.juntar`):
  - depois de montar, as peças paradas de cada prédio viram uma malha por material, com a posição assada nos
    vértices;
  - as que mexem (a cabeça da torre, a folha do portão, a broca, o prato da antena, o minério da caçamba) ficam
    soltas e juntam só o que mexe com elas;
  - cada punhado de cristais vira uma malha;
  - o muro usa um material só por célula, com a cor de cada peça nos vértices. O trecho reto fica com uma malha
    e o pilar com duas.
- **As fotos da base:** `godot --path . -- --foto-base` monta a base das baterias com os prédios da Etapa 2, uma
  fila de postes até um extrator longe e o geotérmico. Ela põe os coletores para trabalhar, morde um trecho do
  muro e grava 18 vistas em `tools/capturas/base_<n>_<nome>.png`. Ela também conta as chamadas de desenho da vista
  geral, com e sem a base, e as malhas de cada tipo.

### 32.3 Como foi conferido

- **As baterias seguem passando:**
  - `JOGO OK (5 ciclos em 583 s de jogo, 267 de metal entregue, 450 tiros das torres)`. Numa rodada com as fotos
    rodando junto deu 266: a bateria usa o tempo real de cada quadro;
  - `ETAPA2 OK (10 dados, 4 relatórios, estágio 2, chassi 1, 3 armas na roda)`;
  - `ENXAME OK`, `INICIO OK` e `ROBO OK (58 pontos)`.
- **As fotos** (`--foto-base`, comparadas com fotos tiradas antes da etapa). Elas acharam e corrigiram:
  - as pedras das jazidas saindo como lascas pretas (a ordem dos triângulos estava invertida para o material
    novo);
  - pedras redondas como bolhas: ficaram facetadas, com o alto cortado;
  - veios acesos numa teia igual pela pedra toda: ficaram só em algumas zonas;
  - o estrago preto demais e a nervura do muro parecendo uma barra preta. A queima ficou mais leve e a brasa ficou
    em pedaços, não em contorno.
- **O peso na vista geral da base das fotos** (93 muros, 13 jazidas, 6 coletores), no Mac:
  - o mapa sem a base: 1.137 chamadas de desenho e 1.244 objetos;
  - a base na primeira versão da etapa: mais 3.327 chamadas e 5.013 objetos;
  - com as peças juntadas: mais 1.559 chamadas e 1.755 objetos;
  - o que mais pesa agora é o interior do cilindro de montagem (321 malhas), que já era assim antes da etapa.

### 32.4 Falta

- **Jogar e aprovar** as escolhas da §32.1: o jeito de posto avançado, o estrago queimando, a sonda de perfuração, as
  jazidas e os coletores.
- **Medir no PC** o tempo do quadro com uma base grande. Se pesar:
  - o interior do cilindro pode sumir quando o robô está fora;
  - as luzes das jazidas podem apagar de longe.
- **A build no PC foi mandada em 2026-12-04,** com as Etapas A, B e C juntas:
  - a extensão do enxame foi compilada de novo lá, com o campo de fluxo na thread (§31.2);
  - no PC deram `INICIO OK`, `JOGO OK (5 ciclos em 583 s de jogo, 267 de metal entregue, 450 tiros das torres)` e
    `ETAPA2 OK`, com os mesmos números do Mac;
  - falta jogar lá.
- **O robô-sonda e os insetos** ficaram como estavam. Se o usuário quiser o mesmo cuidado neles, é outra etapa.
- **A tropa** (Etapa 3) e o resto da §22.

---

## 33. O menu do drone e a reciclagem (2026-12-04)

Depois da build das Etapas A, B e C no PC, o usuário pediu: "precisa de uma forma de deletar e reciclar
construções. vamos melhorar esse menu de construção pra ser mais visual".

### 33.1 As escolhas (para o usuário confirmar jogando)

- **Desmontar já existia,** mas escondido. Era X (ou quadrado) no prédio sob o cursor, citado só na linha de dicas, sem
  mostrar o que voltava e um prédio por vez. Agora é uma ferramenta: a carta **Reciclar**, no fim do menu.
- **A regra do metal não muda:**
  - volta metade do custo, menos o estrago (um prédio com metade da vida devolve um quarto);
  - a obra que nem começou volta inteira e a obra começada, metade;
  - o módulo não se recicla.
- **Reciclar:**
  - o que está sob o cursor fica laranja, e o cursor diz quanto metal volta;
  - um clique (ou ✕) recicla um prédio. Arrastar (ou segurar ✕ e mover) pega todos os prédios de um retângulo
    de até 40 células de lado;
  - X (ou quadrado) entra na reciclagem e volta ao prédio de antes. O botão direito (ou O) também volta;
  - o prédio reciclado fica laranja, solta faíscas e afunda em menos de um segundo. O metal sobe dele em "+N".
- **O menu visual:**
  - uma fileira de cartas embaixo, em grupos:
    - Defesa: muro, portão e torre;
    - Metal e biomassa: extrator, coletor e digestor;
    - Energia: painel, poste e geotérmico;
    - Pesquisa e oficina: antena, cilindro e forja;
    - por último, Reciclar;
  - cada carta tem a miniatura do prédio de verdade, o preço e a energia. Ela mostra também a tecla, o cadeado
    quando pede pesquisa e o preço em vermelho quando falta metal;
  - a carta sob o mouse (ou a escolhida) abre um quadro com o que o prédio faz e os números: vida, tamanho, obra
    e barulho;
  - as cartas se clicam com o mouse.
- **As teclas seguem a ordem nova:** 1 muro, 2 portão, 3 torre, 4 extrator, 5 coletor, 6 digestor, 7 painel,
  8 poste, 9 geotérmico, 0 antena, "-" cilindro, "=" forja e X reciclar.
- **As dicas e o título da visão do drone** subiram para o alto da tela. A linha de energia do drone saiu: o
  HUD já mostra a energia.

### 33.2 Feito (falta jogar)

- **As miniaturas** (`scripts/jogo/miniaturas.gd`):
  - quando o jogo monta, cada prédio e o coletor são montados com o mesmo código do jogo, num mundo à parte com
    luz própria, e fotografados uma vez de três quartos;
  - a poeira é a do planeta da partida;
  - o muro sai como um trecho de três células (o pilar e dois painéis);
  - a miniatura do cilindro não monta o interior. Nas baterias, sem tela, não há miniatura e as cartas ficam
    sem foto.
- **A visão do drone** (`scripts/jogo/vista_drone.gd`):
  - a carta Reciclar e a seleção: o prédio sob o cursor, ou o retângulo arrastado (uma camada laranja fraca no
    chão);
  - os prédios marcados ficam laranja, mesmo atrás de outro;
  - o botão de pôr agora conta o soltar: na reciclagem, apertar começa o retângulo e soltar recicla;
  - o mouse no menu não aponta o chão nem marca nada.
- **O painel** (`VistaDrone.PainelDrone`) desenha as cartas, os grupos, o quadro e os ícones (o metal, o raio da
  energia, o cadeado e as setas da reciclagem). Desenha também o "+N" subindo.
- **A base:** `Base.volta_de` diz quanto um prédio devolve e `Base.demolir` devolve o metal que voltou.
- **O prédio:** `Predio.desmontar` faz a animação (o laranja, as faíscas e o afundar, no tempo de verdade mesmo com
  o tempo lento do drone). `Predio.realcar` põe a marca.
- **As fotos:** `--foto-base` tirou três vistas novas: o menu com a torre escolhida, um retângulo marcado num canto
  do muro e o momento em que ele desmonta.
- **A bateria da Etapa 2** confere a reciclagem:
  - o módulo não entra;
  - o retângulo de dois painéis, um mordido, marca só os dois;
  - o metal que volta é o mostrado;
  - os dois saem da base na hora e da cena em pouco mais de um segundo.

### 33.3 Como foi conferido

- **As baterias seguem passando:**
  - `JOGO OK (5 ciclos em 583 s de jogo, 267 de metal entregue, 450 tiros das torres)`;
  - `ETAPA2 OK (10 dados, 4 relatórios, estágio 2, chassi 1, 3 armas na roda)`, agora com a reciclagem;
  - `ENXAME OK`, `INICIO OK` e `ROBO OK (58 pontos)`.
- **As fotos** (`--foto-base`, agora 24 vistas): o menu com a torre escolhida (22), o retângulo marcado num canto do
  muro (23) e o desmonte (24). A foto do retângulo achou um defeito: a caixa da área cobria o laranja dos muros
  marcados. Ela virou uma camada fraca, um pouco acima do chão.

### 33.4 Falta

- **Jogar e aprovar** as escolhas da §33.1: as cartas, os grupos, as teclas novas e a reciclagem com o retângulo.
- **Uma build nova no PC:** a de 2026-12-04 só tem as Etapas A, B e C, sem esta seção nem a §34.
- **O commit** das Etapas C, desta seção e da §34.

---

## 34. Os focos de luz no planeta de chuva (2026-12-04)

O usuário contou: "tem um bug que já vi no jogo fagulha mas aqui no novo jogo no planeta de chuva vi muito mais
que é um monte de focos de luzes aparecendo, focos de brilho ou algo assim por exemplo nas torres de extração.
acho que aparecem quando voamos."

### 34.1 A causa

- **A poeira, a fumaça e o vapor da base** saem todos de `Base.vapor`:
  - a poeira da broca do extrator e a fumaça do motor dele;
  - a poeira dos coletores;
  - o vapor do geotérmico e das fissuras;
  - a fumaça da forja.
- **As bolhas eram sem sombreamento** (`SHADING_MODE_UNSHADED`): saíam sempre com a cor cheia, sem olhar a luz da
  cena.
- **No deserto de dia** a cor cheia passa por poeira. **No alagado**, escuro e de chão escuro, a mesma poeira clara
  brilha sozinha, e o brilho da tela (glow) espalha esse brilho.
- **Por que mais voando:** de cima, o fundo das bolhas é o chão escuro. Do chão, o fundo é o céu, mais claro.
- **No Fagulha** o motivo é o mesmo: ele tem 87 materiais sem sombreamento (faíscas, poeira, rastros). A cena dele é
  mais clara, por isso aparecia menos. O Fagulha não foi mexido (só leitura).

### 34.2 A correção

- **O material das bolhas recebe a luz da cena,** com o sombreamento por vértice e aspereza 1. No escuro a poeira
  fica cinza escuro; no sol ela fica clara como antes.
- **O `--foto-base` ganhou três vistas de voo** (11 a 13) em volta de um extrator, de cima, e aceita `--bioma=alagado`.
  Recortes delas, antes e depois, mostram a poeira da broca e do coletor passando de branca a cinza. No deserto
  nada mudou à vista.
- **As baterias** passaram de novo, com os números da §33.3.

### 34.3 O que ficou aceso de propósito

Se os focos que o usuário viu forem algum destes, dá para baixar:

- **O farol do extrator:** pisca laranja no alto da torre enquanto ele trabalha (força 3, meio segundo aceso e meio
  apagado). De cima, no escuro, é um ponto que aparece e some.
- **O pisca do mastro dos coletores:** laranja, força 3 por um quarto de segundo a cada 1,2 s (vermelho fixo quando
  mordido).
- **A flora do alagado:** as flores das vitórias-régias (rosa) e os bulbos das árvores (ciano) brilham.
- **Outros brilhos fixos:** os veios das jazidas, o olho dos coletores e o sinal verde do portão.
- **Os clarões das explosões e dos tiros,** que somam luz de propósito.

---

## 35. Ideias para depois: o mapa maior e os ninhos (anotadas em 2026-12-04)

O usuário pediu para anotar, sem fazer agora. Entram com a Etapa 5, "o mapa inteiro" (§22):

- **O mapa maior.** O de 1 km (§31) ainda parece pequeno.
- **Os lugares de pesquisa mais espalhados.** O brilho azul de cada um só aparece com o robô a uns 500 m. Hoje os
  faróis azuis se veem de qualquer ponto.
- **Os insetos nascem perto da base.** Com o mapa maior, a horda não pode vir de tão longe que leve minutos
  andando. Ela sai de buracos e colmeias no chão, ou de ninhos em plantas gigantes, a uma distância curta da
  base.
  - Isso conversa com os ninhos que a §22 já previa para a Etapa 5.
  - Se o jogador puder destruir um ninho para mudar de onde a horda vem, é uma escolha a fazer na hora.

---

## 36. A bússola, as colisões e o menu em tela pequena (2026-12-04)

O usuário perguntou se o menu do drone ficou "responsivo" em telas menores que Full HD. Pediu a bússola no alto da
tela "igual temos no jogo fagulha, mostrando a base como casa e a direção das hordas e também pontos de interesse
que aparecem". Pediu também para "consertar a colisão entre o robô e a base, robôs de coleta e chão do portão".

### 36.1 O menu em tela pequena

- **Já se ajustava:**
  - o jogo desenha a tela em 1600×900 e estica para a janela (`canvas_items`, `expand`);
  - as cartas repartem a largura;
  - em 4:3 ou 16:10 a tela ganha altura; em 21:9, largura (as cartas param em 124 px e ficam no meio);
  - em 1280×720 tudo cabe e nada se sobrepõe, mas a letra encolhe junto: o nome da carta ficava com uns 10 px.
- **O que mudou:**
  - abaixo de 900 linhas na tela, a letra e a altura das cartas, o quadro, as dicas e o texto do cursor crescem
    de volta 75% do que a tela encolheu (até 30%). Em 1280×720 o fator fica em 1,19;
  - as linhas são contadas em pontos, não em pixels: a tela retina do Mac não engana a conta;
  - um nome ou uma linha que não caiba desce a letra em até 2 pontos.

### 36.2 A bússola

- **No alto, como a do Fagulha:** uma faixa com 120° do horizonte em volta da câmera, as letras N, L, S, O e o
  triângulo de para onde se olha. O título da fase e a barra da antena descem para baixo dela. Na visão do drone
  ela some e o título volta para cima.
- **Os marcadores:**
  - **a casa:** o módulo, sempre, menos com o robô ao lado dele;
  - **as hordas:** na sirene, o lado de onde a horda vem, piscando. Depois, cada bando de insetos a até 320 m
    do robô, com quantos são. Os insetos são contados a cada 0,3 s e juntados pelo rumo em fatias de 10°; os
    que já estão em volta do robô (menos de 18 m) ficam de fora;
  - **os lugares de pesquisa** ainda não lidos a até 200 m, em losangos azuis, com a distância do mais perto.
    Com os sensores 2, todos, de qualquer distância;
  - **os coletores apanhando:** o coletor que levou mordida há menos de 4 s pisca vermelho.
- **Fora dos 120°,** o marcador vira uma setinha na ponta do lado em que está.
- **A seta azul dos lugares em volta da mira saiu:** a bússola faz o papel dela. Os sensores 2 agora dizem
  "escâner até 60 m e todos os lugares na bússola". A seta da horda em volta da mira ficou.

### 36.3 As colisões

Medidas antes, comparando a caixa do desenho com a da colisão de cada prédio:

- **O coletor não tinha colisão:** o robô passava por dentro.
- **O portão:** a laje do chão (30 cm acima do chão) não tinha colisão e o robô afundava nela. A viga de cima também
  não tinha, e os pilares eram mais baixos e mais finos que o desenho.
- **O módulo** era um cilindro de 3,6 m de raio e 6,6 m de altura:
  - a rampa da porta, as pernas e os tanques ficavam de fora;
  - em cima, o robô pisava no ar, porque o teto afunila e o cilindro não.
- **O extrator** era uma caixa de 1,4 m de altura: o robô flutuava 80 cm acima do piso e atravessava a torre.
- **O muro:** o pilar tem 3,45 m e a colisão 3 m; o robô afundava no alto dele.
- **A torre, o geotérmico, o digestor e a forja:** as chaminés, a cúpula e a cabeça da torre não tinham
  colisão.

Os consertos:

- **A colisão vem das peças** (`Predio._solido`): a casca convexa de cada peça que o robô toca, no mesmo lugar, com
  a forma de cada malha guardada para as repetidas. São o corpo, as sapatas, as pernas, a rampa e as chaminés.
  As miudezas (parafusos, luzes, canos finos) ficam sem, para o robô não enganchar nelas. A torre do extrator e a
  treliça da antena são uma casca só por fora. A cabeça da torre e o prato da antena giram: a colisão é a volta
  deles. O muro refaz a colisão junto com o desenho quando um vizinho chega ou sai.
- **O portão ganhou duas rampas de concreto,** uma de cada lado da laje (60 cm, uns 34°). O robô sobe por elas sem
  pulo, e o degrau do robô (48 cm) já subia a laje antes.
- **Os coletores:**
  - um corpo que anda com eles, na camada 4 da física ("coletores"), ligado só quando estão à vista;
  - o robô colide com eles; os tiros e a câmera não;
  - eles andam por cima da laje e das rampas do portão (`Base.altura_piso`), em vez de atravessá-las.

### 36.4 Como foi conferido

- **A caixa do desenho contra a da colisão,** prédio por prédio (um script à parte). Agora batem a poucos
  centímetros. O que sobra é a antena acesa, o cano do escape e as hastes do poste.
- **Uma cápsula do tamanho do robô** (0,5 m de raio, 2,5 m de altura), com a física do jogo (Jolt):
  - caindo na laje do portão, para a 0,27 m;
  - atravessando o portão aberto, sobe a rampa até a laje e desce do outro lado;
  - para na rampa do módulo (0,53 m), no teto dele (6,87 m), no alto do pilar do muro (3,42 m), no piso do
    extrator (0,56 m) e no alto da torre dele (7,2 m);
  - andando contra um coletor, para encostada nele.
- **As baterias** passaram com os mesmos números de antes: `JOGO OK (5 ciclos em 583 s de jogo, 267 de metal
  entregue, 450 tiros das torres)`, `ETAPA2 OK`, `ENXAME OK`, `INICIO OK` e `ROBO OK (58 pontos)`.
- **As fotos:**
  - `--foto-jogo` ganhou a vista `jogo_bussola`: o robô a 16 m do módulo, olhando para sudoeste com a horda
    esperando. Na faixa aparecem a casa, o bando com quantos são e os lugares com a distância. Ela achou a
    distância do lugar mais perto em cima do título da fase; a distância foi para dentro da faixa, ao lado do
    losango;
  - `--foto-base` com `--resolution 1280x720` mostra o menu com a letra maior.

### 36.5 Falta

- **Jogar e aprovar:** a bússola (o que ela mostra e até onde), as rampas do portão, o robô batendo nos coletores
  e a letra do menu em tela pequena.
- **As jazidas** continuam sem colisão: o robô passa por dentro das pedras. Não foi pedido; fica anotado.
- **A build nova no PC** e o commit, com as §33 a §36.

---

## 37. O mapa de 2 km e os ninhos (2026-12-04)

O usuário aprovou as §33 a §36 ("ficou bom") e, entre a tropa (Etapa 3) e as ideias da §35, escolheu as ideias:
"Ninhos antes (§35)". Esta seção faz a §35 e anota um bug que ele achou no meio.

### 37.1 O que foi pedido

- **O mapa maior,** com os lugares de pesquisa mais espalhados. O farol azul de cada um só aparece com o robô a uns
  500 m.
- **A horda sai de perto da base:** de buracos e colmeias no chão, ou de ninhos em plantas gigantes.
- **A escolha da §35, feita aqui:** o jogador pode destruir um ninho. Ele solta guardas quando é ferido e cresce de
  novo depois de três hordas. Assim destruir um ninho muda de onde a horda vem por um tempo, mas não para sempre.
- **O bug** (palavras do usuário): "na tela de abertura, onde mostra o planeta de fundo e o menu de novo jogo ou
  sair, tem uma faixa preta ao fundo do planeta que deveria mostrar o restante do espaço de fundo."

### 37.2 O mapa de 2 km

| O quê | Antes (§31) | Agora |
|---|---|---|
| O relevo (Terrain3D) | 1024 m | 2048 m |
| O pé da serra | ~400 m do centro | 860 m (±55) |
| A paisagem de longe (§31) | depois da serra | a partir de 970 m |
| O território (onde o enxame anda, a base constrói e o drone voa) | até a serra | 470 m (`Num.TERRITORIO`); o robô anda até a serra |
| A grade da base e do enxame | 1024 m | igual: 512 casas de 2 m |

- **O relevo de 2 km custava o dobro.** Ele é feito numa linha só, em segundo plano, enquanto o módulo desce.
  - Em volta da base (±320 m) cada ponto é calculado a cada 1 m. Mais longe, a cada 2 m, e os do meio são a média
    dos vizinhos.
  - Fica em 5,0 a 5,4 s, escondido nos 12,4 s da descida.
  - Fazer em várias linhas não adiantou: o GDScript ficou mais lento em paralelo.
- **A flora cresce com a área** (a mesma densidade de antes) e não nasce em cima dos ninhos. Fora do território,
  as plantas só ganham a colisão do robô (a grade ali já está fechada).
- **O save mudou para a versão 3:** um save antigo é ignorado (o mapa é outro).

### 37.3 Os lugares de pesquisa

- **São 24, sorteados pela semente do planeta,** em três faixas e espalhados por área:

  | Faixa | Quantos | Distância da base | Dados | Afastados entre si |
  |---|---|---|---|---|
  | Perto | 6 | 60–170 m | 12–20 | 45 m |
  | No meio | 8 | 170–420 m | 22–40 | 80 m |
  | Longe | 10 | 420 m até 60 m da serra | 45–70 | 110 m |

  - Nenhum fica a menos de 35 m de uma jazida, fissura ou ninho.
  - O tipo não repete o do lugar anterior.
- **O farol azul** só aparece com o robô a menos de 500 m. Ele vai sumindo entre 430 e 500 m, e apaga de vez
  quando o lugar é lido.

### 37.4 Os ninhos

- **São cinco por planeta,** a 165–225 m da base, um em cada quinto da volta (com folga de ±17°). Ficam a pelo
  menos 40 m das jazidas e fissuras, e a base não constrói em volta deles (±15 m).
- **Os tipos dependem do bioma:** no deserto e no gelo, tocas e colmeias; na floresta, plantas e colmeias; no
  alagado, plantas e tocas.
  - **A toca:** uma cratera no relevo (9,5 m de raio, 4,6 m de fundo) com uma boca escura no fundo e nove espinhos
    de quitina que se curvam por cima.
  - **A colmeia:** um cupinzeiro de torres de barro com caneluras (a do meio com 13,5 m), três bocas em arco no pé,
    entre as torres, e respiros nas torres.
  - **A planta:** um tronco torcido de 22 m, com raízes em arco e duas tocas entre elas. No alto, uma copa com
    sacos de ovos e folhas caídas.
- **Eles brilham por dentro, em laranja.** Dormindo, as bocas têm só uma brasa. No aviso da horda, o ninho de onde
  ela vai sair acorda. Quando as ondas saem, ele acende de vez, as bocas iluminam o chão e sobem esporos.
- **A horda sai do ninho.**
  - O lado da horda é escolhido como antes (§28), e a horda vem do ninho vivo mais perto desse lado.
  - Cada onda sai pelas bocas aos poucos: em uns 12 s, com no mínimo 3 insetos por segundo.
  - As ondas de flanco saem do ninho mais perto do flanco.
  - O aviso diz "a horda sai do ninho do <lado>".
  - Sem ninho vivo, o que caiu primeiro cresce de novo na hora: a horda tem de sair de algum lugar.
- **Os guardas.**
  - Na primeira vez que o ninho é ferido, saem 5 guardas, mais 1 por horda já vencida (até 14). Sai outra leva
    quando o ninho passa da metade da vida.
  - Os guardas são corredores e, depois das primeiras hordas, também rastejadores e ferrões.
  - Eles perseguem o robô até 55 m e, sem presa, rondam o ninho.
  - Quando a horda começa, os guardas que sobraram vão junto atacar a base.
  - Na horda, ferir o ninho não solta guardas.
- **Destruir um ninho.**
  - Ele tem 180 de vida e toma dano de todas as armas (o grupo "maquinas", como os prédios).
  - Quando cai: explode, queima, afunda (a planta tomba um pouco) e dá +25 de biomassa e +12 dados.
  - Cresce de novo no começo da calma, três hordas depois.
- **A bússola** mostra os ninhos vivos a até 450 m, com um monte pequeno. No aviso e na horda, o ninho ativo pisca
  em vermelho e, se estiver fora da faixa, ganha uma seta na borda.
- **No enxame (C++)** entraram quatro chamadas:
  - `soltar_ninho`: a onda que sai das bocas aos poucos;
  - `soltar_guarda`: os guardas, presos a uma casa;
  - `guardas_investem`: os guardas vão para a horda;
  - `guardas`: quantos guardas uma casa tem.

  A biblioteca do Linux foi compilada de novo no PC (§37.6).

### 37.5 O bug da faixa preta na abertura

- **A causa:** o céu só desenhava estrelas acima do horizonte (`d.y > -0.05`). Na órbita não há chão, e a parte de
  baixo do céu, atrás do planeta, ficava preta.
- **A correção:** no espaço (`espaco > 0,5`), as estrelas vão para todo lado (`scripts/mundo/ceu.gdshader`). No chão
  continua igual.

### 37.6 Como foi conferido

- **As fotos novas, `--foto-ninhos`:** o mapa de cima e, de cada tipo de ninho, a vista de longe, a boca, o ninho
  acordado soltando uma onda e o ninho caído. Por último, a bússola com o robô olhando para um ninho.
  - Na primeira volta, a colmeia (blocos escuros empilhados em espiral) parecia um monte de cocô. Ela foi refeita
    como cupinzeiro.
  - Os esporos apareciam como quadradinhos e viraram bolinhas.
  - As bocas brilhavam chapadas mesmo dormindo. Agora acende só o meio, e forte só no aviso e na horda.
  - A abertura não mandava `--foto-ninhos` para o jogo e caía no menu. Corrigido.
- **As baterias:**
  - `JOGO OK (5 ciclos em 605 s de jogo, 237 de metal entregue, 438 tiros das torres)`. Antes (§36): 583 s, 267 e 450.
    As hordas saíram dos ninhos do norte, do leste e do oeste.
  - `ETAPA2 OK (10 dados, 4 relatórios, estágio 2, chassi 1, 3 armas na roda)`.
    - Antes, ela falhou: olhava só os 3 primeiros segundos da horda atrás de couraçado e cuspidor.
    - Agora a onda leva 12 s para sair das bocas, e o couraçado único sai no meio disso.
    - O teste passou a esperar a saída toda (`Num.SAIDA_TEMPO + 4`). A mistura do estágio 2 continua certa.
  - `ENXAME OK`, `INICIO OK` e `ROBO OK (58 pontos)`.
  - A `--teste-inicio` sai avisando de 6 objetos vazados: são 3 sons ainda tocando na saída, nada do mapa.
    - Às vezes ela também mostra erros de RID: a descida carrega coisas em segundo plano e o renderizador falso do
      modo sem janela não aguenta isso. Não acontece no jogo com janela.
    - A thread do relevo agora é esperada na saída (`TerrenoTeste.esperar`).
- **O relevo de 2 km** ficou pronto em 5,0 a 5,5 s, sempre dentro da descida.
  - No pouso, o Terrain3D monta em 0,8 s (a thread já acabou) e a flora em 1,3 s, atrás da cortina.
- **A build no PC** (pedida pelo usuário: "envia build pro pc bazzite quando terminar"):
  - o `enxame` foi compilado lá para Linux e a build exportada no Mac;
  - o jogo, que estava aberto, foi fechado antes da troca;
  - lá, `--teste-jogo` deu `JOGO OK (5 ciclos em 603 s de jogo, 237 de metal entregue, 438 tiros das torres)`;
  - o relevo de 2 km levou 7,3 s no PC. Na descida ele roda em segundo plano, e a descida dura 12,4 s.
- **`--foto-orbita`:** com o bug corrigido, as estrelas aparecem também abaixo do planeta.
- **`--foto-mundo --bioma=floresta`:**
  - A vista do alto do anel desceu para 300 m.
  - Na floresta a névoa é densa: de cima se vê o chão aceso, mas a serra a 860 m some.

### 37.7 Falta

- **Jogar e aprovar:**
  - o tamanho do mapa e a caminhada até os lugares longe;
  - os ninhos (a cara, a distância da base, os guardas, a vida);
  - a horda saindo das bocas.
- **Os guardas e a vida do ninho não têm bateria.** As fotos só mostram a onda saindo e o ninho caído. Atirar
  num ninho, ver os guardas saírem e derrubá-lo fica para jogar.
- **A planta gigante** lembra um coqueiro de longe. Se incomodar, a copa pode virar um bulbo.
- **O commit** das §33 a §37.
- **As jazidas** continuam sem colisão (§36.5).

---

## 38. As bombas nos ninhos, a base sem saída, o brilho e o conserto (2026-12-04)

Depois da build da §37 no PC, o usuário perguntou o que acontece quando ele joga uma bomba num ninho. Achei um
problema de equilíbrio e ele aprovou a correção ("pode fazer"). Jogando, ele achou uma falha: "se o jogador gastar
todo minério inicial ele nao consegue construir nenhum extrator e precisa recomeçar outro jogo."

### 38.1 As bombas nos ninhos

- **O problema:** com 180 de vida, um ninho precisava de 26 granadas (o robô leva no máximo 9), 24 mísseis, 20
  morteiros, 18 tiros de canhão ou uns 180 de pistola.
- **A correção:** o que estoura fere o ninho 3× (`Ninhos.EXPLOSAO`): granada, míssil, morteiro, canhão e a pancada
  no chão. Ficam 9 granadas, 8 mísseis, 7 morteiros ou 6 tiros de canhão. Os tiros sem estouro não mudaram.

### 38.2 A base sem saída

- **A causa:** metal só entra pelos extratores (os coletores trazem) e pela reciclagem. Com menos de 70 de metal e
  nenhum extrator, não havia volta. O mesmo valia sem coletor nenhum e com menos de 40.
- **A correção:** o módulo raspa sucata.
  - Ele começa quando nenhum extrator tira metal e não há metal para o que falta. Conta como extrator um pronto com
    estoque ou com metal guardado, ou um em obra. Sem coletor vivo nem na fila, o coletor também entra na conta.
  - Ele tira 0,3 de metal por segundo (`Num.SUCATA_RITMO`) até dar para o que falta, e para. Para 70, são uns 4
    minutos.
  - É mais devagar que um extrator (0,35 por segundo) e só vai até o que falta, para não valer a pena ficar sem.
  - Avisa ao começar e ao juntar o metal. Embaixo do METAL aparece "o módulo raspa sucata até 70 (sem extrator)".
- **A bateria `--teste-etapa2`** ganhou o caso: sem extrator e com 66 de metal, o módulo raspa até 70 e para.

### 38.3 O bug do brilho

- **O pedido:** o usuário pediu para gravar a tela do PC enquanto ele mostrava o bug.
  - A gravação foi feita pelo SSH, da fonte de vídeo que o gamescope publica no PipeWire (`pipewiresrc`), com o
    codificador da NVIDIA. Ficou em pedaços de 20 s em `~/Gravacoes/` no PC.
  - O último pedaço (7 s) não fechou quando a gravação parou. Os outros bastaram.
- **O que o vídeo mostrou:** na floresta, com o robô voando, uma bola de luz branca piscava em volta dele. Cada vez
  ela durava 1 ou 2 quadros e aparecia num lugar diferente da tela, várias vezes por segundo.
- **A causa:** eram os esporos da floresta.
  - São pontinhos acesos (0,12 m, brilho 3) que nascem numa caixa de 70 m em volta da câmera.
  - Quando um passava colado na câmera, ocupava muitos pixels e o brilho estourava em branco.
  - Com o robô voando, a câmera atravessa a nuvem de esporos depressa, e daí o pisca.
- **A correção** (`Paisagem._mat_particula`): o clima some perto da câmera.
  - Os esporos ficam invisíveis até 2,5 m e aparecem inteiros a 6 m.
  - A neve, até 0,8 m; a poeira, até 4 m.
  - De longe, continuam iguais (conferido com `--foto-mundo --bioma=floresta`).
  - Pode ser também o que o usuário viu como "focos de luz" na §34. Ali a causa achada foi outra (o vapor da base),
    e o planeta era o de chuva, que não tem esporos.

### 38.4 O conserto entre as hordas

- **O pedido:** "precisamos tambem de uma forma de consertar o modulo e o proprio robo entre as hordas."
- **O que já havia:**
  - o robô sara sozinho: 6 de vida por segundo depois de 5 s sem mordida, e a blindagem volta 10 por segundo;
  - a visão do drone conserta tudo com F (no controle, ↑ no direcional), a 0,02 de metal por ponto de vida. O
    módulo inteiro custa 80.
- **O que estava ruim:**
  - o conserto era tudo ou nada por prédio, do mais barato ao mais caro. Com pouco metal, o módulo (o mais caro)
    nunca era consertado;
  - nada lembrava que dava para consertar.
- **A correção:**
  - o módulo vem primeiro. O último prédio que o metal não paga inteiro é consertado em parte: 10 de metal dão 500
    de vida;
  - a mensagem diz "consertado em parte: X de metal (faltam Y)";
  - no começo de cada calma, com o módulo ferido, aparece "o módulo está a 77%" e como consertar.
- **A bateria `--teste-etapa2`** ganhou o caso: o módulo com 1000 de vida a menos e 10 de metal volta 500, e o
  enxame fica com a mesma vida.

### 38.5 Como foi conferido

- `JOGO OK (5 ciclos em 604 s de jogo, 237 de metal entregue, 438 tiros das torres)`.
- `ETAPA2 OK (10 dados, 4 relatórios, estágio 2, chassi 1, 3 armas na roda)`, com a sucata e o conserto.
- `ENXAME OK`, `INICIO OK` e `ROBO OK (58 pontos)`.

### 38.6 Falta

- **Jogar e aprovar:**
  - as bombas nos ninhos;
  - a sucata do módulo;
  - o conserto em parte;
  - na floresta, voar e ver se o pisca sumiu.
- **Se o robô também deve ter um conserto pago** (além de sarar sozinho): o usuário pode ter pedido isso por não
  ter visto que ele sara. Fica perguntado.


## 39. O coletor sem pulo, a tremonha e a garagem (2026-12-04)

Jogando a build da §38 no PC, o usuário viu duas coisas nos coletores:

- "a cada alguns movimentos se desloca piscando como se pulasse 2 ou 3 passos";
- "eles poderiam ter uma construção melhor na forma de entrega os mineiros do que apenas sumir dentro do modulo e
  reaparecer".

### 39.1 O pulo

- **A causa** (`Coletor._andar`): o caminho era o centro de cada célula de 2 m do A*. A 30 cm de cada ponto, o
  coletor ia direto para ele num quadro e não andava mais naquele quadro. A 4,5 m/s ele anda 7,5 cm por quadro, então
  a cada 2 m dava um salto de até quatro passos. O caminho em escada (reto, diagonal, reto) piorava, com mais pontos
  e mais viradas.
- **A correção:**
  - o passo que sobra ao chegar num ponto continua até o próximo, no mesmo quadro: nenhum salto;
  - o caminho é puxado em retas (`Base.caminho`). De cada ponto, vai direto ao mais longe que se vê com a largura do
    coletor (0,6 m para cada lado, até 16 células adiante). Ele começa onde o coletor está, e não no meio da célula,
    então não volta para trás ao sair;
  - o portão se atravessa reto, pelo meio: o portão e as células antes e depois dele ficam no caminho;
  - numa curva fechada ele freia enquanto vira (até a um quarto da velocidade), em vez de andar de lado.

### 39.2 A entrega

- **A tremonha**, no lado leste do módulo: um funil quadrado baixo, de borda listrada, com o cano que leva o minério
  para dentro e um poste com lâmpada. A lâmpada fica verde quando a tremonha está livre e laranja quando um coletor
  está encostando. No jorro, ela pisca e acende uma luz em cima do funil.
- **A garagem**, no lado oeste: o escuro lá dentro, os batentes, a caixa da porta de enrolar com a faixa laranja, a
  lâmpada (verde fechada, laranja aberta, piscando enquanto mexe), uma luz que acende com a porta aberta e a soleira
  listrada no chão.
- **A volta com carga:**
  1. o coletor vai até a célula em frente à tremonha e espera a vez;
  2. vira no lugar, de costas para o módulo (as rodas de um lado giram para a frente e as do outro para trás);
  3. dá ré até encostar;
  4. tira o braço de cima da caçamba e vira a caçamba na dobradiça de trás. A tampa fica pendurada e abre sozinha,
     e o minério (ou a biomassa) escorrega e cai no funil. O metal entra na conta no meio do jorro;
  5. desvira a caçamba e sai reto para a frente;
  6. se pode sair e um extrator está esperando (ou um monte de carcaça), vai direto para lá. Senão, vai à garagem.
- **A garagem:** o coletor espera a porta livre na célula de espera, vira para ela e vai até a soleira enquanto a
  porta sobe. Ele entra no escuro e some lá dentro, e a porta desce. Para sair, a porta sobe, ele aparece lá dentro e
  vem até a soleira, e a porta desce quando ele passa. Passa um de cada vez.
- **Na sirene:** quem ainda está atrás da porta nem sai. Quem está saindo dá ré e entra de novo. Quem está no campo
  volta: com carga, pela tremonha; vazio, direto para a garagem.
- **O que ficou reservado na grade:** não se constrói na frente da garagem nem da tremonha, nem na rampa da porta.
  A rampa e a tremonha também ficam fechadas para o caminho dos coletores, que passavam por cima da rampa.
- **O robô** continua saindo pela porta da frente, como antes.

### 39.3 O ritmo

Com a manobra, um coletor leva uns 4 s a mais por viagem, e a bateria `--teste-jogo` caiu de 237 para 194 de metal
entregue. A ré, o giro e o jorro ficaram mais rápidos e as curvas freiam menos, mas o número ficou em 194.

Um rastro dos coletores a cada 15 s (temporário, já tirado) mostrou por quê:

- cada extrator aceita um coletor por vez, e as calmas da bateria (no modo rápido) duram uns 45 s;
- com 2 ou 3 extratores, os outros coletores ficam em casa até o primeiro carregar, e cada um faz uma viagem por
  calma. Os extratores passam a horda cheios (60);
- os 4 s a mais pesam muito numa calma de 45 s. Numa calma de verdade (uns 4 min) ficam perto de 10%.

Se faltar metal no jogo, dá para deixar dois coletores dividirem um extrator cheio.

### 39.4 Como foi conferido

- `--foto-base` ganhou cinco vistas: `coletor_tremonha` (a caçamba virada e as pedrinhas caindo),
  `tremonha_de_cima`, `coletor_garagem` (um coletor entrando no escuro, com a porta aberta e a luz acesa),
  `garagem_fechada` e `tremonha_vazia` (as lâmpadas verdes).
- A primeira foto da garagem mostrou a porta parada. As peças paradas de cada prédio são juntadas numa malha só
  (`Predio._juntar_pecas`), e a porta tinha sido juntada também. Agora ela entra na lista das peças que mexem.
- `ETAPA2 OK (10 dados, 4 relatórios, estágio 2, chassi 1, 3 armas na roda)`, com a biomassa passando pela
  tremonha. `ENXAME OK`, `INICIO OK`, `ROBO OK (58 pontos)`.

### 39.5 Falta

- Jogar no PC e ver os coletores andando, a ré na tremonha e a garagem.


## 40. As bolas brancas e a escolha do planeta (2026-12-04)

O usuário mandou um vídeo do PC: "aqui o bug que falei, bolas brancas piscam. tem essa falha também no jogo do
fagulha". E pediu: "adiciona opcao do jogador escolher o tipo de bioma do novo planeta ou aleatorio".

### 40.1 As bolas brancas

- **O que o vídeo mostrou:** no gelo, com o robô voando perto de uma jazida, bolas brancas acendiam e apagavam de
  um quadro para o outro. Tinham sempre o mesmo tamanho na tela (uns 5% da largura) e ficavam em volta da jazida.
- **Os palpites que não bateram** (cada um conferido com fotos no Mac):
  - a neve perto da câmera;
  - o clarão do tiro e a faísca da solda do drone (somados à cor do chão, mas do alto saem pequenos e laranja);
  - o reflexo do sol nos cristais lisos da jazida.
- **Como foi achado:** no Mac nada aparecia.
  - Uma build de teste rodou no próprio PC (RTX 3060 Ti, Vulkan), numa pasta separada, sem mexer no jogo aberto.
  - Ela dava voltas do alto em volta da jazida (`ORBITA=1` com `--foto-mundo`).
  - Lá as bolas apareceram, cada uma com um pixel preto no meio, em cima das pedras da borda.
  - Com o glow desligado, elas sumiam. Sem os cristais ou sem a luz da jazida, continuavam.
- **A causa:** o shader da rocha fazia `pow(COLOR.rgb, 2.2)`.
  - Com MSAA (4x), num triângulo fino a cor do vértice é lida no meio do pixel, fora do triângulo, e pode sair
    negativa.
  - `pow` de negativo dá NaN. O pixel sai preto, e o glow espalha o NaN numa bola branca.
  - A placa da NVIDIA mostra; a do Mac não.
- **A correção:** a cor fica presa entre 0 e 1 antes do `pow`, em cinco shaders:
  - a rocha da jazida;
  - a chapa dos prédios;
  - o ninho (também o alfa, que diz quanto a boca acende: muito negativo, acendia um ponto forte demais);
  - o chão da descida;
  - o corpo dos insetos.
- **Conferido no PC,** na mesma jazida e nos mesmos 72 ângulos:

  | Shader | Jazida 1 | Jazida 2 | Pixels pretos |
  |---|---|---|---|
  | antigo | bola em 26 de 72 | bola em 22 de 72 | 69 |
  | novo | 0 de 72 | 0 de 72 | 0 |

- **Do chão também** (o usuário via as bolas com o robô parado: na jazida, que brilhava sempre, e no pé da torre
  de extração). A volta ganhou vistas rentes ao chão, de 1,5 m para cima, e um extrator montado na jazida mais
  perto do módulo. São 96 vistas por alvo, na mesma build, só trocando o shader:

  | Shader | Jazida com extrator | Jazida | Módulo |
  |---|---|---|---|
  | antigo | bola em 15 de 96 | bola em 29 de 96 | bola em 7 de 96 |
  | novo | 0 de 96 | 0 de 96 | 0 de 96 |

  O que o usuário via do chão era a build de antes (a nova só entra quando o jogo fecha).
- **A volta ficou no jogo** (`ORBITA=1`, só conta os pixels pretos) para conferir de novo no PC.
- **O brilho da §38.3 e os focos da §34** tinham a mesma cara (bola de tamanho fixo, perto do módulo e das torres,
  que usam a chapa). A correção dos esporos fica, mas a causa ali deve ter sido esta também.
- **No Fagulha** (o usuário pediu para consertar lá também; doc §178 do `docs/JOGO-VOO.md` de lá): a mesma
  leitura fora do triângulo, no capim. Lá ela dava cor negativa, um pontinho preto piscando, e não NaN. No PC, de
  116 pixels pretos em 34 de 144 vistas caiu para 3, longe. NaN ou infinito, nenhum, nem de noite nem na Terra Nova.
- **A foto do clima:** em `--foto-mundo`, a neve e os esporos seguiam a câmera do robô e não apareciam. Agora seguem
  a câmera da foto.

### 40.2 A escolha do planeta

- **Como ficou:** "Novo jogo" pergunta "Para qual planeta?":
  - Sortear um planeta;
  - Deserto · areia, poeira no vento;
  - Floresta · plantas altas, esporos acesos;
  - Alagado · chuva e lagos;
  - Gelo · neve e lagos congelados;
  - Voltar.
- **O sorteio** evita o bioma do planeta da tela, como antes. Um bioma escolhido pode repetir. A semente é sempre
  nova.
- **Com jogo salvo,** o aviso laranja de que ele se perde aparece em cima das opções. Esc ou ○ volta.
- **Conferido:**
  - `--foto-orbita` ganhou a vista `inicio_1_destino`, com o sorteio focado;
  - a bateria `--teste-inicio` abre a escolha, aperta Gelo e confere que o jogo novo caiu num planeta de gelo
    (`INICIO OK`);
  - as outras baterias passaram: `JOGO OK` (194 de metal, como na §39.3), `ETAPA2 OK`, `ENXAME OK`, `ROBO OK`.

### 40.3 Falta

- Jogar no PC: voar perto das jazidas no gelo e ver se nenhuma bola volta; escolher um bioma no menu.
- No Fagulha, a correção do capim saiu na versão 1.3.2 (2026-12-04), que chega pelo próprio jogo.
- **Se o robô também deve ter um conserto pago** (além de sarar sozinho): segue perguntado (§38.6).

## 41. Etapa 3: a tropa (2026-12-04)

O usuário aprovou a Etapa 3 depois de ver os robôs: "aprovado". A tropa usa os robôs do Fagulha (pedido dele, no
lugar dos rascunhos de caixas): três robôs de combate de lá e dois com um conjunto de armadura do nosso robô
(`TropaVisual`, folha em `tools/capturas/tropa_folha.png`). Pronto quando (§22): "a tropa ajuda sem pedir controle
miúdo".

### 41.1 As escolhas (para o usuário confirmar jogando)

- **A fábrica de combate:** um prédio novo, 3×2, 140 de metal, gasta 5 de energia, faz barulho (2). Vem desde o
  começo, sem pesquisa. O robô chega perto e aperta △ / E: a tela mostra os tipos, o preço, o tempo e a fila.
  - Paga ao pôr na fila; tirar da fila devolve tudo.
  - Até 5 na fila. Sem energia, a fila para.
  - O robô sai pela porta da fábrica e vai para a ordem da tropa.
  - Fábrica caída perde a fila (sem devolver).
- **Os tipos** (números de partida, para ajustar jogando):

  | Tipo | Robô | Preço | Tempo | Vida | Arma | Abre |
  |---|---|---|---|---|---|---|
  | Atirador | Sentinela | 35 de metal | 12 s | 50 | fuzil: 1,1 de dano, 2,5 tiros/s, 20 m | desde o começo |
  | Chama | nosso robô de Caldeira | 55 de metal e 10 de biomassa | 16 s | 75 | cone de fogo de 7 m, 0,9 de dano, 8 lufadas/s | projeto Lança-chamas |
  | Antiaéreo | Artilheiro | 60 de metal | 16 s | 45 | mísseis só nos voadores: 3 de dano em 1,5 m, 1 a cada 0,6 s, 32 m | projeto Antiaéreo (novo) |
  | Pesado | Couraça | 90 de metal e 20 de biomassa | 24 s | 180 | canhão: 6 de dano e estouro de 2,5 m, 1 a cada 1,6 s, 18 m; leva metade da mordida | desde o começo |
  | Reparador | nosso robô de Enfermeira | 50 de metal | 16 s | 45 | sem arma: solda prédios (15 de vida/s, ao preço do conserto, §38.4) e a tropa (6/s, de graça) | desde o começo |

  Para comparar: a torre leve faz 1,6 de dano a 2,5 tiros/s em 22 m; o corredor tem 8 de vida.
- **O teto:** 8 robôs, contando a fila. O projeto **Comando** (novo, na antena) sobe para 16. A §9.2 fala em
  "até uns 40": passar de 16 pede mexer no C++ do enxame (hoje ele persegue até 32 presas: o robô, 12 coletores e
  a tropa); fica para depois.
- **As ordens** valem para a tropa toda (sem escolher robô por robô):
  - **seguir o robô:** em arco atrás dele, a uns 5 m;
  - **segurar um ponto:** em roda em volta do ponto;
  - **defender um prédio:** em roda em volta dele; o reparador cuida dele primeiro. Se o prédio cai, a tropa segura
    o lugar;
  - **voltar à base:** em roda na frente do módulo. No caminho não para para lutar.
  - A ordem do começo é "voltar à base".
- **Onde se dá a ordem:**
  - **rápida, a pé:** seta para cima / Z segue o robô; seta para a esquerda / B segura onde o robô está. A luz e o
    "apreciar a vista" saíram dessas setas no controle (a §17 já previa; no teclado ficam L e Ctrl). As teclas 1 e 2
    da §17 não deram: 1 a 6 trocam as armas.
  - **marcar** (seta para baixo / Q, mirando) com a tropa a até 40 m: "ataquem aqui", a tropa segura a marca.
  - **na visão do drone:** a carta Tropa. O clique no chão segura ali, no prédio defende ele; △ / R manda seguir o
    robô; seta para baixo / V manda voltar à base. A vista mostra cada robô (a vida em cor) e a bandeira da ordem.
- **Sem controle miúdo:** cada robô se vira sozinho.
  - Vai para o lugar dele na roda pelo caminho da grade (passa pelos portões, que abrem para ele).
  - Luta com o que entrar no alcance, desde que não se afaste mais de 14 m do ponto da ordem (seguindo, do robô).
  - Para para atirar. O chama chega perto; o antiaéreo só olha para cima.
  - Fora da briga por 6 s, sara 2 de vida por segundo.
- **No enxame:** a tropa é presa, como o coletor. Os insetos vêm nela e mordem; ela segura a horda longe do robô e do
  muro.
- **Caído:** o robô da tropa desaba (a pose de pane do Fagulha), afunda e some em 20 s. A notícia avisa.
- **Na tela:** embaixo dos recursos, "tropa 3/8 · segue o robô" e quantos estão na fila.
- **O save** (cada calma) guarda os robôs (tipo, lugar e vida), a ordem e a fila de cada fábrica.

### 41.2 Feito

- **A fábrica** (`Predio._fabrica`): um hangar de arco, com a porta de enrolar virada para a frente, a rampa, a
  grua laranja, os tanques e as luzes da fila (verde fazendo, vermelho sem energia, cinza vazia). Enquanto faz, a
  solda pisca lá dentro; quando o robô fica pronto, a porta sobe, ele sai e ela desce.
  - A fila mora no prédio (`fila`, `fila_t`); a tela do terminal (`Terminal._fabrica`) lista os tipos, o que está
    na fila com o tempo que falta e o botão de tirar. O save guarda a fila de cada fábrica.
  - Os números ficam em `Num.TROPA` (a tabela da §41.1) e `Num.PREDIOS["fabrica"]`; os projetos Antiaéreo e
    Comando entraram em `Num.PROJETOS`.
- **Cada robô** (`Soldado`) pensa a cada 0,15 s: escolhe o alvo (ou o ferido, no reparador), anda até o lugar dele
  pela grade da base (`Base.caminho`, ou reto quando dá) e atira parado. Corre quando está longe ou voltando à base.
  Os vizinhos se afastam um do outro, para não virar um bolo.
  - Atirador: o risco do tiro. Pesado: o clarão e o estouro. Chama: o cone de fogo. Reparador: as faíscas da solda.
  - Antiaéreo: o míssil sobe das costas, curva e persegue o voador mais perto. Estoura ao passar a menos de um
    passo de qualquer voador (no começo só estourava no fim do caminho, e o zumbidor, a 11 m/s, já tinha saído).
  - O robô do Fagulha anda e mira como o nosso (`TropaVisual` com o `PoseTropa`); caído, faz a pose de pane.
- **A tropa** (`Tropa`): a ordem, o teto, a fila contada no teto, o nascimento na porta da fábrica e as notícias.
  Distribui os lugares: em arco atrás do robô (fileiras de 5) ou em roda em volta do ponto ou do prédio, sempre numa
  célula livre da grade (`Base.livre_perto`), para ninguém ficar dentro de um prédio.
  - O portão abre também para a tropa.
  - "Marcar" com a tropa a até 40 m vira "segurem a marca".
  - Prédio defendido que cai vira "segurar o lugar", com notícia.
- **A vista do drone:** a carta Tropa (com a miniatura de três robôs), as teclas `[` (fábrica) e T (tropa), os
  pontos de cada robô com a vida em cor, a bandeira da ordem e a roda em volta do prédio defendido.
- **Na tela:** a linha "tropa 9/16 · defende painel solar", com quantos estão na fábrica e quantos feridos.
- **Controles:** `ordem_seguir` (seta para cima / Z) e `ordem_segurar` (seta para a esquerda / B), com os ícones
  das teclas Z e B do pacote de ícones da Kenney que já estava em `bibliotecas`.

### 41.3 Como foi conferido

- **Bateria nova:** `godot --headless --path . -- --teste-tropa` (`TesteTropa`), numa base com muro, portão, torres
  e painéis. A última rodada deu:
  - fábrica: fila de 5 mais 3 na outra fábrica, teto 8 contando a fila; a pesquisa trava o chama e o antiaéreo;
    tirar da fila devolve o metal;
  - produção: 8 robôs; o primeiro andou 10 m e todos chegaram a até 5 m da frente do módulo;
  - ordens: seguir (todos a até 10 m do robô), segurar, marcar, defender uma torre pelo drone (todos a até 9 m dela,
    nenhum dentro de prédio), voltar à base;
  - luta no chão: 14 corredores mortos pela tropa, nenhum robô mordido;
  - voadores: 8 zumbidores mortos pela tropa, 3 deles por 3 mísseis do antiaéreo;
  - reparador: um painel de 60 para 135 de vida, pagando o metal do conserto; sara a tropa de graça;
  - um robô caído some; o save volta com os 10 robôs, a ordem e a fila;
  - uma horda de verdade (18 insetos, do norte), com a tropa segurando aquele lado: 13 mortos pela tropa, 1 robô
    caído.
  - Saída: `TROPA OK (12 feitos, 1 caídos, 13 insetos mortos pela tropa, 2 ordens)`.
- **As outras baterias:** `JOGO OK (5 ciclos em 605 s de jogo, 194 de metal entregue, 438 tiros das torres)`,
  `ETAPA2 OK (10 dados, 4 relatórios, estágio 2, chassi 1, 3 armas na roda)`, `ENXAME OK`, `ROBO OK (58 pontos)`,
  `INICIO OK`.
- **No PC:** a build de Linux (o `enxame` não mudou, o `.so` é o da §40) rodou a bateria numa pasta à parte, com o
  `user://` separado: `TROPA OK (12 feitos, 1 caídos, 14 insetos mortos pela tropa, 2 ordens)`. O jogo estava
  aberto lá; a build nova ficou como `.novo` e troca sozinha quando ele fechar (`relatorio-troca`).
- **Fotos:** `godot --path . -- --foto-etapa3` salva oito vistas em `tools/capturas/etapa3_*.png`: a fábrica, a tela
  dela, a tropa seguindo o robô, a luta, o chama, o antiaéreo com o míssil no ar, o reparador soldando e a vista do
  drone com a tropa defendendo um painel.
  - A primeira foto da fábrica mostrou a porta subindo acima do teto, como uma placa. Agora ela enrola para cima.
  - A primeira foto do antiaéreo saiu depois da briga, com os zumbidores já no chão. Agora ela espera o segundo
    míssil.
- **Erros achados no caminho:**
  - um erro de leitura do script (`weakref` sem tipo) travou a bateria sem fechar o jogo; agora a primeira coisa a
    olhar no registro é "SCRIPT ERROR";
  - o pesado voltava do save com 50 de vida (o padrão do atirador);
  - o lugar livre na roda comparava a altura junto e achava "longe" o que estava perto.

### 41.4 Falta

- **Jogar no PC** e ver se a tropa ajuda sem pedir controle miúdo: as ordens rápidas a pé, a carta Tropa no drone e
  a tropa no meio de uma horda grande.
- **Ajustar os números jogando** (a tabela da §41.1). Ainda não se sabe se 8 robôs pesam muito ou pouco contra as
  hordas do estágio 2.
- **Coisas vistas e deixadas para depois:**
  - a tropa atravessa os lagos andando (o caminho da grade só olha os prédios);
  - com a fila cheia, as notícias "pronto" vêm uma atrás da outra; talvez juntar;
  - mais de 16 robôs pede mexer no C++ do enxame (o máximo de presas é 32: o robô, os coletores e a tropa).
- **Se o robô também deve ter um conserto pago** (além de sarar sozinho): segue perguntado (§38.6).


## 42. A tela da fábrica, mais visual (2026-12-04)

O usuário viu a tela da fábrica (uma lista de texto) e pediu: "melhora esse menu dos robos, deixa mais visual".
Feito em `TelaFabrica`, no mesmo jeito das cartas do drone (§33):

- **As vagas da tropa:** um quadradinho por vaga do teto. Verde: de pé. Amarelo: ferido. Laranja vazado: na fila.
  Escuro: livre.
- **Cinco cartas lado a lado,** cada uma com a foto do robô (`Miniaturas`, "tropa_<tipo>": o robô sozinho, quase de
  frente, mirando), uma faixa na cor do tipo, o nome, o preço em ícones (o hexágono do metal, a gota da biomassa) e
  o tempo. O preço que falta fica vermelho. A carta que pede pesquisa sai escura, com o cadeado e o nome do
  projeto.
- **O quadro do robô escolhido:** o papel em etiquetas ("CHÃO", "SÓ NO AR", "CONSERTA PRÉDIOS"...), o texto e
  quatro barras em gomos: vida, fogo (dano por segundo; no reparador, a solda), alcance e rapidez. Embaixo, em
  verde, "põe na fila", ou em vermelho o motivo de não dar.
- **A fila desta fábrica:** o retrato de cada robô. O primeiro escurece de cima para baixo conforme fica pronto,
  com a barra embaixo (vermelha sem energia). Ao lado, quanto falta e o botão de tirar da fila.
- A tela se refaz sozinha quando um robô nasce, cai ou a pesquisa abre.
- O painel do terminal fica mais largo só na fábrica (1.120 px). Os botões das cartas entram na mesma lista do
  terminal (setas, mouse, ✕), e os testes acham a carta pelo nome.

Conferido: `TROPA OK` e `ETAPA2 OK` (as duas usam o terminal); fotos `etapa3_terminal` e
`etapa3_terminal_comeco` (o começo do jogo: chama e antiaéreo trancados, teto 8, o pesado sem biomassa). A build
foi para o PC com o jogo fechado (o usuário autorizou fechar).


## 43. Etapa 4: os rascunhos do andador pesado (2026-12-04)

O usuário pediu: "commit, push e faz rascunho da armadura da proxima etapa". A Etapa 3 foi para o commit 0d57fe3.
Os rascunhos ficam em `RascunhoArmadura`, com as fotos de `godot --path . -- --foto-armadura` (`FotoArmadura`) em
`tools/capturas/armadura_*.png` e a folha `armadura_folha.png`.

- **De onde vem o modelo:** feito por nós, como o GDD previa (§7). Os modelos da pasta `bibliotecas` ficaram de fora:
  - o pack da Quaternius (CC0) tem mechs magros e de outro jeito, nada de "pesado";
  - o `Mech_00` deixa usar em jogo, mas proíbe redistribuir o arquivo, e o repositório é público.
- **O que as três formas têm em comum:**
  - uns 6 m de altura, contra os 1,2 m do robô;
  - a metralhadora giratória e a caixa de foguetes (§7);
  - a escotilha nas costas, aberta para cima, com o berço do robô dentro;
  - a pintura da base: chapa clara com juntas, juntas escuras, laranja, listras de aviso e luzes azuis.
  - São peças paradas (caixas chanfradas e cilindros, como os prédios), sem esqueleto nem animação.
- **As três formas:**
  - **A · Bípede:** pernas de joelho invertido, a cabine em caixa com a frente em cunha. A metralhadora fica embaixo
    do lado direito, e os foguetes no ombro esquerdo. É a mais alta e a mais estreita.
  - **B · Gorila:** curvado para a frente, com pernas curtas e grossas e pés redondos de pisar. O braço direito é a
    metralhadora e o esquerdo é um punho quase no chão (para um golpe). Os foguetes vão em cima do ombro.
  - **C · Quatro patas:** um tanque que anda. O casco é baixo, com quatro patas abertas, e a torre em cima leva duas
    metralhadoras e duas caixas de foguetes. É a mais larga e a mais estável, uma "torre que anda".
- **Como o robô entra:** pelas costas, como diz a §7. No rascunho a escotilha fica a 3 a 4 m do chão e o robô sobe
  voando. A outra saída é a armadura se abaixar para ele entrar.

### 43.1 Falta

- O usuário escolher a forma (ou misturar). Depois vêm o esqueleto, o andar, entrar e ejetar, a luta, a sucata e
  o conserto.


## 44. O andador escolhido: o C, com 3 m (2026-12-04)

O usuário viu a folha da §43: "gostei do c. mas parece que o tamanho está muito desproporcional em comparação com o
nosso robo e os inimigos. acho que 3m estaria bom".

- **O C com 3 m** (`RascunhoArmadura` "quatro3"): não é o de 6 m encolhido pela metade, porque aí o robô não
  caberia. O casco tem 1,25 m de alto e a escotilha de trás tem 0,82 × 1,05 m: o robô de 1,2 m entra um pouco
  agachado, e a soleira fica a 1 m do chão.
  - A barriga fica a 0,65 m do chão, e as patas abrem até uns 4 × 3,4 m.
  - A torre leva as duas metralhadoras e as duas caixas de foguetes, em 55% do tamanho de antes.
  - A torre vai até 2,9 m, e a antena até 3,35 m.
- **A escala, nas fotos** (`--foto-armadura`, agora só o C): o robô, um corredor, um couraçado e um saltador ficam
  em linha com ele. A foto de frente usa lente fechada, para a perspectiva não enganar. Os insetos são de verdade,
  do enxame, parados no lugar (o tempo quase parado; o tempo zero gerava conta inválida na física).
  - O corredor, com as patas, passa de 2 m. O couraçado é tão comprido quanto o C. O robô bate na metade do casco.
  - A primeira foto põe o C de 6 m ao lado, para comparar.

### 44.1 Falta

- O usuário aprovar o tamanho. Depois vêm o hangar, o esqueleto e o andar das quatro patas, entrar e ejetar, as
  armas, a sucata e o conserto.


## 45. O C trabalhado: o andador no Blender (2026-12-04)

O usuário pediu: "cria uma versao mais trabalhada do robo c". O tamanho de 3 m da §44 ficou valendo.

- **Feito no Blender, como os insetos:** `tools/andador.py` monta o andador em código e exporta
  `assets/armaduras/andador.glb`, com 25 peças e uns 16,5 mil triângulos.
  - Para o jogo: `blender -b --factory-startup -P tools/andador.py -- exportar assets/armaduras`.
  - Para ver a forma antes, em quatro vistas com o robô ao lado: `... -- previa /caminho/folha.png`.
  - As medidas são as do rascunho "quatro3" (casco, escotilha, torre, quadris, joelhos e pés no mesmo lugar). Assim
    a escala que o usuário aprovou não muda.
- **O que ganhou de detalhe:**
  - **O casco:** a frente inclinada, o para-choque de empurrar com listras, as saias dos lados com a faixa laranja e
    os rebites, dois faróis azuis no peito, as luzes de trás, alças, duas chaminés com escudo de calor e a grade do
    motor. As caixas dos quadris ficam nos cantos, com a tampa laranja.
  - **A escotilha de trás:** a moldura listrada, a escadinha embaixo e, lá dentro, o encosto do berço e duas
    telinhas. A porta tem janelinha e alça, e abre para cima como uma asa: o robô entra embaixo dela.
  - **A torre:** é chanfrada, com a viseira azul, o escudo entre as armas, o olho de cima, a escotilha de cima, a
    antena, três lança-fumaça de cada lado e um baú atrás.
  - **As armas:** cada metralhadora tem seis canos com anéis, e cada caixa de foguetes tem seis bocas com as pontas
    laranja.
  - **As patas:** o quadril gira, a coxa tem um pistão embaixo, e a canela leva o amortecedor de mola. O pé é largo,
    de borracha, com três garras.
- **Pronto para mexer:** cada peça tem a origem na própria junta e vem na hierarquia certa:
  - o casco leva a porta, a torre e os quatro quadris;
  - a torre leva as armas (cada uma com os canos, que giram) e as caixas de foguetes;
  - cada pata desce do quadril para a coxa, a canela e o pé.

  O `Andador` (`scripts/jogo/andador.gd`) acha essas juntas pelo nome (`quadris`, `coxas`, `canelas`, `pes`,
  `armas`, `canos`) e já tem `abrir(quanto)` para a escotilha e `mirar(rumo, pitch)` para a torre. O andar das
  patas vem depois.
- **O acabamento é o da base:** o jogo troca os materiais do Blender pelos dele, pelo nome (casco, escuro, laranja,
  metal, listras, luzes, dentro, borracha).
  - A chapa da base desenha as juntas e a poeira no espaço do mundo. Numa peça que gira, elas escorregariam. Por
    isso o corpo da chapa foi para `chapa.gdshaderinc`: `chapa.gdshader` (os prédios, igual a antes) e
    `chapa_maquina.gdshader` (o andador) usam o mesmo código.
  - Na máquina, as juntas e a poeira ficam onde a peça está com a máquina parada, porque cada peça manda a sua
    posição (`repouso`). Assim elas grudam na peça quando a pata anda.
  - As coxas e canelas vão sem juntas de placa, porque as linhas cortariam essas vigas tortas de viés. O casco leva
    pouca poeira, porque as manchas do ruído são do tamanho de um prédio e, num casco de 2 m, pareceriam
    camuflagem.
- **As fotos** (`--foto-armadura`):
  - a versão nova ao lado do rascunho;
  - de frente, com o robô e os insetos parados em linha;
  - de trás, com a escotilha aberta e outro robô entrando;
  - de perto, a escotilha e a torre;
  - do alto.

  As manchas escuras no teto do casco são a sombra da torre e das metralhadoras. Sem as sombras do sol, elas somem.

### 45.1 Falta

- O usuário aprovar o visual. Depois vêm:
  - o hangar;
  - o andar das quatro patas (o pé fica no chão enquanto o corpo passa, uma pata de cada vez ou em diagonal);
  - entrar e ejetar;
  - as armas atirando (os canos girando);
  - a sucata e o conserto.


## 46. Como o robô cabe no andador: sentado ou deitado (2026-12-04)

O usuário viu a escotilha da §45, com o robô de pé batendo a cabeça na porta, e disse: "o nosso robo pode se
encolher pra caber no robo, ou deitar". O andador não muda de tamanho. Quem se ajeita é o robô.

- **Para entrar:** o robô tem 1,2 m e a escotilha tem 1,05 m. Ele entra abaixado (a postura "abaixado" do
  jogador) e passa por baixo da porta aberta.
- **As posturas novas** (`TropaVisual.posar`, com as juntas em `POSTURAS` pelo `sobrepor` do `ArmaduraVisual`):
  - **"sentado":** as pernas esticadas à frente, como nos móveis do Fagulha, e as mãos nos comandos. Fica com uns
    0,8 m de altura.
  - **"deitado":** reto, com os braços ao longo do corpo. Quem deita é o nó: de costas, a cabeça para a frente.
  - `assentar(y)` põe o ponto mais baixo do corpo na altura `y`, para ele sentar ou deitar em cima de alguma
    coisa.
  - A primeira tentativa foi "encolhido", com os joelhos no peito e os braços nas canelas. Com a cabeça grande do
    robô, parecia ajoelhado e curvado para a frente, então saiu.
- **As duas cabines, nas fotos em corte** (`--foto-armadura`, as duas últimas): o lado esquerdo do casco some
  (`Andador.cortar`, um plano no `chapa_maquina.gdshader`), e dá para ver a cabine por dentro.
  - **Sentado:** um berço com assento comprido e encosto inclinado. Na frente ficam o painel com duas telas e o
    manche.
  - **Deitado:** um catre de comprido com apoio para a cabeça na frente, e a tela no teto, em cima do rosto.
- **O que muda conforme a escolha:**
  - Sentado, a cabine precisa da altura que o casco já tem, que é 1,05 m por dentro.
  - Deitado, o robô ocupa só uns 0,4 m de altura. O casco poderia ficar mais baixo e mais comprido, mais
    parecido com um tanque. Essa mudança ainda não foi feita.
- As luzes do andador passaram a usar a chapa com brilho, no lugar do material simples. Assim elas também somem
  no corte.

### 46.1 A escolha: sentado (2026-12-05)

O usuário escolheu **sentado**. O casco fica como está, com 1,05 m por dentro. O robô entra abaixado, senta no
berço com as pernas esticadas à frente e pega o manche, de frente para as duas telas. A parte de dentro da
escotilha (o encosto do berço e as telinhas dos lados) já combina com isso.

Falta: o hangar, o andar das quatro patas, entrar e ejetar (a animação de abaixar, entrar e sentar), as armas, a
sucata e o conserto.


## 47. O andar das quatro patas (2026-12-05)

Com a cabine escolhida (§46.1), o andador ganhou o andar. Ele ainda não tem piloto: quem anda com ele são a
bateria e o vídeo.

- **Como um tanque, pesado** (`Andador.comando`: x vira, y vai para a frente ou para trás):
  - anda até 3,4 m/s para a frente e 1,6 m/s de ré. O robô anda a 3 m/s e corre a 9 m/s;
  - vira a 0,95 rad/s, parado ou andando;
  - acelera e vira devagar, como coisa pesada.
- **As patas andam em diagonal, duas de cada vez** (FE com TD, FD com TE):
  - cada pé fica cravado no chão enquanto o corpo passa;
  - quando fica 18 cm para trás de onde deveria estar, sobe num arco de 32 cm e cai adiante, no lugar de
    descanso mais meio passo (pelo andar e pelo giro);
  - a passada é mais curta quando ele anda depressa (0,42 s a toda, 0,62 s devagar);
  - parado, ainda acerta os pés que ficaram a mais de 6 cm do descanso;
  - cada pé que chega ao chão avisa (`pisou`), para a poeira, o som e o pisão nos insetos que vêm depois.
- **Cada pata se dobra até o pé:** a IK tem duas juntas. O quadril gira para o lado do pé, e a coxa e a canela
  dobram no plano da pata, com o joelho para cima. O pé fica nivelado com o casco.
  - Para isso, o tornozelo do modelo foi para o mesmo plano do quadril e do joelho (`tools/andador.py`). Ele mexeu
    uns 9 cm e ninguém nota.
  - Virando parado, a reta entre a saída e a chegada do pé cortava a curva por dentro, e a pata não dobrava
    tanto. No ar, o pé não chega mais perto que 1,15 m do quadril.
- **O casco acompanha o chão:**
  - a altura vem da média dos quatro pés, e a inclinação vem da frente contra trás e da esquerda contra a direita;
  - ele afunda 5 cm a cada passada e abaixa o nariz um pouco quando anda para a frente.
- **A bateria** (`--teste-andador`, sem janela): um caminho reto, virando andando, virando parado, de ré e
  parando. Ela confere, a cada quadro:
  - a IK fecha. O erro deu 0,000 m;
  - o pé cravado não escorrega e nenhum pé afunda no chão;
  - as diagonais se revezam, sem nenhuma repetida;
  - ele anda 25 m em 8 s;
  - parado, os quatro pés voltam ao descanso.
- **As fotos e o vídeo:**
  - `--foto-andador`: seis quadros de uma passada de lado, de frente, virando e de cima, na folha
    andador_folha.png.
  - `--video-andador`, com o Movie Maker da Godot: uns 12 s com a câmera seguindo. Os quadros viram uma WebP
    animada com o `img2webp`. O comando está no começo de `teste_andador.gd`.
- As fotos dele parado e em corte (`--foto-armadura`) continuam iguais: ele crava os pés no primeiro quadro e
  fica parado.

### 47.1 Falta

- o hangar;
- entrar e ejetar (abaixar, entrar, sentar; o tranco e o alarme quando ele cai);
- pilotar, com as teclas e a câmera de longe, e a torre mirando à parte do casco;
- as armas atirando, com os canos girando;
- o pisão nos insetos;
- a sucata e o conserto.


---

## 48. Os sons, a música e as cápsulas das torres (2026-12-05)

Ele mandou dois links e pediu: os sons dos insetos e dos tiros (as torres e os robôs da tropa "estão sem som"),
uma música de fundo, as cápsulas caindo das torres e o clarão na boca do cano.

### 48.1 Os dois links

- **Envato** ("Desert Canyon Fly Through", Rajibcou): é um vídeo de 8 s (ProRes 1080p, 380 MB), um voo sobre um
  cânion. Pede a assinatura do Envato. No jogo 3D não entra: o máximo seria um fundo de menu, e o nosso menu já
  é a nave na órbita (§30).
- **Sketchfab** ("Shooting Effect", ZenthosStudio): é um efeito pago, uma chama de tiro em malha, com 4,7 mil
  triângulos e texturas 4K. Não precisamos dele: o clarão sai das partículas da Kenney que já temos (CC0).

### 48.2 Por que estavam "sem som"

- **A torre:** tocava um "zap" de laser a -10 dB, um a cada dois tiros, cheio só até 8 m.
- **A tropa:** tocava a -16 dB, cheia só até 6 m. A 30 m a conta dá uns -30 dB, ou seja, nada.
- Os tiros do nosso robô sempre tiveram som (`Sons.ao_atirar`). Ficaram como estavam.

### 48.3 O que mudou

- **Os sons novos:** todos sintetizados por `tools/sons_etapa4.py`, só com Python, sem gravação de terceiros.
  - **Os tiros:** o estampido da metralhadora (`metralha_1` a `_3`) e o tilintar do latão (`capsula_1` a `_4`).
  - **Os insetos:** o chiado do enxame em laço (`enxame_loop`), as asas do zumbidor (`zumbido_loop`), a morte
    (`inseto_morre_1` a `_4`), o grito (`inseto_grito_1` e `_2`), a mordida (`mordida_1` a `_3`) e a bala na
    carne (`carne_1` a `_4`).
  - **A música:** `musica_calma` (64 s, ré menor, cordas, baixo, sinos com eco e vento) e `musica_horda` (32 s,
    120 bpm, bumbo, caixa, baixo frígio e acordes curtos, mais tensa na segunda metade).
  - Os laços fecham com uma emenda cruzada (`emendar`), sem estalo na volta.
- **A torre virou metralhadora:**
  - os dois canos se revezam, e o tiro sai da ponta do cano da vez;
  - cada tiro tem estampido, cheio até 14 m e ouvido até 160 m;
  - o clarão é novo (`EfeitosTiro.clarao_metralha`): a língua de fogo para a frente, uma estrela que encara a
    câmera (vista de qualquer lado), um miolo branco e uma luz curta;
  - a cada dois tiros sai uma fumacinha (`fumaca_boca`) e o impacto de bala, com faíscas, no lugar do anel de
    laser;
  - o risco laranja do tiro continua, mais fino.
- **As cápsulas** (`Capsulas`, um MultiMesh só por cena, até 400):
  - sai uma por tiro, pela janelinha nova do lado direito da cabeça (a caixa de munição fica à esquerda);
  - elas giram no ar, quicam até três vezes com o tilintar, deitam de lado e ficam 24 s antes de afundar;
  - quando enche, a mais velha dá lugar à nova.
- **A tropa** subiu de volume, e o som chega mais longe:

  | Robô | Antes | Agora | Cheio até | Ouvido até |
  |---|---|---|---|---|
  | Atirador (laser) | -16 dB | -5 dB | 12 m | 130 m |
  | Pesado (canhão) | -9 dB | -1 dB | 15 m | 190 m |
  | Chama | -11 dB | -4 dB | 10 m | 90 m |
  | Antiaéreo (míssil) | -12 dB | -4 dB | 11 m | 140 m |

- **Os insetos** (`SonsJogo`, um nó na cena do jogo):
  - **O chiado:** nasce do meio dos insetos que estão no chão a até 32 m da câmera. Fica mais alto quanto mais
    insetos houver e, cercado, vem de todo lado.
  - **O zumbido:** sai do voador mais perto (o enxame só vê quem está a mais de 1,5 m do chão).
  - **A mordida:** toca quando alguém é mordido (o robô, um coletor ou a tropa), no máximo umas 8 por segundo.
    O enxame passou a contar as mordidas (`EnxameNo.mordidas`).
  - **O acerto:** `SonsJogo.acerto` vem depois de cada tiro que pega num inseto (o nosso robô, as torres, o
    atirador da tropa). Se o tiro pega, toca a bala na carne; se mata, o estalo da morte e às vezes um grito. Na
    couraça do tanque a bala não entra, então a carne não toca.
  - **As mortes de área** (granada, canhão, chama, espada e míssil, em `SonsJogo.mortes`) dão uma morte só, mais
    alta quanto mais insetos morreram de uma vez.
- **A música:** fica por baixo de tudo, a -11 dB. Toca a calma, e quando a sirene começa a horda entra em 4 s,
  sempre do começo. Ela fica até a horda acabar e depois volta à calma.
- **O limite de vozes** (`Som.LIMITE`): no máximo 7 estampidos, 7 mortes, 6 cápsulas e assim por diante soando
  juntos. Acima disso, o toque novo não sai. Numa horda grande a mistura não vira um chiado só.

### 48.4 Os testes e as fotos

- **`--teste-jogo`** (JOGO OK), agora com o som e as cápsulas. Em 5 ciclos no Mac:
  - 438 tiros das torres, com 438 estampidos e 438 cápsulas;
  - 870 quiques no chão;
  - 215 balas na carne, 98 mortes com som e 7 gritos;
  - a música da horda entrou nas 5 hordas;
  - nenhuma mordida, porque ninguém foi mordido na bateria.
- **`--teste-tropa`:** TROPA OK.
- **`--foto-base --torre`** (uma opção da foto da base, sem bandeira nova): a torre atirando de perto. São
  quatro fotos: o clarão, as cápsulas saindo, a torre de trás e as cápsulas no chão.

### 48.5 Escolhas minhas, para ele confirmar jogando

- Os volumes, que só se acertam ouvindo. Com a câmera perto do robô, a música pode ficar baixa demais ou alta
  demais.
- A torre virou metralhadora com cápsula, mas o risco do tiro continua laranja, como antes.
- O chiado do enxame só cobre 32 m em volta da câmera.

### 48.6 Ideia: um impacto mais visceral (ele perguntou se dá; falta ele decidir)

Dá, e usando o mesmo gancho do `SonsJogo.acerto`, que já sabe onde a bala pegou e se o inseto morreu:

- **Na carne:**
  - um esguicho de gosma na cor da espécie, saindo para trás e para os lados do tiro;
  - gotas que caem com a gravidade;
  - na morte, pedaços de casca que voam e ficam no chão um tempo, como as cápsulas.
- **No chão:**
  - uma mancha de gosma (um decalque) que fica e some devagar;
  - a bala que erra levanta um tufo de terra na cor do bioma.
- **No muro e nos prédios:** faíscas e uma marca escura de bala.
- **No corpo:** um tranco no inseto acertado, que recua um passo e pisca. Isso fica no C++.
- **O custo:** tudo isso no mesmo esquema das cápsulas (MultiMesh com limite), para não pesar com centenas de
  insetos.


---

## 49. O impacto visceral dos tiros (2026-12-05)

Ele pediu a ideia da §48.6 inteira, "exceto a parte do inseto piscar de branco e ser empurrado". Então o
tranco e o pisca não foram feitos. O brilho laranja curto do golpe, que já existia desde a §28 (some em 0,25 s),
continua como estava.

### 49.1 O que entrou

- **A bala na carne** (`Visceral.acerto`, chamada de dentro do `SonsJogo.acerto`, então vale para o robô, as
  torres, o atirador da tropa e as armas do andador):
  - um esguicho de gotas na cor da espécie sai pelo outro lado do corpo, na direção do tiro;
  - umas gotas voltam pela entrada, e sobe uma névoa fina;
  - em quase metade dos acertos fica uma mancha no chão, adiante do inseto.
- **A couraça do tanque:** a bala não entra, e sai faísca em vez de gosma.
- **A morte**, de qualquer jeito (bala, granada, canhão, chama, míssil, pisão):
  - o C++ ganhou uma fila de mortes (`tirar_mortes`: onde e de que espécie), e o `EnxameNo` a lê a cada quadro;
  - sai um esguicho de gotas para cima com uma névoa;
  - voam de 3 a 6 pedaços de casca, que quicam e ficam no chão 18 s antes de afundar;
  - fica uma mancha grande embaixo, com de 1 a 3 respingos em volta.
- **A gosma de cada espécie:**
  - amarelo-esverdeada no corredor, no saltador e no rastejador;
  - âmbar no zumbidor;
  - oliva escura no couraçado;
  - verde ácido no cuspidor;
  - ferrugem no ferrão.
- **A bala que não pega em inseto** (`Visceral.bateu`, no fim do tiro do robô e das armas do andador): um raio
  curto descobre onde ela bateu.
  - **No chão:** um tufo de terra na cor do planeta, uns torrões e uma marca de bala.
  - **No muro e nos prédios:** faíscas e uma marca escura com trincas, virada para a parede.
- **As explosões perto do chão** (`Visceral.cratera`): granada, canhão do robô e da tropa e foguetes deixam a
  terra queimada.
- **A torre:** a faísca que ela fazia na carne saiu, porque agora a gosma faz esse papel.
- **As imagens:** a gosma (quatro manchas), as marcas de bala (quatro, duas com trincas) e a gota são feitas por
  código (`tools/texturas_visceral.py`, em assets/fx/visceral/), sem download.
- **O custo:**
  - manchas (até 360), marcas (até 240) e pedaços (até 300) ficam num MultiMesh cada; quando enche, o mais velho
    dá lugar ao novo;
  - as manchas apagam nos últimos 6 s de vida (45 s; as marcas, 40 s);
  - as partículas são nós, então têm teto: 6 levas por quadro, e nada a mais de 110 m da câmera;
  - manchas e pedaços têm teto de 60 por quadro, para uma granada no meio de uma horda não travar.

### 49.2 Os testes e as fotos

- **`--teste-jogo`** (JOGO OK) confere que:
  - a fila de mortes chega inteira, com o mesmo número do enxame;
  - cada morte vira gosma;
  - houve acertos, pedaços e manchas no chão.
- **Os números:** em 5 ciclos, 120 mortes, 458 acertos na carne e 536 pedaços.
- **As fotos:** `--foto-base --gosma` tira nove fotos:
  - um tiro nosso entrando num corredor sozinho;
  - outro morrendo, e o depois;
  - o chão depois de uma leva grande;
  - as marcas de bala no chão e no muro.
- **O C++ mudou:** a biblioteca do Linux precisa ser compilada de novo no PC antes da build.

### 49.3 Escolhas minhas, para ele confirmar jogando

- As cores da gosma por espécie.
- O tamanho das manchas: até 2,8 m na morte, porque os insetos de pernas abertas passam de 1,5 m.
- O tempo que tudo fica no chão.

### 49.4 A build do PC e do Mac (com a §50)

Ele pediu: "builda uma versao nova no pc e no mac com tudo disponível pra eu testar", e depois "ao terminar manda
build pro pc bazzite, pode fechar o jogo e reabrir".

- **Antes:** `--teste-andador`, `--teste-jogo`, `--teste-tropa` e `--teste-etapa2` passaram no Mac.
- **Mac:** `build/mac/RelatorioFinal.app`, com CREDITOS.md e LICENSE ao lado.
  - Ganhou a biblioteca de lançamento do enxame (`libenxame.macos.template_release.framework`, só arm64).
  - O app exportado rodou `--teste-jogo` sozinho: JOGO OK.
  - A assinatura é ad hoc. O `codesign --verify --deep --strict` reclama das duas bibliotecas, que estão no
    formato raso, sem `Versions/`. Isso só pesa numa cópia baixada: a feita aqui abre normalmente.
- **PC:**
  - Estava dormindo. Um pacote de Wake-on-LAN não o acordou, e ele voltou à rede quando foi ligado.
  - O enxame foi compilado de novo lá, por causa do `tirar_mortes`.
  - A build foi testada numa pasta à parte (`~/Builds/relatorio-final/novo`), com JOGO OK.
  - Depois, com o jogo fechado (estava aberto havia 54 min, e ele autorizou), ela foi copiada para
    `~/Games/RelatorioFinal`, e o jogo foi reaberto pelo atalho da Steam (`steam://rungameid/17401957420309151744`).
  - O save ficou com cópia em `relatorio.save.antes-20261205`. A versão do save continua 3, então ele abre.

## 50. O andador pilotável (2026-12-05)

Ele pediu: "coloca o robo mecha no jogo, depois builda uma versao nova no pc e no mac com tudo disponível pra eu
testar". O andador das §45 a §47 entrou na partida, pilotável e de graça desde o começo: não precisa destravar
nada. A build é da sessão principal; esta seção é só o andador.

### 50.1 Como fica no jogo

- **A vaga:** ele fica estacionado a sudeste da porta do módulo, de frente para o leste, com a escotilha (atrás)
  virada para a porta (`Base.vaga_andador`). O chão da vaga fica fechado para as obras e os coletores.
- **Entrar:** a até 3,2 m do meio dele aparece "△ / E entrar no andador". Em uns 2,4 s:
  - ele agacha (o casco desce 55 cm) e a escotilha de trás abre;
  - o robô vai até atrás dela, abaixa, sobe na soleira e some lá dentro (sentado, §46.1);
  - a escotilha fecha e o andador levanta.
- **A câmera:** continua seguindo o robô, que fica escondido dentro do andador e vai junto com ele. Com
  `CameraVoo.afasta` em 2, ela sobe e recua (a granada usa 1).
- **Pilotar:**
  - WASD / analógico esquerdo: frente, ré e virar, como um tanque (`Andador.comando`, §47);
  - a mira (mouse / analógico direito) gira a torre (2,4 rad/s) e sobe e desce as armas (de -26° a +34°), à
    parte do casco.
- **A metralhadora dupla** (R2 / botão esquerdo):
  - os canos giram 0,35 s antes da primeira bala;
  - depois saem 14 balas por segundo, revezando os canos, com 2 de dano cada (o corredor morre com 4), até 70 m;
  - cada bala faz `sim.segmento`, o risco, o clarão (`EfeitosTiro.clarao_metralha`), a fumacinha, o estampido
    (`metralha`) e uma cápsula para o lado de fora de cada arma (`Capsulas`);
  - na carne, `SonsJogo.acerto(self, r, de)` com a ponta do cano, e a gosma da §49 sai de lá;
  - a bala que não pega em inseto deixa a marca no chão ou no muro (`Visceral.bateu`).
- **Os foguetes** (L2 / botão direito):
  - sai um a cada 0,45 s, revezando as caixas, 12 no total; vazias, as duas enchem em 6 s;
  - cada um sai para a frente e um pouco para cima e faz a curva até a mira, a 42 m/s, deixando fumaça;
  - estoura no primeiro inseto, no chão ou no que for sólido: `sim.area` (16 de dano em 4 m),
    `EfeitosTiro.explosao`, `Visceral.cratera` e `SonsJogo.mortes`.
- **O pisão:** cada pé que crava (o sinal `pisou`) mata os insetos a até 1,1 m dele (40 de dano, um couraçado
  inteiro), com um baque grave e poeira.
- **O enxame:** pilotado, o andador vira a presa, com raio de 1,7 m. O robô sai do enxame (como quando está morto)
  e os grudados caem.
- **A vida:** o andador tem 800 (o robô tem 120). A tela troca a barra do robô pela do andador, com os foguetes e
  os botões, e o HUD do robô fica só com a mira.
- **Sair:** △ / E de novo. Ele para, agacha e abre; o robô sai pela escotilha e fica atrás dela, e a escotilha
  fecha.
- **Sem vida:**
  - há um estouro no casco, a escotilha fica aberta e o robô é jogado para trás e para cima;
  - o andador fica onde está, agachado, queimado e soltando fumaça, e não dá mais para entrar;
  - tentar de novo (depois da derrota) devolve ele inteiro à vaga.
- **Esbarrar:** o andador não passa da serra e não atravessa prédios, muros, ninhos e pedras. Quem esbarra é uma
  esfera de 0,95 m no casco; esbarrando, ele para.
- **O que fica desligado enquanto pilota:**
  - as armas do robô: todas já conferem `armadura.travado`, e o tiro.gd ficou como estava;
  - o andar do robô, o escâner, o drone e o uso dos prédios (o △ / E é do andador).
  - A ordem rápida da tropa continua valendo, e a tropa segue o andador.

### 50.2 Onde está no código

- **`scripts/jogo/pilotagem.gd`** (novo, `Pilotagem`): entrar, pilotar, as armas, o pisão, a vida, ejetar e
  esbarrar.
- **`andador.gd`:**
  - o agachar;
  - a ponta dos canos e a boca dos foguetes, e o giro dos canos;
  - o estrago: cópias dos materiais, só deste andador;
  - a interface de presa: `raio_presa`, `presa_ativa` e `levar_mordida`, que sai pelo sinal `mordido`.
- **`jogo.gd`:** cria a `Pilotagem`, põe o andador nas presas, liga o △ / E, trava o escâner e o drone e cuida do
  tentar de novo.
- **A tela:** a barra do andador e os convites em `hud_jogo.gd`; `HudTeste.so_mira` em `hud_teste.gd`.
- **O resto:** `vaga_andador()` em `base.gd` e as constantes `ANDADOR_*` em `num.gd`.
- **Por que ele não é a presa 0:** a ideia era trocar `enxame.robo` pelo andador. Mas o `EnxameNo` manda o raio
  0,45 para a presa 0 a cada quadro, e o `definir_raio_robo` não segura o raio maior.
  - Então o andador entrou como as outras presas (os coletores, a tropa), com o raio dele, e o robô escondido sai
    do enxame com `robo_ativo` falso.
  - Para os insetos dá no mesmo, porque o C++ trata todas as presas igual, e não precisou mexer no enxame.

### 50.3 Os testes e as fotos

- **`--teste-andador`** (ANDADOR OK): depois do andar (§47), ele pilota no jogo e confere:
  - o andador está na vaga, e o robô entra por trás;
  - dentro, o robô fica travado e escondido, o enxame passa para o andador, a câmera vai para longe e a
    escotilha fecha;
  - apertando o tiro dentro do andador, o robô não atira;
  - ele anda: 8,1 m em 3 s, com o robô junto;
  - a metralhadora num bando de frente: 57 balas, 49 acertos, 12 mortos e 52 cápsulas em 4 s, com a torre
    seguindo a mira;
  - os foguetes: 6 soltos, de 19 a 25 mortos (varia de uma rodada para outra);
  - cercado, ele é mordido e o robô não, e os pés esmagaram de 4 a 5 em 32 pisões;
  - ele sai (e fora o robô atira), e sem vida ejeta: o robô cai de pé e o andador destruído fica parado;
  - tentar de novo devolve ele inteiro à vaga.
- **`--teste-jogo`** (JOGO OK, 5 ciclos) e **`--teste-tropa`** (TROPA OK) continuam passando.
- **`--foto-pilotado`** tira oito fotos e a folha (`tools/capturas/pilotado_*.png`):
  - o robô entrando;
  - a metralhadora pela câmera do jogo (com a tela), de lado e de trás;
  - os foguetes no ar e estourando;
  - o robô ejetando e o andador destruído.

### 50.4 Escolhas minhas, para ele confirmar jogando

- De graça, desde o começo, e a vaga a sudeste da porta.
- Os foguetes no L2 / botão direito, e não no R1 / G da granada (no robô, sem granadas, ele avisa "sem
  granadas").
- A vida (800) e o dano das armas. O enxame só deixa três corredores morderem a mesma presa de cada vez, então,
  cercado, ele aguenta uns 50 s.
- A câmera mais longe (afasta 2).
- A metralhadora não esquenta e não acaba a munição.
- Sem conserto: a vida não volta sozinha e o estrago fica até tentar de novo.
- O andador não vai para o save: carregar a partida volta ele inteiro para a vaga.

### 50.5 Falta

- O hangar, a sucata e o conserto. (Feito na §66.)
- O som do andador: o passo é o `pouso_pesado` mais grave, mas o motor e o giro da torre não têm som. (Feito na
  §66.)
- A colisão das patas: só o casco esbarra, e os pés atravessam os muros. Num portão estreito ele passa raspando.
  (Os pés desviam desde a §66; o casco segue esbarrando como antes.)
- O robô sentado lá dentro: ele some ao entrar, porque a escotilha fechada não deixa ver.
- Talvez mais vagas de ataque para ele no C++, se ficar forte demais.


## 51. O estudo com △, o conserto pelo drone e os lugares novos (2026-12-05)

Depois do commit das §43 a §50 (35facf7, enviado ao GitHub), ele pediu três mudanças:

- "os itens de pesquisa, ao se aproximar mostrar botao triangulo pra iniciar a pesquisa (o robo estica o braço
  direito estilo tiro, mas ao inves de arma sai um raio de scanner quadriculado que fica se movendo enquanto
  estuda o objeto). isso custa alguns segundos e se o jogador mover o robo para a acao e perde o estudo."
- "consertar a base está dificil de entender como fazer, ao terminar uma hora e houver danos, perguntar ao
  jogador se quer pedir ao drone sair e consertar todos os danos. se houver robo consertador ele ja sai
  consertando automaticamente. pedir construção enquanto o drone estava consertando faz ele parar o conserto e
  construir e depois voltar a lista de consertos."
- "os modelos dos itens pesquisaveis precisa ser melhor trabalhado e ser visto de alguma forma ao longe pra
  chamar atencao do jogador, o brilho azul some."

Li "uma hora" como "uma horda".

### 51.1 O estudo de um lugar

- **O convite:** a até 5 m da borda de um lugar não lido (a caixa do modelo), com o robô de pé no chão, aparece
  embaixo, em azul, "△ / E estudar uma ossada grande".
- **O estudo:**
  - o robô vira de frente para o lugar e estica o braço direito como no tiro. A luva fica reta, a mão meio
    aberta, e a arma não sai;
  - do cano da luva (a junta `bocaD`) sai o raio: uma pirâmide aberta, quadriculada, com as arestas mais acesas.
    A grade corre da mão para o objeto, e a boca do raio passeia pelo objeto, de lado e de cima a baixo;
  - por cima do objeto, uma grade em quadrados de uns 40 cm, fraca no objeto todo e forte numa faixa que sobe e
    desce com o raio. Ela acende um pouco mais conforme o estudo avança;
  - uma luz azul na mão e outra onde o raio bate; um zumbido de escâner com bipes (`estudo_loop`);
  - os olhos do robô ficam em "foco".
- **A tela:** "ESTUDANDO UMA OSSADA GRANDE", a barra e "mexer o robô perde o estudo".
- **O tempo:** 3 s mais 0,05 s por dado. O de 12 dados leva 3,6 s; o de 70, 6,5 s.
- **O estudo se perde se:**
  - o robô andar mais de 45 cm, ou o analógico/WASD for mexido;
  - o jogador mirar, atirar, pular, voar, usar a espada, a granada ou sentar;
  - o robô sair do chão, cair, entrar no andador, abrir o drone ou o terminal.
  - Aí toca um bipe que cai (`estudo_perdido`) e a notícia diz "estudo perdido: o robô se mexeu". Os dados não
    entram e o estudo tem de começar do zero.
- **Mordida não interrompe:** o jogador decide se larga o estudo para lutar, e qualquer tiro já larga.
- **No fim:** os dados do lugar entram (vezes a leitura fina dos sensores 3), o farol apaga e toca o
  `escaneado`.
- **A onda do escâner** (seta para a direita / T) não lê mais os lugares: ela só cataloga as espécies e, se achar
  um lugar no alcance, avisa "uma sonda antiga a 34 m · chegue perto e estude: △".

### 51.2 O conserto depois da horda

- **A pergunta:**
  - no começo da calma, depois de uma horda, com a base ferida e sem reparador vivo, aparece no meio da tela um
    quadro: "A BASE TEM ESTRAGOS", o módulo em %, quantos prédios feridos e o metal do conserto, e "△ / E mandar
    o drone consertar tudo";
  - o quadro some sozinho em 15 s (é o "não"). Ele também some se o jogador abrir o drone ou se a base já estiver
    sendo consertada;
  - embaixo, uma linha lembra: "ou depois, a qualquer hora: visão do drone, carta Consertar". Quando o tempo acaba,
    a notícia repete: "a base ficou com estragos · conserte quando quiser: visão do drone, carta Consertar".
  - O ○ / C não serve de "não": no chão ele é a esquiva.
- **O drone consertando:**
  - ele voa de prédio ferido em prédio ferido: o módulo primeiro, depois o ferido mais perto dele;
  - para a uns 2,5 m acima do topo de cada prédio (o módulo é alto) e solda com o feixe azul, faíscas e o som
    da solda. Devolve 160 de vida por segundo, e o módulo inteiro leva 25 s;
  - paga o conserto aos poucos, ao mesmo preço de antes (0,02 de metal por ponto de vida, §38.4);
  - o desenho do estrago (as manchas queimadas) vai sumindo junto.
- **Obra no meio:** pondo um prédio enquanto ele conserta, ele larga o conserto, vai montar a obra e, acabada a
  fila, volta aos consertos. A notícia diz "o drone foi construir · depois volta aos consertos".
- **Sem metal:** ele para e avisa "o drone parou de consertar · sem metal: faltam X". Com tudo pronto, "o drone
  consertou tudo · X de metal".
- **Na tela:** embaixo da barra do módulo, "drone consertando: módulo · faltam 34 de metal".
- **A carta Consertar** (pedida depois: "se o jogador recusar o conserto da base apos horda, ter opção pelo menu
  de construção pra ele pedir pro drone sair e consertar a qualquer momento se houver danos"):
  - fica no menu de cartas da visão do drone, entre Tropa e Reciclar, com uma chave de boca verde e a tecla F;
  - embaixo do nome, o metal do conserto, "consertando" (com um ponto verde piscando) ou "sem estrago";
  - o quadro dela diz quantos prédios estão feridos, o módulo em %, o metal (e quanto há) e o que o clique faz;
  - com ela escolhida, o clique no chão (✕), ou clicar de novo na carta, manda o drone. Com ele já consertando, o
    mesmo clique faz ele parar ("o drone parou o conserto · gastou X; faltam Y"): o metal gasto fica no que foi
    consertado;
  - funciona a qualquer hora, na calma ou na horda. Sem estrago, ela diz "a base não tem estragos"; sem metal,
    "sem metal".
  - O atalho F / ↑ da visão do drone continua mandando o drone de qualquer carta (ele não para o conserto). A dica
    diz "F drone conserta (34)".
- **Com reparador na tropa:**
  - não há pergunta: os reparadores saem consertando a base inteira (o "mutirão"), sem a coleira da ordem;
  - eles vão ao módulo primeiro, depois ao ferido mais perto, e pagam como antes;
  - sem estrago ou sem metal, voltam aos postos. Na sirene da horda seguinte, voltam também;
  - a notícia diz "o reparador saiu consertando a base", e a linha embaixo do módulo diz "reparadores consertando
    a base".

### 51.3 Os lugares: os modelos

Um .glb por tipo em `assets/lugares/`, com a origem no chão, no meio do lugar. Cada lugar gira ao acaso
(semente fixa por lugar, então o mapa sai sempre igual).

- **A sonda antiga** (9,7 × 11,0 m, 5 m de altura, 14 mil triângulos): uma cápsula caída e tombada, com:
  - o escudo de calor queimado, o casco de 12 lados em painéis com a faixa laranja e os anéis de metal;
  - a escotilha com alça, os propulsores, as pernas e a luz vermelha que ainda pisca;
  - o mastro torto com a antena prato e uma asa solar quebrada caída de lado.
  - Fora dela: a outra asa solta, 11 placas espalhadas, o sulco que ela abriu na queda (dois barrancos com
    torrões) e o monte de terra na frente.
- **A ossada grande** (12,6 × 9,1 m, 4,9 m, 11 mil): 18 vértebras, 7 pares de costelas (algumas quebradas, com
  o pedaço caído), o crânio com as órbitas, as narinas, os chifres, as presas e os dentes, e ossos soltos.
- **O cristal de veio** (7,3 × 6,6 m, 6,4 m, 2,6 mil): uma base de rocha, o prisma grande e mais 11 em leque, 9
  lascas e 5 pedras. O cristal brilha roxo, mais na borda, num pulso lento, e tem uma luz roxa fraca no pé.
- **O ninho abandonado** (10,3 × 11,6 m, 4,3 m, 8 mil): um monte de terra cheio de calombos, com:
  - 6 bocas e o topo aberto, fundas e escuras;
  - um lado desabado, com 7 pedaços da crosta no chão;
  - 9 ovos quebrados (a casca tem lado de dentro) e 4 placas de carapaça.
- **A pedra marcada** (5,3 × 5,7 m, 7 m, 4,5 mil): um monólito lascado com 7 sinais que brilham em verde-água
  na frente (arcos, barras, pontos e anéis) e um traço comprido do lado, mais um pedaço caído com um sinal e um
  círculo de 10 pedras.
- **A poça de resina** (8,1 × 8,3 m, 1,9 m, 6,7 mil): uma poça de âmbar meio transparente, com:
  - uma rocha rachada de onde a resina escorre, e 6 pingos;
  - 16 bolhas, algumas estouradas;
  - 6 insetos presos e um grande afundando de patas para cima.

**Como foram feitos:**

- Cada material tem um nome no Blender (casco, metal, queimado, painel, laranja, luz_pisca, osso, cristal,
  rocha, terra, furo, casca, inseto, pedra, glifo, resina). O jogo troca pelo dele pelo nome.
- A sombra das dobras (a oclusão) vai pintada na cor dos vértices, e por isso eles não ficam chapados mesmo
  sem textura.
- O shader `lugar.gdshader` põe:
  - um ruído do mundo em três planos (a mesma textura do `Acabamento`);
  - a poeira do planeta, que sobe do chão e assenta no que olha para cima;
  - o brilho, o pulso, o pisca e a borda.
- A resina tem o shader dela, `lugar_resina.gdshader`: transparente, lisa, mais fechada de lado, com um brilho
  lento por dentro.

### 51.4 O farol

- **A faixa:** uma coluna de luz azul fina que sobe do lugar até `70 + 1,5 × dados` metros (a sonda de 32 dados
  fica com 118 m). Por ela sobem pulsos devagar, cada lugar num tempo.
  - Ela não some na névoa e tem uma largura mínima na tela (1,4 m de perto; de longe nunca fica mais fina que uns
    poucos pixels). Por isso se vê do outro lado do mapa, a 900 m ou mais.
  - O relevo tampa: atrás de um morro ela some.
- **A marca:** um losango que flutua 1,8 m acima do modelo, sempre virado para a câmera, balançando devagar. Ele
  também tem um tamanho mínimo na tela, então de longe é um pontinho no topo da coluna.
- **A luz:** uma luz azul fraca no pé, que só acende a menos de 200 m.
- **Com o robô perto:**
  - a faixa vai sumindo de 32 m até 18 m, para não tampar o modelo nem o estudo;
  - a marca fica: começa a baixar a 16 m e chega a um quarto da força a 6 m.
- **Lido:** o farol inteiro apaga (faixa, marca e luz) e o modelo fica. A volta da derrota acende de novo os que
  voltaram a não lidos (`Planeta.atualizar`, como antes).

#### Onde estão os lugares no código

- **`tools/lugares.py`** (novo): os seis modelos, feitos com bmesh, e a oclusão nos vértices. Para refazer os
  .glb:
  `/Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup -P tools/lugares.py -- exportar assets/lugares`.
  Com `-- previa <pasta>` sai uma folha dos seis no Blender, sem o jogo.
- **`scripts/jogo/lugares_visual.gd`** (novo, `LugaresVisual`):
  - `montar(tipo, v)`: o modelo e os materiais;
  - `farol(dados, alto, semente)`: o nó "Farol", com "Faixa", "Marca" e "Luz";
  - `acender(farol, lido, distância)`;
  - `preparar()`: a poeira do planeta nos materiais.
- **Os shaders** (novos), em `scripts/jogo/`: `lugar`, `lugar_resina`, `farol_lugar` e `marca_lugar`
  (`.gdshader`).
- **`planeta.gd`:**
  - monta cada lugar com a `LugaresVisual`;
  - mede a distância do robô a cada 0,2 s;
  - saíram o desenho antigo (as caixas, os cilindros e o farol azul de 500 m) e as constantes `FAROL_ATE` e
    `FAROL_SUMINDO`;
  - as chaves de cada lugar e as funções que o resto do jogo usa ficaram iguais.
- **`foto_lugares.gd`** (`--foto-base --lugares`): as fotos.

#### As fotos dos lugares

- **`godot --path . -- --foto-base --lugares`** tira 12 fotos e a folha (`tools/capturas/lugares_*.png`):
  - cada tipo de perto, com o robô a uns 13 m (a faixa já apagada, só a marca);
  - um lugar a 60 m (a faixa e a marca inteiras) e outro a 15 m, por trás do robô;
  - os faróis vistos da porta do módulo, em dois rumos, e do alto, a 260 m;
  - de longe: um ninho abandonado a 900 m, com a coluna dele e as dos outros no horizonte.

#### Escolhas dos lugares, para confirmar jogando

- **A mesma cor (azul) para todos os tipos.** Daria para pintar cada tipo de uma cor, mas aí precisa de uma
  legenda.
- **A altura da faixa conta quantos dados o lugar rende:** o mais alto vale mais.
- **De onde a faixa some (de 32 a 18 m) e a marca fica.**
- **Os 24 faróis acesos de uma vez.** Do alto o céu fica cheio de colunas. Se incomodar, dá para acender só os
  mais perto, ou só os de um rumo marcado.
- **O ninho abandonado lembra os ninhos de verdade da horda?** Ele é um monte de terra com bocas, os da horda
  são a "planta". Se confundir, dá para trocar a cor.
- **A luz vermelha da sonda pisca:** chama atenção de perto.

#### O que falta nos lugares

- Ver no PC, no Bazzite, o custo dos 24 modelos com luz própria. São uns 190 mil triângulos no total, e o Godot
  faz os níveis de detalhe sozinho ao importar.
- O lugar lido não muda de cara: o farol apaga e o modelo fica igual. Um sinal de "já lido" perto do modelo
  ainda falta.
- Um som para o farol (um zumbido baixo chegando perto) e algo na bússola ligado a ele.
- A história de cada tipo (§24) continua em aberto. Os modelos sugerem uma (a sonda que caiu, o bicho grande
  morto, os sinais na pedra), mas nada no texto amarra.

### 51.5 Onde está o estudo e o conserto no código

- **`scripts/jogo/estudo.gd`** (novo, `Estudo`):
  - o convite (`perto`) e o lugar mais perto pela caixa do modelo (`medida`, `distancia`);
  - `comecar`, `concluir`, `perder` e `cancelar`;
  - o raio (uma pirâmide de 4 lados em faixas, `_piramide`), a grade como `material_overlay` nas malhas do
    lugar, as luzes e o som.
- **Os shaders** (novos): `estudo_raio.gdshader` (a pirâmide) e `estudo_grade.gdshader` (a grade no espaço do
  mundo, projetada pelo lado de cada face, com a faixa).
- **O robô:**
  - `Armadura.estudo_alvo` (INF quando não estuda);
  - `ArmaduraVisual`: o corpo vira para o alvo, o ombro sobe ou desce até ele (`_elevacao_ate`), a luva fica
    reta e a mão meio aberta, os olhos em foco;
  - `Espera`: sem animação de espera no meio do estudo.
- **`jogo.gd`:**
  - cria o `Estudo`;
  - o △ / E primeiro responde a pergunta, depois o andador, depois o estudo, depois os prédios;
  - a pergunta no começo da calma (`pergunta_conserto`, `aceitar_conserto`) e o fim dela na sirene.
- **`escaner.gd`:** a onda só cataloga as espécies e aponta os lugares.
- **`base.gd`:**
  - `pedir_conserto`, `consertando`, `conserto_alvo`, `_proximo_conserto`, `_soldar` e `_fim_dos_consertos`;
  - no `_obras`, a obra vem primeiro e o conserto depois.
- **`predio.gd`:** `topo()` (a altura do desenho, para o drone) e `atualizar_estrago()`.
- **`tropa.gd` e `soldado.gd`:** `mutirao`, `comecar_mutirao` e `_ferido_na_base`.
- **A tela (`hud_jogo.gd`):** o convite e a barra do estudo, o quadro da pergunta e as linhas de quem conserta.
- **`vista_drone.gd`:** a carta "consertar" (`OPCOES`, `titulo()`, `_previa`, `_apertar`, o desenho em `_carta`,
  `_quadro` e `_icone_chave`); o F / ↑ chama o `pedir_conserto`. O `Base.parar_conserto()` para o drone.
- **`num.gd`:** `ESTUDO_ALCANCE` (5), `ESTUDO_TEMPO` (3), `ESTUDO_TEMPO_DADO` (0,05), `ESTUDO_FOLGA` (0,45),
  `estudo_tempo()`, `DRONE_CONSERTA` (160) e `PERGUNTA_CONSERTO` (15).
- **Os sons:** `estudo_loop` e `estudo_perdido`, em `tools/sons_etapa4.py`.

### 51.6 Os testes e as fotos

- **`--teste-etapa2`** (ETAPA2 OK) ganhou dois casos:
  - **o estudo:** a onda não lê o lugar; perto, o convite aparece; o estudo começa, e mexendo o robô no meio
    ele se perde, sem dados. De novo, parado, termina: os dados certos, o farol apagado, nenhuma grade esquecida
    nas malhas, e o mesmo lugar não estuda de novo. "estudo: um cristal de veio rendeu 18 dados em 3,9 s (um
    perdido ao mexer)";
  - **o conserto pelo drone:**
    - o fim da horda pergunta, e o sim manda o drone;
    - ele fecha o módulo antes do outro prédio e cobra o preço certo;
    - uma obra no meio faz ele largar o conserto e voltar depois;
    - o fim da pergunta sem resposta avisa da carta Consertar;
    - a carta manda o drone, o segundo clique para (e ele não solda mais), e sem estrago ela não manda;
    - sem metal, ele para.
- **`--teste-tropa`** (TROPA OK): o mutirão. Com reparador, a base ferida não pergunta. "mutirão: o reparador foi
  a extrator, a 46 m da ordem, e soldou 150".
- **`--teste-jogo`** (JOGO OK): confere que a base ferida perguntou depois de cada horda (a bateria ainda conserta
  na hora, para não depender do voo).
- **`--teste-andador`** e **`--teste-robo`** continuam passando.
- **`godot --path . -- --foto-base --estudo`** tira 12 fotos e a folha (`tools/capturas/estudo_*.png`): o convite,
  a tela estudando, o robô estudando de lado, de trás, de frente e o objeto com a grade, a pergunta, a tela com o
  drone consertando, o drone soldando o módulo e uma torre, e a carta Consertar escolhida e com o drone
  consertando.

### 51.7 Escolhas minhas, para ele confirmar jogando

- **O estudo:**
  - o alcance de 5 m da borda e o tempo (3 s mais 0,05 por dado);
  - a mordida não interrompe;
  - a onda do escâner não lê mais lugares, só aponta.
- **O conserto:**
  - a pergunta sem um botão de "não": ela some em 15 s;
  - a carta Consertar também para o conserto (o F / ↑ só manda);
  - a velocidade do drone (160 de vida por segundo);
  - o mutirão dos reparadores acaba na sirene;
  - o drone conserta também durante a horda, se pedido pela visão do drone.

### 51.8 Falta

- Jogar e aprovar o estudo, a pergunta e o drone consertando, e ver os faróis de longe.
- O que falta nos lugares está na §51.4, no fim.
- §38.6 ainda em aberto: se o robô deve ter conserto pago, além de sarar sozinho.


## 52. O primeiro retorno do andador: o tremor, a escada, o ○, a munição, a tropa e o volume (2026-12-05)

Ele jogou a build da §51 e começou pelos elogios: "adorei o robo mecha, movimentação, visual, a forma que o robo
entra nele, as armas, tudo ficou incrivel". Depois pediu:

- "depois que eu atirei usando o mecha, a camera fica tremendo mesmo quando paro de atirar."
- "acho que pode remover a escada atras do mecha, ja que ele abaixa pro robo entrar e sair."
- "quando aperto bolinha pra sair do menu da fabrica o robo usa evasão também."
- "precisamos de uma forma de repor munição do robo e mecha (granadas e misseis)."
- "acho que falta efeito de tiro nas armas dos robos aliados."
- "confere a altura do som das armas do mecha, robo, aliados e torres. eu concordo que o som de armas maiores
  devem ser mais altos, mas parece que os tiros do robo do jogador estao baixos."
- "os insetos mortos vao sumir em algum momento?"

### 52.1 O que mudou

- **A câmera tremendo:** o tremor da câmera é do robô (`Armadura.tremor`) e caía no passo dele, depois da trava.
  Pilotando, o robô fica travado, então o tremor parava no último valor e a câmera tremia para sempre. Agora ele
  cai no começo do passo (vale também no berço do cilindro).
- **A escada:** saiu do modelo (`tools/andador.py`, e o `assets/armaduras/andador.glb` exportado de novo). O andador
  se agacha para o robô entrar e sair.
- **O ○ que fecha a tela virava esquiva:**
  - o ○ é ao mesmo tempo o `ui_cancel` (fecha) e o `soltar` (esquiva). O robô lê o botão pelo estado, no passo de
    física, então o aperto que fechou a tela chegava a ele no passo seguinte;
  - agora o terminal (a antena, a Forja, o cilindro, a fábrica) e a pausa chamam `Armadura.engolir_soltar()` ao
    fechar: o robô ignora o ○ até ele ser solto.
- **A munição do robô, pelo módulo:**
  - a pé, a até 14 m do meio do módulo, o módulo repõe sozinho as granadas, os mísseis e os morteiros, um de cada
    vez (0,45 s cada), pagando só metal: granada 4, míssil 2, morteiro 3;
  - ele não gasta a reserva de um corpo novo (a mesma da visão do drone, §16);
  - a tela mostra, embaixo, "o módulo repõe granadas 5/9 · 4 de metal cada", em verde. Parado pela reserva ou sem
    metal, a linha fica laranja e diz por quê;
  - cada unidade faz um clique de engate (`municao_repor`, em `tools/sons_etapa4.py`);
  - a Forja continua vendendo os pacotes (com biomassa), e só ela faz os lançadores novos.
- **Os foguetes do andador:** as caixas só enchiam depois de vazias. Agora, 2 s sem soltar foguete, elas enchem um
  de cada vez (0,5 s cada: as 12 em 6 s). Vazias, a recarga de 6 s continua igual.
- **O tiro da tropa:**
  - o atirador ganhou o clarão na boca a cada tiro, um risco mais grosso, o brilho do acerto a cada dois tiros (era
    a cada três) e o som a cada 0,25 s (era 0,5 s), mais alto;
  - o antiaéreo ganhou o clarão e a fumaça na saída do míssil.
- **O volume:**
  - medi o RMS do começo de cada som e somei o volume no jogo. Perto da câmera, antes: a rajada do robô a -35 dB, a
    pistola a -25, o atirador da tropa a -25, a torre a -8 e a metralhadora do andador a -6;
  - agora cada arma do robô tem o seu volume (`Sons.TIRO_ARMA_DB`): a pistola fica em -16, a precisão em -14, o
    canhão em -13 e a rajada em -21 (mas são 12 tiros por segundo);
  - o andador baixou 1 dB (uns -7), a torre 2 dB (uns -10 perto) e o atirador da tropa subiu 5 dB (uns -20). A
    ordem ficou: o andador, a torre, a arma do robô, a tropa;
  - um limitador no Master (`Som.limitador`, teto de -0,5 dB) impede que a soma de muitos tiros estoure.
- **Os insetos mortos:** eles somem. A carcaça fica 10 min no chão (`CARCACA_VIDA`) e some; os coletores levam as
  que estão a até 70 m do módulo para o digestor (viram biomassa); e o chão guarda no máximo 1.500 (a mais velha dá
  lugar à nova). A gosma no chão fica 45 s, as marcas de bala 40 s e os pedaços de casca 18 s.

### 52.2 Onde está no código

- **O tremor:** `Armadura._passo`, logo no começo.
- **O ○:** `Armadura._soltar_preso`, `_soltar_agora()` (no lugar dos quatro `is_action_just_pressed("soltar")` e
  do ○ que desce no voo) e `engolir_soltar()`; chamado em `Terminal.fechar()` e `Pausa.fechar()`.
- **A munição:** `Jogo._repor_municao` (e `repondo`, `repondo_sem_metal`, `repondo_reserva`, `repor_municao`, que
  as baterias que contam o metal desligam); `Arsenal.municao_max()`; `Num.MUNICAO_RAIO`, `MUNICAO_PASSO` e
  `MUNICAO_PRECO`; a linha na tela em `HudJogo._convites`.
- **Os foguetes:** `Pilotagem._physics_process` e `Num.ANDADOR_REPOE_APOS` e `ANDADOR_REPOE`.
- **A tropa:** `Soldado`, nos ramos do atirador e do antiaéreo.
- **O volume:** `Sons.TIRO_ARMA_DB`, `Som.limitador()` (chamado no `Jogo` e no `Inicio`), e os toques do
  `Pilotagem`, do `Predio` (a torre) e do `Soldado`.

### 52.3 Os testes

- **`--teste-andador`** (ANDADOR OK): parado de atirar, o tremor da câmera cai; as caixas pela metade enchem (de 5
  para 10 em 3,8 s); e depois enchem de todo.
- **`--teste-etapa2`** (ETAPA2 OK) ganhou o `_municao`:
  - longe do módulo, nada; perto, as 8 granadas que faltavam em 3,6 s por 32 de metal; cheio, para;
  - sem metal, nada; só com o metal de um corpo novo, também nada (e a tela sabe por quê);
  - o ○ que fecha a antena não vira esquiva; solto e apertado de novo, esquiva. Esse caso falha sem a correção
    (conferi tirando a chamada do `Terminal.fechar`).
- O conserto pelo drone agora confere o preço pelo que o drone pagou (`Base.conserto_gasto`): um coletor entregando
  metal no meio já tinha feito a conta falhar uma vez.
- **`--teste-jogo`** (JOGO OK): o corpo novo sai no módulo e, perto dele, o robô repõe as granadas; a conta do preço
  do corpo agora desconta a munição (`Jogo.municao_gasta`).
- **`--teste-tropa`** e **`--teste-robo`** continuam passando.
- **`godot --path . -- --foto-base --estudo`** ganhou a 13ª foto: o módulo repondo as granadas, com a linha na tela.

### 52.4 Escolhas minhas, para ele confirmar jogando

- **A munição é automática perto do módulo**, sem botão: o △ perto do módulo já é do andador (a vaga é ao lado). O
  preço (granada 4, míssil 2, morteiro 3) e o raio de 14 m.
- **O andador não precisa voltar à base:** as caixas enchem sozinhas, devagar. Se ele quiser foguetes contados,
  repostos só na base, dá para trocar.
- **O volume** foi pela medida; o ouvido dele decide.
- **As carcaças ficam 10 min.** Dá para encurtar, ou fazer elas afundarem no chão no fim em vez de sumir de uma
  vez (isso pede mexer no C++ e recompilar o enxame).

### 52.5 Falta

- Jogar e ouvir: o volume novo, o tiro da tropa e a munição no módulo.
- Do andador (§50.5): o hangar, a sucata e o conserto, o som do motor e a colisão das patas.

## 53. O segundo retorno: o golpe sem cor, o giro das torres, a tropa que segue, o drone pousado e a música (2026-12-05)

Jogando a build da §51 de novo, ele pediu:

- "tira esse efeito do inseto mudar de cor quando é atingido pelo tiro."
- "melhora o giro das torres, está estranho quando ela gira pra atirar em inimgos em posição diferente."
- "quando aperto o botao pros robos aliados me seguirem eles ficam girando em volta do meu robo ao inves de se
  posicionarem proximos."
- "o drone pode ficar pousado enquanto nao esta trabalh."
- "não ouvi musica ambiente, nem efeitos sonoros do planeta. ainda vamos fazer isso?"
- E dois para a lista (53.4).

### 53.1 O que mudou

- **O golpe sem cor:** o inseto atingido não acende mais de laranja (o brilho da §28). Quem mostra o acerto agora é
  a gosma da §49. O shader segue recebendo o `v_golpe`, sem usar.
- **O giro das torres.** Antes a cabeça pulava de uma vez para o inseto mais perto a cada tiro. Com dois bichos em
  lados diferentes, ela piscava de um para o outro. Agora:
  - a cabeça gira com velocidade (`TORRE_GIRO`, 5 rad/s, mais devagar com pouca energia) e só atira com o cano a
    menos de 9° do alvo (`TORRE_FOLGA`);
  - ela segue o mesmo inseto enquanto ele vive e está no alcance. Só troca se outro chegar 2 m mais perto da torre
    (`TORRE_TROCA`).
- **A tropa que segue:**
  - Antes, a formação "seguir" se refazia atrás de onde a câmera olhava. Girar a câmera girava o círculo de postos,
    e os soldados corriam em volta do robô.
  - Agora a fila fica atrás de onde o robô veio. Ela só se refaz quando o robô anda 4,5 m (`TROPA_SEGUE_REFAZ`).
    Parado, girando a câmera, ninguém se mexe.
  - Com o robô parado desde o começo, a fila fica do lado onde a tropa já está.
- **O drone pousado:**
  - O módulo ganhou uma plataforma nas costas, por cima do vão entre os tanques: o disco escuro com a borda
    laranja, a cruz clara, quatro luzinhas azuis e duas escoras.
  - Sem obra nem conserto, o drone vai para cima dela, desce devagar e as hélices param aos poucos.
  - Com trabalho, ele sobe reto 4,5 m (`DRONE_SOBE`, sem atravessar o módulo) e só então vai.
  - A partida já começa com ele pousado.
- **A música:** ela tocava, mas baixa demais. Medi no motor de som:
  - a calma a -11 dB dava picos de -15 dB, o mesmo nível do motor do robô e do vento, e sumia;
  - subi para -5 dB (a da horda vai junto): agora fica uns 6 dB acima do motor e ainda abaixo dos tiros.
- **Os sons do planeta:** ainda não existem. Do mundo, hoje só há o vento do voo, o chiado e o zumbido do enxame
  perto e as mordidas. Ficou na lista (53.4).

### 53.2 Onde está

- **O golpe:** `scripts/enxame/inseto_corpo.gdshader`.
- **A torre:** `Predio._atirar`, com `_alvo_torre` e `_busca_t`, e `Num.TORRE_GIRO`, `TORRE_FOLGA` e `TORRE_TROCA`.
- **A tropa:** em `Tropa._process`, o "seguir" só refaz com o robô a mais de `Num.TROPA_SEGUE_REFAZ` da âncora.
  `Tropa._distribuir` põe a fila atrás de onde o robô veio. `Tropa.distribuicoes` conta as vezes, para o teste.
- **O drone:**
  - a plataforma: `Predio._plataforma_drone`, `Predio.POUSO` e `Predio.pouso()`;
  - o voo: `Base._obras`, com `pousado` e `_giro`, que roda as hélices;
  - os números: `Num.DRONE_SOBE` e `DRONE_POUSA`.
- **A música:** `SonsJogo.MUSICA_DB`.

### 53.3 Os testes

- **`--teste-tropa`:** com a tropa seguindo e o robô parado, a câmera gira 6 vezes. A formação não se refaz e
  ninguém anda mais de 1,5 m.
- **`--teste-etapa2`** ganhou o `_drone_pousa`:
  - sem trabalho, o drone pousa na plataforma e as hélices param;
  - com um poste na fila, ele decola reto (sem sair de lado enquanto está baixo), monta e pousa de novo.
- **`--teste-jogo`**, **`--teste-andador`** e **`--teste-robo`** continuam passando (53.5).
- A medida da música foi feita à parte, num script de sonda que não fica no projeto.
- **`godot --path . -- --foto-base --pouso`** tira 3 fotos: o drone pousado de perto, o módulo de costas com ele na
  plataforma e ele subindo para uma obra. A primeira foto mostrou uma hélice raspando no casco, então a plataforma
  foi 30 cm para fora (`POUSO.z` de -3,75 para -4,05).

### 53.4 A lista (pedidos para depois)

- **Posições da tropa pelo modo de construção:** "atraves do modo de construcao selecionar um ou mais robos pra
  definir onde devem ficar". Na visão do drone, escolher um ou vários soldados e marcar no chão onde cada um fica
  de guarda.
- **A tropa com as armas do robô:** "os robos aliados devem usar armas como o nosso robo, quando miram ou atiram a
  mao entra no antibraco e a arma sai, mesmo funcionamento pro robo que faz conserto". O mesmo mecanismo do robô do
  jogador: a mão recolhe no antebraço e a arma sai ao mirar ou atirar. O que conserta faz igual com a ferramenta.
- **Os sons do planeta:** o ambiente parado no chão (vento rasteiro, bichos ao longe, estalos das pedras), um por
  bioma, mais forte longe da base. Ele perguntou se ainda vamos fazer: sim, está aqui.
- **As mortes animadas** (pedido depois da build da §53): "criar animacoes melhoras pros insetos morrendo ao inves
  de apenas virarem corpos no chao de hma vez. pros robos aliados e do jogador tambem."
  - Hoje o inseto que morre vira carcaça no mesmo quadro, já no chão. Até o que voava aparece deitado de uma vez.
  - O pedido é um morrer que se vê: o bicho tomba (o que voa cai rodando), se debate um instante, as patas se
    encolhem, e só então ele vira carcaça.
  - Os soldados da tropa hoje caem direto na pose de pane, e o robô do jogador entra em pane e desaba. Os dois
    ganham uma queda de verdade: o tranco do golpe, os joelhos cedendo, as faíscas e a luz dos olhos apagando.
  - A morte do inseto mexe no enxame em C++ (a carcaça é dele) e pede recompilar.
- **Bug para checar: insetos presos atrás da horda** (anotado em 2026-12-05, depois da §61): "nao sei se em outros
  mundos acontece, mas no mundo de gelo vi frequentemente alguns insetos ficarem presos ou parados pra tras da
  horda e não conseguem ir ate a base pra atacar. o jogador precisa sair atrás deles pra finalizar a horda".
  - Visto no mundo de gelo, com frequência. Nos outros biomas, ainda não se sabe.
  - Uns poucos insetos param ou ficam presos atrás do resto e nunca chegam à base. Como a horda só termina com
    eles, o jogador tem que ir atrás deles.
  - A conferir: onde eles param (pedra, rampa, gelo, a borda do caminho até a base), se o mesmo acontece nos
    outros biomas, e se o enxame percebe quem ficou parado e o faz andar de novo.
  - **Visto de novo no alagado e consertado na §62:** lá os ninhos ficavam em ilhas sem caminho seco até a base. No
    gelo, as duas sementes testadas (111 e 222) não prenderam ninguém; o caso do gelo segue aberto.
  - **Consertado na §90 (a C1):** o enxame agora percebe quem ficou parado e o faz andar de novo (e, preso de
    vez, cavar e sair adiante); a bússola marca os últimos 5 da horda.
- **Erro nos logs: polígono inválido** (anotado em 2026-12-05, na §62.4, a pedido: "anota esse erro nos logs que
  citou pra concertar depois com a lista").
  - O log do jogo no PC (`~/.local/share/godot/app_userdata/Fagulha- Relatório Final/logs/`, a partida de
    2026-12-05 às 17:03) se repete com "Invalid polygon data, triangulation failed", vindo de
    `canvas_item_add_polygon`.
  - É um polígono 2D que o Godot não consegue dividir em triângulos: pontos repetidos, todos numa linha, ou um
    contorno que se cruza. Como se repete, deve ser desenhado a cada quadro.
  - Na tela não se vê nada errado; o desenho que falha só não aparece.
  - Os suspeitos são os `draw_colored_polygon` de `hud_jogo.gd` (as setas, os marcadores e a casa da bússola),
    `vista_drone.gd`, `tela_fabrica.gd` e `roda_armas.gd`. Uma conta que dá NaN na posição dos pontos também faz
    o polígono falhar.
  - Para achar: rodar o jogo no Mac com o log aberto e ver em que tela ele aparece; depois, pular o polígono com
    menos de 3 pontos distintos ou com área zero.
- **O som da metralhadora do andador** (anotado em 2026-12-05, na §66, a pedido): "o som da metralhadora no mecha
  soa estranho, porque uma arma desse tipo com tiro continuo deveria fazer som continuo tambem".
  - Hoje cada bala toca um estampido solto (`metralha_1` a `_3`), 14 por segundo, e o resultado soa picado.
  - A ideia: um laço contínuo enquanto o gatilho está apertado, com um começo (os canos girando), o miolo em laço e
    uma cauda ao soltar (os canos parando). Os estampidos soltos ficam só para os tiros vistos de longe.
- **O calor da metralhadora do andador** (anotado junto, a pedido): "coloca um marcador de calor nessa arma como
  temos na rajada do robo, mas com um limite de temperatura maior pra condizer com o equipamento no mecha".
  - Uma barra de calor na tela da máquina, como a da rajada do robô (`Armadura.calor`, de 0 a 100, que trava a
    arma ao superaquecer).
  - O limite maior: a metralhadora do andador aguenta atirar bem mais tempo que a rajada antes de travar, e esfria
    sozinha. Os números ficam para acertar jogando.
- **A tela branca depois do pouso** (anotado em 2026-12-05, na §66, a pedido): "depois que o modulo desce no
  planeta fica uma tela branca por alguns segundos, melhorar isso".
  - A suspeita, ainda não conferida: no pouso, a descida fecha uma cortina da cor da névoa do planeta, clareada
    (`descida.gd`, `Mundo.atual.nevoa.lightened(0.35)`), que fica quase branca. Debaixo dela o jogo monta a cena.
    Só o terreno de 2 km leva uns 5 s no Mac ("TERRENO: Terrain3D de 2048 m montado em 5273 ms"), e os shaders
    compilam nos primeiros quadros. A cortina só abre depois (`Cortina.abrir`).
  - Caminhos: uma cortina escura com a poeira do pouso e um aviso de que está montando; ou montar o terreno
    durante a descida, para a troca ficar curta. Medir no PC quanto tempo a tela fica parada.
- **A animação do Continuar** (anotado em 2026-12-05, na §72, a pedido): "quando o jogador escolher continuar na
  tela inicial, a animaçao deve ser diferente da de um jogo novo".
  - Hoje os dois botões chamam a mesma descida (`inicio.gd`, `_descer`, e depois `descida.gd`). No Continuar, o
    módulo desce do céu e pousa de novo, mas a base dele já está no chão desde a partida salva. Só o Novo jogo tem
    antes o salto até o planeta novo ("NOVO DESTINO").
  - O pedido é uma entrada própria para quem volta, que não pareça um pouso. Uma ideia, a escolher depois: a
    câmera sai da órbita e desce direto sobre a base já montada (o muro, as torres, as luzes acesas), com um
    aviso de contato retomado ("sinal da base · horda 7"). Sem o módulo caindo, a câmera termina atrás do robô.
- **Um mapa um pouco maior, sem ser um quadrado perfeito** (anotado em 2026-12-05, depois da §72, a pedido):
  "aumentar o mapa mais um pouco e nao ter formato quadrado perfeito".
  - Hoje o terreno é um quadrado de 2.048 m (`Mundo.LADO`, Terrain3D). Dentro dele, a serra fecha uma área quase
    redonda: o pé dela fica a 860 m do módulo, 55 m a mais ou a menos conforme a direção (`SERRA_R` e
    `SERRA_VAR`). O território da base e da horda vai até 470 m (`Num.TERRITORIO`).
  - O pedido: mais chão para andar, e uma borda de forma irregular. A serra pode variar muito mais com a direção:
    vales que entram fundo, braços que avançam, um lado bem mais longe que o outro, sorteado por planeta.
  - A conferir antes: onde ele viu o quadrado (do alto, na borda do terreno de 2 km, ou na visão do drone). E
    quanto o terreno maior custa para montar, porque o de 2 km já leva uns 5 s no Mac (o item da tela branca, acima).
- **Explosões maiores, na mesma proporção** (anotado junto, a pedido): "aumentar (proporcionalmente) a explosao
  dos projeteis explosivos".
  - Os raios de hoje:
    - o robô: o morteiro 9 m, a granada 7 m, o canhão 5 m e os mísseis 4,5 m (`arsenal.gd`, "area");
    - o andador: os foguetes 4 m;
    - o cerco: os morteiros 5 m e o canhão 3 m (`Num.*_AREA`).
  - O pedido é multiplicar todos pelo mesmo tanto, para cada arma continuar maior ou menor que as outras como
    hoje. O desenho do estouro (`EfeitosTiro.estouro`) já segue o raio do dano: o clarão, a bola de fogo, o anel
    de choque, a fumaça e a marca de queimado crescem juntos. O tanto fica para acertar jogando. Uma ideia para
    começar: ×1,5.
- **O robô sem voo, no desenho mais maduro** (anotado em 2026-12-06, depois da §79, a pedido; **feito na §138**: o voo
  saiu e os jatos ficaram só no pulo duplo): "com as maquinas
  mecha e voador, o robo voar perde sentido e deixaria as maquinas quase desnecessárias pra locomoção".
  - Hoje o robô voa a 18 m/s com os propulsores (o X), com o calor cheio em uns 3 min de voo reto (§6.1).
  - As máquinas são mais lentas: o leve anda a 8 m/s (13 na potência máxima, §69), o andador e o cerco bem menos,
    e o caça cruza a uns 25 m/s (§78.6). Voando, o robô chega a quase todo lugar antes das máquinas de chão.
  - Entra quando formos retrabalhar o desenho dos robôs para ficar mais maduro (o item H9 do plano). Um caminho: o
    robô perde o voo, ou fica só com um voo curto (o pulo com os propulsores, um planar). Assim o caça é o jeito de
    voar, e as máquinas, o de ir longe.
  - A conferir junto, o que hoje depende do voo do robô:
    - o zumbidor, que caça quem voa;
    - chegar aos lugares de estudo nas serras;
    - passar por cima dos muros.
- **Um prédio para as máquinas** (anotado junto, a pedido): "nao gostei dos hangares soltos pras maquinas, quero
  uma construção nova dedicada a elas".
  - Hoje cada máquina tem a sua vaga solta: as duas com o guindaste no costado do módulo e a do leve ao norte
    (§66, §68 e §71). O caça e o buggy (§79) pediriam mais duas.
  - O pedido é uma construção nova, só delas, que o drone constrói como os outros prédios. Ela guarda as máquinas,
    monta as compradas, conserta e rearma. É o que a §7 chamava de hangar.
  - Como é forma nova, vale a regra da §55: uma folha 2D com 3 caminhos antes do 3D.
  - Depois, o buggy e o caça são construídos nele: "depois quero a construção desses veiculos e caça atraves do novo
    predio" (2026-12-06, junto com a escolha do desbloqueio, §80).
- **O menu de construção** (anotado junto, a pedido): "o menu de construcoes e selecao do modo construção nao esta
  bom, apenas itens em baixo nao está intuitivo".
  - Hoje, na visão do drone, o que se constrói é uma fileira de 21 cartas embaixo da tela, com os títulos dos grupos
    em cima delas e uma tecla por carta.
  - Entra quando formos trabalhar nos menus (o bloco G do plano). Só reagrupar as cartas (a G6 como estava) não
    basta: a tela de construção muda de forma.
  - Antes de mexer, um rascunho da tela com 3 caminhos, para ele escolher.
- **O lança-mísseis fora da roda** (anotado em 2026-12-06, depois da §91, a pedido): "eu desbloqueei o lanca
  misseis no robo mas ele nao aparece na roda de selecionar armas". É o item C8 do plano.
- **O planeta volta a ser sorteado** (anotado junto, a pedido): "remover opcao de planeta/bioma pro jogador escolher
  e voltar pro aleatorio". A escolha veio na §40.2; o Novo jogo volta a sortear o planeta. É o item C9 do plano.
- **A mente transferida para as máquinas** (anotado em 2026-12-06, depois da §132, a pedido, §133): "o robo não
  entra nos veiculos (mechas e caça), ele transfere momentaneamente a mente dele, hiberna onde esta e passa a
  controlar o veiculo. se o veiculo for destruído o robo reativa onde estava ao entrar. os veiculos precisam
  conseguir escanear objetos como o robo. isso pode simplificar o proprio modelo dos mechas que nao precisam ter
  onde o robo fica guardado nem controles extra de camera pq o robo esta la."
  - O que muda: o robô fica parado no chão onde estava (hibernando, e os insetos podem pegá-lo?) e volta a ele
    quando a máquina cai. Hoje ele some dentro da máquina e sai por perto quando ela cai.
  - A H8 (o robô sentado na máquina) deixa de existir; as capotas, a cabine e a escada do andador, do leve e do
    cerco podem sair dos modelos, e as câmeras das máquinas não precisam mais mostrar o robô dentro.
  - As máquinas leem como o robô: os sensores da §133 já apontam em volta da máquina pilotada; falta o estudo (△
    perto de um lugar ou de uma carcaça, §134) de dentro dela.
  - Entra com a H9 ou logo depois, já que muda os modelos das máquinas.
- **Os robôs aliados** (anotado junto, a pedido): "quando for reimaginar os robos aliados, tenho um rascunho de
  sugestões pra te enviar". A H9 espera o rascunho dele antes de seguir da folha da §130. Chegou na §134
  (`docs/rascunhos/h9_robos_utilitarios_dele.jpg`): robôs utilitários de quatro patas, não humanoides. Ele escolheu
  o U2 da folha da §134, feito na §135.
- **O robô numa versão mais adulta** (anotado em 2026-12-06, a pedido, §135): "me da fotos do nosso robo hoje, vou
  fazer um rascunho de uma versao mais adulta". As fotos foram (`--foto-robo`). O rascunho chegou e virou o RECON-01
  (§136), o robô do jogo.
- **Os menus e o HUD novos** (anotado em 2026-12-06, a pedido, §134): "me envia depois fotos de todos os menus e
  hud, vou criar rascunho pra refaze-los tambem". As fotos saíram na §134 (`bash tools/fotos_telas.sh`); a G6 (a
  tela de construção, §132) e o resto das telas esperam o rascunho dele.
- **O som de telefone tocando ao carregar no planeta** (anotado em 2026-12-07, depois da build da §140, a pedido):
  "tirar esse som de telefone tocando quando carrega o jogo no planeta".
  - O suspeito, ainda não conferido: a entrada de quem volta pelo Continuar (`entrada_volta.gd`, a J2) toca o
    `transmissao` (`Som.ui("transmissao", -8.0)`), uns bipes de rádio que podem soar como telefone.
  - A conferir antes: se ele ouve no Continuar, no Novo jogo ou nos dois. No Novo jogo, os sons da descida e do
    pouso (`descida.gd`) e os primeiros avisos da base também entram na conta.
- O que já estava: o hangar, a sucata e o conserto do andador, o som do motor dele e a colisão das patas (§50.5).
  Feitos na §66.

### 53.5 Falta

- Jogar e conferir: o giro das torres, a tropa seguindo, o drone pousando e a música mais alta.


## 54. Os rascunhos de mais duas armaduras: o assalto e o cerco (2026-12-05)

Depois de jogar a build da §53 ("ficou bom"), ele pediu: "cria rascunho de mais 2 tipos de mecha". Pediu também as
mortes animadas para a lista (§53.4).

- **Quais:** as duas classes seguintes da §7, na ordem de chegada: o **assalto** (furar a horda) e o **cerco**
  (virar torre). A caça, a última, fica para depois.
- **Na escala do andador:** a §7 pede 5 e 7 m, mas na §44 o andador de 6 m ficou grande demais perto do robô e dos
  insetos e desceu para 3 m. Os dois novos já nascem nessa escala, com a cabine onde o robô senta (§46) e a escotilha
  nas costas.
- **O jeito é o da §43:** peças simples (caixas chanfradas e cilindros, a pintura da base) em `RascunhoArmadura`,
  paradas, sem esqueleto nem animação. Depois da escolha, a versão trabalhada vai para o Blender, como o andador
  (§45).

### 54.1 D · Assalto

- **A forma:** um bípede leve de joelho invertido (o joelho para a frente, a canela para trás, o pé de três dedos),
  inclinado para a frente como quem corre. Tem uns 2,5 m até o sensor (a antena chega a 2,9 m), e é o mais estreito
  dos três.
- **A cabine:** a cápsula do tronco, com o para-brisa e o visor azul na frente e o sensor com o olho em cima.
- **As armas:**
  - no braço esquerdo, a lâmina: 1,2 m de aço claro com o fio aceso (aquecida), aberta para fora e com a ponta para
    baixo;
  - no direito, o lança-chamas embaixo do antebraço, com a chama piloto e uma lâmina curta recolhida em cima;
  - o tanque fica atravessado embaixo das costas, e a mangueira passa pelo costado.
- **O salto:** dois jatos grandes nos ombros, de bocal para baixo e para trás, e um pequeno em cada panturrilha.

### 54.2 E · Cerco

- **A forma:** um casco largo (1,85 × 1,2 × 2,2 m) em duas pernas grossas de joelho para a frente, com o pé redondo
  de pisar. A torre fica em cima e vai até uns 2,9 m (a antena, 3,4 m).
- **As armas:**
  - o canhão comprido, saindo 2,6 m da frente da torre;
  - quatro tubos de morteiro atrás, deitados para trás enquanto ele anda.
- **Ancorado** (a segunda forma, `cerco_ancorado`), é aqui que ele vira torre:
  - as quatro escoras dos cantos, que andando ficam recolhidas no costado, abrem até o chão (1,85 m para fora) e
    cravam a ponta;
  - o casco desce 28 cm;
  - o canhão sobe uns 11°, e os morteiros viram para a frente, apontados para o alto.

### 54.3 As fotos

`godot --path . -- --foto-armadura --novas` (`FotoArmadura.fotografar_novas`) tira 9 fotos em
`tools/capturas/mechas_*.png` e a folha `mechas_folha.png`:

1. a fila com os nomes: o andador (a versão do Blender, para comparar), o assalto, o cerco e o cerco ancorado, com
   dois robôs, um corredor e um couraçado para a escala;
2. o assalto de frente, de lado (a lâmina e a inclinação) e de costas (a escotilha, os jatos e o tanque);
3. o cerco andando, o cerco ancorado, o cerco de lado e o cerco de costas (a escotilha e os morteiros deitados);
4. os quatro vistos do alto.

Na primeira rodada a lâmina do assalto, escura e reta para a frente, parecia um cano de arma, e a mangueira
atravessava as costas. Na segunda, a lâmina ficou de aço claro com o fio aceso, aberta para fora e para baixo, e a
mangueira passou para o costado.

### 54.4 Falta

- ~~Ele escolher~~: ele viu as fotos e respondeu "nao gostei". Os dois ficaram de lado (o código segue em
  `RascunhoArmadura`, só para as fotos), e a escolha passou para os rascunhos 2D da §55.
- Depois, como no andador: a versão trabalhada no Blender, o esqueleto e o andar, entrar e sair, as armas de
  verdade (a lâmina, o lança-chamas, o salto com jatos; o canhão, os morteiros e o ancorar), e o hangar.


## 55. Os rascunhos 2D: três caminhos para o assalto e três para o cerco (2026-12-05)

Ele viu os rascunhos 3D da §54 e respondeu: "nao gostei. faz rascunho 2d pra discutirmos antes de criar o rascunho 3d
pra agilizar". Daqui para a frente, uma armadura nova passa primeiro por um desenho plano, que se refaz em minutos;
o 3D só vem depois da forma escolhida.

- **Como:** `tools/rascunhos_2d.py` desenha em SVG, com a pintura da base, o robô de 1,2 m e uma régua de meio em
  meio metro do lado de cada opção. O PNG sai pelo Chrome sem janela (nada baixado). Rodar
  `python3 tools/rascunhos_2d.py`; as folhas ficam em `tools/capturas/rascunho2d_assalto.png` e
  `rascunho2d_cerco.png`.
- **Três caminhos por classe**, bem diferentes entre si (e dos da §54), para ele apontar o que gosta. O assalto
  aparece de frente e de lado; o cerco, de lado, andando e ancorado (ancorar é o que ele tem de próprio).

### 55.1 Assalto (furar a horda: lâminas, lança-chamas, rápido, salto longo)

- **D1 · Raptor:** corpo deitado em duas pernas de ave, como um pássaro correndo; o robô vai deitado dentro. Duas
  foices de lâmina na frente, com o fio aceso, e as chamas no queixo. O rabo é o jato do salto e o contrapeso. Entra
  por uma escotilha em cima, nas costas.
- **D2 · Cavaleiro:** humanoide em pé, uns 2,9 m, o robô sentado no peito. Espada longa no braço esquerdo, manopla de
  chamas no direito, mochila com dois jatos. A mochila abre e o robô entra pelas costas.
- **D3 · Patinador:** agachado, com três rodas em cada pé: desliza em vez de andar, o mais rápido no plano. Uma
  lâmina em cada antebraço, dois bicos de chama no peito, dois jatos nas costas para pular muro e buraco.

### 55.2 Cerco (virar torre: canhão e morteiro, ancora no chão)

- **E1 · Tartaruga:** casco em cúpula em quatro pernas curtas, o canhão saindo da frente. Ancorado, recolhe as pernas,
  assenta no chão, crava as garras e ergue a torre num mastro: o canhão no alto e os morteiros atrás. Vira uma
  casamata.
- **E2 · Escorpião:** corpo baixo em seis pernas curtas; o rabo, em gomos, leva o canhão por cima das costas.
  Ancorado, abre as pernas, baixa o corpo, crava as pontas e arqueia o rabo para a frente; os morteiros ficam na base
  do rabo. Lembra os insetos, o que pode ser bom (o robô usa a arma do inimigo) ou ruim (confunde na horda).
- **E3 · Esteiras:** lagartas embaixo e um tronco de robô em cima, um centauro de lagarta: não anda, rola. O braço
  direito é o canhão e a bateria de morteiros vai nas costas. Ancorado, baixa as pás na frente e atrás, inclina o
  tronco e abre os morteiros.

### 55.3 Falta

- ~~Ele escolher um caminho de cada classe~~: ele respondeu com outro rumo, o aracnídeo de seis patas (§56).


## 56. O aracnídeo de seis patas: o andador C com seis patas mecânicas (2026-12-05)

Ele viu as folhas da §55 e pediu: "faz um design baseado no aracnídeo que ja temos, mas 6 patas mecanicas". O
aracnídeo que já temos foi lido como o andador C (§44 a §47), a "torre que anda" de quatro patas. Ele não disse
para qual classe; por isso os três caminhos cobrem o andador de seis puro, o cerco e o assalto.

- **A folha:** `python3 tools/rascunhos_2d.py seis` gera `tools/capturas/rascunho2d_seis_patas.png`. Cada
  caminho aparece de lado (com o robô de 1,2 m), de cima e numa terceira vista: a de frente, a ancorada ou a do golpe.
- **O que vem do C, nos três:** a chapa clara com a saia laranja, as juntas escuras com o miolo laranja, a coxa com
  o pistão, a canela com a faixa laranja e a mola, e o pé de borracha com três garras. Também os faróis azuis e as
  listras de aviso.
- **O desenho é em 3D simples:** cada pata é um quadril, um joelho e um tornozelo no espaço. A folha projeta esses
  pontos nas três vistas, então as vistas batem entre si.

### 56.1 Os três caminhos

- **F1 · O C de seis:** o andador que já temos, 0,8 m mais comprido (3,2 m de casco), com um par de patas no meio.
  As patas, os pés e a torre (duas metralhadoras e duas caixas de foguetes) são os do C.
  - Anda em tripé: a pata da frente e a de trás de um lado vão com a do meio do outro, e há sempre três pés no chão.
    De cima, os dois tripés aparecem tracejados.
  - Entra sentado pela escotilha de trás, como no C.
- **F2 · O cerco de seis:** o casco do C, mais comprido (3,7 m) e mais baixo, com a frente de aríete. As patas são
  15% mais grossas.
  - Leva um canhão longo na torre e seis morteiros atrás, deitados para andar.
  - Ancorado: deita a barriga no chão, abre as seis patas bem para fora, crava os pés e levanta os morteiros. De
    cima, o lugar onde os pés pisam ancorado aparece tracejado.
- **F3 · A saltadora:** o lado aracnídeo dos insetos com as peças do C.
  - O casco é curto (2,5 m) e baixo, e os joelhos ficam bem acima dele.
  - As duas patas da frente terminam em lâmina de aço com o fio aceso. Ela anda nelas e, no golpe, ergue as duas.
  - Leva um lança-chamas embaixo do nariz, dois jatos atrás para o salto longo e quatro olhos azuis na frente.
  - O robô entra por cima, pela escotilha do dorso.

### 56.2 A escolha

Ele respondeu: "faz a mudança f1 no nosso mecha atual e cria o f2" (§57). O F3 ficou de lado.

Depois da §60 ele perguntou: "o mecha f2 e f3 sao muito parecidos, sera que precisamos dos dois?". O F3 era só a
folha 2D, sem 3D. A sugestão foi não fazer o F3 agora, e ele respondeu: "pode guardar". **O F3 fica guardado:** a
folha da §56 é o registro, e ele volta só se for pedido.


## 57. O andador de seis patas (F1) e o cerco de seis patas (F2) (2026-12-05)

Ele escolheu na folha da §56: "faz a mudança f1 no nosso mecha atual e cria o f2". O andador pilotável da §50 virou
o F1. O F2 foi feito com as mesmas peças, no mesmo script, e anda e ancora no jogo. Ainda não é pilotável.

### 57.1 O F1 no andador de hoje

- **O modelo** (`tools/andador.py`, agora com o tipo no fim:
  `blender -b --factory-startup -P tools/andador.py -- exportar assets/armaduras andador`):
  - o casco ficou 0,8 m mais comprido (3,24 m), com a mesma altura, a mesma frente e a mesma torre;
  - ganhou um par de patas no meio, que sai reto para o lado. As da frente e as de trás abrem 40° (eram 33°), para
    os pés vizinhos não se baterem na passada;
  - as saias de lado foram divididas entre os quadris. A escotilha, a grade do motor, as chaminés e as alças foram
    para trás junto com a traseira;
  - são 33 peças (eram 25). As patas novas se chamam `ME` e `MD` (meio, esquerda e direita).
- **O andar em tripé** (`Andador`): a pata da frente e a de trás de um lado andam junto com a do meio do outro lado
  (FE, MD e TE; depois FD, ME e TD). Há sempre três pés no chão. A altura do casco vem da média dos seis pés; a
  inclinação vem da frente contra trás e da esquerda contra a direita.
- **No jogo:**
  - quem esbarra são duas esferas, 0,7 m à frente e atrás do meio. Antes era uma só, e o casco comprido passaria
    pelos cantos;
  - o chão fechado da vaga cresceu de 3,6 m para 4,8 m de lado. A base continua com 104 prédios;
  - o raio de presa foi de 1,7 m para 1,9 m, porque o casco vai a 1,6 m do meio;
  - a soleira da escotilha foi 0,4 m para trás. O robô entra e sai igual.

### 57.2 O F2: o cerco de seis patas

- **O modelo** (`... -- exportar assets/armaduras cerco` gera `assets/armaduras/cerco.glb`, com 29 peças):
  - o casco do C, mais comprido (3,7 m) e mais baixo: a barriga fica a 0,85 m do chão, e o teto a 1,95 m;
  - a frente tem um aríete escuro em cunha, com a faixa de aviso e três dentes de empurrar;
  - as patas são 15% mais grossas, e as garras dos pés são mais compridas, para cravar;
  - a torre é baixa, com dois blocos de visão azuis, os lança-fumaça, o olho de cima e a antena;
  - **o canhão** (`Canhao`) sobe e desce em volta do munhão. Ele tem mantelete, camisa, evacuador, a faixa laranja
    e o freio de boca, e passa 1,2 m da frente do casco;
  - **os morteiros** (`Morteiros`): seis tubos num caixote deitado no teto de trás, de boca para a frente. A
    dobradiça fica atrás e embaixo do caixote.
- **No jogo:** `Andador.new("cerco")` usa tudo do andador (o andar em tripé, a IK, o casco seguindo o chão, a
  chapa e o estrago), e mais:
  - **ancorar** (`ancora = 1`): os pés dão os passos para fora, até 2,15 m do quadril, e cravam 12 cm. Com os seis
    no lugar, o casco desce 0,8 m em 1,6 s, até a barriga encostar no chão. Os morteiros levantam 81° e ficam de
    boca para cima;
  - ancorado, ou ancorando, ele não anda, mesmo mandando;
  - **desancorar** (`ancora = 0`): primeiro o casco sobe e os morteiros deitam; depois as patas voltam;
  - `mirar(rumo, pitch)` gira a torre e sobe o canhão de -5° a +24°.

### 57.3 Os testes e as fotos

- **`--teste-andador`** (ANDADOR OK):
  - **o F1:** andou reto 25,2 m em 8 s, com 99 passos e nenhum tripé repetido. A IK, o pé escorregando e o pé
    afundando ficaram em 0,000 m;
  - **o cerco (novo):** andou 11,6 m em 4 s. Ancorando, mandado andar, mexeu 0,00 m. Os pés ficaram a 0,00 m do
    lugar, o casco desceu 0,80 m (a barriga a 0,08 m do chão), os morteiros subiram a 1,42 rad e a IK ficou em
    0,000 m. O canhão mira. Desancorado, o casco subiu inteiro, os pés voltaram ao descanso e ele andou de novo;
  - **a pilotagem da §50**, toda com o F1: 8,1 m em 3 s; a metralhadora com 57 balas, 49 acertos e 12 mortos; 7
    foguetes com 30 mortos; 48 pisões com 5 mortos; mordido 120; entrar, sair e ejetar.
- **As outras baterias continuam passando:** `--teste-jogo` (JOGO OK, 5 ciclos, a base com 104 prédios),
  `--teste-tropa` (TROPA OK) e `--teste-etapa2` (ETAPA2 OK).
- **`--foto-armadura --seis`** tira 11 fotos e a folha `tools/capturas/seis_folha.png`:
  - a fila (o F1, o cerco andando com o robô e o cerco ancorado, com um corredor e um couraçado);
  - o F1 de frente, de lado e de trás;
  - o cerco de frente, de lado e de trás;
  - o cerco ancorado de frente e de lado;
  - do alto;
  - o F1 andando, com um tripé no ar.

### 57.4 Escolhas minhas, para ele confirmar

- O cerco anda tão rápido quanto o andador (3,4 m/s). Pesado como é, talvez devesse ser mais lento.
- As armas do F1 não mudaram (as duas metralhadoras e os foguetes), nem a vida (800).
- O canhão do cerco passa por cima do caixote dos morteiros se a torre virar para trás. Quando ele atirar, a torre
  ancorada vai precisar de um limite de giro.

### 57.5 Falta

- **Pôr o cerco na partida:** a vaga, entrar e sair, o botão de ancorar e a tela.
- **As armas do cerco:** o tiro do canhão (de longe, forte, devagar) e os morteiros em arco, só ancorado.
- O F1 e o cerco ainda não têm hangar, sucata nem conserto. (Feito na §66.)
- A build no PC.


## 58. Os rascunhos 2D de um corpo mais robótico para o seis patas (2026-12-05)

Ele viu o F1 e o F2 no jogo (§57) e pediu: "depois cria um rascunho 2d de um corpo mais robotico". O corpo de hoje é
uma caixa de tanque em cima das patas. Os três caminhos mantêm as patas, os pés, as armas e a pintura do andador e
do cerco, e trocam só o corpo.

- **A folha:** `python3 tools/rascunhos_2d.py robotico` gera `tools/capturas/rascunho2d_robotico.png`. Cada
  caminho aparece como andador (de lado, com o robô de 1,2 m, e de cima) e como cerco (de lado).
- **R1 · O chassi à mostra:**
  - uma espinha de viga liga os seis quadris, e o motor vai pendurado embaixo, com aletas e cabos;
  - na frente fica a cápsula da cabine, com o vidro azul. O robô entra pela escotilha de trás dela;
  - a torre vai num mastro, por cima da cápsula, e a bateria com as chaminés fica atrás;
  - no cerco, o canhão vai no mastro e os morteiros atrás.
- **R2 · A aranha mecânica:** cabeça, tórax e abdome, ligados por juntas.
  - A cabeça de sensores tem olhos azuis, e as metralhadoras ficam embaixo dela, como presas;
  - as seis patas saem do tórax, mais juntas, como numa aranha. O robô entra por cima;
  - atrás fica o abdome erguido, em gomos, com o motor e a munição. Os foguetes vão no dorso;
  - no cerco, o canhão sai da cabeça e os morteiros vão no abdome.
- **R3 · O torso de robô:** uma base baixa de seis patas (o quadril e o joelho 0,3 m mais baixos) e, em cima, um
  peito com cabeça e ombros.
  - Um braço é a metralhadora, e o ombro do outro lado leva os foguetes;
  - o robô senta no peito e entra pela escotilha das costas;
  - no cerco, o braço vira o canhão e os morteiros vão no pacote de trás.
  - É o mais alto dos três: a cabeça chega a uns 3,1 m, e a antena a 3,6 m.

### 58.1 A escolha

Ele escolheu "r1 e r3": o R1 no andador e o R3 no cerco (§59).


## 59. Os corpos novos: o R1 no andador e o R3 no cerco (2026-12-05)

Ele escolheu na folha da §58: "r1 e r3", e na pergunta, "R1 no andador, R3 no cerco". Os dois corpos foram feitos no
Blender, no mesmo `tools/andador.py`. As patas, os pés, o andar em tripé e a ancoragem são os da §57.

### 59.1 O andador: o R1, o chassi à mostra

- **O modelo** (`assets/armaduras/andador.glb`, 33 peças, como antes):
  - **o chassi:** duas longarinas escuras com rebites ligam a cápsula à traseira. Duas travessas vão até os
    quadris do meio e de trás, e um braço de cada lado liga a cápsula aos quadris da frente. As casas dos quadris
    são as mesmas;
  - **o motor** vai pendurado embaixo das longarinas, com aletas, a faixa laranja, o coletor embaixo e cabos até os
    quadris;
  - **a cápsula da cabine** fica na frente, entre as patas da frente, a 1,0 m do chão. Ela tem 1,3 m por dentro.
    Na frente fica o para-choque com dois faróis azuis e a faixa de aviso; dos lados, a faixa laranja e uma
    janelinha;
  - **a torre do C** (as duas metralhadoras e as caixas de foguetes, as mesmas) foi 15 cm para cima e 15 cm para
    trás, num mastro com anel e dois pistões. Ela passa por cima da cápsula;
  - **a bateria** fica atrás, com as duas chaminés, o escudo de calor, as luzes vermelhas e o para-choque de trás.
- **A porta é a capota de vidro da cápsula.** A dobradiça fica em cima, e ela abre 75° para a frente e para cima,
  como uma asa. A soleira é o para-choque da frente. Na folha da §58 o robô entrava "por trás" da cápsula. No 3D
  isso não deu: as costas da cápsula ficam coladas no mastro, e não sobra lugar para o robô.
- **Entrar** (`Pilotagem`): o andador agacha e abre a capota, o robô vai até a frente dela, abaixa e entra. Se ele
  estava do outro lado (a vaga fica de frente para o leste, então quem vem do módulo chega por trás), ele contorna o
  andador por um círculo 0,6 m por fora dos pés, pelo lado mais curto, e não atravessa o corpo. **Sair** é pela
  frente, e ejetado ele voa para a frente.
- **Por dentro** (a foto em corte da §46): o berço, o manche e as telas cabem na cápsula, com o robô sentado de
  pernas esticadas. A forma deitada da §46 (que não foi a escolhida) não cabe mais e saiu da foto.

### 59.2 O cerco: o R3, o torso de robô (saiu na §60)

- **O modelo** (`assets/armaduras/cerco.glb`, 29 peças, como antes):
  - **a base** é o casco convexo, mais baixo: a barriga fica a 0,75 m do chão, e o teto a 1,4 m (era 0,85 m e
    1,95 m). Os quadris e os joelhos desceram 0,3 m. Na frente fica um para-choque com faixa de aviso (o aríete
    saiu), e atrás, a grade e um degrau;
  - **o torso** (`Torre`) gira na cintura. Ele tem o peito com a faixa laranja, as grades e uma telinha azul, os
    ombros com ombreiras, e a cabeça com a viseira azul e a antena. Em cima da ombreira esquerda fica o olho;
  - **o braço direito é o canhão** (`Canhao`): o braço, o cotovelo e o antebraço blindado com o cano e o freio de
    boca. Ele sobe e desce em volta do ombro e passa 1,2 m da frente da base;
  - **o braço esquerdo** é parado, com uma garra de três dedos;
  - **os morteiros** (`Morteiros`) ficam num caixote em cima do pacote de trás. Ancorado, o caixote levanta em volta
    da dobradiça de trás, como antes;
  - **a escotilha** (`Porta`) fica nas costas do peito e gira com o torso. A dobradiça fica em cima, e ela abre
    para trás.
- **No jogo:** ancorado, a base desce 0,62 m (eram 0,8 m), porque a barriga já está mais baixa. A soleira e o banco
  dele valem com o torso virado para a frente. A soleira fica alta (1,8 m): para ele ser pilotável, ainda falta o
  jeito de o robô subir.

### 59.3 Os testes e as fotos

- **`--teste-andador`** (ANDADOR OK):
  - o andar: 25,2 m em 8 s, 99 passos, nenhum tripé repetido, a IK em 0,000 m;
  - o cerco: andou 11,5 m em 4 s. Ancorado, mexeu 0,00 m, os pés ficaram a 0,00 m do lugar, a base desceu 0,62 m
    (a barriga a 0,16 m do chão) e os morteiros subiram a 1,42 rad. Desancorado, ele andou de novo 4,8 m;
  - a pilotagem: 8,1 m em 3 s, a metralhadora, os foguetes, os pisões, entrar, sair e ejetar;
  - **novo:** o robô vem de trás e contorna o andador até a capota. O mais perto que ele passou do meio foi 2,5 m (o
    começo e o fim do caminho; os pés vão até 2,9 m). O caminho tem 13,0 m e leva 4,1 s.
- **As outras baterias continuam passando:** `--teste-jogo` (JOGO OK, 5 ciclos), `--teste-tropa` (TROPA OK) e
  `--teste-etapa2` (ETAPA2 OK).
- **As fotos:**
  - `--foto-armadura --seis`: `tools/capturas/seis_folha.png`, os dois no jogo;
  - `--foto-armadura`: `tools/capturas/armadura_folha.png`, com o robô entrando pela capota e a foto em corte da
    cápsula;
  - as prévias do Blender: `tools/capturas/andador_r1_previa.png` e `cerco_r3_previa.png`.

### 59.4 Escolhas minhas, para ele confirmar

- **A entrada do andador mudou de lado:** pela capota da frente, e não por trás da cápsula como na folha 2D.
- **O caminho em volta** leva uns 4 s quando o robô vem de trás. A vaga podia ficar de frente para o módulo, mas
  aí, para sair, o andador teria que virar.
- **A torre do R1** é a torre do C inteira, não a menor da folha 2D.
- **O cerco perdeu o aríete:** a frente da base agora é um para-choque, como no rascunho.
- **O torso do cerco gira inteiro:** virado para trás, o canhão passa perto dos morteiros, e a garra passa perto
  do pacote de trás. Quando ele atirar, vai precisar de um limite de giro, como já dizia a §57.4.

### 59.5 Falta

- **O cerco pilotável:** o robô subir até a escotilha das costas (o degrau atrás, a base agachada ou uma escada),
  a vaga, o botão de ancorar e a tela.
- **As armas do cerco:** o canhão do braço e os morteiros em arco, só ancorado.
- A build no PC.


## 60. O cerco volta a ser tanque (2026-12-05)

Ele viu o R3 no cerco e pediu: "muda o modelo do robo de cerco, remove esse corpo de robo e monta estilo os outros
que temos, de tanque". O torso de robô saiu, e o cerco voltou a ser o tanque F2 da §57. O andador fica com o R1.

- **O modelo** (`tools/andador.py`, `... -- exportar assets/armaduras cerco`): o casco de tanque, 3,7 m, com a
  barriga a 0,85 m do chão e o teto a 1,95 m. Na frente fica o aríete, atrás a escotilha, em cima a torre baixa com
  o canhão longo e, no teto de trás, o caixote dos seis morteiros. As patas são as mais grossas da §57. Cada peça
  tem os mesmos vértices de antes da §59.
- **No jogo** (`Andador`): a soleira e o banco do cerco voltaram para a escotilha de trás, e ancorado o casco
  desce 0,8 m de novo. O andador não mudou: o R1 e a entrada pela capota da §59 ficam.
- **`--teste-andador`** (ANDADOR OK): o cerco andou 11,6 m em 4 s. Ancorado, mexeu 0,00 m, os pés ficaram a
  0,00 m do lugar, o casco desceu 0,80 m (a barriga a 0,08 m do chão) e os morteiros subiram a 1,42 rad.
  Desancorado, ele andou de novo 4,7 m. São os números da §57. O andador e a pilotagem passaram como na §59.
- **As fotos:** `--foto-armadura --seis` (`tools/capturas/seis_folha.png`) e a prévia do Blender
  (`tools/capturas/cerco_previa.png`). A prévia do R3 (`cerco_r3_previa.png`) fica, como registro.

### 60.1 Falta

- O mesmo da §57.5: pôr o cerco na partida (a vaga, entrar e sair pela escotilha de trás, o botão de ancorar e a
  tela) e as armas dele (o canhão e os morteiros em arco, só ancorado).
- A build no PC.


## 61. O cerco na partida: a vaga, a escotilha, o canhão e os morteiros (2026-12-05)

Ele pediu: "pode seguir com a implementação dos mechas". O cerco (o tanque F2 da §57 e da §60) agora está na
partida, ao lado do andador, e é pilotável com as armas dele.

### 61.1 A vaga e a entrada

- **A vaga** (`Base.vaga_cerco()`): 7,5 m a oeste do meio do módulo e 9 m ao sul, com o nariz para oeste e a
  escotilha de trás virada para o módulo. O andador continua na vaga dele, 7,5 m a leste. O chão em volta do cerco
  fica livre num quadrado de 5,2 m, porque ele é mais comprido.
- **Entrar:** perto do cerco (até 3,6 m do meio), a tela convida "△ entrar no cerco". Com as duas máquinas perto, o
  convite e o △ / E vão para a mais perto.
- **O robô entra e sai pela escotilha de trás.** Ela abre para fora e para cima, como um toldo. O robô entra
  abaixado, a escotilha fecha e o casco levanta. Vindo pela frente, ele contorna o cerco por fora dos pés, no mesmo
  caminho do andador (no cerco, o teste só cobre a entrada vindo por trás).
- **Sem vida**, o robô ejeta pela escotilha. A tela avisa "cerco destruído · o robô ejetou pela escotilha", e o
  cerco fica parado e queimando. Tentar de novo o devolve à vaga, inteiro e desancorado.

### 61.2 Os botões

| | Controle | Teclado e mouse |
|---|---|---|
| Andar e mirar | os dois analógicos | WASD e o mouse |
| O canhão | R2 | clique esquerdo |
| Os morteiros (só ancorado) | L2 | clique direito |
| Ancorar e desancorar | X | espaço |
| Sair | △ | E |

### 61.3 As armas

- **O canhão** (na torre, gira a 1,4 rad/s):
  - um tiro a cada 2,2 s, andando ou ancorado;
  - a granada voa reta a 140 m/s, até 160 m, e estoura no primeiro inseto ou no que for sólido. O estouro tem 3 m
    de raio e dá 60 de dano;
  - cada tiro tem o clarão, a fumaça na boca e em volta da torre, e um tranco forte na câmera;
  - o cano não desce mais que 0,08 rad. No plano, ele alcança o chão a partir de uns 30 m andando e 20 m
    ancorado. Mais perto, a granada passa por cima, a não ser que bata num inseto no caminho.
- **Os morteiros** (seis tubos no caixote de trás):
  - só ancorado. Desancorado, o L2 não faz nada, e a tela diz "ancore para os morteiros";
  - segurando o L2, sai um tubo a cada 0,25 s, os seis em 1,5 s;
  - cada um cai em arco alto (sobe 28 m num alvo a 55 m) perto da mira, espalhando até 4 m. O alcance vai de 18 m a
    140 m;
  - o voo leva 1,6 s mais 1 s a cada 45 m (2,8 s a 55 m). O estouro tem 5 m de raio e dá 35 de dano;
  - vazios, os tubos recarregam juntos em 8 s. Pela metade, sem atirar por 3 s, enchem um a cada 1,3 s.
- **A ancoragem** (X / espaço): é a mesma da §57. As patas abrem e cravam, o casco desce 0,8 m e os morteiros
  levantam. Ancorado, ele não anda. O robô pode sair e entrar com o cerco ancorado, e ele continua ancorado.
- **O limite da torre:** com os morteiros de pé, a torre vira só até 155° para cada lado. Assim o cano não passa
  pelos tubos (de cima, fica a mais de 0,8 m do meio do caixote). Ela não passa pelas costas: vai pelo lado de
  dentro até o limite. Com os morteiros deitados, ela dá a volta inteira. Era a pendência da §57.4.
- **A vida** é 1200 (a do andador é 800). O enxame morde o cerco pilotado, e não o robô escondido.

### 61.4 A tela

Embaixo à esquerda ficam:

- "CERCO 1200" e a barra de vida;
- a barra do canhão, que enche até o próximo tiro;
- os seis tracinhos dos morteiros: laranja ancorado, apagados sem ancorar, enchendo na recarga;
- o estado: "ancorado", "ancorando…", "ancore para os morteiros" ou "recarregando";
- os botões: "R2 canhão · L2 morteiros · X ancorar (ou desancorar) · △ sair".

### 61.5 O código

- **`Jogo`** tem duas `Pilotagem`: a `pilotagem` (o andador) e a `cerco`.
  - `maquinas()` devolve as duas, e `pilotada()` a que tem o robô dentro;
  - `maquina_perto()` devolve a mais perto em que dá para entrar;
  - `pilotando()` vale para as duas;
  - o △ / E sai da pilotada ou entra na mais perto.
- **`Pilotagem.montar(jogo, "cerco")`** monta o cerco. Ficam por tipo a vida, o raio de presa, a distância do
  convite, o giro da torre e as esferas que esbarram.
  - As armas: `ancorar()`, `_canhao()`, `_morteiros()` e `_recarregar_morteiros()`.
  - A granada e o morteiro voam na mesma lista dos foguetes, e cada um estoura com a área e o dano dele.
- **`Andador`** ganhou `boca_canhao()`, `rumo_canhao()`, `boca_morteiro(n)` e `rumo_morteiros()`.
- **Os números** ficam em `Num`, todos começando com `CERCO_`.

### 61.6 Os testes e as fotos

- **`--teste-andador`** (ANDADOR OK) tem uma parte nova, "cerco pilotado":
  - na vaga; entra pela escotilha com o △ / E do jogo, sem mexer no andador;
  - anda; o canhão, andando, num bando a 40 m: 3 tiros em 5,5 s, 9 mortos;
  - sem ancorar, nenhum morteiro sai. Ancorado, mandando andar, mexeu menos de 0,3 m;
  - os seis morteiros num bando a 55 m: 12 mortos, o arco subiu 28 m e os tubos recarregaram;
  - o canhão também atira ancorado;
  - mirando para trás, ancorado, a torre parou a 155°;
  - saiu ancorado 2,8 m atrás do meio, e o cerco seguiu ancorado. Entrou de novo e, sem vida, ejetou;
  - tentar de novo o devolveu à vaga.
  O andador e a pilotagem dele passaram como antes.
- **As outras baterias continuam passando:** `--teste-jogo` (JOGO OK, 5 ciclos, com a vaga nova fechando o chão),
  `--teste-tropa` (TROPA OK) e `--teste-etapa2` (ETAPA2 OK).
- **As fotos** (`--foto-cerco`), em `tools/capturas/cerco_folha.png`:
  1. as duas vagas;
  2. o convite;
  3. o robô entrando pela escotilha;
  4. o canhão pela câmera do jogo;
  5. o canhão de lado;
  6. ancorado;
  7. o morteiro saindo;
  8. os morteiros no ar;
  9. os morteiros caindo no bando;
  10. recarregando.

### 61.7 Escolhas minhas, para ele confirmar

- **As duas máquinas estão lá desde o começo,** uma de cada lado do módulo, sem custo nem desbloqueio.
- **O cerco anda tão rápido quanto o andador** (3,4 m/s), como ficou na §57.4.
- **Bem de perto, o canhão não acerta.** Com o cano sem descer mais que 0,08 rad, a granada passa por cima do que
  está a menos de uns 20 a 30 m. É o ponto fraco de uma máquina de cerco: quem defende de perto é o andador.
- **O morteiro cai onde a mira estava** quando ele saiu. Contra um bando correndo para o cerco, ele chega quase 3 s
  depois, e o bando já andou uns 15 m. É preciso mirar na frente. Se ficar difícil demais, o voo pode encurtar.
- **Segurar o L2 solta os seis seguidos,** sem precisar apertar um por um.

### 61.8 Falta

- **Jogar com as duas máquinas** e acertar os números: a vida, o tempo do canhão e o voo dos morteiros.
- O hangar, a sucata e o conserto das duas (§57.5). (Feito na §66.)
- Os sons do cerco ainda são os do andador e da torre: o tiro do canhão, o morteiro e a trava. (Feitos na §66.)
- O F3 fica guardado (§56.2).

### 61.9 A build no PC

Ele respondeu "sim" à build e, com o jogo aberto no PC, "pode fechar e reabrir o jogo no pc".

- **A build:** o enxame em C++ não mudou desde a §53, e a biblioteca Linux é a mesma (o md5 bate com a do PC).
  - Exportei a versão Linux no Mac e copiei para `~/Builds/relatorio-final/jogo-novo/`.
  - O jogo foi fechado com `kill -TERM` (saiu em 2 s), e a build foi para `~/Games/RelatorioFinal/`.
  - Ele abriu o jogo pela Steam logo depois, já com a build nova (o md5 do executável aberto bate).
- **O teste no PC:**
  - O primeiro `--teste-andador` falhou no fim do cerco pilotado, já com ele jogando.
  - A causa provável: o jogo em modo headless também lê o controle no Linux. O robô saiu do cerco antes de o teste
    mandar (um △ dele) e acabou a 1,3 m do meio do casco (o analógico).
  - Rodado de novo sem acesso aos controles, com `nice -n 19 bwrap --dev-bind / / --dev /dev --proc /proc ...`,
    deu ANDADOR OK, com os mesmos números do Mac.
- **A pergunta dele, jogando:** "nao vi nenhum robô buscando biomassa nas carcaças de insetos que matei perto da
  base, preciaa de um prédio específico?". Sim, o **Digestor** (§27):
  - ele é um projeto da pesquisa: na antena, envia um relatório (30 dados) e com o crédito abre o Digestor;
  - depois o Digestor é construído pelo drone: 90 de metal, −4 de energia, dentro da rede;
  - os coletores só buscam carcaças com um Digestor pronto e com espaço no tanque, na calma, com nenhum extrator
    esperando para ser esvaziado, em montes de 3 ou mais e a até 70 m do módulo. Cada carcaça dura 10 min.

## 62. A horda presa nas ilhas do alagado (2026-12-05)

Jogando a build da §61.9 no PC, a mensagem foi "os insetos ficaram parados, olha minha tela do jogo agora" e, depois,
"não foram ate a bade". O planeta do save era um alagado, Moudradrae V (semente 1290896978). Na tela, a horda
estava parada longe, e a partida só andava com o robô indo atrás dela. É o mesmo sintoma do bug anotado na §53.4,
lá visto no gelo.

### 62.1 A sonda

- `--sonda-horda` (`scripts/jogo/sonda_horda.gd`) não é bateria: não dá OK nem falha. Pula a calma e roda a
  primeira horda a 4× sem torres. A cada 15 s escreve, de cada inseto, a distância ao módulo, o rumo, o quanto andou
  e a água embaixo.
- `--ninhos` (com `--sonda-horda`) solta 10 insetos na boca de cada ninho, com o módulo sem cair. Depois de 120 s
  conta quantos de cada ninho chegaram a 40 m do módulo e escreve `SONDA NINHOS OK` ou `SONDA NINHOS PRESOS`.
- `--bioma=` e `--semente=` escolhem o planeta, como no jogo:
  `godot --headless --path . -- --sonda-horda --bioma=alagado --semente=1290896978`.

### 62.2 A causa

- **Antes:** os 13 insetos da horda saíram do ninho e ficaram a uns 165 m do módulo, rodando na beira da ilha
  (andando de 0,3 a 3 m a cada 15 s, a água de 0 a 0,3 m abaixo deles). Nenhum chegou ao arco de espera. Aos 300 s
  a horda recuou pelo limite (HORDA_MAX), e só então a partida seguiu.
- **Por quê:**
  - no alagado, o relevo sobe o chão perto de cada ponto do jogo (§37), e cada ninho vira uma ilha;
  - a água mais funda que 0,25 m é fechada para o enxame (`_fechar_lagos`, umas 37 mil células de 2 m nesse
    planeta);
  - sem caminho, o campo de rumo do enxame não tem direção para dar, e o inseto fica parado onde está.
- No gelo os lagos são planos e congelados, e não fecham nada. Por isso o gelo não tem esse problema.

### 62.3 O conserto: uma trilha seca de cada ninho até a base

- Em `scripts/mundo/mundo.gd`, `_trilha(x, z)` mede a distância até a reta de cada ninho ao centro da base.
  - No alagado, o chão dessa faixa sobe até, no mínimo, 0,6 m acima da água.
  - O meio da faixa tem 5 m de largura (mais ou menos 2 m, pelo ruído, para não sair reta de régua), e a borda desce
    até a água em 10 m (`TRILHA_R0` e `TRILHA_R1`).
- No mapa aparece como uma trilha de lama atravessando o brejo de cada ninho até a base. Ela também mostra de onde a
  horda vem.
- O terreno sai da semente, então o save que já está no PC ganha as trilhas ao abrir, sem perder nada.
- **Depois**, no mesmo planeta: a horda chegou ao módulo em 67 s (sem torres, o módulo caiu, como esperado).
- **Todos os ninhos,** com `--ninhos`, em seis planetas (10 de 10 de cada ninho chegaram, o mais longe a no máximo
  7 m do módulo):
  - alagado 1290896978, 333 e 444: OK;
  - floresta 555: OK;
  - deserto 666: OK;
  - gelo 111: OK.

### 62.4 O gelo e o que ficou

- No gelo, as sementes 111 e 222 levaram a horda até o módulo em 72 e 76 s, sem ninguém para trás. O caso da §53.4
  no gelo não se repetiu: pode ser outra coisa (uma pedra, um bicho no arco de espera) e fica aberto.
- **O log do jogo no PC** está cheio de "Invalid polygon data, triangulation failed". É um polígono 2D inválido
  desenhado a cada quadro: os candidatos são os `draw_colored_polygon` de `hud_jogo.gd`, `vista_drone.gd` e
  `tela_fabrica.gd`. Não se vê nada errado na tela e ainda não foi investigado; anotado na lista da §53.4 para
  consertar depois.
- **Falta:** levar o conserto ao PC (estava desligado), jogar uma horda no alagado e ver a trilha.

## 63. Os rascunhos 2D de um robô de rodas (2026-12-05)

O pedido: "cria um rascunho 2d de um robo com rodas, modelo rapido e leve pro jogador cruzar o mata. arma leve
também com coerencia ao modelo". O mapa tem 2 km (§37), e a pé o robô demora a ir de um ninho a outro. Pela regra da
§55, primeiro a folha 2D com três caminhos e o 3D só depois da escolha.

- **A folha:** `python3 tools/rascunhos_2d.py rodas` gera `tools/capturas/rascunho2d_rodas.png`. Cada caminho
  aparece de lado e numa segunda vista, com o robô de 1,2 m e a régua do lado. A pintura é a do andador.

### 63.1 Os três caminhos

- **W1 · A moto:** duas rodas em linha e o robô montado por cima.
  - A mais rápida e a mais estreita: passa entre as pedras e vira curto.
  - O robô vai à mostra, e parar no meio do enxame é perigoso.
  - A arma: duas metralhadoras leves na carenagem, atirando para a frente. Mira-se virando a moto, e o tiro sai com
    ela correndo.
- **W2 · O buggy:** quatro rodas em braços longos e uma gaiola aberta.
  - Estável no chão ruim: as quatro rodas sobem e descem sozinhas.
  - O robô senta no meio, dentro da gaiola, e entra pelo lado.
  - A arma: uma metralhadora leve numa torreta no teto da gaiola, que gira sozinha para a mira enquanto o robô
    dirige.
- **W3 · As rodas-patas:** uma cápsula leve em quatro patas com roda na ponta.
  - Agachada, corre baixa; em pé, passa por cima de pedra e de água rasa. As patas dão um salto curto.
  - O robô vai numa cápsula, como no R1 (§59).
  - A arma: um fuzil de rajada num braço curto, embaixo do bico. É a rajada do robô, maior, e mira junto com a
    cápsula.

### 63.2 Falta

- ~~A escolha de um caminho, para o 3D~~: a resposta foi um buggy de três rodas (§64).
- O quanto cada um corre e o dano das armas ficam para acertar jogando.

## 64. Os rascunhos 2D de um buggy de três rodas (2026-12-05)

A resposta à folha da §63: "faz um novo rascunho de um buggy 3 rodas com metralhadora leve". É o W2 com uma roda a
menos, de novo em três caminhos.

- **A folha:** `python3 tools/rascunhos_2d.py tres_rodas` gera `tools/capturas/rascunho2d_tres_rodas.png`. O T1 e
  o T2 aparecem de lado e de cima, para mostrar onde ficam as três rodas. O T3 aparece de lado e de frente, deitado
  numa curva.

### 64.1 Os três caminhos

- **T1 · O delta:** uma roda na frente, num garfo comprido, e duas atrás.
  - A roda da frente vira curto, e as duas de trás dão o apoio e a tração.
  - O mais leve dos três: o robô senta aberto, só com um arco nas costas, e o motor vai sobre as rodas de trás.
  - A arma: uma metralhadora leve presa no bico, ao lado do garfo. Ela gira sozinha uns 30° para cada lado; para
    o resto, vira-se o triciclo.
- **T2 · A flecha:** duas rodas na frente, em braços longos, e uma atrás.
  - As duas rodas da frente seguram a curva rápida sem tombar.
  - O robô senta na gaiola, como no W2, e o motor vai sobre a roda de trás.
  - A arma: uma metralhadora leve numa torreta no teto da gaiola, que gira a volta toda, sozinha, para a mira
    enquanto o robô dirige.
- **T3 · O inclinável:** duas rodas na frente que deitam na curva, como uma moto, e uma atrás.
  - Os dois braços da frente ficam paralelos ao chão, e as rodas e o corpo deitam juntos.
  - O robô senta mais baixo, numa concha com para-brisa: é o mais protegido.
  - A arma: uma metralhadora leve baixa no bico, entre as rodas da frente. Ela gira sozinha num arco de 120° à
    frente; para trás, não atira.

### 64.2 Falta

- ~~A escolha de um caminho, para o 3D~~: a resposta foi "6 rodas" (§65).
- A velocidade, a vida e o dano da metralhadora ficam para acertar jogando.

## 65. Os rascunhos 2D de um buggy de seis rodas (2026-12-05)

A resposta à folha da §64: "6 rodas". Na mesma mensagem veio o pedido de anotar o erro dos logs (§62.4) na lista da
§53.4, o que está feito lá.

- **A folha:** `python3 tools/rascunhos_2d.py seis_rodas` gera `tools/capturas/rascunho2d_seis_rodas.png`. O S1 e o
  S2 aparecem de lado e de cima (o S2 dobrado numa curva). O S3 aparece de lado, no plano e subindo numa pedra.
- A ferramenta ganhou `VistaGirada`, que gira e desloca um desenho inteiro: serve para a metade que dobra do S2 e
  para o corpo do S3, que inclina pouco na pedra. A pose do S3 na pedra é calculada: o balancim grande gira em volta
  da roda de trás e o pequeno em volta da sua junta, até a roda da frente ficar em cima da pedra e as outras no chão.

### 65.1 Os três caminhos

- **S1 · O seis por seis:** três eixos iguais, cada roda no seu braço com mola, e a gaiola do W2.
  - Sempre há rodas no chão, mesmo numa vala ou num degrau.
  - Vira derrapando, como um tanque, e pode girar no lugar.
  - A arma: uma metralhadora leve numa torreta no teto da gaiola, que gira a volta toda, sozinha, enquanto o robô
    dirige.
- **S2 · O articulado:** duas metades presas por uma junta que dobra para virar.
  - Na frente, a cabine com o robô e duas rodas; atrás, o motor e um bagageiro em quatro rodas num balancim.
  - Ao virar, a metade de trás segue a trilha da frente.
  - A arma: uma metralhadora leve no bico da cabine. Ela aponta para onde a frente dobra e gira sozinha uns 45°
    para cada lado.
- **S3 · O jipe-sonda:** seis rodas em balancins, como um jipe de sonda espacial.
  - Cada roda sobe e desce sozinha, e o corpo fica quase reto em cima de uma pedra.
  - Não é o mais rápido, mas passa onde os outros param.
  - A arma: uma metralhadora leve num mastro na frente do robô. O mastro sobe para atirar por cima das pedras e
    gira a volta toda.

### 65.2 Falta

- A escolha de um caminho, para o 3D. A resposta foi "vamos deixar isso pra depois": o robô de rodas (§63 a §65)
  fica guardado, e entra com as outras armaduras da Etapa 5 (§22).
- A velocidade, a vida e o dano da metralhadora ficam para acertar jogando.

## 66. A Etapa 4 fechada: o hangar, a sucata, o conserto, os sons e os pés (2026-12-05)

O pedido: "vai pro conserto da etapa 4 e vamos finalizar ela". A Etapa 4 (§22) pede "hangar, andador pesado,
entrar, ejetar, sucata e conserto". O andador, o entrar e o ejetar já estavam (§50, §57, §61); faltavam o hangar,
a sucata e o conserto, mais o som do motor e a colisão das patas (§50.5, §57.5, §61.8). Agora está tudo feito.

### 66.1 A sucata

- Sem vida, a máquina vira sucata onde caiu, e o robô é ejetado como antes. A sucata não some nem volta à vaga.
  - Ela fica agachada, com a porta aberta, o casco queimado e soltando fumaça, e de vez em quando solta uma faísca,
    para ser vista de longe. O enxame não a ataca mais. Não dá para entrar nela.
  - A notícia diz: "virou sucata: o drone conserta (visão do drone, carta Consertar)".
- **Quem conserta é o drone, no lugar.** A pergunta depois da horda e a carta Consertar (§51) agora incluem as
  máquinas feridas fora da vaga, depois dos prédios.
  - O texto mostra o estado de cada uma, por exemplo "módulo 80% · 2 prédios feridos · andador: sucata".
  - O drone voa até a máquina, solda com o feixe azul e paga aos poucos, como nos prédios.
- **A sucata custa mais e demora mais:** 5 vezes o preço do conserto comum e 4 vezes mais devagar.
  - Andador: 80 de metal e uns 20 s de solda. Cerco: 120 de metal e uns 30 s.
  - Uma máquina só ferida (não sucata) custa o preço comum: o andador inteiro, 16 de metal.
- Inteira de novo, ela se levanta onde está: o casco limpa, a porta fecha, toca o som de religar e a notícia diz
  "andador de pé de novo", com a direção.

### 66.2 O hangar

- As duas vagas ao lado do módulo viraram o hangar. Cada uma ganhou uma placa de concreto com a borda listrada e
  luzinhas nos cantos, e um **guindaste** preso no costado do módulo, virado para ela.
- Parado, o guindaste fica em pé, com a lança recolhida para o céu. Ele não tem colisão: a lança passa a 4,6 m
  do chão, por cima das máquinas.
- **A máquina parada vazia na vaga (a até 2 m do meio dela):**
  - a munição enche na hora (os foguetes do andador, os morteiros do cerco), com o som de repor;
  - se está ferida, o guindaste baixa a lança, desce a cabeça de solda pelo cabo e solda o casco com o feixe azul
    e as faíscas, a 80 de vida por segundo (a sucata, a 20). Acabado, a cabeça sobe e a lança volta a ficar em pé;
  - ele paga aos poucos e **não gasta o metal de um corpo novo**, como a munição do robô (§52). Sem metal, a tela
    avisa: "hangar: falta metal para consertar o andador (guarda 50 para um corpo novo)".
- A sucata que cair na própria vaga o guindaste também conserta. O drone só vai às máquinas fora da vaga.
- Os reparadores da tropa (§51) seguem consertando só prédios.

### 66.3 Tentar de novo

- O retrato da calma (o ponto de volta da derrota, §16, e o save) agora guarda as máquinas: onde estão, para onde
  olham, a vida, se são sucata e, no cerco, se está ancorado.
- Tentar de novo as devolve como estavam no começo da calma. Antes, as duas voltavam sempre inteiras à vaga.
  Um save antigo, sem esse retrato, devolve as duas inteiras na vaga.
- **Um erro achado no caminho:** ao tentar de novo, a partida voltava à calma antes das máquinas e tirava o
  retrato de novo com elas ainda quebradas. Uma segunda derrota as devolveria quebradas. Agora as máquinas voltam
  antes; o teste confere isso.

### 66.4 A tela

- **Perto de uma máquina (a 9 m), a pé:**
  - na vaga, consertando: "hangar: o guindaste conserta o cerco · 52%";
  - na vaga, sem metal: o aviso da reserva;
  - sucata: "andador: sucata · o drone conserta: visão do drone, carta Consertar (uns 80 de metal)", com o botão
    da visão do drone.
- **Na bússola:** a máquina fora da vaga tem um marcador (um casco com três patas). A sucata pisca em laranja e,
  fora da faixa, vira a seta da ponta. A máquina dentro da vaga, ou a menos de 12 m do robô, não aparece.
- "drone consertando: andador" mostra o nome da máquina que o drone solda.

### 66.5 Os sons

Cinco sons novos, feitos em `tools/sons_etapa4.py`, como os da §48:

- `maquina_motor_loop`: o ronco da máquina com alguém dentro. Parado, baixo; andando, mais alto e mais agudo. O do
  cerco é mais grave. Ele cala devagar quando o robô sai, e a sucata não ronca.
- `torre_giro_loop`: o servo da torre girando, mais alto quanto mais depressa ela gira. O guindaste usa o mesmo
  som, mais grave, enquanto a lança ou a cabeça se mexem.
- `cerco_canhao`, `morteiro_tubo` e `ancora`: o tiro do canhão, o morteiro saindo do tubo e as patas cravando ao
  ancorar. Antes eram o tiro do andador, o morteiro do robô e a trava. Desancorar segue com a trava.

### 66.6 Os pés

- Os pés não pisam mais dentro de muros, prédios, ninhos e pedras.
  - Antes de cair, o pé confere o lugar com uma esfera de 32 cm. O chão não conta. O robô escondido dentro da
    máquina também não conta.
  - Se o lugar está ocupado, o pé procura chão livre em volta do quadril: primeiro encolhe a pata e depois gira o
    pé para a frente ou para trás, de 15° em 15°, até 60°. Fica no primeiro lugar livre.
  - Se nada estiver livre, ele pisa como antes.
- Encolher só não bastava: a pata do andador alcança 1,3 m além do quadril e não dobra a menos de 1,15 m. Por
  isso, rente a um muro, o pé só conseguia recuar 17 cm.

### 66.7 Os foguetes no ninho

Ele contou, jogando a build da §61: "eu atirei alguns misseis do mecha em um ninho no chao e parece nao ter
acontecido nada, nem danos nem inimigos sairam".

- **A causa:** as armas do robô avisam o grupo `maquinas`, que é por onde o ninho sabe que levou um tiro (§37). As
  das máquinas só feriam o enxame e nunca avisavam. Os foguetes estouravam no ninho sem tirar vida e sem acordar os
  guardas.
- **O conserto:** o estouro do foguete, do canhão e do morteiro, e a bala da metralhadora que bate num sólido,
  agora avisam o grupo, como as armas do robô.
  - O ninho tem 180 de vida, e o que estoura fere 3 vezes (§37).
  - Assim, um foguete do andador tira 48, e são quatro foguetes por ninho. A bala tira 2.
  - O primeiro golpe solta os guardas, e a metade da vida solta a segunda leva, como com o robô.
- **Um golpe só tira até metade da vida do ninho.** Sem esse limite, o canhão do cerco (60 × 3 = 180) derrubaria
  um ninho inteiro num tiro, e os guardas nem sairiam. Com ele, o canhão e o morteiro do cerco precisam de dois
  tiros. As armas do robô não chegam a esse limite: a mais forte tira 30.

### 66.8 Os testes

`--teste-andador` ganhou três partes. A bateria inteira dá ANDADOR OK, e `--teste-jogo` e `--teste-etapa2`
seguem OK.

- **O ninho:** o foguete do andador tirou 48 do ninho, e o canhão e o morteiro do cerco tiraram 90 cada (o limite
  de metade da vida). Em 3 s, 10 guardas saíram (as duas levas).
- **Os pés no muro:** o andador anda 13 m rente a um muro que pegaria os pés de um lado 30 cm por dentro.
  - 126 pés desviaram.
  - Nenhum pé ficou cravado dentro do muro; o mais perto ficou a 0,32 m da cara dele.
  - A IK segue com erro 0.
- **O conserto:**
  - **A sucata longe (23 m do módulo):** o drone a consertou em 23 s, com 79 de metal (o preço era 80; a fração
    fica). Ela levantou.
  - **Ferido na vaga (50%):**
    - os foguetes encheram;
    - só com o metal de um corpo novo, o guindaste não consertou;
    - com metal, ele baixou antes de soldar e consertou em 8 s, com 7 de metal (o preço era 8);
    - depois recolheu.
  - **A sucata na vaga** levantou em 44 s.
  - **Tentar de novo:** o andador voltou ao lugar da calma (a 0,00 m), com 300 de vida. O cerco voltou sucata e
    ancorado na vaga. O retrato regravado na volta já tinha as máquinas como estavam.
- O `fechar` dos testes solta todos os sons antes de sair. O guindaste e o motor agora conferem se o som ainda
  existe; antes, isso dava 88 erros no fim de cada bateria.

### 66.9 Escolhas minhas, para confirmar jogando

- **O drone conserta a sucata no lugar.** A §7 dizia que um coletor a levaria ao hangar, mas o coletor tem 1 m e a
  máquina, 3. Se preferir, dá para fazer um reboque depois.
- **O hangar são as duas vagas**, com um guindaste para cada. Não há prédio de hangar para construir.
- **Fabricar armadura nova e o limite de três prontas (§7) ficam para a Etapa 5**, junto das outras armaduras.
  Hoje há uma de cada, e a sucata volta pelo conserto.
- Os números: sucata 5 vezes mais cara e 4 vezes mais lenta; guindaste a 80 de vida por segundo; vaga com 2 m de
  raio.
- A vaga rearma de graça: a munição da máquina não custa metal. A do robô custa (§52).
- Um golpe só tira até metade da vida de um ninho (§66.7).

### 66.10 Fotos

`godot --path . -- --foto-hangar` tira as fotos em `tools/capturas/hangar_*.png`, mais a folha
`hangar_folha.png`: as vagas, a sucata na bússola e de perto, o drone soldando, o guindaste baixando e soldando o
cerco, e a tela na vaga.

- Ainda não foram tiradas. A tela do Mac estava bloqueada, e com a tela bloqueada a janela do jogo não desenha.
  Duas tentativas pararam antes da primeira foto.

### 66.11 Falta

- **Jogar a Etapa 4:** a etapa só fica pronta quando "vestir a armadura muda a luta" (§22), e isso só se vê
  jogando. É a hora de acertar a vida das máquinas, os preços do conserto e o tempo do guindaste.
- As fotos do hangar (§66.10), com a tela do Mac desbloqueada.
- Da lista da §53.4: o som contínuo e a barra de calor da metralhadora do andador.
- O robô sentado dentro da máquina (§50.5) segue escondido.

### 66.12 A build no PC

Ele respondeu "manda" à build e, com o jogo aberto no PC, "pode reabrir o jogo".

- **A build:** o enxame em C++ não mudou, e a biblioteca Linux é a mesma do PC (o md5 bate).
  - Exportei a versão Linux no Mac e copiei para `~/Builds/relatorio-final/jogo-novo/`.
  - O jogo aberto foi fechado com `kill -TERM` (saiu na hora), e a build foi para `~/Games/RelatorioFinal/`.
  - Reabri o jogo pela Steam. O md5 do executável aberto bate com o da build nova.
  - Ela leva a §62 (a horda presa no alagado) e esta §66 (a Etapa 4 e os foguetes no ninho).
- **O teste no PC:** `--teste-andador` rodou sem janela, com `nice -n 19` e `bwrap`, sem ler o controle, e deu
  ANDADOR OK, com os mesmos números do Mac.

## 67. A Etapa 4.1 no plano, a pancada das máquinas e a metralhadora do cerco (2026-12-05)

Ele perguntou: "como os mechas vao ser construídos numa jogada normal?". Respondeu ao plano: "concodo com seu
plano, coloca ele comp etapa pra fazermos daqui a pouco". Na mesma mensagem pediu a pancada: "adiciona uma acao do
mecha no botão quadrado, atack meelee igual tem no robo, pra afastar ou matar os inimigos que cercarem o mecha muito
próximo, mas com um tempo de carregamento entre os usos". Depois, a metralhadora do cerco: "adiciona uma
metralhadora ao mecha de cerco, igual do outro mecha, mas apenas 1. Acionada no botao l2. Muda o foguete e morteiro
pro botao r1 (mesmo que lança granadas do robo)".

### 67.1 As máquinas construídas (Etapa 4.1)

Hoje as máquinas já vêm prontas na vaga. Na Etapa 4.1 (linha nova na tabela da §22), elas passam a ser
construídas na partida.

- **A ordem de compra (§68.4):** o leve é o primeiro mecha que o jogador pode comprar, depois o andador (o médio) e
  por fim o cerco.
- **A pesquisa destrava cada máquina,** como destrava o Digestor: uma carta na estação de pesquisa. A carta do
  andador só aparece depois do leve comprado, e a do cerco depois do andador.
- **O drone constrói na vaga, com o guindaste,** como conserta a sucata (§66.2), só que mais caro e mais demorado.
  - Leve: uns 150 de metal e 20 de biomassa.
  - Andador: uns 300 de metal e 40 de biomassa.
  - Cerco: uns 450 de metal e 60 de biomassa.
  - Cerca de 1 minuto cada, com o drone soldando.
- **Uma de cada.** Fabricar mais e o limite de três prontas (§7) ficam para a Etapa 5, com as outras armaduras.
- Assim, construir a primeira máquina é uma escolha de verdade: o metal que vai para ela não vai para as torres.

### 67.2 A pancada (□)

Pilotando o andador ou o cerco, o □ (X no teclado) bate a máquina no chão.

- **O movimento:** o casco sobe 0,32 m, desce com força 0,14 m abaixo do normal e volta. A batida é aos 0,29 s, e
  tudo termina em 0,7 s. Ancorado, o cerco não afunda: as patas abertas seguram.
- **A onda:** pega quem estiver até 1,3 m além dos pés.
  - Tira 12 de vida. O corredor tem 8: os pequenos morrem.
  - Quem sobra voa para fora e fica tonto. Perto do meio, vai a 12 m/s; na beira, a 60% disso.
  - Um ninho perto também leva o golpe.
- **A espera:** 8 s entre uma pancada e outra. A tela mostra uma barra que enche, ao lado da vida da máquina, e
  "□ pancada" quando está pronta.
- **O efeito:** poeira, torrões, um anel que se abre no chão e uma marca queimada. O som é o do golpe no chão do
  robô, mais grave, com o de um pouso pesado. A câmera treme e o controle dá um tranco.
- **No enxame, em C++:** a função nova `Enxame.empurrar` joga para fora, tontos, os insetos que andam no chão dentro
  do raio. Antes, só os saltadores agarrados podiam ser soltos assim.
  - A biblioteca do Mac foi refeita. A do Linux precisa ser refeita no PC antes da próxima build.

### 67.3 A metralhadora do cerco (L2) e os botões novos

> **Mudou na §70:** no cerco, a metralhadora passou para o R2 e o canhão para o L2.

- **O modelo:** uma metralhadora de seis canos, a mesma peça do andador, num suporte no lado direito da torre,
  ao lado do canhão. Ela sobe e desce com a mira, como a do andador.
- **O tiro:** 7 balas por segundo, metade do andador, que tem duas. O dano, o alcance, as cápsulas e o giro dos
  canos antes da primeira bala são os mesmos.
- **Os botões, nas duas máquinas:**

| Botão | Andador | Cerco |
|---|---|---|
| R2 / clique | metralhadoras (as duas) | canhão |
| L2 / botão direito | — | metralhadora |
| R1 / G | foguetes | morteiros (só ancorado) |
| □ / X | pancada | pancada |
| X / espaço | — | ancorar e desancorar |
| △ / E | sair | sair |

- O R1 é o mesmo botão da granada do robô. Pilotando, o robô não lança granada. Ele também não avisa mais "sem
  granadas" quando o R1 vai para a máquina.
- O L1 com o R1 (o medidor) segue sem mudar.
- A linha de botões embaixo da tela mostra os botões novos.

### 67.4 Os testes

`--teste-andador` ganhou a pancada, a metralhadora do cerco e os botões, e dá ANDADOR OK. `--teste-jogo` e
`--teste-etapa2` seguem OK.

- **A pancada:** 12 corredores e 6 couraçados soltos colados no andador.
  - Antes, 5 estavam em volta dos pés; depois, 1.
  - 6 morreram e 2 voaram para fora, tontos. Dos 10 vivos perto, sobraram 4.
  - Uma segunda pancada não sai antes de 8 s, e sai depois deles.
- **A metralhadora do cerco:** um bando a 25 m, 3 s atirando.
  - 19 balas (as contas davam 18), 19 acertos, 4 mortos, 19 cápsulas.
  - O canhão não disparou junto. A boca fica à direita da torre.
- **Os botões, apertados como pela mão do jogador:**
  - Andador: o L2 não atirou nada; o R1 soltou 2 foguetes em 0,5 s.
  - Cerco: o L2 deu 9 balas em 1,2 s, sem disparar o canhão. O R1 andando não soltou morteiros; ancorado,
    soltou 3 em 0,6 s.

### 67.5 Ele testou

Ele jogou no Mac: "testei no mac, ficou bom". Pediu o commit e o push.

### 67.6 Falta

- **A próxima build no PC:** refazer antes a biblioteca do enxame para Linux no PC, porque o C++ mudou (§67.2).
- A Etapa 4.1 (§67.1) e o resto da §66.11.

## 68. O leve: o mecha rápido e ágil, o primeiro a comprar (2026-12-05)

> **Substituído pela §69.** Ele não gostou deste desenho, e o leve foi refeito como aracnídeo: seis patas em três
> partes, a entrada por trás e as luzes da potência no lugar dos propulsores. A ordem de compra (§68.4) segue
> valendo.

Ele mandou uma folha de desenhos, "MODELO LEVE & RÁPIDO", e pediu: "analisa esse modelo de robo rapido e agil, cria
uma versao dele no nosso jogo, e anota que ele vai ser o primeiro mecha acessivel pro jogador comprar, depois o
médio e por fim o cerco".

### 68.1 A leitura da folha

São quatro vistas do mesmo mecha, com notas. Cada nota virou uma coisa no jogo:

| Na folha | No jogo |
|---|---|
| Chassi ultracompacto, em cunha | Casco de 2 m: a frente baixa, o teto subindo para trás |
| Blindagem e peso mínimos | 350 de vida (o andador tem 800 e o cerco 1200) |
| Pernas longas e ágeis, alta mobilidade | Quatro patas finas, com o joelho acima do casco. Elas trotam: uma diagonal no ar enquanto a outra pisa |
| Garras menores para velocidade | Três garras e um esporão em cada pé. O pisão é leve: mata o corredor, não o couraçado |
| Propulsores de alta velocidade na traseira | Quatro bocas atrás, dois por dois. Segurando o X, ele dispara para a frente |
| Sensor de reconhecimento | O sensor gira no teto. Pilotando o leve, a bússola mostra todos os lugares de pesquisa e os ninhos ao dobro da distância |
| Arma leve | Um cano só, num anel embaixo do nariz |
| Estudo de corrida | Nos propulsores, ele corre de nariz baixo e levanta poeira atrás |

- **A viseira da frente,** escura na moldura laranja, é a porta. Ela sobe para a frente, como a capota do
  andador, e o robô entra por ela.
- **As cores** são as da base e das outras máquinas: chapa clara, faixas laranja e juntas escuras.
- **Fui direto ao 3D.** A regra dos três caminhos em 2D (§55) é para as formas que nós inventamos. Aqui o desenho
  já era dele.

### 68.2 O modelo

`tools/andador.py` ganhou o tipo `leve`, e saiu `assets/armaduras/leve.glb`, com 22 peças e 11 mil faces.

- **O tamanho:** o casco tem 2 m de comprimento e 1,2 m de largura. O teto fica a 1,8 m do chão e o joelho a 2,15
  m. Os pés ficam a 2,5 m do meio (os do andador, a 2,9 m).
- **As peças que mexem:**
  - a viseira (a porta);
  - o anel do queixo (a torre), que vira a arma;
  - a arma, que sobe e desce;
  - o sensor, que gira devagar;
  - as quatro patas.
- A prévia do Blender, com o robô ao lado para a escala, sai com
  `blender -b --factory-startup -P tools/andador.py -- previa <png> leve`.

### 68.3 No jogo

- **A vaga:** ao norte do módulo, de frente para o norte. O terceiro guindaste do hangar fica virado para ela. O
  leve conserta, rearma e vira sucata como as outras máquinas (§66).
- **A ordem das máquinas no código** passou a ser a da compra: o leve, o andador e o cerco (`Jogo.maquinas`).

| Número | Leve | Andador | Cerco |
|---|---|---|---|
| Vida | 350 | 800 | 1200 |
| Velocidade | 8 m/s (o robô corre a 7,5) | 3,4 m/s | a mesma do andador |
| Giro | 2,4 rad/s | 0,95 rad/s | 0,95 rad/s |
| Propulsores | 15 m/s; a carga dura 2,5 s | — | — |

- **Os propulsores:**
  - Segurando o X, a carga gasta em 2,5 s.
  - Solto, ela começa a voltar depois de 1 s e enche em 5 s.
  - Se esvaziar segurando, só religa soltando e apertando de novo, com pelo menos um quarto da carga.
  - Ligados, mostram as chamas, a luz, a poeira atrás e o som da arrancada do robô, e a câmera treme um pouco.
- **A arma leve:** 9 balas por segundo, quase sem esperar o giro. O dano e o alcance são os da metralhadora do
  andador. Ela vira até 54° para cada lado; mais que isso, o cano bateria nas patas, e quem mira vira o leve.
- **A pancada** (□) é a mesma das outras máquinas (§67.2).
- **Os passos** soam leves e levantam menos poeira.

Os botões do leve:

| Botão | Leve |
|---|---|
| R2 / clique | arma leve |
| X / espaço | propulsores (segurar) |
| □ / X | pancada |
| △ / E | sair |

A tela mostra a barra da carga ao lado da vida. Ela fica laranja com os propulsores queimando.

### 68.4 A ordem de compra

Ele pediu para anotar que o leve vai ser o primeiro mecha que o jogador pode comprar, depois o médio (o andador) e
por fim o cerco. A §67.1 e a linha da Etapa 4.1 na tabela da §22 agora dizem isso.

- O leve fica uns 150 de metal e 20 de biomassa, a metade do andador.
- A pesquisa destrava nessa ordem.
- Até a Etapa 4.1, as três seguem prontas nas vagas desde o começo, para jogar e acertar os números.

### 68.5 Os testes

`--teste-andador` ganhou duas partes e dá ANDADOR OK. `--teste-jogo` e `--teste-etapa2` seguem OK, com o leve no
mundo.

- **O leve sozinho, fora da base:**
  - andou 28,6 m em 4 s, a 8 m/s;
  - nos propulsores, 29,4 m em 2 s, chegando a 15 m/s;
  - virou 2,17 rad em 1 s;
  - em 54 passos, as diagonais sempre se revezaram;
  - a IK chegou aos pés, e os pés cravados não escorregaram;
  - parado, os quatro pés voltaram ao descanso.
- **O leve pilotado:**
  - entrou pela viseira, que abriu e fechou;
  - correu 20,2 m em 3 s;
  - nos propulsores chegou a 15 m/s; a carga foi a 0,40 e voltou sozinha;
  - esvaziado segurando, apagou e só religou soltando;
  - a arma leve deu 22 balas em 2,5 s (as contas davam 22) e matou 4 a 5 insetos;
  - mirando de lado, a arma parou a 54°;
  - saiu pela viseira, ejetou sem vida, e "tentar de novo" o devolveu inteiro à vaga.
- **Um teste antigo do cerco ficou mais firme.** A torre girando para trás era medida pelo relógio do Mac. Com o
  Mac ocupado, a física atrasou e a torre girou só 2,30 rad. Agora ela é medida pelo tempo do jogo e para nos 155°
  de sempre.

### 68.6 Escolhas minhas, para confirmar jogando

- O X segura os propulsores: é o pulo e o voo do robô, e o X do cerco ancora.
- O sensor não tem botão: pilotando o leve, a bússola já vê mais longe.
- Os números da §68.3: a vida, a velocidade e a carga.
- A vaga ao norte do módulo, de frente para o norte.
- A arma leve só vira 54° para cada lado.

### 68.7 Falta

- **Jogar o leve.** Fotos no jogo não saíram: a tela do Mac estava bloqueada.
- **Comprar as máquinas** (a Etapa 4.1).
- **A próxima build no PC:** refazer antes a biblioteca do enxame para Linux, porque o C++ mudou na §67.2.

## 69. O leve refeito: aracnídeo, com as luzes da potência (2026-12-05)

Ele não gostou do leve da §68 e mandou outra folha, "MODELO LEVE ARACNÍDEO": "nao gostei do design, se inspira
nesse modelo aqui. Mais aracnideo, com as pernas em 3 partes articuladas como um inseto mesmo. Pode ter um tipo de
propulsao mas nao foguete, talvez acenda algumas luzes pra sinalizar potencia alta de motor quando o jogador colocar
maximo de velociada (analogico todo pra frente ou shift no teclado/espaço). O robo do jogador deve entrar por trás
do mecha".

### 69.1 A leitura da folha

| Na folha | No jogo |
|---|---|
| Seis patas ágeis de aranha, multiarticuladas | Seis patas finas, cada uma em três partes: o fêmur sobe do quadril até o joelho alto, a tíbia desce e o tarso termina num espinho laranja no chão. Elas andam em tripé, três no ar e três no chão |
| Chassi ultracompacto e segmentado | O corpo em três gomos, com anéis escuros entre eles: a cabeça (a viseira escura na moldura laranja e o olho), o tórax e a traseira afinando |
| Traseira compacta, sem propulsores | A traseira é a porta. Ela sobe por cima, e o robô entra por trás, como ele pediu |
| Sensor frontal | A caixa do sensor no alto da cabeça, com a janela acesa e a antena. Pilotando o leve, a bússola segue vendo mais (§68.1) |
| Arma leve | O mesmo cano só, no anel embaixo da cabeça (na §70 ela foi para o teto, girando 360°) |
| Estudo de movimento rápido e escalada | No máximo, ele corre de nariz baixo, com passadas curtas. Escalar não entrou (§69.6) |

- **O que ficou da §68:** a arma leve, a vida, o sensor, a vaga ao norte do módulo e a ordem de compra.
- **O que saiu:** as quatro patas em trote, os quatro propulsores, as chamas, a carga e a viseira como porta.
- **Fui direto ao 3D,** como na §68: o desenho é dele.

### 69.2 O modelo

`tools/andador.py` refez o tipo `leve`, e `assets/armaduras/leve.glb` saiu com 29 peças e 12 mil faces.

- **O tamanho:** o corpo tem 2,5 m da cara à ponta da traseira e 1,1 m de largura. O teto fica a 1,7 m do chão e
  os joelhos a 1,95 m, acima dele, como na folha.
- **As peças que mexem:**
  - a traseira (a porta);
  - o anel do queixo (a torre), que vira a arma;
  - a arma, que sobe e desce;
  - as seis patas, cada uma com quadril, fêmur, tíbia e tarso.
- **O tarso** é a terceira parte da pata. Ele fica reto com o plano da pata enquanto o fêmur e a tíbia dobram.
  Assim a ponta desce até o chão em qualquer passada.
- **As luzes da potência** são um material novo, `luz_potencia`: duas faixas dos lados do tórax, duas pequenas na
  cabeça e um ponto dos dois lados de cada joelho.
- A prévia sai com `blender -b --factory-startup -P tools/andador.py -- previa <png> leve`.

### 69.3 No jogo

**A potência máxima** substitui os propulsores.

- **Como liga:** é o mesmo gesto do robô correr. No controle, o analógico até o fim. No teclado, o Shift (ou o
  espaço) segurado andando para a frente.
- **O que faz:** a frente vai de 7 m/s a 13 m/s. As passadas encurtam, o casco baixa o nariz, o motor ronca mais
  agudo e a câmera treme um pouco. Ao ligar, toca o som de religar, mais agudo.
- **As luzes:** apagadas (um brilho fraco) com o motor normal, acesas e pulsando no máximo. Elas voltam a apagar
  quando ele solta.
- **Não gasta nada,** e por isso não tem barra de carga. É só a marcha alta: sem andar para a frente, nada acontece.

**A entrada é por trás.** O robô para atrás do leve, a traseira sobe e ele some lá dentro. Para sair, ela sobe de
novo e ele desce atrás.

| Número | Leve (§69) | Leve (§68) | Andador |
|---|---|---|---|
| Vida | 350 | 350 | 800 |
| Velocidade | 7 m/s; 13 no máximo | 8 m/s; 15 nos propulsores | 3,4 m/s |
| Giro | 2,2 rad/s | 2,4 rad/s | 0,95 rad/s |
| Patas | 6, em tripé | 4, em trote | 6, em tripé |

Os botões do leve:

| Botão | Leve |
|---|---|
| R2 / clique | arma leve |
| Analógico até o fim / Shift / espaço | potência máxima (andando para a frente) |
| □ / X | pancada |
| △ / E | sair (por trás) |

A tela mostra a barra do motor ao lado da vida: ela enche com a velocidade e fica laranja escrito "potência
máxima" quando ele está no máximo.

### 69.4 Os testes


`--teste-andador` dá ANDADOR OK. As duas partes do leve foram refeitas, e os tempos delas agora são os do jogo, não
os do relógio do Mac.

- **O leve sozinho, fora da base:**
  - andou 25,5 m em 4 s, a 7 m/s;
  - no máximo, 24,5 m em 2 s, chegando a 13 m/s;
  - as luzes da potência foram de 0,35 a 5,75 e voltaram a 0,35 quando ele soltou;
  - virou 1,85 rad em 1 s;
  - em 81 passos, os tripés sempre se revezaram;
  - a IK chegou aos pés, e os pés cravados não escorregaram;
  - parado, as seis patas voltaram ao descanso.
- **O leve pilotado:**
  - entrou por trás, e a traseira abriu e fechou;
  - correu 17,8 m em 3 s;
  - no máximo chegou a 13 m/s, com as luzes acesas, e voltou a 7 m/s quando ele soltou;
  - parado, segurar o máximo não fez nada;
  - pelos botões de verdade, W + Shift levou ao máximo;
  - a arma leve deu 22 balas em 2,5 s (as contas davam 22) e matou 5 insetos;
  - mirando de lado, a arma parou a 54°;
  - mirando nas costas, um pouco do outro lado, ela ficou onde estava (a correção abaixo);
  - saiu por trás, ejetou sem vida, e "tentar de novo" o devolveu inteiro à vaga.

**Uma correção na torre,** que vale para o cerco ancorado e para o leve.

- **O problema:** com a mira bem nas costas, o rumo pedido pulava de +180° para −180° a cada balanço. A torre
  então trocava de lado no meio do caminho.
- **Como apareceu:** numa rodada, a torre do cerco parou a 151° em vez de 155°.
- **No leve seria pior:** o ponto cego dele é quase toda a traseira.
- **A correção:** com a mira no ponto cego de trás, a arma fica no lado em que já está. Para ir ao outro lado, quem
  mira passa pela frente.

### 69.5 A build no PC

Ele pediu "envia build pro pc. pode fechar e reabrir o jogo".

- **O enxame:** a biblioteca Linux foi refeita no PC, porque o C++ ganhou o `empurrar` na §67.2. A nova tem o
  `empurrar`.
- **A build:** exportei a versão Linux no Mac e copiei para `~/Builds/relatorio-final/jogo-novo/`.
- **A troca:**
  - o jogo já estava fechado;
  - o save foi copiado para `~/Builds/relatorio-final/save-20261205-202955`;
  - a build foi para `~/Games/RelatorioFinal/`, e o md5 bate com o do Mac;
  - reabri o jogo pela Steam.
- **O que ela leva:** a §67 (a pancada, a metralhadora do cerco, o R1), a §68 (a ordem de compra) e esta §69 (o
  leve aracnídeo).
- **O teste no PC:** com o jogo aberto, `--teste-andador` rodou sem janela, com `nice -n 19` e `bwrap`, e deu
  ANDADOR OK, com os mesmos números do leve no Mac. A pancada jogou 2 insetos para fora, então o `empurrar` da
  biblioteca nova funciona no Linux.

### 69.6 Escolhas minhas, para confirmar jogando

- **O espaço também liga o máximo.** Ele escreveu "shift no teclado/espaço". No controle, isso põe o X no máximo
  também, além do analógico até o fim.
- **O máximo não gasta nada,** não tem carga e não empurra sem o analógico. Se ele quiser um limite, dá para voltar
  com uma carga como a dos propulsores.
- **Os números:** 7 m/s no normal e 13 no máximo, e o giro de 2,2 rad/s.
- **As luzes** são laranja, da cor das faixas.
- **A escalada** da folha não entrou: subir em muros e prédios é um trabalho à parte.

### 69.7 Falta

- **Jogar o leve no PC.** Fotos no Mac não saíram: a tela estava bloqueada.
- **Comprar as máquinas** (a Etapa 4.1).

## 70. A arma do leve no teto e os gatilhos do cerco trocados (2026-12-05)

Ele pediu: "no mecha leve, coloca a arma na parte de cima e com giro 360 graus. no mecha cerco inverte os botoes que
acionam a metralhadora e canhao (l2 e r2)".

### 70.1 A arma do leve no teto

- **O modelo:** a torre saiu do queixo e foi para o teto do tórax.
  - Ela é um tambor claro com a faixa laranja, girando num anel escuro.
  - Em cima dele fica o garfo que segura a arma, a 2 m do chão.
  - A essa altura, o cano passa por cima das patas, da cabeça e da traseira em qualquer direção.
  - `leve.glb` saiu com 29 peças e 13 mil faces.
- **O que saiu do caminho:**
  - A caixa do sensor do teto saiu. O sensor agora são o olho e duas lentes pequenas na cara.
  - A antena foi para a ponta da traseira, longe do cano.
- **No jogo:**
  - A arma gira os 360°, a 4,5 rad/s: 180° em 0,7 s. O limite de 54° para cada lado acabou.
  - Para os lados ela desce os mesmos 26° das outras máquinas. Para a frente e para trás desce só 17°, senão o
    cano entraria na cabeça e na traseira. Entre os dois, o limite muda aos poucos.
  - Ao entrar e ao sair, a arma volta para a frente, porque a traseira sobe por baixo dela.

### 70.2 Os gatilhos do cerco

No cerco, a metralhadora passou para o R2 e o canhão para o L2. Agora o R2 é a metralhadora nas três máquinas.

| Botão | Leve | Andador | Cerco |
|---|---|---|---|
| R2 / clique | arma leve | metralhadoras (as duas) | metralhadora |
| L2 / botão direito | — | — | canhão |
| R1 / G | — | foguetes | morteiros (ancorado) |
| X / espaço | potência máxima (com o W) | — | ancorar |
| □ / X | pancada | pancada | pancada |
| △ / E | sair | sair | sair |

A dica dos botões na tela do cerco mudou junto.

### 70.3 Os testes


`--teste-andador` dá ANDADOR OK, e `--teste-jogo` e `--teste-etapa2` seguem OK.

- **O leve:**
  - mirando para trás, a arma do teto virou 179° em menos de 1,5 s, e o leve não virou junto;
  - atirando para trás, ela matou 4 insetos;
  - saindo com a arma virada para trás, ela voltou para a frente antes de a traseira subir;
  - o resto segue igual: a arma leve deu 23 balas em 2,5 s (as contas davam 22), e no máximo ele chegou a 13 m/s,
    com as luzes acesas.
- **O cerco:** pelos botões de verdade, o R2 deu 9 balas sem disparar o canhão, e o L2 disparou o canhão sem dar
  balas.
- **A §69 tinha** um teste da arma do queixo no ponto cego de trás. Ele saiu: com 360° não há mais ponto cego. A
  correção da torre na §69.4 segue valendo para o cerco ancorado.

### 70.4 Escolhas minhas, para confirmar jogando

- **A altura da arma,** a 2 m do chão. Mais baixa, o cano bateria nos joelhos e na traseira.
- **Para a frente e para trás, ela desce menos (17°).** Insetos a menos de uns 6 m bem na frente ou bem atrás
  ficam por baixo do tiro. Para isso há os pisões e a pancada.
- **O sensor do teto saiu.** O sensor agora são as lentes da cara, e a bússola segue vendo mais.

### 70.5 Falta

- Jogar o leve e o cerco com os gatilhos novos. Esta mudança ainda não foi ao PC.

## 71. A Etapa 4.1: as máquinas compradas (2026-12-05)

Ele mandou o commit e "segue pra proxima etapa". A próxima da tabela da §22 é a 4.1, planejada na §67.1: as
máquinas deixam de vir prontas.

### 71.1 Como fica na partida

- **A partida começa sem máquinas.** As três vagas e os guindastes já estão lá, vazios, desde o começo.
- **A pesquisa abre cada uma.** Na antena, os projetos novos são "Mecha leve", "Andador" e "Cerco", do tipo
  máquina, e cada um custa um crédito, como os outros.
  - O do andador só aparece depois do leve comprado.
  - O do cerco só aparece depois do andador comprado.
- **A carta Máquina paga.** Ela é uma carta nova na visão do drone, no grupo "Tropa e máquinas", ao lado da Tropa.
  - A carta mostra a próxima máquina da fila, com a miniatura dela e o preço.
  - Ela fica fechada, com o cadeado, enquanto o projeto não sai.
  - O clique (ou ✕, ou a tecla G) paga e manda o drone construir.
  - Uma de cada: com as três compradas, a carta diz "as três".

| Máquina | Metal | Biomassa | Obra |
|---|---|---|---|
| Leve | 150 | 20 | 60 s |
| Andador | 300 | 40 | 60 s |
| Cerco | 450 | 60 | 60 s |

- **O pagamento é na hora,** metal e biomassa juntos. Se faltar um dos dois, a carta diz quanto falta e não compra.
- **A obra:**
  - A máquina aparece na vaga de baixo para cima: primeiro as pontas das patas, depois o corpo. A beira do que já
    apareceu brilha laranja, como a solda.
  - O drone voa até a vaga, para ao lado dela e solda a beira.
  - O guindaste do hangar baixa a lança, desce a cabeça e solda junto.
  - A obra só anda com o drone em cima. Obra de prédio passa na frente; consertos esperam a máquina.
  - Em obra, ninguém entra. Perto da vaga, a tela mostra quanto já foi montado.
  - Pronta, toca o som de obra pronta e aparece a notícia "o leve está pronto".
- **A derrota volta ao começo da calma (§16),** e as máquinas voltam junto. Uma máquina comprada depois do retrato
  some, e o metal e a biomassa voltam com a partida. Uma que estava em obra no retrato volta em obra, do ponto em
  que estava.

### 71.2 No código

- **`Jogo`:**
  - `leve`, `pilotagem` (o andador) e `cerco` ficam vazios até a compra.
  - `comprar_maquina` cria a máquina em obra na vaga.
  - `restaurar_maquinas` põe e tira máquinas conforme o retrato.
  - `dar_maquinas` dá as três prontas; os testes e as fotos usam.
- **`Pilotagem`:** ganhou a `obra`, de 0 a 1. Enquanto ela não chega a 1, ninguém entra e o hangar não conserta
  nem rearma.
- **A chapa das máquinas** ganhou o `sobe`: some o que fica acima dessa altura, e a beira brilha. É o mesmo
  truque do corte das fotos (§46), em y.
- **`Base`:** o drone monta a `maquina_obra` depois das obras dos prédios e antes dos consertos.
- **`Hangar`:** as gruas agora são por vaga, não por máquina, porque a vaga existe antes da compra.
- **A carta Máquina:** a miniatura dela é a própria máquina, retratada como as dos prédios.

### 71.3 Os testes

`--teste-andador` começa agora pela compra, numa partida sem máquinas, e só depois dá as três prontas para o resto.
Ele dá ANDADOR OK, e `--teste-jogo`, `--teste-etapa2` e `--teste-tropa` seguem OK, sem erro de script.

- A partida começou sem máquinas, com as três vagas e os guindastes no lugar.
- Na pesquisa, o leve aparece; o andador e o cerco não.
- **Sem o projeto:** a carta Máquina ficou fechada e não comprou.
- **Com o projeto:**
  - a carta pagou o leve uma vez só (150 de metal e 20 de biomassa), mesmo apertada duas vezes;
  - em obra, não dava para entrar.
- **A obra:** o drone soldando e o guindaste baixado montaram o leve em 62 s. A obra nunca voltou para trás, e na
  metade a beira estava a 1,07 m do chão, de 2,13 m.
- **Pronto:**
  - o robô pôde entrar;
  - a pesquisa passou a mostrar o andador, e o cerco ainda não.
- **O retrato de antes:** um andador comprado depois dele sumiu ao voltar, e o leve ficou como estava.

### 71.4 Escolhas minhas, para confirmar jogando

- **A compra é na visão do drone,** numa carta, como os prédios. Assim o metal da máquina disputa com o das torres
  no mesmo lugar.
- **A tecla G** escolhe a carta. O M já é o de voltar ao robô.
- **Paga tudo na hora,** e não aos poucos como o conserto.
- **Os preços e os 60 s** são os da §67.1.
- **Obra de prédio passa na frente da máquina,** e a máquina passa na frente dos consertos.
- **Uma máquina comprada conta como comprada já em obra.** O projeto da próxima aparece na pesquisa assim que ela é
  paga, sem esperar a obra acabar.

### 71.5 Falta

- **Jogar a etapa.** Para comprar o leve, a partida precisa de um crédito de pesquisa (um relatório mandado pela
  antena), 150 de metal e 20 de biomassa.
- **Um save de antes** volta com as três máquinas prontas, porque o retrato dele tem as três.
- **A carta e a máquina nascendo** não foram vistas na tela: os testes rodam sem janela.
- **Nada disso foi ao PC** nem tem commit.


## 72. A Etapa 5 no plano e o primeiro passo: os anéis e o posto avançado (2026-12-05)

Ele mandou "commit e push. segue pra proxima etapa". A §71 foi no commit 19b497a, com push. A próxima da §22 é a 5,
"o mapa inteiro". Ela é grande, então virou passos, e o primeiro já está feito aqui.

### 72.1 O que da Etapa 5 já existia

- **O mapa de 2 km e os ninhos** (§37 e §38): a horda sai de cinco ninhos a 165–225 m da base, e o jogador pode
  derrubá-los.
- **Os lugares de pesquisa espalhados**, com o farol que só aparece a 500 m (§37.3), e o estudo com △ (§51).
- **As ideias da §35** entraram todas na §37.
- **As jazidas já iam ficando mais ricas** com a distância (400, 900, 2.000 e 3.000 de metal), mas só no estoque, e
  todas a menos de 300 m. O território vai até 470 m.

### 72.2 Os passos

| Passo | O quê | Pronto quando |
|---|---|---|
| 5.1 | **Os anéis e o posto avançado.** Jazidas mais ricas longe, no estoque e no ritmo; um anel de fora sorteado pelo planeta; o posto avançado com rede própria, garagem, tremonha e munição. **Feito aqui.** | Vale a pena montar longe do módulo |
| 5.2 | **A horda contra a expansão.** Os caçadores da §12.2: uma parte da horda vai atrás dos postos e dos prédios fora do muro. O barulho escolhe o alvo. Mexe no enxame em C++ (cada onda com o alvo dela). **Feito na §73.** | Um posto longe precisa de defesa |
| 5.3 | **Os rascunhos 2D do estágio 3:** o escavador, o bombardeiro e a matriz, com três caminhos cada (a regra da §55). **Rascunhos na §74; ele escolheu G1, B1 e M1, e o 3D está na §75.** | Ele escolhe os três corpos |
| 5.4 | **O estágio 3 na partida:** o marco 2, as três espécies, o túnel com aviso, o sensor sísmico e a torre antiaérea. **Feito na §76.** | A horda do estágio 3 pede respostas novas |
| 5.5 | **O estágio 4:** o marco 3, as elites mais comuns, o teto e a torre pesada. **Feito na §78.** | O meio da partida tem fim |
| 5.6 | **As outras armaduras:** o caça (voo, estágio 4) e o buggy de seis rodas guardado na §65, com rascunho 2D antes. **A folha do caça está na §78.6. Ele escolheu o caça C1 e o buggy S1; o 3D está na §79.** | Cada armadura tem um papel que as outras não têm |

O colosso, o estágio 5 e as sondas antigas ficam na Etapa 6, como na §22.

### 72.3 Os anéis

- **O teor.** Cada jazida tem um teor, que multiplica o ritmo do extrator (`Num.teor`).

  | Anel | Distância | Jazidas | Metal em cada | Teor | Metal por segundo |
  |---|---|---|---|---|---|
  | O pouso | até 40 m | 3 | 400 | ×1 | 0,35 |
  | A planície | 95–115 m | 4 | 900 | ×1,25 | 0,44 |
  | O cinturão dos ninhos | 170–195 m | 3 | 2.000 | ×1,5 | 0,53 |
  | Longe | 245–290 m | 3 | 3.000 | ×1,75 | 0,61 |
  | **O anel de fora** (novo) | 320–430 m | 4 | 5.000 | ×2,25 | 0,79 |

- **O anel de fora é sorteado pelo planeta**, uma jazida em cada quarto da volta, longe de ninhos e lugares (45 m).
  Vêm junto duas fissuras a 250–420 m.
  - O sorteio é separado do resto: os ninhos e os lugares de um planeta não mudam, e o save de antes continua.
  - As jazidas do save antigo guardam o estoque pela ordem, e as novas entram no fim, cheias.
- **Na visão do drone,** o número em cima da jazida ganhou o teor: "5000 · ×2,25". As do anel de fora são maiores e
  brilham mais.

### 72.4 O posto avançado

Um prédio novo, aberto pelo projeto "Posto avançado" na pesquisa. A carta, "Posto", fica no grupo "Metal e
biomassa" da visão do drone, com a tecla ]: era a que sobrava, e assim as outras cartas não mudam de tecla.

| Custo | Vida | Tamanho | Obra | Energia | Rede | Barulho |
|---|---|---|---|---|---|---|
| 180 de metal | 900 | 3 × 3 células (6 m) | 22 s | +4 | 32 m | 1 |

- **Onde vai:** a pelo menos 110 m do módulo e 60 m de outro posto, dentro do território. Ele não precisa de rede.
  A frente da garagem e a da tremonha precisam de chão livre.
- **A rede própria.** O posto é um nó da rede por conta dele, de 32 m. O relé no mastro fala com o módulo sem cabo,
  e o prato fica virado para o módulo. Um extrator longe entra na rede sem a fila de postes (de 400 m seriam uns
  vinte postes).
- **A garagem e a tremonha.** São as mesmas do módulo (§39), a garagem a oeste e a tremonha a leste.
  - Com carga, o coletor despeja no depósito mais perto: o módulo ou um posto.
  - Sem trabalho, ele se guarda na garagem do mesmo depósito e sai de lá na próxima viagem.
  - Na sirene, ele volta ao depósito mais perto.
  - Se o posto cai, quem estava guardado nele sai e volta para o módulo.
  - O coletor novo continua saindo do módulo, que é quem imprime.
- **A munição.** Perto do posto, o robô repõe granadas, mísseis e morteiros como no módulo (§52). A tela diz "o
  posto repõe".
- **O muro e o portão** podem ir até 32 m do posto, o mesmo raio da rede dele. Na visão do drone, com o muro
  escolhido, o anel em volta de cada posto fica mais forte, além do anel do módulo.
- **Na bússola,** cada posto é uma casinha menor que a do módulo.
- **O modelo**, no branco do módulo:
  - a sapata de concreto com a borda listrada;
  - o casulo de oito lados, com a faixa laranja, a faixa acesa, a cúpula e a porta ao sul;
  - a garagem dentro de um anexo, a oeste, e a tremonha com a caixa da esteira, a leste;
  - o mastro do relé a nordeste, com o prato e a luz vermelha piscando;
  - o gerador de aletas a noroeste (a energia própria);
  - a estante de munição com as caixas e a lâmpada verde, a sudeste;
  - o poste do holofote a sudoeste.
- **O "conserto" da §8.2** ficou com o drone e o hangar. O drone já voa até qualquer prédio (§51), e as máquinas
  consertam na vaga.

### 72.5 O arco de espera da horda (C++)

- **O problema:** a onda espera num arco fora da base antes de investir. O enxame media a base pela estrutura mais
  longe do módulo.
  - Um extrator a 270 m (já possível antes) punha o arco a uns 300 m, além dos ninhos.
  - Com o posto a 400 m, a onda sairia do ninho andando para fora.
- **A correção:** o arco conta só as estruturas a até 120 m do módulo (`BASE_MEDIDA`, em `enxame.cpp`).
  - Com o posto a 391 m, a base medida ficou em 39 m.
  - As bibliotecas do Mac e do Linux foram compiladas de novo. A do Linux, no PC: só a biblioteca, o jogo de lá
    não mudou.

### 72.6 Os testes

- **A bateria nova,** `godot --headless --path . -- --teste-posto` ("POSTO OK"):
  - os anéis: 3, 4, 3, 3 e 4 jazidas, com 400, 900, 2.000, 3.000 e 5.000 de metal. O de fora ficou a 401, 380,
    346 e 400 m do módulo.
  - o posto entra a 391 m, ao lado da jazida de fora, e o muro cabe perto dele mas não a 45 m.
  - o posto vira um nó da rede, e o extrator longe fica nela sem poste.
  - o arco de espera da horda: a base mede 39 m, com o posto a 391 m.
  - o teor: em 10 s, o extrator longe juntou 7,9 e o de perto 3,5 (×2,25).
  - o coletor sai do módulo, carrega no extrator longe e despeja na tremonha do posto (103 s de jogo). Sem
    trabalho, se guarda na garagem do posto (8 s) e sai de novo por ela.
  - com o extrator cheio de novo, vai o do posto, e o do módulo fica em casa.
  - um coletor solto perto do posto se guarda na garagem dele: dois guardados lá.
  - o robô ao lado do posto repõe 2 granadas em 0,9 s, e a tela diz "o posto repõe".
  - o posto cai: o guardado sai e volta ao módulo, o que voltava com carga refaz a volta, e o extrator longe sai da
    rede.
- **As de antes,** depois das mudanças nos coletores: JOGO OK (5 ciclos, 254 de metal), ETAPA2 OK, TROPA OK, e
  ANDADOR OK (138 passos, antes da última mudança, que não mexe nele).
- **As fotos,** `godot --path . -- --foto-posto` (`tools/capturas/posto_*.png`): de frente, a garagem, a tremonha,
  o relé, de cima, com a jazida, o coletor despejando e a visão do drone com o muro.
  - Num chão inclinado, a sapata do posto entra no morro de um lado. É o mesmo dos outros prédios.
  - A foto da visão do drone mostrou duas coisas, já acertadas: o posto tinha pegado a tecla 7 e empurrado as
    outras, e o anel do muro (30 m) e o da rede (32 m) apareciam como dois anéis colados.

### 72.7 Escolhas minhas, para confirmar jogando

- **O teor sobe com o anel,** de ×1 a ×2,25. Longe rende mais que o dobro, mas o coletor anda mais.
- **O posto custa 180** (um pouco mais que a fábrica) e pede o projeto. Ele não precisa de rede para ser posto.
- **110 m do módulo,** para ser um posto e não um segundo módulo.
- **A garagem e a tremonha no mesmo lado do módulo** (oeste e leste). O posto não gira.
- **O coletor procura o depósito mais perto em linha reta,** não pelo caminho.
- **Quem está mais perto pega a viagem.** Sem isso, o coletor do módulo atravessava 400 m enquanto o do posto
  ficava parado ao lado do extrator.
  - Um coletor não sai para um extrator se outro está guardado num depósito mais de 30 m mais perto dele, ou
    voltando para um depósito assim (fica livre logo, ali).
  - Se um que já vem de longe tem 30 m a mais de caminho que um que acabou de ficar livre, o livre toma a vez, e o
    de longe volta.
- **As cartas da visão do drone podem ficar um pouco mais estreitas** (56 px no mínimo, eram 64). Com o posto,
  a fileira tem 18 cartas e, numa tela estreita, a última passava da borda.
- **O posto ainda não é alvo da horda.** A horda vai ao módulo; quem passa perto morde o que está no caminho.
  Isso muda no passo 5.2.

### 72.8 Falta

- **Jogar:** pôr um posto longe e ver se vale a pena; o tamanho, o preço e a distância.
- **O passo 5.2,** que põe o posto em risco.
- **Os anéis num chão com morros:** o da rede e o do muro são planos, na altura do prédio. Longe do módulo, onde o
  chão sobe e desce, partes deles somem atrás dos morros. Fazer seguir o chão se incomodar jogando.
- **Nada disso foi ao PC** nem tem commit.

## 73. O passo 5.2: os caçadores, a horda contra a expansão (2026-12-05)

Ele mandou "commit e segue". O 5.1 foi no commit a0ccd4e (sem push). O 5.2 é o da tabela da §72.2: uma parte da
horda vai atrás dos postos e dos prédios fora da base, e o barulho escolhe o alvo (os caçadores da §12.2).

### 73.1 O alvo

- **Fora da base** é a mais de 120 m do módulo, a mesma medida do arco de espera (§72.5). Dentro disso, a horda
  que vem ao módulo já passa por tudo.
- **Os grupos.** Os prédios prontos de fora, a até 40 m uns dos outros, são um grupo. Os muros e os portões não
  contam. Um posto e o extrator dele formam um grupo; um extrator sozinho com a fila de postes, outro.
- **O barulho escolhe.** O barulho de um grupo é a soma do barulho dos prédios dele (o posto 1, o extrator 1, o
  digestor 1, a forja e a fábrica 2, o geotérmico 4). O grupo de mais barulho é o alvo da horda. Um grupo sem
  barulho (só postes e painéis) não é caçado.
- **Os alvos dentro do grupo** são os prédios barulhentos. Os outros, e os muros, são mordidos quando estão no
  caminho.
- **Uma caçada por horda,** no máximo.

### 73.2 Quantos vão

- **A parte da horda** sobe com o barulho do alvo: 20% com barulho 1 (um posto sozinho), 25% com 2 (o posto e o
  extrator dele), 5% a mais por ponto, até 40%.
- Sai um pouco de cada espécie, e o que o arredondamento come vai para as espécies com mais bichos.
- **Com menos de 5 caçadores, não vai ninguém.** Nas primeiras hordas (12 a 20 insetos) um posto com extrator ainda
  passa; da quarta em diante, já é caçado.
- O resto da horda vem para a base nas ondas de sempre. A conta total não muda.

### 73.3 Como caçam

- **Saem 10 s depois da primeira onda,** do ninho vivo mais perto do alvo.
- **Esperam num arco em volta do alvo,** fora do alcance das torres (o raio do grupo, com os muros em volta, mais a
  distância de espera de sempre), e investem juntos, como as ondas da base (§28).
- **Investem pelo campo de caça deles:** o mesmo caminho por custo da §12.2, com o muro custando pela vida. Eles
  acham o ponto fraco do muro do posto, mordem o que está no caminho e mordem os alvos.
- **Quando um alvo cai,** o campo fica com os que sobraram. **Sem nenhum,** o campo apaga, e eles vêm para a base
  pelo campo dela.

### 73.4 O que o jogador vê

- **Na sirene:** "a horda sai do ninho do norte; caçadores vão atrás do posto do nordeste".
- **Na horda:** "CAÇADORES: uma parte da horda vai atrás do posto do nordeste", depois "OS CAÇADORES PARARAM:
  esperam perto do posto...", "CAÇADORES: atacam o posto..." e, se o alvo cai, "derrubaram o posto do nordeste e
  vêm para a base".
- **Na bússola:** o posto caçado pisca em vermelho e, fora da faixa, vira uma seta vermelha na ponta. Outro prédio
  caçado (um extrator longe) ganha um quadradinho vermelho.

### 73.5 O enxame (C++)

- **Cada onda tem um campo.** O 0 é o da base, até o módulo. Os de caça (`novo_campo`) levam aos alvos de um
  grupo, e cada um guarda o centro e o raio do grupo para o arco de espera.
- **Os campos de caça** são refeitos junto com o da base, na mesma tarefa ao lado (§31), quando um muro abre ou
  fecha. O primeiro sai na hora, para a onda já sair com ele.
- **Os caçadores não mordem o módulo** de longe: a mordida "no alvo" de perto é só do campo da base. No alvo de caça,
  eles mordem o prédio como mordem um muro. Os voadores mergulham no alvo mais perto do campo deles.
- **Sem alvo** (`definir_campo` vazio), o campo apaga e a onda passa a seguir o da base.
- As bibliotecas do Mac foram compiladas de novo. A do Linux fica para a próxima build no PC.

### 73.6 Os testes

- **A bateria nova,** `godot --headless --path . -- --teste-caca` ("CACA OK"):
  - o alvo: o posto do sudoeste, a 341 m do módulo, com o extrator dele (barulho 2, 2 prédios, raio 8 m). O
    extrator dentro da base ficou fora.
  - a sirene já diz o alvo. A sexta horda (39 insetos) mandou 10 caçadores (25%) e 3 ondas para a base.
  - os caçadores saíram com o campo deles do ninho mais perto, a 172 m do posto, e pararam perto dele 15 s depois,
    nenhum na base.
  - investiram e derrubaram o posto e o extrator em 27 s, sem perder ninguém: **um posto sem defesa cai depressa.**
  - sem alvo, o campo apagou, e eles vieram para a base: a distância média ao módulo foi de 344 a 132 m em 25 s.
  - no teste, as ondas da base saem da conta depois da divisão, para olhar só os caçadores.
- **As de antes,** com o enxame novo: JOGO OK, ETAPA2 OK, TROPA OK, POSTO OK e ANDADOR OK (138 passos).
- **As fotos,** `godot --path . -- --foto-caca` (`tools/capturas/caca_*.png`): os caçadores chegando ao arco de espera, com o posto na frente; o ataque, mordendo o posto ao lado do extrator, das
  duas torres e do muro; e a tela do robô perto do módulo, com o posto caçado em vermelho na bússola e o extrator num
  quadradinho vermelho.

### 73.7 Escolhas minhas, para confirmar jogando

- **120 m e 40 m:** fora da base a partir de 120 m do módulo; grupo a até 40 m.
- **A parte da horda:** de 20% a 40%, pelo barulho do alvo, com mínimo de 5 insetos.
- **Uma caçada por horda,** no grupo de mais barulho. Com dois postos, o outro fica para outra horda.
- **Os caçadores saem 10 s depois da primeira onda:** o jogador escolhe entre a base e o posto.
- **Depois do alvo, vêm para a base,** e não para outro grupo de fora.

### 73.8 Falta

- **Jogar:** um posto longe com e sem defesa, e ver se a parte da horda é justa.
- **O caminho pelo muro do posto** não teve teste próprio: é o mesmo campo por custo da base.
- **Nada disso foi ao PC.** O commit é o 57c54cc, com push (§74).

## 74. O passo 5.3: os rascunhos 2D do escavador, do bombardeiro e da matriz (2026-12-05)

Ele mandou "faz commit e push. o pc bazzite pode fechar o jogo e por pra dormir. depois cai pro 5.3". O 5.2 foi no
commit 57c54cc, com push. O jogo no PC foi fechado. O PC não dormiu: pelo ssh, o `systemctl suspend` pede a senha
no próprio PC (o polkit), e o `sudo` também. Ficou acordado.

O 5.3 é o da tabela da §72.2: as três espécies novas do estágio 3 em rascunho 2D, três caminhos cada, antes do 3D
(a regra da §55).

### 74.1 As folhas

- **O desenho:** `tools/rascunhos_insetos.py`, com a folha, as vistas e o PNG de `rascunhos_2d.py` e as cores da
  família dos insetos (`insetos.py`). Rodar: `python3 tools/rascunhos_insetos.py [escavador] [bombardeiro] [matriz]`.
- **As folhas:** `tools/capturas/rascunho2d_escavador.png`, `rascunho2d_bombardeiro.png` e `rascunho2d_matriz.png`.
  Cada caminho tem duas vistas (de lado e na ação), o robô de 1,2 m e a régua.
- **Da família:** a casca ocre de placas, as juntas escuras, as pontas claras, as frestas e os olhos em brasa e as
  canelas em lâmina com dentes (§29).
- **Os tamanhos são os da §12.1:** o escavador com uns 0,7 m de alto, o bombardeiro com 1 m de asa e a matriz com
  3 m. A primeira versão das folhas saiu maior (um escavador de 2,4 m de comprido, um bombardeiro de uns 2,5 m de
  asa) e foi reduzida para a tabela. O 3D (§75) segue o tamanho dos insetos do jogo, que é maior que a tabela.

### 74.2 O escavador

| | O corpo | Como cava | O aviso no chão |
|---|---|---|---|
| **G1 · Toupeira** | Baixo e largo, com escudo em cúpula; as patas da frente são pás | De cabeça, jogando a terra para trás | O chão estufa num monte que racha aceso |
| **G2 · Broca** | Comprido (1,6 m) e baixo, de gomos, com seis pares de patas curtas; a cabeça é um cone de placas em espiral | Gira a cabeça e fura o chão de vez | O chão afunda num funil com anéis acesos |
| **G3 · Ácido** | De patas altas, com foices na frente e uma glândula de ácido nas costas | Baba o ácido, o chão vira lama verde e ele afunda devagar | Uma poça verde que borbulha e acende |

### 74.3 O bombardeiro

| | O corpo | O ataque | O estouro |
|---|---|---|---|
| **B1 · Vespa-bomba** | Cintura fina e um abdome grande, de faixas acesas em brasa | Mergulha dobrando o saco para a frente, por baixo do corpo | Fogo. O mais rápido e o de menos vida |
| **B2 · Besouro-telha** | Casca grossa, élitros abertos no voo, as costuras da casca acesas | Fecha a casca e cai reto, como uma telha | Na batida. O mais lento e o de mais vida |
| **B3 · Libélula de ácido** | Comprida, quatro asas, olhos enormes; a cauda de gomos acaba num saco de ácido | Não mergulha: dá um rasante e arrasta a cauda no telhado | Ácido, que corrói o prédio por uns segundos |

### 74.4 A matriz

| | O corpo | As crias | O ponto fraco |
|---|---|---|---|
| **M1 · Rainha-sacola** | Um saco de ovos translúcido nas costas, com os ovos acesos e cintas de casca | Caem por fendas embaixo do saco, enquanto ela anda | O saco: o tiro nele mata as crias de dentro |
| **M2 · Mãe-carregadora** | Larga e baixa, com um cesto de espinhos nas costas, cheio de crias | Pulam em leque quando ela para ou apanha | Derrubar a mãe antes de ela parar |
| **M3 · Ovipositor** | Comprida, com uma cauda de gomos que acaba numa agulha acesa | Ela para, crava a cauda e deixa um grupo de ovos acesos no chão, que chocam uns segundos depois | Estourar os ovos antes de chocarem |

- **As crias** são rastejadores pequenos, de patas abertas e olhos acesos, menores que o corredor.
- **A colmeia que anda ficou de fora:** é o papel do colosso ("um ninho que anda", §12.1).

### 74.5 Escolhas minhas, para ele ver

- **O ácido do G3 e do B3** é o verde do cuspidor (§12.1). Escolher um deles aproxima as espécies pela cor e pelo
  efeito.
- **O B3 muda o ataque:** a §12.1 diz que o bombardeiro mergulha; a libélula dá um rasante.
- **Os números** (a vida, a velocidade, o dano, o tempo do túnel, o ritmo das crias) ficam para o 5.4 e para jogar.

### 74.6 Falta

- **Ele escolhe um corpo de cada:** G1, G2 ou G3; B1, B2 ou B3; M1, M2 ou M3. Depois, o 3D no Blender
  (`tools/insetos.py`) e o passo 5.4.
- **Nada no jogo mudou.** Sem commit.

## 75. O estágio 3 em 3D: a toupeira, a vespa-bomba e a rainha-sacola (2026-12-05)

Ele escolheu "g1, b1, m1". Com isso, o 5.3 fechou (§72.2). Os três foram ao 3D no Blender, no mesmo esquema de
peças das outras espécies (tórax, cabeça, mandíbulas, abdome, patas, braços e asas), para o C++ montar no 5.4.

### 75.1 O tamanho

- **Os insetos do jogo são maiores que a tabela da §12.1** desde a §29: o corredor tem o corpo a 1 m, e os joelhos
  dele passam da cabeça do robô. As folhas 2D da §74 seguiram a tabela. O 3D segue a família do jogo, contra o
  corredor.
- **O escavador:** o corpo a 0,6 m, o escudo a uns 1,2 m e 2,6 m de comprido. A mesma massa do corredor, que tem a
  mesma vida.
- **A vespa-bomba:** uns 3 m de comprido e 4,5 m de asa (escala 1,25). Maior que o zumbidor.
- **A rainha-sacola:** o corpo a 1,9 m, uns 4 m de alto e 6,5 m de comprido (escala 1,9). Duas vezes o corredor.

### 75.2 As peças (`tools/insetos.py`)

- **O escavador** (`escavador()`):
  - o tórax com o escudo em cúpula, de espinhos no alto e no rebordo da frente;
  - o abdome de placas, achatado; a cabeça em cunha debaixo do escudo, com o focinho de osso;
  - dois pares de patas e, na frente, os braços com as pás (as peças `braco` e `foice`, como as foices do
    corredor). A pá (`pa()`) é uma concha larga, de bordas serrilhadas, com quatro garras de osso.
  - O `ataque` leva as pás para dentro do chão.
- **A vespa-bomba** (`bombardeiro()`):
  - o saco de fogo é a brasa por dentro e seis anéis de casca por fora, com as frestas acesas entre eles, e o
    ferrão na ponta; a cintura fina;
  - a cabeça redonda de olhos grandes acesos; três pares de patas penduradas; dois pares de asas.
  - A `cauda` é -1,7: no ataque, o saco dobra para a frente, por baixo do corpo. É a conta da cauda do ferrão, ao
    contrário.
- **A rainha-sacola** (`matriz()`):
  - o tórax como o do corredor, com as placas de rebordo serrilhado;
  - o saco é uma membrana translúcida (o material `asa`) com 32 ovos acesos dentro, quatro cintas de casca com
    espinhos, veias escuras de ponta a ponta e três fendas acesas embaixo, por onde caem as crias;
  - a cabeça baixa, de crista, seis olhos e presas de osso; três pares de patas de lâmina compridas.
  - Na folha, as crias são rastejadores a 42% do tamanho.
- **Fora do jogo, por ora:** os três ficam em `ESTAGIO3`, e não em `ESPECIES`. A exportação (`exportar`) continua
  com as sete de antes até o C++ ganhar as espécies novas, no 5.4.
- **A carcaça da vespa** deita o saco para trás. A regra da cauda do ferrão o deixaria em pé.

### 75.3 A folha

- `blender -b --factory-startup -P tools/insetos.py -- estagio3 tools/capturas/insetos_estagio3.png`
- Oito painéis: o escavador andando e cavando (a frente num monte de terra, as pás no chão); a vespa voando e no
  mergulho; a rainha-sacola andando e com as crias embaixo; o perfil do robô, do corredor e dos três; e as
  carcaças. O corredor e o robô de 1,2 m dão a escala.

### 75.4 Escolhas minhas, para ele ver

- **Os tamanhos da §75.1**, pela família do jogo e não pela tabela.
- **As crias** como rastejadores pequenos. No 5.4 decide-se se viram uma espécie própria ou os rastejadores mesmo.
- **A vespa-bomba no mergulho:** o saco por baixo, com o ferrão para baixo, como nos rascunhos.

### 75.5 Falta

- **Ele ver a folha 3D.**
- **O passo 5.4:** as três espécies no C++ (o túnel do escavador com o aviso no chão, o mergulho e o estouro da
  vespa, as crias da rainha), exportar os três para `assets/insetos`, o marco 2, o sensor sísmico e a torre
  antiaérea.
- **Sem commit.**

## 76. O passo 5.4: o estágio 3 na partida (2026-12-06)

Ele disse "segue pra proxima" depois do 3D da §75. Este é o passo 5.4 da §72.2: o marco 2, as três espécies do
estágio 3 (o escavador, a vespa-bomba e a matriz), o túnel com aviso, o sensor sísmico e a torre antiaérea.

### 76.1 O marco 2

- **Na antena, depois do marco 1:** 400 dados, 6 espécies lidas no escâner, 8 relatórios enviados e 60 s de
  transmissão (o marco 1 pede 200, 3, 4 e 40 s). A antena mostra o próximo marco com o texto e o que falta.
- **Sobe o planeta para o estágio 3** e abre, de graça, a torre antiaérea e o sensor sísmico. Antes disso, os dois
  aparecem no menu do drone com "chega com o marco 2 (na antena)".
- **O estágio 3:** o teto da horda vai a 520 (era 320 no 2), e cada horda vale 1,6 vez a do ciclo (era 1,3).
- **Os marcos viraram uma lista** (`Num.MARCOS`), para o marco 3 do 5.5. O jogo salvo de antes, com o marco como
  sim ou não, abre como marco 1.

### 76.2 O escavador e o túnel

- **O escavador** tem a vida do corredor (8), anda a 7 m/s e morde 6. Ele não ataca a borda da base.
- **Quando cava:** fora da base, a mais de 6 m da borda, no ataque, sem estar mordendo. Afunda em 1,6 s e anda embaixo
  da terra a 3 m/s, no mínimo 12 s. Embaixo da terra ele não leva tiro (a torre, o robô e a tropa não o acham).
- **A saída:** perto de um prédio de dentro da base (não do muro), do lado de onde ele veio, a 2,5–6 m da borda do
  prédio, num lugar livre por onde o enxame anda.
- **Um túnel por onda:** os escavadores da mesma onda a até 30 m da entrada usam o mesmo túnel e saem um depois do
  outro, a cada 0,8 s, para atacar ali dentro.
- **O aviso no chão, para todos:** 6 s antes de abrir, o chão estufa na saída. Um monte de terra cresce e treme, com
  rachaduras brilhando, poeira e um ronco, e aparece o aviso "O CHÃO TREME". Depois o monte abre num buraco, com o
  aviso "TÚNEL ABERTO" e perto de que prédio. O buraco fecha 20 s depois de vazio.
- **Com o sensor sísmico:** ele ouve desde a hora em que eles cavam, se a saída fica a até 70 m dele. No lugar
  aparecem um anel vermelho no chão, um feixe de 30 m e a conta "TÚNEL 14 s". Na bússola aparece uma marca vermelha
  com os segundos, e o aviso diz perto de que prédio ("sai perto da torre em 22 s"). No monte, vira notícia ("o túnel
  vai abrir, perto da torre, em 6 s").

### 76.3 A vespa-bomba

- **Voa e não morde:** 12 de vida (4 tiros da antiaérea), 8,5 m/s. Na onda, paira no ponto dela do arco, a 6 m.
- **No ataque:** escolhe o prédio mais perto (o muro conta 3 vezes a distância: ela passa por cima dele) e voa a 9 m
  de altura. A 16 m do prédio, mergulha (1,9 vez mais rápida) e estoura quando chega.
- **Estoura de qualquer jeito, até quando morre:** derrubada no ar, ela estoura onde está. Raio de 4,5 m: 150 nos
  prédios (o cilindro tem 600 e a torre leve 300) e até 30 no robô e na tropa, menos longe do meio. Perto, o estouro
  sacode a câmera.
- **Deixa carcaça** como as outras.

### 76.4 A matriz

- **A elite do estágio 3:** 200 de vida (25 corredores), 2,8 m/s, 18 de mordida e 3 vezes o dano nos prédios. Na
  conta da horda, cada uma vale 10 vagas.
- **A frente é dura e o saco é fraco:** o tiro de frente faz 0,7 do dano, e o de trás faz 2 vezes.
- **As crias:** ela nasce com 18 e, esperando, investindo ou mordendo, solta 3 a cada 7 s atrás dela. São
  rastejadores pequenos (metade do tamanho e da vida) da mesma onda.
- **O tiro por trás mata cria:** cada tiro que acerta o saco mata uma cria lá dentro. Morta a matriz, as de dentro
  morrem com ela.

### 76.5 A horda do estágio 3

- **Desde a primeira horda do estágio 3:** o escavador (5% a 10%) e a vespa-bomba (4% a 10%), crescendo a cada ciclo.
  O couraçado e o cuspidor já vêm na parte cheia.
- **A matriz, da segunda horda do estágio 3:** uma, e duas da quinta, se a horda tiver ao menos 30 vagas por matriz.

### 76.6 A torre antiaérea e o sensor sísmico

- **A torre antiaérea** (110 de metal, 320 de vida, 2x2, gasta 3 de energia, tecla Y). Atira só em quem voa (o
  zumbidor e a vespa) até 48 m: 3 estilhaços por segundo, 3,5 de dano num raio de 1,6 m. Uma base de concreto, um
  anel que gira, um garfo com dois pares de canos que sobem e um radar que gira.
- **O sensor sísmico** (60 de metal, 150 de vida, 1x1, gasta 1 de energia, tecla U). Uma estaca com uma luz verde
  que fica vermelha e pisca quando ouve um túnel, e uma onda no chão.
- **No menu do drone,** na DEFESA, depois da torre: as teclas das cartas de baixo mudaram de lugar.

### 76.7 O enxame (C++)

- **Dez espécies:** 7 escavador, 8 bombardeiro e 9 matriz. Os corpos são os da §75 (`assets/insetos`).
- **O túnel:** três estados novos (cava, túnel e sai). Embaixo da terra, o inseto sai do hash: nem tiro nem
  empurrão o acham.
- **Consultas novas:** o voador mais perto (a antiaérea), os eventos (estouro, cavou, saiu e crias), os túneis
  abertos, as crias, a espécie e o rumo de um inseto.
- **A .so do Linux não foi refeita:** precisa ir ao PC antes da próxima build.

### 76.8 Os testes

- **A bateria nova,** `godot --headless --path . -- --teste-estagio3` ("ESTAGIO3 OK"):
  - **o marco 2** levou 60 s de jogo na antena: o estágio foi a 3, a antiaérea e o sensor abriram, e não há marco
    depois dele (o 3 vem no 5.5). Antes, o menu dizia "chega com o marco 2".
  - **a mistura:** no estágio 2, nenhuma das três. Na primeira horda do estágio 3, 2 escavadores e 2 vespas, sem
    matriz. Da segunda em diante, uma matriz, e duas da quinta. A horda do estágio 3 é maior que a do 2 no mesmo ciclo.
  - **o escavador com o sensor:** quatro escavadores soltos a 69 m do módulo (a base tem 24 m) cavaram juntos num
    túnel só. A saída ficou a 9 m do módulo, perto da torre. Embaixo da terra, a torre e o robô não os acham. O
    sensor ouviu na hora, com 22 s pela frente. O chão estufou e abriu 6,1 s depois, e os quatro saíram em 2,5 s, junto
    da saída.
  - **sem o sensor:** ninguém ouviu, e o monte estufou 9 s depois de cavarem (6 s antes de abrir).
  - **a vespa sem antiaérea:** três vespas mergulharam num cilindro a 37 m do módulo em 8 s: três estouros nele e 450
    de vida a menos (150 cada).
  - **a vespa contra a antiaérea:** quatro vespas vieram de 95 m. A antiaérea deu 10 tiros e derrubou as quatro antes
    do mergulho, sem levar dano.
  - **a matriz:** nasce com 18 crias e soltou 6, em levas de 3. Cinco tiros por trás mataram 5 crias no saco (de 12
    para 7); três tiros pela frente, nenhuma, e foram blindados. Morta, as crias de dentro somem e ela para de soltar.
  - **uma horda de verdade** (ciclo 9, logo depois do marco 2, 72 insetos) trouxe escavadores, vespas e uma matriz.
- **Os erros achados no caminho:** o túnel novo fechava no mesmo passo em que abria (o primeiro escavador ainda não
  contava como cavando), e começava com 0 s de falta, o que estufava o chão na hora. Os dois foram consertados no C++.
  E o aviso do sensor lia a conta do túnel antes de ela existir (um erro de script), consertado em `tuneis.gd`.
- **As de antes,** com as dez espécies e os marcos em lista: JOGO OK, ETAPA2 OK (o marco 1 segue igual), TROPA OK,
  POSTO OK, ANDADOR OK (138 passos) e CACA OK.
- **As fotos:** `godot --path . -- --foto-estagio3` (`tools/capturas/estagio3_*.png`): a antiaérea e o sensor perto do
  módulo; os escavadores cavando, com a terra em volta; o monte estufando, com as rachaduras acesas, a marca do sensor
  e a conta "TÚNEL 2 s"; os escavadores saindo do buraco; a vista de cima com o feixe; a vespa chegando ao cilindro e
  o estouro; a antiaérea atirando nas vespas; a matriz andando; e a tela do robô com o aviso "TÚNEL" do sensor.
  Nas primeiras fotos, as rachaduras do monte não apareciam: a meia esfera da Godot estica quando a altura não é
  igual ao raio, e elas ficavam por dentro. Agora o monte é mais baixo (1,4 m) e elas aparecem acesas.

### 76.9 Escolhas minhas, para confirmar jogando

- **Só o escavador cava.** Os outros da onda não usam o túnel.
- **A saída perto de um prédio, do lado da onda.** Ela não sai no meio do módulo.
- **O aviso de 6 s no chão é para todos.** O sensor dá mais tempo (desde a hora em que cavam) e o lugar.
- **A vespa ignora o robô:** só vai aos prédios, e estoura mesmo derrubada.
- **A matriz:** uma da segunda horda do estágio 3, duas da quinta, 18 crias de 3 em 3.
- **As crias são rastejadores pequenos,** e não uma espécie própria.
- **O marco 2:** 400 dados, 6 espécies, 8 relatórios e 60 s.
- **Teclas Y e U** para os prédios novos.

### 76.10 Falta

- **Jogar o estágio 3:** se o aviso de 6 s dá tempo de chegar à saída, se o sensor vale os 60 de metal, se a vespa
  pesa o bastante contra os prédios e se a matriz é uma elite que se teme.
- **A antiaérea pode estar forte demais:** sozinha, derrubou as quatro vespas do teste antes do mergulho. Na horda,
  as vespas vêm de um lado só, e ela cobre 48 m. Fica para jogar antes de mexer.
- **A .so do Linux:** refazer no PC antes da próxima build (o C++ ganhou as três espécies, os túneis e as consultas
  novas).
- **Nada disso foi ao PC. Sem commit.**
- **O passo 5.5:** o estágio 4 (o marco 3, as elites mais comuns, o teto e a torre pesada).

## 77. O plano antes da história (2026-12-06)

Depois do commit do 5.4 (`1d1a022`, com push), ele pediu duas coisas: que um agente no modelo Fable avaliasse o
jogo como game designer (a interface, a tela, os modelos, os planetas, a jogabilidade e o desempenho), e um plano
para antes da Etapa 6, a história, juntando essa avaliação com a lista dele da §53.4.

- **O plano está em `docs/PLANO-ANTES-DA-HISTORIA.md`.** São 11 blocos (de A a K), cada item com a origem (o pedido
  dele, a avaliação ou uma pendência), a prioridade e o custo, uma ordem sugerida, as decisões que são dele e o que
  não mexer.
- **A avaliação** não jogou nem rodou o jogo: leu o relatório, o código e cerca de 50 fotos. Conferi no código os
  achados de números e de bugs que entraram no plano: o conserto do muro custa mais que refazer, a lista de presas
  do C++ bate no limite de 32, a horda sai sempre da semente 7, e o drone deixa o tempo a 25% também na calma.
- **Os 10 pedidos da §53.4** estão no plano, cada um no bloco dele.
- **Ordem sugerida:** a base firme (a `.so` do Linux com conferência de versão, uma prova de carga no PC, jogar o
  estágio 3), o desempenho das carcaças, o 5.5 e o 5.6, e só então os bugs, ajustes, números, primeiros minutos,
  tela, combate, som e mundo. A Etapa 6 vem depois.
- **As respostas dele** (anotadas na seção 4 do plano):
  - **a ordem:** "acaba tudo da etapa 5 antes": o 5.5 e o 5.6 vêm antes do bloco A;
  - **o tom:** "os robos fofos destoa. vamos endurecer ou mudar o design dos robos": vira o item H9, com folha 2D
    de 3 caminhos antes;
  - **os milhares:** "podemos aumentar sim a quantidade de insetos, só precisamos medir o desempenho": vira o item
    B6, depois da prova de carga e das carcaças baratas;
  - **o bloco K:** "concordo com as sugestões": os cinco entram.
- **Sem commit** do plano.

## 78. O passo 5.5: o estágio 4 (2026-12-06)

Ele disse "acaba tudo da etapa 5 antes" (§77). Este é o passo 5.5 da §72.2: o marco 3, o teto do estágio 4, as
elites mais comuns e a torre pesada. No fim, a folha 2D do caça, para o 5.6.

### 78.1 O marco 3 e o estágio 4

- **Na antena, depois do marco 2:** 700 dados, 9 espécies lidas, 12 relatórios e 80 s de transmissão.
- **Sobe o planeta para o estágio 4** e abre a torre pesada, de graça. Antes, ela aparece no menu do drone com
  "chega com o marco 3". Não há marco 4: o que vem depois é a Etapa 6 (a história).
- **O estágio 4:** cada horda vale 1,9 vez a do ciclo (era 1,6 no 3), e o teto vai a 650 (era 520). O teto ficou
  modesto de propósito: subir para os milhares (o item B6 do plano) espera a prova de carga no PC.
- **O aviso na tela:** "ESTÁGIO 4: hordas maiores, com mais elites (as de brilho roxo, mais duras). A colônia mandou a
  torre pesada".

### 78.2 A horda do estágio 4

- **As matrizes ficam comuns:** duas desde a primeira horda do estágio 4, e uma a mais a cada três ciclos, até quatro
  (se a horda tiver ao menos 30 vagas por matriz).
- **As elites, uma parte da horda:** 6% na primeira horda do estágio 4, mais 2 pontos por ciclo.
- **Com a horda no teto,** o que passaria dele vira elite: cada 100% que a horda passaria do teto soma 50 pontos. A
  horda para de crescer em número e cresce em força.
- **A elite fica em no máximo 40%** da horda.

### 78.3 As elites

- **Quem vira elite:** só os comuns que saem numa onda da horda. Ficam de fora os soltos à toa, os guardas dos
  ninhos, a matriz e as crias.
- **O que muda:** 2,5 vezes a vida, 1,5 vez a mordida (no robô, na tropa e nos prédios) e 1,2 vez o tamanho.
- **Como se vê:**
  - a casca mais escura, puxada para o vinho, com um fio de roxo que destaca a elite no meio da massa;
  - as frestas acesas em roxo, e não em laranja, pulsando mais depressa.
- **Quando a horda acaba,** as elites se desligam. Os soltos dos testes e dos ninhos nunca são elite.

### 78.4 A torre pesada

- **Na carta:** 160 de metal, 700 de vida, 2x2, gasta 4 de energia, 14 s de obra. Tecla I, na DEFESA, depois do
  sensor.
- **O canhão de área:** uma granada a cada 2,4 s, de 8 a 42 m. Faz 14 de dano num raio de 3,5 m. O corredor tem 8 de
  vida e o couraçado 40.
- **O estouro não olha a couraça:** é a resposta ao couraçado, à matriz e às elites, que seguram o tiro reto.
- **Não vê quem voa,** nem atira a menos de 8 m dela. Para isso estão as torres leves e a antiaérea.
- **Gira devagar,** a 1,4 rad/s: o que chega pelo lado ou por trás leva uns 2 s para ser atirado.
- **A mira:** a cada 0,3 s ela procura o meio do bando mais denso no chão, não o inseto mais perto. De uma busca para
  a outra ela mede o andar do bando e adianta a mira pelo tempo de voo da granada.
- **A granada:** sobe em arco baixo (o canhão ergue mais quanto mais longe) e estoura no chão. Tem a explosão, a
  cratera, a gosma e o estrondo do canhão do cerco.
- **O corpo:**
  - a laje de 4 m com a saia blindada e um pedestal de oito lados com quatro escoras;
  - a casamata larga, de frente inclinada, que gira em cima do anel listrado;
  - atrás, a caixa das granadas com as aletas; em cima, o periscópio do apontador com a luz;
  - o canhão curto e grosso, com a luva de recuo, a faixa listrada e o freio de boca com as fendas. Ele recua no
    tiro.

### 78.5 O enxame (C++)

- **As elites:** uma marca por inseto, ligada por `definir_elites(fração)` no começo de cada horda e desligada no
  fim. As consultas novas são `elite(i)` e `vivos_elite()`. O shader lê a elite no dado livre do MultiMesh (no
  lugar da espécie, que não era usada).
- **O bando mais denso:** a consulta nova `mais_denso(ponto, raio, mínimo, área)` devolve o meio dos vizinhos do
  inseto que tem mais gente em volta. Quem voa, quem recua e quem está grudado numa presa ficam de fora.
- **A .so do Linux não foi refeita:** precisa ir ao PC antes da próxima build, junto com a do 5.4.

### 78.6 O 5.6: a folha do caça

`python3 tools/rascunhos_2d.py caca` (`tools/capturas/rascunho2d_caca.png`): três caminhos para o caça (voo pleno,
antiaérea e mísseis), de lado e de cima, com o robô de 1,2 m para a escala.

- **C1 · Gavião:** as asas curtas com um rotor em duto em cada ponta, que bascula: em pé para pairar, deitado para
  cruzar (uns 25 m/s). Canhão antiaéreo duplo no queixo, que gira, e casulos de mísseis sob as asas. O robô entra
  pela rampa de trás.
- **C2 · Vigia:** o casco redondo com quatro dutos em X. Anda de lado e de ré como para a frente. É o mais lento (uns
  18 m/s) e esquenta menos pairando. Tem a torre de cima, de 360°, com o canhão antiaéreo, e os mísseis nos trilhos de
  baixo. O robô entra por baixo.
- **C3 · Flecha:** a asa delta com dois bocais que viram para baixo, para decolar e pousar em pé. É o mais rápido
  (uns 40 m/s), mas pairando o calor sobe depressa. Tem o canhão rotativo no nariz e os mísseis sob as asas, e ataca
  em passadas. O robô entra pela capota de trás.
- **O buggy de seis rodas** está guardado na §65 (`rascunho2d_seis_rodas.png`): S1 6x6, S2 articulado e S3
  jipe-sonda.
- **Ele escolhe um caça e um buggy.** O 3D vem depois da escolha (§55).

### 78.7 Os testes

- **A bateria nova,** `godot --headless --path . -- --teste-estagio4` ("ESTAGIO4 OK"):
  - **o marco 3:** antes, a torre pesada dizia "chega com o marco 3", e com 8 espécies o marco pedia a nona. Com
    9, foi em 80 s de jogo: estágio 4, a torre pesada aberta, 700 dados gastos e nenhum marco depois.
  - **as contas da horda:** no ciclo 11, 119 insetos no estágio 3 e 141 no 4; o teto do 4 em 650. Matrizes: 2 na
    primeira horda do estágio 4 e 4 depois. Elites: 6% na primeira horda, 16% na sexta, 40% no teto, nada no estágio
    3.
  - **as elites no C++:** com a metade ligada, 27 de 60 corredores de uma onda viraram elite; os soltos fora de onda
    e a matriz, nenhum. Um golpe de 9 deixou vivas exatamente as 27 elites (o corredor comum tem 8); mais 12 e elas
    caíram. Desligadas, a onda seguinte veio sem elite.
  - **a mira:** entre um bando de 12 corredores a 30 m, um corredor sozinho a 18 m e seis zumbidores, ela escolheu o
    bando. Só com insetos a menos de 8 m e no ar, nenhum alvo.
  - **o bando de 40 corredores:** 2 granadas mataram 22 (11 por estouro), antes de o resto chegar aos 8 m dela.
  - **o couraçado:** dois estouros pela frente não o matam, e o terceiro, por trás, mata (o estouro não olha a
    couraça).
  - **seis couraçados vindo de 48 m:** 4 estouros antes de chegarem aos 9 m dela, e sobraram 4. A primeira versão
    deste teste (6 vindo de 40 m, sobrar no máximo 2) passou no Mac e falhou no PC: quantos ela mata depende de onde
    a casamata estava virada. A regra ficou na conta exata acima.
  - **o bando por trás:** o primeiro tiro saiu em 2,4 s, o tempo de a casamata girar meia volta.
  - **uma horda de verdade** (ciclo 14, estágio 4, 222 insetos com 2 matrizes): 11 elites em 82 comuns vivos, sem
    contar as crias (13%; a conta pede 10%).
- **A do estágio 3** mudou numa linha: depois do marco 2 agora vem o 3, que ainda pede mais.
- **As de antes:** ESTAGIO3, JOGO, ETAPA2, TROPA, POSTO, ANDADOR e CACA OK, com os mesmos números de antes.
- **As fotos:** `godot --path . -- --foto-estagio4` (`tools/capturas/estagio4_*.png`):
  - a torre pesada de frente e de trás;
  - o tiro, com a granada no ar;
  - o estouro no meio do bando;
  - as crateras;
  - as elites no meio dos comuns, de longe e de perto;
  - o menu do drone com a carta nova e o quadro dela.
- **O que as fotos mostraram, e foi consertado:**
  - a primeira torre pesada era menor que a torre leve: ela cresceu, com o pedestal e a casamata maiores;
  - a elite brilhava roxo no corpo todo: o roxo da casca ficou um fio, e o forte ficou nas frestas.

### 78.8 Escolhas minhas, para confirmar jogando

- **O marco 3:** 700 dados, 9 espécies, 12 relatórios e 80 s.
- **As elites:** 6% e mais 2 pontos por ciclo, o excesso do teto vira elite, até 40%. A elite tem 2,5 vezes a vida,
  1,5 vez a mordida e 1,2 vez o tamanho.
- **O roxo como marca da elite** (a casca puxada para o vinho e as frestas roxas).
- **A torre pesada:** 160 de metal, a granada a cada 2,4 s, 14 de dano em 3,5 m, de 8 a 42 m, girando a 1,4 rad/s.
  A tecla I.
- **As matrizes do estágio 4:** de 2 a 4.

### 78.9 Falta

- **Jogar o estágio 4:**
  - se as elites pesam sem virar esponja;
  - se a torre pesada dá conta do couraçado: contra seis juntos, 4 estouros mataram só 2. Sozinha, ela não segura um
    bando de couraçados; se precisar, o dano (14) sobe;
  - se a torre pesada é forte demais contra o bando parado no arco de espera (no teste, 11 por estouro);
  - se o giro lento deixa o flanco dela fraco como deve.
- **O jogo instalado no PC** (`~/Games`) era o de antes: a build nova só foi à pasta de teste (§78.10). Depois ele
  pediu a troca, feita na §79.5.
- **O commit:** `220cec9`, com push (§79).
- **O 5.6:** ele escolheu o caça C1 e o buggy S1. O 3D está na §79; a partida vem depois.

### 78.10 No PC

Ele ligou o PC "pra voce rodar testes quando precisar" e liberou fechar e reabrir o jogo lá sempre que precisar.

- **O jogo ficou aberto** pela Steam, para o PC não dormir.
- **A .so do Linux foi refeita no PC,** com o C++ do 5.4 e do 5.5 (md5 `f5fbfe57…`). Ela tem as consultas novas.
- **A build de teste** foi para uma pasta à parte, `~/Builds/relatorio-final/teste/`. O jogo instalado em `~/Games`
  não mudou aqui; a troca veio depois, a pedido dele (§79.5).
- **As baterias lá:** ESTAGIO4, ESTAGIO3 e JOGO OK, com os mesmos números do Mac. O ESTAGIO4 falhou da primeira vez,
  no teste dos couraçados (o da §78.7, que mudou).

## 79. O 5.6: o caça C1 e o buggy S1 em 3D (2026-12-06)

A resposta à folha da §78.6: "1- c1, s1 / 2- commit e push. / pode atualizar a versao do pc".

- **O commit** do 5.5 e do plano (`220cec9`) foi com push.
- **O jogo do PC** foi trocado pela build nova (§79.5).
- **O caça C1 · Gavião e o buggy S1 · seis por seis** foram para o 3D, como nas folhas (§78.6 e §65).

### 79.1 A ferramenta

- **As peças comuns** saíram do `tools/andador.py` para o `tools/pecas3d.py`: a caixa, a casca convexa, o cilindro,
  a viga, a mola, os materiais por nome, montar a hierarquia, exportar o .glb e tirar a prévia. O andador usa as
  mesmas de antes.
  - **A conferência:** o andador, o cerco e o leve saíram com a mesma geometria de antes (os mesmos triângulos, pivôs
    e materiais em cada peça). O exportador do Blender não grava os mesmos bytes duas vezes, então a comparação foi
    pela geometria, não pelo arquivo.
- **Peças novas:**
  - `torno`, o sólido de revolução, para os dutos, os pneus e o volante;
  - `pose`, que gira uma peça a partir do descanso, para as poses da prévia.
- **O arquivo novo** é o `tools/veiculos.py`:
  - `blender -b --factory-startup -P tools/veiculos.py -- exportar assets/armaduras caca|buggy`
  - `blender -b --factory-startup -P tools/veiculos.py -- previa <png> caca|buggy`
- **Como as outras máquinas:** uma malha por peça, com a origem no pivô dela e na hierarquia em que o jogo vai mexer.
  A origem da cena é o chão embaixo do meio da máquina, e a frente é -Z.

### 79.2 O caça C1 · Gavião (`assets/armaduras/caca.glb`)

Tem 4,1 m de comprimento, 6,1 m de largura de duto a duto e 2,2 m de altura até a ponta da deriva. Pousado, a
barriga fica a 0,65 m do chão, e cada duto tem 1,48 m de diâmetro. São 14 peças e 11.257 faces.

- **A fuselagem:**
  - quatro gomos de chapa com as juntas escuras afundadas entre eles e a faixa laranja dos lados;
  - o visor de vidro escuro que dá a volta por cima do nariz e desce para trás, como a fenda da folha, com a luz
    azul dentro e a moldura laranja atrás;
  - a luz azul na ponta do nariz, a de fogo na cauda e as frestas de ar.
- **Os rotores** (`Rotor_E`, `Rotor_D`):
  - o duto com a faixa laranja, a faixa escura e a boca arredondada em cima;
  - o motor no meio, com quatro braços, e o pino que entra na casa da ponta da asa;
  - a luz da ponta, de fogo à esquerda e azul à direita;
  - ele bascula em volta do eixo da asa: em pé para pairar, deitado para a frente para cruzar;
  - as cinco pás e o cubo laranja (`Helice_E`, `Helice_D`) giram no eixo do duto.
- **O canhão antiaéreo duplo no queixo:**
  - o berço (`Torre`) gira embaixo do nariz;
  - a bola com o mantelete e a mira (`Canhao`) sobe e desce;
  - cada cano (`Canos_E`, `Canos_D`) recua sozinho, para o tiro alternado.
- **Os casulos de mísseis:** um em cada pilone embaixo da asa, com quatro tubos e as pontas laranja à mostra (oito
  mísseis).
- **A caixa do motor nas costas:**
  - as aletas de metal em cima;
  - embaixo delas, a luz da potência (`luz_potencia`). É o calor: o jogo pode acendê-la quando o motor esquenta
    pairando.
- **A rampa** (`Porta`):
  - é a chapa embaixo da traseira, com a dobradiça na frente;
  - aberta (uns 60°), a ponta encosta a 4 cm do chão;
  - tem os degraus de metal por dentro, a ponta de listras, a moldura de listras na barriga e o escuro de dentro.
- **As quatro pernas de pouso** (`Perna_FE`, `FD`, `TE`, `TD`): giram para trás para recolher no voo.
- **Escolhas minhas, para ele ver:**
  - as pernas de trás ficaram 0,35 m mais à frente que na folha, para a rampa caber atrás delas;
  - a caixa escura nas costas, que na folha de cima parecia a rampa, virou a caixa do motor (a rampa é embaixo);
  - o pivô do casco é o eixo dos rotores (1,47 m do chão): é em volta dele que o caça inclina no voo.

### 79.3 O buggy S1 · seis por seis (`assets/armaduras/buggy.glb`)

Tem 3,4 m de comprimento com o para-choque, 1,9 m de largura e 2,2 m de altura até a torreta. São 16 peças e
22.474 faces, a maior parte nos gomos dos pneus.

- **A banheira aberta:**
  - o fundo escuro, o capô e o deque de trás;
  - o poço do robô, com o banco de encosto laranja, o painel com a telinha azul e o volante;
  - o robô fica à mostra, sentado com o quadril a 0,98 m, como na folha.
- **As seis rodas** (`Roda_XX`, com XX de FE a TD), de 0,38 m de raio:
  - duas fileiras de gomos desencontrados;
  - o aro de metal com cinco raios, o miolo escuro, o cubo laranja e as porcas;
  - cada uma no braço dela (`Braco_XX`), puxado para trás, com a mola laranja até a banheira. O braço sobe e desce
    no pino, e a roda gira no eixo.
- **A gaiola** de tubo, com a diagonal de trás e a chapa da torreta presa nos trilhos de cima.
- **A torreta** (`Torre`):
  - gira a volta toda;
  - a metralhadora leve (`Arma_D`, com o cano em `Canos_D`, como no leve) sobe e desce no garfo;
  - tem a luz azul atrás.
- **O motor atrás,** com as aletas, as nervuras e os dois escapes.
- **Na frente,** o para-choque de tubo com as listras, a faixa laranja e os faróis azuis; atrás, as luzes de fogo e o
  gancho.
- **Escolha minha:** a mola é do braço e gira com ele. Num curso curto, o topo dela anda uns centímetros. Se aparecer
  no jogo, ela vira uma peça à parte.

### 79.4 As prévias

`tools/capturas/caca_previa.png` e `tools/capturas/buggy_previa.png`: quatro vistas cada (EEVEE), com o robô do
jogador ao lado para a escala.

- **O caça:**
  - de frente, com o canhão virado;
  - por trás, com a rampa aberta;
  - de lado;
  - voando, com os rotores deitados, as pernas recolhidas e o canhão erguido.
- **O buggy:**
  - de frente e por trás, com a torreta virada;
  - de lado;
  - de perto, no poço e na torreta.
- **Na Godot:** os dois .glb foram importados, e as peças chegam com os nomes, a hierarquia e os materiais por nome.

### 79.5 No PC

- **O save** foi copiado antes para `~/Builds/relatorio-final/save-20261206-070954`.
- **A troca:**
  - o jogo foi fechado (o processo de `~/Games`);
  - a build nova (o 5.5, com a .so refeita lá na §78.10) foi copiada para `~/Games/RelatorioFinal`. O executável tem o
    md5 `ac0d60d2…` e a .so, `f5fbfe57…`;
  - o jogo foi reaberto pela Steam e ficou aberto.
- **O caça e o buggy** ainda não estão no jogo: só os modelos, aqui no Mac.

### 79.6 Falta

- **Ele ver as prévias.** Se aprovar, os dois vão para a partida:
  - **o buggy:** dirigir derrapando como um tanque (pode girar no lugar), as molas acompanhando o chão e a torreta
    mirando sozinha enquanto o robô dirige;
  - **o caça:** pairar e cruzar (os rotores basculando), o calor ao pairar, o canhão antiaéreo, os mísseis, a rampa
    e o pouso;
  - **os dois:** comprados como as outras máquinas (§71), com vagas como as delas até o prédio das máquinas
    (o pedido da §53.4, item K6 do plano).
- **Os pontos que ele mandou depois:** o robô sem voo no desenho mais maduro, o prédio das máquinas e o menu de
  construção. Estão na §53.4 e no plano (H9, K6 e G6).
- **Sem commit.**

## 80. O 5.6: o buggy e o caça na partida (2026-12-06)

A resposta à pergunta de como os dois seriam desbloqueados: "opcao 1. mas depois quero a construção desses veiculos
e caça atraves do novo predio".

- **A opção 1:** cada um na linha dele, fora da fila dos mechas (leve → andador → cerco), que não mudou.
- **O prédio novo** (o K6 do plano, §53.4) fica para depois. Até lá, os dois são comprados pela carta Máquina do
  drone e montados em vagas como as das outras máquinas.

### 80.1 O desbloqueio e a compra

- **O buggy:** desde o começo, sem pesquisa. Custa 100 de metal e 10 de biomassa, o mais barato.
- **O caça:** chega com o marco 3, junto da torre pesada (o texto do marco diz "a torre pesada e o caça"). Custa 600 de
  metal e 80 de biomassa, o mais caro. Antes do marco, a carta diz "chega com o marco 3 (na antena)".
- **Os dois não entram na lista da pesquisa** (como a torre pesada): não gastam crédito.
- **A carta Máquina** agora mostra uma linha por vez: a próxima da fila dos mechas, o buggy e o caça (os que ainda
  não foram comprados). R no teclado, △ no controle, troca a linha. Ela começa na primeira com o projeto aberto: no
  começo da partida, o buggy. A linha fechada mostra o cadeado, como as outras cartas.
  - O título da dica diz qual é e quantas há: "Máquina · Buggy (2 de 3 · R troca)".
- **A obra** é a mesma (§71): o drone e o guindaste montam em uns 60 s, uma máquina por vez.

### 80.2 As vagas

- **O buggy:** a noroeste do módulo, de frente para o oeste (sai direto para fora). A beira por onde o robô sobe fica
  virada para o sul.
- **O caça:** a nordeste, de frente para o norte, com a rampa virada para o sul. A placa dele é maior (7,6 × 6,4 m):
  ele tem 6,1 m de duto a duto.
- **Cada vaga** tem o guindaste no costado do módulo, como as outras três (§66). São cinco agora.
- O chão das duas fica fechado para as obras e os coletores.

### 80.3 O buggy

- **Entrar:** ele não tem porta. O robô vai até a beira esquerda da banheira, pula para dentro e senta no banco,
  à mostra, na pose de cadeira (a mesma de sentar nos móveis). O enxame passa a vir no buggy, como nas outras.
- **Dirigir:** o analógico esquerdo / WASD, como um tanque, a 14 m/s (o robô corre a 7,5; o leve no máximo, a 13).
  - de ré, 6 m/s;
  - ele derrapa e gira no lugar (2,4 rad/s parado; depressa, vira um pouco menos).
- **As rodas e as molas:** cada roda acha o chão embaixo dela.
  - o casco acompanha a média das seis (a altura, o nariz e o lado);
  - cada braço sobe ou desce até a roda encostar no chão;
  - as rodas giram pelo caminho do lado delas (virando, um lado anda mais que o outro);
  - depressa, as rodas de trás levantam poeira.
- **A torreta:** sem o R2, ela escolhe sozinha o inseto mais perto até 40 m, segue ele e atira quando o cano chega
  nele. Segurando o R2, ela vai para a mira, como no leve. A metralhadora leve atira 8 balas por segundo.
- **Atropelar:** acima de 6 m/s, o que está na frente da banheira leva 10 de dano (o corredor tem 8) e o resto é
  jogado para o lado.
- **Sem pancada:** ela é das máquinas de patas.
- **A vida:** 260 (o leve tem 350).
- **Sair:** △ / E; o robô levanta do banco e desce pela esquerda.

### 80.4 O caça

- **Entrar:** pela rampa de trás. Ela desce até o chão, o robô sobe por ela e some lá dentro, e ela fecha.
- **Decolar e pousar:**
  - um toque no X / espaço decola até 7 m acima do chão. O motor leva uns 0,7 s para pegar depois que o robô entra:
    tocando antes, ele decola quando o motor pegar;
  - segurando o X, ele sobe direto (até 35 m); segurando o ○ / C, desce. Soltando, ele para ali (freia em 1,4 m).
    Descendo perto do chão, pousa;
  - a altura conta do chão embaixo dele: passando um morro, ele sobe junto; saindo dele, desce devagar.
- **Andar:**
  - pairando, o analógico esquerdo / WASD anda para qualquer lado, a 9 m/s;
  - o nariz vira para onde a câmera olha;
  - no cruzeiro (Shift, ou o analógico até o fim, andando para a frente), os rotores deitam e ele vai a 26 m/s.
- **O calor:**
  - pairando, ele esquenta: ferve em 45 s;
  - cruzando, esfria em 15 s; pousado, na metade disso;
  - a luz embaixo das aletas do motor acende com o calor e pulsa fervendo;
  - fervendo, ele desce até 2,5 m e não sobe até esfriar pela metade. É o que impede de pairar parado em cima da
    horda para sempre.
- **No ar** (mais de 2 m do chão), os insetos do chão não o alcançam; o zumbidor, que caça quem voa, vem nele.
- **As armas:**
  - R2: o canhão antiaéreo duplo no queixo. Atira 6 granadinhas por segundo, um cano de cada vez (o cano recua). Cada
    uma estoura em 1,8 m com 5 de dano, no primeiro inseto, no ar ou no chão. O berço gira embaixo do nariz (não vira
    para trás) e o canhão desce bastante: ele atira de cima;
  - R1 / G: os oito mísseis dos casulos embaixo das asas, um de cada lado por vez. O dano e o estouro são os dos
    foguetes do andador; vazios, recarregam em 8 s, e sem atirar enchem um por vez.
- **As peças mexem:** as pernas recolhem no ar, os rotores inclinam para onde ele anda, as hélices giram, e o casco
  inclina andando e virando. Perto do chão, os rotores levantam poeira; pousando, uma onda de poeira.
- **A vida:** 520.
- **Sair:** △ / E pousado sai pela rampa. No ar, ele primeiro pousa sozinho e depois sai.
- **Sem vida:** o robô é ejetado pela rampa, e o caça cai de onde estiver e vira sucata no chão, torto. O drone
  conserta como as outras (§66).

### 80.5 A tela

- **O buggy:** a vida, a velocidade (laranja quando já atropela) e o que a torreta está fazendo ("procurando",
  "atirando sozinha" ou "na mira").
- **O caça:** a vida, o calor (laranja esquentando, vermelho piscando fervendo), os oito mísseis, a altura e o
  cruzeiro. Os botões mudam pousado e no ar.

### 80.6 Os testes (`--teste-veiculos`, novo)

| O que | O número |
|---|---|
| Compra | a carta começa no buggy e troca para o caça (fechado antes do marco 3) e o leve; o buggy montado em 62 s |
| Buggy correndo | 29,9 m em 3 s (14 m/s), as rodas no chão (0,000 m), os braços até 0,08 rad |
| Buggy girando no lugar | 4,5 rad em 2 s, sem sair do lugar |
| Torreta sozinha | virou 1,87 rad, 29 balas, 7 mortos; no R2, foi para trás (3,14 rad) |
| Atropelos | 5 |
| Caça decolando | um toque: 6,9 m (pedido 7), pernas recolhidas, no ar para o enxame |
| Caça andando | pairando 9 m/s (rotor −0,30 rad), cruzando 26 m/s (rotor −1,45 rad) |
| Caça no ar | a 3,2 m do chão, os corredores morderam 0; os zumbidores, 40 |
| Canhão | 19 tiros, 13 mortos |
| Mísseis | os 8 soltos, 13 mortos, recarregando |
| Calor | fervendo, desceu a 2,5 m e não subiu; cruzando, esfriou |
| △ no ar | pousou sozinho e saiu pela rampa (2,2 m atrás) |
| Sem vida no ar | o robô ejetado e a sucata caiu no chão; tentar de novo devolve o caça inteiro à vaga |

- **Os erros que o teste pegou e eu consertei:**
  - o toque de decolar logo ao entrar se perdia: o motor ainda não tinha pegado. Agora o toque fica guardado e ele
    decola quando o motor pega;
  - segurando ○ para descer, ele passava do ponto e pousava (a altura pedida descia mais depressa que ele). Agora,
    segurando, ele sobe ou desce direto e, soltando, freia ali;
  - o caça começava com 12 mísseis (o número do andador), e não 8;
  - o pouso só contava quando a altura chegava a zero, mas o △ no ar sai antes (a 3 cm).
- **As outras baterias seguem passando:** andador, jogo e estágio 4.

### 80.7 Falta

- **Ele jogar os dois.** Os números são meus, para confirmar jogando: o buggy a 14 m/s e o atropelo a partir de 6 m/s;
  o caça a 9 m/s pairando e 26 m/s cruzando, fervendo em 45 s, e os custos (100 + 10 e 600 + 80).
- **O prédio das máquinas (K6 do plano):** quando chegar, a compra e a montagem do buggy e do caça passam para ele.
- **As fotos** (`--foto-veiculos`) ainda não foram tiradas.
- **Sem commit.**

## 81. O objeto invisível e o último inseto (2026-12-06)

Ele jogou no PC (alagado, estágio 1, ciclo 9) e mandou dois pontos: "tem um tipo de construção/modelo no jogo que faz
o jogador bater mas nao ve nada" e "o ultimo dos insetos da horda nao chegou ate a base e precisei sair pra
encontrar, e nao encontrei ainda. bug da ia dele?".

### 81.1 Como achei

- **Os prints:** tirados com o `gamescopectl screenshot` no PC, sem mexer no jogo.
  - No segundo print, parado "em frente ao item invisível" no campo ao norte da base, havia só uma mancha preta
    rente ao chão.
- **O save dele no Mac:** o save do PC (`relatorio.save`, a calma do ciclo 8) carregado aqui. Uma sonda varreu a física
  em volta do módulo (camadas 1, 2 e 8, sem o terreno) e outra pôs o robô para andar contra as pedras.

### 81.2 O que era: as pedras do alagado

- **A mancha preta era uma pedra.** As do alagado são quase pretas, achatadas e enterradas quase metade (`afunda`
  0,4): de longe, na chuva, parecem uma sombra no chão.
- **A colisão era uma coluna de 12 m.** Toda planta grande e toda pedra ganhava um cilindro de 1 m embaixo do chão
  até 11 m acima dele, com o raio de `colide` (1,3 vez o raio da pedra inteira).
  - Uma pedra de 0,4 m de alto barrava o robô a uns 30 cm da beira que se vê;
  - pular ou voar por cima batia no ar, até 11 m;
  - o degrau do robô não subia nela: a coluna não tinha em cima.
- **O conserto (`flora.gd`):**
  - a coluna vai só até 80% do alto do desenho (as pedras são redondas em cima), no mínimo 0,3 m;
  - o raio não passa da largura da malha na altura do chão (`_largura_no_chao`). A pedra de (−8; 85) foi de 1,94 m
    de raio e 11 m de alto para 1,28 m e 0,4 m;
  - o chão fechado do enxame e da grade da base segue o raio de antes.
- **E o degrau do robô (`armadura.gd`, `_subir_degrau`):**
  - mesmo com a coluna baixa, o robô parou diante dela: do lado de onde vinha, a beira tinha só 10 cm;
  - a ponta redonda da cápsula encosta numa beira de uns 11 a 19 cm em diagonal (normal entre 0,45 e 0,69): é
    íngreme para andar, e o degrau a descartava como ladeira;
  - a regra da ladeira agora vale só para o terreno (era o caso dela, §"correndo morro acima"); numa pedra ou num
    prédio, a beira baixa é degrau;
  - na sonda, o robô passou por cima das duas pedras do caminho dele.

### 81.3 Achado no caminho: o corpo dos coletores

- **O robô atravessava os coletores.** A caixa de física deles (`AnimatableBody3D`, §36) tinha o `sync_to_physics`
  ligado. Com ele, o corpo só segue mudanças dele mesmo, não as do pai, e ficava parado onde o coletor nasceu (no
  meio do módulo, dentro dele).
- **O conserto (`coletor.gd`):** o `sync_to_physics` desligado. Na sonda, o corpo de cada coletor ficou a uns 10 cm
  dele (um quadro de física atrás). Agora o robô esbarra neles, como a §36 pedia.

### 81.4 O último inseto: o diagnóstico (sem conserto ainda)

Só lendo o código (`enxame/src/enxame.cpp`, `partida.gd`), sem rodar a horda dele.

- **O mais provável: o ataque oscila numa beira côncava.** Quem investe (INVESTE) mistura 70% da reta até o alvo
  com 30% do campo, quando as 3 células da reta (6 m) estão livres; senão, só o campo (`enxame.cpp`, perto da linha
  1828).
  - Numa baía, num lago fechado (`paisagem.gd`) ou atrás de uma moita de flora, o campo manda dar a volta: o inseto
    recua, a reta fica livre de novo, ele avança e para na água, sem fim, a uns 6 m da beira;
  - não há nada que perceba um inseto parado;
  - pega quem está fora da trilha seca da §62, que só liga ninho e módulo: os do arco de espera e os caçadores;
  - é o mesmo sintoma do gelo, aberto na §53.4.
- **Também pode ser: o caçador sem caminho até o alvo.** No alagado as jazidas viram ilhas, sem trilha. Sem
  distância no campo da caça, o caçador vai reto e para na água. O alvo nunca cai, e o campo da caça não volta a ser
  o da base.
- **Raros:** um bolso que o campo não alcança (passando entre duas quinas na diagonal, ou pelo pulo de muro) e os
  guardas que voltam para casa em linha reta na calma.
- **Como a horda acabou:** aos 300 s (`Num.HORDA_MAX`) quem sobrou recua até o ninho e some. A horda termina em no
  máximo uns 5:40 e conta como vencida. Foi o que ele viu: a calma voltou sem ele achar o inseto.
- **A tela não ajuda:** nada aponta 1 ou 2 insetos. A contagem de bandos (`hud_jogo.gd`, `_contar_hordas`) só mostra
  grupos de 3 ou mais, a até 320 m do robô.
- **O conserto proposto:**
  - na mistura, só seguir a reta quando ela e o campo concordam (o produto escalar > 0); se o campo manda voltar, só
    o campo;
  - o caçador sem distância no campo da caça usa o da base;
  - com `restam()` até 5, a bússola marca os que faltam ("restam 1 · 140 m nordeste");
  - uma rede de segurança: até 3 restando e nenhum avançando por 60 s, o recuo vem antes dos 300 s.
  - Pede a `.so` do Linux refeita no PC e a do Mac.

## 82. Sem o buggy, o leve no começo e o caça refeito (2026-12-06)

Ele pediu: "remove o buggy, o mecha rapido vai ser o mais acessivel/inicial do jogo e fica mais alinhado com a ideia
dos robos" e "Pelo seu teste no caça parece que a camera treme enquanto sobe, desce e voa pra frente". Depois mandou
uma folha de desenho dele, "veículo voador de reconhecimento (leve)", e pediu: "redesenha o caça baseado nesse
rascunho que enviei".

### 82.1 O buggy saiu

- **Saiu de tudo:**
  - o projeto e os números dele (`num.gd`);
  - a vaga a noroeste do módulo e o guindaste dela (`base.gd`, `hangar.gd`). O hangar volta a ter 4 vagas;
  - a tela dele, a pilotagem (dirigir sentado, a torreta sozinha, o atropelo), a parte dele no `--teste-veiculos`
    e as fotos;
  - o modelo (`buggy.glb`) e o gerador em `tools/veiculos.py`.
- **Ficou:** a folha 2D da §65, como registro. Ficou também o assento do robô (`no_assento`), que é o mesmo de
  sentar nos móveis.

### 82.2 O leve é a primeira máquina

- **Aberto desde o começo:** o projeto do leve ganhou o `"livre"` que era do buggy. Saiu da lista da pesquisa e
  não pede projeto. A carta Máquina começa nele.
- **O resto igual:**
  - custa 150 de metal e 20 de biomassa (é a mais barata), e a obra leva 60 s;
  - a fila segue leve → andador → cerco, e o andador só aparece na pesquisa com o leve comprado;
  - o caça segue na linha dele, com o marco 3.
- **A dica da carta:** "Os mechas vão em fila: o leve sai desde o começo; o andador e o cerco pedem o projeto deles na
  pesquisa. O caça chega com o marco 3."

### 82.3 O tremor da câmera no caça

- **A causa:**
  - a câmera segue a posição suavizada do robô (`pos_suave`, entre os dois últimos quadros de física). Pilotando, o
    robô fica preso dentro do caça;
  - o desenho do caça só andava nos quadros de física. Entre um e outro a câmera andava liso e o caça aos saltos: na
    tela, ele tremia, mais quanto mais depressa (subindo, descendo, cruzando);
  - subindo um morro, a altura copiava na hora cada dobra do terreno.
- **O conserto (`veiculo.gd`):**
  - o modelo do caça é desenhado entre os dois últimos quadros de física, na mesma fração que o robô usa. A física
    segue lendo as peças onde elas estão de verdade. Num salto (a vaga, tentar de novo), o desenho não varre do lugar
    antigo ao novo (`cortar_suave`);
  - o chão embaixo dele é suavizado: olha 0,45 s à frente, sobe a 5/s e desce a 1,5/s. Perto do chão vale o chão de
    verdade, para pousar certo.
- **Visto só no teste.** Falta ele olhar na tela.

### 82.4 O caça novo, pelo rascunho dele

Fui direto ao 3D: a folha 2D com três caminhos é para as formas que nós inventamos, e esta é dele (como a do leve,
§68 e §69). O modelo sai de `tools/veiculos.py` (`caca.glb`, 11 peças, 11,6 mil faces). As medidas abaixo são as do
primeiro modelo; depois ele ficou 1,35 vez maior (§82.8).

- **Do rascunho:**
  - o casco facetado, com o chanfro largo em cima: 4,3 m com o bocal e 1,24 m de largura. Três gomos claros, a
    traseira escura e as juntas escuras;
  - o nariz chanfrado até a cara dos sensores: as duas óticas na moldura laranja, a lâmpada azul e a seta laranja;
  - a caixa do dorso com a janela e as três frestas, a antena inclinada para trás e uma curta;
  - os dois propulsores VTOL em duto (1,36 m), nos mancais do meio dos lados. De ponta a ponta são 4,4 m (o C1 tinha
    6,1). Cada duto tem a cinta escura, as duas placas laranja, a cúpula do meio e seis pás, e bascula como antes: em
    pé pairando, deitado no cruzeiro;
  - a traseira escura com o bocal da propulsão principal. A luz de dentro e as frestas dos lados acendem com o calor;
  - as duas derivas para cima (35°) e as duas asas compactas para baixo (20°), em X, com as pontas laranja;
  - os dois esquis, com duas pernas cada, que sobem 0,5 m para a barriga no voo. O C1 tinha quatro pernas que giravam;
  - a arma leve no queixo: um cano só, de 1 m, com a camisa e o freio de boca. O C1 tinha dois canos.
- **Do jogo, que o rascunho não mostra:**
  - os mísseis saem dos painéis escuros de baixo dos lados (a caixa de moldura laranja da folha), quatro bocas em cada
    um;
  - o robô entra pela rampa embaixo da traseira, que desce até o chão (0,77 rad).
- **O que mudou no código:**
  - a arma tem um cano só: os 6 tiros por segundo saem do mesmo cano, que recua;
  - pousado, a arma não desce mais que −0,3 rad (o cano comprido entrava no chão); no ar, desce até −1,25 como antes;
  - as esferas de colisão, a poeira dos dutos, a placa da vaga (6,4 × 6,8 m) e o chão fechado seguem o tamanho novo.
- **Os números do voo não mudaram:** vida 520, 9 m/s pairando, 26 m/s cruzando, ferve em 45 s.
- **As fotos:** a prévia do Blender em `tools/capturas/caca_previa.png` (a do C1 virou `caca_c1_previa.png`) e as do
  jogo em `tools/capturas/veiculos_folha.png` (as vagas, o robô subindo a rampa, pairando e atirando, cruzando e a
  carta Máquina).

### 82.5 Os testes

| Bateria | O resultado |
|---|---|
| VEICULOS | a carta começa no leve e troca para o caça (fechado antes do marco 3); com o marco, o caça pago e montado em 62 s; decolou 6,9 m com os esquis 0,50 m acima; 9 e 26 m/s; os corredores morderam 0 no ar; arma 19 tiros e 13 mortos; os 8 mísseis; fervendo desce a 2,5 m; pousou e saiu pela rampa; sem vida, a sucata no chão |
| ANDADOR | a carta começa no leve aberto; sem metal não compra; com metal paga 150 + 20 e o drone o monta em 62 s; o resto igual (138 passos, IK 0,000 m) |
| JOGO | 5 ciclos em 603 s, 254 de metal entregue |
| ROBO | 58 pontos |

- **O teste pegou:** a rampa nova abre 0,77 rad, e o teste pedia mais de 0,9 (o ângulo do C1). Agora ele lê o
  `Andador.ABRE`.

### 82.6 Falta

- **Ele jogar:** o leve como a primeira máquina (os 150 + 20 dão para comprar logo?), o caça novo (o tamanho, a rampa,
  a arma única) e se a câmera ainda treme.
- **O último inseto** (§81.4) segue sem conserto: pede o C++ e a `.so` refeita.

### 82.7 No PC

Ele pediu: "pode reabrir o jogo pra aplicar, coloca o caça no save pra eu testar".

- **A build:** exportei a versão Linux no Mac. O C++ não mudou desde a §78, então a `.so` é a mesma (`f5fbfe57…`).
  O executável novo tem o md5 `4d052669…`.
- **O teste lá,** numa pasta à parte (`~/Builds/relatorio-final/teste/`): VEICULOS OK. Parei o andador e o jogo no
  meio quando ele começou a jogar, para não pesar no PC enquanto ele olha o tremor (os dois passaram no Mac).
- **A troca:**
  - o jogo foi fechado e o save guardado antes em `~/Builds/relatorio-final/save-20261206-090438`;
  - a build nova foi para `~/Games/RelatorioFinal`;
  - o save (a calma do ciclo 10, estágio 1, no alagado) ganhou o caça pronto na vaga dele, com a vida cheia. Ele já
    tinha o leve, o andador e o cerco. O prédio mais perto da vaga é um digestor, a 6,1 m do meio dela: não encosta;
  - o jogo foi reaberto pela Steam. No print, ele já estava voando no caça.
- **Esta build leva a §80, a §81 e a §82:** o jogo dele era o do 5.5 (§79.5).

### 82.8 O caça maior

Ele jogou e pediu: "aumenta o tamanho do caça um pouco, esta pouco mais alto que o robo. o restante esta bom, pode
commitar e fazer push e seguir pra proxima".

- **O tamanho:** o modelo inteiro ficou 1,35 vez maior (`ESCALA` em `tools/veiculos.py`, `CACA_ESCALA` em
  `veiculo.gd`). Agora tem 5,8 m de comprimento com o bocal e 3,4 m de altura com a antena. De duto a duto são 6 m, e
  6,7 m da arma à traseira. Os dutos têm 1,84 m.
- **O que acompanhou o tamanho:**
  - os esquis sobem 0,67 m no voo, o cano tem 1,35 m e recua na mesma proporção;
  - a rampa, a soleira e o banco do robô; a poeira dos dutos, as bocas dos mísseis e as esferas de colisão;
  - como presa do enxame o caça tem 2,6 m de raio, e a tela convida a entrar a 3,8 m do meio;
  - a placa da vaga foi para 7,2 × 7,8 m e o chão fechado para ±3,6 × ±3,9 m. No save dele, o digestor mais perto
    segue fora dela.
- **Os testes:** VEICULOS OK (os esquis 0,67 m acima, saiu 2,64 m atrás da rampa, 14 mortos pelo canhão), ANDADOR OK
  e JOGO OK. Refiz as fotos (`tools/capturas/caca_previa.png` e `veiculos_folha.png`).
- **No PC** ainda está o caça do tamanho antigo (§82.7).

## 83. A base firme: a versão do enxame, as presas, a semente e a prova de carga (2026-12-06)

Ele pediu: "pode commitar e fazer push e seguir pra proxima". A próxima do plano (`PLANO-ANTES-DA-HISTORIA.md`,
seção 3, passo 2) é o bloco A, com a C3 e a C4 juntas: a A1 (a `.so` com conferência de versão), a A2 (a prova de
carga), a C3 (o teto de presas) e a C4 (a semente da horda). A A3 é ele jogar o estágio 3 no PC.

### 83.1 A versão do enxame (A1)

- **O C++ diz a versão dele:** `Enxame::VERSAO` (em `enxame.h`) é ano, mês, dia e a vez no dia: agora 2026120601.
  Ele responde em `versao()`.
- **O jogo confere ao abrir** (`EnxameNo._conferir_versao`), contra `ENXAME_VERSAO` em `enxame_no.gd`:
  - se bater, o log diz "ENXAME: biblioteca versão 2026120601, até 64 presas";
  - se não bater, ou se a biblioteca for anterior à conferência (sem `versao`), aparece uma faixa vermelha no alto da
    tela e um erro no log. A foto é `tools/capturas/aviso_versao.png`.
- **A regra:** a cada mudança no C++, os dois números sobem juntos. Antes, o GDScript se defendia com `has_method` e
  rodava a regra velha sem dizer nada.
- **As bibliotecas foram refeitas:** a do Mac e a do Linux, no PC (md5 `d1ae2f03…`). A do Linux já tem o C++ da §73 à
  §78, então a A1 fecha também o "refazer a `.so` no PC".

### 83.2 O teto de presas (C3)

- **O teto subiu de 32 para 64** (`PRESAS_MAX`). O C++ diz o teto em `presas_max()`, e o GDScript manda até ele.
- **Já tinha passado:** com o caça, o robô, 12 coletores, 16 soldados e 4 máquinas são 33 presas. A última da lista
  ficava fora da caça sem aviso.
- **Quando corta, o log anota:** "ENXAME: N presas ficaram de fora da caça", cada vez que o corte cresce.

### 83.3 A semente da horda (C4)

- **Os lados da horda saem da semente do planeta** (`Partida._sorteio`). Antes era sempre a 7, e toda partida via a
  mesma sequência de lados.
- **Os testes não mudam:** o relevo de sempre (baterias e fotos) tem a semente 7. O save já guardava o estado do
  sorteio e segue guardando.

### 83.4 A prova de carga (A2)

`godot --path . -- --prova-carga` (com janela, sem vsync; `scripts/jogo/prova_carga.gd`).

- **A cena:** o pior caso razoável do estágio 3, pela conta do plano:
  - 520 insetos vivos na mistura do estágio 3 (a do ciclo 8), vindo de um lado só. Os que as torres matam são
    repostos a cada 2 s, contando a fila do C++ e as crias da matriz;
  - 1.500 carcaças em volta da base, de levas soltas longe dos muros e mortas na hora;
  - 300 muros em anéis, 14 torres leves e 6 antiaéreas, 14 painéis (sobra energia de noite), uma fábrica, 16
    soldados e as 4 máquinas nas vagas;
  - os prédios, a tropa e as máquinas voltam à vida cheia a cada 0,25 s: a horda morde e morre, mas não passa do muro,
    e a cena fica a mesma até o fim. Na primeira tentativa o módulo caiu no meio da medida.
- **A medida:** 30 s na vista do robô (dentro do muro, olhando a horda) e 30 s na do drone. Para cada vista: o
  quadro médio, o pior 1%, a GPU, a CPU de desenho, os triângulos, as chamadas de desenho e os objetos.
- **Onde está o tempo:** depois, na vista do robô, o quadro é medido de novo:
  - com cada grupo de scripts parado (os mais numerosos e os grandes de um nó só);
  - com cada grupo de desenho escondido (os insetos vivos, as carcaças, os prédios, a tropa e as máquinas, a
    paisagem de longe e o chão) e sem a sombra do sol.
- **A meta:** o quadro médio até 11,7 ms e o pior 1% até 16,7 ms (60 fps com 30% de folga).
- **No PC:** o jogo abre pela Steam, no Modo Jogo. Um arquivo `prova_carga.pedido` na pasta de dados do jogo faz
  ele rodar a prova ao abrir, na tela cheia de lá. As linhas vão para `carga.log` na mesma pasta, e no fim o jogo
  fecha. O save não é tocado: a prova usa o relevo de sempre e não grava.

### 83.5 O resultado no Mac

M4, Metal, janela de 1600 × 900. O Metal não mede a GPU, e o número que vale é o do PC.

| Vista | Quadro médio | Pior 1% | Triângulos | Chamadas | Objetos |
|---|---|---|---|---|---|
| robô | 37,7 ms (27 fps) | 87 ms | 1,9 milhão | 2.600 | 3.500 |
| drone | 43,0 ms (23 fps) | 45 ms | 2,7 milhões | 8.000 | 11.900 |

- **Os scripts pesam pouco:** parar cada grupo muda o quadro em até 1,2 ms, dentro do ruído. Entre eles estão os 294
  prédios, os 16 soldados, o enxame, o HUD, a base e a partida. O passo do enxame em C++ leva 0,3 ms, e a CPU de
  desenho 1,2 ms.
- **O peso é o desenho**, quase todo esperando a GPU. Sem cada grupo, de um quadro de 37,2 ms:

| Escondido | O quadro cai |
|---|---|
| as 1.500 carcaças | 23,9 ms |
| a sombra do sol | 20,1 ms |
| os 500 insetos vivos | 7,2 ms |
| o chão | 1,2 ms |
| os prédios, a tropa e as máquinas, a paisagem de longe | nada |

- **O que isso diz:**
  - as carcaças são o maior custo, como o game designer previu (§77, item B1). Hoje cada carcaça usa a malha inteira
    da espécie e faz sombra;
  - a sombra é o segundo, e boa parte dela é das mesmas carcaças e insetos;
  - a B1 (uma malha barata para a carcaça, sem sombra de longe, e um teto) vem antes de qualquer outra coisa do
    bloco B.
- **O que falta saber no PC:** se lá também é a GPU, e quanto. A RTX 3060 Ti deve ir bem melhor que a GPU do M4, e o
  Ryzen 5 5500 um pouco pior na CPU.
- **As fotos:** `tools/capturas/carga_robo.png` e `carga_drone.png`.

### 83.6 Os testes

A build do Linux foi para `~/Builds/relatorio-final/teste/` (executável `74fcfee3…`, `.so` `d1ae2f03…`). O jogo
dele em `~/Games` não mudou.

| Bateria | Mac | PC (pasta de teste) |
|---|---|---|
| VEICULOS | OK | OK, e o log diz "biblioteca versão 2026120601, até 64 presas" |
| JOGO | OK (5 ciclos em 602 s) | OK (5 ciclos em 601 s) |
| ESTAGIO4 | OK | falhou na primeira vez, OK na segunda |
| TROPA | OK | — |
| CACA | OK | — |

- **A falha do ESTAGIO4 no PC era do teste, sob carga** (o jogo dele estava aberto, e o teste roda com `nice`):
  - a mira: o teste esperava só dois quadros de física depois de soltar o bando. O enxame anda no `_process`, e no PC
    ocupado os dois quadros de física caíam antes de um passo dele: a mira não via o bando ainda. Agora o teste espera
    0,15 s, uns três passos;
  - os couraçados: com o tempo a 4×, a granada errou (5 de 6 sobraram). Na segunda vez sobraram 4, como pede o teste;
  - é a mesma instabilidade da §78.10.

### 83.7 A prova no PC

Ele liberou: "pode fechar e reabrir o jogo sempre que precisar, save nao é importante agora enquanto estamos
desenvolvendo o jogo".

- **A troca:**
  - o save foi copiado antes para `~/Builds/relatorio-final/save-20261206-095230`, e o jogo foi fechado;
  - a build nova foi para `~/Games/RelatorioFinal` (o executável final tem o md5 `e23db20e…`, a `.so` `d1ae2f03…`);
  - com o pedido na pasta de dados, a Steam abriu o jogo direto na prova, e ele fechou sozinho no fim;
  - reabri o jogo pela Steam. O menu mostra o save dele igual (horda 11, salvo às 09:02).
- **A tela do Modo Jogo é de 1600 × 900,** não 1440p. E o quadro fica preso nos 60 Hz da tela, mesmo sem vsync no
  jogo: abaixo de 16,7 ms ele não desce. Por isso o número que vale lá é o tempo da GPU.
- **A primeira rodada** mediu o quadro sem cada grupo, e tudo deu ±0,1 ms (preso nos 60 Hz). A parte do desenho
  passou a medir também a GPU, e a segunda rodada deu a conta.

| Vista | Quadro médio | Pior 1% | GPU | CPU de desenho | Chamadas |
|---|---|---|---|---|---|
| robô | 16,8 ms (59 fps, o teto da tela) | 32 ms | 12,8 ms | 2,0 ms | 2.600 |
| drone | 22,5 ms (44 fps) | 25 ms | 14,3 ms | 5,3 ms | 8.100 |

- **Sem cada grupo, na vista do robô** (a GPU cheia: 12,5 ms):

| Escondido | A GPU cai |
|---|---|
| a sombra do sol | 8,2 ms |
| as 1.500 carcaças | 8,1 ms |
| os 500 insetos vivos | 2,5 ms |
| o chão | 0,8 ms |
| os prédios; a tropa e as máquinas; a paisagem de longe | 0,5 ms cada ou menos |

- **O que isso diz:**
  - na vista do robô o jogo segura os 60 fps, mas a GPU já usa 77% do quadro. Falta folga, e o pior 1% (32 ms)
    mostra os picos;
  - a vista do drone não segura os 60 fps. São 8.100 chamadas de desenho e 12 mil objetos: a CPU de desenho sobe a
    5,3 ms, e o quadro passa de 16,7 ms e cai para o seguinte;
  - as carcaças e a sombra são quase todo o custo, e as duas se somam: boa parte da sombra é das próprias carcaças e
    dos insetos. A B1 (a malha barata da carcaça, sem sombra além de 30 m, e um teto) ataca as duas de uma vez;
  - os scripts não pesam, nem no Mac nem no PC. A B3 (os prédios param de rodar à toa) perde a urgência.
- **Ficou estranho:** a prova anota 15 das 20 torres ligadas durante a medida, mesmo com a energia sobrando e os
  prédios com vida cheia. Não afeta o resultado, mas vale olhar quando mexer nas torres.
- **As fotos:** `tools/capturas/carga_pc_robo.png` e `carga_pc_drone.png`.

### 83.8 Falta

- **Ele jogar o estágio 3 no PC** (A3).
- **Commit:** a1eea91, com push.

## 84. A B1: a carcaça barata (2026-12-06)

Ele pediu: "commit e push / segue b1". A B1 do plano: as carcaças baratas, o maior custo da prova de carga (§83).

### 84.1 A carcaça antes

- **Era o bicho inteiro:** a malha da carcaça é o bicho morto, de costas, com todas as peças juntas. Tinha de 6 a 11
  mil faces (o corredor 8.384, a matriz 10.704), mais que o bicho vivo.
- **E são muitas:** o jogo guarda até 1.500 no chão (elas viram biomassa, §10), e cada uma fazia sombra nas quatro
  faixas do sol.
- **A prova no Mac, separando a sombra:** das 1.500 carcaças (23,7 ms do quadro), 15 ms eram só a sombra delas. A
  sombra dos vivos custava 4,7 ms.

### 84.2 A carcaça nova

- **A mesma carcaça, reduzida:** `tools/insetos.py` passa um Decimate (colapso) só na peça `carcaca`, na exportação,
  até umas 750 faces (`CARCACA_FACES`). As peças do bicho vivo e o esqueleto não mudaram.
- **O desenho segura:** o contorno, os espinhos e as placas ficam, só mais facetados. A foto compara as dez espécies,
  antes atrás e a barata na frente: `tools/capturas/carcaca_barata.png` e, de perto, `carcaca_barata_perto.png`.
- **O que não precisou:** o plano falava também em tirar a sombra das carcaças de longe e num teto de umas 400. A
  medida mostrou que não precisa (abaixo): as 1.500 seguem, e a biomassa não muda. A sombra delas saiu depois, por
  escolha dele (84.5).

### 84.3 A medida

| Onde | Vista | Antes | Com a carcaça barata |
|---|---|---|---|
| Mac (quadro) | robô | 37,7 ms (27 fps) | 16,9 ms (59 fps) |
| Mac (quadro) | drone | 44,2 ms (23 fps) | 21,1 ms (47 fps) |
| PC (GPU) | robô | 12,8 ms | 5,9 ms |
| PC (GPU) | drone | 14,3 ms | 8,1 ms |

- **No PC, as 1.500 carcaças custam agora 0,6 ms de GPU** (antes 8,1), e a sombra delas 0,6 ms. Os vivos custam 2,4
  ms, dos quais 1,6 ms são a sombra. A sombra do sol inteira caiu de 8,2 para 2,6 ms.
- **A GPU cabe na meta com folga** nas duas vistas (11,7 ms). Por isso a sombra só de perto para os vivos (uma
  mudança no C++) ficou de fora: ganharia no máximo 1,6 ms.
- **O que ainda segura o drone em 44 fps é a CPU:** a vista do drone tem 8.000 chamadas de desenho e 12 mil objetos,
  e a CPU de desenho leva 5,3 ms. A GPU fica em 8 ms. Vale um item novo no bloco B (abaixo).
- **Na vista do robô, o PC segura os 60 Hz** (16,75 ms, o teto da tela), com o pior 1% em 24 ms.

### 84.4 A prova de carga, ajustada

- **O veredito** dizia "não passou" sempre no PC: ele comparava o quadro com 11,7 ms, e lá o quadro fica preso nos
  16,7 ms da tela. Agora cada vista dá três respostas: a GPU até 11,7 ms (no Mac, sem GPU medida, vale o quadro), o
  quadro segurando os 60 Hz e o pior 1% até 33,4 ms (sem quadro perdido em dobro).
- **A sombra por grupo:** a parte do desenho mede também o quadro sem a sombra das carcaças e sem a dos vivos.
- **As levas das carcaças:** a 60 fps, quatro quadros não davam um passo do enxame, e parte da leva escapava viva (uma
  rodada no Mac foi a 600 vivos em vez de 520). Agora a prova espera a fila do C++ soltar todos antes do estouro e
  passa um último estouro em volta da base.
- **Os testes no Mac:** VEICULOS, ANDADOR e JOGO OK. O C++ não mudou, então a .so do Linux segue a mesma.

### 84.5 A sombra das carcaças

- **A pergunta dele:** "e se simplesmente remover a sombra dos inimigos? o jogador quando esta com eles em vista vai
  estar focado em atirar e lutar". A medida respondeu: no PC a sombra dos vivos custa 1,6 ms de GPU e a das carcaças
  0,6 ms, e lá a GPU já está folgada (5,9 ms) com o quadro preso nos 60 Hz da tela. Na vista do drone, o que segura é
  a CPU, e as sombras dos insetos são no máximo umas 480 das 8.000 chamadas.
- **O que se perderia:** nas carcaças, quase nada (elas ficam deitadas, e a sombra some embaixo). Nos vivos, a
  sombra é o que mostra a altura do zumbidor e do bombardeiro e onde o saltador vai cair.
- **A escolha dele:** "só carcaça". A carcaça não faz mais sombra (`enxame_no.gd`, junto com a asa, que já não
  fazia); os vivos seguem com sombra.
- **No Mac:** a vista do robô foi de 16,5 para 14,6 ms (69 fps), e a do drone de 22,2 para 20,3 ms. Na foto da
  prova, as carcaças seguem assentadas no chão.

### 84.6 Falta

- **Um item novo para o bloco B (B7 no plano):** as chamadas de desenho da vista do drone (8.000 e 12 mil objetos). Os
  300 muros, as torres e os prédios são nós soltos, cada um com as suas malhas. A saída provável é desenhar os muros
  num MultiMesh.
- **Os picos:** o pior 1% da vista do robô no PC foi de 24 ms.
- **O PC** está com a build da B1 sem a sombra das carcaças tirada (é só levar a próxima build).
- **Commit e push** a pedido dele ("faz commit e push").

## 85. A B7: o desenho da vista do drone (2026-12-06)

Ele pediu: "segue b7". A B7 do plano: a vista do drone, com a base cheia, ficava em 44 fps no PC, com 8.000 chamadas
de desenho e 12 mil objetos (§84.3). A ideia era desenhar os muros num MultiMesh.

### 85.1 A conta por grupo

- **A prova de carga ganhou a conta por grupo na vista do drone:** esconde cada grupo por uns segundos e diz quanto
  caem o quadro, a GPU, as chamadas de desenho e os objetos. Os prédios vão por tipo (muros, torres, painéis e o
  resto), e a tropa e as máquinas vão separadas.
- **No Mac, a primeira conta:** a tropa e as máquinas eram 3.005 das 8.055 chamadas (e 5.205 dos 12 mil objetos),
  com 1.479 malhas. Os muros eram 1.454 chamadas, com 483 malhas. As sombras do sol, somadas, eram 6.255 chamadas: cada
  malha vai para a tela, para o preparo da tela e para as quatro faixas da sombra.
- **De onde vêm as malhas da tropa:** cada soldado é um robô do Fagulha em peças soltas, de 72 (o atirador) a 116 (o
  chama). Os 16 soldados somam umas 1.370; as quatro máquinas, umas 110.

### 85.2 Os soldados juntados por junta

- **`Acabamento.juntar_nas_juntas`:** debaixo de cada junta do robô, as peças presas nela viram uma malha por
  material. As juntas seguem mexendo as peças delas. Ficam soltas as juntas e as peças que o `ArmaduraVisual` mexe
  sozinho: os olhos, os dedos, as luvas, as bocas, as chamas, as aletas. As peças espelhadas viram a ordem dos
  triângulos, para a face seguir de fora.
- **`TropaVisual._juntar_pecas`** chama a junção no fim do `_ready`. Os soldados do mesmo tipo repartem as malhas
  juntadas (o primeiro faz a junção, e os outros reusam), cada um com os materiais dele.
- **Rendeu pouco:** o atirador foi de 72 para 54 malhas, o chama de 116 para 53, o reparador de 96 para 60. O modelo
  já vem com quase uma peça por material em cada junta.
- **A foto da tropa** (`--foto-tropa`, `tools/capturas/tropa_folha.png`) saiu igual à de antes: nenhuma peça sumiu
  nem ficou do avesso.

### 85.3 O que o PC mostrou

Na vista do drone, com os soldados já juntados (de 44 para 46 fps, 7.526 chamadas):

| Escondido | Chamadas de desenho | O quadro cai | A GPU cai |
|---|---|---|---|
| a tropa e as máquinas (993 malhas) | 2.674 | 3,2 ms | 0,9 ms |
| a sombra do sol | 5.907 | 3,5 ms | 2,4 ms |
| os insetos vivos | 665 | 2,0 ms | 2,7 ms |
| os muros (475 malhas) | 1.336 | 0,6 ms | 0,1 ms |
| as torres, os painéis e o resto | umas 780 | nada que se meça | nada |

- **Os muros parados custam pouco** no PC, mesmo sendo muitos. O MultiMesh ganharia no máximo 0,6 ms e ficou de
  fora.
- **A tropa custa mais do que as chamadas explicam:** são menos chamadas que a sombra, mas quase o mesmo tempo. A
  suspeita é que o caro seja ela se mexer (umas mil peças mudam de lugar a cada quadro), não o desenho. A prova
  ganhou a conta dos scripts na vista do drone (e a sombra em duas faixas) para separar isso, mas não chegou a rodar
  no PC (85.4).

### 85.4 A decisão dele

- Antes de medir de novo, ele pediu para anotar: "anota pra etapa de refazer os modelos de robo pra serem mais
  maduros, simplificar os modelos da tropa. talvez a gente mude e use robôs diferentes bem mais simples". E depois:
  "pode parar os testes, fica decidido mudar os modelos da tropa na revisão geral dos modelos maduros".
- Parei a segunda prova no PC e reabri o jogo lá. A decisão está no plano, na H9: um robô bem mais simples, feito
  para poucas peças, talvez nem humanoide (aí com animação própria), com a H4 (as armas da tropa) junto.
- A junção por junta fica: é barata, serve para qualquer modelo e já deu os 2 fps.

### 85.5 Falta

- **A sombra do sol na vista do drone** (3,5 ms no PC). A prova já mede a sombra em duas faixas, mas ainda não rodou
  no PC.
- **Os 44 a 46 fps do drone** seguem até a tropa nova.
- **O PC** está com esta build (a tropa juntada e a prova nova); o jogo foi reaberto normalmente.
- **Commit e push** junto com a §86, a pedido dele ("pode fazer commit e push").

## 86. A B6: mais insetos, com medida (e a B2) (2026-12-06)

Ele pediu: "b6". A B6 do plano: subir os tetos da horda e engrossar primeiro os pequenos, medindo no PC a cada
subida. No meio, ele deu a meta: "o mac serve de referencia como pc baixo desempenho, mas o objetivo de jogo fluido
é no pc bazzite".

### 86.1 A prova com mais insetos

- **`--vivos=N`** troca os 520 da prova, e **`--rapida`** mede só as duas vistas, sem as partes. No PC as opções vão
  no texto do pedido (`prova_carga.pedido`), que o menu lê antes de apagar.
- **A linha de cada vista** diz também o desenho do enxame (o C++ montando os bichos e mandando os buffers).
- **Para caber,** o enxame abriu espaço: os vivos ao mesmo tempo no C++ foram de 600 para 1.600 na medida, e o
  limite de desenho de cada espécie (`CABE`) cresceu.

### 86.2 A primeira medida

| | 520 vivos | 1.000 vivos | 1.500 vivos |
|---|---|---|---|
| PC, vista do robô | 60 fps, GPU 5,6 ms | 58 fps, GPU 7,1 ms | 56 fps, GPU 9,8 ms |
| PC, vista do drone | 45 fps, GPU 7,7 ms | 44 fps, GPU 8,8 ms | 44 fps, GPU 11,6 ms |
| Mac, vista do robô | 69 fps | 46 fps | 34 fps |
| Mac, vista do drone | 49 fps | 34 fps | 27 fps |

- **No PC, a GPU tem folga até 1.500** na vista do robô. O que tirava dos 60 fps era a CPU: o desenho do enxame ia de
  1,5 ms (520) a 2,7 ms (1.500).
- **A vista do drone** não passava dos 45 fps em nenhuma conta: a tropa (§85) e a sombra do sol.

### 86.3 A B2 e a sombra do drone

- **A B2 (C++):** cada peça de cada espécie mandava à placa de vídeo, a cada quadro, o buffer inteiro do `CABE`,
  cheio de vagas vazias. Agora o MultiMesh reserva só a potência de 2 acima dos que estão em uso (no mínimo 16):
  cresce na hora e encolhe depois de 3 s com menos de um quarto. A versão do enxame foi a 2026120602, e a `.so` do
  Linux foi refeita no PC.
- **A sombra do alto:** com a vista do drone aberta, o sol faz a sombra em duas faixas em vez de quatro (a primeira
  até 75 m). O drone fica a dezenas de metros do chão, então a faixa de perto quase não pegava nada, e cada faixa
  desenhava a base inteira de novo. Na foto da prova, os muros e os bichos seguem com sombra.

| Depois | 520 vivos | 1.000 vivos | 1.200 vivos (o teto) |
|---|---|---|---|
| PC, vista do robô | 60 fps (pior 1% 21 ms) | 59 fps (pior 1% 38 ms) | 60 fps (pior 1% 21 ms) |
| PC, vista do drone | 49 fps (era 45) | 46 fps (era 44) | 41 fps |
| PC, desenho do enxame | 1,1 ms (era 1,5) | 1,9 ms (era 2,1) | 2,4 ms |
| Mac, com 1.000 | | robô 47 fps, drone 42 fps (era 34) | |

### 86.4 Os números novos

- **Vivos ao mesmo tempo:** 1.200 (eram 600). O resto da horda espera na fila do C++ e entra quando outros morrem.
- **O limite de desenho por espécie** (`CABE`): corredor 400, saltador 300, zumbidor 200, couraçado e cuspidor 120,
  rastejador 800 (as crias da matriz são rastejadores), ferrão 200, escavador e bombardeiro 100, matriz 16.
- **Os pequenos primeiro:** cada vaga de rastejador traz 3 bichos (eram 2). O rastejador tem 3 de vida, contra 8 do
  corredor: a horda fica bem mais cheia, e a força cresce menos.
- **Os tetos, em vagas:** 160, 380, 620 e 800 (eram 150, 320, 520 e 650).

| Estágio | Bichos no teto, antes | Agora |
|---|---|---|
| 1 | 190 | 244 |
| 2 | 387 | 540 |
| 3 | 591 | 814 |
| 4 | 722 | 1.034 |

- No meio de cada estágio a horda cresce menos (no ciclo 12 do estágio 3, de 180 para 207): ela ainda leva uns 20
  ciclos para chegar ao teto. A horda vem em até três ondas, então os vivos de uma vez ficam abaixo do total.

### 86.5 Os testes

- **Com os tetos novos (Mac):** JOGO OK (504 tiros das torres; eram 458), ETAPA2, ESTAGIO3 e ESTAGIO4 OK. O teste do
  estágio 4 agora confere o teto pelo `Num.TETOS`.
- **Com a B2 (Mac):** JOGO, ESTAGIO4 e VEICULOS OK. No PC, a prova rodou com a `.so` nova sem o aviso de versão.

### 86.6 Falta

- **A vista do drone no PC** segue entre 41 e 49 fps. O maior gasto que sobra é a tropa (3,2 ms), que fica para os
  modelos novos da H9.
- **Os picos:** com 1.000 vivos, o pior 1% da vista do robô foi a 38 ms numa rodada (21 ms nas outras duas). A prova
  repõe a horda em levas de centenas a cada 2 s, o que pode ser parte disso; não foi separado.
- **Jogar:** o balanço da horda maior só foi conferido pelos testes.
- **O PC** está com esta build (a `.so` nova); o jogo foi reaberto normalmente.
- **Commit e push** com a §85, a pedido dele ("pode fazer commit e push").

## 87. A C7: a tela parada do pouso (2026-12-06)

Ele pediu: "c7". A C7 do plano vem do pedido da §53.4: "depois que o modulo desce no planeta fica uma tela branca por
alguns segundos, melhorar isso".

### 87.1 A prova do pouso

- **`--prova-pouso` no Mac, ou o arquivo `prova_pouso.pedido` no PC** (aberto pela Steam). O menu desce sozinho:
  - num planeta de semente fixa (`--pouso-bioma=alagado`);
  - ou, com `--pouso-salvo`, numa cópia do save de verdade, pelo Continuar.
- **O save:** a prova usa um save só dela, apagado no fim; o de verdade não muda.
- **O que anota:** cada quadro, da descida até 8 s depois de a cortina abrir, por fase, e o tempo de cada parte da
  montagem do jogo. Escreve em `user://pouso.log`.
- **A cada partida,** o jogo imprime quanto cada parte da montagem levou (a linha "JOGO: montado em").

### 87.2 O que era

| Tela parada (cortina fechada), jogo novo na floresta | Mac | PC |
|---|---|---|
| Antes | 4,2 s | 6,1 s |

- **A montagem do jogo** era quase tudo, num quadro só. No PC:
  - a paisagem, 2,8 s;
  - o terreno, 1,4 s;
  - o painel do drone, 0,5 s;
  - a base, 0,5 s;
  - o enxame, 0,3 s.
- **Depois,** a cortina ainda levava 1,3 s para abrir.
- **Os shaders não travavam:** depois de abrir, nenhum quadro passou de 33 ms nos 8 s medidos, nas duas máquinas.
- **A cor:** a cortina era a névoa clareada, quase branca. Parada, parecia um branco travado.
- **No Continuar era pior.**
  - O jogo trocava o planeta do menu por um objeto novo, igual a ele.
  - Com isso, o terreno e a paisagem ao longe recalculavam tudo debaixo da cortina (5,7 s no teste do Mac), em vez
    de usar o que a descida calculou nas threads.
- **No meio da descida,** a flora de enfeite montava inteira no quadro do clarão. No alagado do PC (57 mil plantas),
  esse quadro levava 1,3 s, com a tela branca.

### 87.3 O que mudou

- **As colisões das plantas.** O corpo de colisão da flora agora entra na cena já com todas as colunas.
  - Entrando antes, o Jolt refazia o corpo a cada coluna nova: 3.700 colunas na floresta, 0,9 s no Mac.
- **O sorteio das plantas.**
  - A descida já monta a mesma flora, com a mesma semente, só para enfeite.
  - Agora ela guarda o sorteio (as cópias, as colunas e o estado do sorteio), e o jogo o usa em vez de sortear de novo.
  - O `tools/teste_flora.gd` confere, nos 4 biomas, que a flora do sorteio guardado sai igual à sorteada de novo.
  - A paisagem no PC foi de 2,8 s para 0,12 s.
- **A flora da descida monta aos poucos,** uns 4 ms por quadro, desde o começo da descida, e fica escondida até o
  módulo entrar no ar. No PC fica pronta aos 2,6 s (floresta) e aos 5,6 s (alagado).
- **O Continuar** usa o planeta que o menu já fez do mesmo save.
- **A montagem em etapas.**
  - Vindo da descida, o jogo monta parado e solta um quadro antes de cada parte pesada: o chão, o enxame, a base, o
    painel do drone, o jogo salvo e as plantas.
  - A cortina mostra "montando a base" e uma barra laranja, e abre quando o jogo avisa que terminou.
  - Aberto direto (os testes, as fotos e a prova de carga), o jogo monta de uma vez, como antes.
- **A cor da cortina** agora é a da poeira do pouso (o chão do planeta com a névoa), um pouco mais escura.
- **De passagem:** no segundo jogo da mesma sessão, os materiais dos lugares paravam num erro. O material do furo não
  é de shader, e os lugares ficavam com a poeira do planeta anterior. Consertado.

### 87.4 Depois

| Tela parada (cortina fechada) | Mac | PC |
|---|---|---|
| Jogo novo, floresta | 3,0 s (era 4,2) | 3,5 s (era 6,1) |
| Jogo novo, alagado | 3,1 s | |
| Continuar (Mac: gelo, horda 1; PC: o save dele, alagado, horda 11) | 3,2 s | 3,9 s |
| O quadro parado mais longo (o terreno) | 0,9 s | 1,5 s |
| O pior quadro da descida | 41 ms (era 440) | 84 ms no alagado (era 1,3 s) |

- **A barra anda a cada parte.** A mais longa é o terreno: a importação do mapa de 2 km dentro do próprio Terrain3D,
  1,4 s no PC.
- **Depois de abrir,** nenhum quadro passou de 33 ms em 8 s. No PC, 17 ms cravados (60 Hz).

### 87.5 O que não foi feito

- **Desenhar cada inseto, efeito e prédio atrás da cortina:** a medida não mostrou travada de shader no pouso. Se a
  primeira horda ou a primeira explosão travar, aí vale.
- **O que sobra debaixo da cortina, no PC:**
  - o terreno, 1,4 s;
  - a base, 0,5 s (as pedras das jazidas, feitas na hora);
  - o painel do drone, 0,5 s (as miniaturas das cartas);
  - o enxame, 0,3 s (o C++ pergunta a altura de cada célula ao GDScript).

### 87.6 Os testes

- **Passaram:** INICIO OK (a descida, o jogo novo, a volta à órbita e o Continuar), JOGO OK, FLORA OK e as fotos da
  abertura, com a do pouso mostrando o jogo montado.
- **Os erros de RID** no teste da abertura sem tela já vinham antes (conferido com o código de antes).
- **O PC** está com esta build. O save dele não mudou, e há uma cópia em `relatorio.save.antes-c7`.

### 87.7 Falta

- **Jogar:** ver a cortina nova e o Continuar no PC (ele estava longe do PC).
- **Commit** a pedido dele ("pode seguir com commit"), sem push.

## 88. A C5 e a C2: os insetos sem desenho e o polígono inválido (2026-12-06)

Ele pediu: "vamos pra proxima etapa". Pela ordem do plano vinha o fim do bloco B e depois o bloco C.

### 88.1 Por que a C, e não o resto do B

- **A B3** (os prédios param de rodar à toa) **e a B4** (miúdos do C++) ficaram de fora: na A2 os scripts custam no
  máximo 1,2 ms por grupo.
- **A B5** (três malhas por espécie) só valia se a medida pedisse, e o PC já faz 60 fps na vista do robô com 1.000
  vivos.
- **Do bloco C,** pela lista do game designer, vinham juntas a C3, a C4, a C5 e a C2. A C3 e a C4 já estavam feitas
  (§83).

### 88.2 A C5: o inseto que mordia sem aparecer

- **O problema:** cada peça de cada espécie tinha um número fixo de cópias no desenho (o `CABE`; corredor 400,
  matriz 16). Passando disso, o C++ simplesmente não escrevia a peça: o bicho existia, andava e mordia, invisível.
- **Agora o CABE é só o começo.** Passando dele, a peça dobra no C++ até um teto: o de uma horda toda de uma espécie
  só (os 1.200 vivos do C++, vezes as cópias por bicho; nas carcaças, as 1.500).
- **O log:** uma linha quando uma espécie cresce ("ENXAME: a espécie 9 passou de 16, agora cabem 32"). Se um dia
  alguma bater no teto, vem um aviso.
- **O C++** mudou (`ligar_malha` com o teto, `desenhados_peca`, `capacidade_peca`, `tirar_cortes`). A versão foi a
  2026120603, e a `.so` do Linux foi refeita no PC.
- **O teste** `tools/teste_cabe.gd` solta 900 corredores (CABE 400) e 60 matrizes (CABE 16) e mata as matrizes.
  Confere que todos saem no desenho, as pernas em dobro e as 60 carcaças, sem nada cortado.

### 88.3 A C2: o "Invalid polygon"

- **As 17 chamadas** de polígono (HUD, drone, fábrica e roda das armas) passam por uma função só,
  `Desenho2D.poligono`.
- **Ela recusa** polígono sem área ou com número infinito, como a seta de direção zero. Desenha triângulo e
  quadrilátero direto, sem triangular, e os maiores só se a triangulação der certo.
- **Conferido com janela no Mac:** os polígonos ruins dão "Invalid polygon data, triangulation failed" desenhados
  direto e nada pela função.
- **Os logs do PC** já não têm o erro: só os 5 últimos ficam guardados.

### 88.4 Os testes e a medida

- **Mac:** CABE OK, ENXAME OK, JOGO OK e ESTAGIO4 OK. A prova de carga com 1.000 vivos ficou igual (robô 46 fps,
  drone 42 fps), sem polígono inválido nem espécie crescendo.
- **PC:** ESTAGIO4 OK com a `.so` nova. A prova com 1.000 vivos deu robô 59 fps (GPU 7,1 ms) e drone 43 fps (GPU
  8,1 ms); na §86 o drone deu 46 na mesma conta. A vista do drone já variou de 41 a 49 entre rodadas, e o desenho do
  enxame ficou igual (1,9 ms).
- **O PC** está com esta build. O save foi copiado antes (`relatorio.save.antes-c5`), e o jogo foi reaberto.

### 88.5 Falta

- **Jogar.**
- **Commit e push** a pedido dele ("commit e push"), junto com o push do commit da C7 (c7c6b7f).


## 89. A C6: o save no meio da calma, a cópia anterior e a pausa (2026-12-06)

O próximo do plano (`docs/PLANO-ANTES-DA-HISTORIA.md`, bloco C) depois da C5 e da C2. Antes, o jogo só gravava no
começo de cada calma: sair na calma perdia tudo o que tinha sido feito desde o começo dela, sem perguntar.

### 89.1 Gravar na calma

- **Ao sair pela pausa** (Voltar à órbita ou Sair do jogo) na calma, o jogo grava antes (`Jogo.gravar_agora`).
- **Ao fechar a janela** (o X, Alt+F4, Cmd+Q) na calma, também.
- **De 30 em 30 s na calma** (`Num.SAVE_A_CADA`). Isso cobre o jogo fechado à força, como o "Sair do jogo" do
  Steam no PC: o Godot não grava nada quando o processo é morto, então a perda fica em no máximo 30 s. Gravar custa
  0,9 ms no Mac e 0,6 ms no PC (o save tem uns 5 KB).
- **Fora da calma** (sirene e horda) nada muda: o save é o da calma, e sair pede confirmação, como antes.
- **O que o retrato não leva e já foi pago volta no save:** as obras pela metade viram metal (o retrato só guarda os
  prédios prontos) e a transmissão da antena em curso vira dados. A instalação no cilindro (2,6 s) segura a gravação
  de tempos em tempos até acabar.
- **A calma volta com o que faltava dela,** nunca com menos de 30 s (`Num.CALMA_VOLTA`), para dar tempo de se achar
  antes da sirene. O save guarda isso na partida (`calma_resta`). Um save antigo, sem esse campo, volta com a calma
  inteira.
- **O ponto de volta da derrota** segue sendo o começo da calma: só o arquivo em disco muda no meio dela.

### 89.2 A cópia anterior

- **Cada gravação** escreve ao lado (`.novo`), lê de volta para conferir e só então troca. O save de antes vira
  `relatorio.save.anterior`.
- **Se o save não abre,** a leitura usa a cópia anterior e avisa no log uma vez. Gravação que sai estragada (disco
  cheio, por exemplo) não substitui nada.
- **Apagar** (o teste e a prova do pouso) leva o save, a cópia e a gravação pela metade.

### 89.3 A pausa

- **Mostra há quanto tempo gravou:** "Salvo agora há pouco", "há 4 min" ou "há 1 h 05 min".
- **Na calma:** "Sair agora grava de novo, com o que foi feito até aqui."
- **Na sirene e na horda:** "Salvo há X min, na calma. Sair agora volta a ele: o que veio depois se perde." A
  confirmação de sair repete há quanto tempo foi.
- **Numa partida aberta direto,** sem passar pela órbita, ela avisa que não grava.

### 89.4 Os testes

- **O `--teste-inicio`** ganhou o meio da calma. Põe uma torre em obra, começa uma transmissão e passa 100 s da calma.
  Abre a pausa e confere o texto; volta à órbita por ela. Confere o save: o metal com a obra devolvida, os dados da
  transmissão e o que faltava da calma. Depois faz o Continuar (a calma no meio, sem obra pela metade). Em seguida
  confere que fechar a janela grava e que fora da calma não grava. Por fim estraga o save e confere que vale a cópia
  anterior.
- **Mac:** INICIO, JOGO, TROPA, ANDADOR, ESTAGIO4, CACA e VEICULOS OK. A prova do pouso com o save antigo do Mac
  abre normal.
- **PC:** INICIO OK com a build nova (o Linux troca os arquivos do mesmo jeito). A prova do pouso pelo Continuar do
  save de verdade do PC (alagado, horda 11, do formato antigo) abre normal, com a mesma tela parada de 3,9 s.
- **O PC** está com esta build. O save foi copiado antes (`relatorio.save.antes-c6`), ficou intacto, e o jogo foi
  reaberto.

### 89.5 Falta

- **Jogar:** sair na calma e voltar pelo Continuar; ver a pausa.
- **Commit** a pedido dele ("commit e segue"), sem push.


## 90. A C1: os insetos presos atrás da horda (2026-12-06)

O último item do bloco C do plano (`docs/PLANO-ANTES-DA-HISTORIA.md`), o pedido da §53.4: no gelo (e depois no
alagado, §81) uns poucos insetos ficavam parados atrás do resto, e a horda só acabava com o jogador indo atrás
deles ou com o recuo dos 300 s. Juntei o item do plano com o conserto proposto no diagnóstico da §81.4.

### 90.1 O caso reproduzido

- **O teste novo** `tools/teste_presos.gd` monta um chão plano de 256 m com o módulo no meio e quatro casos.
- **Antes do conserto, nos três primeiros ninguém chegava ao módulo em 90 s:**
  - **a baía:** um lago em U aberto para longe do módulo, com 12 corredores dentro. Ficavam os 12 parados a uns
    5 m da beira, como a §81.4 previa. Quem investe misturava 70% da reta até o módulo com 30% do campo sempre que
    as 3 células da reta estavam livres: longe da beira, a reta ganhava e ele avançava; a 6 m, a reta fechava e o
    campo mandava voltar. Ia e voltava sem fim.
  - **a ilha:** um anel de água sem caminho, com 5 insetos dentro. O campo dava direção zero nas células sem
    caminho, e eles ficavam parados.
  - **o caçador com o alvo numa ilha:** sem caminho no campo da caça, ia reto e parava na água.
- **O quarto caso é a guarda contra o conserto:** um anel de muro em volta do módulo com 80 corredores mordendo.
  Quem espera a vez atrás dos que mordem não pode ser tomado por preso e cavar por baixo do muro.

### 90.2 O conserto (no C++, versão 2026120604)

- **A reta só puxa quando concorda com o campo** (o produto dos dois acima de 0,2). Na baía, o campo manda voltar
  e dar a volta, e agora ele vai. Isso sozinho resolveu a baía: os 12 chegam em 24 s sem ninguém cavar.
- **As células sem caminho apontam para a célula com caminho mais perto.** Vale para o chão fechado (água, pedra)
  e para os bolsos que o campo não alcança. O campo do mapa de 2 km ficou uns 2% mais caro (114 contra 111,5 ms
  na build de depuração, numa thread à parte).
- **O caçador sem caminho até o alvo segue o campo da base.**
- **Um vigia em cada inseto do chão.** Conta só quem quer andar: quem está mordendo, cercando uma presa, esperando
  a onda, rondando o ninho ou na fila de um muro (ou do módulo) não conta.
  - **4 s sem sair de perto (2,5 m):** segue a seta da própria célula, sem misturar com as vizinhas nem com a reta.
    O plano falava em "ir reto ao alvo", mas a reta bate no mesmo obstáculo; a seta da célula não corta quina e
    sempre leva a uma célula livre. Se ele estava indo para o arco de espera, fica ali (a onda já espera).
  - **12 s:** cava e sai adiante, com a terra voando e o som do escavador, mas sem túnel na tela nem aviso. A saída
    é até 8 células adiante pelo campo, parando antes de qualquer estrutura: não passa por baixo de muro. Sem
    caminho onde está, a saída é a célula com caminho mais perto, até 80 m.
- **A tela:** com até 5 insetos restando na horda (e ninguém mais para sair), a bússola marca cada um, com a
  distância, mesmo longe. O título da horda diz "o mais perto a 140 m, ao nordeste" (ou "o último").
- **Não fiz** a rede de segurança da §81.4 (o recuo antes dos 300 s com até 3 restando parados): o vigia cobre o
  caso, e o recuo dos 300 s continua lá.

### 90.3 Os testes e a medida

- **`tools/teste_presos.gd`:** PRESOS OK. A baía em 24 s, a ilha em 34 s (os 5 cavaram), os caçadores na base em
  18 s, e o muro em volta com 0 cavando e 0 passando.
- **Mac:** ENXAME, CABE, JOGO, ETAPA2, ESTAGIO3, ESTAGIO4, CACA, POSTO, TROPA, ANDADOR e VEICULOS OK. A bateria do
  jogo agora diz quantos cavaram: 0 nas 5 hordas, e também 0 rodando a mesma bateria no gelo e no alagado.
- **O seu save do PC** (alagado, horda 11), rodado no Mac sem jogador a 4×: a horda acaba por morte (131 de 131)
  aos ~140 s, com a biblioteca nova e com a antiga. Sem o jogador, essa horda não reproduz o caso preso; ela serve
  para mostrar que nada piorou.
- **PC:** a `.so` foi refeita lá (md5 d4dcf028…). ESTAGIO4 e JOGO OK na build de teste. A prova de carga com 1.000
  vivos ficou igual à §88: robô 59 fps (GPU 7,2 ms), drone 43 fps (GPU 8,2 ms), o enxame em 0,6 ms. O pior 1% do
  robô (38 ms) está na variação da §86.
- **O PC** está com esta build. O save foi copiado antes (`relatorio.save.antes-c1`), ficou intacto, e o jogo foi
  reaberto.

### 90.4 Falta

- **Jogar:** uma horda no gelo e no alagado, olhando se alguém fica para trás, e a bússola com os últimos.
- **Commit e push** a pedido dele ("commit e push"), junto com o push do commit da C6 (ca40fa2).


## 91. O D1: o menu de ajustes (2026-12-06)

O primeiro do bloco D do plano (`docs/PLANO-ANTES-DA-HISTORIA.md`). Antes, o jogo não tinha ajustes. A música era
fixa em -5 dB e todo som ia para um barramento só. A câmera tinha a sensibilidade e o eixo invertido do Fagulha
(`CameraVoo.fator_sens` e `inverter_y`), mas nada os ligava. A vibração só ligava ou desligava, e as sombras e a
escala do 3D eram fixas.

### 91.1 A tela

- **Abre pelo botão Ajustes** no menu da órbita (entre Novo jogo e Sair) e na pausa (logo abaixo de Voltar ao
  jogo). Ao fechar, volta ao menu de onde veio, no botão Ajustes.
- **Quatro abas:** Áudio, Vídeo, Controle e Leitura. Cada linha é um ajuste, no jeito dos outros menus (`Estilo`).
  Embaixo fica uma linha que diz o que o ajuste escolhido faz, quando precisa. No fim da lista vêm "Voltar ao
  padrão" (só a aba aberta) e "Voltar".
- **No controle:** cima e baixo escolhem, esquerda e direita mudam (segurando, a barra corre), L1 e R1 trocam a aba
  e ○ volta. **No teclado:** as setas, Q e E (ou Tab) e Esc. **No mouse:** clicar na linha passa à próxima escolha,
  clicar ou arrastar na barra põe o valor ali, e clicar na aba vai para ela.
- **Cada mudança vale na hora.** O arquivo é gravado ao fechar a tela.
- **Com o texto em 150%** a lista não cabe na altura. Ela rola atrás do foco, e o título e as abas ficam parados.

### 91.2 Os ajustes

- **Áudio** (barras de 5 em 5%): volume geral, música, efeitos, alertas e ambiente.
  - Quatro barramentos novos (Musica, Efeitos, Alertas, Ambiente) mandam para o Master, onde fica o limitador da
    §52. A música segue a -5 dB no tocador; a barra mexe no barramento.
  - Cada som vai para o barramento pelo nome:
    - **alertas:** a sirene, o alarme do motor quente, o motor apagando, o sinal perdido, o estudo perdido, sem
      munição, obra pronta, escaneado, o marcador, o religar e a transmissão;
    - **ambiente:** o vento do voo e o ronco da descida;
    - **efeitos:** todo o resto.
- **Vídeo:**
  - **tela:** janela ou tela cheia;
  - **tamanho da janela:** de 1280 × 720 a 2560 × 1440, cabendo na tela (na tela cheia vale a da tela);
  - **escala do 3D:** de 50% a 100%. Abaixo de 100% o mundo é desenhado menor e ampliado com o FSR, e o texto fica
    nítido;
  - **vsync** e **limite de fps** (sem limite, 30, 60, 90, 120 ou 144);
  - **sombras:**
    - desligadas;
    - baixas: atlas de 2048, 2 faixas, até 150 m;
    - médias: atlas de 4096, 2 faixas, até 200 m;
    - altas: a de sempre, 4 faixas até 250 m.

    A vista do drone continua juntando as faixas de perto (§84).
  - **plantas e pedras miúdas:** de 25% a 100%. Vale só para as que não seguram o robô: as que barram ficam todas,
    e a colisão não muda. Vale na hora, mostrando as primeiras do sorteio de cada bloco, e o que some fica espalhado;
  - **carcaças no chão:** 500, 1.000 ou 1.500. Vale na próxima descida.
- **Controle:**
  - **sensibilidade da câmera:** de 30% a 200%, no mouse, no analógico e no giro da vista do drone;
  - **inverter o vertical da câmera;**
  - **zona morta dos analógicos:** de 5% a 25% (era 12%);
  - **força da vibração:** de 0 a 100%, nos dois motores;
  - **mirar:** segurar (como sempre) ou alternar. No alternar, um toque mira e outro solta; voar, pilotar, sentar
    ou a pane soltam a mira.
- **Leitura:**
  - **tamanho do texto da tela:** 100%, 125% ou 150%. Toda a tela em 2D cresce junto, nos menus e no jogo;
  - **tremor da câmera:** de 0 a 100%. Vale para os tiros, as explosões, o voo rápido e a descida.

### 91.3 O arquivo

- **Fica em `user://ajustes.cfg`,** à parte do save: um jogo novo não apaga os ajustes.
- **É lido ao abrir o jogo.** Cada valor que não serve volta ao padrão sozinho: fora da lista, fora da barra ou de
  outro tipo. Um arquivo estragado volta todo ao padrão.
- **Nas baterias, nas fotos e nas provas vale o padrão,** e nada é lido nem gravado: o resultado não depende do que
  o jogador escolheu. Para esses casos, `--ajuste=chave:valor` muda um ajuste, na linha de comando ou no pedido da
  prova de carga. Exemplo: `--ajuste=texto:1.5`.
- **A janela de sempre** (janela de 1600 × 900) não é mexida ao abrir. Quem abre pela Steam no modo de jogo fica
  com a tela que ela dá.

### 91.4 O texto em 150% no jogo

- **As fotos:** `--foto-ajustes` tira a tela dos ajustes, uma por aba. `--foto-jogo --ajuste=texto:1.5` tira o
  jogo. A tela do robô cabe.
- **Na vista do drone, duas coisas não cabiam:**
  - a fileira de cartas passava da largura, porque cada carta tem um mínimo. Agora a fileira encolhe até caber, e
    as cartas ficam do tamanho que teriam em 100%;
  - a linha de ajuda cobria a coluna do metal. Agora ela quebra em duas linhas, entre as colunas.
- **Na carta estreita,** o preço e a energia diminuem a letra. Se nem assim cabem, a energia fica sem o raio: só o
  número, na cor dela.
- **Em 100% nada mudou** (fotos comparadas).
- **De passagem:** o foco do primeiro botão de um menu vinha um quadro depois e dava erro se o botão já tinha saído
  (trocando de aba, ou de cena no mesmo quadro). Agora ele confere antes.

### 91.5 Os testes e a medida

- **O `--teste-inicio` ganhou os ajustes,** num arquivo de teste.
  - **Na órbita:** abre a tela pelo botão e confere as abas (5, 8, 5 e 2 ajustes). A seta para a esquerda tira 5%
    da música sem tirar o foco da linha. Muda um ajuste de cada e confere que valeu na hora: o barramento, a
    escala, o fps, a câmera, a zona morta, a vibração, a mira, o texto e o tremor. Confere o "Voltar ao padrão"
    só da aba. Fecha com ○, confere que gravou e relê o arquivo.
  - **No jogo:** as carcaças em 1.000 e as sombras médias no sol. A flora em 50% (e de volta em 100%). As sombras
    desligadas. A música, a sirene, a explosão, o vento e o alarme nos barramentos deles. A mira de alternar (um
    toque liga, outro solta) e a de segurar.
  - **Na pausa:** o botão abre a tela, e ○ volta à pausa, que segue aberta.
  - **No fim:** um arquivo com valores que não servem e um estragado voltam ao padrão.
- **Mac:** INICIO, JOGO, ETAPA2, ESTAGIO3, ESTAGIO4, CACA, POSTO, TROPA, ANDADOR, VEICULOS e ROBO OK. As de
  ferramentas também: ENXAME, CABE, PRESOS e FLORA.
- **PC:** INICIO OK na build de teste.
- **A prova de carga no PC** (1.000 vivos):

  - **o padrão:** robô 59 fps (GPU 7,2 ms), drone 45 fps (GPU 8,1 ms), igual à §90;
  - **sombras baixas:** robô 59 fps (GPU 5,9 ms), drone 46 fps (GPU 7,6 ms);
  - **escala do 3D em 75%:** robô 59 fps (GPU 6,9 ms), drone 43 fps (GPU 8,2 ms).

  A placa do PC sobra: o quadro do drone é preso no processador (o laço em 23 ms), e baixar a GPU não o sobe. As
  sombras baixas tiram 1,3 ms de GPU; a escala de 75% quase nada em 1600 × 900 (o FSR custa quase o que poupa). Os
  dois ajustes valem para máquinas com placa mais fraca, como o Mac.

- **O PC** está com esta build. O save foi copiado antes (`relatorio.save.antes-d1`) e ficou intacto. O jogo
  foi reaberto.
- **Anotado:** no `--teste-inicio` sem tela, às vezes sai "Initializing already initialized RID" ao montar as
  plantas da descida. No Mac saiu em 1 de 3 rodadas do código de antes do D1 e em 3 de 6 do de agora (numa delas,
  com erros da flora medindo a malha vazia); no PC, não saiu. Das 6 rodadas de agora, 5 terminaram em INICIO OK; a
  outra (a dos erros da flora) teve o log sobrescrito antes de eu ver o fim. É o servidor de desenho vazio do modo sem tela montando malhas junto
  com a carga em outra thread. Não mexi.

### 91.6 Falta

- **Jogar:**
  - abrir os ajustes pela órbita e pela pausa, no controle;
  - a tela cheia e o tamanho da janela no PC (no modo de jogo da Steam, quem manda na janela é ela);
  - ouvir as barras;
  - a mira de alternar;
  - o texto em 150%.
- **O D2** (a pausa útil) veio logo depois (§94).
- **Commit e push** junto com a C8, a C9 e o D2 (§92 a §94), que fiz enquanto as provas de carga rodavam no PC.


## 92. A C8: a arma nova fora da roda (2026-12-06)

O pedido anotado depois da §91: "eu desbloqueei o lanca misseis no robo mas ele nao aparece na roda de selecionar
armas". É o item C8 do plano.

### 92.1 O que acontecia

- **O save do PC** tinha fabricados a rajada, as granadas e os mísseis, e a roda com a pistola e a rajada.
- **A roda começa cheia.** O jogo novo põe a pistola e a rajada nela (§6.2), e o cilindro dá 2 encaixes no começo
  (vão até 6 com a linha Encaixes).
- **A Forja só punha a arma nova na roda se houvesse encaixe livre.** Cheia, a arma ficava guardada na Forja, e o
  único sinal era a notícia "guardado na Forja (a roda está cheia)", que passa em 4 s.
- **Para usar, era preciso** voltar à Forja, tirar uma arma da roda e pôr a nova, sem nada que dissesse isso. Pôr
  com a roda cheia era recusado.

### 92.2 O conserto

- **A arma nova vai para a roda.** Com a roda cheia, ela entra no lugar da última que não é a pistola, e essa fica
  guardada. A notícia diz qual saiu: "na roda · saiu dela: rajada (fica na Forja)". Se a que saiu estava na mão, a
  nova vai para a mão.
- **Na Forja, pôr uma guardada na roda cheia troca** com a última, em vez de recusar. A linha diz antes qual sai:
  "Enter põe na roda (sai dela: rajada)."
- **A roda aberta escreve embaixo as guardadas:** "Guardadas na Forja: Rajada, Lança-chamas · a roda tem 2
  encaixes (troque na Forja; o cilindro dá mais)". Em tela estreita (o texto em 150%), a linha perde a parte de
  dentro dos parênteses e diminui a letra até caber.
- **O save do PC não muda sozinho:** lá, os mísseis seguem guardados. Abrindo a roda, a linha nova avisa; na Forja,
  Enter nos mísseis troca com a rajada.
- **Não mudei** o número de encaixes do começo (2). Com a roda trocando sozinha, a escolha do que levar continua
  sendo da Forja e do cilindro.

### 92.3 Os testes

- **O `--teste-etapa2`** fabricava o arco com a roda cheia e esperava ele guardado. Agora espera que o arco entre
  no lugar da última, que essa fique guardada, que pôr a guardada troque de novo e que a roda nunca passe dos
  encaixes.
- **Mac:** ETAPA2 e ROBO OK.
- **A foto `etapa2_roda`** (no `--foto-etapa2`): a roda aberta com a linha das guardadas embaixo.

### 92.4 Falta

- **Jogar:** fabricar uma arma com a roda cheia e trocar na Forja.


## 93. A C9: o planeta volta a ser sorteado (2026-12-06)

O pedido anotado junto: "remover opcao de planeta/bioma pro jogador escolher e voltar pro aleatorio". É o item C9
do plano. A escolha tinha vindo na §40.2.

- **Sem save, Novo jogo salta direto** para um planeta sorteado, sem perguntar nada. O sorteio nunca repete o bioma
  do planeta que está na órbita.
- **Com save, Novo jogo avisa antes:** "Começar um jogo novo?", "O jogo salvo em … (horda N) será perdido. O
  planeta novo é sorteado." As escolhas são só "Saltar para um planeta novo" e "Voltar".
- **O Enter repetido** durante o salto não começa outro salto.
- **O `--bioma=`** das baterias e das fotos continua: ele vai direto ao jogo, sem passar pela órbita.
- **Com isso sai também** o item da G10 do fundo escuro no texto dos biomas: não há mais texto de bioma para
  escolher.
- **O `--teste-inicio`** apertava Gelo e conferia o planeta de gelo. Agora confere que Novo jogo sem save salta sem
  perguntar, que o planeta novo é de outro bioma, e, já com save, que Novo jogo avisa com só as duas escolhas e que
  Voltar volta ao menu. INICIO OK no Mac.
- **Falta jogar:** um Novo jogo com e sem save.


## 94. O D2: a pausa útil (2026-12-06)

O segundo do bloco D do plano: "o objetivo atual, o último salvamento e o mapa dos botões" (avaliação 1.2). O
último salvamento já estava na pausa desde a §89 ("Salvo há 4 min…").

### 94.1 A coluna da direita

- **"AGORA":** a fase e o próximo marco, com o que falta.
  - **A fase:** "Calma: a horda 5 chega em 3:12. Construa, colete e estude.", "A sirene tocou: a horda 5 chega em
    0:40, pelo norte.", "Horda 5: restam 212 insetos." ou, perdida, que dá para tentar de novo.
  - **O marco:** "Próximo marco (2 de 3), que sobe o planeta para o estágio 3:" e uma linha por régua, com o
    número de agora e o pedido: as espécies lidas pelo escâner, os relatórios enviados pela antena, os dados
    guardados e uma antena ligada. O que já está feito vem em verde, com ✓.
  - Com tudo feito: "Tudo pronto: mande o marco pela antena." Transmitindo, diz quanto falta. Depois dos três
    marcos: "Os 3 marcos foram. Segure as hordas do estágio 4."
- **"OS BOTÕES":** os botões de agora, com as imagens do aparelho em uso (as mesmas da tela do jogo).
  - **A pé:** andar, câmera, correr, pular e decolar, pairar, mergulho, mirar, atirar, a roda, granada, espada,
    esquiva, entrar/usar/estudar, escâner, marcar, as duas ordens da tropa, a visão do drone e a pausa.
  - **Pilotando:** andar, câmera, os botões da máquina (os mesmos da linha de baixo da tela, agora numa função só,
    `HudJogo.botoes_maquina`), a pancada (menos no caça) e a pausa.
  - As linhas quebram pela largura maior dos dois aparelhos: trocar do controle para o teclado não mexe nelas.

### 94.2 Os testes

- **O `--teste-inicio`** confere, com a pausa aberta na calma, a linha da fase, o marco 1 e o que falta dele, que
  o "Tudo pronto" só aparece com tudo feito (e aparece, pondo as réguas no pedido e a antena ligada), o mapa dos
  botões com o drone, o tiro e a pausa, e que nenhuma linha passa da coluna em nenhum dos dois aparelhos.
- **A foto `etapa2_pausa`** (no `--foto-etapa2`).


## 95. A E1: o calor e o som contínuo da metralhadora das máquinas (2026-12-06)

O primeiro do bloco E do plano. Junta dois pedidos da §53.4:

- **o calor:** "coloca um marcador de calor nessa arma como temos na rajada do robo, mas com um limite de
  temperatura maior";
- **o som:** "uma arma desse tipo com tiro continuo deveria fazer som continuo tambem".

O game designer viu um terceiro motivo: com 28 de dano por segundo, 70 m de alcance e nenhum limite, o andador
apagava o robô, que é o herói do jogo.

### 95.1 O calor

- **A metralhadora do andador e a do cerco esquentam:** 8 s de fogo seguido, de fria a fervendo. A rajada do robô
  ferve em uns 3 s.
- **Fervendo, ela para:** os canos param de girar e a tela pisca "fervendo: solte para esfriar". Volta a atirar
  quando o calor cai a 20%, uns 2,4 s depois.
- **Esfria sozinha** 0,3 s depois da última bala: de cheia a fria em 3 s.
- **A arma leve do leve não esquenta:** é fraca e de um cano só.
- **Na tela da máquina,** uma barra ao lado dos foguetes (no cerco, dos morteiros). Vai do creme ao laranja e ao
  vermelho.
- **A torre do andador gira mais devagar:** 1,8 rad/s, eram 2,4. É a outra metade da proposta. A do cerco segue em
  1,4 e a do leve em 4,5.
- **Os números** (`Num.METRALHA_CALOR`, `_ESFRIA`, `_VOLTA`, `_PAUSA` e `ANDADOR_TORRE_GIRO`) são para acertar
  jogando.

### 95.2 O som contínuo

- **Três sons novos** em `tools/sons_bloco_e.py`, que usa as ferramentas da `sons_etapa4.py`:
  - **o começo** (`metralha_gira`): o trinco do gatilho, o assobio subindo e o tambor acelerando. Toca quando os
    canos começam a girar.
  - **o miolo,** um laço de 1 s com os tiros na cadência de cada máquina, o giro dos canos e o eco que dá a volta:
    14 por segundo no andador (`metralha_loop`), 7 e mais grave no cerco (`metralha_cerco_loop`), 9 e mais seco no
    leve (`metralha_leve_loop`).
  - **a cauda** (`metralha_cauda`): o último eco e os canos parando. Toca ao soltar o gatilho, ao ferver e ao sair
    da máquina atirando.
- **Fervendo** toca também `metralha_ferve`: o trinco da trava, o chiado e o metal estalando.
- **Cada bala não toca mais o estampido solto** (`metralha_1` a `_3`), que segue nas torres da base.
- **No cerco e no leve,** o começo e a cauda são os mesmos, com o tom mudado.

### 95.3 Os testes

- **O `--teste-andador`** confere, depois dos 4 s de fogo do teste da metralhadora:
  - o calor pelas balas dadas (0,46, esperado 0,46 a 0,50);
  - que com o calor em 95% ela ferve, o laço para e nenhuma bala sai fervendo;
  - que solta ela esfria e volta a atirar (2,3 s de jogo depois de ferver), com o laço tocando;
  - que o laço para ao soltar o gatilho;
  - que a arma leve não esquenta.
- **Mac:** ANDADOR e VEICULOS OK. A torre mais lenta entrou depois dessa rodada e vai na próxima.

### 95.4 Falta

- **Ouvir** o começo, o miolo e a cauda nas três máquinas, e o chiado de fervendo.
- **Jogar** com o limite de 8 s e a torre a 1,8 rad/s.


## 96. A E2 a E7: os estouros, o conserto, a torre, a granada, o drone na calma e a conta do marco 1 (2026-12-06)

O resto do bloco E do plano, depois da E1 (§95). São quase só números: cada um muda a sensação do jogo e é para
conferir jogando.

### 96.1 A E2: os estouros maiores e mais vistos

O pedido da §53.4: "raio das explosões maior na mesma proporção". O game designer viu nas fotos que o estouro aparece
pouco também por contraste e duração.

- **Todos os raios cresceram 1,5 vez:**
  - as armas do robô: a granada (de 7 a 10,5 m), os mísseis (de 4,5 a 6,75), o canhão (de 5 a 7,5) e o morteiro
    (de 9 a 13,5);
  - as máquinas: os foguetes do andador (de 4 a 6), o canhão do cerco (de 3 a 4,5), os morteiros do cerco (de 5 a
    7,5) e o canhão do caça (de 1,8 a 2,7);
  - a base e a tropa: a torre antiaérea (de 1,6 a 2,4), a torre pesada (de 3,5 a 5,25), o antiaéreo da tropa (de
    1,5 a 2,25) e o pesado (de 2,5 a 3,75).
- **O desenho cresce junto,** porque o fogo, a fumaça e o anel saem do raio.
- **E ficou mais visto** (`EfeitosTiro._mais_visto`, em todo estouro):
  - um clarão de dois quadros: uma estrela branca do tamanho do estouro e uma luz que nasce forte (16) e cai a 6
    em 0,035 s, e a zero em 0,4 s;
  - a fumaça escura dura mais: 2,8 s nos estouros das máquinas (era 2,2) e 3 s nos das armas de mão (era 2,8, e
    agora é mais escura);
  - um anel de poeira corre rente ao chão;
  - a câmera do robô treme pela distância e pelo tamanho do estouro, até 0,8.
- **O dano não mudou.** A área maior pega mais insetos por tiro: é para conferir jogando se as armas de estouro
  ficaram fortes demais.

### 96.2 A E3: o conserto não passa de metade do custo

- **Antes,** o conserto custava 0,02 de metal por ponto de vida em qualquer prédio. O muro (4 de metal, 400 de vida)
  saía por 8 consertado do zero, e por 2 desmontado e refeito (desmontar devolve metade).
- **Agora,** consertar a vida inteira custa no máximo metade do custo do prédio (`Num.CONSERTO_TETO`). O muro
  consertado do zero sai por 2.
- **Só o muro mudou.** Nos outros prédios o conserto já ficava abaixo da metade do custo: o portão sai por 6 (o teto
  é 7,5), a torre leve por 6 (o teto é 37,5).
- **Não apliquei** a metade do custo em todos, como o plano dizia ("a vida cheia, 50% do custo"). Nos prédios caros
  o conserto ficaria muito mais caro: a torre leve iria de 6 para 37, o cilindro de 12 para 75.
- **O módulo** não tem custo e segue no preço de antes.
- **O drone, a tropa reparadora e a pergunta depois da horda** usam o mesmo preço (`Predio.metal_por_vida`).
- **A conta da base arredonda uma vez só.** Antes, cada prédio ferido entrava arredondado para cima. Com o muro a
  meio metal por 100 de vida, dez muros pouco mordidos davam "faltam 10" e o drone gastava 1. O drone sempre pagou
  a soma exata; agora a tela soma igual (`Base.custo_predios`).

### 96.3 A E4: a torre com o que só ela tem

- **Por metal,** o atirador da tropa (35 de metal, 2,75 de dano por segundo, anda e não gasta energia) rendia uns
  50% mais que a torre leve (75 de metal, 4 de dano por segundo, 2 de energia).
- **A torre ganhou alcance e dano:** 26 m (eram 22; o atirador vai a 20) e 2 de dano por tiro (era 1,6: o corredor
  agora cai com 4 tiros, eram 5). São 5 de dano por segundo.
- **A horda espera mais longe:** a distância da espera é o alcance da torre mais 8 m (agora 34 m).

### 96.4 A E5: a granada e o míssil matam o corredor

- **A granada fazia 7 e o míssil 7,5,** e o corredor tem 8: os dois o deixavam com 1 de vida. Agora os dois fazem 8.
- **A pistola (1 de dano, 8 apertos por corredor) ficou como está:** os insetos ficaram fortes de propósito na §28.
  É para ele dizer jogando se pesa (o plano sugere 2 ou 3).

### 96.5 A E6: o drone no tempo normal na calma

- **Antes,** o tempo corria a 25% sempre que o drone abria. Na calma, as obras e o relógio andavam 4 vezes mais
  devagar enquanto se construía: a calma de 5 min durava até 20 min de construção.
- **Agora,** na calma o tempo corre normal com o drone aberto. Na sirene e na horda segue a 25%. Se a sirene tocar
  com o drone aberto, o tempo muda na hora.
- **O terminal dos prédios** (antena, cilindro, Forja, fábrica) segue a 25%: o plano não pedia, e ali se lê.
- **A tela do drone diz o ritmo:** "o tempo corre normal" na calma e "a 25%" na sirene e na horda (antes dizia 25%
  sempre).

### 96.6 A E7: a conta do marco 1

- **O marco 1 pede** 200 dados, 3 espécies lidas e 4 relatórios. Os relatórios custam 50, 75, 100 e 125 dados: são
  550 dados até o marco.
- **De onde vêm:**
  - as hordas vencidas dão 10, 13, 16, 19 e 22 (58 nas quatro primeiras, 80 nas cinco);
  - as 3 espécies do estágio 1 dão 15 cada na primeira leitura (45);
  - um ninho derrubado dá 12;
  - os lugares dão o resto: 6 perto (60 a 170 m, 12 a 20 dados cada, uns 96 juntos), 8 no meio (170 a 420 m, 22 a
    40, uns 250) e 10 longe (420 a 745 m, 45 a 70, uns 580).
- **Em 4 ou 5 ciclos** (a meta do plano, 30 a 40 min) a conta fecha com as 4 primeiras hordas, as 3 espécies, os 6
  lugares de perto, os 8 do meio e 2 longe: uns 16 lugares, 3 a 4 por calma.
- **Não mexi nos números:** dá para chegar no tempo pedido, mas pedindo de 3 a 4 lugares por calma junto com a
  base. Se ele achar o marco 1 lento jogando, o mais simples é baixar os 200 dados do marco para 150 (13 ou 14
  lugares).

### 96.7 Os testes

- **O `--teste-etapa2`** ganhou o teto do conserto: o muro do zero custa 2, a torre segue em 6 (o preço por vida) e
  1 de metal dá ao muro metade da vida. O conserto pelo drone agora confere a soma exata: o drone pagou 23 e a tela
  disse 24, com o módulo, a antena, uma torre e um poste feridos (antes a tela dizia 26).
- **O `--teste-jogo`** confere o tempo do drone: 100% na calma, 25% quando a sirene toca com ele aberto, e 100% de
  novo na calma.
- **Mac:** as 11 baterias OK (jogo, etapa2, estágio 3, estágio 4, caça, andador, tropa, posto, veículos, robô e
  início).

### 96.8 Falta

- **Ver os estouros jogando:** o tamanho, o clarão, a fumaça e o tremor. Com a área maior e o mesmo dano, as armas
  de estouro pegam mais insetos por tiro; dizer se ficaram fortes demais.
- **A pistola:** dizer se 8 apertos por corredor pesa (o plano sugere 2 ou 3 de dano).
- **O ritmo até o marco 1** e a torre com 26 m.

## 97. A F1: a lista de pouso, as ordens da nave (2026-12-06)

O primeiro do bloco F do plano (os primeiros minutos). Antes, o ensino era um aviso de 7 s no pouso: "construa antes
da primeira sirene: Create/M abre a visão do drone". O game designer propôs ordens da nave, na ficção, uma de cada
vez no canto da tela e com o botão certo.

### 97.1 As seis ordens

No alto à direita, embaixo da vida do módulo (`OrdensNave`, em `scripts/jogo/ordens_nave.gd`):

1. **Abra a visão do drone** ({drone}: dali se constrói tudo).
2. **Ponha um extrator numa jazida** (a carta Extrator, sobre os cristais azuis).
3. **Ligue um painel solar e um poste** (o painel dá energia; o poste leva a rede).
4. **Erga uma torre e muros** do lado da seta: a tela diz o lado da próxima horda. Valem a torre e 4 muros, ou a
   torre e um portão.
5. **Mande o primeiro relatório** (a antena; perto dela, {agir}).
6. **Estude um lugar** ({scanner} aponta os lugares; perto de um, {agir}).

- **Uma de cada vez:** "ORDENS DA NAVE · 2 de 6", a ordem e, embaixo, o como, com as imagens dos botões do aparelho
  em uso.
- **Cada uma se marca sozinha,** pelo que há no jogo, a cada meio segundo: os prédios prontos, os relatórios
  enviados e os lugares estudados. Fora de ordem também: quem pôs o painel antes do extrator já tem a terceira
  feita.
- **A cumprida fica 2,5 s** com um ✓ verde e um toque curto (o `marcar`, mais agudo), e dá lugar à próxima.
- **A lista some no marco 1,** mesmo pela metade.
- **Depois dela fica o objetivo atual:** "O PRÓXIMO MARCO · 1 de 4" e as réguas (espécies lidas, relatórios
  enviados, dados guardados, e a antena enquanto falta), com ✓ no que já está feito e "tudo pronto: mande o marco
  pela antena" no fim.
- **Na horda o canto some** (a tela é do combate). Na sirene fica.
- **A pausa esconde e mostra** o canto: o botão "Esconder as ordens da nave", entre os Ajustes e a órbita.
  Escondidas, as ordens seguem se marcando.
- **O save leva** as ordens feitas, se o canto está escondido e se o drone já abriu. Um save antigo, sem elas, marca
  na hora as que o jogo já cumpre.
- **O aviso do pouso** agora diz "a nave mandou as ordens: no canto de cima, à direita", sem botão.

### 97.2 Os testes

- **O `--teste-etapa2`** ganhou as ordens, logo depois da sucata:
  - no pouso a ordem é o drone; abrir o drone cumpre a primeira, que fica marcada até dar lugar à segunda;
  - o painel e o poste antes do extrator cumprem a terceira e deixam a segunda pendente;
  - o extrator numa jazida livre cumpre a segunda;
  - a torre sozinha não basta; com o portão, a quarta se cumpre; o como traz o lado da horda;
  - o relatório e o lugar fecham a lista, e o canto passa às réguas do marco 1;
  - o retrato volta igual depois de passar por JSON, e o save leva as ordens;
  - com o marco 1, a lista acaba mesmo pela metade;
  - o botão da pausa esconde e mostra.
- **Mac:** ETAPA2 OK. Rodaram também com as ordens dentro, e OK: jogo, tropa, veículos, robô e início.

### 97.3 Falta

- **Jogar o começo** com as ordens: se elas ajudam ou atrapalham, e se o canto fica bom na vista do robô e na do
  drone.

## 98. A F2 e a F3: as dicas da primeira vez e as espécies que se apresentam (2026-12-06)

Duas do bloco F (os primeiros minutos), juntas porque usam a mesma conta: cada uma sai uma vez por save
(`Dicas`, em `scripts/jogo/dicas.gd`; o save leva as que já saíram).

### 98.1 A F2: as dicas da primeira vez

Uma frase na lista de avisos da esquerda, na primeira vez de cada coisa:

- **o primeiro prédio parado sem energia:** "um prédio parou sem energia" e "a rede sai dos painéis e chega pelos
  postes: mais um painel, ou um poste perto dele";
- **a primeira morte do robô:** "um corpo novo custa 50 de metal" e "guarde esse metal: sem ele, o próximo tombo
  acaba a partida" (junto do aviso de sempre, "corpo destruído");
- **a primeira carcaça:** "as carcaças ficam no chão" e "o digestor as recolhe e faz biomassa; o escâner também lê
  a espécie nelas".

O jogo confere a energia e a carcaça a cada meio segundo, junto das ordens da nave (§97). A quarta do plano, o
couraçado ("atire nas costas"), ficou na F3, que apresenta cada espécie com a resposta dela.

### 98.2 A F3: cada espécie nova se apresenta

- **Na chegada da horda,** cada espécie que vem pela primeira vez aparece no meio da tela, uma de cada vez, por 5 s:
  "ESPÉCIE NOVA", o nome grande e uma linha do que ela faz e da resposta. As dez:
  - corredor: rápido e em bando: qualquer arma o derruba;
  - saltador: pula o muro e gruda no robô: a esquiva o sacode;
  - zumbidor: voa em nuvem e caça quem voa: rajada, arco elétrico, antiaérea;
  - couraçado: a frente é blindada e as costas não: atire nas costas, ou use estouros;
  - cuspidor: para longe e cospe ácido, que corrói blindagem e prédio: mire nele primeiro;
  - rastejador: pequeno e chato, vem em matilha: estouros e o lança-chamas;
  - ferrão: pica com a cauda, de mais longe que os outros;
  - escavador: cava um túnel para dentro da base: o chão estufa antes da saída;
  - vespa-bomba: voa por cima do muro e estoura nos prédios: antiaérea e mísseis;
  - matriz: lenta e dura de frente, solta crias: atire no saco, por trás.
- **A primeira horda vem pelo lado da porta do módulo** (o sul), do ninho mais perto desse lado: o robô sai por ela
  e vê as primeiras espécies chegarem. Li o plano assim ("a primeira horda pelo lado da porta"); as hordas seguintes
  seguem o sorteio e o barulho, como antes. O sorteio roda igual na primeira, para as seguintes não mudarem.
- **A ordem dos muros** (§97) agora diz o lado certo: antes da primeira horda, "do lado da porta do módulo, o sul";
  na sirene, o lado da seta; nas outras calmas, que a sirene escolhe o lado e o barulho puxa a horda. Antes ela
  dizia um lado que a sirene sorteava de novo.

### 98.3 Os testes

- **O `--teste-etapa2`:** com a torre de longe sem o poste, a dica da energia sai uma vez só.
- **O `--teste-jogo`:**
  - a primeira horda sai do ninho mais perto da porta;
  - o corredor e o rastejador se apresentam nela;
  - no fim dos cinco ciclos saíram a dica da morte e a da carcaça, e o saltador e o ferrão se apresentaram;
  - o save leva as dicas.
- **Mac:** ETAPA2 e JOGO OK. Na bateria do jogo a primeira horda veio "pelo sul" (antes, "pelo norte"), e saíram a
  morte, a carcaça e cinco espécies (o corredor, o rastejador, o saltador, o ferrão e o zumbidor).

### 98.4 Falta

- **Jogar o começo** e ver se as dicas e as espécies ajudam sem encher a tela.

## 99. A F4: os botões só do aparelho em uso (2026-12-06)

O plano: "Hoje aparece 'Create/M'. Mostrar só o botão do controle ou só a tecla, pelo último usado."

- **A maior parte já estava feita:** a tela do jogo desenha as imagens dos botões pelo último aparelho usado
  (`Botoes`, que veio do Fagulha), e a vista do drone e o terminal escolhem o texto pelo aparelho. O "Create/M" do aviso do
  pouso saiu na F1 (§97).
- **O que faltava,** nas linhas que não desenham imagens:
  - **`Botoes.texto`:** troca `{acao}` pelo nome do botão no aparelho em uso, sem imagem ("R2" no controle,
    "clique" no teclado; "WASD"; "L1+R1"). A roda de armas, o aviso da troca de arma e a Forja usam: o tiro duplo
    dizia "R2 o braço direito, L2 o esquerdo" também no teclado.
  - **as cartas do drone:** a fábrica ("△ / E perto dela abre a fila") e a máquina ("R / △ troca qual") dizem só o
    botão do aparelho.
  - **os rodapés da órbita e dos ajustes:** "✕ escolhe · ○ volta" ou "Enter escolhe · Esc volta", e o mesmo nos
    ajustes; mudam na hora em que o aparelho muda.
  - **o aparelho no menu e na pausa:** a órbita, os ajustes e a pausa não viam os toques (só a cena do jogo os
    via, e ela para na pausa). Agora os três olham o aparelho também.

### 99.1 Os testes

- **O `--teste-inicio`** confere o `Botoes.texto` nos dois aparelhos (a tecla de uma letra, as juntas com "+", a
  ação sem botão no controle e a desconhecida, que ficam como estão) e o rodapé da órbita mudando com um toque no
  controle e outro no teclado. INICIO OK no Mac.

## 100. A G1: o texto da tela maior e mais forte (2026-12-06)

O plano: "Hoje há textos de 11 a 13 px com transparência. Mínimo de 16 px e opacidade de 80%, com o tamanho da
D1."

- **O piso:** `HudTeste.TEXTO_MIN` (16 px) e `HudTeste.ALFA_MIN` (0,8). A tela do jogo (`HudJogo._texto` e
  `_botoes`) e o terminal (`Terminal._rotulo`, que a tela da Fábrica também usa) sobem sozinhos ao piso o que
  pedir menos. O tamanho da D1 (100%, 125%, 150%) segue multiplicando tudo por cima.
- **A tela do robô:** a distância da mira, o "motor %", a munição embaixo à direita e o canto de depuração em 16; a
  linha de baixo dos avisos do meio em 17. A munição e o motor passaram de 70% a 85% de opacidade.
- **A coluna da esquerda:** o "um corpo novo custa", o digestor e o "voltam na sirene" em 16 e a 80% (eram 13 e
  55%); as linhas andam de 20 em 20 px. Os avisos da esquerda começam embaixo da coluna, onde ela acabar (antes
  começavam num ponto fixo e podiam cobrir a tropa e as obras), com o título em 18 e a linha de baixo em 16.
- **A coluna da direita:** o conserto, as ordens da nave (§97) e as réguas do marco em 16, com mais espaço entre as
  linhas; o como das ordens e os botões das máquinas desenham os botões em 16 com contorno.
- **A visão do drone:** o título em 17, a ajuda em 16, o fantasma do prédio (nome, motivo e conta) em 17 e 16, os
  rótulos "sem energia" e o estoque das jazidas em 16. A caixa da carta ficou mais larga (420 px), com o texto em 16
  e os números quebrando em linhas em vez de encolher. **A fileira das cartas ficou como está:** a G6 refaz o menu
  de construção inteiro, com folha 2D antes.
- **A roda de armas:** o resumo do miolo em 16 (era 13 e cinza-escuro), os nomes da faixa do toque em 16, e a
  linha das guardadas na Forja não desce de 14.
- **Os menus:** os rodapés da órbita e dos ajustes, a linha do Continuar, a versão e a nota da pausa em 16.

### 100.1 Os testes e as fotos

- **O `--teste-inicio`, o `--teste-etapa2`, o `--teste-jogo` e o `--teste-robo`** passaram no Mac.
- **As fotos do `--foto-etapa2`** (a visão do drone com a caixa do poste, o escâner, a roda, a antena, a Forja)
  mostram tudo legível em 1600×900, sem textos se cobrindo.

## 101. A G2: os ícones nos recursos, o que entra por minuto e a energia em barra (2026-12-06)

O plano: "Ícones nos recursos, com o saldo por minuto, e a energia como barra de produção contra consumo."

- **Os ícones** (`Icones.recurso`, cheios, com as cores em `Icones.CORES`): o hexágono azul do metal (o mesmo das
  cartas do drone), a gota verde da biomassa, o disco dos dados, a estrela dourada dos créditos e o raio da
  energia (o mesmo das cartas). As palavras "METAL", "BIOMASSA", "DADOS" e "CRÉDITOS" saíram do alto da esquerda;
  o terminal e as cartas seguem com os nomes.
- **O que entra por minuto** (`Renda`, em `scripts/jogo/renda.gd`): do lado de cada saldo, "+45/min", o que entrou
  no último minuto de jogo. A conta é de entrada, não de saldo: a `Partida` agora conta o que gasta
  (`Partida.gasto`, fora do save), e a renda soma o gasto de volta, assim uma obra paga no mesmo instante em que
  um coletor entrega não apaga a entrega. A conta aparece depois de 10 s de jogo, anda de 2 em 2 s e recomeça na
  volta de um retrato. O metal mostra "+0/min" em laranja quando nada entra; a biomassa e os dados, sem entrada,
  não mostram nada.
- **A energia em barra:** o claro é o que os painéis e geradores dão, o cheio é o que os prédios usam, e o que passa
  da produção sai em vermelho. Do lado, "usa 36 de 66" e, com a rede curta, "tudo a 77%" ou "os prédios param".

### 101.1 Os testes

- **O `--teste-etapa2`:** 30 de metal entregues com 20 gastos no mesmo passo contam 180/min (30 em 10 s); sem
  entrada, a biomassa fica em 0; antes de 10 s e depois de zerar, a conta não aparece.
- **O `--teste-jogo`** passou com a conta ligada nos cinco ciclos; as fotos do `--foto-etapa2` mostram os ícones e
  a barra.

## 102. A G3: o trilho de alertas (2026-12-06)

O plano: "Fixo, com ícone, seta de direção e som próprio por tipo: túnel, muro caindo, coletor atacado, sem
energia, módulo atacado, vespa. O alerta fica enquanto a causa durar. Com o módulo apanhando, a borda da tela pisca
do lado do dano."

- **O trilho** (`Alertas`, em `scripts/jogo/alertas.gd`): na direita, embaixo da vida do módulo e das ordens da nave
  (§97), uma caixa por perigo, do mais urgente ao menos. Cada caixa tem a faixa e o ícone na cor do tipo, o nome, o
  detalhe e, na ponta, a seta para onde ele está, vista da câmera (em frente é para cima). Nos primeiros 2 s a
  caixa pisca. O jogo confere as causas a cada quarto de segundo; a caixa sai quando a causa acaba.
- **Os seis tipos e as causas:**
  - **o módulo apanha:** ele perdeu vida nos últimos 3 s; o detalhe é a vida dele;
  - **túnel:** um túnel que o jogador conhece (o sensor ouviu, ou o monte estufou) e que ainda vai abrir ou ainda
    tem insetos dentro; "abre em 22 s" ou "aberto: 3 ainda dentro";
  - **muro caindo:** um muro ou portão com menos da metade da vida, apanhando; o pior deles;
  - **vespas:** vespas-bomba a até 160 m do módulo; a mais perto e quantas;
  - **coletor atacado:** um coletor mordido nos últimos 4 s (o `perigo` que a bússola já usava);
  - **sem energia:** a rede curta, "tudo a 77%" ou "os prédios param", com "mais painéis"; sem seta.
- **O som de cada tipo** (`tools/sons_bloco_g.py`, sintetizados como os outros, na barra dos alertas da D1): dois
  baques de terra no túnel, a pedra rachando no muro, o bipe de dois tons do coletor descendo, o zumbido da rede
  caindo, três bipes agudos no módulo e a asa subindo com o tique do ferrão na vespa. Toca quando o tipo entra no
  trilho; o mesmo tipo só toca de novo depois de 10 s fora dele (o módulo apanhando a cada segundo não vira
  sirene).
- **A borda do lado do módulo:** com o módulo apanhando, a borda da tela pulsa vermelha do lado em que ele está
  (em cima se está em frente, embaixo se está atrás).
- **A vida lida de um retrato não conta como estrago:** o prédio só marca "apanhou" depois da primeira leitura,
  e o módulo, que fica de um retrato para o outro, recebe a vida do retrato direto.
- **Os avisos da esquerda seguem** para o que acontece uma vez ("muro caiu", "coletor C-3 pego").

### 102.1 Os testes e as fotos

- **O `--teste-etapa2`:** o módulo apanhando entra no trilho e toca uma vez; não toca de novo enquanto fica; sai
  quando ele para de apanhar e não toca de novo logo depois; a rede a 50% entra com "tudo a 50%".
- **O `--teste-jogo`, o `--teste-estagio3`, o `--teste-estagio4` e o `--teste-posto`** passaram com o trilho ligado
  (as hordas com túneis, vespas e muros caindo).
- **A foto `estagio3_10_tela`** mostra o túnel ouvido pelo sensor no trilho, com a seta para trás, à direita.

## 103. A G4: o calor em arco e a munição em marquinhas (2026-12-06)

O plano: "'motor 0%' vira um arco pequeno, e as granadas viram marquinhas."

- **O calor do robô** (`HudTeste._desenhar_calor`): o texto "motor X%" embaixo da mira saiu. O arco em volta da mira
  já existia e agora diz tudo sozinho: frio, ele fica apagado (a sombra a meia força e os tiques das pontas mais
  fracos); quente, ele engrossa de 4 para 6 px depois de 60%. Só o superaquecido ganha texto, "SUPERAQUECIDO" em
  17 px, na cor que pisca.
- **A munição** (`HudTeste._desenhar_arma`): a linha "granadas 2/3 · mísseis 4/6 · morteiros 0/4" virou marquinhas,
  da direita para a esquerda (morteiros, mísseis, granadas), cada grupo com o ícone da arma na frente. Cada marquinha
  é um traço de 4 por 10 px: cheia, a munição que há; vazada, a que falta. Acima de 12, duas fileiras mais baixas.
- **A conta das marquinhas** (`HudTeste.marcas`) é estática: o quadro das máquinas (§104) usa a mesma para os
  foguetes, os morteiros e os mísseis.

### 103.1 As fotos

- **As do `--foto-etapa2`** (`etapa2_morteiro`, `etapa2_arco`): as marquinhas embaixo à direita, ao lado do nome da
  arma, e o arco frio em volta da mira, sem texto.

## 104. A G5: o quadro da máquina pilotada (2026-12-06)

O plano: "Um quadro por máquina: a vida, a arma de cada gatilho com a recarga, os foguetes e morteiros em marcas, o
'ancorado' do cerco em destaque e a barra de calor da E1."

- **O quadro** (`HudJogo._andador`): embaixo à esquerda, 400 px de largura, no lugar das linhas soltas de antes.
  Em cima, o nome da máquina e "800 de 800", com a barra da vida. Embaixo, uma linha por gatilho: o botão (do
  teclado ou do controle, `Botoes`), a arma e, na ponta, o estado dela.
- **O estado de cada arma** (`_linhas_maquina`):
  - **a metralhadora** (andador e cerco): a barra do calor da E1 (§95), do creme ao vermelho; "quente" depois de
    70% e "fervendo: solte", piscando;
  - **o canhão do cerco:** a barra da espera enchendo e "pronto";
  - **os foguetes do andador, os mísseis do caça e os morteiros do cerco:** em marquinhas (§103). Recarregando, as
    marquinhas enchem com a recarga e a linha diz "recarregando";
  - **os morteiros soltos:** marquinhas apagadas e "só ancorado";
  - **o canhão do caça:** a barra do calor, com "cruze para esfriar" e "fervendo: desça e esfrie";
  - **o leve:** a arma do teto ("gira 360°") e a potência máxima em barra, "no máximo" quando está;
  - **a pancada** (§67), em todas: a barra enchendo até a próxima e "pronta".
- **A altura do caça** entra no quadro ("7 m", e "· cruzeiro" quando está).
- **A faixa do cerco:** ancorado, uma faixa laranja cheia, "ANCORADO · os morteiros saem"; ancorando, piscando;
  solto, o contorno com o botão de ancorar.
- **Embaixo do quadro, só os botões de andar e sair** (`botoes_andar`): no caça, sobe, desce, cruzeiro e pousa; no
  cerco, ancorar ou desancorar.
- **A pausa** segue com a lista de botões de cada máquina (`botoes_maquina`, §94).

### 104.1 Os testes e as fotos

- **O `--teste-andador`, o `--teste-robo` e o `--teste-veiculos`** passaram com o quadro.
- **As fotos** `pilotado_2_metralha` (andador: metralhadora, foguetes, pancada), `cerco_4_canhao` (cerco solto:
  morteiros "só ancorado" e a faixa de ancorar) e `veiculos_3_caca_atirando` (caça: canhão, mísseis, altura).

## 105. A G7: a tela da antena no molde da Fábrica (2026-12-06)

O plano: "Hoje é uma lista de texto corrida. Em cima, as três réguas do marco e o relógio da transmissão. Embaixo,
os projetos em cartas com miniatura, custo e o que abrem, em 4 colunas por tema."

- **A tela** (`TelaAntena`, em `scripts/jogo/tela_antena.gd`), dentro do terminal da antena, que ficou mais largo
  (940 px em vez de 720) para as quatro colunas.
- **Em cima, o próximo marco** ("O PRÓXIMO MARCO · 1 de 3"): as três réguas em barras de gomos, como as da Fábrica
  (espécies lidas, relatórios enviados, dados guardados), cada uma com "2 de 4"; a linha da antena ligada (ou
  desligada, em vermelho); e o relógio da transmissão em curso ("TRANSMITINDO O RELATÓRIO 3", a barra laranja e
  "41% · faltam 12 s"). Com todos os marcos enviados, o quadro diz isso.
- **Os envios** (o relatório e o marco) seguem como botões, lado a lado, embaixo do quadro.
- **Os projetos em cartas,** em quatro colunas: PRÉDIOS, O ROBÔ, ARMAS e TROPA E MÁQUINAS. Cada carta tem a
  miniatura (a foto do prédio, do soldado ou da máquina, das mesmas `Miniaturas` do drone; sem foto, o ícone da
  peça ou da arma), o nome e "1 crédito". Sem crédito, a carta fica acinzentada. O que o projeto abre sai na
  linha de explicação embaixo, com o foco. Os já abertos ficam na coluna, apagados, com "✓ aberto". Os que
  ainda não apareceram (a fila das máquinas) não entram.
- **As cartas são botões do terminal:** as setas, o mouse e o ✕ funcionam como antes, e os testes acham "Abrir:
  <nome>" do mesmo jeito.

### 105.1 Os testes e as fotos

- **O `--teste-etapa2`** passou: os relatórios, os marcos e os projetos abertos pela tela nova.
- **A foto `etapa2_antena`:** o marco 1 com as réguas, o relatório 3 transmitindo e as quatro colunas. Na primeira
  foto os nomes de duas linhas ("Gerador geotérmico", "Morteiro de ombro") cortavam o custo: a carta passou de 58
  para 68 px.

## 106. A G9: os feixes azuis dos lugares só de perto ou com o escâner (2026-12-06)

O plano: "A §35 já pedia que o brilho só aparecesse de perto. Nas fotos, vários feixes ainda enchem o céu. O feixe
fica só perto ou depois do escâner, mais fino e apagando com a distância."

- **O feixe de longe** (`LugaresVisual.acender`): inteiro até 120 m do robô, enfraquecendo até 35% em 300 m e
  apagado em 330 m (`FEIXE_LONGE`, `FEIXE_FRACO`). A faixa que some bem de perto (§51) segue igual. Antes, todos os
  lugares não lidos acendiam do mapa inteiro.
- **O escâner acende de novo:** a onda que chega num lugar acende o feixe dele por 20 s de qualquer distância
  (`Planeta.realcar`, `realcado`, `LugaresVisual.REALCE`), para o jogador ver para onde ir. A bússola segue
  mostrando os lugares como antes (200 m, ou todos com os sensores 2).
- **Mais fino:** 0,9 m de perto (era 1,4) e no mínimo uns 3 px de longe (eram 5) (`farol_lugar.gdshader`).

### 106.1 Os testes

- **O `--teste-etapa2`:** a 80 m o feixe aceso, a 400 m apagado, a 400 m com o escâner aceso, o do lugar lido
  apagado; o realce vale e acaba. O teste da volta ao ponto da calma passou a conferir o lugar não lido (antes
  conferia o feixe aceso, que de longe agora apaga).

## 107. A G10: a faixa do título do drone e o inseto colado na câmera (2026-12-06)

O plano: dois miúdos de tela vistos nas fotos: as barras de vida dos prédios cruzavam o título e as dicas da visão
do drone, e um inseto colado na câmera tapava a tela.

- **A faixa:** atrás do título "VISÃO DO DRONE" e das linhas de dicas, uma faixa escura (60%) com um fio azul
  embaixo, da altura das linhas e da largura do texto mais largo (`vista_drone.gd`). Na primeira foto ela ia de
  margem a margem e cobria o fim da coluna da esquerda ("usa 36 de 66", "na impressora").
- **O inseto colado:** no `inseto_corpo.gdshader`, cada peça a menos de 1,5 m da câmera encolhe até sumir a 0,7 m
  (no vértice, pelo centro da peça; sem `discard` no fragmento, que pesaria em todos os insetos). As asas
  (`inseto_asa.gdshader`) apagam entre 1,6 e 0,6 m.

### 107.1 Os testes e as fotos

- **O `--foto-etapa2`** (`etapa2_drone`): o título e as dicas sobre a faixa.
- **O `--teste-jogo`** passou com os shaders novos.

## 108. A G8: o mapa do planeta (2026-12-06)

O plano: "Um mapa do planeta, aberto de dentro do drone. Só o que o robô já viu: as jazidas com o teor, os ninhos,
os lugares, o posto e o lado das últimas hordas. Dá para marcar um ponto, que aparece na bússola."

- **O que o robô viu** (`MapaPlaneta`, em `scripts/jogo/mapa_planeta.gd`): uma grade de 64 por 64 células de 32 m
  (os 2 km do mundo). A cada meio segundo o jogo marca as células a até 150 m do robô, ou da máquina que ele pilota
  (`Jogo._ver_mapa`). Guarda também as três últimas hordas (o ângulo de onde vieram, `Partida.lado`) e a marca do
  jogador. Vai no retrato da calma e no save (a grade comprimida em base64, uns poucos KB).
- **A tela** (`TelaMapa`, em `scripts/jogo/tela_mapa.gd`), por cima da visão do drone: **K** no teclado, **R3** no
  controle. O título da visão do drone diz isso.
  - o planeta em círculo, com a serra e o anel do território; o que o robô não viu fica sob a névoa escura;
  - o norte em cima, como na bússola;
  - as jazidas com o ícone do metal e o teor ("×1,8") quando rendem mais; as vazias apagadas;
  - os lugares de pesquisa (os estudados apagados), os ninhos (os destruídos com um X), os postos avançados e o
    módulo;
  - as três últimas hordas como setas na borda, a mais nova mais forte, com "última horda";
  - o robô como uma seta para onde a câmera dele olha;
  - o cursor (o mouse, ou o analógico) com a distância até o robô e o que está embaixo ("jazida: 4.200 de metal ·
    rende ×1,8", "um ninho", "não visto");
  - a legenda à direita e os botões embaixo.
- **A marca:** o clique (ou ✕) marca o ponto do cursor; o botão direito (ou □) tira. A bússola mostra a marca como
  um pino amarelo com a distância, ou a seta na ponta quando ela está fora dos 120°. Chegando a 10 m dela, a marca
  sai sozinha, com o aviso "chegou à marca".
- **Os botões com o mapa aberto:** K, Esc, ○ ou R3 voltam à visão do drone; M (ou Create) volta direto ao robô. A
  visão do drone fica parada embaixo e as cartas somem.

### 108.1 Os testes e as fotos

- **O `--teste-etapa2`:** o mapa vê 150 m e não 400 m; guarda só as 3 últimas hordas; o retrato volta igual (a
  grade, a marca e as hordas); o jogo pôs o lugar do robô no mapa; a tela abre pelo drone e marca o ponto do
  cursor; fechar o drone fecha o mapa; a marca sai com o robô em cima.
- **A foto `etapa2_mapa`:** um passeio em espiral, três hordas e a marca, com o cursor numa jazida. As fotos
  seguintes do `--foto-etapa2` mostram o pino da marca na bússola.

## 109. A H1: a cor dos insetos na partida (2026-12-06)

O plano: "Nas folhas do Blender eles têm placas ocre e detalhe. No jogo, a horda é uma massa preta. Palpite: o
shader converte a cor para linear uma segunda vez. Testar uma peça com e sem a conversão, lado a lado. Depois, um
piso de cor e uma luz de contorno na cor da espécie, que cresce com a distância."

- **O palpite estava certo.** O `tools/insetos.py` grava a cor de cada canto elevada a 2,2 (linear), o glTF guarda
  linear e o importador do Godot não converte. Conferido nos dois lados: o `COLOR_0` do `corredor.glb` (a média do
  abdome 0,129 / 0,068 / 0,027) e a malha importada no Godot (0,127 / 0,065 / 0,025, só arredondada a 8 bits) são
  iguais. O `inseto_corpo.gdshader` dizia "a cor dos vértices chega em sRGB" e convertia de novo para linear: o ocre
  (0,18 linear) virava 0,03, quase preto.
- **O conserto:** o shader usa a cor como chega. Mais nada muda (o tom de cada bicho, a elite, o clearcoat).
- **O piso de cor:** nenhuma parte da casca fica abaixo de 0,028 / 0,018 / 0,011 (linear), nem a junta mais funda.
- **A luz de contorno:** de 18 a 70 m da câmera o `RIM` sobe de 0,25 para 0,65 e puxa mais para a cor da casca
  (`RIM_TINT` de 0,6 para 0,9). De cima, longe, o bicho se separa do chão.
- **Os outros shaders com cor de vértice** (`chapa`, `ninho`, `rocha_jazida`, o chão da descida) recebem cor em
  sRGB (feita no GDScript, ou exportada sem o 2,2) e seguem convertendo; só os insetos tinham a conta dobrada.

### 109.1 As fotos, antes e depois

- **`cerco_6_ancorado`** (os corredores em volta do cerco, de perto): antes (`h1_antes_cerco_6_ancorado.png`) uma
  massa marrom-escura quase preta; depois, as pernas com o degradê do marrom ao escuro, as placas ocre do dorso e
  os espinhos claros, como na folha `insetos_folha.png`.
- **As do `--foto-estagio3`:** a matriz com as pernas marrons, a cabeça ocre e o saco aceso, como na folha; o
  voador ao longe se separa do céu pelo contorno. Na `jogo_horda` a horda ainda não estava no quadro.

## 110. A H2: a resposta de acerto (2026-12-06)

O plano: "Faísca na cor do sangue da espécie e um tranco curto no corpo, pelo dano. Na frente do couraçado, faísca
de metal e ricochete, para ensinar a atirar nas costas."

- **O tranco pelo dano** (C++, `Enxame::ferir`): o golpe guardado em cada inseto deixa de ser sempre 1. Vale
  0,5 + 2 × dano ÷ vida da espécie (vezes a vida da elite), de 0,5 a 1, e cai 4 por segundo como antes. Um tiro de
  pistola balança bem um corredor e quase nada um couraçado; um tiro de canhão balança todos.
- **O corpo recebe o tranco** (`enxame_corpo.cpp`): empina para trás (0,3 rad × golpe), recua um palmo
  (0,14 × tamanho × golpe) e treme de lado (0,12 rad × golpe, a 70 rad/s). O corpo não acende (o lampejo
  laranja saiu a pedido na §53); o acerto se vê pelo tranco e pela faísca.
- **A faísca da carne** (`visceral.gd`): antes da gosma, um clarão curto (0,09 s) e quatro faíscas, na cor do
  sangue da espécie, clareada. De longe o acerto se lê pelo brilho, mesmo quando a gota não aparece.
- **A couraça** (a frente do couraçado): o impacto de metal cresce (0,35 → 0,45), oito faíscas branco-azuladas
  saltam para trás e para cima, e um risco claro de 3 a 5 m sai para cima e para um lado: a bala indo embora.
  Nenhuma gosma, como antes.
- **O som do ricochete** (`tools/sons_bloco_h.py`, três variações `ricochete_1` a `_3`): o tique seco do metal,
  três parciais que não casam (metal, não sino) e o assobio curto descendo. Toca no lugar da carne quando a bala
  bate na couraça, no máximo um a cada 70 ms e três juntos (`Som.LIMITE`).
- **A versão do C++** sobe para 2026120605. A `.so` do Linux precisa ser refeita no PC antes da build.

### 110.1 Os testes

- `tools/teste_enxame.gd` (com a carapaça do couraçado) dá ENXAME OK; `--teste-estagio3` dá ESTAGIO3 OK; `--teste-jogo` dá JOGO OK (5 ciclos, 403 acertos na carne
  e 146 mortes contados).

## 111. A H7: a poeira em cartões de fumaça (2026-12-06)

O plano: "A poeira em cachos de bolas vira cartões de fumaça suave." (avaliação 4.3)

- **O vapor da base** (`Base.vapor`, usado pela fumaça do extrator, pela poeira da broca, pelo vapor do
  geotérmico e das fissuras, pela fumaça da forja e pela poeira dos coletores): cada partícula era uma esfera de
  8 lados, e de perto o vapor virava um cacho de bolas. Agora é um cartão (`Base.cartao_fumaca`): a imagem
  `smoke_07` da Kenney num quadro que encara a câmera, girado ao acaso (0 a 360°) e girando devagar (até 25°/s),
  com a mesma curva de tamanho e a mesma cor.
- **A luz da cena continua** (o sombreado por vértice da §34): o cartão escurece no lado da sombra e não brilha
  sozinho contra o chão escuro do planeta de chuva.
- **A borda da imagem é transparente:** o alfa sobe 1,7 vezes (até 1) para o cartão cobrir o que a esfera cobria.
- **A poeira do túnel** (`tuneis.gd`): a bolinha sem luz virou o mesmo cartão, na cor da terra (0,52 / 0,45 /
  0,36), com a luz da cena.

### 111.1 As fotos

- **`etapa2_forja`** (a chaminé da forja atrás da tela): antes (`h7_antes_etapa2_forja.png`) a fumaça eram bolas
  facetadas cinza, uma sobre a outra; depois, um fio de fumaça macia, mais escuro no meio, que se desfaz no céu.
  O `--foto-etapa2` sai sem erro de script.

## 112. A H3: as mortes animadas (2026-12-06)

O plano: "Insetos: tombam (o que voa cai rodando), se debatem, encolhem as patas, e só então viram carcaça. A
ideia do game designer: três mortes pelo peso da arma (tombo, arremesso pela explosão e queima), no C++, com as
patas que já se mexem. O robô e a tropa: o tranco do golpe, os joelhos cedendo, as faíscas e a luz dos olhos
apagando."

Antes, o bicho sumia e a carcaça (a peça com as patas encolhidas) aparecia parada no chão, no mesmo quadro. Agora a
carcaça nasce de onde o bicho estava e cai (C++, `Enxame::nascer_queda` e `Enxame::cair`):

- **O tombo** (o tiro do robô, das torres e da tropa, o arco, tudo que não fere em área): a carcaça sai com 60%
  do embalo do bicho e um pulinho (1,8 m/s), gira de lado (5 a 8 rad/s) e cai. O que voava cai da altura em que estava, rodando também no
  rumo (6 a 10 rad/s), e quica uma vez baixo ao bater no chão.
- **O arremesso** (as explosões do robô, das torres, da tropa e das máquinas, e a pancada das máquinas): a
  carcaça voa para longe do centro, mais forte perto dele e nos pequenos (até 8 m/s para o lado e 2,5 + 0,7 × isso
  para cima), rodando mais rápido. Uma granada joga um corredor uns 3 m; o couraçado, pesado, quase não sai do lugar.
- **A queima** (o lança-chamas do robô e o da tropa: o `cone` ganhou o parâmetro `fogo`): tomba como no tiro e a
  carcaça fica de carvão, com brasas em pontos que pulsam e apagam em 6 s (o shader, pelo dado livre da peça).
- **O debater:** ao pousar, a carcaça volta à pose do chão em 0,2 s pela menor volta e treme de lado e para a
  frente por 1,2 s, cada vez menos. As patas encolhidas são as da peça da carcaça, que já existia.
- **A carcaça no ar** conta para quem procura (`carcaca_perto` dá a altura do voo); o digestor e o escâner a acham
  onde ela pousou, porque `x` e `z` andam com o voo.
- **A versão do C++** sobe para 2026120606.

### 112.1 Os testes e as fotos

- **`tools/teste_enxame.gd`, parte nova "mortes":** a carcaça da explosão sobe (0,57 m depois de 0,15 s) e pousa
  3,2 m para fora do centro, no chão; a do tiro tomba a 0,2 m de onde o bicho estava; a do fogo fica no chão. A
  parte "carcaças" conta agora num raio de 16 m (antes 10), porque a explosão as espalha. ENXAME OK.
- **`--teste-estagio3`, `--teste-jogo`, `--teste-tropa` (o lança-chamas da tropa) e `--teste-robo`** (o do robô)
  passam.
- **As brasas:** a primeira versão sorteava cada cubo de 14 cm e saiu um xadrez de quadrados laranja. Agora é um
  ruído suave em duas escalas, preso à malha da carcaça, e só o alto dele acende: veios irregulares no carvão.
- **`--foto-estagio3`** ganhou duas fotos: `estagio3_10_mortes_voando` (doze corredores mortos de uma vez, metade
  pelo fogo e metade por uma explosão; as queimadas já de carvão com as brasas, as outras ainda no ar) e
  `estagio3_11_mortes_chao` (1,5 s depois: as queimadas juntas, as da explosão espalhadas uns metros adiante).

**O robô e a tropa ficam para depois da H9.** Os dois modelos vão mudar na folha 2D da H9 (decisão dele); animar a
queda dos modelos de hoje seria trabalho jogado fora. O mesmo vale para a H4 (a arma saindo do antebraço da tropa)
e a H8 (o robô sentado dentro da máquina).

## 113. A H6: o monte do túnel (2026-12-06)

O plano: "O chão rachando em raios, a terra pulsando cada vez mais rápido, jatos de poeira e a vibração do controle
crescendo. O anel vermelho fica só na visão do drone." (avaliação 3.5)

O monte já estufava, tremia e acendia as frestas (doc §75). Agora (`tuneis.gd`):

- **O chão racha em raios:** sete rachaduras saem do pé do monte (de 2,6 a 4,4 m), seguindo a ladeira do chão. Cada
  uma tem três trechos que quebram de leve para os lados e afinam na ponta (13, 8,5 e 5 cm), e um galho fino no
  primeiro joelho. Nascem na metade do aviso e crescem até a hora de abrir, no mesmo material aceso das frestas.
  Depois que o túnel abre, ficam no comprimento todo.
- **A terra pulsa como um coração:** de 1,1 batida por segundo no começo do aviso a 5,5 na hora de abrir (cresce
  com o quadrado do tempo, então acelera no fim). A cada batida o monte estufa (até 9%) e as rachaduras acendem.
- **Jatos de poeira:** da metade do aviso em diante, cada batida solta um jato de poeira da ponta de uma
  rachadura ao acaso (cinco cartões de fumaça subindo de 2 a 4,5 m/s).
- **O controle vibra a cada batida** (`Vibra.baque`), com o robô a menos de 35 m: mais forte perto e perto da
  hora, curto (0,12 s), o motor pesado mais que o leve. Quieto abaixo de 5% (e quando a vibração está desligada
  nos ajustes).
- **O anel vermelho só no drone:** o anel do sensor no chão some da visão do robô. O feixe e a contagem seguem
  (é por eles que o robô acha o monte); o anel volta na visão do drone, onde é mapa.

### 113.1 O teste e as fotos

- `--teste-estagio3` dá ESTAGIO3 OK (o túnel com e sem o sensor, a saída dos escavadores).
- **`estagio3_3_monte`** (o monte a 2 s de abrir, da vista do robô): antes (`h6_antes_estagio3_3_monte.png`) um
  anel vermelho largo no chão em volta do monte; depois, sem o anel, as sete rachaduras com os galhos acesas no
  chão e os jatos de poeira saindo delas. A primeira versão tinha os raios retos e da mesma largura, como riscos
  pintados; a segunda quebra e afina cada um.

## 114. A H5: os postos de guarda da tropa pelo drone (2026-12-06)

O plano: "Na visão do drone, escolher um ou vários soldados e marcar no chão onde cada um fica de guarda." (pedido
da §53.4)

- **Escolher:** na carta Tropa, o cursor perto de um robô da tropa (1,6 m mais 2,5% da altura do drone) acende um
  anel branco fino nele e a linha do cursor diz "escolher este robô" (ou "tirar da escolha"). O clique (✕) põe ou
  tira o robô da escolha; cada escolhido ganha um anel amarelo.
- **Marcar o posto:** com robôs escolhidos, o clique no chão diz "posto de guarda dele" (ou "dos N") e manda os
  escolhidos para lá: um só fica no ponto; vários, numa roda pequena em volta dele (1,4 m mais 0,3 m por robô),
  cada um com o lugar mais perto de si. A escolha se desfaz.
- **De guarda:** o robô fica no posto (`Soldado.guarda`), fora da roda da ordem da tropa, e luta com o que chegar
  perto dali (a coleira conta do posto dele). Os outros seguem a ordem da tropa como antes. Na vista do drone, um
  escudo amarelo marca cada posto, com a linha amarela do robô até ele; o painel da carta diz "N de guarda".
- **Soltar:** com robôs escolhidos, X (□) solta a guarda deles, que voltam para a ordem da tropa. O botão direito
  (○) desfaz a escolha. As dicas de cima mudam enquanto há escolha.
- **Uma ordem nova da tropa toda** (clique no chão ou num prédio sem escolha, R segue, V volta à base, marcar com a
  tropa perto) vale para todos e solta os postos. A ordem que o jogo dá sozinho (o prédio defendido caiu, a
  tropa segura o lugar) não solta.
- **O save** guarda o posto de cada robô de guarda.

### 114.1 O teste e a foto

`--teste-tropa` dá TROPA OK. Na parte das ordens: com a tropa defendendo a torre, o drone acha cada um de dois robôs sob o
cursor, o clique escolhe os dois, o clique no chão a 12 m põe os dois de guarda sem mudar a ordem da tropa, os dois
chegam aos postos e os outros ficam na torre; o retrato e a volta guardam os dois postos; escolher um e apertar X
solta a guarda dele; a ordem de voltar à base solta o resto.

A foto `tropa_14_guarda_drone` (no fim do `--foto-tropa`): na vista do drone, dois robôs andando para o escudo
amarelo do posto, com as linhas amarelas; um escolhido com o anel amarelo; o cursor em cima de outro, com o anel
branco e "escolher este robô"; as dicas de cima da escolha; o painel da carta com "2 de guarda".

## 115. A I1: o som de cada planeta (2026-12-06)

O plano: "Um som contínuo por bioma (vento seco, chuva e água, gelo estalando, floresta viva), mais forte longe da
base, e de 4 a 6 sons soltos em lugares ao acaso. Antes da horda, o ambiente se cala: o silêncio vira aviso."
(pedido da §53.4 e avaliação 8.2)

- **Os sons** (`tools/sons_bloco_i.py`, sintetizados como os outros):
  - **deserto:** o vento seco em rajadas, com o passa-banda subindo na rajada forte e a areia chiando rente ao
    chão; soltos: pedras rolando numa encosta e um uivo de vento passando por uma fenda;
  - **alagado:** a chuva na água (um chiado denso e centenas de gotas com o tom caindo) e a água correndo baixo;
    soltos: bolhas subindo do lodo e uma gota grande numa poça funda, com eco;
  - **gelo:** um sopro fino e alto com dois assobios que vêm e vão; soltos: o gelo rachando (o estalo e o tom
    descendo pela placa) e o gelo rangendo;
  - **floresta:** um coro de dois insetos pulsando, as folhas mexendo e chamados distantes; soltos: um bicho
    chamando em três notas e um galho estalando com as folhas caindo.
  - Os laços têm 10 s e fecham sem emenda; os ritmos (rajadas, pulsos) são múltiplos inteiros do laço.
- **O laço** (`Ambiente`, novo nó do jogo): toca o do bioma do planeta (a poeira dos testes toca o deserto), no
  barramento do ambiente (a barra "Ambiente" dos ajustes da D1). Na base fica a -24 dB (as máquinas e as torres
  cobrem); a 160 m dela ou mais, a -12 dB. Conta de quem ouve: a máquina pilotada ou o robô.
- **O silêncio antes da horda:** quando a sirene toca, o laço cai a -50 dB em 5 s e fica calado na horda; volta
  em 14 s na calma seguinte (e no começo da partida, em vez de entrar de uma vez).
- **Os soltos:** cinco lugares sorteados pela semente do planeta, um por fatia do círculo, de 60 a 420 m da base
  (o primeiro a menos de 140 m, para o robô ouvir logo). A cada 6 a 16 s, um lugar a menos de 150 m de quem ouve
  toca um dos dois soltos do bioma, posicionado (cheio até 30 m). Calados no aviso e na horda.

### 115.1 O teste

`--teste-jogo` olha o volume do laço a cada quadro dos cinco ciclos e confere que o `Ambiente` montou os cinco
lugares, que na calma o laço chega a -24 dB (o robô fica na base), que na horda, passados 8 s, está calado
(-50 dB), e que algum solto tocou: "som do planeta (deserto): até -24 dB na calma, -50 na horda, 14 sons soltos".
JOGO OK. Os sons só ele pode julgar de ouvido: ficam na lista do que jogar.

## 116. A I2: um som de aviso por espécie perigosa (2026-12-06)

O plano: "O gorgolejo antes do cuspe, o assobio descendo no mergulho da vespa, o ronco grave do escavador e o passo
pesado da matriz. Hoje há 2 gritos e 4 mortes para 10 espécies." (avaliação 8.3)

- **O gorgolejo do cuspidor** (C++): antes, o cuspidor no alcance cuspia na hora em que a espera acabava. Agora,
  quando a espera acaba, ele primeiro arma: marca o aviso e espera mais 0,6 s; só então cospe (na presa ou no
  muro). O intervalo entre cuspes é o mesmo (o 0,6 s sai da espera seguinte). O som (`cuspidor_gorgolejo`):
  bolhas subindo de tom, um ronco molhado por baixo e o estalo da boca abrindo no fim. Ouvido o gorgolejo, dá
  tempo de esquivar.
- **O assobio do mergulho** (C++): a vespa marca o aviso no quadro em que começa a mergulhar (a 16 m do alvo).
  O som (`vespa_mergulho_1` e `_2`, de 1,3 a 1,6 s): um assobio que desce de tom e o zumbido das asas crescendo
  até o estouro.
- **Como o aviso sai do C++:** o movimento roda em threads, que não podem mexer na fila de eventos. Cada inseto
  marca o aviso numa vaga só dele (`aviso_`); depois das threads, o passo junta os avisos em eventos (4 o cuspe,
  5 o mergulho), que o `EnxameNo` toca no lugar. A versão do C++ sobe para 2026120607.
- **O ronco do escavador** (`tuneis.gd`): um laço grave (`escavador_ronco_loop`, 2 s: o ronco que pulsa, o raspar
  das garras e as pedras partindo) no monte, desde que os escavadores entram na terra. Cresce de -16 para -2 dB e
  sobe de tom até a hora de abrir; some quando o túnel abre.
- **O passo da matriz** (`SonsJogo`): a cada 0,75 s, um baque (`matriz_passo_1` a `_3`: a pancada grave da pata,
  o estalo da quitina e a terra esfarelando) em cada uma das duas matrizes mais perto de quem ouve, a até 90 m.
  Só procura quando há matriz viva.
- **Os sons** estão em `tools/sons_bloco_i.py`, com os do ambiente. O `Som.LIMITE` segura quantos tocam juntos
  (4 gorgolejos, 3 mergulhos, 4 passos).

### 116.1 O teste

`--teste-enxame` segue com ENXAME OK. `--teste-etapa2` confere que o cuspidor gorgolejou antes de o ácido acertar o
robô ("4 gorgolejos antes dos cuspes"); `--teste-estagio3`, que as vespas avisaram o mergulho (3 assobios) e que o
passo da matriz soou. ETAPA2 OK e ESTAGIO3 OK. O som de cada um só ele pode julgar de ouvido: fica na lista do que
jogar. A `.so` do Linux precisa ser refeita no PC para a versão 2026120607 (na build do fim).

## 117. A I3: os sons da interface e dos marcos (2026-12-06)

O plano: "O clique, a carta negada, a vinheta do marco e do estágio, e o alarme de prédio caído (no máximo um a cada
3 s)." (avaliação 8.4)

- **`Som.ui`**: um toque sem lugar no mundo, que toca também com o jogo em pausa e se solta no fim.
- **O clique** (`ui_clique`: um tique seco e claro com um corpo curto): quando o terminal faz o que se pediu
  (forjar, montar, abrir projeto, pôr na fila), nos botões da pausa e ao trocar de carta no drone (baixo, -14 dB,
  porque a troca é frequente).
- **A carta negada** (`ui_negado`: dois zumbidos graves e ásperos, o segundo mais baixo): quando o terminal não
  faz (falta metal, falta pesquisa) e quando o drone não pode pôr o prédio ali. Antes, o terminal tocava o som de
  arma sem munição.
- **As vinhetas**, no barramento da música:
  - `vinheta_relatorio`: o relatório chegou à nave (um crédito). Três notas de sino subindo e um acorde aberto,
    2,6 s.
  - `vinheta_estagio`: o marco foi e o planeta subiu de estágio. Quatro notas graves com tambores e um acorde menor
    que fica, 4,2 s. Toca junto do aviso grande "ESTÁGIO N".
- **O alarme de prédio caído** (`alarme_predio`: uma buzina de dois tons, curta, que não se confunde com a sirene
  da horda), no barramento dos alertas: a cada prédio destruído, no máximo um a cada 3 s, para uma fileira de muro
  caindo não virar uma sirene. O trilho de alertas da G3 segue com os sons dele (o prédio apanhando).

### 117.1 O teste

`--teste-etapa2` confere que a vinheta do relatório tocou a cada um dos quatro relatórios e a do estágio no marco;
`--teste-caca` confere que, com o posto e o extrator derrubados pelos caçadores, o alarme tocou, e não mais vezes que
os prédios caídos ("tocou 1 vez para 2 caídos": os dois caíram a menos de 3 s um do outro). `--teste-jogo` faz a
mesma conta quando algum prédio cai nos cinco ciclos. ETAPA2 OK, CACA OK e JOGO OK.

## 118. A I4: a música em camadas (2026-12-06)

O plano: "A base da calma, a percussão que entra nos 45 s do aviso, uma camada pelo número de insetos perto e um
acorde de alívio no rescaldo. Hoje são duas músicas." (avaliação 8.1)

- **As camadas** (`tools/sons_bloco_i.py`, a 120 bpm como a horda, para encaixar no tempo):
  - `musica_aviso` (64 s, do tamanho da calma): um bumbo largo e um tambor grave no tempo 1, o tambor no "e" do 2 e
    no 3, um rufo que sobe e um chiado crescendo no último compasso de cada frase (a calma troca de acorde a cada 4
    compassos), o tique em semicolcheias e um pulso grave em colcheias na nota de baixo do acorde da calma.
  - `musica_horda_mais` (32 s, do tamanho da horda): cordas em trêmolo nos acordes da horda (ré menor, si bemol, mi
    bemol, dó), o bumbo no contratempo, tambores agudos rufando no fim de cada compasso e um prato a cada quatro.
  - `musica_alivio` (9 s): um acorde de ré maior aberto (a terça maior que a calma em ré menor não tem), os sinos
    subindo pelas notas dele e um grave que respira.
- **Juntas, amostra a amostra:** a calma e a percussão tocam num `AudioStreamSynchronized`; a horda e a camada dela
  em outro. O jogo só mexe no volume de cada camada.
- **Na calma**, só a calma. **No aviso**, quando a sirene toca, a percussão entra em 4 s a 30% (-10 dB) e cresce
  até inteira no fim dos 45 s; a calma baixa um pouco por baixo dela (até -3,7 dB).
- **Na horda**, a música da horda entra em 4 s, do começo dela, mas na mesma fase do compasso em que a calma estava
  (a troca não tropeça no tempo). A camada sobe com os insetos a até 60 m de quem ouve (o robô ou a máquina
  pilotada): de muda sem nenhum a inteira com 70 ou mais, numa curva que sobe depressa nos primeiros (o
  logaritmo), em 2,5 s.
- **Quando a horda acaba**, o acorde de alívio toca, e a calma volta do começo em 10 s por baixo dele. Se a partida
  acaba na horda, volta a calma, sem o alívio.

### 118.1 O teste

`--teste-jogo` segue os níveis das camadas nos cinco ciclos: "a percussão do aviso chegou a 100%, a camada da horda
a 70%, 5 alívios" (o robô fica na base; a camada chega a 70% com uns 20 insetos a até 60 m). JOGO OK e ETAPA2 OK.
Uma prova à parte confirmou que o `AudioStreamSynchronized` com os laços toca e anda na Godot 4.7 sem janela. A
mistura e o volume de cada camada só ele pode julgar de ouvido: fica na lista do que jogar.

## 119. A J2: a entrada do Continuar (2026-12-06)

O plano: "Uma entrada própria para quem volta, que não pareça um pouso: a câmera sai da órbita e desce direto sobre a
base montada, com um aviso de contato retomado, e termina atrás do robô." (pedido da §53.4)

- **A descida de quem volta** (`Descida.volta`, quando o menu desce pelo Continuar): mais curta (8,4 s em vez de
  12,4 s), sem soltar o módulo, sem fogo no escudo e sem pouso.
  - **Na órbita** (3,2 s): o módulo fica preso na nave; quem sai é o olhar, que mergulha direto para o planeta, com
    a tela em linhas e chuvisco de sinal (a troca de câmera), e corta para o ar num piscar escuro em vez do clarão.
  - **No ar** (5,2 s): o olhar desce do alto, de trás da base, até 110 m sobre ela, sem o módulo, sem retrofoguete e
    sem poeira. A cortina que fecha ali é escura (a cor da troca de câmera), em vez da poeira clara do pouso.
- **No jogo** (`EntradaVolta`, nova): a cortina abre no mesmo ponto em que a descida parou, agora com a base
  montada. Parada 1,3 s enquanto a cortina abre, a câmera desce em 4,8 s numa curva por cima e por trás do robô,
  alta o bastante para passar por cima do módulo, e assenta no ombro dele, onde a câmera do jogo assume. O aviso:
  "contato retomado: (planeta)", com "N prédios de pé · faltam M:SS para a horda N" e o som da transmissão. O aviso
  do pouso ("o módulo pousou") não aparece.
- **Qualquer botão** apressa o resto da descida 5 vezes. Se outra câmera toma a tela no meio (o drone), a entrada
  sai sem mexer nela.

### 119.1 O teste e as fotos

`--teste-inicio` confere que o jogo novo desceu como pouso (o módulo se soltou) e não entrou como quem volta, e que o
Continuar desceu sem soltar o módulo, começou pela `EntradaVolta` no alto (40 m ou mais acima da câmera do robô) e
terminou com a câmera do robô na tela: "Continuar entrou pelo alto e assentou atrás do robô em 6,0 s". INICIO OK.
`--foto-orbita` com um save tira oito fotos da volta (`volta_1_mergulho` a `volta_8_ombro`, em `tools/capturas/`):
o mergulho com a nave ficando para trás, o ar de cima, a cortina escura com a barra, a base vista do alto, a
câmera passando por cima do módulo e o robô de costas. Falta ele ver em movimento.

## 120. A J4: o alagado mais claro (2026-12-06)

O plano: "Mais luz ambiente, a névoa mais clara ao longe para as silhuetas se destacarem, e chuva em rajadas."
(avaliação 5.2)

- **A luz e o chão:** a luz ambiente vai de 1,0 a 1,8 e o sol de 0,8 a 1,0; a cor do chão (a lama e o capim) fica
  20% mais clara, e a das manchas 14%. A luz ambiente vem do céu, que é cinza-escuro: só subir a energia (a primeira
  tentativa, 1,4) quase não mudou a foto do robô, e o chão seguia quase preto.
- **A névoa:** a cor vai 45% para um cinza claro (0,74; 0,78; 0,80) e fica um pouco mais rala (0,0042 para 0,0033).
  As árvores e os insetos, escuros, saem dela como silhuetas em vez de afundarem num cinza do mesmo tom.
- **A chuva em rajadas** (`Paisagem._rajadas`): três ondas lentas (23 s, 9,7 s e 5,3 s) somadas sobem e descem a
  força, de 30% nas calmarias a 100% nas rajadas, sem repetir tão cedo; na rajada, a chuva fica mais densa e mais
  torta (o vento empurra). `Paisagem.rajada` guarda a força de agora.
- Nada disso usa o sorteio do planeta: um alagado já salvo segue com o mesmo relevo, as mesmas plantas e as mesmas
  cores do céu.

### 120.1 As fotos

`--foto-mundo --bioma=alagado --semente=7`, antes e depois: da câmera do robô, o chão perto do módulo deixa de ser
quase preto e as pegadas aparecem; de longe, as árvores escuras saem da névoa mais clara. A chuva em rajadas só se
vê em movimento: fica na lista do que ele vai jogar.

## 121. A J5: o gelo (2026-12-06)

O plano: "Pedras grandes flutuando (assentar pela altura mais baixa sob a pedra e afundar um pouco), textura esticada
nas encostas e cristas duras. Pode ter a ver com a C1." (avaliação 5.3)

- **As pedras assentadas** (`Flora._chao_mais_baixo`, em todos os planetas): uma pedra, árvore ou cristal que afunda
  20 cm ou mais assenta pela altura mais baixa do chão embaixo do pé dela (8 pontos na borda e 8 no meio), e não
  pela do centro. Numa encosta, o lado de baixo de uma pedra grande ficava no ar; o pé da serra, com pedras de até
  5 vezes o tamanho, era o pior. A coluna de colisão desce junto.
- **A textura nas encostas** (Terrain3D 1.1, `projection_enabled`): nas encostas fortes a textura vai de lado, em
  vez de esticar de cima. O paredão do gelo e o da serra eram uma mancha riscada. Vale para todos os planetas.
- **As cristas** (`Mundo.CRISTA`): o relevo do gelo é um ruído "com crista" (1 - |n|), que faz um fio de faca no
  alto de cada uma. O |n| virou um |n| liso (√(n² + 0,09²) - 0,09): a crista fica redonda no alto, com a mesma
  altura em volta. O palpite do game designer na C1 era que essas cristas prendiam insetos.

### 121.1 As fotos

`--foto-mundo --bioma=gelo --semente=7`, antes e depois: no pé da serra, as duas pedras que flutuavam (uma de cada
lado) assentaram no chão; a encosta forte ao lado da câmera mostra as rachaduras da rocha na escala certa, sem os
riscos esticados; as cristas em volta da base ficaram redondas no alto. Não há bateria do relevo dos planetas (as
baterias usam o relevo de sempre): se as cristas redondas resolvem os insetos presos do gelo (a C1) só se vê numa
horda no gelo, e isso fica para ele jogar.

## 122. A J3: o deserto perto da base (2026-12-06)

O plano: "O chão é laranja uniforme com a mesma textura repetida. Manchas de cor grandes, faixas de vento,
afloramentos de rocha e arcos de osso como marcos, e areia soprada rente ao chão." (avaliação 5.1)

- **As manchas grandes** (na cor do chão): uma onda de uns 120 m clareia e esquenta a areia numas partes (até 80%
  para um laranja-claro) e escurece noutras (até 65% para a cor das manchas, mais escura). Na primeira tentativa
  ela tinha 300 m, e a base inteira caía numa mancha só.
- **As faixas de vento:** um ruído esticado na direção do vento do planeta (o mesmo das dunas), de uns 200 m de
  comprido e 10 m de lado, clareia a areia em riscos.
- **Os afloramentos** (`Flora._afloramento`): cinco a sete pedras altas e juntas, nas faixas de cor da rocha, de 58 m
  da base em diante, com colisão; duas formas, nove de cada por 400 m de raio (pela escala da flora).
- **Os arcos de osso:** as costelas de bicho gigante que já existiam (as da §30), agora também em tamanho de marco,
  de 2,6 a 3,4 vezes maiores (até uns 20 m de alto), uma por 400 m de raio (umas dez no mapa), de 80 m da base em
  diante. A colisão fica só nos pés das costelas: o robô passa por baixo delas. Com quatro por 400 m (umas 40) eram
  tantas que deixavam de ser marco.
- **A areia soprada** (`Paisagem._areia`): 320 fiapos finos e compridos correndo com o vento, a um palmo do chão,
  em volta de quem olha (num quadrado de 40 m), que aparecem e somem ao longo de 2,2 s. Cada fiapo são duas tiras em
  cruz (uma deitada, uma em pé), já viradas para o vento. Na primeira tentativa eles viravam para cima, como a
  chuva, e pareciam riscos brancos em pé.
- As formas novas entram no fim do sorteio da flora do deserto: as que já existiam ficam no mesmo lugar.

### 122.1 As fotos

`--foto-mundo --bioma=deserto --semente=7`, antes e depois: da câmera do robô, o chão em volta da base deixou de ser
um laranja só (uma mancha clara pega o módulo, uma mais escura o lado de lá) e os fiapos de areia correm deitados,
rente ao chão; do alto, as manchas e as faixas de vento quebram a repetição da textura até o pé da serra, há um
afloramento a cada poucas centenas de metros e um arco de osso grande perto de um dos lugares. As baterias usam o
relevo de sempre e não mudam; a areia soprada em movimento e o custo dela no PC ficam para ele ver jogando.

## 123. A J6: o chão da floresta (2026-12-06)

O plano: "O céu é a melhor imagem do jogo e fica como está. O chão ganha uma segunda camada e raízes baixas."
(avaliação 5.4)

- **A segunda camada** (na cor do chão): placas de musgo verde-azulado de borda nítida, de uns 50 m, por cima do
  roxo, manchas de folhas caídas cor de terra e musgo miúdo, de uns 10 m, em todo canto. Ela vai por cima da terra
  baixa (a cor do chão até 5 m de altura): a clareira da base fica a 0 m, e na primeira tentativa a terra baixa
  cobria a camada nova ali, e o chão em volta da base seguia um roxo liso.
- **As raízes baixas** (`Flora._raizes`): quatro ou cinco raízes que saem de um ponto, sobem um palmo e voltam para a
  terra, finas na ponta; duas formas, 140 de cada por 400 m de raio, de 50 m da base em diante, sem colisão (o robô
  pisa por cima) e somem depois de 160 m.
- O céu não mudou.

### 123.1 As fotos

`--foto-mundo --bioma=floresta --semente=7`, antes e depois: da câmera do robô, o roxo liso em volta do módulo ganhou
placas de musgo e manchas de folhas; de perto de uma jazida, as raízes baixas aparecem entre as plantas miúdas. O
céu e as árvores ficaram como estavam.

## 124. A J1: a serra irregular (2026-12-06)

O plano: "Mais chão para andar e uma serra irregular, com vales fundos e braços, sorteada por planeta. Depende da C7
e da A2: o terreno de 2 km já leva uns 5 s para montar (numa thread, na descida). Debaixo da cortina, a importação
no Terrain3D leva 1,4 s no PC (§87); um mapa maior cresce as duas." (pedido §53.4)

A serra era um anel: o pé dela a 860 m do módulo, 55 m para mais ou para menos. Nos planetas sorteados, ela agora
tem vales e braços. O relevo de sempre (o das baterias) segue redondo, com os mesmos lugares, ninhos e jazidas.

- **Os vales** (`Mundo.vales`): de 3 a 5 por planeta, espalhados pela volta, cada um com 10° a 18° de boca. O pé da
  serra recua de 140 a 320 m no meio do vale e volta ao normal nas beiradas, numa curva lisa: um cânion em V que
  entra na montanha. Nos cantos do quadrado os vales são fundos; no meio dos lados, rasos (ver abaixo).
- **Os braços** (`Mundo.bracos`): de 2 a 4, entre os vales, mais estreitos (5° a 10°). O pé da serra avança de 130 a
  230 m, e a ponta do braço chega a até 620 m do módulo.
- **O quadrado:** o Terrain3D tem 2 km de lado. O pé da serra não passa de um quadrado de cantos redondos
  (`Mundo.teto_serra`, |x|⁴ + |z|⁴ = r⁴): a 60 m da borda no meio de cada lado (964 m do módulo), para o começo da
  subida caber no Terrain3D, e a 1.146 m nos cantos. Os cantos do quadrado, que antes eram só montanha, viraram fundo
  de vale. Na primeira tentativa o teto era o quadrado mesmo, e os vales que batiam nele viravam retas no mapa: o
  quadrado aparecia de novo. Agora o fundo de cada vale termina em ponta perto do teto.
- **Os lugares no fundo dos vales:** os vales e os braços saem de um sorteio só deles (pela semente do planeta)
  antes dos lugares. A faixa de lugares de longe vai até o fundo dos vales: o fim de cada vale fundo ganha um lugar
  primeiro, e os outros são sorteados como antes, menos os que caem na serra ou num braço. Um lugar além da faixa
  de antes vale até 40% mais.
- **Nenhum ponto dentro da serra:** onde a ponta de um braço chegasse a menos de 45 m de uma jazida, fissura, lugar
  ou ninho, ela recuaria ali. Com os lugares sorteados já fora dos braços, isso não aconteceu em 100 planetas; fica
  de garantia.
- **O mapa** (`TelaMapa`): a borda do mapa vai até o fundo do vale mais fundo (no mínimo 900 m, como antes); o chão
  de dentro é desenhado até o pé da serra de verdade, com os vales e os braços, e a serra é o fundo. Fora do
  quadrado do Terrain3D, o mapa fica na névoa.
- **A flora** dos planetas sorteados se espalha por todo o quadrado (antes, até 915 m): as plantas, os marcos e as
  pedras do pé da serra chegam ao fundo dos vales.
- O robô e as máquinas param no pé da serra como antes (`Mundo.limite`); a conta só começa a 600 m do módulo, e
  não mais a 785.

### 124.1 O tamanho

O chão de dentro da serra ficou com 2,41 km² em média (eram 2,32 km²): os vales dão mais chão do que os braços
tiram, mas só 4%. Mais chão de verdade pede um Terrain3D maior. O terreno de 2 km leva uns 5 s para montar na
thread da descida e 1,4 s para importar no PC debaixo da cortina (§87); com 3 km de lado, as duas contas crescem
umas 2,25 vezes (a área), e o mapa, a grade do mapa e o `Longe` crescem junto. Isso fica para a decisão dele: o
tamanho do mapa contra o tempo do pouso.

### 124.2 O teste e as fotos

- **`tools/teste_serra.gd`** (novo): em 100 planetas (os quatro biomas, 25 sementes), o pé da serra fica de 620 a
  1.146 m e dentro do teto, há de 3 a 5 vales e de 2 a 4 braços, os 24 lugares saem todos, nenhuma jazida, fissura,
  lugar ou ninho fica a menos de 40 m do pé da serra, e o relevo de sempre segue redondo. 160 lugares caíram no fundo
  de um vale (1,6 por planeta). SERRA OK.
- **O relevo de sempre igual:** os lugares, os ninhos, as jazidas e as fissuras de longe e o pé da serra do relevo
  das baterias deram o mesmo resumo antes e depois (e os ninhos e as jazidas de um deserto também). JOGO OK,
  ANDADOR OK e ETAPA2 OK.
- **As fotos** (`--foto-mundo`, semente 7): a vista 7 agora é de dentro do vale mais fundo, olhando para o fim dele.
  No deserto, um cânion de paredões em degrau com uma costela gigante no fundo; no gelo, um vale entre picos. E uma
  foto nova, `mundo_<bioma>_mapa`: o mapa com o planeta todo visto, o chão até o pé da serra com os vales nos cantos,
  os braços entrando e os lugares no fundo dos vales.

## 125. A K2: uma regra por planeta (2026-12-06)

O plano: "Hoje o bioma só muda o ninho. Propostas: deserto: tempestade de areia que corta o alcance; floresta: mais
biomassa, mas as carcaças atraem caçadores; alagado: painel rende menos e geotérmico rende mais; gelo: o corpo sara
mais devagar longe de prédio ligado." (avaliação 5.6; ele concordou com as propostas)

As quatro regras ficam num nó novo, `RegraPlaneta`, com os números na `Num`. O relevo de sempre (o das baterias e
das fotos) não tem regra; a bateria liga uma de cada vez com `RegraPlaneta.forcar`.

- **Deserto, as tempestades de areia:** de duas em duas hordas, a partir da segunda (as pares ou as ímpares, pela
  semente do planeta), uma tempestade chega com a sirene, com o aviso "tempestade de areia chegando". Ela leva 8 s
  para entrar e dura 150 s, o bastante para pegar a espera e boa parte da investida. Enquanto dura, as torres (a
  comum, a antiaérea e a pesada) alcançam 70%, a névoa fica oito vezes mais densa e cobre o céu, o sol cai para 55%,
  a areia soprada rente ao chão (a da §122) usa todas as partículas (900 em vez de umas 320) e a poeira no ar corre
  duas vezes mais. Quando passa, o aviso "a tempestade passou".
- **Floresta, o cheiro das carcaças:** cada viagem de coletor leva 50% mais biomassa (18 em vez de 12). Mas as
  carcaças no chão a até 120 m do módulo contam como barulho, uma vigésima parte cada, até 4 (o barulho de um
  geotérmico): puxam o lado da horda e a fazem maior (a pressão da §13), até os coletores as recolherem ou elas
  apodrecerem. A proposta falava em caçadores; os caçadores da §73 caçam prédios longe da base, e as carcaças ficam
  em volta dela, então o cheiro entra pela conta do barulho, que é o que já puxa a horda. A escolha fica: recolher
  depressa (mais coletores e digestor) ou deixar a pilha e aguentar uma horda maior.
- **Alagado, sol fraco e chão quente:** o painel rende 4 de energia em vez de 6 (60%), e o geotérmico 42 em vez de 30
  (140%). A carta do drone e o texto do prédio mostram o número do planeta.
- **Gelo, o frio que não sara:** longe de um prédio ligado (a até 30 m da borda de um prédio pronto, na rede e com
  energia, ou do módulo; os muros não contam), o robô sara a um terço. Lutar longe da base fica mais caro.
- **Onde o jogador lê a regra:** no pouso, logo depois do aviso "o módulo pousou", um aviso com o nome da regra e o
  que ela faz; na órbita, ao lado do nome do planeta ("Em órbita de X · deserto · tempestades de areia"); no novo
  destino, embaixo do nome; e na pausa, a frase inteira embaixo do planeta.

### 125.1 O teste e as fotos

- **O `--teste-etapa2`** ganhou a parte da regra, depois do digestor, ligando uma de cada vez no relevo de sempre:
  - o alagado: com 2 painéis e 1 geotérmico, a rede rende 62 em vez de 54;
  - a floresta: 63 carcaças perto da base levam o barulho de 5,0 para 8,15 (a pressão da próxima horda de 1,10 para
    1,26), e uma viagem leva 18 de biomassa;
  - o gelo: o robô sara inteiro junto do módulo e a 0,33 a 400 m dele (na primeira volta o teste mediu o robô onde
    a bateria o tinha deixado, longe da base; agora ele vai para o lado do módulo antes);
  - o deserto: as tempestades caem nas hordas 1, 3 e 5 com a semente 7 e nas 2 e 4 com a 8; com ela cheia, as torres
    alcançam 70% e a névoa vai a oito vezes a de antes; e ela passa.
- ETAPA2 OK, JOGO OK, TROPA OK e INICIO OK.
- **A foto `mundo_deserto_tempestade`** (`--foto-mundo --bioma=deserto`), do mesmo lugar da câmera do robô: as mesas
  somem no pó, o sol fica baixo e a areia corre rente ao chão em fiapos. Na primeira foto a névoa ia a quatro vezes
  e quase não se via diferença (a cor da névoa do deserto é a da areia): foi para oito, com o sol mais fraco e o céu
  coberto.

## 126. A K3: a pesquisa em faixas (2026-12-06)

O plano: "A pesquisa em faixas, com projetos de 1, 2 e 3 créditos e pares de escolha exclusiva por partida."
(avaliação 6.7; ele concordou)

Antes, cada projeto custava um crédito, e quem jogava bastante chegava ao fim com quase tudo aberto: a pesquisa não
pedia escolha.

- **As faixas** (`Num.PROJETO_CREDITOS`): o que muda o começo da partida custa 1 crédito, o meio 2, o fim 3.
  - 1 crédito: o geotérmico, o digestor, o chassi, os sensores, o lança-chamas e o arco elétrico.
  - 2 créditos: a Forja, o posto avançado, o motor, o dissipador, os encaixes, o morteiro, o antiaéreo da tropa e o
    andador.
  - 3 créditos: a cópia, o comando e o cerco.
  - Os projetos que os marcos abrem (a antiaérea, o sensor, a torre pesada e o caça) e o leve, livre desde o começo,
    seguem fora da conta.
- **Os pares** (`Num.PARES`): abrir um tranca o outro até o fim da partida.
  - A arma do bando: o lança-chamas ou o arco elétrico.
  - O corpo do robô: o motor (a arrancada, o pulo e o planador) ou o dissipador (o voo longo).
  - O fim da partida: a cópia (o corpo novo barato) ou o comando (a tropa de 16).
- **A conta:** com um de cada par, abrir tudo custa 25 créditos; antes eram 17 projetos de um crédito. Cada relatório
  segue dando um crédito, e o custo dele em dados segue subindo: a partida inteira dá menos do que tudo, e o jogador
  escolhe. Se ficar apertado ou folgado demais, é o número para ele ajustar jogando.
- **A tela da antena** (a da §105): a carta mostra o custo ("2 créditos") e, nos pares, "· par"; a explicação, com o
  foco, diz "Só um dos dois por partida: este ou o arco elétrico". O par trancado fica na coluna apagado, com
  "✕ ficou o par", e não é mais botão. Sem créditos bastantes, a carta fica cinza e o terminal diz "faltam créditos
  (1 de 2): mande um relatório"; com o par aberto, "só um dos dois por partida: ficou Lança-chamas".
- O save não mudou: o que está trancado sai dos projetos abertos.

### 126.1 O teste e a foto

- **O `--teste-etapa2`** abre pela tela o digestor, o geotérmico e o chassi (um crédito cada), confere que a Forja
  (dois) não abre com o crédito que sobrou e abre com mais um, que o motor não abre sem crédito, e que o lança-chamas
  aberto tira o arco elétrico da tela e o tranca. ETAPA2 OK (o resto da bateria põe o arco por fora do par, porque
  ela confere as três armas do bando).
- **A foto `etapa2_antena`** (`--foto-etapa2`, com o digestor e o lança-chamas abertos e dois créditos): as cartas
  mostram "1 crédito", "2 créditos · par", "3 créditos · par"; o arco elétrico apagado com "✕ ficou o par". Na
  primeira foto o cabeçalho ainda dizia "cada projeto custa 1"; agora diz "os projetos custam de 1 a 3".

## 127. A K4: os insetos mudam com o estágio (2026-12-06)

O plano: "Os insetos mudam com o estágio, com placas e espinhos a mais e outra cor." (avaliação 3.6; ele concordou)

- **A cor** (`EnxameNo.definir_estagio`, `inseto_corpo.gdshader`): a casca de todas as espécies muda com o estágio
  do planeta. O shader puxa a cor dos vértices para uma tinta, com a mesma luminância, e a escurece um pouco:
  - estágio 1: o ocre de sempre;
  - estágio 2: ferrugem (60% da tinta, 85% do brilho);
  - estágio 3: bronze-oliva (65%, 80%);
  - estágio 4: carvão azulado (75%, 66%).
  - As frestas acesas vão do laranja (1) ao vermelho (4). A elite segue com o vinho e o roxo por cima.
  - O jogo confere o estágio a cada quadro e troca a cor quando ele muda: no marco, ao abrir um save e na volta da
    derrota. As carcaças trocam junto (são os mesmos materiais).
  - Na primeira tentativa a casca era só multiplicada por um tom; numa casca laranja, um tom quente deixava ela mais
    laranja, e nas fotos os quatro estágios pareciam o mesmo.
- **As placas e os espinhos a mais** são forma nova dos corpos e pedem a folha 2D com 3 caminhos antes do 3D. Ficam
  com a folha da K1 (as silhuetas novas das espécies), para as duas mudanças saírem do mesmo desenho.

### 127.1 Um erro dos túneis, da I2

A bateria do estágio 4 mostrou um erro de script repetido em `Tuneis._animar` ("Nonexistent 'float' constructor").
Ele veio da I2 (§116): o laço do ronco do escavador foi guardado na chave `"ronco"` do túnel, que já era o tempo até a
próxima pancada no chão (a da §113). A cada quadro uma conta pisava na outra: o ronco não acompanhava o túnel e a
pancada não batia. O laço passou para a chave `"ronco_laco"`. A bateria do estágio 3 tinha o mesmo erro desde a I2, e
passou OK porque ela não confere o log; agora as duas rodam sem ele.

### 127.2 O teste e as fotos

- **O `--teste-estagio4`**, depois do marco 3, confere que o enxame está no estágio 4 e que a tinta do estágio 4 chegou
  aos três materiais do corpo. ESTAGIO4 OK, ESTAGIO3 OK, ETAPA2 OK e JOGO OK, sem erro de script.
- **As fotos `estagio4_8_cor_1` a `estagio4_11_cor_4`** (`--foto-estagio4`): o mesmo bando de corredores, couraçados
  e ferrões, sem elites, nos quatro estágios. Do ocre ao carvão as quatro se distinguem de perto e de longe; no
  estágio 4 os bichos continuam separados do chão do deserto pela luz de contorno.

## 128. A K5: a morte mais cara no fim do jogo (2026-12-06)

O plano: "O corpo caído fica no campo com as armas forjadas e precisa ser buscado, ou o custo cresce com o chassi."
(avaliação 6.10; ele concordou)

Das duas propostas, entrou a segunda: o custo do corpo novo cresce com o chassi. O corpo caído com as armas no campo
mexe no save, na roda de armas e na tela, e pede desenho (o que acontece se o corpo cai no meio da horda, se os
insetos guardam o lugar); fica anotado como a outra saída, se esta não bastar.

- **O preço** (`Montagem.corpo_custo`): a base (50 de metal) mais o chassi (40, 90 ou 150 a mais nos níveis 1 a 3),
  com o desconto da cópia (20%, 40% e 60% nos níveis 1 a 3). Sem chassi e sem cópia, 50, como antes; os preços da
  cópia sozinha também ficam os de antes (40, 30 e 20). Um corpo melhor custa mais para imprimir:

  | chassi \ cópia | 0 | 1 | 2 | 3 |
  |---|---|---|---|---|
  | 0 | 50 | 40 | 30 | 20 |
  | 1 | 90 | 72 | 54 | 36 |
  | 2 | 140 | 112 | 84 | 56 |
  | 3 | 200 | 160 | 120 | 80 |

- **O tempo:** o da cópia (15, 12, 9 e 7 s) mais 2, 4 ou 6 s pelo chassi.
- **Os textos:** cada nível do chassi, no cilindro, diz quanto o corpo novo passa a custar a mais ("vida 145 e
  blindagem 25; o corpo novo custa 40 a mais"); os da cópia dizem o desconto ("corpo novo 20% mais barato, em 12 s").
  O aviso da morte, a tela do corpo destruído e a reserva de metal do hangar e da munição já usavam o preço da
  `Montagem` e acompanham sozinhos.
- Com a K3, a cópia e o comando são um par: quem escolhe a tropa de 16 paga o corpo cheio; quem escolhe a cópia
  morre mais barato e fica com a tropa de 8.

### 128.1 O teste

O `--teste-etapa2`, depois de instalar o chassi 1, confere que o corpo novo custa 90 em 17 s, e monta a tabela dos
16 preços (chassi de 0 a 3, cópia de 0 a 3), conferindo a primeira e a última fileira. ETAPA2 OK.

## 129. A folha da K6: o prédio das máquinas em três caminhos (2026-12-06)

O plano: "Um prédio para as máquinas", pedido dele: "nao gostei dos hangares soltos pras maquinas, quero uma
construção nova dedicada a elas". O prédio guarda as máquinas, monta as compradas (depois, os veículos e o caça),
conserta e rearma, e o drone o constrói como os outros. Forma nova: folha 2D antes do 3D.

A folha é `tools/capturas/rascunho2d_predio_maquinas.png` (`python3 tools/rascunhos_2d.py predio_maquinas`). Cada
caminho tem um corte em escala, com uma máquina dentro e o robô de 1,2 m, e a planta sem o teto, com as quatro
máquinas. As máquinas estão em silhueta azul-cinza, no tamanho de pé a pé dos modelos (medidos nos `.glb`): o leve
tem 4,3 × 3,3 m, o andador 5,5 × 5,3, o cerco 6,4 × 6,2 e o caça 6,0 × 6,7.

| | P1 · O galpão de arcos | P2 · O pátio do pórtico | P3 · A rotunda |
|---|---|---|---|
| Forma | 4 vãos em fila sob arcos de chapa, 34 × 11 m, 7,5 m no alto; porta de enrolar em cada vão | placa de 20 × 20 m com 4 vagas e uma mureta; pórtico de 8 m em trilhos por cima de todas | redonda, 27 m; 4 baias cobertas em cruz em volta de um pátio aberto |
| Montar e consertar | uma ponte rolante corre o galpão e desce a cabeça de solda, um vão de cada vez | o carrinho do pórtico desce a cabeça, uma vaga de cada vez | dois braços de solda por baia: duas máquinas ao mesmo tempo |
| Munição | estante no fundo de cada vão | torre do canto, com a esteira | no teto de cada baia |
| Guarda | sim: de porta fechada, a horda bate no galpão | não: a horda alcança a máquina, como hoje | sim, menos o pátio aberto para o céu |
| O caça | sai pela porta e decola lá fora | decola da vaga | sai para o pátio e decola dali |
| Contra | o maior no chão da base | o que menos muda o jogo | baias fixas; o redondo casa mal com os muros retos |

- **O P1 pode crescer:** o drone ergue um vão a cada máquina comprada, e o galpão começa pequeno.
- **Em todos:** a carta Máquina compra, a máquina nasce dentro do prédio e o robô entra a pé.

Depois da escolha: o 3D no Blender, o lugar na base (onde o jogador põe, como os outros prédios, ou fixo ao lado do
módulo, onde hoje ficam as vagas) e a passagem da compra, do conserto e da munição do `Hangar` para o prédio.

## 130. A folha da H9: a tropa e o robô em três caminhos (2026-12-06)

O plano: "A tropa e o robô com o tom do jogo", decisão dele ("os robos fofos destoa. vamos endurecer ou mudar o
design dos robos pra acompanhar a ideia do jogo"). Ele já decidiu que a tropa troca de modelo aqui, com menos peças
("talvez a gente mude e use robôs diferentes bem mais simples"), e que ela pode deixar de ser humanoide. A folha tem
os três caminhos do plano: endurecer o que existe, um robô de serviço industrial e um robô militar da colônia.

A folha é `tools/capturas/rascunho2d_tropa.png` (`python3 tools/rascunhos_tropa.py`, um arquivo novo que usa a
folha e a pintura de `rascunhos_2d.py`). Cada fileira é um caminho, com os cinco da tropa (atirador, chama,
antiaéreo, pesado e reparador) e o robô do jogador na mesma escala, de 1,1 a 1,5 m.

| | T1 · Endurecer o que existe | T2 · Serviço industrial | T3 · Militar da colônia |
|---|---|---|---|
| Forma | os humanoides de hoje, cabeça de um sexto do corpo (era um terço), visor numa fenda | não é humanoide: uma caixa de carga em pernas de ave, com o módulo da função em cima | humanoide mais alto, cintura fina, pernas longas, capacete com visor em T |
| Pintura | uma cor só, gasta (riscos, lascas, ferrugem escorrida); a função numa faixa e no número | amarelo de obra, listras, a placa pintada (A-07, C-12...) | cinza-ardósia, ombreiras e joelheiras laranja da unidade, o remendo da função na ombreira |
| O reparador | amarelo, sem o rosa | branco, com o braço de solda em cima | cinza claro |
| Peças por robô | as de hoje (53 a 60), ou umas 12 juntadas por junta | umas 8 (corpo, 2 × 3 da pata, módulo) | umas 12 (uma por junta, uma ou duas cores) |
| Animação | a de hoje | nova e simples, de duas patas, como as das máquinas | a de hoje (o esqueleto é o mesmo) |
| O robô do jogador | o mesmo, gasto, com a cabeça menor | humanoide, de capacete de obra com aba e listras no peito | o mesmo chassi, claro, com a faixa azul e a antena |

- **O custo de hoje, para comparar** (§85): no PC, na vista do drone, os 16 da tropa custam 3,2 ms do quadro e
  2.670 chamadas de desenho. O T2 corta a conta em uns seis; o T3 em uns quatro; o T1 só corta se as peças forem
  juntadas por junta, que vale para qualquer um dos três.
- **O que vem junto, pelo caminho escolhido:** as armas na mão da tropa (H4), o robô sentado dentro da máquina
  (H8) e o voo do robô, que fica no pulo e num planar curto (o caça vira o jeito de voar).
- **O T2 lê melhor de cima:** a 40 m, na vista do drone, uma caixa amarela com o módulo da função em cima se
  distingue de um humanoide; os cinco tipos se separam pelo módulo, não pela cor.

## 131. A folha da K1 e da K4: as silhuetas das espécies e as placas por estágio (2026-12-06)

O plano: "O corredor, o ferrão, o cuspidor e a matriz têm o mesmo perfil de pernas altas. Um traço exagerado por
espécie, para ler a 40 m de cima e de trás." (avaliação 3.2; ele concordou). A K4 deixou para esta folha as placas
e os espinhos a mais por estágio (§127).

A folha é `tools/capturas/rascunho2d_especies.png` (`python3 tools/rascunhos_especies.py`, um arquivo novo). Cada
bicho é descrito uma vez em 3D simples (elipsoides, segmentos e espinhos) e desenhado pela mesma descrição de lado,
de cima e de trás. Ao lado de cada um, numa faixa de areia, as vistas de cima e de trás saem em sombra, todas na
mesma escala, como de longe: é o teste de leitura da avaliação.

- **Hoje:** de lado eles se separam (a cauda do ferrão, a bola verde do cuspidor, o saco da matriz). Na areia, as
  pernas mandam: de cima e de trás são quatro aranhas de tamanhos diferentes.

| | S1 · O traço de hoje, maior | S2 · Uma altura por espécie | S3 · Uma forma vista de cima |
|---|---|---|---|
| Corredor | mandíbulas em foice e duas barbatanas para trás (um V de trás) | rente ao chão, de patas abertas, como uma barata | em flecha: o corpo fino, as patas para trás |
| Ferrão | a cauda grossa em arco alto, com o bulbo aceso | empinado: as pinças da frente no ar, a cauda atrás | em anzol: a cauda curva para um lado |
| Cuspidor | a bola verde maior que o corpo | agachado, o abdome em pé como um morteiro | em disco, com a borda verde acesa |
| Matriz | o saco maior, com uma coroa de espinhos | alta, com uma cúpula por cima do saco | em estrela: seis placas largas em volta |
| Na areia | o ferrão e o cuspidor se separam; o corredor ainda é uma aranha | cada um tem a sua altura, até de trás | cada um tem a sua forma de cima; de trás, o ferrão pende para um lado |
| O trabalho | o menos: os corpos de hoje, peças maiores | andar e ataque novos para o ferrão e o cuspidor | corpos novos; os andares de hoje servem |

- **A K4, os estágios:** o corredor de hoje do estágio 1 ao 4, com a cor da §127 calculada pela mesma conta do
  shader (`tinge`, com a tinta, a mistura e o escuro do `EnxameNo`). O estágio 2 ganha placas no dorso; o 3,
  espinhos no dorso e nas patas; o 4, placas grossas e a crista de espinhos. Vale para todas as espécies, na forma
  do caminho escolhido: são peças a mais no mesmo corpo, sem animação nova.
- **Um tropeço na ferramenta:** a função de girar da folha da K6 tinha o mesmo nome da que a `VistaGirada` usa e
  quebrava as folhas dos insetos. Ela virou `_gira_em`, e as 13 folhas saíram iguais às de antes, byte a byte.

## 132. A folha da G6: a tela de construção do drone em três caminhos (2026-12-06)

O plano: "O menu do drone em grupos" (avaliação 1.4), e ele achou o menu ruim: "o menu de construcoes e selecao do
modo construção nao esta bom, apenas itens em baixo nao está intuitivo". Reagrupar não basta: a tela de construção
muda de forma, e as miniaturas dos prédios ficam. Antes de mexer, a folha com 3 caminhos.

A folha é `tools/capturas/rascunho2d_menu.png` (`python3 tools/rascunhos_menu.py`). Cada caminho é a tela inteira do
drone, desenhada à metade (1920 × 1080), com a mesma base, o mesmo topo e o fantasma da torre pesada no cursor. As
miniaturas são as do jogo: `tools/miniaturas_png.gd` monta os prédios pela `Miniaturas`, como o menu, e salva os
PNGs em `tools/capturas/minis/`.

Os grupos, nos três: defesa (muro, portão, torre leve, antiaérea, sensor, torre pesada), energia (painel, poste,
geotérmico), economia (extrator, coletor, digestor, posto), produção (antena, cilindro, Forja, fábrica, Máquina) e
ordens (tropa, consertar, reciclar, horda agora, coletores). No máximo seis por grupo, e as teclas passam a ser 1 a
6 dentro do grupo, em vez das 21 teclas espalhadas.

| | M1 · Abas embaixo | M2 · A roda | M3 · O painel de comando |
|---|---|---|---|
| Forma | cinco abas na faixa de baixo; só as cartas da aba, maiores; a explicação fixa ao lado | fechada, nada na tela; segurar R2 (ou Tab) abre uma roda com os cinco grupos e, no anel de fora, os prédios do grupo | um painel à direita: quatro grupos de construir, as cartas em 2 × 3 e a explicação embaixo |
| Trocar o grupo | L1/R1 ou Q/E | o analógico (ou a tecla do grupo) | L1/R1 ou Q/E |
| As ordens | uma aba como as outras | uma fatia da roda | uma barra à parte, embaixo à esquerda, sempre à mão |
| A favor | muda menos: a mão já sabe onde fica | o mesmo gesto da roda de armas (C8); a tela fica limpa | o jeito dos jogos de estratégia; ordens a um clique |
| Contra | a faixa come um quarto da tela de baixo | no mouse é mais lento; as ordens a dois passos | o mapa perde a faixa da direita |

- **A Máquina** fica em produção até o prédio da K6 chegar; aí a compra vai para ele.

## 133. Os sensores sem botão: o escâner da seta para a direita saiu (2026-12-06)

O pedido dele: "remove o scanner antigo que é ativado com botao seta direita".

O escâner era uma onda: na seta para a direita (ou T), o robô parava 1,2 s, a onda saía e, no fim, os lugares no
alcance acendiam o feixe e as espécies no alcance entravam no catálogo. Desde a §51 a onda já não lia os lugares (o
estudo de perto, no △, é que lê), mas as espécies só entravam por ela, e elas contam para os marcos.

- **Saíram** a ação `scanner` (seta para a direita / T) dos controles e da tela de botões, a parada do robô
  (`Armadura.escaneando` e as conferências dela no tiro, na roda de armas, na espera, no estudo e na pilotagem), a
  onda e a barra "escaneando…" do HUD, a linha do controle na pausa e o `Num.ESCANER_TEMPO`.
- **Ficaram os sensores, sozinhos** (`Escaner`, agora um `Node` sem botão): a cada 1 s, em volta do robô ou da
  máquina pilotada, no alcance da linha "sensores" do cilindro (`Montagem.escaner_alcance`):
  - os lugares no alcance acendem o feixe por 20 s (o realce da G9) e dão um aviso uma vez só por lugar ("um cristal
    de veio a 40 m · chegue perto e estude: △");
  - as espécies no alcance entram no catálogo (15 dados cada), com o aviso "corredor catalogado" e o som do escâner.
- **Os textos** da ordem da nave, da dica da carcaça, da pausa ("espécies catalogadas"), da linha "sensores" do
  cilindro e da melhoria falam dos sensores, sem botão.
- **O que muda no jogo:** catalogar as espécies fica automático; o marco das espécies fica mais fácil. Se ficar fácil
  demais, a saída é pedir o estudo também para as espécies (uma carcaça estudada de perto, por exemplo).
- A máquina pilotada já lê com os sensores, que é parte da ideia da mente transferida (anotada na §53.4).

As anotações dele do mesmo pedido entraram na §53.4: a mente transferida para as máquinas e o rascunho dele dos robôs
aliados, que a H9 espera.

### 133.1 O teste

O `--teste-etapa2` não aperta mais botão: com o robô parado perto do lugar, confere que os sensores leram sozinhos,
que o feixe do lugar acendeu e que o lugar não rendeu dados (é o estudo que lê); confere que a ação `scanner` não
existe mais; e solta três espécies perto e espera uma leitura, que cataloga as três (45 dados). A foto
`etapa2_escaner` saiu do `--foto-etapa2`.

No Mac: ETAPA2 OK, JOGO OK, INICIO OK, TROPA OK, ESTAGIO3 OK, ESTAGIO4 OK, ANDADOR OK, CACA OK e ROBO OK, sem erro de
script.

## 134. As espécies pelo estudo de perto, a folha da tropa pelo rascunho dele e as fotos de todas as telas (2026-12-06)

Três pedidos dele depois da §133:
- "nao, estudar um item continua requerendo chegar proximo, apertar triangulo e aguardar o scanner terminar."
- "anexei o rascunho de referencia pros robos aliados."
- "me envia depois fotos de todos os menus e hud, vou criar rascunho pra refaze-los tambem."

### 134.1 As espécies se estudam numa carcaça

Na §133 os sensores passaram a catalogar as espécies sozinhos. Ele não quer: estudar continua sendo chegar perto,
apertar △ e esperar o raio terminar. As espécies agora entram assim:
- **A carcaça é o item.** O `Estudo` convida para a carcaça parada no chão de uma espécie ainda não catalogada,
  como convida para um lugar ("△ estudar a carcaça de um cuspidor"), à mesma distância (`Num.ESTUDO_ALCANCE`).
  Apertando, o robô aponta o braço e o raio varre a carcaça (sem a grade, que é do desenho dos lugares); no fim,
  a espécie entra no catálogo com os 15 dados (com a leitura fina dos sensores 3, 25% a mais) e o aviso "cuspidor
  catalogado". Mexer perde o estudo, como nos lugares; se a carcaça some no meio (o coletor leva, ela apodrece),
  ele se perde com "a carcaça sumiu".
- **Quem tem o △:** a máquina perto, depois o estudo e por último o prédio de usar. Perto da antena, da Forja, do
  cilindro ou da fábrica, as carcaças não convidam (o △ fica com o prédio).
- **Os sensores só apontam:** o feixe dos lugares e o aviso uma vez por lugar, como na §133, e agora também o aviso
  da primeira carcaça de cada espécie nova no alcance ("a carcaça de um cuspidor a 30 m · chegue perto e estude").
- **O C++** ganhou `carcacas_perto(ponto, raio)`: as carcaças paradas no chão (não as que ainda voam da morte), de
  quatro em quatro números (x, y, z e a espécie). `VERSAO` 2026120608; as bibliotecas do Mac refeitas, a .so do
  Linux refeita no PC com a build.
- **Os textos:** a dica da carcaça ("a de uma espécie nova se estuda de perto, como os lugares"), as ordens da nave
  e a melhoria dos sensores.

**O teste** (`--teste-etapa2`): três espécies soltas perto do robô não entram sozinhas no catálogo; mortas, o robô
para junto de uma carcaça de cada, o estudo convida, termina e cataloga (as três, 45 dados); uma carcaça de
couraçado recolhida no meio do estudo o perde com "a carcaça sumiu". As fotos `estudo_7_carcaca_convite` e
`estudo_8_carcaca_de_lado` (`--foto-base --estudo`) mostram o convite e o raio na carcaça de um cuspidor.

### 134.2 A folha da tropa pelo rascunho dele

O rascunho dele está em `docs/rascunhos/h9_robos_utilitarios_dele.jpg`: "Robôs utilitários (não humanoides)", os
cinco da tropa de quatro patas, brancos com chapas laranja e juntas escuras (o plano descreve cada um na H9). Os
caminhos da §130 (humanoides e andarilhos de duas patas) saem.

A folha nova (`tools/rascunhos_tropa_patas.py`, `tools/capturas/rascunho2d_tropa_patas.png`) leva o desenho dele ao
jogo em três caminhos, com o robô do jogador (1,2 m) em cada fileira para a escala. Cada robô é descrito em 3D
simples (caixas, prismas e cilindros, as peças que o 3D vai usar) e desenhado em 3/4 por uma árvore BSP, que põe as
faces na ordem certa e as corta onde se cruzam, com a luz fixa e a sombra no chão. As "juntas" (as partes que se
mexem, cada uma um desenho na tela) saem da descrição:
- **U1 · Como no rascunho:** cada um com o seu chassi, as suas patas e a sua arma: o atirador baixo de canhão
  comprido e garras de âncora, o antiaéreo de torre com os canhões duplos e o radar, o lança-chamas com os dois
  tanques e o bocal, o pesado grande com os morteiros, os escudos e as pernas hidráulicas, o reparador aranha com
  o guindaste, o maçarico e a pinça. De 1,2 a 2 m, 10 a 12 juntas. Cinco esqueletos e cinco andares.
- **U2 · Um chassi, cinco cargas:** o mesmo corpo e as mesmas quatro patas; a função é o módulo de cima (o pesado é o
  chassi 1,3 vez maior). De 1,1 a 1,8 m, 10 a 12 juntas. Um esqueleto e um andar.
- **U3 · Compactos, em bando:** o corpo a 0,4 m do chão, patas de uma peça só, a cor da função numa placa em cima
  para ler da vista do drone. De 0,7 a 1,2 m com a arma, 6 ou 7 juntas: a tropa mais barata de desenhar.

A tropa de hoje tem de 1,2 a 1,55 m e 53 a 60 peças por robô (relatório §85).

### 134.3 As fotos de todas as telas

Para ele desenhar os menus e o HUD novos. `bash tools/fotos_telas.sh` junta tudo em `tools/capturas/telas/` e monta
a folha de contato `tools/capturas/telas_folha.png` (`tools/folha_telas.py`):
- **Fora do jogo** (do `--foto-orbita` e do `--foto-ajustes`, com o prefixo `00_`): a órbita, o novo destino, as
  quatro abas dos ajustes e a tela logo depois do pouso.
- **No jogo** (o modo novo `--foto-telas`, `FotoTelas`, sobre a base da foto da Etapa 2 com tudo pesquisado, a
  fábrica, quatro robôs da tropa e as quatro máquinas): o HUD na calma, o convite de um prédio, a antena, o
  cilindro, a Forja, a fábrica, a roda de armas, a pausa e os ajustes nela, a visão do drone em quatro cartas
  (torre, Máquina, tropa e Consertar), o mapa, o convite e a barra do estudo, o convite da máquina, as quatro
  máquinas pilotadas, a sirene, a horda, a pergunta do conserto, o corpo destruído e a derrota (26 telas).
- Na vaga, os guindastes do hangar seguravam a câmera da máquina contra o casco (a foto do leve saía laranja de
  ponta a ponta); para as fotos, cada máquina vai para um campo aberto fora da base antes de o robô entrar.

No Mac, depois de tudo: ETAPA2 OK, JOGO OK, INICIO OK, TROPA OK, ESTAGIO3 OK, ESTAGIO4 OK, POSTO OK, ANDADOR OK,
CACA OK, ROBO OK e VEICULOS OK, sem erro de script.

## 135. As fotos do robô de hoje e a tropa de quatro patas (o U2) no jogo (2026-12-06)

O pedido dele depois da §134: "me da fotos do nosso robo hoje, vou fazer um rascunho de uma versao mais adulta. depois
segue a tropa u2". Da folha da §134 ele escolheu o U2, "um chassi, cinco cargas".

### 135.1 As fotos do robô

O modo novo `--foto-robo` (`FotoRobo`) põe o robô de verdade (a `Armadura`, o modelo do vale com as peças das
melhorias) num chão plano a 30 m do módulo e tira 12 fotos em `tools/capturas/robo/`: de frente, em 3/4, de lado,
de costas e em 3/4 de costas; o rosto de perto; mirando com a pistola; no ar com o jato; com todas as peças de
melhoria (radiador, bocais, asas, barbatanas, amortecedores, antena, farol, células, sensores e mira) de frente e de
costas; a escala, ao lado de um robô da tropa e de um corredor; e na tela do jogo, pela câmera de sempre, com o HUD.
A folha de contato é `tools/capturas/robo_folha.png` (`python3 tools/folha_telas.py robo`). Foram para ele junto com
o pedido. O robô ele refaz pelo rascunho dele; até lá fica como está (a lista, §53.4).

### 135.2 A tropa U2 no 3D

**O modelo** (`tools/tropa.py`, no Blender, com as peças de `tools/pecas3d.py`, como as máquinas) sai em
`assets/tropa/<tipo>.glb`, uma malha por junta, cada uma com a origem no próprio pivô. As medidas são as da folha:
- **O chassi dos cinco:** o corpo octogonal branco de 0,72 por 0,36 por 0,92 m, a 0,7 m do chão, com os painéis
  rebaixados; na cara, a placa cinza, o visor escuro e as duas lentes azuis acesas; atrás, a grade escura; as faixas
  laranja dos lados, a barriga escura e, em cima, os dois trilhos do berço onde a fábrica prende a carga.
- **As quatro patas:** o quadril escuro, a coxa branca subindo até o joelho alto (acima do corpo) com um pistão por
  baixo, o joelho escuro com as tampas laranja, a canela descendo com uma cinta laranja e o pé redondo laranja com a
  sola de borracha. O pé sai para o lado e um pouco para a frente (ou para trás).
- **As cargas:** o atirador com o canhão comprido e a ótica em cima (1,11 m); o chama com os dois tanques deitados,
  as cintas e o bocal embaixo do nariz, com a chama piloto (1,19 m); o antiaéreo com a torre baixa, os dois canhões
  de três canos a 38° e o radar que gira atrás (1,73 m); o pesado com o chassi 1,3 vez maior, as placas dos lados e
  os dois morteiros a 58° (1,82 m); o reparador com o guindaste e o gancho, o braço de solda na frente e o kit
  laranja atrás (1,50 m).
- **O que mudou da folha:** as placas do pesado foram para o meio dos lados (na frente, a coxa passaria por dentro
  delas); as mangueiras do chama descem pelas quinas da cara (na folha, tapavam o visor); e vieram os detalhes que a
  folha não mostrava (os painéis, o pistão, a sola, o berço).

**O corpo no jogo** é o `TropaPatas`, no lugar do `TropaVisual` (que fica para o nosso robô nas fotos de escala e
sentado nas máquinas). O `Soldado` enche as mesmas coisas de antes (`vel`, `rumo`, `mira_pitch`, `mirando`,
`caido`) e lê `altura`, `boca()` e `costas()`:
- **As peças:** cada malha do Blender (uma superfície por material) vira, uma vez por tipo, uma superfície de chapa
  com as cores nos vértices, mais uma para as luzes; os soldados do mesmo tipo repartem as malhas e os materiais. Cada
  soldado tem 14 ou 15 malhas (eram de 53 a 60 depois da junção da §85) e de 7 a 8 mil triângulos.
- **O trote:** as patas em diagonal andam juntas (a da frente à esquerda com a de trás à direita), meio ciclo no
  chão e meio no ar. O pé no chão anda para trás junto com o chão (a velocidade do corpo mais o giro, para não
  escorregar quando ele vira no lugar) e o do ar volta num arco. A passada cresce com a velocidade (de 0,25 a 0,8 m)
  e o ciclo encurta (de 0,8 a 0,26 s): o atirador a 5,2 m/s corre a umas três passadas e meia por segundo. Parado, as
  patas assentam no descanso.
- **O chão:** cada pé pisa na altura do chão embaixo dele (com o piso dos portões, pela `Base.altura_piso`), a pata
  se dobra até ele (a IK de duas juntas do `Andador`, com o quadril e a coxa numa junta só) e o corpo acompanha a
  média dos pés (a altura e a inclinação), afunda um pouco a cada passada e deita o nariz para a frente correndo.
- **A carga mira:** a junta da carga sobe e desce até a mira e volta ao descanso sem alvo. Os canhões do antiaéreo
  (38°) e os morteiros do pesado (58°) partem do alto e giram o que falta: o pesado baixa os morteiros para o tiro
  reto do canhão de estouro. O tiro sai da boca de verdade: o canhão do atirador, o bocal do chama, um morteiro de
  cada vez no pesado e um canhão de cada vez no antiaéreo (os mísseis saem deles, não mais das costas). O reparador
  mexe o braço de solda enquanto solda, e as faíscas saem da ponta do maçarico. O antiaéreo agora também "mira" (o
  `Soldado` só o deixava de fora porque os mísseis eram das costas).
- **Caído:** as patas abrem para fora, a barriga vai ao chão, o corpo tomba um pouco para um lado, a carga despenca,
  a chapa escurece com as manchas do estrago e as lentes apagam (materiais repartidos por todos os caídos). Depois
  ele afunda e some, como antes.
- **O espaço entre eles:** com as patas abertas (uns 1,5 m de pé a pé; 2 m no pesado), cada um se afasta do vizinho
  mais perto que 1,45 m (era 1,15 m). Os postos da roda e das fileiras já ficam a uns 2 m.

**As fotos e as cartas:**
- `--foto-tropa` (`tools/capturas/tropa_folha.png`): a fila dos cinco com o robô na ponta (agora a 2,4 m um do outro:
  o pesado tem 2 m de pé a pé), cada um de perto pela frente e por trás com a carga apontada, e duas fotos novas: o
  trote do atirador e do pesado lado a lado em quatro quadros seguidos (`tools/capturas/tropa_andando.png`) e o
  atirador caído.
- As miniaturas da fábrica (`tropa_<tipo>`) e a da carta Tropa (o atirador, o pesado e o chama, agora mais
  separados) usam o corpo novo, num chão plano.
- **O teste** (`--teste-tropa`): o soldado tem o corpo de quatro patas; andando até o posto, os pés sobem (até
  0,15 m); parado, os quatro pés ficam no chão (o mais longe a menos de 1 mm).

### 135.3 O custo

A prova de carga no Mac (`--prova-carga`, os 16 soldados e as quatro máquinas, 520 insetos vivos e 1.500
carcaças), na vista do drone: a tropa tem 230 malhas e custa 262 chamadas de desenho (na §85.1, antes da junção,
eram umas 1.370 malhas só da tropa, e a tropa com as máquinas dava 3.005 chamadas). O script do trote
(`tropa_patas.gd`, 16 nós) não aparece no quadro (dentro do ruído de ±0,4 ms). O quadro do drone no Mac ficou em
18,5 ms (54 fps) e o do robô em 16,5 ms (61 fps).

### 135.4 Um erro antigo do túnel

A bateria do estágio 4 saiu uma vez com 21 erros de script em `Tuneis._animar`: o laço do ronco do escavador (da
§116) às vezes já foi liberado quando o monte é animado, e a variável com tipo não aceita a instância morta. Agora o
monte só deixa de roncar.

No Mac, depois de tudo: TROPA OK, JOGO OK, ETAPA2 OK, ESTAGIO3 OK, ESTAGIO4 OK, POSTO OK, INICIO OK, ROBO OK,
ANDADOR OK, CACA OK e VEICULOS OK, sem erro de script. As fotos: `--foto-tropa` e `--foto-telas` (a fábrica e a
carta Tropa com os robôs novos).

### 135.5 Falta

- **Jogar:** ver o trote de perto e de longe, a tropa em fila passando pelos portões e a queda.
- **O robô** espera o rascunho dele da versão mais adulta.
- **A H8 e a mente transferida** (§53.4) seguem anotadas; a tropa não depende delas.

## 136. O RECON-01: o robô do jogador pelo rascunho dele (2026-12-06)

O rascunho dele chegou depois da §135, em duas folhas: "UNIDADE EXPLORADORA BÍPEDE (RECON-01) • REDESIGN ADULTO",
com as notas de cada parte, e as quatro vistas (frente, costas, direita e esquerda). O pedido: "com esses rascunhos em
detalhe, frente costas esquerdo e direito, consegue modelar o mais fiel possivel pra usar como nosso robo jogavel?".
As folhas estão em `docs/rascunhos/robo_recon01_dele.jpg` e `docs/rascunhos/robo_recon01_vistas_dele.jpg`.

### 136.1 O modelo

`tools/robo_recon.py` faz o robô no Blender, com as peças de `tools/pecas3d.py`, e o exporta em
`assets/robo/recon.glb` (`-- exportar <glb>`). Com `-- previa <png>`, ele desenha as quatro vistas do rascunho em
projeção paralela, com contorno. O robô tem 1,2 m até o alto da cabeça (1,33 m até a ponta do mastro), antes do porte
do jogo. Tem as mesmas juntas do robô de antes (`robo_v2`), com os mesmos nomes, então a animação, a mira, os jatos e
as poses servem sem mudança: 32 juntas, uma malha por junta com a origem no pivô e 26.364 triângulos. O que vem do
rascunho:
- **A cabeça** é um módulo de sensores: o bloco do meio com a lente grande e a do queixo, os dois blocos dos lados com
  uma lente cada, a caixinha com alça do lado, a faixa laranja e azul do lado direito e a haste curta inclinada para
  trás.
- **O peito** é chanfrado e mais largo em cima. Na placa grande do meio ficam as faixas laranja e azul, as costuras e
  os rebites. Embaixo fica a escotilha cinza com a alça. Em cima, as saídas laranja dos lados do pescoço. Dos lados,
  as portas com a mangueira que desce. A barriga é escura e em gomos.
- **As ombreiras** são grandes, com as faixas laranja e azul do lado de fora.
- **Os braços** têm a junta escura larga do cotovelo e o antebraço com o painel cinza, os riscos azuis e a faixa azul
  do pulso. A mão tem três dedos e o polegar.
- **A mochila** tem a grade, as duas células com ponta laranja e as bolsas com a seta. Dos lados ficam as cápsulas
  com a grade grande e as mangueiras que descem até a cintura. Em cima estão as antenas da direita: a alta é o mastro
  da melhoria da antena. Embaixo, os jatos.
- **As pernas** têm a coxa branca grande (a da esquerda com a faixa laranja), o pistão de trás e a joelheira laranja
  (a da direita com a faixa azul). Na canela ficam os riscos e os amortecedores de trás. A bota tem a sola, o
  calcanhar, os dois dedos e o bocal do jato embaixo.

**A pintura gasta** do rascunho é o shader `scripts/robo_recon.gdshader`. O modelo guarda a posição de cada vértice
com o robô parado nas UVs (UV = x, y e UV2 = z), então a poeira não escorrega quando as juntas giram. Sobre a chapa
creme, a poeira laranja é mais grossa perto do chão e solta em manchas pelo corpo, e pega nas quinas das placas. Por
cima vêm riscos finos. Cada cor pega a poeira de um jeito: o creme por inteiro, o escuro das juntas quase nada.

### 136.2 No jogo

O `ArmaduraVisual.MODELO` agora é o RECON-01 em todo lugar: no jogo, na descida (que carrega o modelo antes), no
robô ao lado da tropa e sentado nas máquinas (`TropaVisual`) e nos nichos da cápsula. Os modelos de antes seguem no
projeto (`robo_v2` é o do vale).
- **As armas do punho** (`armas.glb`, medidas no punho do `robo_v2`) são levadas para o punho do RECON-01. Mirando,
  a pistola sai do pulso direito como antes.
- **As peças das melhorias** (radiador, bocais, asas, barbatanas, amortecedores, antena, farol, células, sensores e
  mira) são levadas junta por junta, do corpo de antes para o novo, com uma escala por junta. A antena acende na
  ponta do mastro da mochila e os lançadores ficam encostados nos lados da mochila.
- **A postura:** parado e andando, o RECON-01 dobra o quadril 9° e o joelho 18°, como nas vistas de lado do rascunho
  (lá a dobra é bem maior).
- **A medida das malhas** (para o robô abaixado ou sentado não afundar no chão) agora usa até 160 pontos por malha,
  guardados por malha: com 26 mil triângulos, medir todos daria um tranco.

### 136.3 As fotos

`--foto-robo` agora tira 14 fotos (`tools/capturas/robo/`): as 12 de antes e mais duas novas, andando no meio da
passada e sentado no chão (a pose da espera).

A folha de comparação é `docs/rascunhos/robo_recon01_comparacao.jpg`: o rascunho dele em cima, as quatro vistas do
Blender no meio e, embaixo, quatro fotos do jogo (de frente, de costas, de lado e em 3/4). As proporções batem: a
bacia fica a 46% da altura, de cima para baixo, nos dois, e as pontas dos dedos a 67% no modelo e 70% no rascunho.

O que ficou diferente do rascunho:
- Nas vistas de lado dele, os joelhos estão bem dobrados. No jogo a dobra é de 9° e 18°, para a passada não mudar.
- As mãos do rascunho são um pouco mais largas e mais escuras.
- A poeira do jogo é mais rala que a do rascunho. Mais forte, parecia camuflagem.

`--foto-pilotado` mostra o robô novo sentado na cabine do andador e de pé ao lado dele.

### 136.4 O custo

O RECON-01 tem 32 malhas com 103 superfícies, ou seja, 103 chamadas de desenho, mais as da sombra. O `robo_v2` tinha
83 malhas com 83 superfícies. Os triângulos passaram de 7.812 para 26.364, pouco para a GPU de qualquer um dos dois
computadores.

A prova de carga no Mac (`--prova-carga`) dá o mesmo quadro de antes, dentro do ruído: o robô em 16,4 ms (61 fps; era
16,5 ms na §135.3) e o drone em 18,2 ms (55 fps; era 18,5 ms).

No Mac, depois de tudo: ROBO OK, JOGO OK, INICIO OK, TROPA OK, ETAPA2 OK, ANDADOR OK, POSTO OK, CACA OK, ESTAGIO3 OK,
ESTAGIO4 OK e VEICULOS OK, sem erro de script. Com as 11 baterias rodando juntas, a da tropa falhou uma vez em "o chama
não queimou": o atirador e o pesado mataram os 14 corredores antes de eles chegarem ao alcance do chama. Sozinha, ela
passa (o chama queimou 7 vezes). Não tem a ver com o robô, que fica a 16 m, do outro lado.

### 136.5 Falta

- **Jogar:** ver o robô novo andando, correndo, voando, mirando e sentado nas máquinas.
- **O voo** (decisão dele, §53.4 e H9): com o RECON-01 os jatos continuam e o robô ainda voa. A pergunta é se ele
  perde o voo ou fica com um voo curto (o pulo, um planar).
- **A H3 do robô** (as mortes animadas: o tranco, os joelhos cedendo, as faíscas e os olhos apagando) esperava o
  rascunho. Agora pode seguir.
- **A build no PC** fica para amanhã, com o resto.

## 137. O RECON-01 com as pernas de lobo, só as armas e o corpo mais leve (2026-12-06)

O que ele disse das fotos da §136:
- "a dobra dos joelhos e pernas esta diferente do modelo que enviei, acho que as pernas é estilo pernas de lobos";
- "remove as aletas, dissipador, asas e outros detelhaes do modelo do fagulha mantendo apenas as armas";
- "o corpo no geral parece pesado demais";
- "roda os testes apenas quando tivermos fechado os pedidos e eu achar que esta bom sem pedir mudancas, rodar todos
  os testes demora".

### 137.1 As pernas de lobo

Nas vistas de lado do rascunho, a perna tem três partes: a coxa desce para a frente até o joelho (a junta escura com
a joelheira laranja na frente), uma haste escura volta para trás até o jarrete, alto atrás, e a placa branca longa
desce para a frente até o tornozelo, embaixo do quadril.

**O modelo** (`tools/robo_recon.py`) ganhou a junta `jarreteE/D` entre o joelho e o tornozelo:
- **O quadril** fica a 0,615 m, o joelho a 0,392 m e 0,108 m à frente, e o tornozelo a 0,085 m, embaixo do quadril.
- **O jarrete** fica a 0,279 m e 0,094 m atrás. A placa dele até o tornozelo é paralela à coxa.
- **A coxa** é a placa branca do quadril ao joelho, mais estreita embaixo, com a faixa laranja na da esquerda, os
  riscos e o pistão atrás. O quadril tem o disco escuro do lado de fora. A joelheira laranja segue a coxa (a da
  direita com a faixa azul).
- **A haste** do joelho ao jarrete tem duas barras escuras e o pistão no meio.
- **A placa do jarrete** tem os riscos na frente, o amortecedor atrás e o bloco escuro do tornozelo embaixo.

**No jogo**, as poses continuam as de perna humana: a passada, o pulo, o pouso, sentado e na cabine das máquinas. O
`ArmaduraVisual._pernas_de_lobo` as converte a cada quadro:
- imagina uma perna humana do comprimento da de lobo parada, metade coxa e metade canela;
- põe o tornozelo onde ela o poria;
- dobra o jarrete o contrário do joelho, como um pantógrafo, para a placa de baixo ficar sempre paralela à coxa;
- com isso sobram só o quadril e o joelho para achar, uma IK de dois braços no plano de lado da perna;
- o pé fica com a inclinação que teria na perna humana.

Parado, a perna fica como no modelo. Andando, a perna da frente avança dobrando o joelho e a de trás dobra no jarrete,
como a de um bicho. O `TropaVisual` (o robô sentado nas máquinas) passa pelo mesmo caminho.

### 137.2 Só as armas

O RECON-01 só veste as armas: as do punho (a pistola, a rajada, o canhão, a precisão e a dupla) e os dois lançadores
nos lados da mochila. As outras peças das melhorias eram do robô do Fagulha e saíram: o radiador, os bocais, as asas,
as barbatanas, os amortecedores, a antena, o farol, as células, o sensor, a mira, as ombreiras da vida e o disco do
escudo. As melhorias continuam valendo no jogo; só não aparecem no corpo.

O filtro fica no `ArmaduraVisual.vestir_melhorias`, por onde todas passam. O remapeamento das peças do robo_v2 para o
corpo novo (`MelhoriasVisual._para_recon`) ficou só com o tronco, onde ficam os lançadores, que se afastaram 2 cm para
fora com a mochila mais estreita. As fotos `--foto-robo` com as melhorias viraram fotos com as armas
(`11_armas_frente`, `12_armas_costas`).

### 137.3 O corpo mais leve

Cada malha encolhe em volta da própria junta (`AFINAR` em `tools/robo_recon.py`), em largura e fundura:

| Parte | Encolhe para |
|---|---|
| Mochila | 86% |
| Ombreiras e braço de cima | 86% de largura, 90% no resto |
| Cotovelo | 88% de largura, 92% no resto |
| Antebraço | 86% |
| Peito | 94% |
| Bacia | 90 a 92% |
| Pés | 90% |

A cintura escura em gomos passou de 22 para 19 cm. A cabeça e as mãos ficaram como estavam, e as pernas já são mais
finas com a haste escura à mostra. São 34 juntas e 34 malhas, com 26.132 triângulos.

### 137.4 As fotos e os testes

`--foto-robo` (14 fotos), `--foto-pilotado` e a folha de comparação
(`docs/rascunhos/robo_recon01_comparacao.jpg`) refeitas com a perna nova. A bateria de testes fica para quando ele
fechar os pedidos.

### 137.5 Falta

- **A opinião dele** sobre a perna, as armas e o corpo, e se precisa mudar mais alguma coisa.
- **O voo** (§136.5) continua esperando a decisão dele.
- **A bateria de testes**, quando ele aprovar, e depois **a build no PC**.

## 138. O robô sem voo: os jatos só no pulo duplo (2026-12-06)

A decisão dele, que a §53.4 e a H9 esperavam: "pode remover o voo, jatos apenas pra pulo duplo". Com as máquinas (o
leve, o andador, o cerco e o caça), o robô voando a 18 m/s chegava antes delas a quase todo lugar. Agora o caça é o
jeito de voar e as máquinas, o de ir longe.

### 138.1 O que mudou no robô

- **O voo está desligado** (`Armadura.pode_voar = false`). Nenhuma entrada leva mais à decolagem, ao voo, ao planar,
  ao parar no ar ou ao freio:
  - segurar o X (o pulo) não decola: o primeiro pulo é só das pernas (1,6 m), sem os jatos estendendo a subida;
  - o Shift no ar (voar) e o F (pairar) não fazem nada;
  - mirar no ar não para o robô: ele mira caindo.
- **O pulo duplo é o único uso dos jatos** (e o arranque da esquiva). Subiu de 9,5 para 11,5 m/s: uns 3 m a mais em
  cima do pulo das pernas, 4,6 m ao todo. Passa por cima do muro da base (as placas a 2,95 m e os postes a 3,45 m),
  que era o que o voo fazia na horda, com o portão fechado.
- **Atira no ar.** Antes, no ar, só atirava parado no voo. Agora atira no pulo e na queda, mirando ou não; no
  mergulho, não.
- **A água:** segurar o X na superfície vira um salto de jato para fora (gasta o pulo duplo), e subir nadando
  rompe a lâmina num pulo, com o pulo duplo ainda guardado. Antes os dois decolavam.
- **Quem põe o robô no ar** (`teleportar` com um estado de voo, como a ejeção do caça no alto) o recebe caindo.
- A lógica do voo fica no código, desligada: o enum, as constantes, as ações "voar" e "pairar" (lidas em vários
  lugares) e os estados que a câmera, o som e o desenho conhecem. Voltar é trocar uma linha.

### 138.2 As linhas do Motor e do Dissipador

As duas linhas da pesquisa (o par da §126) davam peças de voo. Ficaram com o que sobra sem ele:

| Linha | Nível | Antes | Agora |
|---|---|---|---|
| Motor | 1 | bocais largos: arrancada mais rápida | bocais largos: a esquiva vai 25% mais longe |
| Motor | 2 | molas: pula mais alto | molas: pula mais alto e pousa sem tranco (igual) |
| Motor | 3 | asas: no voo, segure para planar | jatos de salto: o pulo duplo sobe uns 40% mais |
| Dissipador | 1 | radiador de aletas: voa mais tempo | radiador de aletas: esfria 50% mais depressa no ar e +7 %/s no chão |
| Dissipador | 2 | células: esfria mais depressa no chão | células: esfria o dobro no chão (igual) |
| Dissipador | 3 | radiador duplo: voa três vezes mais | radiador duplo: os golpes que ele leva esquentam a metade |

A peça nova (`jatos`, "Jatos de salto") tem ícone próprio: dois bocais com a chama. As peças saem do nível da linha
(`Montagem.aplicar`), então um save antigo com as asas passa a ter os jatos sozinho. O par continua: o Motor é o do
salto e o Dissipador, o do calor.

### 138.3 Textos

- A pausa: "{pular} pular (no ar: o pulo duplo, com os jatos)", no lugar de "pular e decolar" e "pairar".
- O menu de ajustes: o ambiente é "o vento e o ronco da descida"; o tremor, "os tiros, as explosões, as máquinas e a
  descida".
- A ficha do zumbidor: "pega quem está no ar, no pulo ou no caça" (ele prefere quem está no ar, §26).
- O projeto do Motor é "esquiva, pulo e pulo duplo"; o do Dissipador, "esfria mais depressa e os golpes esquentam
  menos".
- A foto `08_no_ar` virou `08_pulo_duplo`: o robô subindo com os jatos dos dois pés acesos.

### 138.4 Os testes

O `TesteRobo` trocou o voo e o calor do voo por dois blocos novos:
- **sem voo:** segurar o pulo não decola, o pulo duplo sobe mais de 3,6 m, o F, o Shift e a mira no ar não ligam os
  jatos e, mirando no ar, a pistola atira;
- **calor:** com 99%, o pulo duplo trava o motor; travado, o pulo duplo não sai; esfria e religa.

Não rodaram: a bateria fica para quando ele fechar os pedidos.

### 138.5 Falta

- **Jogar:** o pulo duplo por cima do muro na horda, o tiro no ar, o zumbidor sem o voo e a saída da água.
- **A bateria de testes**, quando ele aprovar o RECON-01 e o robô sem voo, e depois **a build no PC**.

## 139. O RECON-01 mais robusto: pescoço, pernas, pés, atuador do joelho, armas novas e o tiro que espera o braço (2026-12-06)

O que ele disse das fotos da §137 ("Melhorou, mas acho que ainda falta algumas mudanças"), em dez pontos:
1. "as animações do robô parado deixa apenas aquele olha em volta e a que checa a arma";
2. "a cabeça está muito colada ao corpo, a imagem que enviei tem um tipo de pescoço mecânico";
3. "as pernas estão muito magras, adicione alguns detalhes no acabamento pra parecerem mais robustas";
4. "os pés parecem uma chapa reta, coloca ele bipartido e com o detalhe do calcanhar e peito/dedos do pé tocando o
   chão enquanto o meio fica um pouco elevado";
5. "curva um pouco mais esses protetores na frente dos joelhos pra acompanhar mais o rolamento que faz a dobra";
6. "os equipamentos dos ombros e armas estão infantis demais ainda";
7. "o tiro sai antes do braço estar na posição de tiro";
8. "o acabamento no antebraço pode melhorar um pouco pra acompanhar o estilo novo do robô";
9. "falta um pistão na parte da perna seguinte ao joelho, conectada à parte da coxa pra dar sustentação e força pra
   perna mover e saltar. Tem um pistão atrás da coxa mas não parece conectado a nada";
10. "na parte do abdômen coloca mais cor preta nas peças pra dar o estilo do modelo que enviei".

### 139.1 O corpo (`tools/robo_recon.py`)

- **O pescoço (2):** a cabeça subiu 7 cm (`PESCOCO`) e o vão virou um pescoço mecânico:
  - a coluna preta com as vértebras;
  - dois pistões na frente e as mangueiras atrás;
  - a placa de encaixe embaixo da cabeça.
- **A coxa (3):** virou um bloco branco grosso do quadril ao joelho:
  - a placa da frente saltada, com a faixa laranja na da esquerda;
  - a placa de fora com os parafusos e a de dentro escura;
  - os riscos atrás e a mangueira.
- **A placa do jarrete (3):** a "canela" do rascunho ficou mais grossa:
  - a placa da frente com os riscos e as nervuras dos lados;
  - o amortecedor e a mangueira atrás;
  - o bloco escuro do tornozelo embaixo.

  As bochechas cinza do joelho saíram (pareciam chapas soltas). As do tornozelo ficaram escuras e menores.
- **A joelheira (5):** é uma placa curva em volta do eixo do rolamento do joelho (`arco`), que acompanha a dobra. A da
  direita tem as faixas azuis na diagonal.
- **O pé bipartido (4):**
  - o calcanhar com o esporão atrás;
  - o arco escuro no meio, erguido do chão, com a dobradiça dos dedos e o bocal do jato embaixo;
  - dois dedos na frente.

  O calcanhar e os dedos tocam o chão, cada um com a sua sola de borracha; o meio fica no ar.
- **A barriga (10):** cinco gomos pretos, a coluna, dois pistões na frente e placas pretas dos lados. De frente, a
  cintura agora é preta, como no rascunho.
- **As ombreiras (6):** em camadas, de quinas retas:
  - a casca de cima e a lâmina de baixo, com o friso escuro entre elas;
  - a nervura cinza em cima e o friso escuro na borda de dentro.

  As faixas laranja e azul foram para as superfícies novas.
- **O antebraço (8):**
  - de fora, a placa saltada com o painel, as linhas azuis, a faixa e a grade embaixo;
  - de dentro, os dois pistões do punho;
  - dos lados, as nervuras escuras;
  - no punho, a cinta azul e o anel escuro com os parafusos.

### 139.2 O atuador do joelho (9)

O pistão que ficava solto atrás da coxa saiu. No lugar dele há um atuador de verdade, ligando a coxa à haste do
joelho:
- **O corpo** (junta `atuadorE/D`, filha do quadril) fica preso num olhal atrás da coxa, no alto.
- **A haste** (junta `emboloE/D`, filha do joelho) fica presa num olhal na haste do joelho, a 55% do caminho até o
  jarrete, atrás.
- **A cada quadro**, `ArmaduraVisual._apontar_atuadores` aponta um para o outro. As direções de repouso são medidas
  uma vez em `_medir_atuadores`. Quando o joelho dobra, a haste entra e sai do corpo, e os dois ficam sempre
  ligados.

### 139.3 As armas e os lançadores (6)

As armas do punho (`assets/vale/armas.glb`) e os lançadores do robô do Fagulha tinham as bocas coloridas e as formas
redondas. O RECON-01 ganhou as dele, num glb à parte:

```
blender -b --factory-startup -P tools/robo_recon.py -- armas assets/robo/recon_armas.glb
```

Todas são em chapa branca gasta e metal escuro, sem as bocas coloridas:

| Peça | Como é |
|---|---|
| Pistola | O anel escuro com os parafusos, o corpo coberto de chapas brancas com as fendas escuras e a faixa laranja dos lados, o cano com três anéis e o freio de boca |
| Rajada | Seis canos com duas braçadeiras e o eixo, girando em volta do braço (`giro*`) |
| Canhão | O bloco escuro com as chapas brancas, as quatro argolas do recuo, o cano grosso e a boca com quatro respiros |
| Precisão | O cano longo com a camisa e o freio, a luneta em cima e as quatro aletas que abrem perto da boca (`aletas*`) |
| Casulo de mísseis | A caixa blindada com quatro tampas em cima, a placa de fora com os riscos e o aviso, a base que gira e o braço até a mochila |
| Lançador de granadas | Três tubos curtos em feixe com duas cintas, o escudo branco de fora e a culatra escura |

Os nomes seguem o contrato do `MelhoriasVisual`:
- `arma_<nome>_<lado>`, com a `boca_arma*` na ponta;
- `vao_<lado>`, a boca escura do punho quando a mão entra;
- `lanca_misseis` e `lanca_granadas`.

As armas ficam no espaço da luva e saem do punho como antes. Os lançadores ficam no tronco, nos lados da mochila,
inclinados 20° para a frente. São 14.628 triângulos no glb, mas só as peças vestidas aparecem.

`MelhoriasVisual._instanciar_armas` escolhe o glb pelo robô. `_lancador_recon` tira o lançador do glb e o prende no
tronco. A arma dupla (uma em cada punho) usa a mesma pistola.

### 139.4 O tiro espera o braço (7)

Antes, o tiro saía no quadro do aperto, com o braço ainda subindo. Agora o `Tiro` pede a pose e espera o braço:
- **`ArmaduraVisual.braco_pronto(esquerda)`:** o braço está na pose de tiro, o ombro a menos de 15° do alvo e a arma
  pelo menos 90% fora do punho.
- **`Tiro._aprontar`:** liga o `atirando` (que levanta o braço) e espera até o braço ficar pronto, por no máximo 0,35
  s (`PRONTO_MAX`). Depois disso atira de qualquer jeito, para um braço preso numa pose estranha não travar o tiro.
- **Mirando com o L2**, o braço já está na pose, e o tiro sai na hora.
- **Vale para** a arma de sempre, o braço esquerdo da dupla, o arco e as chamas. O tiro carregado do canhão
  continua como era: carrega enquanto o braço sobe.
- **O aperto é guardado** enquanto espera, então um toque curto no gatilho não se perde.

### 139.5 As animações do robô parado (1)

O sorteio da `Espera` ficou só com `olhar` (olha em volta) e `arma` (confere a arma). O cochilo também saiu
(`Espera.cochila = false`). As outras animações continuam no código: o rascunho as força pelo nome (`forcada`), e
um robô que volte a pedi-las só precisa mudar a lista `SORTEIO`.

### 139.6 Números

| | §137 | §139 |
|---|---|---|
| Juntas (vazios) | 34 | 38 (+ `atuadorE/D` e `emboloE/D`) |
| Malhas do corpo | 34 | 38 |
| Triângulos do corpo | 26.132 | 37.892 |
| Armas e lançadores (`recon_armas.glb`) | – | 14.628 (só as vestidas aparecem) |

O corpo ainda é um só robô na tela, e o B1 (§84) mostrou que a GPU não sofre com isso. A conferir no PC na build.

### 139.7 As fotos e os testes

- **`--foto-robo`:** 21 fotos agora:
  - a perna de perto, de lado (`04_pernas_lado`) e andando (`11_andando_pernas`);
  - os lançadores de perto (`15_lancadores`);
  - cada arma do punho com o braço na pose de tiro (`16_arma_pistola` a `19_arma_precisao`).

  A câmera dessas últimas usa a frente de verdade do robô (`visual.rotation.y`).
- **A folha de comparação** (`docs/rascunhos/robo_recon01_comparacao.jpg`) foi refeita: o rascunho dele em cima, as
  quatro vistas, e a perna, o rosto e a rajada de perto.
- **O `TesteRobo`** ganhou uma conferência: logo depois do aperto, com o braço ainda embaixo, não sai tiro, e 0,4 s
  depois sai um. As esperas da pistola, da dupla e da precisão passaram de 0,1 para 0,4 s.

Os testes não rodaram: a bateria fica para quando ele fechar os pedidos.

### 139.8 Falta

- **A opinião dele** sobre o pescoço, as pernas, os pés, o atuador, as armas e o tiro.
- **Jogar:** sentir a espera do braço no tiro sem mirar (até 0,35 s) e ver se o atuador acompanha bem a passada e o
  pulo.
- **A bateria de testes**, quando ele aprovar o RECON-01 e o robô sem voo, e depois **a build no PC**.

## 140. O modo de teste com tudo liberado e a build no PC (2026-12-07)

O pedido dele: "envia uma build pro pc, coloca todas as construções, veículos e tropa liberado pra eu testar".

### 140.1 O modo de teste

`Jogo.tudo_liberado` libera tudo sem mexer no save:
- **A pesquisa:** `Pesquisa.aberto` dá todos os projetos como abertos. Isso inclui:
  - os prédios, com os que os marcos trazem (a torre antiaérea, o sensor sísmico e a torre pesada);
  - as armas da Forja e as linhas do cilindro;
  - a tropa: o antiaéreo, o de chamas e o Comando, que sobe o teto para 16.
- **As máquinas:** saem da fila (`maquina_liberada`, `linhas_maquina`). A carta Máquina oferece o leve, o andador,
  o cerco e o caça desde o começo. O drone continua montando uma de cada vez.
- **O metal e a biomassa:** nunca ficam abaixo de 1.500 e 300 (`TESTE_METAL`, `TESTE_BIO`, no `Partida._process`).
  Sempre sobra para comprar.
- **O aviso:** ao entrar no jogo, uma notícia na esquerda: "modo de teste: tudo liberado".

**Como liga:**
- o arquivo `user://tudo_liberado` (no PC, ao lado do save, para o jogo aberto pela Steam), ou `--tudo-liberado`;
- nunca nas baterias, nas fotos e nas provas.

Como nada disso vai para o save, apagar o arquivo devolve a partida como era. Os projetos comprados com crédito, as
máquinas já feitas e o metal juntado continuam.

### 140.2 A build no PC

A build Linux foi para `~/Games/RelatorioFinal`, com o arquivo do modo de teste na pasta de dados do jogo. O save foi
copiado antes para `~/Builds/relatorio-final/save-<data>`. A bateria de testes não rodou: fica para quando ele fechar
os pedidos.

### 140.3 Falta

- **Jogar:** o RECON-01 da §139, o robô sem voo da §138, os prédios, as máquinas e a tropa.
- **Para voltar ao normal:** apagar `tudo_liberado` da pasta de dados do jogo
  (`~/.local/share/godot/app_userdata/Fagulha- Relatório Final/`).

## 141. A mecânica do RECON-01 andando, correndo e pulando (2026-12-07)

O pedido dele: "melhora os movimentos do robo, falta mecânica funcionando nas peças enquanto caminha, corre e salta".

### 141.1 As peças que trabalham

Cada pistão é um par de juntas no `recon.glb`: o corpo `pc_<nome>` e a haste `ph_<nome>`. A cada quadro, uma aponta
para a outra (`_apontar_atuadores`). A haste entra e sai do corpo quando a junta dobra. Quando o pistão tem mola
(`pm_<nome>`), ela encolhe e estica junto.

- **Pernas:**
  - a haste de baixo, do joelho ao jarrete;
  - o amortecedor do tornozelo, do jarrete ao calcanhar, com a mola laranja. Ele fica atrás da placa do jarrete
    (`ATRAS_AMORT`), e a mola encolhe a cada pisada e no pouso;
  - o olhal dele, em cima do calcanhar.
- **Barriga:** dois pistões, da bacia ao tronco, que abrem e fecham quando o tronco inclina.
- **Pescoço:** dois pistões, do tronco à cabeça.
- **Braços:** o tríceps, do ombro ao cotovelo, com o olhal no cotovelo.
- **Dedos dos pés:** são uma junta (`pontaE/D`) que dobra sozinha:
  - no chão, ficam retos quando o calcanhar sobe e o pé empurra;
  - no ar, pendem 12°;
  - chegando ao chão, se erguem para pisar.
- **Antenas:** as das costas (`mastro`, e a curta nova `mastro2`) e a da cabeça (`mastro3`) são molas. Cada ponta
  persegue a direção rígida com atraso e balança na passada, na corrida, no pulo e no pouso (até 32°).

`AFINAR_PIVO` faz as peças novas, separadas de malhas já afinadas, encolherem em volta da junta de antes. O modelo
ficou com 65 juntas, 63 malhas e 43.076 triângulos.

### 141.2 O peso da máquina

- **A passada:** cada pisada afunda a bacia num tranco curto e o tronco acena junto. O tronco pende para o lado do pé
  de apoio. Correndo, o tranco é maior e o balanço, menor.
- **O pé de lobo:** andando e no ar, a inclinação do pé fica entre 25° para cima e 40° para baixo (`PE_SOBE`,
  `PE_DESCE`). A perna humana de trás, convertida, deixava o pé pendurado em pé. Sentado, abaixado, em pane,
  levantando e no pouso, o pé fica livre.
- **O pulo:** a pose segue a velocidade de subida (`_pose_do_pulo`):
  - saindo do chão: as pernas esticadas e os pés apontados, os pistões todos abertos;
  - no alto: as pernas encolhidas;
  - caindo: as pernas esticando para o chão e os braços abertos;
  - no pulo duplo, enquanto os jatos empurram: as pernas juntas e esticadas, os pés para baixo.
- **O pouso:** todo pouso dá um tranco nas pernas, que encolhem e voltam como uma mola (`_tranco_do_pouso`), até no
  pulo pequeno. A força vem da velocidade da queda. Os amortecedores encolhem junto.

### 141.3 O filme de conferência

`--filme-robo` grava (com o Movie Maker do Godot, `--write-movie`) um roteiro: parado, andando, correndo, parado,
pulo, pulo duplo, correndo e pulando. Ele grava duas vezes: de longe e as pernas de perto. A câmera fica de lado e
sobe com o pulo, sem entrar no morro. A animação de conferência ficou em `tools/capturas/robo_141.webp`.

### 141.4 Falta

- **Jogar:** ver se o peso da passada e o tranco do pouso ficaram bons no controle (não só no filme).
- **A bateria de testes:** quando ele fechar os pedidos do robô.

## 142. A arma de perto do RECON-01: a folha 2D com três caminhos (2026-12-07)

O pedido dele: "a arma de ataque próximo também não parece ter o estilo atual do jogo, vamos reimaginar ela".

Hoje a arma de perto é a espada de laser: uma cápsula de luz azul de 0,8 m que acende no punho direito
(`ArmaduraVisual._lamina`). É a única peça de ficção num robô de obra. O golpe é um arco de 160° com 1,4 m de
alcance, no quadrado (X no teclado), só no chão (`Tiro._espada`, `Arsenal.ESPADA`).

Pela regra do rascunho 2D antes do 3D, a folha `tools/capturas/rascunho2d_arma_perto.png`
(`python3 tools/rascunhos_2d.py arma_perto`) tem três caminhos. Cada um aparece guardado e no golpe, no antebraço de
lado, e com o alcance visto de cima.

- **A. Facão térmico dobrável:**
  - uma folha de aço de 0,6 m deitada em cima do antebraço;
  - uma dobradiça com motor no pulso a vira 180° para a frente do punho;
  - o fio esquenta até o laranja das faixas do robô.
  - Jogo: igual ao de hoje.
- **B. Bate-estaca de pulso:**
  - um pistão embaixo do antebraço dispara uma estaca de aço 0,5 m;
  - o cilindro recua, sai vapor, o cartucho vazio voa e o tambor gira.
  - Jogo: muda para uma estocada reta (cone de 25°, 2 m), com mais dano num alvo só e um empurrão.
- **C. Serra de disco:**
  - um disco dentado de 0,34 m guardado de lado no antebraço, sob a capa;
  - um braço curto o leva para a frente da mão, ele acelera e varre em arco com um leque de fagulhas.
  - Jogo: quase igual ao de hoje, com 1,6 m de alcance.

**Falta:** a escolha dele. Depois vêm o 3D no `robo_recon.py` (o modo `armas`), a animação no `ArmaduraVisual` e os
ajustes no `Arsenal`.

## 143. O RECON-01 mais magro, com arma de verdade na mão: a folha 2D (2026-12-07)

**A ideia dele:** abandonar as mãos que entram no antebraço para a arma sair. Em vez disso, armas convencionais com
gatilho, carregador e munição física. As armas viriam do pacote "Sci-Fi Modular Guns" da Quaternius e as animações,
da Mixamo. Depois: "acho que vamos precisar mudar o modelo do robô então, pra ele ser mais magro, talvez uma forma
mais ágil que uma arma possa ser usada de forma esperada".

### 143.1 O que foi conferido

- **As armas da Quaternius:**
  - 78 modelos (armas montadas e peças soltas), em glTF, FBX, OBJ e Blend, sem textura e sem animação;
  - licença CC0;
  - pelas fotos, branco e cinza com laranja, quase a paleta do RECON-01. A pintura gasta do robô cabe nelas.
- **As animações da Mixamo:**
  - o FAQ da Adobe diz que são grátis com uma conta Adobe, livres de royalties em jogos comerciais, e só para
    humanoides de duas pernas;
  - o FAQ não fala em redistribuir os arquivos crus. Como o repositório é público, os FBX ficam fora do git até isso
    ser conferido nos termos.
- **O Godot 4.7:** tem `Skeleton3D`, `BoneMap` e `SkeletonProfileHumanoid` (o retarget), `TwoBoneIK3D` (prender as
  mãos na arma), `AimModifier3D` (mirar) e `SpringBoneSimulator3D`.
- **O robô de hoje:** não tem esqueleto (são 128 nós sem nenhum `Skeleton3D`). Para usar a Mixamo, ele precisa virar
  um esqueleto com as peças presas nos ossos.

### 143.2 As proporções

No RECON-01 de hoje:
- **Ombros:** a distância de um ombro ao outro é 35% da altura (num corpo humano, 18%).
- **Mãos:** são cerca de 50% maiores que as de uma pessoa na mesma escala.
- **Consequência:** a animação humana e as armas de um pacote feito para gente pedem muita correção.

### 143.3 A folha

`tools/capturas/rascunho2d_recon_magro.png` (`python3 tools/rascunhos_2d.py recon_magro`) mostra o de hoje e três
corpos, de frente (com a cota de ombro a ombro) e de lado, mirando um fuzil de 1,3 m (um fuzil humano na escala 1,44
do robô de 2,6 m). Todos ficam com a cabeça de sensores, a pintura, a mochila e as pernas de lobo.

- **M1, o atleta:** ombros a 19%, peito e ombreiras pequenos e cintura fina. A animação humana cai quase sem correção.
- **M2, o blindado enxuto:**
  - ombros a 22%;
  - as ombreiras grandes ficam presas no peito, por cima da junta. Assim a silhueta pesada do rascunho dele fica, mas
    o braço mexe como o de gente;
  - braços um pouco mais longos.
- **M3, o batedor:**
  - ombros a 17%, braços e pernas longos;
  - a espinha à mostra e placas só no peito, no antebraço e na canela;
  - a mochila menor e mais alta.

**Para os três:**
- **O antebraço:** é o do rascunho dele, maciço e blindado, com o painel cinza e os riscos azuis, a faixa azul do
  pulso e o pistão por dentro.
- **A mão:** tem três dedos e polegar, com duas juntas em cada dedo. O indicador vai ao gatilho.
- **Onde as armas ficam:** o fuzil fica preso na mochila, em diagonal, e a pistola no coldre da coxa direita. Os
  lançadores dos ombros continuam.

### 143.4 Falta

- **A escolha do corpo.**
- **Depois:**
  - o modelo novo no `robo_recon.py`, já como esqueleto;
  - as armas do pacote com a pintura do robô;
  - as mãos presas por IK, a mira, o recuo, a cápsula e o carregador;
  - a munição e a recarga no `Arsenal`. Fica a decisão dele sobre o calor: sai de vez ou fica só nas armas de
    energia.
- **A arma de perto (§142):** com mão de verdade, ela pode ser segurada na mão. A folha dela é revista junto.

## 144. O RECON-01 leve, de pernas de gente, com duas armas nas costas: a folha 2D (2026-12-07)

O pedido dele:
- **A referência:** "vamos usar o modelo do filme Chappie como referência pro nosso robô (ele parece ser do tipo
  leve, batedor ou algo assim)".
- **O andar:** "tudo bem mudar a forma de andar pra ser mais próximo de humano, mas sem perder o peso de um robô".
- **As armas grandes:** duas nas costas, "presas magneticamente ou com algum dispositivo mecânico", para trocar entre
  uma e outra ou guardar as duas.
- **A pistola:** fica na perna direita, como na §143.

Do filme saem as proporções, as juntas à mostra e as placas por cima. A cara e as antenas dele, que são o desenho de
outro, não entram. Ficam a nossa cabeça de sensores, a pintura e a mochila.

Com pernas de gente, as pernas de lobo da §137 saem, e a mecânica das pernas da §141 é refeita nelas: os pistões, o
amortecedor, os dedos e o tranco do pouso. O andar e a corrida da Mixamo passam a servir também, mais lentos e com o
tranco por cima.

### 144.1 A folha

`tools/capturas/rascunho2d_recon_leve.png` (`python3 tools/rascunhos_2d.py recon_leve`). Na faixa de cima, três
corpos, de frente (com a cota de ombro a ombro e a pistola na coxa direita) e de lado, andando:
- **L1, o patrulheiro:** ombros a 18% da altura, a espinha à mostra na cintura e placas finas por cima das juntas. É
  o mais perto da referência.
- **L2, o operário:**
  - um pouco mais largo (21%), com a barriga blindada e as botas grandes;
  - os pistões laranja nas canelas mostram o peso de máquina.
- **L3, o corredor:**
  - o mais esguio (17%), com braços e pernas longos e placas mínimas;
  - o tronco inclinado para a frente.

Na faixa de baixo, três jeitos de levar as duas armas grandes nas costas, guardadas e trocando. O corpo aparece em
cinza para o suporte se destacar:
- **C1, placas magnéticas em X:**
  - as armas cruzadas na mochila;
  - uma sai por cima do ombro direito e a outra pela cintura, como espada nas costas;
  - não tem peça móvel.
- **C2, disco giratório:**
  - um disco com duas travas no meio da mochila, com as armas em pé, coronha para cima;
  - na troca, o disco gira 180° e põe a escolhida atrás do ombro direito.
- **C3, braço de entrega:**
  - um braço curto de duas juntas, com as armas deitadas uma sobre a outra;
  - na troca, ele leva a escolhida para o lado e entrega o cabo na mão, na cintura.

**O andar:** de gente, com o pé inteiro no chão, mas com peso. A passada é mais curta e firme, a bacia afunda a cada
pisada, os braços balançam pouco e o tronco quase não gira.

### 144.2 Falta

- **A escolha dele:** um corpo (L1, L2 ou L3) e um suporte (C1, C2 ou C3).
- **Depois:**
  - o modelo novo no `robo_recon.py`, já como esqueleto humano (para a Mixamo);
  - as pernas de gente com a mecânica da §141;
  - o suporte das costas, a pistola na coxa, as mãos presas por IK e a munição.
- **Antes:** a arma de perto (§142) é revista com a mão de verdade.

## 145. O L1 com o disco C2: o RECON-01 novo no jogo (2026-12-07)

A escolha dele na folha da §144: "l1 com c2". O corpo é o **L1, o patrulheiro**, e o suporte das costas é o **C2, o
disco giratório**. O modelo novo está em `tools/robo_recon.py` (que gera `assets/robo/recon.glb`), já no jogo, com a
pintura de poeira, a mecânica da §141 e as poses de sempre (mirar, pular, sentar, a espera).

### 145.1 O corpo

- **As proporções:** as do robô batedor da referência, com ombros a 18% da altura e braços e pernas de gente. Com o
  porte de 0,48 ele tem 1,25 m, como antes.
- **As juntas escuras à mostra:** a espinha na cintura, as vértebras, os motores do quadril e as bolas dos ombros. Por
  cima ficam placas brancas finas, com as faixas laranja e azul.
- **O que é nosso e ficou:** a cabeça de sensores (as lentes do LiDAR, os blocos dos lados, a haste com a antena), a
  mochila com as grades, as mangueiras, as duas antenas e os jatos das costas. A cara e as antenas da referência não
  entram.
- **As pernas de gente:** a perna de lobo da §137 saiu. A mecânica da §141 foi refeita nelas:
  - o pistão atrás do joelho;
  - o amortecedor laranja da canela, que encolhe;
  - a joelheira laranja;
  - o pé bipartido (o calcanhar, o arco escuro e os dedos que dobram);
  - o jato do pé debaixo do arco.
- **O antebraço:** pelo rascunho dele (`docs/rascunhos/robo_recon01_dele.jpg`). É de bloco, com o painel de fora, as
  linhas azuis, a pulseira azul e dois pistões finos por dentro do punho.
- **O tamanho:** o modelo tem 38,9 mil triângulos e 163 nós (as armas da mochila estão em `recon_armas.glb`).

### 145.2 A mão

- **Os dedos:** três dedos e o polegar, cada um com duas falanges. O indicador vai na frente: é o do gatilho.
- **A palma:** escura, olhando para o corpo, com a placa branca nas costas da mão e a barra dos nós.
- **As poses** (`ArmaduraVisual._maos`, misturadas suave):
  - **solta,** de pé ou andando;
  - **aberta,** durante o saque;
  - **no cabo,** com o indicador esticado no gatilho e o polegar do outro lado;
  - **punho fechado,** na mão esquerda quando atira com ela;
  - **apontando,** no estudo △.

### 145.3 A pistola no coldre da coxa direita

- **O coldre:** preso na coxa direita (ele anda com a perna), com a aba laranja. O cabo fica para cima, onde a mão
  cai com o braço parado.
- **O saque:** ao mirar ou atirar com a direita, o braço desce um pouco (4° e 3° no ombro) e a mão fecha no cabo. Leva
  0,16 s no máximo, menos se a mão já estava em cima. Então a pistola passa do coldre para a mão e o braço sobe
  apontando.
- **O tiro:** espera a pistola na mão, pela mesma regra da §139 (`Tiro.PRONTO_MAX`, 0,35 s). A bala sai da boca da
  pistola (`boca_pistola`).
- **Guardar:** sem mirar nem atirar por 2,5 s, a mão leva a pistola de volta ao coldre e solta.
- **A espera:** quando o robô fica parado, ele também saca a pistola, confere e guarda.

### 145.4 As duas armas nas costas, no disco

- **O disco:** fica no meio da mochila, com o aro laranja e o cubo. A barra dele leva as duas travas.
- **As armas:** ficam em pé, com a coronha para cima. As garras de cada trava abraçam a arma entre a mira e a
  proteção do cano.
  - **Na trava esquerda, a pesada:** tem o tambor e a alça de carregar.
  - **Na trava direita, o fuzil:** tem o carregador reto.
- **O desenho das armas:** convencionais, com coronha cinza, cabo, gatilho, a caixa branca com as faixas, a mira com
  lente, a proteção do cano com fendas, a empunhadura da frente, o cano e o freio de boca. O cabo e o carregador ficam
  para fora; o topo da arma fica para dentro, contra a mochila.
- **A troca:**
  - as duas travas estão em fundos diferentes (a esquerda 3,5 cm mais atrás), para as armas passarem uma pela outra
    quando o disco gira 180°;
  - o giro em si (o disco e as travas ao contrário, como roda-gigante) ainda não está animado: hoje as duas só ficam
    guardadas.
- **Os lançadores:** os de mísseis e granadas da mochila subiram para cima dos ombros, para não bater nas coronhas.
- **As armas do punho:** a rajada, o canhão e a precisão, que saíam do antebraço, não aparecem mais no L1.

### 145.5 O andar de gente, com peso

A folha pedia uma passada mais curta e firme. No jogo, porém, o robô anda a 3 m/s. Para um robô de 1,25 m, isso com
passada curta faz o pé bater 5 vezes por segundo, o que lê como um bicho leve correndo. Por isso, no L1:
- **A passada:** fica 30% mais longa andando (10% correndo) e mais lenta, cerca de 4 pisadas por segundo. O pé passa
  mais tempo no chão.
- **A perna de trás:** sobe 32% menos andando (10% correndo). Ela passa baixa, quase arrastando, sem o chute alto da
  foto de antes.
- **Os braços e o tronco:** os braços balançam 30% menos e o tronco gira 40% menos.
- **A bacia:** afunda 40% mais em cada pisada (o tranco dos amortecedores da §141).

### 145.6 As fotos e o filme

`--foto-robo` tira as 21 fotos de sempre. As do fim agora mostram as armas do L1:
- a pistola na mão e a mão de perto;
- a pistola no coldre;
- o disco das costas.

As antigas armas do punho ficaram em `_fotos_punho` para o modelo de antes. A folha está em
`tools/capturas/robo_folha.png`. O filme é `--filme-robo`: andar, correr e pular, de longe e com as pernas de perto.

### 145.7 Falta

- **A troca no disco:** o giro de 180° com as travas ao contrário.
- **Sacar as armas grandes:**
  - a mão direita tira a escolhida por cima do ombro direito;
  - a esquerda vai na empunhadura da frente (IK das duas mãos).
- **Os modos de arma:** ligar os do jogo (rajada, canhão, precisão, dupla) à pistola, ao fuzil e à pesada.
- **A munição e a recarga:** o carregador sai e entra no `Arsenal`.
- **A arma dupla:** a segunda pistola, na mão esquerda.
- **A espada:** com a pistola na mão.
- **A arma de perto** (§142), revista com a mão de verdade.
- **As decisões dele:**
  - as armas e animações de fora (Quaternius, Mixamo) dependem de ele baixar ou autorizar;
  - fica para ele jogar e dizer se o andar está pesado o bastante.

## 146. A virada para a missão da defesa do posto (2026-12-07)

Ele disse, depois da §145: "a movimentação do robô ficou boa. mas [...] não está divertido de se jogar, ainda
parece feio e amador demais". As referências dele são a cena do filme Tropas Estelares de soldados defendendo uma
base contra milhares de insetos, e o Helldivers 2, com o jogador enfrentando hordas. O jogo não lembra nenhuma das
duas.

A resposta é parar de abrir frentes e fazer uma missão só, de uns 10 minutos: a defesa de um posto à noite, até ela
ser divertida e bonita. O plano está em `docs/PLANO-DEFESA-DO-POSTO.md`, com:
- o que falta e o que fica, pelo levantamento do código;
- as três frases-guia:
  - a horda é uma parede;
  - cada tiro pesa;
  - segurar a linha, junto;
- o lugar e o roteiro da missão;
- as etapas M0 a M6, cada uma com uma build que ele joga e julga;
- o que fica congelado;
- as decisões dele (D1 a D6), com a minha recomendação.

O envio da build da §145 para o PC foi parado a pedido dele. A build está exportada em `build/linux`, mas não foi
para o PC.

## 147. As decisões dele e a M1: o lugar da missão, em cinza, à noite (2026-12-07)

Ele aceitou as recomendações da §6 do plano, menos a altura do robô: "acho que podemos aumentar pra 1.70m ou dar a
impressão de que os 1.25m do robô é mais alto". Ficou assim:
- **D1:** robôs da tropa no muro.
- **D2:** os insetos perdem patas e racham.
- **D3:** pacotes livres de arte, com o ok dele a cada download.
- **D4:** pacotes livres de som de tiro, do mesmo jeito.
- **D5:** o robô vai a 1,70 m. Os insetos comuns encolhem, para o alto do corpo ficar perto de 1,2 m; os grandes ficam
  como estão.
- **D6:** a missão é um modo à parte; o jogo grande fica congelado.

### 147.1 O robô de 1,70 m e os insetos menores

- `CenaRobo._configurar_robo`: `Armadura.porte = 1,70 / ArmaduraVisual.ALTURA_ALVO` (0,654; era 0,48, 1,25 m). A
  cápsula, o modelo e a câmera vêm do porte.
- `EnxameNo.TAMANHO` multiplica a `escala` de cada espécie no `definir_corpo`: corredor 0,8, saltador 0,82, zumbidor
  0,85, cuspidor 0,82, rastejador 0,85, ferrão 0,8, escavador 0,82, vespa-bomba 0,9. O couraçado e a matriz ficam em
  1. O raio de colisão acompanha a escala.
- As fotos da escala estão em `tools/capturas/robo/20_escala.png` e `21_na_tela_do_jogo.png`.

### 147.2 A M0

O "antes" são as fotos e o filme da §145 (`tools/capturas/robo/` e `robo_145.webp`). Faltam as 5 a 10 imagens ou
trechos dele.

### 147.3 A M1: o modo Missão

- **A entrada:** no menu, **Missão: a defesa do posto** (logo depois de Novo jogo), ou `--missao`. Ela não grava nem
  mexe no save. Morreu, ou a nave chegou: o pulo começa a missão de novo (a cena recarrega).
- **O lugar** (`Mundo.da_missao()`, semente 4747, deserto):
  - um platô de uns 100 m em volta do posto, na altura 0;
  - o vale ao norte (-Z), que desce e alarga até a crista, a 215 m;
  - fora disso, morros de 20 a 68 m.

  O enxame só anda no platô e no vale: `Mundo.aberto_na_missao` fecha o resto como a serra.
- **O posto** (`Missao._montar_posto`), já pronto e com energia de graça:
  - um muro em quadrado de 60 m, com o portão no meio do lado norte;
  - quatro torres leves nos cantos, duas pesadas atrás do portão e duas antiaéreas perto do módulo;
  - duas rampas por dentro do muro norte, até o alto dele.
- **O muro da missão:** o alto é uma passarela contínua, sem os pilares do meio do trecho reto. Tem um parapeito de
  0,85 m do lado de fora, com uma lâmpada a cada 8 m. No jogo grande o muro não muda.
- **A noite:**
  - céu escuro com estrelas;
  - a lua atrás de quem olha o vale, para ele ficar de frente para a luz;
  - névoa baixa e névoa de volume, que mostra os fachos;
  - quatro holofotes: os dois do portão seguem o bando (`mais_denso`), os dois dos cantos rodam em volta dele e,
    sem bando, os quatro varrem o vale;
  - sinalizadores que acendem a 70 m e descem devagar sobre o bando, um a cada 7 s, até quatro.
- **A horda:** sete ondas, de 12 s a 500 s, uns 4.400 insetos. Nascem atrás da crista, a 300 m, e vêm direto pelo
  vale (`investir`, sem a espera em arco).
- **A tela:**
  - "A NAVE CHEGA EM m:ss", com os mortos e quantos estão no vale;
  - na chegada, "A NAVE CHEGOU" e os mortos.

  Ficam fora as ordens da nave, as dicas do jogo grande, o escâner e os fiapos de areia.
- **A câmera:** com o robô no alto do muro (ou na rampa, já alto), ela sobe 0,8 m e recua 1,8 m (`CameraVoo.no_muro`).

### 147.4 As fotos e as contas

`godot --path . -- --foto-missao` tira 13 fotos em `tools/capturas/missao/`. A folha sai com `python3
tools/folha_telas.py missao`, em `tools/capturas/missao_folha.png`. As fotos:
- o lugar parado;
- a subida pela rampa até a passarela;
- três ondas juntas (510 insetos) com o tempo 4 vezes mais rápido: o bando na crista, no meio do vale e no portão.

As contas, no Mac:
- **Fora do vale:** 0 insetos.
- **A rampa:** leva ao patamar (y 2,98) e à passarela (y 2,93).
- **Fps:** 75 parado, uns 58 com 430 vivos no vale e 75 com a pilha no portão (já com poucos vivos).
- **As torres:** matam quase todos antes do muro (das 510, umas 490), mas a pilha ainda derruba o portão. A M2 traz
  mais insetos e a pilha; a força das torres se acerta no roteiro (M6).

### 147.5 O que fica para as próximas etapas

- **Os sinalizadores:** por ora caem sozinhos; o robô chamar é da M4.
- **O fogo das explosões no chão:** é da M3.
- **A névoa:** deixa a vista de cima cinza e a crista apagada a 230 m. A luz final é da M5.
- **No modo de fotos,** o robô às vezes fica parado no ar logo depois de montar. No jogo ele pousa no muro em 1 s
  (y 2,93); a foto põe o robô de novo antes de começar.

**Ele julga:** o tamanho do lugar, a altura do muro (2,95 m, mais o parapeito), a distância da crista (215 m) e a câmera.

## 148. A virada para a sonda: o andador que estuda o planeta e segura a horda (2026-12-07)

Depois de jogar a M1, ele disse: "gostei da temática escura, mais adulta. Gostei muito da horda grande." E pediu
para discutir antes de mexer em qualquer coisa: pensava em "abandonar a ideia de robô humanoide, defender sempre o
mesmo lugar".

### 148.1 A ideia dele

- A Terra manda naves para vários planetas; cada uma solta o equipamento de uma base autônoma, para estudar o
  planeta. A base pousa num lugar sorteado, solta robôs operários que buscam recursos sozinhos e nunca é atacada.
- O jogador é um robô aranha estilo sonda, a partir do andador, sem cabine: "ele por si só é o robô". As pontas das
  patas mais finas, de inseto, sem garras completas.
- Estudar um lugar solta uma mini sonda do corpo, que voa em volta escaneando. As criaturas se sentem ameaçadas e
  atacam em hordas; a sonda segura a posição e protege o drone até o fim.
- Os lugares ficam longe uns dos outros, variam o tempo e os inimigos, não têm ordem, e alguns são fortes demais
  para o nível do jogador. Dia e noite passam; alguns lugares só aparecem de dia ou de noite.
- As lutas tensas e assustadoras; a exploração com paz e contemplação.
- As armas se abrem com experiência (começa com uma metralhadora rotativa). O botão da vista do drone mostra o robô
  de lado com as melhorias; o custo é só experiência; drones de manutenção vêm instalar.
- O corpo morre: a carcaça fica e o drone volta à base para um corpo novo. O drone morre: acaba a partida.

### 148.2 A conversa e as respostas

Propus, e ele não recusou: o drone é a mente da sonda (a "fagulha"); cada espécie tem um papel contra o drone;
segurar, não limpar; chamar o drone de volta para fugir; o perigo lido de longe; melhorias só fora da luta; um
protótipo em cinza do ciclo antes de arte. As respostas dele:

- **O que fica quando o drone morre:** "Fica e abre coisas": o que já foi enviado à Terra abre coisas na próxima
  partida.
- **O robô:** "vamos usar o robô andador, mas as pontas das patas você deixa como essa imagem que enviei". A imagem
  está em `docs/referencias/pe_sonda.png`: a perna afina e termina num bloco retangular cor de ferrugem.
- **A exploração:** quase sempre em paz, com sinais no caminho, e um bando pequeno de vez em quando, só à noite.
- **A partida:** "um planeta por partida. Novo jogo recomeça em outro planeta ou se o jogador perder e quiser
  recomeçar em outro planeta."

### 148.3 O plano

`docs/PLANO-SONDA.md`, com as etapas P0 a P6: a virada (P0), o ciclo em cinza (P1), o corpo da sonda e o drone
(P2), as melhorias e os drones de manutenção (P3), dia e noite (P4), a calma (P5) e o arquivo da Terra com o fim do
planeta (P6). O plano da defesa do posto para na M1. O estado de antes fica na marca `antes-da-sonda` do git.

## 149. A P1 da sonda: o ciclo em cinza e as patas novas (2026-12-07)

A primeira etapa do `docs/PLANO-SONDA.md` que dá para jogar: o ciclo inteiro (andar, estudar, segurar a horda,
fugir, melhorar, morrer) com o que já existia, sem arte nova, para saber se é divertido. Junto, as patas que ele
pediu, que eram da P2.

### 149.1 As patas

A ponta de cada pata da sonda segue a imagem dele (`docs/referencias/pe_sonda.png`): no tornozelo, um cilindro
escuro; a perna desce numa viga do casco que afina (de 0,20 × 0,24 m para 0,15 × 0,18 m), com um rasgo escuro na
face de fora; uma junta escura; e um bloco retangular cor de ferrugem que pisa no chão. Sem garras. O cerco segue
com as garras dele.

- `tools/pecas3d.py` ganhou o material `ferrugem`; `tools/andador.py` faz o pé novo só no andador.
- `assets/armaduras/andador.glb` refeito: 33 peças, 19.965 faces.

### 149.2 Como se joga

- **No menu:** "Sonda: o protótipo" (ou `--sonda`). A partida sorteia um planeta; a base fica no meio do mapa com os
  coletores trabalhando sozinhos. O Novo jogo antigo e a Missão seguem no menu.
- **A sonda** é o andador, por dentro, sem sair dele: anda, corre, a metralhadora no gatilho e a pancada.
- **Os lugares** são os que o planeta já tinha (ossadas, poças de resina, cristais, ninhos abandonados, pedras
  marcadas, uma sonda antiga), cada um com o nível pela distância da base: até 160 m nível 1, depois um a cada
  100 m, até o 4. Os que ficam a mais de 455 m saem na P1, porque o enxame não chega lá (o território dele é de
  470 m). A bússola mostra o mais perto, com o nível e a distância.
- **{agir} perto de um lugar** (a 12 m da beira) solta o drone. Ele voa até o lugar, gira em volta dele a 2 m do
  chão e acende o raio do estudo. O estudo dura 60 s no nível 1 e 30 s a mais por nível. Ele só anda com a sonda a
  menos de 25 m do meio do lugar; mais longe, para e avisa. {agir} de novo chama o drone de volta e perde o estudo.
- **A horda** vem 8 s depois, de dois ou três lados, em ondas a cada 15 a 22 s, nascendo a 85 m. A primeira onda
  tem 16 insetos no nível 1 e 30, 48, 72 e 100 nos outros; cada onda seguinte tem 15% a mais. A mistura muda com o
  nível: só corredores e saltadores no 1; rastejadores e zumbidores no 2; couraçados, cuspidores e ferrões no 3;
  vespas-bomba no 4.
- **O drone é presa.** Os insetos do chão escolhem entre a sonda e o drone, o que estiver mais perto, e mordem os
  dois. A mordida no drone passa 30%; ele tem 100 de vida e só sara guardado no corpo, fora da luta.
- **O fim do estudo:** o drone volta, entram nível × 100 de experiência e o aviso "ESTUDO TRANSMITIDO". A horda segue
  no lugar e desiste quando a sonda passa de 80 m dele (ou 150 s depois do fim). A tela mostra quanto falta.
- **As melhorias:** o botão da vista do drone abre a lista, fora da luta e com o drone guardado. Na P1 são três, e
  entram na hora (os drones de manutenção são da P3): a segunda metralhadora (150), os foguetes (250) e a blindagem,
  metade a mais de vida (150).
- **O corpo cai:** a carcaça fica, o drone voa sozinho até a base, 20 s depois sai um corpo novo com as melhorias, e
  o drone volta para ele.
- **O drone cai:** "SINAL PERDIDO", o resumo da partida (lugares, experiência, corpos, insetos mortos) e
  "{pular} recomeça em outro planeta", que sorteia um bioma diferente do que acabou.

### 149.3 Os números que mudaram jogando

O andador vinha do jogo antigo, onde tinha torres e tropa ao lado. Sozinho, morria no nível 1.

- A mordida na sonda passa 40% (`Num.SONDA_MORDIDA`).
- A cadência é por metralhadora: 0,7 da do andador em cada uma, então a segunda dobra o tiro (antes as duas
  dividiam a mesma cadência e a segunda não somava nada).
- As ondas ficaram menores do que no primeiro rascunho (de 22 a 130 para de 16 a 100).
- O drone gira mais devagar (0,3 rad/s) e mais baixo (2 m acima do chão). A 3,5 m ou mais ele conta como "no ar" e
  só os voadores mordem; foi por isso que no começo nenhum inseto chegava nele.

### 149.4 Os consertos no caminho

- O drone ficava preso saindo do corpo: o ponto da órbita anda, e ele freava perto dele sem nunca chegar. Agora
  conta como chegado a 3 m.
- O drone não era mordido: o `Jogo` refaz a lista de presas do enxame a cada quadro, e ele não estava nela.
- As melhorias podiam ser compradas com o corpo morto: agora só com o drone guardado e fora da luta.

### 149.5 A prova

`--foto-sonda` (com `--bioma=`, `--semente=` e `--sem-tiro`) joga sozinho e tira 14 fotos em `tools/capturas/sonda/`
(a folha é `tools/capturas/sonda_folha.png`, de `tools/folha_telas.py sonda`). Ele mira primeiro no inseto mais
perto do drone, depois no mais perto da sonda, solta a pancada com três ou mais insetos encostados e os foguetes
com dez ou mais por perto. No deserto, semente 4242:

| Momento | Drone | Corpo | Insetos | Mortos |
|---|---|---|---|---|
| Nível 1, uma metralhadora | 98% | 785 de 800 | 87 em 4 ondas | 60 |
| Nível 3, com as três melhorias | 87% | 1.085 de 1.200 | 573 em 6 ondas | 507 |

- Até uns 180 insetos vivos ao mesmo tempo, a 75 fps no Mac.
- Depois de cada estudo a horda desistiu com a sonda longe.
- O corpo morto: o drone foi à base e o corpo novo saiu com as melhorias. O drone morto: a tela do fim.
- Sem atirar, o drone caiu em uns 30 s no nível 1: a sonda precisa defender.

O bot mira perfeito; um jogador acha mais difícil. Os números são de partida, para ele ajustar jogando.

### 149.6 O que fica para depois

- A noite, os bandos pequenos e os lugares só de dia ou de noite (P4).
- Os drones de manutenção e a tela da sonda de lado (P3).
- O drone escaneador de verdade: hoje é uma esfera cinza com um anel e um olho azul. A folha 2D com três caminhos é
  da P2 e espera ele escolher.
- Os lugares além de 455 m e o nível 5: precisam do enxame no mapa inteiro.
- A base ainda é a de antes, sem os prédios que crescem sozinhos.

**Ele julga:** segurar o drone é divertido? A fuga? O tempo entre um lugar e outro? O nível 1 está fácil ou difícil?

## 150. O retorno da P1: o saltador fora do drone, o conserto pedido e a regra da ordem (2026-12-07)

Ele jogou a P1 e disse "ficou legal". Os pedidos:

- "O inseto que salta e fica em cima do robô, não consegui matar ele quando ele subiu em cima do drone scanner. E
  achei muito estranho um inseto 3x maior ficar equilibrado em cima de um drone voando, acho que devia remover."
- "Consertar o drone dentro do nosso robô faz sentido, mas o próprio robô precisa da ação do jogador de parar e
  pedir conserto que vem em drones da base. Ele pode inclusive continuar jogando sem arrumar o seu robô."

E uma regra para o resto do projeto:

- "Detalhes de acabamento, design de modelos e ambiente ou coisas que não impactam diretamente a jogabilidade devem
  ficar por último e vir apenas antes de precisarmos tirar prints ou montar algo na história, a PRIORIDADE é fazer
  o jogo divertido e interessante antes de lustrar." Pediu que eu o questione sempre que um pedido dele ferir a
  regra.

### 150.1 O saltador não sobe no drone

O saltador dá o bote e gruda na presa até ser sacudido. Grudado, o tiro não pega nele: no robô, a pancada sacode;
no drone, nada sacudia, e ele ficava lá.

- No C++, cada presa ganhou um jeito: o byte que já dizia "no ar" virou bits. O bit 1 segue "no ar"; o bit 2 é
  "ninguém gruda". Numa presa assim o saltador não dá o bote e chega andando para morder de baixo, como os outros.
- O `DroneEstudo` tem `sem_grudar` e o `EnxameNo` manda o bit. O andador segue aceitando os grudados.
- `Enxame::VERSAO` 2026120701. A biblioteca do Mac foi refeita; a do Linux é refeita no PC quando ele acordar.

### 150.2 O conserto pedido

- **O corpo não sara mais sozinho.** Antes ele voltava 6 de vida por segundo fora da luta. Na vaga da base, o
  guindaste também deixou de consertar a sonda (a munição dos foguetes ainda enche ali).
- **O pedido:** o botão da vista do drone abre "CONSERTO E MELHORIAS". A primeira linha é o conserto do corpo, sem
  custo. Ele só sai com o drone guardado e fora da luta.
- **Os drones de manutenção:** dois saem de cima da base e voam a 16 m/s, a 6 m do chão, até a sonda. São o drone
  construtor da base, menores, com um bico de solda laranja (`DroneManutencao`). Chegando, ficam um de cada lado
  do casco.
- **Parada, eles soldam:** um feixe laranja até o casco, faíscas e o som da solda; 45 de vida por segundo, os dois
  juntos. As marcas do estrago somem com a vida, como no conserto do jogo antigo. Andando, eles seguem a sonda sem
  soldar, e a tela pede "PARE A SONDA".
- **O fim:** inteiro, eles voltam à base e somem. Se a horda vem, o drone sai para estudar ou o corpo cai, eles
  voltam antes, e o conserto para onde estava.
- **Na tela**, embaixo do lugar mais perto: a chegada em segundos, "CONSERTANDO" com a porcentagem, ou, com o corpo
  abaixo de 90%, o convite "{drone} pede conserto à base".
- O drone escaneador segue como estava: guardado no corpo, fora da luta, se conserta sozinho.

### 150.3 Uma sobra do jogo antigo

Os sensores ainda convidavam a estudar carcaças ("a carcaça de um corredor a 25 m, chegue perto e estude"), o que na
sonda não existe. Na sonda os sensores só avisam dos lugares, com "chegue perto e solte o drone". O estudo das
espécies volta no arquivo da Terra.

### 150.4 A prova

`--foto-sonda` ganhou o conserto e conta os grudados no drone. Deserto, semente 4242, 19 fotos:

- **Grudados no drone:** nenhum nos dois estudos. Mordidas no drone: 8 no nível 1 e 13 no nível 3.
- **Sem pedir:** o corpo a 406 de 800 seguiu em 406 depois de 3 s.
- **O pedido no campo**, a 181 m da base: os drones chegaram em 11,5 s.
- **Andando:** não soldaram.
- **Parada:** de 406 a 800 em uns 8 s, e os drones voltaram à base.
- **O resto do ciclo** seguiu igual: as melhorias, o nível 3 com 573 insetos, o corpo novo e o fim.

### 150.5 A regra e as etapas

A regra está na memória do projeto e no `docs/PLANO-SONDA.md`, que foi reordenado:

1. P2: as armas e as melhorias. As melhorias passam a vir pelos drones de manutenção.
2. P3: dia e noite.
3. P4: o arquivo da Terra e o fim do planeta.
4. P5: a calma.
5. P6: a cara, por último. Ali ficam o corpo sem cabine, o encaixe e a folha 2D do drone, a tela da sonda de lado
   e a arte do lugar.

Os drones de manutenção deste retorno reaproveitam o modelo do drone da base: só o necessário para testar.

## 151. A P2 da sonda: as melhorias pelos drones de manutenção e a proposta das armas (2026-12-07)

Ele disse "sim, siga a P2". A P2 do plano reordenado (§150.5) tem duas partes. A que não depende dele está feita:
as melhorias chegam pelos drones de manutenção e há quatro novas. A que depende dele, o plano das armas, está
escrita como proposta no `docs/PLANO-SONDA.md`.

### 151.1 As melhorias chegam pelos drones

- **Pedir:** a lista do botão da vista do drone segue a mesma, agora em três partes (armas, corpo, drone). Pedida,
  a melhoria gasta a experiência na hora e entra nos pedidos. Os mesmos dois drones do conserto (§150) saem da base
  com a peça.
- **Instalar:** com a sonda parada, eles soldam uma peça a cada 5 s. A tela mostra "INSTALANDO FOGUETES · 3 s".
  Andando, esperam. Se o conserto também foi pedido, ele vem depois das peças, na mesma viagem.
- **A luta interrompe:** se a horda vem, o drone sai para estudar ou o corpo cai, os drones voltam à base com o
  que falta. O pedido fica: depois de 4 s de calma (sem luta, com o drone guardado) a base os manda de novo,
  sozinha. A tela avisa "pedido esperando a calma".
- **Corpo novo:** as peças pedidas que não chegaram a base põe no corpo novo, junto com as já instaladas.

### 151.2 As melhorias novas

Nenhuma é arma; são as do corpo e do drone que o plano pedia.

- **Pernas rápidas (150):** anda a 4,6 m/s em vez de 3,4, vira e acelera um terço mais.
- **Marcha de corrida (200):** {correr} andando para a frente: corre a 7 m/s. É a marcha alta do leve (§69) ligada
  no andador. A travessia entre os lugares é longa a 3,4 m/s, e a corrida também é a fuga da horda.
- **Drone reforçado (200):** o drone escaneador vai de 100 a 150 de vida.
- **Escâner rápido (250):** o estudo leva um quarto a menos (60 s viram 45 s no nível 1, 120 s viram 90 s no 3).

Com as três de antes, as sete somam 1.350 de experiência. Um estudo dá 100 no nível 1 e 400 no nível 4.

### 151.3 A proposta das armas (esperando ele)

Está no `docs/PLANO-SONDA.md`, na P2. Cada arma responde a uma ameaça ao drone: minas (preparar o lugar antes da
primeira onda), morteiro (quebrar a onda antes de chegar), pulso do drone (jogar longe quem chega nele), torre de
guarda (o lado que a sonda não olha), lança-chamas (a massa colada nas patas) e canhão (os couraçados), com a
segunda metralhadora e os foguetes que já existem. As perguntas para ele: quais entram e em que ordem; e se tudo se
soma ou se o corpo tem encaixes para escolher o que leva.

### 151.4 A prova

`--foto-sonda` pede as sete e espera a entrega; no meio, uma luta de mentira. Deserto, semente 4242, 20 fotos:

- **A entrega:** as 7 peças pedidas a 190 m da base. A primeira (a segunda metralhadora) foi instalada.
- **A luta no meio:** os drones voltaram com 6 peças, e 4 s depois a base os mandou de novo. As 6 foram instaladas
  e eles voltaram à base.
- **Depois:** 2 metralhadoras, foguetes, 1.200 de vida no corpo e 150 no drone, estudo de nível 3 em 90 s.
- **A velocidade:** 4,6 m/s andando e 7,0 m/s correndo.
- **O resto do ciclo:** o conserto, o nível 3 (440 insetos em 5 ondas, nenhum grudado no drone), o corpo novo e o
  fim seguiram iguais.

### 151.5 O que ele julga

- O tempo de entrega e instalação (16 m/s de voo, 5 s por peça): pesa bem parar no campo, ou é demora à toa?
- A corrida a 7 m/s: a travessia ficou boa?
- A proposta das armas.

## 152. A sonda com tudo instalado: o rascunho de lugar das armas (2026-12-07)

Ele pediu: "faz um rascunho de desenho como ficaria a sonda com todas as armas e equipamentos instalados?"

Pela regra dele (§150), desenho de modelo fica por último. Este rascunho foi feito assim mesmo porque serve a uma
decisão de jogo que está com ele: quais armas entram e se o corpo tem encaixes. Por isso é um rascunho de lugar,
não de arte. É o andador como está no jogo (o corpo R1 da §58, com as pontas de ferrugem da §149) e as peças novas
em blocos simples, numeradas.

`tools/rascunho_sonda.py` reaproveita o desenho do R1 de `tools/rascunhos_2d.py`. Ele troca os pés pelos da sonda e
gera `tools/capturas/rascunho2d_sonda_armada.png`. A folha tem:

- **As vistas:** de lado, com o robô de 1,2 m e a régua, e de cima, com o que fica embaixo do corpo tracejado.
- **As armas e onde ficam:** na torre, as duas metralhadoras e os foguetes, com o canhão por cima. Nas costas, os
  seis tubos do morteiro, três de cada lado do drone guardado. Embaixo da traseira, o tambor das minas. Embaixo da
  cápsula, o tanque do lança-chamas, com o bico no queixo. Na traseira, a torre de guarda dobrada. No anel do drone,
  a bobina do pulso.
- **As melhorias do corpo e do drone:** as placas da blindagem por cima do motor e da cápsula, as luzes da marcha
  de corrida na espinha, a casca do drone reforçado e o prato do escâner rápido.
- **Os detalhes:** o drone com o anel de choque do pulso, e a torre de guarda cravada no chão com minas em volta.
- **A lista:** onde cada peça fica e quanto custa. Tudo junto dá 3.050 de experiência: as armas 2.100 e o resto 950.

O que a folha mostra para a decisão: com tudo, a torre e as costas ficam cheias. Se for por encaixes, a sonda
leva uma peça por lugar: duas armas na torre, uma nas costas, uma embaixo e uma no drone.

## 153. O chassi mais comprido, a torre de guarda aranha e os drones de apoio (2026-12-07)

Ele viu a folha da §152 e pediu, no mesmo rascunho:

- o chassi mais comprido, com o drone encaixado na parte de trás e os morteiros atrás ou em volta dele;
- na traseira, a torre de guarda como uma aranha que desce da sonda, crava onde ele pedir e sobe de volta quando ele
  mandar desmontar. Pode ser destruída na luta e é reposta quando os drones vêm consertar;
- dois drones pequenos nas laterais de trás, uma melhoria nova: ajudam na luta, mas a energia é pouca e eles voltam
  para carregar.

### 153.1. A folha

`tools/rascunho_sonda.py` foi refeito e gera de novo `tools/capturas/rascunho2d_sonda_armada.png` (1920×1620):

- **O chassi:** a espinha cresceu 0,9 m para trás. Atrás da torre, o drone fica num berço. Os seis tubos do morteiro
  fazem uma ferradura em volta dele, abertos para a frente, para o drone sair por cima. O tambor das minas foi para
  baixo do berço.
- **A aranha:** fica numa prateleira na traseira, com as patas dobradas. No quadro de detalhe, os três estados:
  guardada, andando até o ponto e cravada, com o cone do lado que ela guarda.
- **Os drones de apoio:** um de cada lado, nas laterais de trás, num encaixe de carga. O quadro de detalhe mostra o
  drone atirando e a barra da energia, cheia e acabando.
- **A lista:** 15 itens. A aranha vale 350 e os drones de apoio 300. Tudo junto dá 3.350: as armas 2.400 e o resto 950.

### 153.2. O que entra no plano

- A aranha substitui a torre de guarda fixa da proposta das armas. Os drones de apoio entram como arma nova. Os dois
  estão na tabela da P2 em `docs/PLANO-SONDA.md`, ainda esperando a escolha dele.
- O chassi comprido é forma, então vai para a P6, a arte, pela regra da §150.
- Se for por encaixes, as costas ficam com uma de duas peças: o morteiro ou a aranha.

## 154. Todas as armas, tudo se soma; a proposta dos controles (2026-12-07)

Ele respondeu à proposta das armas (§151, com a §153): "ok com a proposta, acho que vamos manter tudo se soma pra
enfrentar os desafios mais difíceis futuros". Entram as dez armas: as que já existem e as novas. A sonda não tem
encaixes: quanto mais o jogador compra, mais forte ela fica.

Antes de fazer, ele quis discutir os controles: "queria discutir os controles que vão dar acesso a todos esses
equipamentos". Também pediu para parar a espera da build do PC; ele avisa quando ligar o PC.

### 154.1. O que está livre hoje na sonda

| Botão | Uso hoje |
|---|---|
| R2 | metralhadoras |
| R1 | foguetes |
| □ | pancada |
| △ | o drone |
| Create e touchpad | o conserto e as melhorias |
| X | a marcha de corrida, andando para a frente |

Sobram L2, L1, ○ e as quatro setas. As ordens da tropa não valem na sonda, porque lá não há tropa.

### 154.2. A proposta

A proposta está em `docs/PLANO-SONDA.md`, na P2. Em resumo:

- Uma mira só, a da câmera.
- As armas ficam nos gatilhos e nos ombros: R2 metralhadoras, L2 canhão (como no cerco), R1 foguetes e L1 morteiro
  (segurar mostra onde cai e soltar dispara).
- De perto: □ pancada e ○ lança-chamas.
- As ordens ficam nas setas: ← pulso do drone, ↑ drones de apoio, → aranha e ↓ minas.
- No conserto, a base repõe as minas e a aranha.

Esperando ele julgar.

## 155. As armas novas da sonda, em cinza (2026-12-07)

Ele aprovou os controles da §154: "Serve, pode seguir". Agora as dez armas estão no jogo. As peças são caixas e
cilindros cinza, porque pela regra da §150 a arte fica para a P6.

### 155.1. Onde está

- `scripts/jogo/sonda_armas.gd` (`SondaArmas`): o canhão, o morteiro, o lança-chamas, as minas e o pulso. Também
  manda nas ordens das setas, cuida da reposição no conserto e desenha a cruz das ordens na tela.
- `scripts/jogo/aranha_guarda.gd` (`AranhaGuarda`): a torre de guarda aranha.
- `scripts/jogo/drone_apoio.gd` (`DroneApoio`): os dois drones de apoio.
- `ModoSonda`:
  - sete melhorias novas na lista;
  - o pulso fica no drone, então um corpo novo não o perde;
  - o conserto também repõe o que se gastou;
  - o menu em duas colunas.
- `Pilotagem.lancar_obus`: as granadas do canhão e os morteiros voam e estouram como as do cerco.
- `Controles` e `Botoes`: as ações `sonda_apoio`, `sonda_pulso`, `sonda_mina` e `sonda_aranha`.
- `Jogo`: a aranha e os drones de apoio são presas do enxame.
- A tela (`HudJogo`): o canhão, o morteiro e o lança-chamas entram no quadro da máquina.

### 155.2. Como cada uma funciona

| Peça | Botão | Custo | Como |
|---|---|---|---|
| Canhão | L2 / botão direito | 300 | Um tiro pesado onde está a mira, a cada 2,5 s. O dano e a área são os do cerco. |
| Morteiro | segurar L1 / R | 300 | Segurando, aparecem no chão um anel e um poste de luz onde a salva cai, entre 15 e 110 m. Soltando, os seis tubos saem um a um. Vazios, recarregam em 10 s. |
| Lança-chamas | segurar ○ / C | 250 | Jato curto (8 m, 32° para cada lado) que põe fogo. O bico do queixo vira atrás da mira até 75° para cada lado. O tanque dura 6 s e enche em 10 s. |
| Minas | ↓ / Q | 200 | Solta uma embaixo da traseira. Ela arma em 1,2 s e estoura com um inseto a menos de 2,4 m. Leva seis; no chão ficam no máximo doze. |
| Pulso do drone | ← / B | 300 | Um anel de choque em volta do drone, onde ele estiver, que fere e joga longe. Espera de 20 s. |
| Torre de guarda aranha | → / T | 350 | Desce da traseira, anda até a mira (no máximo 45 m) e crava. Cravada, atira sozinha no mais perto. Outro toque: volta e sobe. Tem 260 de vida e os insetos do chão a mordem. |
| Drones de apoio | ↑ / Z | 300 | Os dois saem e lutam a 4 m do chão, onde só quem voa os alcança. Ficam em volta do drone escaneador, ou da sonda, puxados para o lado da onda que vem. A energia dura 35 s e eles voltam sozinhos. No encaixe, carregam em 18 s. |

Três coisas que decidi no caminho:

- **Os drones de apoio vão ao encontro da onda.** Rodando o drone, eles nunca atiravam, porque o resto das armas
  matava tudo antes de chegar perto.
- **O bico do lança-chamas segue a mira.** Preso para a frente, os insetos que cercam as patas ficavam fora do cone.
- **O morteiro voa mais rápido que o do cerco.** Leva 1 s mais 1 s a cada 60 m; o do cerco leva 1,4 s mais 1 s a
  cada 45 m. Com o tempo do cerco, os corredores já tinham saído do lugar quando a salva caía.

### 155.3. O conserto repõe

O pedido de conserto vale também com o corpo inteiro, desde que falte alguma coisa: minas, a aranha ou um drone de
apoio caídos. Os drones de manutenção vêm, e com a sonda parada repõem tudo em 3 s. Na tela, com o corpo inteiro,
aparece o aviso "faltam 4 minas · pede à base".

### 155.4. A tela

- **O quadro da máquina:** ganha uma linha para o canhão, uma para o morteiro (com as marquinhas dos tubos) e uma
  para o lança-chamas (com o tanque).
- **A cruz das ordens:** fica ao lado do quadro, com uma seta para cada peça e o estado dela: apoio lutando 62%,
  pulso 20 s, aranha cravada 99%, minas 2. Só aparecem as peças instaladas.
- **O menu de conserto e melhorias:** ficou em duas colunas, com o conserto e as armas à esquerda e o corpo e o
  drone à direita. O ← → troca de coluna. Com ele aberto, o quadro da máquina sai, porque cobria o canto.

### 155.5. O que o bot mostrou

`--foto-sonda --armas` instala tudo de uma vez e faz um estudo de nível 2 com as armas em uso. Depois força o que a
luta não mostrou e confere a volta e a reposição. Na última rodada:

- **No estudo** (3 ondas, 133 insetos), o corpo e o drone terminaram inteiros, com 1.200 de vida e 100%:

  | Arma | O que fez |
  |---|---|
  | Canhão | 9 tiros, 24 mortos |
  | Morteiro | 3 salvas, 44 mortos (na rodada anterior, 4 salvas e 79) |
  | Drones de apoio | 116 tiros, 35 mortos |
  | Aranha | foi, cravou, atirou e voltou ao corpo em 1,4 s |

- **De perto:**
  - lança-chamas: os 12 insetos soltos na frente queimaram;
  - mina: estourou com os seis que chegaram;
  - pulso: matou os 10 que estavam em volta do drone.
- **A reposição:** com a aranha e um drone de apoio caídos e 4 minas gastas, o conserto com o corpo inteiro foi
  aceito e repôs tudo.

Com todas as armas, a sonda segura o nível 2 sem levar dano. É esperado: é o equipamento de 3.350 de experiência.
O equilíbrio é para ele julgar jogando. Ainda falta:

- a aranha anda reto e atravessa pedras e cristais (não desvia);
- as peças são cinza.

Os testes completos não rodaram, pela regra dele. Não houve build para o PC: ele avisa quando ligar.

## 156. O modo de teste da sonda, para jogar as armas no Mac

**O pedido dele (2026-12-07):** "vou jogar aqui no mac, adiciona um modo teste que desbloqueie experiencia
suficiente pra eu colocar os modulos e armas novas".

- **A chave é a mesma do "tudo liberado"** (§140): o arquivo `user://tudo_liberado` ou o `--tudo-liberado`. Fora da
  sonda, ela continua liberando prédios, máquinas e tropa. Na sonda, liga `ModoSonda.teste`.
- **A experiência nunca fica abaixo de 4.000** (`ModoSonda.TESTE_XP`). Todas as melhorias e armas juntas custam
  3.350, então dá para comprar tudo de uma vez, e o que se gasta volta no quadro seguinte. Ao entrar, aparece o
  aviso "modo de teste: experiência liberada".
- **Nunca nas baterias, nas fotos e nas provas** (`_espera_ok`), como o "tudo liberado".
- **No Mac:** o arquivo foi criado em `~/Library/Application Support/Godot/app_userdata/Fagulha- Relatório Final/`.
  Ele vale para o editor e para a build. Apagar o arquivo desliga o modo.
- **A build do Mac foi refeita** em `build/mac/RelatorioFinal.app`. Aberta com `--sonda`, entrou com 4.000 de
  experiência só pelo arquivo.

## 157. A munição da sonda tem fim

**O retorno dele (2026-12-07), jogando no Mac:** "ficaram boas as armas e equipamentos, o desing está bem feio ainda,
mas depois melhoramos". A P2 ficou aprovada; a cara das peças vai para a P6.

**O pedido:** "a muniçao precisa ter fim e ser reposta pelos drones quando jogador chamar, pra dar mais ar realista.
Armas como metralhadora e canhao podem ter uma carga de muniçao grande, mas foguetes, morteiros, etc precisa ser
limitador pra nao facilitar demais." Ele disse que vai sentir jogando se atrapalha.

### 157.1. O que cada arma leva

Os carregadores seguem enchendo sozinhos (as caixas dos foguetes, os seis tubos, o tanque do lança-chamas), mas agora
da reserva da sonda. Vazia a reserva, só a base repõe.

| Arma | Carga | Quanto dura |
|---|---|---|
| Metralhadora | 1.500 balas (as duas no mesmo cofre) | 150 s de fogo com uma, 77 s com as duas |
| Canhão | 30 obuses | |
| Foguetes | 12 nas caixas + 24 de reserva | três cargas |
| Morteiro | 6 nos tubos + 12 de reserva | três salvas |
| Lança-chamas | o tanque (6 s) + 24 s de reserva | cinco tanques |
| Minas | 6 (já era assim) | |
| Aranha | 400 balas | uns 67 s de fogo |
| Drones de apoio | 350 balas cada | duas saídas de carga cheia |
| Pulso do drone | não gasta: é a energia do drone | |

- **Sem munição:** o clique seco e o aviso "X sem munição · fora da luta, peça a reposição à base no menu do drone"
  (no máximo um a cada 4 s por arma). A aranha sem balas segue cravada (ainda chama os insetos), mas não atira; os
  drones de apoio sem balas voltam ao encaixe e não saem mais.
- **A reposição** é o mesmo pedido do conserto (§150 e §155): a linha do menu virou "Conserto e reposição", os
  drones de manutenção vêm da base e, com a sonda parada, repõem tudo em 3 s, sem custo. O pedido não sai no meio da
  luta: é aí que a munição pesa. O convite na tela ("repor a munição · {drone} pede à base") aparece quando alguma
  munição está abaixo da metade ou algo caiu.
- **O corpo novo** sai da base carregado. A vaga do hangar não enche mais a sonda (as máquinas da base seguem
  enchendo lá).
- **Na tela:** o quadro da máquina mostra as balas, os obuses e a reserva de cada arma; fica vermelho quando está no
  fim. A cruz das ordens diz "sem balas" na aranha e nos drones de apoio.

### 157.2. O que o bot mostrou

Num estudo de nível 2 (3 ondas, 133 insetos), com tudo instalado e o bot atirando sempre que pode:

| Arma | Gastou |
|---|---|
| Metralhadora | 371 das 1.500 balas (dá uns 4 estudos) |
| Canhão | 14 dos 30 obuses (uns 2 estudos) |
| Morteiro | as 18 granadas (3 salvas, 50 mortos): acabou no primeiro estudo |
| Foguetes | 3 (o bot quase não usa) |
| Aranha | 35 das 400 balas |
| Drones de apoio | uns 110 dos 350 cada |

O conserto com o corpo inteiro repôs tudo ("a munição, 4 minas, a aranha, 1 drone de apoio"). O morteiro, a arma que
mais mata, é a que mais limita, como ele pediu. Os números são para ele sentir jogando. O código está no commit
ec5b0e9; este texto veio no seguinte.

## 158. O GDD novo, da sonda

**A pergunta dele (2026-12-07):** "precisamos criar o arquivo gdd do jogo? vi uma pessoa dizendo que é uma das
primeiras coisas que precisa antes de criar". O GDD existia (§1 a §24, escrito antes da Etapa 0), mas descrevia o jogo
antigo; depois da virada (§148), o design da sonda ficou espalhado entre o `docs/PLANO-SONDA.md` e as seções novas
deste diário. A recomendação foi um GDD curto e atual, que muda junto com cada decisão. Ele aprovou: "pode escrever o
gdd novo entao".

- **`docs/GDD.md`:** o jogo como é hoje, em 19 seções curtas: a ideia, os pilares, a história, o ciclo, a sonda, o
  drone, os lugares, a horda, as armas e a munição (§157), as melhorias, a base e o conserto, o progresso, a derrota,
  os controles, a tela, o que vem (P3 a P6), o que está em aberto, as regras de produção e a tecnologia. Cada item diz
  se já está no jogo ou em que etapa entra.
- **A divisão:** o GDD diz o que o jogo é; o `docs/PLANO-SONDA.md` diz a ordem das etapas; este relatório guarda o
  porquê de cada decisão e os números medidos.
- **O topo deste relatório** agora aponta para o GDD e marca as §1 a §24 como o GDD do jogo antigo.

## 159. O drone de carga com a caixa de munição

**O pedido dele (2026-12-07):** "se tiver muniçao pra repor, envia um drone extra com uma caixa ou algo grande que
parece estar 'carreegando muniçao'."

- **`DroneCarga`** (`scripts/jogo/drone_carga.gd`): o drone de manutenção maior (×1,15), com uma caixa verde-oliva de
  1,25 × 0,6 × 0,8 m pendurada em quatro cabos, com cintas escuras, faixa amarela, alças e "MUNIÇÃO" escrito dos dois
  lados compridos. A caixa balança um pouco com o voo. Em cinza; a cara é da P6.
- **Quando vem:** junto com os drones de manutenção, sempre que o pedido tem o que repor (a munição, as minas, a
  aranha ou os drones de apoio). Se o pedido for só o conserto ou só peças, ele não vem. Se a reposição aparecer sem
  ele, a base o manda.
- **O que faz:** chega alto, em cima da traseira da sonda (o berço do drone e a ferradura dos morteiros), virado como
  ela. Na vez da reposição (depois das peças e da solda), com a sonda parada, ele desce devagar até a caixa quase
  encostar no casco. **A reposição só anda com a caixa embaixo** (a tela diz "O DRONE DE CARGA DESCE A CAIXA" e depois
  "REPONDO … · 3 s"). No fim, a caixa afunda na sonda com o som da munição, os cabos somem e ele volta vazio à base,
  sozinho, sem esperar os outros.
- **Se a luta interrompe:** ele volta com a caixa cheia; quando a base manda de novo, ele dá meia-volta (ou sai outro).
- **O bot** (`--foto-sonda --armas`) tira a foto `armas_carga` com a caixa embaixo e conta as caixas entregues. Na
  última rodada: desceu, entregou 1, a reposição encheu tudo.

## 160. As armas que andam sozinhas batem menos

**O pedido dele (2026-12-07):** "o dano das armas autonomas moveis (aranha e drones) nao pode ser alto igual da sonda,
no maximo 50% ou menos pra equilibrar."

- **A bala da aranha e a dos drones de apoio** passaram de 2 para 1 (`Num.ANDADOR_DANO * 0.5`), metade da bala da
  sonda. A cadência ficou a mesma, para o tiro parecer o mesmo.
- **Em dano por segundo:**

  | Arma | Antes | Agora | Perto de uma metralhadora da sonda (19,6) |
  |---|---|---|---|
  | Aranha | 12 | 6 | 31% |
  | Cada drone de apoio | 10 | 5 | 26% |
  | Os dois drones juntos | 20 | 10 | 51% |

- **A regra** foi para o GDD (§9): o que anda e atira sozinho faz no máximo 50% do dano da bala da sonda.
- **O bot** rodou inteiro com os números novos. Os mortos de cada arma mudam com o planeta sorteado e não dão para
  comparar com as rodadas antes desta.

## 161. P3: o dia e a noite

**O pedido dele (2026-12-07):** "depois pode começar a p3". A P3 do plano: o tempo passando, com o céu, o sol e a
lua; lugares só de dia ou só de noite; bandos pequenos à noite; a luz da sonda.

### 161.1. O relógio

- **Um dia inteiro leva 20 min:** 12 min com o sol e 8 min de noite. A partida começa logo depois de o sol nascer, e
  a primeira noite vem em uns 11 min. É um passeio por dois ou três lugares de dia antes do primeiro escuro.
- **O sol anda.** Ele nasce a leste do rumo do meio-dia que o planeta já tinha, sobe até a altura de antes e se põe
  do outro lado. No fim da tarde, a luz e o horizonte ficam alaranjados (foto `02_ceu_por_do_sol`).
- **De noite, a mesma luz vira o luar.** Ela fica fraca e azulada e vem da primeira lua do céu. A troca de lugar é
  feita com ela apagada, abaixo do horizonte, para não se ver o pulo. O céu vai para o da noite da missão (§147):
  quase preto, com as estrelas e a névoa escura. O disco do sol some do céu à noite (`disco` no `ceu.gdshader`).
- **O ambiente fica em 35% do dia.** O chão ainda se lê de perto, sem precisar de lanterna para andar. A névoa fecha
  um pouco.
- **O céu muda a cada 0,5 s, não a cada quadro.** Cada mudança faz a Godot refazer o reflexo do céu; com o sol
  andando devagar, ninguém vê os passos.
- **A tempestade do planeta** (§127, K2) continua valendo: o fator dela multiplica o sol e o luar
  (`RegraPlaneta.fator_sol`). O sol fixo da regra não é mais posto no modo da sonda.
- **Na tela:** embaixo da experiência, "dia · a noite em 6 min" (amarelo) ou "noite · amanhece em 4 min" (azul).
  Avisos: "a noite vem em 1 min", "a noite chegou" (os lugares da noite acordam, bandos andam no escuro) e
  "amanheceu".

### 161.2. As luzes

- **O holofote** fica em cima da torre, do lado direito, e segue a mira (sobe e desce com as armas): 60 m de
  alcance, 20° de abertura.
- **Dois faróis** na frente do casco (28 m) e **uma luz fraca em volta do casco**, para a sonda não sumir no escuro.
- **O drone escaneador** tem uma luz própria.
- **Elas acendem sozinhas** com o escuro, no fim da tarde, e apagam de manhã. Nenhuma faz sombra, para custar pouco.
- **Medido no Mac:** 75 fps ao meio-dia e 75 fps à meia-noite com as luzes acesas, a mesma vista.

### 161.3. Os lugares do dia e da noite

- **Cada lugar tem uma hora:** sempre, só de dia ou só de noite. O sorteio é pela semente do planeta: 30% só de
  noite, 20% só de dia, o resto sempre. **O nível 1 é sempre**, para o começo não travar. Cada planeta tem pelo menos
  dois lugares da noite e um do dia; os que faltam saem dos mais longe.
- **Um lugar fechado** fica apagado na bússola (um losango vazado, azul se é da noite, amarelo se é do dia), não
  conta como "o mais perto" e não deixa soltar o drone. Perto dele, a tela diz "uma ossada grande só se lê de noite ·
  a noite vem em 6 min".
- **Os lugares da noite brilham** quando abrem: uma luz verde-água em volta deles (a bioluminescência), e o nome
  ganha "da noite, +50%".
- **Estudar de noite rende 50% a mais de experiência.** É o preço do escuro e dos bandos.
- **Um estudo que começou não para** se o dia virar no meio: a hora só decide se o drone pode sair.

### 161.4. Os bandos da noite

- **No caminho entre os lugares, de noite**, de vez em quando um bando pequeno nasce no escuro a 75 m da sonda,
  atrás de onde a câmera olha, e vem atrás dela. O primeiro vem 35 a 60 s depois de escurecer; os outros, a cada 70
  a 110 s.
- **Um grito avisa**, e a notícia diz de que lado: "um bando no escuro · vem de trás · 13 insetos".
- **O tamanho segue o nível da área** (a distância da base): 7, 10, 13 ou 16 insetos. A mistura é a das ondas do
  mesmo nível, com mais corredores e rastejadores.
- **Só vem com a sonda andando pelo mapa:** com o drone guardado, sem a horda de um estudo, sem os drones de
  manutenção chegando ou trabalhando e a mais de 120 m da base.
- **O bando caça a sonda** por um campo do enxame que a segue (refeito a cada 4 s). Ele acaba quando nenhum inseto
  fica a 90 m por 8 s, depois de 150 s, quando amanhece ou quando a sonda foge para longe. Os que sobram recuam para
  o escuro. Se um estudo começa no meio, o bando entra na luta.

### 161.5. O bot

`--foto-sonda --noite` confere tudo isso e tira 7 fotos:

- **O céu de uma mesma vista** em quatro horas: o meio-dia, o pôr do sol, o anoitecer e a meia-noite.
- **O lugar da noite**, de perto, brilhando.
- **Um bando:** a sonda longe da base, atirando sozinha. O bot conta a cada segundo os vivos, os da fila e os que
  estão perto.
- **O lugar da noite de dia**, fechado, com a dica.
- **Um estudo do lugar da noite.** O drone do bot fica forte, porque sem melhorias ele cai no nível 3 e a conta da
  experiência não sai.

`--foto-sonda --noite --bando` para depois do bando.

**O que a última rodada mostrou:**

- **Os lugares:** 15 no planeta, 9 sempre, 2 do dia e 4 da noite. O lugar da noite fecha de dia e abre de noite.
- **A dica:** de dia, perto dele, a tela mostra a dica.
- **A experiência:** um lugar da noite de nível 2 deu 300 (200 × 1,5).
- **Os bandos:** nas sete rodadas com a contagem por segundo, o bando sempre nasceu inteiro e veio. Em duas (13
  insetos, nível 3), ele chegou a 2 a 10 m e ficou colado na sonda por 10 a 15 s. Nas outras cinco, a metralhadora do
  bot matou todos a 30 a 45 m, sem um arranhão. **O bot mira sozinho e na hora**; o jogador precisa virar para trás
  primeiro. Mesmo assim, os bandos podem estar fracos demais: fica para ele julgar jogando.
- **A rodada que não chegou:** na primeira rodada, antes da contagem, o bando de 13 sumiu sem nenhum morto e sem
  chegar perto. As sete seguintes vieram certas. Fica de olho jogando.

**Os números são primeiros chutes:** o ciclo de 20 min, as frações de 30% e 20%, os 50% a mais e o tamanho dos
bandos. Ele julga jogando.

**Para ver no Mac sem esperar:**

- `--hora=0.62` começa no fim da tarde, perto de escurecer.
- `--hora=0.8` começa no meio da noite.
- `--dia-rapido` passa o dia 20 vezes mais rápido.

## 162. A limpeza do jogo antigo: só a sonda fica

**O pedido dele (2026-12-07):** "Antes de ir para P4, faz uma limpeza do jogo antigo, remove tudo que era da base
antiga do jogo que a gente não vai precisar mais e coloca só o jogo novo no lugar. Continuar, novo jogo. Se precisar
alterar alguma coisa como save game que não está implementado ainda, deixa pra gente fazer depois."

**O jogo antigo inteiro está na marca `antes-da-limpeza` do git** (com push). Nada se perdeu: para olhar ou trazer
alguma peça de volta, é só partir dela.

### 162.1. O menu

- **Continuar · Novo jogo · Ajustes · Sair.** Saíram "Sonda: o protótipo" e "Missão: a defesa do posto".
- **Novo jogo** sorteia o planeta, salta até ele ("NOVO DESTINO") e desce. A descida é a tela de carga, como era no
  jogo antigo, e o jogo que carrega por trás dela agora é a sonda.
- **Continuar fica na lista, apagado, com "nenhum jogo salvo ainda".** O save da sonda ainda não existe; quando ele
  vier, o botão acende sozinho. O save antigo não abre mais: a versão do arquivo subiu para 4 e ninguém grava.
- **As regras dos planetas** (tempestades de areia, o cheiro das carcaças, o frio que não sara) só valiam no jogo
  antigo e saíram do menu.

### 162.2. O que saiu

A limpeza foi em três passadas, cada uma conferida com os bots antes do push:

1. **A entrada:** a missão da defesa do posto, a descida de quem voltava pelo Continuar, a prova de carga e a do
   pouso, e as baterias e fotos do jogo antigo (`--teste-*`, `--foto-*` menos as da sonda e da órbita). Commit
   f8dfea6.
2. **Os sistemas do jogo antigo:**
   - as telas e as máquinas: o terminal e as telas da antena, da fábrica e do cilindro; a visão do drone com as
     cartas; o estudo antigo do △; as ordens da nave, os alertas, a renda, as dicas e o mapa; a tropa; o hangar e as
     máquinas leve, cerco e caça (fica o andador, que é a sonda);
   - o ciclo e a base: o ciclo de calma, aviso e horda; os dados, os relatórios e os marcos; os caçadores; os túneis
     do escavador; a base que se constrói, se conserta e imprime coletores;
   - as sobras: cerca de 90 números do `Num` que nada mais lia.

   Commits a9ebd6a a 3654fa9.
3. **O robô escondido:** a sonda ainda criava o robô RECON escondido dentro dela, só para a câmera segui-lo. Saíram:
   - o robô, as armas e a roda dele, as melhorias, a montagem e a espera;
   - os modelos `assets/robo/` e `assets/vale/`;
   - dez ações de controle só do robô e o ajuste "Mirar segurar/alternar".

   A câmera nova (`CameraSonda`, `scripts/jogo/camera_sonda.gd`) segue o meio do casco direto, com os números da
   câmera de antes. As fotos do bot saem com o mesmo enquadramento. Com o corpo caído, ela segue o drone, como antes.
   Commits c35e4c8 a 5ec4e16.

**Também saíram** as ferramentas de `tools/` que só serviam ao jogo antigo: as miniaturas e a folha da tela de
construção, a folha das telas, o RECON, a tropa e os veículos em 3D.

**Em números:**

| | Antes | Agora |
|---|---|---|
| Scripts do jogo | 120 | 54 |
| Linhas de GDScript | ~55 mil | ~19 mil |
| `assets/` | 67 MB | 40 MB |

### 162.3. O que ficou, mesmo parecendo do jogo antigo

- **O escâner** (`escaner.gd`): acende os faróis dos lugares no alcance e dá o aviso "chegue perto e solte o drone".
- **Os ninhos:** a bússola, os guardas que saem quando um é baleado e a notícia de quando cai.
- **A base:** o módulo no meio do mapa, os coletores e o pouso do drone de obra. Os drones de manutenção saem dela.
- **Os nomes de algumas ações de controle** (`espada`, `soltar`, `granada`, `roda`, `mirar`): são da época do robô,
  mas hoje movem as armas da sonda.
- **O enxame em C++ ficou igual.** Mexer nele pede refazer a biblioteca do Linux no PC. As chamadas que eram só do
  robô (`sacudir`, `tirar_acido_presas`) só pararam de ser feitas.

### 162.4. O que ficou enrolado, para depois

- **Os coletores não saem da garagem:** sem extratores e sem digestor construídos, não têm o que buscar. Isso já era
  assim na sonda antes da limpeza.
- **O metal e a biomassa** ainda são contados, mas ninguém os lê.
- **A base ainda tem os ramos dos prédios antigos** (extrator, digestor, posto, geotérmico, portão) que a sonda nunca
  constrói.

Tudo isso conversa com a decisão aberta da base crescendo com a experiência (GDD §17). Fica para quando ela vier.

**A conferência:**

- `--foto-sonda` OK, com os dois estudos;
- `--foto-sonda --armas` OK;
- `--foto-sonda --noite --bando`: o bando veio;
- `--foto-orbita`: o menu, a descida e o pouso, e o jogo montou em 2,1 s;
- nenhum erro de script.

Isso não substitui ele jogar: o que mais pode ter mudado é a sensação da câmera nos primeiros segundos e em volta de
obstáculos.

**O que a build do PC vai pedir:** a `.so` do Linux não muda, porque o C++ ficou igual.

## 163. P4: o arquivo da Terra e o fim do planeta

**O pedido dele (2026-12-07):** "pode seguir", isto é, a P4 do plano depois da limpeza da §162. Os passos estão no
`docs/PLANO-SONDA.md` (P4). Os números são primeiros chutes, para ele julgar jogando (§163.10).

### 163.1. O arquivo da Terra

- **Onde fica:** `ArquivoTerra` (`scripts/jogo/arquivo_terra.gd`) grava em `user://arquivo_terra.json`, fora do save
  da partida. Ele fica de uma partida para a outra e é gravado a cada transmissão.
- **O que guarda:**
  - as espécies lidas, com o planeta e a data;
  - os lugares estudados de cada tipo;
  - os projetos abertos;
  - um registro por planeta: nome, bioma, estudos, experiência, mortos, corpos, tempo e se venceu;
  - quantas sondas a Terra já mandou.
- **Os bots** usam `user://arquivo_terra_bot.json`, zerado no começo de cada um. O arquivo dele nunca é tocado.

### 163.2. Ler uma carcaça

- **Quando:** com o drone guardado, sem estudo correndo e sem lugar perto, a menos de 10 m de uma carcaça de uma
  espécie que o arquivo ainda não tem. A tela avisa: "carcaça de uma espécie desconhecida · △ lê".
- **A leitura:** △ solta o drone, que para 1,6 m acima da carcaça e a lê em 8 s. Não vêm ondas novas, mas a horda que
  ficou ainda morde. Vale a regra dos 25 m do estudo, e △ de novo cancela.
- **O fim:** "ESPÉCIE CATALOGADA", com a vida, as balas e o ponto fraco, e 50 de experiência.

### 163.3. As espécies na horda

- **O cartão:** quando uma onda ou um bando da noite traz uma espécie pela primeira vez na partida, um cartão à
  direita a apresenta.
  - **Lida:** o nome, a vida em balas ("vida 8 · 4 balas") e o ponto fraco.
  - **Não lidas:** todas juntas num cartão só ("3 espécies desconhecidas · leia uma carcaça depois da luta").
- **As balas:** a conta usa a bala da metralhadora (2 de dano). O couraçado e a matriz mostram também de frente e por
  trás.

### 163.4. Os projetos da Terra

- **Como abrem:** o primeiro estudo de cada tipo de lugar, em qualquer partida, abre um projeto. Ele aparece na hora
  no menu do conserto e das melhorias, numa parte nova, "PROJETOS DA TERRA", e daí em diante em todas as partidas. Os
  fechados aparecem apagados, com o tipo de lugar que os abre.
- **Como se compram:** com a experiência da partida. Os drones de manutenção os instalam, como as outras peças.

| Lugar | Projeto | Custo | O que faz |
|---|---|---|---|
| Sonda antiga | Casco das sondas antigas | 200 | +25% de vida no corpo |
| Ossada | Pontos fracos | 250 | +15% de dano das metralhadoras |
| Cristal de veio | Bateria de cristal | 200 | +25% de vida no drone |
| Ninho abandonado | Cheiro de ninho | 150 | os bandos da noite vêm com metade dos insetos |
| Pedra marcada | Tripé firme | 250 | as mordidas tiram 15% menos do corpo |
| Poça de resina | Solda de resina | 150 | o conserto e a reposição na metade do tempo |

- **No bot:** corpo 800 → 1.000, drone +25, bala 2,00 → 2,30, mordida 1,00 → 0,85, conserto 1× → 2×. Um projeto
  fechado não se compra.
- **O drone reforçado passou a somar** metade da vida de base, para se somar à bateria. Sozinho, dá o mesmo de antes
  (150). Os dois juntos dão 175; no corpo, a blindagem e o casco juntos dão 1.400.

### 163.5. O último estudo

- **Quando abre:** depois de 8 estudos na partida, a Terra pede o último. É o lugar não lido de nível mais alto, o
  mais longe da base, com outra cor na bússola e aberto a qualquer hora. Se todos já foram lidos, reabre o de nível
  mais alto.
- **Como é:** vale nível 5 no tempo e na horda: 180 s, a primeira onda de 100 insetos e a mistura do nível 5, com a
  vespa-bomba e uma matriz de vez em quando.
- **O feixe:** um cilindro de luz que sobe do lugar com o progresso, até 900 m. É a transmissão final.
- **Se perder:** com o drone chamado de volta ou o estudo perdido, o pedido continua de pé.
- **Se vencer:** "PLANETA ESTUDADO".

### 163.6. A tela do fim

- **A mesma** para "PLANETA ESTUDADO" e "SINAL PERDIDO".
- **O resumo:** o planeta e o bioma, o tempo, os estudos, a experiência, os insetos mortos e os corpos perdidos. A
  conta dos mortos para quando a partida acaba.
- **O que foi à Terra:** as espécies lidas e os projetos abertos nesta partida.
- **{pular}: "próximo planeta".** Volta ao menu, que salta sozinho para um planeta de outro bioma e desce. Conferido
  uma vez à mão: floresta → alagado, e o jogo montou.

### 163.7. O Arquivo da Terra no menu

- **O botão** fica entre Novo jogo e Ajustes.
- **A tela mostra:**
  - as sondas mandadas e os planetas;
  - as dez espécies: as lidas com a vida, as balas, onde e quando; as outras como "Desconhecida";
  - os lugares estudados por tipo;
  - os seis projetos: os abertos com o efeito e o custo, os fechados com o lugar que os abre;
  - a lista dos planetas, com o resultado de cada um.
- **Voltar** fica numa barra embaixo.

### 163.8. A vespa-bomba ia na base

**O achado:** numa rodada do bot, o último estudo acabou com "O módulo caiu".

- **A causa:** no C++, a vespa-bomba mira o prédio mais perto do mapa todo. Na sonda, o único é o módulo, a 400 m da
  luta, então as bombas dos estudos de nível 4 e 5 voavam até lá. Umas 27 delas derrubam o módulo (4.000 de vida).
- **Já era assim antes da P4:** a vespa nunca ameaçou a sonda. Isso fere o GDD §2 ("a base nunca é atacada").
- **O conserto, sem mexer no C++:** na sonda, o módulo sai do enxame (`Base.tirar_do_enxame`). Ele continua sólido na
  grade, e os insetos o contornam. Sem prédio para mirar, a bomba vai ao alvo da onda: a sonda e o drone.
- **O efeito:** os estudos de nível 4 e 5 ficam mais duros que antes, porque agora as bombas caem em cima da luta. No
  bot, com o corpo de 99.999 de vida, a sonda tomou 2.713 no último estudo.

### 163.9. A conferência

- **`--foto-sonda --arquivo`** (novo), 13 fotos:
  - começa com o arquivo vazio;
  - estuda uma sonda antiga e o casco abre;
  - lê a carcaça de um corredor;
  - mostra os cartões;
  - compra os seis projetos;
  - faz o último estudo com o feixe e mostra a tela da vitória.
  - Resultado: `SONDA ARQUIVO OK`. Com 40% do último estudo, o enxame chegou ao teto de 1.200 vivos, a 29 fps no Mac.
- **`--foto-arquivo`** (novo): a tela do arquivo no menu, vazia e cheia.
- **Sem regressão:** `--foto-sonda`, `--foto-sonda --armas`, `--foto-sonda --noite --bando` e `--foto-orbita`
  continuam OK. Nenhum erro de script.
- **As fotos** ficam em `tools/capturas/p4_arquivo/`, fora do git.

Isso não substitui ele jogar.

### 163.10. Para ele julgar jogando

- **Os números:**
  - 8 estudos até o último;
  - o último com 180 s e a horda do nível 5;
  - 8 s e 50 de experiência por carcaça;
  - os custos e os efeitos dos seis projetos.
- **Se o último dá para vencer:** o bot só venceu com o corpo de 99.999 de vida. Foram 7 ondas, uns 1.600 insetos no
  total, e agora com as bombas na sonda. A 29 fps no Mac, é a luta mais pesada do jogo.
- **O som da transmissão** (`transmissao`) toca a cada estudo e a cada leitura. É o suspeito do "som de telefone"
  de que ele não gostou.
- **O feixe e os cartões** estão em cinza.

**O que a build do PC vai pedir:** a `.so` do Linux não muda, porque o C++ ficou igual.

## 164. Ficar no planeta estudado

**A pergunta dele (2026-12-07):** "se o jogador quiser continuar jogando no mesmo planeta com os recursos que ele
desbloqueou, como ele faria?" Não tinha como: a vitória acabava a partida, e a tela do fim só levava ao próximo
planeta. Propus a opção de ficar; ele: "pode fazer agora".

**Na mesma conversa ele anotou um defeito** para quando houver espaço: a câmera treme atrás do drone voltando à base.
Está no `docs/PLANO-SONDA.md` §8, a lista nova dos defeitos da sonda.

### 164.1. Como ficou

- **A tela da vitória** tem duas saídas: {pular} próximo planeta e {agir} ficar neste planeta. A derrota segue só com o
  próximo planeta: a sonda acabou.
- **Ficando** (`Partida.ficar`, `Jogo.ficar_no_planeta`, `ModoSonda.ficar`):
  - a partida volta a correr com tudo o que foi comprado e a experiência que sobrou;
  - os lugares que sobraram, as noites, os bandos e as carcaças seguem como antes;
  - a conta dos mortos volta a andar;
  - o feixe da transmissão final fica de pé e pulsando, como marco: chamar o drone de volta ou perder um corpo não o
    apaga mais;
  - no canto, no lugar do "último estudo", fica "PLANETA ESTUDADO · o próximo, pela pausa".
- **O arquivo da Terra** já guarda o planeta como estudado na vitória. Se o drone cair depois, o registro segue
  vencido; o resto (estudos, experiência, mortos) continua sendo anotado a cada transmissão.
- **Partir:** a pausa ganha "Partir para o próximo planeta", só com o planeta estudado. Ele traz de volta a tela do fim,
  "PLANETA ESTUDADO", com o resumo de tudo o que se fez no planeta, e as duas saídas de novo.
- **Cair depois de ficar:** a tela é a do "SINAL PERDIDO", com a linha "o planeta já estava estudado: o arquivo da
  Terra o guarda".

### 164.2. O que ficar não muda

- **O save da sonda ainda não existe:** fechar o jogo ou voltar à órbita perde a partida, estudado ou não.
- **Não há mais nada a vencer** no planeta depois do último estudo. É um modo livre: os estudos que sobram dão
  experiência para comprar o que faltou.

### 164.3. A conferência

O bot `--foto-sonda --arquivo` ganhou o fim novo: vence, fica, confere a partida correndo com o feixe, abre a pausa
com o "Partir", parte, e fotografa a tela do fim de novo e a do sinal perdido depois de ficar.

- **A horda do último estudo vai embora:** na vitória ela recebe a ordem de recuar. Ficando logo em seguida, havia 442
  insetos a menos de 30 m da sonda aos 4 s, 19 aos 14 s e 15 aos 24 s. A vida do corpo não mudou nesse tempo:
  quem recua não morde.
- **No disco**, depois de partir, o planeta segue `venceu: true`.
- `SONDA ARQUIVO OK (16 fotos)`, sem erro de script.

## 165. P5: a calma

**O pedido dele (2026-12-07):** "pode seguir pra p5". Os passos estão no `docs/PLANO-SONDA.md` (P5). A regra: cada
sinal diz alguma coisa a quem joga, não é só enfeite. Os números são primeiros chutes, e o visual é em cinza, feito
com o que já existia.

### 165.1. Os destroços das sondas que vieram antes (`destrocos.gd`)

- **Onde:** 4 por planeta, pela semente, cada um entre dois lugares. Ficam a mais de 150 m da base, a mais de 60 m
  dos lugares e dos ninhos e a mais de 120 m um do outro.
- **Como são:** o `andador.glb` da própria sonda, enferrujado, tombado, meio enterrado e sem uma ou duas patas. Uma
  luz vermelha pisca devagar, fraca de dia e forte de noite: de longe, no escuro, chama a explorar.
- **Na bússola:** só depois de visto (a menos de 80 m), com um ícone cor de ferrugem e a distância embaixo.
- **A caixa-preta:**
  - **Quando:** △ a até 10 m. O drone lê em 5 s, sem horda, uma vez por destroço.
  - **O diário:** uma linha do que ela viu. São 12, sem repetir; as lidas ficam no arquivo da Terra.
  - **O que sobrou nela:** a munição reposta na hora, sem chamar os drones da base.
  - **Para onde ela ia:** o lugar mais perto que a sonda ainda não conhece aparece na bússola, a qualquer distância.
  - **O cartão** fica 14 s na tela. O som é o `escaneado`, não o da transmissão.
- **Os insetos atravessam os destroços:** nenhum bloqueio novo no C++.

### 165.2. Os rastros (`rastros.gd`)

- **Por onde vão:** de cada ninho para os dois lugares mais perto dele. São 1.557 marcas no mapa de teste, uma
  MultiMesh por trilha, sem sombra.
- **Como são:** pares de marcas escuras, como passos de inseto, mais um pisado fraco em volta, porque os pares sozinhos
  sumiam na textura do deserto. Fortes perto do ninho e falhando perto do lugar.
- **De longe:** as marcas somem entre 70 e 110 m.
- **No Mac**, olhando ao longo de uma trilha: 128 fps com os rastros e os destroços, 128 sem eles.

### 165.3. Os sons de longe (`sons_longe.gd`, `ModoSonda.calma()`)

- **Quando:** só na calma, a cada 25 a 50 s. A calma é sem luta, com o drone guardado, sem os drones de manutenção
  vindo, sem bando e sem inseto perto.
- **De onde:** da direção do lugar não lido (aberto ou não agora) ou do ninho vivo mais perto, entre 30 e 350 m. O som
  nasce a 70 m da sonda, nessa direção.
- **Os sons**, todos do que já havia em `assets/sons`:
  - de dia, um estalo (a `mordida` mais grave) ou um zumbido curto;
  - de noite, o `inseto_grito` mais grave e baixo.
- **No bot:** o som veio do rumo 41°, e o alvo (um ninho a 96 m) estava no rumo 41°. Com um bando ativo, nenhum som.
- **O volume** não foi conferido de ouvido.

### 165.4. O vigia na crista (`vigia.gd`, `BandoNoite.chamar`)

- **Quando e onde:** a cada 3 a 5 min de calma andando (de noite, o dobro). Ele aparece num ponto alto que a sonda
  vê, a 65–110 m, longe da base. A espécie é a do nível da área, menos o zumbidor, que voa. Um estalo da direção dele
  avisa; a tela não diz nada.
- **Por que 58 m e não 45:** o único jeito de um inseto ficar parado no enxame é ser um guarda (`soltar_guarda`), e
  um guarda caça a partir de 55 m. Por isso:
  - ele grita e some com a sonda a menos de 58 m, e aparece a 65–110 m;
  - para matá-lo calado, a sonda atira de 58 a 70 m (o alcance da metralhadora é 70 m).
- **O tiro perto:** um tiro que passa a menos de 15 m dele dá 2 s para matá-lo. Uma rajada ou um foguete matam a
  tempo; o morteiro, provavelmente não.
- **Como some:** pelo `recuar` do enxame, que vale para todos. Por isso ele só grita e some na calma; numa luta, é
  mais um guarda. O efeito de lado: os guardas soltos de algum ninho, se houver, recuam junto.
- **De noite, o grito chama um bando** do lado dele, 10 s depois. No bot, o bando veio do rumo 240°, e o vigia
  estava no 241°.
- **Morto calado:** não chama nada, e a carcaça dele mostra a dica de leitura.
- **Num mapa plano** (o alagado), ele fica em qualquer ponto à vista, não numa crista de verdade.

### 165.5. A conferência

- **`--foto-sonda --calma`** (novo), no deserto 4242 e no alagado 77, confere:
  - o destroço de dia e de noite, com a luz vista de longe;
  - a caixa-preta: as balas de 300 para 1.500, e um ninho abandonado a 272 m revelado além do alcance da bússola;
  - os rastros na tela;
  - um som de longe no rumo certo;
  - o vigia que fugiu com a sonda a 51 m, o que chamou o bando de noite e o que morreu calado a 68 m.
- **Sem regressão:** `--foto-sonda`, `--armas`, `--arquivo`, `--noite --bando` e `--foto-orbita` continuam OK.
  Nenhum erro de script.
- **Uma rodada do `--bando` no alagado** teve o bando indo para longe da sonda, com 0 mortos. Duas rodadas de novo
  saíram normais. O código da P5 não passa por ali; o mais provável é o caminho em volta da água. É o mesmo "fica de
  olho jogando" da §161.
- **Um risco nos bots:** um vigia pode aparecer no meio de outro bot, porque o primeiro vem com 3 min ou mais. Nas
  rodadas desta vez, nenhum apareceu.

Isso não substitui ele jogar.

### 165.6. Para ele julgar jogando

- **Os números:**
  - 4 destroços por planeta;
  - a leitura em 5 s;
  - um som a cada 25 a 50 s;
  - um vigia a cada 3 a 5 min, e o dobro de noite;
  - as distâncias de 58 e 65–110 m.
- **O volume dos sons de longe.**
- **Se o vigia se vê na crista:** ele é pequeno contra o céu. O destroço e os rastros são cinza da P5; a cara vem na
  P6.

**O que a build do PC vai pedir:** a `.so` do Linux não muda, porque o C++ ficou igual.

## 166. O save da sonda

Pedido dele depois da P5 (2026-12-08): "pode fazer o save". O Continuar do menu agora volta à partida da sonda. O
plano está em docs/PLANO-SONDA.md ("O save da sonda").

### 166.1. Quando grava

- **Só na calma** (`ModoSonda.calma`): sem luta nem bando, o drone guardado, os drones de manutenção parados e
  nenhum inseto vivo a 60 m da sonda. Fora da calma, os insetos que estão perto não iriam para o save, e voltar
  seria uma fuga.
- **A cada 30 s de calma** (`GRAVA_A_CADA`). Sem calma, tenta de novo a cada segundo.
- **Logo no começo da partida nova**, na primeira calma.
- **Ao sair**, pela pausa (Voltar à órbita ou Sair do jogo) ou fechando a janela, se for calma.
- **A pausa diz de quando é o save:**
  - na calma: "Salvo há 4 min. Sair agora grava de novo.";
  - fora dela: "Salvo há 4 min, na calma. Sair agora volta a ele: o que veio depois se perde.";
  - antes do primeiro: "Ainda sem save: ele grava na calma. Sair agora perde a partida.".
- **Só a partida que desceu da órbita grava.** A aberta direto (`--sonda`) e a dos bots não mexem no save do jogador.

### 166.2. O que volta

O retrato da partida (`ModoSonda.retrato`) leva:

- os lugares estudados, o último estudo pedido e o planeta estudado (a sonda ficando);
- a experiência, as compradas e as pendentes; os estudos, os corpos, os mortos e o tempo;
- as espécies vistas e lidas, os projetos abertos e as caixas-pretas lidas;
- onde a sonda está, para onde ela e a câmera olham;
- a vida do corpo e do drone;
- a munição de cada arma (`SondaArmas.retrato`): as balas, os foguetes e a reserva, os obuses, os morteiros, o
  tanque e a reserva do lança-chamas, as minas no tambor, as balas da aranha e dos drones de apoio;
- a aranha e os drones de apoio caídos: voltam caídos, esperando o conserto (`ja_caida`, sem a explosão);
- a hora do dia e as noites (`DiaNoite.retomar`, sem o aviso de "a noite chegou");
- os ninhos caídos (já queimados) e os feridos (`Ninhos.retrato`);
- os destroços vistos e lidos, a linha do diário de cada um e os lugares que eles mostraram na bússola.

A peça pendente continua pendente: com a calma, a base manda os drones de manutenção de novo, como depois de uma luta
(`RETOMA`). O pedido de conserto também.

**O que não volta:** os insetos (a calma não tem nenhum perto), a sucata dos corpos de antes, as minas no chão
(gastas, como se tivessem estourado) e a aranha cravada (volta ao corpo).

### 166.3. O fim da partida e o menu

- **Perdida** (o drone caiu): o save é apagado, e o Continuar fica apagado.
- **Vencida:** grava na hora a sonda já ficando no planeta estudado. Fechando o jogo na tela da vitória, o Continuar
  volta a ele, com o feixe de pé.
- **O próximo planeta e o Novo jogo** apagam o save. O aviso do Novo jogo agora diz "O jogo salvo em <planeta> (N
  estudos) será perdido".
- **O arquivo da Terra:** o Continuar segue no mesmo registro de partida (`ArquivoTerra.continuar_partida`), sem
  contar uma sonda nova.
- **O arquivo do save** é o de antes (`user://relatorio.save`, com a cópia `.anterior`), na versão 4. Os saves do
  jogo antigo não abrem.

### 166.4. A conferência

`--foto-sonda --save` (novo) grava em `user://teste_sonda.save`, nunca no do jogador. Rodou no deserto 11 e no
alagado 23:

- a partida nova gravou logo;
- no estudo de nível 1, com a horda, não gravou; longe, com a horda desistindo, gravou em uns 9 s de jogo;
- a partida mexida (seis compradas e uma pendente, munição gasta, a aranha caída, um ninho caído e outro ferido, uma
  caixa-preta lida, a tarde, a sonda a 260 m da base) gravou ao sair, e o jogo foi montado de novo pelo save;
- **na volta, os 30 campos do retrato saíram iguais**, e o que se vê também: as metralhadoras, os foguetes, a vida
  máxima do corpo e do drone, a velocidade das pernas, o ninho caído, a caixa lida, o lugar revelado, a aranha
  caída, a hora, o mesmo registro no arquivo da Terra (as sondas não contaram de novo). As duas fotos (antes e
  depois) mostram o mesmo lugar e a mesma tela;
- a blindagem pendente chegou pelos drones (vida máxima de 800 para 1.200);
- vencida, o save tem a sonda ficando; ficando e com o drone caído, o save sumiu.

- **O Continuar pelo menu de verdade:** o bot do save deixa uma cópia para a foto da órbita (`--foto-orbita`), que lê
  o save de teste sem gravar. O menu mostrou "Continuar · salvo em 08/12 07:57"; o aviso do Novo jogo mostrou "O jogo
  salvo em Brethun II (1 estudo) será perdido"; e o Continuar desceu pela cortina até a sonda no mesmo lugar, com "de
  volta a Brethun II" na tela.
- **O custo:** a calma é olhada uma vez por segundo, só quando o save está para sair; o arquivo tem uns 2,5 kB. O fps
  não foi medido.

Isso não substitui ele jogar.

### 166.5. Para ele julgar jogando

- Se 30 s entre um save e outro está bom.
- Se a sonda voltando no mesmo lugar, sem os insetos de longe, parece certo.

### 166.6. A build no PC (pedido dele, 2026-12-08)

- **A `.so` do Linux foi refeita no PC.** A que estava lá era de 06/12, de antes do C++ 2026120701 (§150), então ela
  não tinha o saltador que não gruda no drone. Compilada em `~/Builds/relatorio-final/enxame`, com o SCons da pasta
  ao lado e `use_static_cpp=no` (o PC não tem a libstdc++ estática; a de antes também ligava a do sistema). O md5 é
  `d7291055…`; a cópia está em `bin/` (fora do git).
- **O teste rápido lá,** numa pasta à parte (`~/Builds/relatorio-final/teste`): a biblioteca na versão 2026120701 e
  o jogo montado, sem erro.
- **A build foi para `~/Games/RelatorioFinal`** (executável `7c41b89b…`). O jogo não estava aberto. O save e o
  arquivo da Terra de lá foram copiados antes para `~/Builds/relatorio-final/save-20261208-<hora>`. O save de lá é do
  jogo antigo e não abre: o Continuar fica apagado até a primeira partida nova gravar.
- **O modo de teste** (`tudo_liberado`) segue ligado no PC: a experiência não cai abaixo de 4.000.

## 167. O retorno da jogada de 2026-12-08: a água, a horda que girava e o ✕ que fechou o jogo

Ele jogou a build da §166.6 no PC e mandou oito pontos. Três eram para agora (abaixo); os outros foram para o plano
(docs/PLANO-SONDA.md): a base viva, a sonda que se suja e a tela de carga com vídeo, na P6; o impacto dos tiros, em
aberto, com a pergunta se entra antes da P6; e uma sessão à parte para os sons, aberta para trabalhar com ele.

### 167.1. Os insetos atravessam a água rasa

- **O que ele disse:** num planeta quase todo coberto de água, os insetos não entrarem nela parece errado. Rio ou
  lago fundo, tudo bem; água abaixo da cabeça, não.
- **Antes:** a água mais funda que 0,25 m fechava o chão do enxame (`Paisagem._fechar_lagos`, desde a §62).
- **Agora:** só a mais funda que 1 m (`FUNDO_FECHA`). Os insetos comuns têm o lombo na altura do peito de um robô de
  1,70 m, e a cabeça a uns 1 m do chão.
- **As medidas, em três alagados:** a água de 0,25 a 1 m é uns 13% do território; a mais funda que 1 m, uns 5%. As
  células fechadas caíram para umas 10 a 11 mil (eram umas 37 mil no alagado da §62).
- **No bot** (`--foto-sonda --horda-depois`, alagados 23 e 77), os insetos pisaram na água no estudo (171 e 83 vezes
  contadas), o mais fundo a 1,16 e 0,90 m. As trilhas secas da §62 continuam.
- **O que não mudou:** a velocidade na água é a mesma do seco. Andar mais devagar no raso pede o C++; fica como
  ideia, se ele quiser.

### 167.2. A horda que sobra vem atrás da sonda

- **O que ele viu:** depois do primeiro estudo, ele saiu de perto, e os insetos que sobraram ficaram girando em
  volta da pedra estudada por alguns minutos antes de ir embora.
- **Por quê:** o caminho do enxame continuava apontando para o meio do lugar, que fica dentro do modelo (a pedra).
  Sem chegar, eles rodavam em volta. E a horda só desistia com a sonda a 80 m do lugar ou depois de 150 s.
- **Agora:**
  - acabado o estudo, o caminho passa a apontar para a sonda, a cada 3 s, como o bando da noite;
  - ela desiste com a sonda a 80 m do lugar (como antes), com o corpo caído ou depois de 45 s (eram 150);
  - o aviso na tela agora diz "A HORDA VEM ATRÁS · mais N m longe do lugar e ela desiste".
- **No bot** (deserto 11 e dois alagados), com a sonda parada a 40 m do lugar e sem atirar: em uns 7 a 9 s, todos os
  que sobraram estavam a menos de 12 m dela, e nenhum no lugar. A horda desistiu aos 45 s.
- **Para ele julgar jogando:** os 45 s, e se a horda que vem atrás pesa demais depois de um estudo difícil.

### 167.3. O ✕ na tela da derrota fechou o jogo

- **O que ele disse:** perdeu, apertou ✕ para ir ao próximo planeta, e o jogo fechou.
- **O log do PC não foi lido:** o PC desligou antes. Fica anotado para confirmar a causa (PLANO-SONDA §8).
- **No Mac, um bot novo** (`--foto-sonda --proximo`) perde a partida, aperta e solta o ✕ do controle como um dedo, e
  chegou ao planeta seguinte sem fechar. No caminho apareceram dois problemas, os dois consertados:
  - **a tela do fim trocava de cena no meio do toque.** A cena do jogo sai da árvore na hora, e a linha seguinte
    (`set_input_as_handled`) dava erro de script. O toque não ficava marcado como usado, e um toque repetido (o
    controle pela Steam pode mandar dois) chamaria a troca de novo. Agora o toque é marcado antes, e a volta à
    órbita acontece uma vez só (`Jogo._saindo`);
  - **o menu da órbita deixava os botões vivos durante o salto para o próximo planeta.** Um segundo ✕, ou o mouse
    parado em cima de "Sair" (o mesmo mouse parado da anotação do "Arquivo da Terra" sempre destacado), podia
    acionar um botão. "Sair" fecha o jogo sem perguntar. Agora, no começo do salto, os botões ficam desligados.
- Depois do conserto, o bot chegou a um planeta de outro bioma (deserto → alagado), sem erro.

### 167.4. A resposta sobre o impacto dos tiros

Ele perguntou se dá para melhorar o efeito onde a bala bate, ou se é limite da Godot ou falta de trabalho 3D dele.
Dá, e não é nenhum dos dois: é um trabalho de efeitos (poeira e terra espirrando, lascas, faísca na pedra, marca no
chão, o esguicho e o tranco no inseto, pedaços na morte). A lista e a pergunta de quando estão no plano, §7.

**O que a build do PC vai pedir:** a `.so` do Linux não muda, porque o C++ ficou igual. O PC estava desligado no fim
desta seção.

## 168. O impacto dos tiros vai para a P6; a câmera atrás do drone e o destaque do menu

2026-12-08. Ele respondeu à pergunta da §167.4: o impacto dos tiros fica na P6. Antes dela, dois defeitos anotados
no plano (PLANO-SONDA §8) que não dependiam dele.

### 168.1. O impacto dos tiros na P6

O item saiu do "Em aberto" (§7) e virou o primeiro passo da P6, antes do que é só cara: ele mexe no jogar (saber que
acertou e onde).

### 168.2. A câmera tremendo atrás do drone voltando à base

- **O que ele viu** (2026-12-07): com o corpo caído, a câmera vai atrás do drone e fica indo para a frente e para
  trás.
- **A causa:** a câmera desenha o ponto que segue entre os dois últimos passos da física (para não dar trancos), mas o
  drone só anda nos passos e era desenhado onde o último o deixou. A 15 m/s, são 25 cm por passo: com a tela mais
  rápida que os 60 passos por segundo, o drone pulava na frente da câmera lisa, e voltava. Além disso, a câmera e a
  `ModoSonda` tinham a mesma prioridade na física, e pela ordem da árvore a câmera podia guardar o ponto um passo
  atrasado.
- **O conserto:**
  - o drone solto (fora do corpo) é desenhado entre os dois últimos passos, com as mesmas contas da câmera
    (`DroneEstudo.pos_suave`); guardado no corpo, segue preso ao casco, que é desenhado nos passos;
  - a câmera e o drone guardam a posição depois de quem os move (`process_physics_priority = 10`).
- **No bot** (`--foto-sonda --camera-drone`: a tela solta, o corpo cai a 260 m da base e o voo é medido por 4 s), a
  75 quadros por segundo no Mac: o drone anda na tela, de um quadro para o outro, 0,39 px em média (máximo 7,4 px,
  num quadro mais lento); desenhado nos passos, como antes, eram 3,18 px em média (máximo 14,3 px).

### 168.3. "Arquivo da Terra" sempre destacado no menu

- **A causa:** no tema dos menus (`Estilo.tema`), o mouse por cima e o foco usavam o mesmo destaque. Com o ponteiro
  parado em cima de um botão (no Modo Jogo da Steam ele fica escondido, mas continua lá), esse botão seguia aceso
  enquanto o foco andava pelo controle: dois destacados, e o do mouse nunca saía.
- **O conserto:** o destaque é só o do foco. O mouse por cima continua destacando, porque já dá o foco ao botão
  (`Estilo.botao`).
- **No bot** (`--foto-arquivo`, foto `arquivo_0b_mouse_parado`): com o mouse parado no "Arquivo da Terra" e o foco
  levado a "Ajustes", só "Ajustes" fica destacado.

## 169. P6, o primeiro passo: o impacto dos tiros

2026-12-08. O pedido dele: "no mundo real uma bala desse calibre faz um buraco grande pelo tamanho da força, mas no
jogo ele não tem quase efeito nenhum onde bate". A decisão dele (§168.1): é o primeiro passo da P6.

### 169.1. O que havia e por que não se via

O impacto visceral (doc §49) já fazia quase tudo: a terra, a marca, o esguicho, o tranco do inseto (H2) e os cacos.
Faltava escala. Um bot novo (`--foto-sonda --impacto`) fotografa a metralhadora no chão a 25 m, o canhão no chão,
uma pedra e uma horda, cada um com a câmera do jogo e de perto. As fotos de antes mostraram:

- **no chão, na distância da luta, nada:** o tufo de terra tinha 55 cm e a cor do chão; os respingos, 6 cm;
- **a marca da bala era um furinho:** a folha `marca` tem um furo de uns 4% do quadro, e o quadro tinha 35 a 50 cm;
- **as marcas sumiam embaixo do chão desenhado:** o Terrain3D, com o relevo fino, fica alguns centímetros acima do
  chão da colisão e da grade de alturas, e o quadro ia a 2 cm dela;
- **no inseto a 30 m, só um ponto:** as gotas de 15 cm não chegam lá.

### 169.2. O que mudou

Tudo cresceu pela força do calibre (`forca`): 1 na metralhadora da sonda, 0,8 nas torres, 0,55 na aranha e 0,45 nos
drones de apoio.

- **A bala no chão:**
  - um estalo claro;
  - o jato de terra, mais escuro que o chão e mais alto que a sonda;
  - a poeira clara, que pega sol e se destaca do chão;
  - os respingos;
  - a poeira que fica 3 s no ar e engrossa no fogo contínuo, mostrando onde a rajada bate;
  - dois ou três torrões;
  - um buraco de 75 cm a 1 m.
- **A bala na pedra:** faíscas maiores, pó cinza, lascas de pedra e a marca maior.
- **Os torrões e as lascas:** são pedaços como os cacos de casca, no mesmo lote (agora de 480), mas desenhados num
  caroço fosco de poucas faces. Na lasca brilhante da casca, saíam como plástico.
- **O buraco** (folha nova `cratera`, feita por código em `tools/texturas_visceral.py`): o fundo escuro e torto, a
  borda revirada, os raios da terra jogada e os torrões em volta, tingidos pela cor do chão do planeta. Ele tem um lote
  só seu, e as marcas antigas ficam para a pedra e os muros.
- **As manchas e as marcas são puxadas 18 cm para a câmera** no shader (`mancha.gdshader`), e não somem mais embaixo
  do relevo.
- **O inseto:**
  - o estalo na cor do sangue maior;
  - mais gotas e maiores;
  - a névoa de gosma que se vê de longe;
  - a mancha no chão em 60% dos acertos (eram 45%).
- **A morte do inseto:** um estalo, mais gosma, a névoa maior e de 5 a 9 cacos (eram de 3 a 6).
- **As explosões perto do chão** (canhão, morteiro, foguetes, minas, torre pesada):
  - a coluna de terra;
  - de 4 a 10 torrões em roda;
  - a poeira que demora 4 s a baixar;
  - um buraco de até 9 m, mais claro que o das balas. Escuro e grande, ele parecia uma mancha de óleo.

### 169.3. No bot

- **Mundo:** deserto, semente 11.
- **Na distância da luta:** o jato de terra das balas e os buracos aparecem; no chão ficam as crateras (88 numa
  rodada) e os torrões. O canhão deixa a coluna, os torrões e o buraco grande.
- **O fps no Mac:** 76 parado e 75 com a rajada no chão. A poeira que dura 3 s sai numa bala sim e na outra não, para
  não juntar nós demais.
- **Fica para ele julgar jogando:** o tamanho do jato e do buraco, e se a poeira atrapalha a mira no fogo contínuo.
- **O que não mudou:**
  - o som do impacto no chão (não há um; fica com a sessão dos sons);
  - cavar o relevo de verdade (§7 do plano: caro e fora da grade do enxame).

## 170. Os tiros na água

2026-12-08. O pedido dele: "não esquece do efeito de tiros na água".

### 170.1. O que acontecia

A água dos lagos é só um plano desenhado, sem colisão. A bala atravessava a água e o efeito saía no fundo do lago:
terra, torrões e buraco embaixo d'água. A granada do canhão, o morteiro e o foguete também passavam pela água e
estouravam no fundo ou na margem.

### 170.2. O que mudou

- **A bala na água:** o efeito sai onde a bala cruzou a superfície, e não no fundo.
  - a coluna branca do respingo e as gotas;
  - uma névoa baixa;
  - o anel que abre na água;
  - nada fica: sem buraco e sem torrões.
- **Granada, morteiro e foguete:** a espoleta pega na água (`Visceral.cruza_agua`, no voo da `Pilotagem`), e o
  estouro sai na superfície.
- **A explosão na água:**
  - o fogo sobe para a superfície (`Visceral.na_superficie`, em `EfeitosTiro.explosao`);
  - no lugar da cratera, uma coluna d'água alta;
  - uma chuva de gotas e a névoa que fica;
  - dois anéis que correm pela água.
- **A poeira clara e o respingo não acendem mais no escuro.** As partículas não pegam luz e brilhavam à noite. Agora o
  `DiaNoite` baixa o brilho delas (`Visceral.claro`: 1 de dia, 0,3 de noite).
- **O lago de gelo conta como chão.** Lá, a bala faz o buraco de sempre.

### 170.3. No bot

- **Mundo:** alagado, semente 23 (`--foto-sonda --impacto --bioma=alagado`). O bot procura um lago com mais de 60 cm
  de fundo perto da sonda.
- **Resultado:**
  - 20 balas respingaram na água, a 48 m;
  - a granada do canhão estourou na superfície e fez a coluna d'água;
  - o fps não mudou (76 parado, 75 com a rajada).
- **Um erro achado no caminho:** a altura no `Vector3` tem menos casas decimais que o nível da água. A comparação exata
  dava falso, e a explosão na água fazia a cratera de chão. Agora a comparação tem folga.


## 171. A RECON-02 no jogo

2026-12-08. A decisão dele: "vamos seguir pelo drone A, mas remove a antena. Ok, pode implementar".

- **A sonda** do jogo agora é a RECON-02 da 3ª versão. O modelo novo é `assets/armaduras/recon02.glb`, e o
  `andador.glb` antigo ficou sem uso.
- **O drone** é a mente A, o casco de chapas, sem a antena. O modelo é `assets/armaduras/mente.glb`.
- **Como o modelo sai:** os dois saem do mesmo desenho das pranchas, por `tools/recon02_glb.py`, sem Blender.
- **O que mudou no jogo:** as armas atiram das bocas do modelo novo, e o drone entra no encaixe do peito. Os pistões
  das patas têm três estágios.
- **O detalhe** está no `docs/VISUAL-SONDA.md` §9.

### 171.1. O primeiro retorno dele

- **O pedido:** "levanta um pouco mais a torre ou abaixa um pouco as pernas", porque os canos pareciam bater nos
  rolamentos dos joelhos.
- **As metralhadoras:** ficam fixas, e a peça onde elas se encaixam é que se move, com um pequeno afastamento da
  torre.
- **O tamanho:** a sonda parecia "curta demais para tantas pernas", e o chassi esticou 1 m.
- **A torre:** subiu 30 cm. Mexer nas pernas mudaria o andar.
- **O 2º retorno:** "aumenta o corpo da sonda pra cima ao invés de usar esse anel alto entre torre e o corpo". O teto
  subiu 30 cm e o anel voltou a ser curto. O detalhe do alto do corpo fica para a próxima conversa com ele.
- **O detalhe:** `docs/VISUAL-SONDA.md` §9.1.
- **Para a lista futura** (`PLANO-SONDA` §7): reimaginar a pancada do □.

### 171.2. O 3º retorno: o rolamento, as patas e o corpo

- **As patas se encavalavam andando.** O pé agora não passa de 0,55 m do descanso: a passada encurta e a cadência
  sobe, com a mesma velocidade. Correndo, a menor folga entre pés vizinhos foi de 0,23 m para 0,85 m.
- **O rolamento do quadril** (o tambor das casas dos quadris da sonda antiga) volta no lugar do braço com os dois
  tubos. Já está no modelo, desligado até ele escolher o corpo.
- **O corpo "quase apenas um cubo esticado":** a folha 2D tem três caminhos, A armadura em níveis, B casco de nave e C
  chassi aparente (`tools/recon02_corpo.py`).
- **Ele escolheu a A, armadura em níveis.** O corpo A e o tambor do quadril estão no `recon02.glb`.
- **O detalhe:** `docs/VISUAL-SONDA.md` §9.2 e §10.


## 172. Os destacáveis: o drone padrão e a aranha

2026-12-08. O pedido dele: um drone padrão para todo drone que voa, mudando só a ferramenta e o tamanho (a arma, o
conserto, a caixa de munição num drone 1,5 vez maior), e a aranha de suporte.

- **O drone padrão:** um corpo só, com o engate na barriga. As ferramentas são a arma (apoio), a solda (manutenção)
  e a caixa de munição (carga, 1,5×). Os três caminhos são A quatro dutos, B braços dobráveis e C um duto só.
- **A aranha:** A RECON pequena, B disco cravador e C torre com estabilizadores. A folha mostra cada uma andando,
  cravada e guardada na baia.
- **A folha:** `python3 tools/destacaveis.py`. Ele escolheu o drone B e a aranha A (§173).
- **Na lista futura** (`PLANO-SONDA` §7): uma oficina na base para trocar o corpo da sonda (as outras propostas do
  corpo) e a personalização das cores das patas, da torre, do corpo, das luzes e do drone.
- **O detalhe:** `docs/VISUAL-SONDA.md` §11.

## 173. O drone B e a aranha A no jogo

2026-12-08. A escolha dele: "drone B, aranha A (coloca o cano da arma na torre da aranha ao centro). Se nao fugir
muito do design, coloca a arma do drone e da aranha um pouco maior e uma caixa de muniçao em algum lugar que
realistamente faria sentido".

- **Os desenhos:** `tools/destacavel.py`. As armas estão 35 % maiores. A caixa de munição fica do lado da arma no
  drone (sobe e desce com ela) e do lado da torre na aranha (gira com ela), com a calha até a arma. O cano da aranha
  sai do meio da torre.
- **Os modelos:** `drone.glb`, `drone_arma.glb`, `drone_solda.glb`, `caixa_municao.glb` e `aranha.glb`, por
  `tools/recon02_glb.py`.
- **Na sonda:** os drones de apoio ficam deitados nas baias da frente, e a aranha fica dobrada na de trás da direita,
  que cresceu.
- **O drone padrão no jogo:** `DronePadrao` serve para todo drone que voa. O de apoio leva a arma e mira subindo e
  descendo o cano. O de manutenção e o construtor da base levam a solda. O de carga é 1,5 vez maior e leva a caixa
  nos cabos.
- **A aranha no jogo:** a torre gira com o cano no meio. As patas seguem os pés pela conta da coxa e da canela; os
  pés andam, cravam e dobram como na folha.
- **O dano, mais baixo:** o pedido dele, "o dano do drone e da aranha sao 50% do dano de uma metralhadora da sonda
  certo? POde ser menos, coisa de 30% pra nao facilitar demais". Era a metade da bala da sonda (§160). Agora a bala
  do drone de apoio e a da aranha fazem 30 % da bala da sonda (0,6). Como eles atiram mais devagar que a
  metralhadora da sonda (9,8 balas por segundo), por segundo ficam assim:
  - o drone de apoio: 3 de dano por segundo, 15 % de uma metralhadora da sonda (eram 5, 26 %);
  - a aranha: 3,6 de dano por segundo, 18 % (eram 6, 31 %).
- **As fotos de perto:** `godot --path . -- --foto-sonda --destacaveis`, em `tools/capturas/destacaveis/jogo/`. Mostram
  as baias, a aranha andando e cravada, o drone de apoio, o de carga e o de manutenção.
- **O detalhe:** `docs/VISUAL-SONDA.md` §11.3.

## 174. Os menus e o HUD: as fotos e a análise

2026-12-08. A 2ª peça da fase visual. O pedido dele: "vamos começar, tira foto de todos, separadamente e vamos
analisar como melhorar".

- **As fotos:** `bash tools/fotos_telas.sh` tira todas e junta em `tools/capturas/telas/` (39 imagens), com a folha
  de contato `tools/capturas/telas_folha.png`:
  - os menus da órbita;
  - a descida;
  - 13 telas de dentro do jogo, pelo bot novo `--foto-sonda --telas`;
  - os recortes das 10 partes do HUD.
- **A análise:** `docs/VISUAL-HUD.md`. Os problemas de toda tela:
  - a tela não tem a cara da sonda;
  - o mesmo texto aparece repetido;
  - o texto fica solto no mundo, sem fundo;
  - as cores não seguem regra;
  - há partes que se encavalam na pausa, e as ordens ficam em cima da sonda.
- **A proposta:**
  - uma língua só, tirada da sonda;
  - cada informação num lugar;
  - um HUD que muda da calma para a luta;
  - os menus com a mesma moldura;
  - a tela do fim como o relatório do título.
- **Os caminhos em 2D:** A Telemetria, B Relatório e C A mente. Esperam a conversa com ele.


## 175. Os menus e o HUD: os três caminhos em 2D

2026-12-08. O pedido dele: "Faça os 3". São os três caminhos do `docs/VISUAL-HUD.md` §4, cada um com a mesma luta, o
mesmo menu do conserto e das melhorias e o mesmo fim.

- **O script:** `python3 tools/rascunhos_hud.py`. Desenha em HTML sobre fotos do jogo sem o HUD e fotografa no Chrome,
  em `tools/capturas/rascunhos_hud/`:
  - as nove telas;
  - uma folha por caminho;
  - a folha das nove.
- **Os fundos:** o bot `--foto-sonda --telas` grava agora `telas/fundo_calma.png` e `telas/fundo_luta.png`. O da luta
  sai no mesmo quadro da foto do HUD, com o tempo parado.
- **Os caminhos:**
  - **A. Telemetria:** chapas grafite chanfradas, réguas e números de largura fixa.
  - **B. Relatório:** papel escuro, fitas de etiqueta, carimbos e máquina de escrever. É o HUD mais discreto.
  - **C. A mente:** holograma ciano. O estudo vira um anel no mundo, a vida da sonda um arco com as armas, e a horda
    arcos vermelhos em volta da mira.
- **O conserto de passagem:** `Inicio._unhandled_input` lia `_menu.visible` antes do menu ser montado. Os bots vão
  direto ao jogo, e um evento de entrada no começo dava erro de script.
- **O detalhe:** `docs/VISUAL-HUD.md` §5. Espera a escolha dele.

## 176. Os menus e o HUD: a 2ª rodada, mais limpa

2026-12-08. O retorno dele aos três caminhos da §175:

> até achei interessante a ideia de apontar na sonda onde cada peça entra, mas eu queria um hud mais limpo, menos
> texto e mais visual. os botoes de controles nao precisam ficar na tela

- **As regras:**
  - nenhum botão do controle na tela;
  - ícones e medidores no lugar dos rótulos;
  - o menu das melhorias aponta na sonda onde cada peça entra.
- **A foto da sonda para o menu:** o modo novo `--foto-sonda --oficina` (deserto, de três quartos, longe da base)
  grava a foto e `oficina.json`, com onde cada peça cai na tela.
- **Os caminhos** (`python3 tools/rascunhos_hud2.py`, em `tools/capturas/rascunhos_hud/r2/`):
  - **A. Chapas:** placas nos cantos.
  - **B. Anéis:** o holograma.
  - **C. Mínimo:** as armas na mira, a vida numa linha e as peças marcadas na própria sonda.
- **O detalhe:** `docs/VISUAL-HUD.md` §6. Espera a escolha dele.

## 177. Os menus e o HUD: o C escolhido, com os ajustes

2026-12-08. Ele escolheu o C (Mínimo), com ajustes:

- **A mira:** só o calor da metralhadora e a carga do canhão.
- **Embaixo à direita:** os contadores das outras armas.
- **Embaixo à esquerda:** os destacáveis, em mini quadros como os do A.
- **Em cima à direita:** a vida da sonda e a do drone.
- **O menu:** um card destacado, com detalhes e a figura de cada melhoria.

O que foi feito:

- **Os rascunhos:** `python3 tools/rascunhos_hud3.py`, em `tools/capturas/rascunhos_hud/r3/`. São a luta e o menu com
  o card do lança-chamas e o do escâner rápido.
- **As fotos das peças:** o bot `--foto-sonda --oficina` tira agora a foto de perto de cada peça
  (`telas/peca_<nome>.png`). É a figura do card.
- **O detalhe:** `docs/VISUAL-HUD.md` §7. O OK dele veio na §178.

## 178. Os menus e o HUD: o C no jogo

2026-12-08. Ele aprovou o C: "ta bom, pode implementar e vou testar depois."

O que mudou:

- **Os ícones:** `Icones` desenha no jogo os mesmos SVG dos rascunhos, no tamanho da tela.
- **A luta:**
  - a bússola virou a linha fina de 180°, sem letras nem distâncias, com as hordas em traço vermelho;
  - a mira ficou só com o ponto, o arco do calor à direita e o da recarga do canhão à esquerda;
  - as vidas da sonda e do drone ficam em cima à direita;
  - a munição de cada arma fica em quadrinhos embaixo à direita, e os destacáveis embaixo à esquerda.
- **O mundo:** o anel do estudo cerca a marca do farol, com um ponto por onda. Sem texto, o mesmo anel diz:
  - que dá para soltar o drone;
  - que a sonda está longe dele;
  - que a horda vem atrás;
  - que há uma carcaça ou uma caixa-preta para ler.
- **O canto de cima à esquerda:** a experiência, o dia e a noite, o último estudo e a chave do conserto com os
  estados dele.
- **O menu** (`MenuOficina`):
  - a câmera vai para o lado da sonda, com um ponto em cada peça;
  - o card da escolhida tem a câmera da peça ao vivo, os números do jogo e o "pedir";
  - a escolhida que falta aparece na sonda enquanto está escolhida;
  - os projetos da Terra ficam embaixo e o conserto em cima;
  - as setas andam pelos pontos.
- **Os botões:** saíram todos do HUD e do menu, junto com as frases que viraram ícone.
- **O bot novo:** `--foto-sonda --menu --bioma=deserto`, as fotos `telas/oficina_<id>.png`.

O detalhe está em `docs/VISUAL-HUD.md` §8, junto com o que ficou para depois:

- as notícias e os cartões em texto;
- o botão da tela do fim;
- a aranha pequena no card.

**O giro:** ele perguntou se a câmera do menu gira para as peças do outro lado ou das costas. Agora gira:

- ela roda em volta da sonda até ficar de três quartos para a escolhida, quando a peça está a mais de 80° da vista;
- os pontos atrás do corpo ficam apagados;
- a câmera do card olha do mesmo lado.

Falta ele jogar. O build no PC fica para quando ele avisar.

## 179. Os avisos em cima à esquerda, a tela do fim sem botões e a aranha no card

2026-12-08. Mostrei os quatro pontos que tinham ficado da §178. Ele pediu para fazer agora e para juntar os avisos no
canto de cima à esquerda, que estava vazio.

- **Os avisos:**
  - as notícias, o aviso do meio do alto e os cartões da direita viraram uma pilha só, embaixo da experiência e do
    conserto;
  - cada aviso tem um ícone; os alertas ganham a faixa com a cor e o ícone num anel;
  - os que vinham em dobro (aviso e cartão) viraram um só;
  - o cartão das espécies desconhecidas saiu: o número já fica ao lado da bússola.
- **A tela do fim:**
  - o resumo em ícones com o número;
  - o que foi à Terra em fichas;
  - as escolhas em duas cartas que as setas e o mouse apontam, sem botões na tela.
- **A aranha:** no card do menu, a câmera fecha o campo e a aranha enche a foto.

O detalhe está em `docs/VISUAL-HUD.md` §9.

**A build no PC** (2026-12-08, a pedido: "pode enviar o build pro pc"):

- a build Linux (executável `7ec8e81b…`, `.so` `d7291055…`, a mesma 2026120701) foi para `~/Games/RelatorioFinal` e
  para `~/Builds/relatorio-final/teste`;
- o save foi copiado antes para `~/Builds/relatorio-final/save-20261208-213419`;
- o jogo não estava aberto;
- o teste rápido lá (sem janela, 1.500 quadros, `--sonda`): a biblioteca na versão 2026120701, o jogo montado em 12 s e
  nenhum erro de script;
- o modo de teste segue ligado (4.000 de experiência).

Falta ele jogar.

## 180. A base: o briefing e a folha 2D com três caminhos

2026-12-08. Ele escolheu seguir para a base ("vamos pra base"), a 3ª peça da fase visual.

- **As fotos de hoje:** o bot novo `--foto-sonda --base` grava `tools/capturas/base/NN_nome.png`. São 10 fotos: de
  cima, de três quartos, chegando, de perto, os dois lados, as costas, a vista do jogo de dia e de noite e três
  quartos de noite.
- **O que se achou:**
  - a base é só o módulo de 7 m, quase do tamanho da sonda;
  - nada anda: os coletores dependem dos extratores e dos digestores que saíram na limpeza (§162), então ficam na
    garagem para sempre;
  - o chão fica limpo, sem trilhas;
  - de longe, ela não se lê;
  - o teto tem um brilho vermelho de chapa polida.
- **O briefing:** `docs/VISUAL-BASE.md`. Tem o pedido dele (a base viva, tudo só visual), o papel da base no jogo, o
  que funciona e o que não, e as nove metas.
- **A folha:** `tools/rascunhos_base.py` → `tools/capturas/base/folha_base.png`. Os desenhos saem do motor das folhas
  da sonda, com a RECON-02 do jogo em cada um. Os três caminhos:
  - **A. a nave que se abre:** a torre em seis pernas, com quatro pétalas no chão;
  - **B. o acampamento:** a cúpula da mente e os módulos em volta, crescendo com cápsulas;
  - **C. a fábrica-mãe:** a máquina em quatro pernas, com o guindaste segurando o corpo novo.

  Cada caminho aparece pronto, em planta, de noite de longe e no pouso.

Espera a escolha dele.

## 181. A base: a nave que se abre, com a obra impressa

2026-12-08. Ele escolheu a A (a nave que se abre) e somou uma ideia: o módulo desce, abre os painéis solares e
solta os robôs; os robôs começam a extração e depois imprimem os prédios em 3D, o que leva tempo; em volta ficam os
prédios que constroem a sonda, os drones e o resto.

- **As pétalas:** viram os painéis solares.
- **Os prédios impressos:** a refinaria, o hangar dos drones e a fábrica do corpo (com o berço na porta), mais um
  extra sempre em obra.
- **A folha:** `tools/rascunhos_base2.py` → `tools/capturas/base/folha_obra.png`.
  - A obra em três quadros: a nave desce; pousa, abre e solta os robôs; a extração com as estacas.
  - Três jeitos de imprimir: A1 o pórtico em trilhos (abóbadas e degraus), A2 o braço que gira no mastro (cúpulas e
    silos), A3 os drones que imprimem voando (torres de seis lados).
  - Cada jeito aparece pronto, no meio da obra, em planta e de noite.
- **O briefing:** `docs/VISUAL-BASE.md` §7–§8.

Espera a escolha dele.

## 182. A base A3 no jogo: a nave que se abre e os drones que imprimem

2026-12-08. Ele escolheu a A3 ("vamos de a3").

- **Os modelos:** `tools/base_glb.py` → `assets/base/` (a nave, a fábrica, o hangar, a refinaria, a torre extra e o
  extrator). Saem das peças da folha, pelo exportador da sonda.
- **As camadas impressas:** vêm do shader `scripts/jogo/impresso.gdshader`, que corta a casca pela altura do bico.
- **A base:** `scripts/jogo/base_nave.gd` entra no lugar do desenho do módulo. O módulo segue invisível, como o meio
  e o alvo. Saíram os coletores e o drone construtor.
- **A obra no relógio do planeta:**
  - o relógio é o tempo da sonda, que o save guarda;
  - a nave desce e abre em 20 s;
  - os extratores saem e abrem as trilhas;
  - os prédios sobem um por vez: a refinaria aos 40 s, o hangar aos 170 s, a fábrica aos 360 s e a torre extra aos
    610 s; a fábrica fica pronta aos 10 min.
- **O que mudou no jogo:**
  - o corpo novo nasce no pé da rampa e, com a fábrica pronta, no berço dela;
  - os drones de manutenção e de carga saem do hangar.
- **O bot:** `--foto-sonda --base` fotografa a obra em oito instantes e a base pronta em doze vistas.
- **A referência:** `docs/VISUAL-BASE.md` §9.

Falta ele jogar. Os tempos da obra ficam para ajustar com ele.

## 183. A base chegou antes da sonda; as aranhas de obra

2026-12-08. O retorno dele à §182:

- o bico dos drones apontava para o lado oposto do feixe;
- os robôs que andam podiam ser a nossa aranha de defesa voltada para a obra, maiores;
- a base devia estar pronta quando o jogo começa, como quem chegou há tempo, juntou recursos e fez a primeira sonda,
  e daí cresce com a experiência e o tempo.

O que mudou:

- **O começo:** a nave já pousada e aberta, a refinaria e a fábrica de pé, e a sonda sai do berço da fábrica.
- **O crescimento:** um prédio por vez. O hangar vem com 100 de experiência e 1,5 min no planeta; a torre, com 600 e
  7 min. O começo de cada obra vai no save, e há um aviso quando a obra começa e quando acaba.
- **Os drones:**
  - a solda fica de frente para o ponto, com o feixe saindo do bico;
  - sem obra, fazem a manutenção dos prédios;
  - com a sonda esperando o corpo novo, soldam no berço.
- **As aranhas de obra:** a aranha de guarda 2,6 vezes maior, com a caçamba e a broca, andando pelos tripés dela.
- **A chegada:** ficou para o vídeo do pouso.

A referência é `docs/VISUAL-BASE.md` §10. Falta ele jogar.

## 184. As peças pelos drones de carga, o conserto que anda, o escaneamento que mexe

2026-12-08. Os três pedidos dele anotados na §183 (PLANO-SONDA §7), todos em `scripts/jogo/modo_sonda.gd`.

- **As melhorias chegam como a munição: uma peça por drone de carga** (`_entregas`).
  - Cada peça comprada sai da base num drone de carga com a caixa, junto com os drones de manutenção.
  - Os que não estão na vez esperam em volta e acima da sonda, cinco por roda.
  - A peça da vez desce na traseira (a vaga da caixa de munição, livre porque a reposição só vem depois das peças).
    A instalação só anda com a caixa embaixo. Instalada, a caixa entra na sonda e o drone volta vazio.
  - Com a luta, a sonda andando ou o corpo caído, os drones voltam cheios e a base manda de novo na calma.
- **O conserto anda pela sonda** (`_novo_ponto_manut`).
  - Cada drone de manutenção cuida de um lado: os pares, do esquerdo e das costas; os ímpares, do direito e da
    frente.
  - O ponto é sorteado: o lado do casco (mais vezes), o teto, as costas ou a frente, ou o joelho de uma pata. O casco
    é medido sem as patas e sem a torre (`_caixa_do_casco`) e medido de novo a cada peça instalada.
  - O drone voa até o ponto, de frente para ele, solda de 2,5 a 4,5 s e passa a outro.
- **O escaneamento mexe** (`_na_orbita`, `_estudar`).
  - A cada 2 a 4,5 s a órbita do drone em volta do lugar muda: o raio vai de 1 m mais perto a 2,5 m mais longe, a
    altura de 1,2 a 3,2 m (ainda ao alcance dos insetos do chão), e o passo às vezes acelera, para ou volta um pouco.
  - O raio do escâner corre por pontos do lugar, perto do chão e no alto, de um lado e do outro.

O bot `--foto-sonda` ganhou a foto `peca_chegou`: a caixa da primeira peça na traseira e as outras esperando em
volta. Na foto, as 14 peças pedidas de uma vez chegaram e foram instaladas, cada uma no seu drone; o conserto e o
estudo passaram. Falta ele jogar.

## 185. O raio do escâner deixa de ser um cone

2026-12-08. Pedido dele: "melhora o raio de scanner do drone, ele parece um cone hoje" (`scripts/jogo/drone_estudo.gd`).

- O cone de luz saiu. Agora saem da lente embaixo do drone **dois leques de laser finos**:
  - um deitado, que sobe e desce;
  - um em pé, que vai de um lado ao outro, num ritmo diferente, para a varredura nunca se repetir igual.
  - Cada leque é um triângulo com um shader próprio (`LEQUE`): faixas correndo da lente para fora, a folha mais fraca
    perto do drone e mais forte na ponta.
- **As linhas acesas caem na superfície do lugar**, não no ar.
  - Cada leque risca a sua linha por um decalque (`Decal`) projetado do lado da lente, que atravessa o lugar inteiro
    (`alvo_fundo`). A linha segue a forma do ninho, da pedra, dos ossos.
  - O risco tem um halo fraco em volta.
  - As linhas têm o tamanho do lugar (`alvo_tam`).
- O ponto que o escâner olha continua passeando pelo lugar (§184). O lugar esconde a parte do leque que entra nele,
  então o leque parece terminar na superfície.

O bot `--foto-sonda` ganhou duas fotos de perto, `escaner_0` e `escaner_1`, de lado, entre o drone e o lugar. Nas fotos,
a cruz das linhas aparece no ninho e nos ossos. Falta ele jogar.

## 186. Os lugares de estudo: o briefing da fase visual

2026-12-08. A quarta peça da fase visual, na ordem dele (`PLANO-SONDA` §6). Ele aprovou o raio novo do escâner
(§185: "ficou bom") e escolheu começar o briefing dos lugares.

- **As fotos:** o bot ganhou `--foto-sonda --lugares` (`FotoSonda._lugares`), com fotos em `tools/capturas/lugares/`.
  - **Os seis tipos, um de cada vez:** o bot acha o chão mais plano a 70–200 m da base, fora das baixadas, e põe cada
    tipo lá com a sonda ao lado para a escala. Fotografa de três quartos, de perto e de noite, e anota no log o raio,
    a altura e os triângulos de cada um.
  - **Os seis lado a lado.**
  - **Um lugar de verdade na vista do jogo:** a 90 m, a 30 m, o convite e o estudo.
  - **Os faróis do alto,** de dia e de noite.
- **O briefing:** `docs/VISUAL-LUGARES.md`.
  - **O que os lugares são:** de 14 a 15 por planeta; o nível pela distância; o tempo de 60 a 180 s; os do dia e da
    noite; o projeto da Terra de cada tipo.
  - **Onde o jogador os encontra:** o farol, o convite, a volta do drone e o fim.
  - **Que a beira do lugar é jogo:** o drone circula em volta do raio do modelo.
  - **Como estão hoje:** do tamanho da sonda, soltos no chão, sem dizer por que se estudam, iguais antes e depois do
    estudo, apagados de noite, iguais em todo nível e planeta.
  - **Os dez pontos dos lugares novos.**
  - **Três caminhos para a folha 2D:** A, os seis crescidos (os mesmos tipos, cada um com a área contando a história);
    B, as perguntas da colônia (água, ar, solo, energia, abrigo e perigo, com a baliza no lugar lido); e C, os marcos
    (menos lugares, de 15 a 30 m, que se veem do mapa todo, com o ponto de leitura no pé).

Falta a folha 2D, depois da leitura dele.


## 187. Os lugares de estudo: a folha 2D dos três caminhos

2026-12-09. Ele leu o briefing (§186) e pediu a folha com os três caminhos como estavam ("Sim, os três").

- **A folha:** `tools/rascunhos_lugares.py` → `tools/capturas/lugares/folha_lugares.png`, mais uma folha por
  caminho, mais fácil de ler no celular.
  - É o mesmo motor das folhas da sonda e da base, com a sonda RECON-02 em cada desenho para a escala.
  - Cada caminho tem um lugar em destaque: o estudo de três quartos (o drone, os leques do escâner e a sonda de
    guarda), a planta com a volta do drone e a área, a noite de longe, e o antes e o depois.
  - Embaixo de cada caminho, os seis tipos.
- **Os três caminhos:**
  - **A, os seis crescidos:** em destaque, o cristal, com o veio que acende do meio para fora. As partes lidas
    ficam acesas em ciano.
  - **B, as perguntas da colônia:** em destaque, a água (a fonte em terraços com o gêiser). A baliza fica com a cor
    da pergunta, e a ficha da colônia vem no texto.
  - **C, os marcos:** em destaque, a nave da sexta sonda, caída, com a sonda dela no pé como ponto de leitura. Os
    marcos vão de 12 a 26 m, com o anel do ponto de leitura no chão.
- **Novidades do motor desta folha:** vapor, gás e fumaça transparentes, e um mapa de cores da noite para o que
  acende (o cristal, a resina, a água, os fungos, as bocas, as janelas).

Falta a escolha dele.

## 188. Os lugares de estudo: os três juntos, e os biomas

2026-12-09. Ele viu a folha da §187: "eu gostei de todos".

- **A decisão dele:**
  - **B, as perguntas da colônia, move a história.**
  - **A, os achados, e C, os marcos, dão experiência e diversão.**
- **O ponto dele:** os planetas têm biomas diferentes. Se os lugares forem os mesmos em todos, muda só o ambiente, e
  perde-se o brilho.
- **A proposta** (`docs/VISUAL-LUGARES.md` §8):
  - **As três famílias num planeta:**
    - as seis perguntas: a ficha da colônia, que chama o último estudo no lugar dos 8 estudos de hoje;
    - de 6 a 8 achados: curtos, com experiência e os projetos;
    - 2 marcos: as lutas grandes, que se veem de longe.

    Somam de 14 a 16 lugares, como hoje.
  - **Os biomas:** a pergunta é a mesma e a resposta muda de cara.
    - Cada bioma tem a sua pergunta difícil: o deserto a água, o gelo a energia, a floresta o perigo, o alagado o
      solo.
    - Os achados são três de todo planeta mais dois só de cada bioma. Cada tipo abre um projeto, então o arquivo da
      Terra só se completa jogando os quatro biomas.
    - Os marcos são a nave de quem veio antes, em todo planeta e no estado do bioma, mais um marco só de cada bioma.
  - **O que já existe:** os projetos de hoje mudam de lugar. A sonda antiga e o ninho abandonado saem dos achados.
- **Nada mudou no jogo:** é só o documento.

Falta o OK dele para a folha 2D dos quatro biomas.

## 189. Os lugares de estudo: a folha dos quatro biomas

2026-12-09. Ele aprovou a proposta da §188 ("vamos a folha") e pediu mais duas coisas:

- **A ossada muda com o bioma:** o mesmo bicho não viveria em todos os planetas.
- **Duas notas para a lista futura** (`PLANO-SONDA` §7): insetos que só existem num bioma, e a cor dos insetos
  mudando com o bioma.

A folha é `tools/rascunhos_biomas.py` (`docs/VISUAL-LUGARES.md` §9), com uma folha por bioma.

- **Em cada bioma:**
  - a pergunta difícil, de dia e de noite;
  - a resposta comum;
  - a ossada do bicho de lá;
  - os dois achados;
  - o marco;
  - a nave de quem veio antes.
- **As ossadas:**
  - no deserto, o verme da areia;
  - no gelo, o bicho de presas;
  - na floresta, o bicho de galhos;
  - no alagado, o bicho nadador.
- **O chão:** tem as cores do jogo.
- **Novidades do motor:**
  - o corte do que afunda (na areia, no gelo e na água), usado na nave e nos monólitos;
  - o gelo transparente, aceso para ficar chapado;
  - uma nave que aceita peças do bioma no casco (cipós, pingentes).
- **Nada mudou no jogo.**

Falta a escolha dele.

## 190. Os lugares de estudo: aprovados, e o plano do jogo

2026-12-09. Ele aprovou a folha dos quatro biomas ("Aprovo assim").

O plano de levar os lugares ao jogo está em `docs/VISUAL-LUGARES.md` §10, em oito passos:

1. as regras das três famílias (ainda com os modelos de hoje);
2. o exportador das peças das folhas para `.glb`;
3. a 6. um bioma por passo;
7. a ficha da colônia e o arquivo da Terra;
8. o desempenho e o fecho.

As regras do primeiro passo:

- **O sorteio:** dá as seis perguntas, os dois marcos e os achados. A pergunta difícil fica no lugar mais longe.
- **O estudo:** os achados são mais curtos e mais fracos; os marcos, mais fortes.
- **O último estudo:** vem com a ficha completa, no marco do bioma.

## 191. Os lugares, passo L1: as regras das três famílias

2026-12-09. É o primeiro passo do plano dos lugares (`docs/VISUAL-LUGARES.md` §10). Ainda usa os modelos de hoje:
cada tipo novo empresta o mais parecido (`LugaresVisual.PROVISORIO`).

**O sorteio (`Mundo._familias`).** As posições não mudaram. Os lugares até 455 m da base ganham família e tipo:

- **As seis perguntas da colônia** (água, ar, solo, energia, abrigo, perigo). A difícil do bioma (`Mundo.DIFICIL`)
  fica no lugar mais longe. Duas das outras ficam a menos de 260 m.
- **Os dois marcos:** a nave de quem veio antes e o marco do bioma (a ossada colossal, o bicho sob o lago, a colmeia
  tomada pelo mato, os monólitos afundados). Ficam a mais de 260 m da base e a 150 m um do outro.
- **Os achados:** o resto, passando pelos cinco do bioma (`Mundo.ACHADOS`).

Em 12 planetas de teste (quatro biomas, três sementes), todos saíram com 6 perguntas, 6 achados e 2 marcos.

**Os nomes.** `Planeta.nome(tipo, bioma)` dá o nome de cada tipo; os que mudam com o bioma ficam em `NOMES_BIOMA`.
Por exemplo, "um poço numa fenda", "a ossada de um nadador".

**O estudo (`ModoSonda`).**

| Família | Tempo | Horda | Experiência |
|---|---|---|---|
| Pergunta | o de hoje | o nível dela | nível × 100 |
| Achado | × 0,7 | um nível abaixo | nível × 80 |
| Marco | o de hoje | um nível acima | nível × 150 |

O poço do deserto só se lê de noite.

**O último estudo.** `FINAL_DEPOIS` (os 8 estudos) saiu. Com as seis perguntas respondidas (`ficha()`), a Terra pede
o último estudo no marco do bioma. Se ele já foi lido, vai para a nave; se as duas já foram lidas, para o lugar mais
longe. Cada pergunta respondida dá o aviso "a colônia sabe: água", com a ficha "N de 6".

**O arquivo da Terra.** Dois projetos trocaram de tipo: o casco agora sai da nave (era a sonda antiga) e o cheiro sai
do ninho ativo, a pergunta do perigo (era o ninho abandonado).

**O save.** `Salvo.VERSAO` passou a 5: os tipos mudaram e os saves antigos não abrem.

**O teste.** Rodei `--foto-sonda --arquivo` no deserto:

1. Um achado, a pedra marcada, de nível 1: 42 s e +80 de experiência.
2. A última pergunta, o solo: a ficha chegou a 6 de 6 e a Terra pediu o último estudo na ossada colossal (a 374 m
   da base, nível 5, 180 s).
3. A transmissão final chegou: o planeta ficou estudado e a sonda ficou nele.

## 192. Os lugares, passo L2: os modelos dos biomas no jogo

2026-12-09. É o segundo passo do plano (`docs/VISUAL-LUGARES.md` §10).

**O exportador: `tools/lugares_glb.py`.** Ele leva ao jogo as mesmas peças das folhas, pelo exportador da sonda, sem
passar pelo Blender. Cada bioma tem 13 lugares:

- os 7 da folha dos biomas (§9);
- as outras 4 perguntas, da folha B (§7);
- o cristal e a pedra, da folha A (§7).

São 52 arquivos `assets/lugares/<bioma>/<tipo>.glb`. As medidas (o raio do drone, a área, a altura e o ponto de
leitura) vão em `scripts/jogo/lugares_medidas.gd`, gerado pelo mesmo script.

O que cada arquivo leva:

- **O modelo:** a cor no vértice (material `pecas`). O que brilha sempre vai em `luz_*`; o que acende de noite, em
  `noite_*` (a cor da noite vai no brilho); o gelo, em `transl_*`; o vapor e o gás, em `nuvem_*`.
- **O chão:** as manchas e os regos.
  - Só a face de cima, em triângulos de até 2 m.
  - A cor é relativa ao chão da folha: 0,5 é o chão do planeta, e a mancha fica mais clara ou mais escura que ele.
  - O alfa some na borda.
  - Cada camada tem o seu material (`chao<k>`).
- **A sonda morta da nave:** não vai no arquivo, porque a RECON-02 inteira tem uns 40 mil triângulos. As medidas
  guardam onde ela fica, e o jogo põe ali o corpo enferrujado dos destroços: `Destrocos.corpo_morto`, separado de
  `_montar` para os dois usarem.

**Os triângulos.** Quase todos os lugares ficam entre 1,7 e 11 mil. A floresta passa do teto: a flor-armadilha tem
21,5 mil e a colmeia, 16 mil. Isso fica para o passo L5 (a floresta).

**No jogo.**

- `LugaresVisual.montar(tipo, v, bioma)` usa o modelo do bioma quando existe (`do_bioma`) e veste os materiais pelo
  nome. O `lugar.gdshader` ganhou `cor_vertice`.
- `LugaresVisual.deitar` deita no relevo cada vértice do chão e do modelo. Uma coluna fica de pé, porque os vértices
  dela têm o mesmo chão; as lajes e as peças largas acompanham o relevo calmo do lugar; a sonda morta desce inteira.
- O chão usa um shader próprio, `lugar_chao.gdshader`:
  - tinge o chão do planeta (`Acabamento.poeira`);
  - é transparente;
  - é puxado 16 cm para a câmera, como as marcas de bala.
- `Planeta` guarda em `pos` o ponto de leitura, que nos marcos fica no pé e não no meio, e guarda `medidas`.
  `ModoSonda` usa o raio e a altura da folha.
- `DiaNoite` acende as luzes da noite dos lugares (`LugaresVisual.acender_noite`).

**O exportador da sonda.** Ele só gravava a cor dos vértices no material `pecas`. Por isso o chão chegava sem alfa
(uma chapa de borda dura) e os fungos chegavam brancos. Ganhou `Glb.cor_sempre`, que os lugares ligam; a sonda
reexportada saiu igual.

**O bot.** `--foto-sonda --lugares` agora fotografa os 13 lugares do bioma na vitrine, de dia e de noite. No deserto
saíram 33 fotos, sem erro. O que fica para o passo L3, o deserto:

- o vapor do poço aparece também de dia;
- a vitrine olha todos os lugares do mesmo lado, e o abrigo saiu de costas.

## 193. Os lugares, passo L3: o deserto

2026-12-09. É o terceiro passo do plano (`docs/VISUAL-LUGARES.md` §10).

- **O vapor do poço só de noite.** O que a folha só desenha de noite (`grupo` "noite") sai do exportador em
  `noturno_*`. No jogo, o vapor do poço tem o alfa ligado ao escuro (`LugaresVisual.acender_noite`) e a cor da noite
  da folha, um azul fundo e um pouco aceso. De dia, o poço é só um buraco escuro entre as lajes; de noite, a coluna
  de vapor mostra onde ele está. É a regra do lugar: o poço só se lê de noite (§191).
- **A vitrine olha do lado da folha.** A folha desenha cada lugar visto de um lado só: o giro de 34° e 28° de altura.
  A câmera do bot agora fica desse lado, girada com o lugar; antes olhava todos do mesmo ângulo e o abrigo saía de
  costas. Agora o abrigo mostra a boca da caverna, e as mesas do poço ficam atrás dele.
- **Os outros biomas carregam.** Rodei o bot no gelo, na floresta e no alagado: 33 fotos em cada um, sem erro de
  script. O gelo transparente deixa ver o crânio dentro do bloco, e a nascente da floresta assenta sob as raízes. As
  naves contam 67 a 78 mil triângulos com a sonda morta, que é a mesma malha dos destroços. Sem ela, o teto de 15 mil
  só passa na floresta. O enquadramento e os acertos de cada um ficam para os passos L4 a L6.

## 194. O retorno da 1ª partida com os lugares: o botão, os faróis, o mapa espalhado e a mira

2026-12-09. Ele jogou a build do Mac no deserto e mandou cinco pontos:

> me aproximei de um item (vidro de raio no deserto) e a dica do bota triangulo pra escanear nao apareceu.
> só essa bolinha no centro da tela ficou ruim de identificar a mira, alguma ideia?
> queria deixar o jogador explorar de forma mais independente, colocar esses farois em todos os pontos de estudo
> parece que obriga ele a ir em cada um logo. Talvez mostrar na bussola a uma distancia X e distancia y (menor) subir
> um pequeno farol naquele lugar ou algo que "diga" ao jogador "voce pode pesquisar isso".
> Eu tambem senti que com tantos pontos pra estudar e visitar, o mapa ficou pequeno e está tudo muito proximo.
> ainda temos que trabalhar no menu de pausa pra melhorar a UI.

E, no meio do trabalho: "avalie uma mudança no mapa, hoje temos em torno 4km quadrados certo? E se ampliar pra uns 6
ou 9".

**O botão do estudo.** O registro da partida dele mostra que o estudo do vidro saiu (+80 de experiência): o △
funcionou, faltou o aviso. O "△ solta o drone" saiu na limpeza do HUD (§178, a regra dele de nenhum botão na tela);
ficou só o anel pulsando em cima do lugar. Agora o botão da ação volta ao lado do anel, quando dá para estudar, ler
uma carcaça ou abrir uma caixa-preta (`TelaSonda._botao`, a imagem do aparelho em uso). Um ajuste novo na aba Leitura,
"Botão das ações na tela", escolhe: até aprender (o padrão: some depois de 3 vezes de cada ação, contadas no
`ajustes.cfg`), sempre ou nunca.

**O lugar se acha andando** (a ideia dele, `Planeta.ACHA` e `SOBE`):

- a 200 m da sonda, o lugar entra na bússola e fica conhecido: dali em diante ele segue marcado nela, mais apagado
  de longe (é o mesmo `revelado` da caixa-preta, e vai no save);
- a 80 m, sobe no lugar um farol baixo, de 14 m, em 1,6 s, com um bipe; o anel e os pontos do nível aparecem dali
  para perto;
- o feixe alto, que se via de qualquer canto do mapa, só vem quando o escâner ou a caixa-preta acham o lugar, por
  20 s, como antes.

**O mapa espalhado.** Os lugares eram uns 15, até 455 m da base, num território do enxame de 470 m: 0,65 km² com
lugar, num mapa de 4,2 km² cujo chão dentro da serra tem 2,4 km². Agora:

| | Antes | Agora |
|---|---|---|
| Lugares | ~15, até 455 m | 13, até 660 m (6 perguntas, 2 marcos, 1 achado de cada tipo) |
| Área com lugar | 0,65 km² | 1,37 km² |
| Faixas | 6 / 8 / 10 (a de fora era tirada) | 4 até 230 m, 5 até 460 m, 4 até 660 m |
| Distância mínima entre dois | 45 a 110 m | 75 a 150 m |
| Território do enxame | 470 m | 690 m (`Num.TERRITORIO`) |
| Grade do enxame e da base | 1.024 m | 1.440 m (`Base.LADO`) |
| Nível 1 a 4 | a cada 100 m depois de 60 m | a cada 150 m depois de 80 m |
| Marcos | a mais de 260 m, 150 m entre eles | a mais de 380 m, 220 m entre eles |

O teste novo `tools/teste_lugares.gd` confere 100 planetas: 13 lugares em cada, as famílias certas, a difícil no
mais longe. O vizinho mais perto de cada lugar fica a 205 m em média (o mínimo, 78 m). O mapa continua o mesmo; o
anel de 690 a 860 m (até a serra) segue sem enxame.

**O caminho dos insetos.** O campo do enxame (o Dijkstra da grade toda) custa 24 ms na grade de 1 km e 48 ms na
de 1,44 km. Duas coisas no C++ faziam o quadro esperar por ele:

- o passo seguinte esperava a tarefa ao lado acabar; agora o campo novo entra no primeiro passo em que ela acabou,
  e até lá vale o de antes;
- `definir_campo`, a horda seguindo a sonda a cada poucos segundos, fazia o Dijkstra ali mesmo, na thread principal;
  agora ele vai para a tarefa ao lado.

C++ 2026120901 (o do Mac compilado; a `.so` do Linux por refazer no PC). `teste_enxame` e `teste_presos` passam, e o
bot do arquivo jogou o planeta até a partida vencida.

**A mira.** Folha 2D em `tools/rascunhos_mira.py` com três caminhos (A cruz aberta, B anel, C tripé), cada um de dia,
de noite, sobre um inseto e no acerto, no tamanho do jogo. Espera a escolha dele.

**O menu de pausa.** Vai inteiro para o passo L7, com uma folha 2D de três caminhos antes, já com a ficha da colônia.

## 195. A mira A no jogo, o modo de teste desligado e o berço para depois

2026-12-09. Ele escolheu a cruz aberta da folha das miras (§194): "pode por a mira A de cruz, vou esperar isso pra
voltar e testar".

**A cruz** (`HudTeste._desenhar_cruz`): no lugar do ponto de 2 px, quatro traços com o meio livre e o ponto, todos
com a borda escura, que é o que se lê no chão claro e no escuro. Os arcos do calor e do canhão seguem como estavam.

- **Sobre um inseto** (`Pilotagem.mira_inseto`, o mesmo inseto que a mira já achava no meio da tela para a torre
  apontar): os traços chegam mais perto do meio e ficam laranja em 0,1 s. A animação anda no tempo de verdade, como
  o resto da tela, e não no do jogo.
- **No acerto** (`Pilotagem.acerto_ms`): um X branco por fora pisca por 0,2 s. Vale a bala da metralhadora que pega,
  o canhão ou o foguete que matam, e a chama que mata.
- No bot das telas (`--telas`), os recortes `hud_05_mira_alvo.png` e `hud_05_mira_acerto.png` mostram os dois estados
  (`HudTeste.mira_teste`).

**O modo de teste.** Ele pediu para jogar "como vai ser depois de terminarmos a v1": o arquivo do tudo liberado
(§156) do Mac virou `tudo_liberado.desligado` (na pasta de dados do jogo; para religar, tirar o `.desligado`). A
experiência volta a começar do zero no Novo jogo. O do PC (§140) segue lá; sai quando o PC ligar.

**O berço da sonda, para depois.** Ele não gostou do lugar onde a sonda nasce: como ela é impressa e montada pelos
drones, pensa em algo mais aberto. Anotado na lista futura (`docs/PLANO-SONDA.md` §7) e em `docs/VISUAL-BASE.md`
§11, para uma folha 2D quando ele pedir.

## 196. O "△ escanear" junto da sonda, a fumaça que sobe, o cofre de 2.500 balas e o caminho de volta no menu

2026-12-09. Ele jogou a build com a mira A: "ficou bom. o tamanho do mapa parece suficiente por agora." E mandou:

> Só nao gostei muito do efeito de bolhas dos lugares novos, na verdade nao estao se movendo como bolas. No geral o
> acabamento dos novos lugares está um pouco fraco.
> O botao triangulo ainda nao está legal, na segunda vez que voltei a um ponto pra tentar escanear de novo o botao
> triangulo nao apareceu na tela. Talvez mostrar mais proximo da sonda "Triangulo (icone do botao) escanear" funcione
> melhor pra usabilidade.
> quando ganhamos a segunda metralhadora, as balas tendem a acabar mto mais rapido, acho que pra equilibrar podia subir
> o total de muniçao pra 2500.
> escolher as opçoes de upgrade no menu ficou bem confuso, usabilidade está baixa porque as vezes eu avanço um item e
> quando volto usando a seta oposta vai pra um item diferente. Ideias pra melhorar?

**O mapa** fica como está (os 13 lugares até 660 m da §194). A ampliação para 6 ou 9 km² sai da lista por agora.

**O botão.** O ajustes.cfg dele mostrava `estudo=3`: o "Até aprender" da §194 tinha escondido o botão depois do
terceiro estudo, e foi isso que ele viu ao voltar ao lugar. Agora:

- o botão vai junto da sonda, com o nome da ação, centrado 4,2 m acima dela na tela (`TelaSonda._acao`): "△
  escanear" num lugar ou numa carcaça desconhecida, "△ ler" numa caixa-preta; no teclado, "E escanear";
- o anel do lugar continua pulsando em cima dele, sem o botão ao lado;
- o "Até aprender" saiu; o ajuste ficou com "Sempre" (o padrão) e "Nunca", e um "aprender" gravado vale "Sempre".

**A fumaça.** As "bolhas" eram as colunas de vapor, fumaça e gás dos lugares novos (o poço d'água de noite, a chaminé
do ar, o respiradouro de magma do abrigo e da energia, o gêiser): bolas transparentes paradas, empilhadas. Agora as
bolas não se desenham, e cada coluna delas vira um emissor de partículas (`LugaresVisual._vapor`):

- as bolas que se encostam formam uma coluna (os pedaços soltos da malha, achados uma vez por modelo);
- a fumaça sai da bola de baixo, sobe até passar da de cima a 1,2 m/s, cresce do raio de baixo ao de cima e some no
  fim;
- cada partícula é um tufo macio e falhado por um ruído, girando devagar; a cor e o alfa são os da folha, e o vapor
  da noite acende com o escuro, como antes.

O acabamento dos lugares em geral vai para a passada de arte do fim (a P6; anotado no passo L8 de
`docs/VISUAL-LUGARES.md`), pela regra dele de diversão antes de lustrar.

**As balas.** Com a segunda metralhadora, o cofre passa de 1.500 para 2.500 (`SondaArmas.BALAS_DUAS`, `balas_max`):
as duas gastam o dobro, e 2.500 dão uns 128 s de fogo com as duas (eram 77 s). Ao chegar a segunda, o cofre ganha as
1.000 a mais; o corpo novo e o conserto enchem até 2.500. O card da melhoria mostra "1500 → 2500".

**O menu das melhorias.** As setas andam para o ponto mais perto do lado apertado, na tela. Escolhida uma peça do
outro lado, a câmera gira em volta da sonda e os pontos mudam de lugar; a seta oposta achava então outro ponto, e não
o de onde ele veio. Agora o menu guarda o caminho (`MenuOficina._caminho`): a seta contrária à do último passo volta
ao ponto de antes, quantos passos forem, e o caminho recomeça quando a escolha muda por outro lado. O bot `--menu`
anda 6 passos (até o lança-chamas) e volta pelas setas contrárias até a aranha, de onde saiu.

Ideias para ir além, para ele escolher:

1. **Por partes:** cima e baixo trocam a parte (conserto, armas, corpo, drone, projetos); esquerda e direita andam
   numa ordem fixa dentro dela, e a câmera vai para a parte.
2. **Uma fila só:** esquerda e direita andam por todas as melhorias numa ordem fixa, em volta da sonda, como um
   carrossel; a câmera acompanha.
3. **Lista ao lado:** uma coluna com os nomes, à esquerda do card, que se anda com cima e baixo; os pontos na sonda só
   mostram onde a escolhida entra.

## 197. Folha 2D do menu das melhorias: por partes, uma fila só, lista ao lado

2026-12-09. Ele pediu: "rascunha em 2d esses menus proposta", as três ideias da §196. A folha está em
`tools/rascunhos_menu.py` (saída em `tools/capturas/rascunhos_menu/`), em cima da foto da oficina, com a partida
inventada das outras folhas (280 de experiência) e o lança-chamas escolhido. Os três guardam a câmera da oficina, os
pontos nas peças, o card de hoje, o conserto e a experiência em cima; mudam o jeito de andar, sempre numa ordem fixa,
em que a seta oposta volta:

1. **Por partes.** Uma coluna de cinco partes à esquerda (conserto, armas, corpo, drone, projetos): cima e baixo
   trocam. Embaixo, a fila das melhorias da parte (de 3 a 8), que esquerda e direita andam, com o estado de cada uma
   (✓, o custo) e os traços de onde se está. Só os pontos da parte acendem na sonda.
2. **Uma fila só.** Embaixo, as 21 numa fila, como um carrossel: a escolhida no meio, maior, e as vizinhas apagando
   dos lados, com o nome da parte em cima de cada grupo e um traço entre eles. Esquerda e direita andam; cima e baixo
   pulam de parte. Todos os pontos na sonda, como hoje; embaixo da escolhida, o custo e "7 de 21".
3. **Lista ao lado.** Uma coluna com os nomes, por parte, e o custo, o ✓, o cadeado ou "a caminho" de cada uma; a
   escolhida com a faixa laranja. Cima e baixo andam; esquerda e direita pulam de parte. A sonda vai um pouco para a
   direita. É a que mais põe texto na tela.

Espera a escolha dele.

## 198. O menu das melhorias por partes, com a fila em carrossel

2026-12-09. Ele escolheu na folha da §197: "vamos usar o 1 por partes, mas a lista dos itens vai seguir a ideia do / de
fila só". No jogo (`MenuOficina`):

- **A coluna das partes**, à esquerda: conserto, armas, corpo, drone e projetos da Terra, um quadro com o ícone de
  cada uma. A da escolhida fica laranja, com o nome ao lado; um ponto laranja no canto marca a parte que tem o que dá
  para pedir. Cima e baixo trocam a parte e voltam à escolhida da última vez nela (ou à primeira), então ↓ e ↑
  devolvem ao mesmo item.
- **A fila da parte**, embaixo, como o carrossel do caminho 2: a escolhida no meio, maior e laranja, com o anel
  tracejado; as vizinhas menores e apagando para os lados, cada uma na cor do estado e com o ✓ das instaladas. A fila
  corre até a escolhida. Embaixo dela, o custo (ou o ✓, o "a caminho", o cadeado) e um traço por item, o dela mais
  comprido. Esquerda e direita andam pela fila e param nas pontas, com o som de negado.
- **Na sonda**, só os pontos da parte acendem; os das outras quase somem. A câmera gira até a peça como antes.
- Os projetos da Terra, que eram uma fila embaixo, viraram a quinta parte. A chave em cima à esquerda ficou só como
  a vida do corpo; o conserto se escolhe na coluna.

O caminho de volta da §196 saiu: com a ordem fixa, toda seta tem a volta certa. O bot `--menu` anda do conserto por ↓
→ → ↓ → ↑ ← ← ← ↑ e confere cada parada (metralhadora 2, foguetes, canhão, blindagem, pernas, de volta ao canhão,
foguetes, metralhadora 2, a ponta, o conserto): certo. Ele fotografa cada parte em `telas/oficina_parte_N_*.png`.

## 199. A sonda presa num cristal do gelo e o medidor do L1+R1

2026-12-09. Ele, jogando a build do Mac: "minha sonda ficou presa e nao sai do lugar". O log dele mostra a sonda
parada a 34 m de "um ninho ativo" no planeta de gelo (Thouthouth d, semente 715161354), e o save guardou o ponto.

**A causa.** O andador não tem física: o `_esbarrar` da `Pilotagem` olha duas esferas do casco (na frente e atrás) e,
esbarrando num sólido, devolve o andador ao último ponto livre. Só o lugar voltava; o giro, não. Girando perto de um
cristal (a colisão da flora, `Paisagem/Flora/Colisao`), a ponta do casco entrava nele com o andador parado no ponto
livre. Dali, qualquer passo esbarrava e voltava ao mesmo ponto, que também tocava o cristal: nem para a frente, nem de
ré, nem girando 136° para os dois lados. O bot `--foto-sonda --presa` (com `--pos=x,z` e `--rumo=`, por padrão o
ponto do save dele) mostrou isso: no estado dele, 181 esbarrões em 2,5 s e 0 m andados para cada lado.

**O conserto.** Esbarrando, ele volta ao ponto livre com o giro de lá (`_livre_base`), então o giro também esbarra.
Se nem o ponto livre está livre (o casco subiu com os pés, ou começou encostado), ele sai andando para qualquer lado,
como no começo da partida. No bot: do estado dele, 6,9 m para a frente e 1,9 m de ré; chegando de frente ao cristal e
forçando contra ele, girando para os dois lados, 11 esbarrões e o ponto livre nunca tocou o cristal (no código antigo,
tocou em 115 quadros). O save dele já solta a sonda no Continuar (a partida começa sem ponto livre).

**O medidor.** Ele pediu o do Fagulha de antes, "segurar os r1+l1 e abrir aquele menu com posiçao do jogador, fps e
outros itens", para contar os defeitos. O `Medidor` (scripts/jogo/medidor.gd): F3, ou L1 e R1 juntos por 2 s,
mostra no meio da esquerda, sobre um fundo escuro:

- o fps;
- a posição, o rumo e o chão;
- a velocidade, o comando e o giro;
- os esbarrões, se está encostado e o ponto livre;
- o corpo e o drone;
- a luta, a calma, o menu e os insetos vivos;
- o lugar mais perto;
- o planeta, a semente e a hora;
- a experiência e as peças instaladas.

Ao abrir, as mesmas linhas vão para o log ("MEDIDOR:"). Enquanto L1 e R1 estão juntos, os foguetes não saem e a mira
do morteiro some sem atirar (no bot, 12 foguetes antes e depois).

## 200. A mira nas encostas, os berços mais abertos e o berço vazio

2026-12-09. Ele, no planeta de gelo: "quando a sonda está inclinada em torno de uns 30 graus a torre nao consegue
acertar onde esta mirando por limitaçao de giro". Discutimos antes de mudar; ele escolheu corrigir e ampliar.

**A causa era um defeito, não o limite.** A altura das metralhadoras era medida contra o horizonte e aplicada no berço,
dentro da torre, que inclina com o casco. Numa encosta de 30° o cano errava a mira em até 30°, e passando de 16° a
bala sai pelo cano em vez de ir à mira. Os foguetes (fazem a curva até a mira) e o canhão (a granada vai em arco até o
ponto) já acertavam. Agora a altura é medida na moldura da torre (um tanque de verdade faz isso com o estabilizador),
a partir do meio das metralhadoras instaladas.

**Os berços mais abertos.** De -26°/+34° para -35°/+55°, como uma torre remota de metralhadora de blindado: os insetos
chegam colados nas patas e alguns voam. Nos extremos o cano não entra no casco nem nas patas (fotos do bot
`--foto-sonda --pecas --extremos`).

**A prova.** O bot `--foto-sonda --encosta` acha um chão de uns 30° e põe a sonda morro acima, de lado e morro abaixo;
em cada giro, oito alvos em volta na altura dela, a 25 m, e dois colados nas patas. No planeta dele (gelo, semente
715161354):

| | Erro médio | O maior | Além dos 16° |
|---|---|---|---|
| Antes | 19,5° | 37,9° | 20 de 30 |
| Agora | 4,3° | 13,5° | 0 de 30 |

Os 2° dos alvos em volta e os 11° a 14° dos colados nas patas são a distância do cano ao meio da torre (o giro é um só
para as duas metralhadoras); como ficam abaixo de 16°, a bala vai à mira.

**O berço vazio.** Ele: "nao tem sentido o encaixe esquerdo da metralhadora estar lá se nao há metralhadora extra".
O berço da esquerda leva a segunda metralhadora e a caixa de foguetes da esquerda; agora ele só aparece com uma das
duas (`Andador._berco_e`). Sem elas, fica o pino do lado da torre, onde ele encaixa. No menu, a prova da peça mostra o
berço junto.

**As fotos.** Ele pediu o corpo sem as patas e a torre sozinha, e depois o corpo sem os equipamentos extras:
`--foto-sonda --pecas` (com tudo) e `--pecas --cru` (sem melhoria nenhuma) tiram as cinco vistas retas e uma de três
quartos; `tools/folha_pecas.py` junta uma folha por peça.

## 201. A torre numa bola: a folha 2D

2026-12-09. Ele: subir a torre de 15 a 25 cm e prendê-la ao corpo por uma bola, para ela inclinar inteira um pouco
para cima, para baixo e para os lados, com o canhão (que não tem berço como as metralhadoras) seguindo a direção dela.
Dá para fazer: com 20 cm a mais o vão entre o teto e a torre fica em uns 35 cm, e com o meio da bola 15 cm abaixo do
fundo da torre, 12° para a frente ainda deixam a borda dela a uns 18 cm do teto.

Antes do 3D, a folha dos três jeitos de fazer a junta (VISUAL-SONDA §12, `tools/recon02_junta.py`): A bola à mostra
num colar, B saia sanfonada escondendo a bola, C bola menor com quatro pistões como os das patas. Cada uma nivelada,
12° para cima, 12° para baixo e 12° de lado. O modelo do jogo ganhou os ganchos `PESCOCO` e `TORRE_EXTRA`, desligados
(o `recon02.glb` sai igual, mesmo md5).

## 202. A torre na bola dele: o canhão aponta com a torre

2026-12-09. Ele não quis nenhum dos três caminhos da §201: mandou o rascunho dele (dois blocos e uma bola entre eles),
"uma bola entre a torre e o corpo, sem anéis em cima ou baixo"; e depois: "não quero giros na diagonal, apenas pra
cima e pra baixo e 360 graus como é hoje. A diferença vai ser que o canhão vai seguir a direção da torre".

**O modelo** (`tools/recon02.py`, `BOLA`): a torre subiu 20 cm; entre ela e o teto, uma bola grafite de 1 m (o vão
de 34 cm mostra a faixa do meio dela); a junta `Torre` foi para o meio da bola; o disco do assento antigo saiu do
teto. A folha 2D dela é `tools/recon02_junta.py --bola`.

**O jogo.** `Andador.mirar(rumo, pitch, inclina)`: a torre gira os 360° e inclina para cima e para baixo até 20° (a
borda dela tocaria o teto a 25°), seguindo a altura da mira devagar (`Num.ANDADOR_TORRE_INCLINA`, 0,7 rad/s). O
canhão saiu dos berços: aponta com a torre. As metralhadoras somam o berço por cima, e a altura delas continua
medida na torre (§200). Os destroços de outras sondas ficam com a torre caída na bola.

**O mapa de depressão.** Girando a torre baixa em volta, o bot achou canos entrando em peças: os joelhos das patas da
frente e do meio ficam na altura da base da torre, e nas diagonais as metralhadoras a -35° entravam no teto (isso já
vinha da §200, onde eu só tinha conferido a frente e o lado). Como um tanque, que não abaixa o canhão por cima do
motor, cada arma tem agora um limite de baixo por rumo (`Andador.DEPRESSAO_*`, faixas de 10°, o pior ponto de cada
uma, 2° de folga), medido pelo bot `--foto-sonda --pecas --extremos` com tudo instalado:

- o canhão conta o corpo e as patas paradas: desce os 20° para a frente, para trás e entre as patas; só 7° sobre os
  joelhos (nas diagonais e de lado);
- as metralhadoras contam só o corpo (o teto, os morteiros, a aranha): as patas andam, e elas precisam alcançar os
  insetos colados nos pés; descem de 15° (sobre os morteiros) a 55°.

Com o mapa, girando tudo o mais baixo que o jogo deixa, de grau em grau: nada bate. O mapa vale para este corpo,
estas patas e estas armas; mudando algum, refazer pelo bot e colar as tabelas que ele imprime.

**A encosta de 30°** (o bot `--encosta`, planeta de gelo dele): as metralhadoras seguem no erro médio de 4,9° (o
maior 13,5°, nenhuma bala saindo pelo cano). O canhão, com alvos no chão em volta (os da altura da sonda ficam
dentro do morro ou no ar), erra em média 14,5°, e 12 de 30 passam dos 14° em que a granada sai pelo cano. É o preço
de ele seguir a torre: numa encosta forte ou colado nas patas, quem acerta são as metralhadoras. No chão plano, o
canhão acerta a partir de uns 4 m para a frente e para trás e de uns 7 m sobre os joelhos.

## 203. A bola menor e o pedido do corpo novo

2026-12-09. Ele: "reduz ela um pouco, coisa de uns 20cm de raio". Fiz 30 cm de raio (20 cm a menos); ele: "ficou
pequeno demais, reduz apenas 10cm de raio". A bola ficou com 40 cm de raio (80 cm; `recon02.BOLA_R`), só a faixa de
-52° a +52° (o teto e o fundo da torre cortam a bola a 17 cm do meio, 25°, mais os 20° que a torre inclina). O mapa
de depressão não muda (ele mede os canos contra o corpo e as patas); a prova do bot segue sem nenhuma batida.

O tamanho do mapa fica como está (ele, depois da explicação: o quadrado do terreno tem 4,2 km², a serra em volta
ocupa a borda e os cantos, e o chão de dentro tem uns 2,4 km²).

Ele mandou uma descrição para o corpo novo (escrita como um pedido para um gerador de imagens): quebrar a caixa em
placas de armadura em camadas e anguladas, com chanfros e baias rebaixadas; alargar o meio, onde ficam as patas do
meio, em ombros blindados com juntas, engrenagens e mangueiras à mostra; detalhes assimétricos (uma caixa de
ventilação de um lado, um compartimento reforçado atrás à direita); emendas, rebites, alças, grades de escape, cabos
blindados embaixo, um anel dentado da torre em cima e um encaixe redondo na frente; desgaste leve. Perguntou se a
descrição basta ou se manda um desenho. Os pontos que ela deixa em aberto estão na resposta a ele.

## 204. O corpo novo: a folha 2D dos três caminhos

2026-12-09. Ele mandou uma imagem com o corpo pedido nas seis vistas (guardada em
`docs/referencias/corpo_recon02_mod.webp`): uma casca clara de quinas chanfradas sobre uma saia grafite, encaixes
redondos nas pontas dos flancos e uma engrenagem no meio, ombros no meio, grades laranja atrás, o encaixe redondo
na frente e o anel dentado em cima. Não houve resposta escrita: a imagem foi a resposta.

A folha (`tools/recon02_corpo2.py`, saídas em `tools/capturas/corpo2/`) parte do modelo do jogo e troca só
`recon02.CORPO`:

- **A · Como a imagem.** A casca chanfrada sobre a saia. Os tambores da frente e de trás ficam em molduras redondas,
  e o do meio numa engrenagem laranja, sob um ombro. Mangueiras laranja e um conduíte blindado correm rentes à
  saia. No teto vão placas com cantoneiras e, nas quinas, alças. Atrás: grades laranja no lugar das chapas dos
  morteiros, o bloco das mangueiras e a caixa de serviço à direita.
- **B · Ombros blindados.** A mesma linguagem, com ombros de duas camadas que engolem o tambor do meio, uma
  engrenagem na face por onde a pata sai e pistões da saia ao ombro. A casca tem as quinas cortadas em 45° na
  planta.
- **C · O de hoje vestido.** O corpo A de hoje com os detalhes da imagem. A assimetria da descrição entra como a
  caixa de ventilação no flanco esquerdo, atrás e acima do tambor, e a caixa de serviço atrás à direita, no lugar
  da grade.

Valem para os três:

- O anel dentado fica de fora, porque a torre está na bola sem anéis (§202).
- O desgaste é material e fica para o acabamento.
- As peças novas desviam das baias da aranha, dos drones de apoio e do tambor das minas.

Há uma folha geral (as três ao lado do corpo de hoje) e uma folha para cada caminho, com as seis vistas como as da
imagem.

O que vier para o jogo tem de remedir o mapa de depressão pelo bot (`--extremos`), porque os ombros mudam o que os
canos podem bater.

## 205. O corpo B no jogo, e as patas do meio para fora

2026-12-09. Ele escolheu o **B · Ombros blindados**. O corpo B e as peças que ele usa (engrenagem, moldura redonda,
mangueira, alça, grade, respiro, placa) saíram da folha para `tools/recon02.py` (`corpo_b`, o `CORPO` do jogo). A
folha (`tools/recon02_corpo2.py`) fica só com o A e o C.

Para o jogo:

- **Grades de trás.** Ficam no nó `Costas_Chapas` e somem com os morteiros, como as chapas de antes. As mangueiras de
  trás passam abaixo da mochila.
- **Morteiros.** Pegam o fundo das costas do corpo que monta (`ZB_COSTAS`).

Com tudo instalado (aranha, drones de apoio, minas, morteiros, lança-chamas), nada se encavala com os ombros.

**As patas do meio entravam no corpo.** Ele viu nas fotos: "as pernas do centro parecem estar entrando no corpo,
talvez precise afastar o centro delas". O bot novo `--foto-sonda --ombros` faz a sonda andar, dar ré e girar, e mede
os vértices das coxas do meio contra os ombros.

A causa é a pata: a canela é longa (2,1 m) e a coxa curta (0,9 m). Com o pé 32 cm acima do chão no meio do passo, a
coxa dobra até passar da vertical (42° andando, 58° girando no lugar), e o atuador do joelho, do lado de dentro dela,
chegava 44 cm para dentro do quadril. Andando, a coxa entrava 11–12 cm no ombro; girando, até 30 cm.

Medição a cada passo:

| O que mudou | Andando | Girando |
|---|---|---|
| Antes | 11–12 cm | até 30 cm |
| Patas do meio 30 cm para fora | 2 cm | 21–23 cm |
| E dobra da coxa limitada a 40° no ar | 0 | até 1 cm |

Os dois passos, a ideia dele e um limite:

- **As patas do meio para fora**, a ideia dele: o tambor do meio saiu 30 cm, para a face do ombro
  (`recon02.MEIO_FORA`).
- **Os ombros.** As faces recuaram em relação à folha: o miolo grafite até 0,80 m do meio e a armadura até 0,82 m.
- **A dobra da coxa.** Girando, a coxa ainda tombava por cima do ombro. Perto da dobra máxima, a distância até o pé
  quase não muda com o ângulo. Então a coxa do meio, com o pé no ar, não dobra além de 40° (`Andador.DOBRA_MEIO`), e
  o pé no alto do passo fica no máximo uns 4 cm abaixo do alvo, ainda a 28 cm do chão.

Para o bot de medir os canos, o casco agora são duas caixas: o teto e os ombros (`CASCO_CAIXAS`).

## 206. Sem os discos nos tambores; anéis onde a bola nasce

2026-12-09. Ele gostou do B e pediu duas mudanças:

1. "tem um tipo de disco enfiado nos cilindros que conectam o corpo às pernas, remove ele". Saíram as duas peças
   que os tambores atravessavam: as molduras redondas atrás dos tambores da frente e de trás, e a engrenagem da face
   do ombro, atrás do tambor do meio. No código, `corpo_imagem(..., molduras=False)`, e `ombro_b` ficou sem a
   engrenagem; o caminho A da folha continua com as duas.
2. "coloca um anel no corpo e na torre onde a bola de conexão nasce, como um detalhe de proteção". Fiz
   `recon02.colar_bola`, um colar de 46 cm de raio:
   - **No corpo:** o colar sai de dentro do teto. O teto tem 76 cm de largura e a bola 80, então o colar é mais
     largo que o teto, e a parte de baixo dele some dentro das quinas chanfradas.
   - **Na torre:** um colar igual embaixo dela, que gira e inclina junto.
   - **Os dois:** faixa laranja, oito parafusos na face e uma beira grafite de 42 cm de raio em volta da bola.
   - **Folga:** com a torre inclinada 20°, sobram uns 5 cm entre os dois.

   Na §202 ele tinha pedido a bola sem anéis; agora pediu estes anéis.

O bot de medir os canos ganhou a caixa do colar do teto (`CASCO_CAIXAS`).

## 207. Os anéis viram vedações justas na bola

2026-12-09. Ele mandou um desenho (uma bola sobre uma superfície, com um anel baixo e fino na base): "eu tinha
imaginado anéis mais simples e mais justos à bola, como se fossem borrachas vedadoras por fora". Os colares da §206
saíram e entrou `recon02.vedacao_bola`:

- **Forma:** uma rosca escura e baixa, justa na bola, no teto e embaixo da torre. Na altura do teto ela sai 3 cm da
  bola (raio de 39,2 cm), e a beira arredondada encosta na bola.
- **No teto:** o pé entra no teto, que tem 76 cm de largura. A rosca sobra 1 cm de cada lado, por cima das quinas
  chanfradas.
- **Na torre:** gira e inclina junto com ela. Com a torre inclinada 20°, as duas roscas ficam a mais de 10 cm uma da
  outra.

A caixa da vedação do teto também entrou no bot de medir os canos (`CASCO_CAIXAS`).

## 208. A vedação com a base larga, na cor dos detalhes

2026-12-09. Ele: "coloca a base da borracha vedadora um pouco mais larga e na cor amarela dos detalhes da sonda".

- **Base:** foi de 39,2 cm para 43 cm de raio, 7 cm além da bola na altura do teto. Dali sobe um ombro arredondado
  até a beira, que encosta na bola.
- **Cor:** o laranja dos detalhes (`COR["laranja"]`, que no jogo puxa para o amarelo).
- **No teto:** a base sobra 5 cm de cada lado e desce por dentro das quinas chanfradas.

A caixa da vedação no bot de medir os canos cresceu junto.

## 209. Os cantos do HUD trocados (teste)

2026-12-09. Ele aprovou a vedação e pediu o commit (b4ef874, com push). Depois pediu um teste no HUD: "move os ícones
dos itens da esquerda inferior pra ficar em cima dos ícones das armas, move os marcadores de vida do canto superior
direito pro canto inferior esquerdo, move a experiência e ícone do dia pra direita superior e deixa apenas as
notificações do esquerdo superior".

Como ficou cada canto:

- **Em cima à esquerda:** só os avisos, que agora começam no alto.
- **Em cima à direita:** a coluna que era da esquerda, espelhada, com o ícone na beira da tela: a experiência, o dia ou
  a noite, o último estudo e a chave do conserto. O último estudo e o conserto foram junto, para a esquerda ficar só com
  os avisos.
- **Embaixo à esquerda:** as linhas da vida, a sonda em cima e o drone embaixo.
- **Embaixo à direita:** os destacáveis numa linha em cima das armas.

Os detalhes estão em VISUAL-HUD §10.

## 210. Sem experiência no HUD, munição carregada na mira

2026-12-09. Ele gostou da distribuição da §209 e pediu:

- tirar a experiência do HUD, porque o menu das melhorias já mostra quanto há;
- tirar os números dos quadrinhos, porque a barra já dá o total da munição das metralhadoras e do canhão;
- levar os foguetes e morteiros carregados para perto da mira, com a barra do quadrinho mostrando a reserva;
- tirar o ícone da pancada (□), com o cuidado de não encher a mira.

Como ficou:

- **Em cima à direita:** só o dia ou a noite, o último estudo e a chave do conserto.
- **Quadrinhos das armas:** cada um tem uma barra só, sem número.
  - Metralhadoras e canhão: a munição que sobra.
  - Foguetes e morteiros: a reserva.
  - Lança-chamas: o tanque e a reserva juntos.
  - A pancada perdeu o quadrinho.
  - As minas, nos destacáveis, também viraram barra.
  - Sem os números, a linha dos destacáveis encosta na das armas.
- **A mira:** o anel tem quatro pedaços.
  - Os lados não mudaram: o calor à direita e o canhão à esquerda.
  - Embaixo, um gomo por foguete carregado (12).
  - Em cima, um gomo por morteiro nos tubos (6), laranja enquanto mira.
  - Os gomos se apagam ao disparar e voltam com a recarga.
- **A pancada:** leva 8 s para voltar e não fica na tela. Quando volta a ficar pronta, um anel abre em volta da mira e
  some em meio segundo (`HudJogo.PANCADA_PULSO`). Assim a informação só aparece na hora em que muda.

## 211. Os controles numa tela própria

2026-12-09. O HUD da §210 foi aprovado e subiu (690a40f, com push). Depois, a pausa: a lista dos botões à direita
passava da beira da tela e o título "PAUSA" caía em cima dos avisos. Ele: "acho que se os controles irem pra uma tela
separada acessada através de um botão no menu chamado controles já deve resolver".

- **Na pausa:** um botão novo, Controles, entre Ajustes e Voltar à órbita. A coluna da direita saiu.
- **A tela dos controles:**
  - Fica no meio da tela, no lugar da pausa. Tem o título "CONTROLES · a sonda", as linhas dos botões no aparelho em
    uso (letra 18, até 760 px de largura), a nota do aparelho e o botão Voltar.
  - O Voltar, o Esc e o ○ voltam para a pausa, com o foco no botão Controles.
- **O HUD some com a pausa aberta** (`Pausa._hud`, a camada `Jogo.tela`): atrás fica só o mundo escurecido, sem os
  avisos embaixo do título.
- **O bot:** `--foto-sonda --telas` tira também a foto `pausa_controles`.

## 212. Os lugares, passo L4: o gelo

2026-12-09. É o quarto passo do plano (`docs/VISUAL-LUGARES.md` §10).

**O que já estava bom.** Os 13 lugares do gelo carregam sem erro, e todos ficam abaixo de 15 mil triângulos, menos a
nave (72 mil com a sonda morta, como nos outros biomas; fica para a L8). Os blocos transparentes já deixam ver o que
está dentro: o inseto no bloco do preso e as costelas no bloco da ossada. A fissura quente, a cascata e a ossada
seguem a folha.

**O que faltava.** Tudo estava no chão pintado dos lugares (`tools/lugares_glb.py`, `chao`):

- **O lago do marco não mostrava o bicho.**
  - O problema: na folha, o lago é um disco de gelo a 45% de opacidade sobre a sombra do bicho de 30 m. No jogo, o
    disco virava uma camada do chão cheia e cobria a sombra.
  - O conserto: as cores do gelo transparente agora levam o alfa da folha também no chão, vezes `CHAO_TRANSL` (0,55),
    porque o sol na neve clareia o gelo no jogo.
  - O disco também não acende mais. Na folha ele vai aceso só para a cor ficar chapada; no jogo, virava brilho.
  - Agora a sombra comprida, com as patas, aparece de dia, e mais forte de noite.
- **As rachaduras e o buraco do lago sumiam.**
  - O problema: a borda que esmaece tinha no mínimo 25 cm. Um rego de 16 cm não chegava a 35% de opacidade no meio, e
    o buraco de 1,8 m ficava só uma mancha.
  - O conserto: a borda agora vai até metade do raio de dentro da peça (no máximo 2 m, como antes). O meio fica cheio,
    e a rachadura fina aparece inteira.
  - Isso vale para os quatro biomas.

**O bot.** No gelo, os morros tapavam a vitrine vista a 28° de altura, o ângulo da folha. Agora a câmera sobe:

- 40° nos biomas acidentados;
- mais 8° nos lugares grandes (os marcos e as naves), que também ganham mais distância (o raio × 1,6) para caber
  inteiros;
- o deserto segue em 28°, menos nos lugares grandes.

Para comparar uma rodada com a outra, use `--semente=12`.

## 213. Os lugares, passo L5: a floresta

2026-12-09. O L4 ficou no commit 67608d8, sem push, como ele pediu. Este é o quinto passo do plano
(`docs/VISUAL-LUGARES.md` §10).

**O que já estava bom.** Os 13 lugares carregam sem erro. Os bulbos das árvores, os fungos, as pontas das flores, a
resina e os ovos do ninho acendem de noite, como na folha.

**Os triângulos.** A flor-armadilha tinha 21,5 mil, a colmeia 16,3 mil e o ninho 15,1 mil, acima do teto de 15 mil.

- **De onde vinham:**
  - as pétalas, cada uma uma esfera de 144 triângulos, 11 por flor;
  - o pólen, uns 125 grãos;
  - os cipós da colmeia, 175 vigas;
  - os bulbos e as copas das árvores.
- **O conserto:** o exportador liga `rascunhos_biomas.JOGO`.
  - As esferas pequenas e repetidas ficam com uns dois terços dos gomos (`gomos`).
  - Os cipós sobem em passos de 1,3 m em vez de 0,66 m.
  - A folha 2D fica como era.
- **Agora:** o ninho tem 13,2 mil, a flor 12,8 mil e a colmeia 12,5 mil. O maior lugar de todos os biomas é o marco do
  gelo, com 14,1 mil. Só as naves passam do teto, por causa da sonda morta; isso fica para a L8.

**A cor do chão pintado, nos quatro biomas.** O musgo e a nascente da floresta saíam quase pretos no chão roxo.

- **A causa:** o exportador guardava a mancha como a razão entre a cor dela e o chão da folha, calculada nos valores de
  tela (sRGB). Só que o shader multiplica em luz linear. Assim, o que é mais claro que o chão saía fraco, e o que é mais
  escuro saía escuro demais. O verde-água da nascente precisa de umas 9 vezes o verde do chão roxo, e não passava de 2.
- **O conserto:** a razão agora é feita na luz linear e dividida por `CHAO_ESCALA` (12), e o shader multiplica de volta
  (`escala`). Com o chão do planeta igual ao da folha, a mancha sai com a cor exata da folha.
- **O resultado:**
  - na floresta, o musgo fica verde e o rego da nascente, verde-água;
  - no gelo, a sombra do bicho sob o lago fica mais funda;
  - o deserto quase não muda.

**O bot.** A vitrine volta aos 28° da folha quando o chão dela é plano (desnível abaixo de 8 m, como na floresta) e
sobe para 40° no chão acidentado.

## 214. Os lugares, passo L6: o alagado

2026-12-09. O sexto passo do plano (`docs/VISUAL-LUGARES.md` §10): "os modelos dele; o que afunda corta na água do
jogo". O L5 ficou no commit 621f07c.

**Como estava.** Os sete lugares do alagado já carregavam sem erro e com poucos triângulos: o maior é o marco dos
monólitos, com 7,5 mil. Só a nave passa do teto, por causa da sonda morta; isso fica para a L8. De noite acendem a fonte
limpa, o âmbar, as veias do ovo e as marcas dos monólitos, como na folha.

**O que faltava: a água.** A folha afunda a ossada, os monólitos de fora e a nave numa água azul. Antes, no jogo, essa
água virava só chão pintado num tom escuro: o que afundava parecia sair da lama.

- **A água do jogo nos lugares.** O lugar fica sempre em chão seco (o relevo sobe a 1 m acima dos lagos em volta dele),
  então não dá para usar a água de verdade. A água pintada (as cores de `rascunhos_biomas.AGUA`) agora leva o material
  `chao<k>_agua`.
- **O mesmo brilho dos lagos.** O `lugar_chao.gdshader` usa nela as mesmas marolas, os mesmos anéis das gotas da chuva
  e o mesmo reflexo da água dos lagos. As funções saíram do `agua.gdshader` para `scripts/mundo/agua_ondas.gdshaderinc`,
  que os dois incluem. A chuva vem do planeta (`Mundo.atual.chuva`).
- **O resultado.** De dia, os anéis da chuva aparecem nas poças, e a ossada, os monólitos e a nave saem de dentro
  delas. De noite, a água reflete o farol da sonda.

**Nos outros biomas.** Também ganharam a água pintada a nascente da floresta e a poça de degelo da fissura quente do
gelo. O deserto não tem lugar com essa cor. As fotos dos três biomas não pioraram.

## 215. Os lugares, passo L7: a ficha, a baliza e o arquivo

2026-12-09. O sétimo passo do plano (`docs/VISUAL-LUGARES.md` §10). Antes, o L6 subiu com o L4 e o L5 (0543b62, com
push).

**A pausa refeita saiu do plano** (decisão dele, 2026-12-09). A pausa nova da §194 já tinha sido resolvida pela tela
dos Controles da §211. A ficha entra na pausa de hoje, sem a folha 2D dos três caminhos.

**Os ícones novos** (`Icones.D`, 18): as seis perguntas da colônia (`agua`, `ar`, `solo`, `energia`, `abrigo` e
`perigo`) e os tipos de lugar dos biomas que não tinham ícone. São os sete achados nativos (`vidro`, `carapaca`,
`preso`, `cascata`, `flor`, `ambar` e `ovo`) e os cinco marcos (`nave`, `colosso`, `sob_gelo`, `colmeia` e
`monolitos`).

**A ficha da colônia na pausa** (`FichaColonia`, em `scripts/inicio/ficha_colonia.gd`):

- Fica embaixo do nome do planeta: "ficha da colônia · 2 de 6" e as seis perguntas em ícones, com o nome embaixo.
- As respondidas ficam acesas em ciano, e as outras apagadas.
- A pergunta difícil do bioma tem o nome em laranja enquanto não é respondida.
- Só aparece com a sonda.
- O aviso de pergunta respondida já existia ("a colônia sabe: água · a ficha: 2 de 6") e ficou como estava.

**A baliza no lugar lido** (`LugaresVisual.baliza` e `Planeta._baliza`):

- É a da folha, feita no jogo com peças simples: a base sextavada, o mastro de 3,6 m, a bandeira, a caixa laranja e a
  luz da mente no alto.
- A bandeira tem a cor da pergunta (as cores da folha, `rascunhos_lugares.B_COR`). Nos achados e nos marcos, é o
  laranja da sonda.
- Fica a 40° em volta do ponto da leitura, 0,8 m além da volta do drone, como na folha.
- Quando o estudo acaba, ela sobe do chão em 0,7 s (`atualizar(lidos, true)`). Com o save, já está lá.
- Ela sai quando o lugar volta a ficar aberto (o último estudo).

**Os projetos dos achados nativos** (`ArquivoTerra.PROJETOS`, agora 13). Cada achado que só existe num bioma abre um,
então o arquivo só se completa jogando os quatro biomas. O id é o tipo do lugar, e o ícone é o mesmo.

| Achado | Projeto | O que faz | Custo |
|---|---|---|---|
| vidro de raio (deserto) | Lente de vidro de raio | o canhão recarrega 30% mais rápido | 200 |
| carapaça trocada (deserto) | Placas de carapaça | as mordidas tiram 25% menos do drone | 200 |
| bicho preso no gelo (gelo) | O frio que trava | as ondas do estudo chegam 25% mais espaçadas | 200 |
| cascata congelada (gelo) | Água de cascata | as metralhadoras levam 30% mais tempo para ferver | 150 |
| flor-armadilha (floresta) | Visgo da flor | +40% na área das minas | 150 |
| poça de âmbar (alagado) | Âmbar dos insetos | +15% de experiência nos estudos | 250 |
| ovo gigante (alagado) | O ovo aberto | as ondas do estudo vêm com 15% menos insetos | 250 |

Os ganchos no código:

- `SondaArmas.espera_canhao` e `area_mina` (a mira e o anel do canhão usam a espera nova);
- `Pilotagem.calor_folga` e `DroneEstudo.protege` (as placas ficam no drone, `SO_DRONE`);
- as ondas e a experiência na `ModoSonda`.

O menu das melhorias tem o texto e os números de cada um.

**O arquivo da Terra por bioma.**

- O arquivo conta os lugares estudados também por bioma (`por_bioma`, pelo bioma do registro da partida). Os estudos
  de antes contam só no total.
- Na tela do arquivo, os lugares estudados ficam em quatro linhas, uma por bioma: os ícones dos cinco achados e dos dois
  marcos dele, com o número embaixo. Os marcos ficam em dourado, e o que nunca foi estudado fica apagado.
- Os 13 projetos ficam com uma linha cada: o ícone, o nome e o efeito (aberto) ou onde abre, com o bioma (fechado).
- A coluna das espécies ficou 40 px mais estreita.

**O bot:**

- `--foto-arquivo`: o arquivo de exemplo tem lugares por bioma e dois projetos novos abertos.
- `--foto-sonda --telas`: a pausa com duas perguntas respondidas.
- `--foto-sonda --lugares`: depois do estudo, a foto `baliza_lido`.

## 216. A folha 2D da tela do arquivo

2026-12-09. O retorno dele ao ver a tela do arquivo da §215: "deviamos ter feito as folhas de rascunho antes, a tela
esta textual e cansativa de ler". A regra do rascunho 2D antes vale também para as telas e os menus.

A folha está em `tools/rascunhos_arquivo.py` e sai em `tools/capturas/rascunhos_arquivo/`. Ela usa os ícones do jogo
(lidos de `Icones.D`) e os dados do arquivo de exemplo do bot. Nos três caminhos, ficam na tela só ícones e medidores;
o texto fica no card do item escolhido, e as setas andam pelos itens, como no menu das melhorias.

- **A. A coleção:** tudo numa tela, em faixas de ícones: as dez espécies (a vida e a blindagem em medidores), os
  lugares por bioma (os pontos contam os estudos) e os 13 projetos (o cadeado nos fechados). O card fica à direita.
- **B. Os quatro planetas:** uma coluna por bioma. Cada uma tem o planeta, os pontos das sondas que foram lá (a cor diz
  o fim), os achados de todo planeta, os dois achados só dele ligados ao projeto que abrem, e os marcos. Embaixo ficam
  os projetos de todo planeta e as espécies.
- **C. As páginas:** três páginas por ícone (as espécies, os lugares e os projetos), uma de cada vez, com itens
  grandes e o card à direita.

A ficha da colônia na pausa (§215) ficou fora da folha: seis ícones, sem texto além do nome de cada pergunta. A tela do
arquivo da §215 fica no jogo até ele escolher.

## 217. A tela do arquivo em páginas (caminho C)

2026-12-09. Ele escolheu o caminho C da §216 ("vamos na tela c") e pediu o arquivo também na pausa ("nao esquece de
adicionar opcao no menu de pausa tambem pra acessar essa tela alem da tela inicial").

`scripts/inicio/tela_arquivo.gd` foi refeita inteira e é desenhada (a classe interna `Desenho`), sem rótulos:

- **Em cima:** o título e quatro números com ícone (as sondas, os planetas, os estudados até o último estudo e as
  caixas-pretas). Embaixo dele, as três abas: espécies, lugares e projetos.
- **Espécies:** dez quadros de 5 por fileira. A espécie lida tem o inseto em ciano, o nome, o medidor da vida e dois
  traços da blindagem da frente; a desconhecida tem só o ícone apagado e "?".
- **Lugares:** uma fileira por bioma (a bolinha da cor e o nome), com os sete tipos dele: os três de todo planeta, os
  dois achados nativos e os dois marcos. Os pontos embaixo contam os estudos; os marcos são dourados.
- **Projetos:** treze quadros, com o ícone do projeto (dourado se aberto, apagado com o cadeado se fechado) e o ícone
  pequeno do lugar que o abre.
- **O card à direita** mostra o escolhido, e só ele tem texto:
  - na espécie: a vida e as balas (de frente e por trás nas blindadas) em medidores na escala do logaritmo, e o ponto
    fraco;
  - no lugar: os estudados e o projeto que ele abre;
  - no projeto: o efeito, o lugar e o bioma onde abre, e o custo.
- **Embaixo:** os três últimos planetas (a bolinha do bioma com o anel do fim: dourado estudado, vermelho perdido,
  branco em curso), os estudos e a experiência.

**Os controles:**

- As setas (ou o andar da sonda) andam pelos itens.
- Para cima da primeira fileira, a seleção vai para as abas, e ← → trocam a página; L1 e R1 também trocam.
- O mouse escolhe passando por cima, e o clique abre a aba.
- ○, Esc ou o Voltar fecha.
- Não há glifo de botão na tela.

**Na pausa:** o botão "Arquivo da Terra" fica entre Controles e Voltar à órbita e abre a mesma tela com
`TelaArquivo.abrir(self, false)`. Na pausa o arquivo não é relido do disco, porque `ler` perderia o registro da partida
de agora. Fechando, a pausa volta no botão dele.

**As fotos:**

- `--foto-arquivo` tira a página de cada aba (`arquivo_2_cheio`, `_3_lugares`, `_4_projetos`), um projeto fechado
  (`_5_fechado`) e uma espécie desconhecida (`_6_desconhecida`).
- `--foto-sonda --telas` tira o arquivo aberto da pausa (`pausa_arquivo`).

## 218. As pedras do avesso (e a flora do torno)

**O que ele viu** (2026-12-09, no PC, deserto Araludroth VI, semente 660874127, em -117,9, -110,7): modelos que
pareciam cortados ou transparentes no chão. Eram covinhas redondas com o fundo claro, meias-luas e uma lasca escura
em forma de bumerangue. Eles continuavam lá depois de um minuto, então não eram marcas de bala, que duram 40 s.

**Por quê:** a pedra da flora (`Flora.Malha.pedra`, usada nas pedras e nos seixos dos quatro biomas e nos afloramentos e
agulhas do deserto) tinha os triângulos na ordem contrária. Para o Godot, a face da frente é a de sentido horário, e a
pedra saía com a face da frente para dentro; o `generate_normals` dava as normais para dentro. A placa de vídeo cortava
a face de fora, e o que se via era o lado de dentro do fundo da pedra. Numa pedra meio enterrada, isso parece um
buraco, uma meia-lua (a borda de trás, com o chão aparecendo na frente) ou uma lasca fina e escura. O mesmo valia para o
`torno` com o perfil de cima para baixo, que é quase todo: os bulbos acesos, o chapéu e as manchas do cogumelo, a copa
da árvore-raiz, os lírios e as flores deles. O `tubo` estava certo, e o `Acabamento.pedra` (as pedras da base) escolhe a
ordem de cada triângulo e também estava certo. Isso estava assim desde a primeira flora (2026-12-03).

**O conserto:**

- `pedra` e `torno` com os triângulos na outra ordem. A conta das normais deu 71 de 71 para fora na pedra e 24 de 24 no
  torno (antes, 0).
- No `torno`, de cima para baixo agora dá a face de fora; de baixo para cima, a de dentro. Os dois tornos da boca da
  árvore-tubo, que já saíam certos (a casca por fora e a luz por dentro do funil), tiveram o perfil invertido para
  continuar iguais.

**O bot novo:** `--foto-sonda --perto --pos=x,z [--rumo=] [--raio=30] [--flora=pedra,seixo,...]` põe a sonda no ponto,
lista cada malha e cada MultiMesh com cópias a menos de `raio` m (com a malha, o material e a cópia mais perto) e
fotografa de perto, de três lados, a cópia mais perto de cada flora pedida (pelo nome do material, que agora vai no
`resource_name`).

- No deserto dele, antes: a pedra de 4,9 m a 4 m do ponto aparecia como a lasca escura, e os seixos como covinhas.
  Depois, os dois aparecem cheios.
- Na floresta, no alagado e no gelo (semente 12), depois: chapéus de cogumelo, copa, lírios e pedras inteiros.
- **Para ele ver jogando:** a pedra cheia é mais clara que a areia, na cor de `cor_encosta`, e nunca tinha aparecido
  assim. Se ficar destoando, é acerto de cor, para a fase de acabamento.

**O log do PC:** desde esta build, o `project.godot` tem `application/run/flush_stdout_on_print`. A build final grava o
log a cada linha, e ele não se perde mais quando o jogo fecha de repente (PLANO-SONDA §8).

## 219. Os lugares de estudo e os destroços sólidos

**O que ele disse** (2026-12-09, no PC, o mesmo deserto da §218): "entrei na estrutura de um modulo de pouso quebrado,
falta colisao em alguns itens de pesquisa". O módulo de pouso quebrado é o destroço de uma sonda de antes (no log,
ele tinha lido a caixa-preta do destroço 1) ou o marco "nave", a nave de quem veio antes.

**Por quê:**

- **Lugares:** nenhum modelo de lugar de estudo tinha corpo sólido, nem os antigos nem os dos biomas. A sonda só
  esbarra no que está nas camadas 1 e 2 (prédios, ninhos, flora), então atravessava todos.
- **Destroços:** o destroço tinha só uma bola de 1,5 m no casco. O corpo tombado da sonda morta tem uns 6 m, e as
  patas não contavam.
- **O esbarrão:** forçando contra um sólido, a sonda chegava a milímetros dele, e o ponto livre ficava rente. Na hora de
  voltar, a regra conferia o ponto livre na altura de agora do casco. Uns milímetros de diferença, das patas pisando
  um chão desigual, encostavam o ponto livre, e a regra da §199 ("nem o ponto livre está livre: deixa sair") soltava a
  sonda, que atravessava o sólido. Com os lugares sólidos, isso aparecia em 11 de 17 alvos no deserto dele.

**O conserto:**

- **`Solido`** (scripts/jogo/solido.gd), um StaticBody3D na camada 1:
  - `exato`: os triângulos de todas as malhas do modelo numa forma só, dos dois lados;
  - `caixas`: a caixa de cada peça, como forma convexa. A casca convexa de verdade (`create_convex_shape`) custava
    0,7 s por sonda morta.
- **Lugares:** `LugaresVisual.solido` faz o corpo exato depois do `deitar`. Ficam de fora o chão pintado (`Chao`), as
  bolas do vapor e a sonda morta da nave, que ganha as caixas.
- **Destroços:** as caixas de cada peça, com as patas, no lugar da bola.
- **O esbarrão** (`Pilotagem._esbarrar`):
  - o ponto livre só é guardado se o casco estiver livre também com 8 cm de folga (`COLISAO_FOLGA`);
  - se na altura de agora o ponto livre encosta, ela volta a ele com a altura de lá;
  - só depois de 1 s assim (`RENTE_SOLTA`), sem um quadro livre, ela sai andando, que é o caso do casco que sobe com os
    pés embaixo de algo.
- **O que mais muda com a camada 1:** a câmera já desviava dela e agora não entra mais nos modelos; os tiros param
  neles; a gosma cai em cima deles.

**O custo na montagem:** no Mac, os 13 lugares custaram 45 ms no deserto e 86 ms na floresta (a nave e a flor da floresta
têm uns 13 mil triângulos), e os 4 destroços, 8 ms. Com a casca convexa, eram 859 ms.

**O bot novo:** `--foto-sonda --solidos` leva a sonda reto, de fora do modelo e do lado da base, até o meio de cada lugar
e de cada destroço por 9 s. Ele conta o quanto ela chegou perto, os esbarrões e os quadros em que ela soltou.

- Deserto dele (semente 660874127): 0 de 17 deixaram a sonda chegar a menos de 1 m do meio, e nenhum quadro solto.
  Antes, 12 de 17.
- Floresta (semente 12): 0 de 17.
- `--presa` (o cristal do gelo da §199): a sonda forçou 195 vezes, ficou a 2,6 m de onde parou, e a ré saiu 2,6 m.
- `--lugares` (deserto, semente 12): o estudo, o drone e a baliza, como antes (34 fotos).

**O que ficou como está:**

- A sonda esbarra pelo casco, nas duas bolas de 0,95 m a 1,9 m do chão. Ela passa por cima do que é mais baixo que
  isso, como o poço numa fenda, e as patas podem atravessar uma pedra baixa.
- Os insetos (o enxame em C++) não usam a física e continuam atravessando os modelos.

## 220. L8: o custo dos lugares de estudo

**O passo** (docs/VISUAL-LUGARES.md §10): no máximo 15 mil triângulos por lugar, os marcos com um modelo simples de
longe, 60 fps no PC e o bot de fotos por bioma. O acabamento ("um pouco fraco", ele, 2026-12-09) fica para a passada de
arte do fim (P6).

**O bot novo:** `--foto-sonda --custo-lugares` faz a conta de cada lugar e de cada destroço: triângulos, superfícies
(cada uma é uma chamada de desenho, e outra na sombra) e níveis de LOD. Depois mede, com o campo de visão da câmera do
jogo, uma vista de cada lugar (de uns 30 m) e quatro panoramas do alto da base, com os lugares e os destroços à mostra
e escondidos. Em cada vista: o quadro, a GPU, a CPU de desenho, as chamadas e os triângulos. Com `--fotos`, ele tira
também as sondas mortas de perto. O Metal do Mac não mede a GPU, e o quadro do Mac fica preso nos 75 Hz da tela, então
o número que vale aqui são as chamadas e os triângulos. A GPU sai do PC.

**O que a conta mostrou** (floresta, semente 12):

- **Os lugares:** já abaixo de 15 mil triângulos.
- **A sonda morta:** cada destroço e a nave de quem veio antes têm uma sonda inteira tombada, de 35 a 41 mil
  triângulos em 71 a 86 peças. Cada peça é uma chamada de desenho, e outra na sombra.
- **Os níveis de LOD:** os modelos dos lugares chegam da importação com eles, mas o `deitar`, que refaz a malha no
  relevo, os jogava fora. Os modelos ficavam inteiros a qualquer distância.
- **Na tela:** os lugares e os destroços somavam 55 chamadas de desenho, em média, às umas 760 do resto da vista.

**O que mudou:**

- **A sonda morta numa malha só** (`Destrocos._fundir`): uma superfície por material, de 8 a 9 em vez de 71 a 86.
  - **O molde:** o `SurfaceTool` levava uns 50 ms por sonda. Agora a primeira sonda faz o molde (os índices, as cores
    e o UV de cada peça, que não mudam com a pose), uma vez por sessão, em uns 100 ms. Em cada sonda, só as posições e
    as normais passam pela pose dela: os 4 destroços saem em 21 ms.
  - **As peças escondidas** (as patas arrancadas, os foguetes) ficam nos vértices, sem os índices, e a placa não as
    desenha. Assim todas as sondas usam o mesmo molde.
  - **As peças espelhadas** (escala negativa) entram com os triângulos ao contrário, que senão viram do avesso.
  - **As caixas do corpo sólido** (§219) agora saem em `corpo_morto`, antes de fundir.
  - **A cara:** as fotos de antes e depois, de dois destroços e da nave, são iguais. O shader da chapa trabalha no
    espaço do mundo, e a malha junta dá a mesma posição.
- **Os níveis de LOD:** o `deitar` passa à malha nova os níveis da importação (`LugaresVisual._lods`). Os índices
  valem para ela também, porque só a altura dos vértices muda. Os de 16 bits saem um por um e ficam guardados por
  malha.
- **O `deitar` na grade do Terrain3D** (`TerrenoTeste.altura_rapida`), a mesma do chão desenhado, em vez do relevo
  exato. As posições vão ao mundo e voltam de uma vez, não vértice por vértice.

**Os números no Mac** (semente 12; o deserto dele também nos sólidos):

| Bioma | Lugares | Maior lugar | Chamadas a mais por vista | Deitar | Sólidos |
|---|---|---|---|---|---|
| floresta | 13 | 13,2 mil (perigo) | 17 (antes 55) | 200 ms (antes 280, sem LOD) | 100 ms |
| deserto | 13 | 11,0 mil (solo) | 15 | 142 ms | 52 ms |
| gelo | 13 | 11,0 mil (solo) | 14 | 152 ms | 50 ms |
| alagado | 13 | 7,5 mil (monolitos, perigo) | 15 | 161 ms | 50 ms |

- **A exceção é a nave de quem veio antes:** de 40 a 48 mil triângulos, dos quais 35 a 41 mil são a sonda morta. É o
  mesmo modelo da sonda que o jogador vê de perto o tempo todo, e ela some a 320 m.
- **Sem LOD:** alguns modelos ficaram sem níveis, porque a importação não conseguiu simplificá-los: a água do deserto,
  a energia do gelo, a flor, a resina e a ossada da floresta. Todos abaixo de 13 mil triângulos.
- **Os marcos com LOD:** colosso 5 níveis, monolitos 4, colmeia 2, o ninho (perigo) 8.
- **O `deitar` por partes** (floresta): ler a malha 71 ms, a altura dos 107 mil vértices 59 ms, os níveis de LOD 71 ms.
- **Os sólidos (§219) continuam:** no deserto dele, 0 de 17 deixaram a sonda chegar a 1 m do meio, sem quadro solto.

**O que falta:** os 60 fps no PC. O bot está na build: no PC, ele mede a GPU (o Vulkan mede). Ele tem que rodar com
o jogo dele fechado.

## 221. Os modelos da base refeitos em Blender

**O pedido** (ele, 2026-12-10): os modelos da base foram refeitos de propósito, com outra IA ajudando. Os prismas
lisos de `tools/base_glb.py` deram lugar a peças industriais no nível de detalhe da RECON-02, feitas por
`tools/base_blender.py` (Blender em segundo plano, exporta os mesmos `assets/base/*.glb`). A hierarquia de nós, as
marcas e os nomes dos materiais continuam os que o `BaseNave` espera, então a obra, os drones e o save não mudam.

**O que mudou:**
- **Os modelos:** a nave com painéis em grade, janelas, bordas laranja, luzes e pernas finas de metal; o berço da
  fábrica com quatro braços e uma treliça; o hangar e a torre mais baixos, com mastro; a refinaria e o extrator com
  mais peças.
- **O pátio** (`BaseNave._patio_e_dutos`): placas hexagonais de piso impresso numa MultiMesh só, uma passarela da
  rampa da nave até o berço, e dutos blindados no chão ligando a refinaria, a nave e a fábrica.
- **A obra:** as estacas acesas em volta do prédio por vir viraram balizas holográficas (projetores baixos e um
  perímetro ciano tracejado); o corpo novo no berço tem montagem própria (`_montar_corpo_obra`).
- **A casca impressa** (`impresso.gdshader`): camadas mais finas (0,32 → 0,14 m) com o cordão arredondado, grão
  mineral, poeira, e o corte da obra mostra o preenchimento em treliça com a borda quente do laser.
- **Os materiais novos** do `Andador._material`, usados pelos modelos: grafite, solar, ouro, vidro, furo e cristal.

**Antes e depois:** o bot `--foto-sonda --base` no deserto, semente 12, nas duas versões, cada uma numa cópia do
projeto (as fotos em `tools/capturas/base/antes_agora/`). Dois pontos para olhar: na vista da aranha de obra o
extrator novo entra na frente da câmera, e de noite a base nova acende menos luzes.

**O custo** (o que o arquivo de cada modelo guarda):

| Modelo | Triângulos antes → agora | Superfícies antes → agora |
|---|---|---|
| nave | 2.576 → 13.780 | 11 → 40 |
| fábrica | 788 → 6.516 | 10 → 21 |
| hangar | 2.496 → 5.340 | 5 → 9 |
| refinaria | 332 → 4.408 | 5 → 17 |
| torre (extra) | 820 → 2.068 | 3 → 5 |
| extrator (×3 no mapa) | 7.012 → 4.128 | 17 → 53 |

Os triângulos ficam baixos para a base toda (uns 45 mil com os três extratores). O que cresce são as superfícies:
cada uma é uma chamada de desenho (e outra na sombra), e o extrator passa de 17 para 53, três vezes no mapa. Fica
para medir no PC junto com o L8; se pesar, junta-se as peças por material como na sonda morta (§220).

## 222. O kit de modelagem e o padrão dos modelos

**O pedido** (ele, 2026-12-10): a IA que refez a base fez "um trabalho muito bom na mudança da textura e detalhes";
o que fazer para eu ter essa capacidade. Não falta ferramenta: é o mesmo Blender e o mesmo Python. A diferença veio
da régua de modelagem e do pedido. Os meus geradores antigos (`tools/base_glb.py`) montavam prismas crus em Python
puro; a base nova modela no Blender, e toda peça já sai com quina chanfrada, painel rebaixado e acabamento em
material próprio.

**O que foi feito:**
- **O kit** `tools/kit_blender.py`: as peças (`box`, `cyl`, `prism`, `strut`, `loft_rings`, `esfera`,
  `torre_trelica`, `prato_parabolico`), os materiais com os nomes do `Andador._material`, o `NoBuilder` e a
  exportação para .glb, tirados do `tools/base_blender.py`. O resumo da exportação passa a contar as superfícies.
- **A base usa o kit:** `tools/base_blender.py` ficou só com os modelos (de 1.092 para 693 linhas). Refeita com o
  kit, a base deu os mesmos nós, posições e contagens por material que a do commit (os bytes do .glb mudam a cada
  exportação mesmo sem mudança, então os modelos do commit ficaram).
- **O padrão** em `docs/PADRAO-MODELOS.md`: quando vale (modelo novo nasce no kit; o que já existe só quando ele
  liberar o acabamento), a régua (chanfro, painel, camadas, toda face com função), os materiais, o orçamento
  (15 mil triângulos e ~20 superfícies por modelo) e como conferir (antes e depois no mesmo planeta).
- **Sem atlas:** o teste da nave caída com texturas em atlas foi recusado e desfeito no mesmo dia; fica anotado no
  padrão.

## 223. As decisões sobre o que corrige o jogo de hoje (2026-12-10)

Da lista do que ainda corrigia ou melhorava a experiência que já existe, ele decidiu:

- **O "som de telefone":** já estava resolvido. A `transmissao` foi trocada em 2026-12-08 pelo T1 que ele escolheu
  (commit c5b9d51, docs/SONS.md §10). Ela entrou na lista por engano, tirada da nota antiga da §163.10. Nada mudou.
- **Os 60 fps no PC** (os lugares do L8, §220, e a base nova, §221): ficam para o fim, quando os modelos forem
  refeitos em maior qualidade (docs/PADRAO-MODELOS.md §4).
- **O ✕ da tela da derrota que fechava o jogo no PC:** descartado. Saiu dos defeitos (PLANO-SONDA §8).
- **O que estava feito e esperando ele jogar está aprovado** ("já testei, está ótimo"): o impacto dos tiros e na
  água (§169–§170), o dia e a noite (P3), o save (§166), o arquivo da Terra e a tela do fim (P4), a calma (P5), a
  torre na bola (§202) e os lugares do gelo, da floresta e do alagado (L4–L7).
- **O berço mais aberto, onde a sonda é montada:** fica como está. Saiu da lista futura (PLANO-SONDA §7).

**O que sobra para corrigir o jogo de hoje:** reimaginar a pancada do □ (PLANO-SONDA §7).

## 224. A folha 2D da pancada do □ reimaginada

**O pedido** (ele, 2026-12-08, PLANO-SONDA §7): reimaginar a pancada do □. Hoje (`Pilotagem._pancada`, `Num`) o
casco sobe 32 cm e bate; a onda pega 4,2 m em volta dos pés, dá 12 de dano (os pequenos morrem), joga os outros
para fora, tontos, fere um ninho perto e sacode os grudados. Volta em 8 s. Num bicho de seis patas e 3 m, o gesto
quase não aparece.

**A folha** (`python3 tools/rascunhos_pancada.py`, em `tools/capturas/rascunhos_pancada/folha.png`): para cada
caminho, três quadros de lado (a sonda em silhueta, as patas pelo mesmo IK de duas peças do jogo), a vista de cima
com a área e o que acontece com os insetos, e os números para começar. Cada caminho muda o papel do □:

| Caminho | O gesto | Alcance | Dano | Recarga | O papel | Para fazer |
|---|---|---|---|---|---|---|
| Hoje | o casco sobe 32 cm e bate | 4,2 m em roda | 12 | 8 s | afasta quem cerca | — |
| A. O bote | segurando, empina com as patas da frente no ar; soltando, crava as duas à frente | leque de 70°, 5–8 m | 30 | 6 s | golpe forte, mirado | médio |
| B. O salto | os seis pistões disparam: sobe ~3 m, vai até 8 m, cai com as seis | onda de 6 m onde cai | 20 no meio, 8 na borda | 10 s | fuga e ataque | pesado |
| C. A descarga | os pés cravam, um raio desce pelas patas e corre pelo chão | 6 m em roda | 10 + paralisa 2,5 s | 9 s | segura o bando parado | médio |

- **A:** atrás e dos lados só o tranco (sacode os grudados, sem dano). O dano em leque sai de três áreas em fila,
  sem mexer no C++.
- **B:** saindo do chão os grudados caem. É o mais caro: a sonda hoje anda presa ao chão, e entram o voo, as pedras
  e os lugares sólidos no caminho, a câmera e o drone no ar, e o risco de cair presa (§199).
- **C:** ninguém é jogado longe; o bando fica parado em volta, na mira da torre. O enxame já tem o estado tonto (o
  empurrão sem força); faltam o raio, o anel no chão e as patas acesas.
- **Em todos:** a mira continua sem quadrinho (o anel abre quando o □ volta) e o ninho perto é ferido.

**Esperando a escolha dele.**

## 225. A descarga no lugar da pancada, e o pisão mais fraco

**A escolha dele** (2026-12-10, sobre a folha da §224): o C, a onda de energia. "Só cuidado pra não deixar efetivo
demais como arma, é uma função de defesa como última linha caso o jogador não consiga manter distância e atacar com
armas." E a pergunta: qual o dano dos pés? Andar por cima dos insetos parecia mais eficaz que atirar.

**O pisão era forte demais.** Cada pé que descia dava 40 de dano num raio de 1,1 m (`Num.ANDADOR_PISAO_DANO`, o
comentário dizia "o couraçado tem 40"). Com seis patas, uns 7 a 8 pés descem por segundo andando: tudo o que
ficava embaixo morria, até o couraçado. A metralhadora dá 2 por bala (o corredor tem 8: quatro balas).

**O pisão agora:** 4 de dano num raio de 0,9 m. O saltador (4) e o rastejador (3) morrem numa pisada; o corredor
(8) precisa de duas; o resto quase não sente. Passar por cima do bando deixa de limpar o caminho e a sonda leva as
mordidas de quem ficou.

**A descarga (□ / X)**, no lugar da pancada:

- **O gesto:** os pistões cravam (o som da `ancora`), o casco desce 20 cm em 0,12 s e fica tremendo com a corrente
  até 0,45 s, sem andar (`Andador.DESCARGA_*`); depois sobe.
- **O choque** (`Pilotagem._descarregar`, `Num.DESCARGA_*`): 5 m em volta do meio da sonda, 3 de dano (só o
  rastejador morre), e o empurrão fraco do enxame (2,5 m/s): quem anda ali pula, fica tonto 1,2 s (o estado
  `ATORDOADO` do C++, sem mexer nele) e quem estava grudado se solta. Quem voa não sente. Não fere ninho (a pancada
  feria). A recarga é de 12 s (a pancada era 8).
- **O que se vê** (`EfeitosTiro.descarga` e `raio_eletrico`): um raio em zigue-zague desce por cada pata, do
  quadril ao pé, piscando três vezes; as juntas acendem; de cada pé um raio corre rente ao chão até a borda; um
  arco pula do pé mais perto em até dez insetos; o anel azul abre no chão e um clarão azul. O som é o choque do
  drone mais grave, com uma batida baixa; o tranco do controle é o zumbido (`Vibra` "descarga").
- **No HUD:** o anel que abre na mira quando o □ volta ficou azul; o ícone virou um raio. Os textos da pausa e do
  arquivo da Terra dizem "descarga".

**Medido** (bot `--foto-sonda --descarga [--so-pisao]`, deserto, semente 12; fotos em `tools/capturas/descarga/`):

- **A descarga** com 10 corredores, 10 rastejadores e 2 couraçados soltos colados na sonda: 3 mortos (os
  rastejadores), 4 a 6 no choque; os grudados caem na hora (0,6 s depois sobram de 0 a 3 a menos de 3,6 m) e o
  bando volta a colar entre 1,5 e 3 s. A sonda fica cravada 0,32 s depois do choque. Volta em 12 s.
- **O pisão contra a metralhadora**, o mesmo bando denso de 30 corredores e 10 rastejadores, 6 s, uma metralhadora:

| Jeito | Mortos de 40 | Vida que a sonda perdeu |
|---|---|---|
| Passando por cima, o pé de antes (40 em 1,1 m) | 14 a 17 | 9 a 12 |
| Passando por cima, o pé de agora (4 em 0,9 m) | 8 | 25 a 28 |
| Parada atirando, o bando a 9 m | 1 a 3 | 22 a 26 |
| Atirando de longe, o bando a 35 m | 10 | 0 |

A impressão dele estava certa: passar por cima matava mais que atirar e quase não custava vida. Agora atirar de
longe mata mais e não custa nada; passar por cima mata os pequenos e custa três vezes mais vida. Atirar com o bando
já nos pés quase não mata: ele fica abaixo do ângulo da metralhadora (os berços descem até -35°). É para essa hora
que existe a descarga.

**Falta jogar.**

## 226. Retorno da descarga: 8 s, o raio no ícone e o mastro caído

**O que ele pediu** (2026-12-10, depois de jogar a §225 no Mac):

- "Achei muito tempo 12 s pra carregar, deixa em 8."
- Um detalhe no ícone da sonda, embaixo à esquerda, para saber que a energia está pronta para soltar: um ícone
  diferente ou um raio em volta do de hoje.
- Um defeito, no ponto em que ele abriu o medidor: a sonda ficou meio presa passando em cima da "antena caída da
  sonda quebrada". Ele perguntou se vale consertar agora, já que o modelo vai ser refeito.

**A recarga:** `Num.DESCARGA_ESPERA` 12 → 8 s, a mesma da pancada antiga. O resto da §225 fica igual.

**O raio no ícone** (`HudJogo._carga`): um raio azul cheio, de 15 px, no ombro do ícone da sonda, respirando devagar,
quando a descarga está pronta; ele salta junto com o anel azul da mira na hora em que fica pronta. Carregando, só o
contorno apagado do raio. Sem número, sem glifo de botão. Um halo azul atrás dele foi tirado: sobre o chão laranja
do deserto, ele virava um disco cinza. Foto ampliada em `tools/capturas/descarga/icone.png`.

**O mastro caído:**

- **O que era:** o medidor dele marcou (352, -238), rumo 140°, no deserto da semente 600575024. Ali não há destroço de
  sonda: é a nave de quem veio antes (o marco nativo do deserto), a 25 m, com um mastro comprido caído, com um cone na
  ponta. O topo do mastro fica a 1,03 m do chão.
- **Por que prendia:** o casco esbarra por duas esferas de 0,95 m (`Pilotagem._bate`), com o meio a 1,9 m da origem:
  elas desciam até 0,95 m. A barriga de verdade (os tambores do quadril) fica a 1,30 m. Então o mastro, que passa
  livre embaixo do casco no desenho, encostava 8 cm nas esferas. Com a folga de 8 cm do ponto livre (§219), o ponto
  livre não andava mais, e cada passo voltava a sonda para trás. No bot (`--foto-sonda --ponto=352.3,-238.2,140`,
  novo): oito saídas de 3 s, cinco não andaram nada, com 2 a 10 esbarrões cada.
- **O conserto:** o erro é das esferas, não do modelo, e valeria para o modelo novo também. `Pilotagem.CASCO_ALTO`
  1,9 → 2,2: as esferas descem até 1,25 m, 5 cm abaixo da barriga. O que for mais baixo que isso fica entre as patas.
  No mesmo ponto, as oito saídas andaram (as de 90° e 270° só giram, é o comando de lado), com 1 esbarrão no total.
- **Os sólidos seguem sólidos:** `--foto-sonda --solidos` no deserto dele da §219 (semente 660874127): 0 de 17 lugares
  e destroços deixaram a sonda chegar a menos de 1 m do meio, e nenhum quadro solto, como antes. O mais perto foi o
  destroço 2 (1,4 m): a sonda morta tombada é baixa, e o casco passa por cima de parte dela.

**Falta jogar.**

## 227. Os pontos menores: o ícone, a tela de carga e a sonda que se suja

**O que ele pediu** (2026-12-10): descartar o que não estava no commit (o corredor que outra IA refez em
`tools/insetos.py`, de que ele não gostou) e fechar os pontos menores antes: o ícone do jogo, a tela de carga ("um
vídeo pode ficar defasado por mudanças em modelos que podem vir; até a forma atual já está defasada, porque o modelo
da sonda descendo não é o mesmo da base montada") e a sonda que se suja.

**O descarte:** `tools/insetos.py`, `assets/insetos/corredor.glb` e `assets/insetos/esqueletos.json` voltaram ao
commit 38f61d9 (uma cópia do que saiu ficou na lixeira do Mac). A importação da Godot passou sem erro.

### 227.1 O ícone do jogo: folha com três caminhos

Hoje o ícone é a cabeça do robô do Fagulha antigo (Etapa 0), e as builds do PC e do Mac saem sem ícone próprio.
`python3 tools/rascunhos_icone.py` → `tools/capturas/rascunhos_icone/folha.png`. Cada caminho grande e nos tamanhos de
verdade (128, 64, 32 e 16 px), no fundo claro e no escuro:

- **A. O olho da mente:** o drone de frente, grande, no céu quente do planeta (a foto do modelo do jogo). A imagem mais
  forte que o jogo tem; lê bem até 32 px. Refeito por um bot quando o drone mudar.
- **B. A sonda no horizonte:** a silhueta da sonda numa crista, contra o sol, com o drone soltando o leque do escâner.
  Conta a história; em 32 e 16 px vira uma mancha escura.
- **C. O emblema da missão:** um distintivo com o planeta, a sonda em traço (como os ícones do HUD) e a mente em
  órbita. Não depende do modelo e lê bem pequeno; o mais frio dos três.

### 227.2 A tela de carga: folha com três caminhos, sem vídeo

Fotos da descida de hoje (`--foto-orbita`, com a foto nova da cortina, `Cortina.progresso`) em
`tools/capturas/carga_hoje/`. Hoje: a descida dura 12,4 s, mas o que o jogo precisa carregar fica pronto em 1 s; a
cortina (laranja, com texto e barra) cobre a montagem do jogo, que trava a tela (2,6 s no Mac, 3,5 s no PC), e abre
na base pronta. No primeiro quadro do jogo, a câmera nasce dentro da fábrica e a sonda nem aparece (ver 227.4).

`python3 tools/rascunhos_carga.py` → `tools/capturas/rascunhos_carga/folha.png`, a de hoje em cima e três caminhos,
cada um com quatro quadros e a régua dos segundos:

- **A. A chegada de verdade:** a nave da base desce (o mesmo `nave.glb` do jogo); o fogo da entrada, que já cobre a
  tela inteira, vira a cortina e dura o que a montagem durar; o fogo se apaga dentro do jogo, e a chegada que a
  `BaseNave` já tem (descer, abrir as pétalas, baixar a rampa) roda ali, com a sonda saindo do berço. Muda o modelo,
  muda a descida. Custo médio.
- **B. A câmera da mente:** a descida vista pela câmera do drone, com a telemetria (altura, velocidade, calor) por cima
  do chão de verdade; a montagem é a estática do sinal (os trancos parecem interferência); o sinal limpa já no jogo.
  Não mostra modelo nenhum. Custo médio.
- **C. O relatório:** da órbita, um corte para a página do relatório deste planeta (nome, bioma, lugares, as seis
  perguntas da colônia), que a mente escreve enquanto o jogo carrega e monta; uma linha laranja é o andamento. O mais
  curto (uns 5 s) e o que mais conta a história; perde a descida. Custo baixo.

### 227.3 A sonda se suja (P6)

Duas camadas novas nas chapas das máquinas (`chapa.gdshaderinc`, só com `MAQUINA`), de 0 a 1, em cima da poeira
que já existia:

- **O barro** sobe dos pés: uma linha torta pelo ruído, de 0,15 m (pouco) a 1,7 m (tudo; a barriga é 1,3 m), com
  pingos acima da linha e escorridos nos lados. Embaixo molhado (escuro, brilha um pouco), em cima seco, da cor da
  poeira do planeta.
- **A gosma** dos insetos: pingos pequenos, verdes, molhados (brilham), mais nas patas; somem subindo de 0,6 a 2,2 m.

`Andador.sujar(barro, gosma)` passa os dois para as cópias dos materiais da sonda (as mesmas do estrago; agora elas
pegam também as armas instaladas depois). A conta fica na `Pilotagem._sujar`, e as chapas só mudam quando a sujeira
anda 1%:

- **O barro** sobe com o que ela anda: 900 m num bioma comum até chegar à barriga, vezes 2 no alagado, 1,4 na
  floresta, 0,8 no deserto, 0,5 no gelo, e 1,5 a mais correndo (`Num.BARRO_*`).
- **A gosma:** 0,03 por inseto esmagado pelos pés, 0,02 por morto pela descarga e 0,0015 por mordida
  (`Num.GOSMA_*`).
- **A água** (os pés num lago, não no gelo): desce o barro 0,06 e a gosma 0,05 por segundo ("limpa um pouco").
- **O corpo novo** nasce limpo; o save guarda os dois (`barro`, `gosma`).

**O bot:** `--foto-sonda --sujeira` (fotos da sonda limpa, com barro pela metade, com todo o barro, com gosma e com
os dois, de lado e de perto; depois 12 s andando, 12 rastejadores esmagados e 5 s num lago, se houver):

- No deserto da semente 12: 38 m em 12 s deram 0,034 de barro; 11 esmagados deram 0,34 de gosma.
- No alagado da semente 12: 39 m deram 0,086 de barro; na água, com a limpeza da 1ª versão (0,12 e 0,08 por
  segundo), 5 s desceram o barro de 0,80 a 0,20 e a gosma de 0,60 a 0,20. Foi baixada para a metade, para limpar só
  um pouco.

As fotos estão em `tools/capturas/sonda/` (01–11). A 1ª versão do barro escurecia a pata inteira por igual, até 2,4 m;
a da gosma eram manchas grandes até o casco, com cara de camuflagem. As duas foram refeitas.

### 227.4 O berço da sonda volta para a lista

Ele: "eu mudei de ideia, adiciona à lista pra reimaginarmos essa plataforma onde a sonda é construída. O que mais
incomoda é esse prédio atrás dela, que tampa a visão inicial do jogador ao iniciar o jogo. Uma plataforma mais limpa
ou afastada do prédio deve resolver." Na §223 ele tinha tirado esse ponto da lista. No primeiro quadro do jogo
(`tools/capturas/carga_hoje/inicio_9_pouso.png`), a câmera nasce atrás da sonda, dentro da fábrica: o teto tampa o
terço de baixo da tela, a viga do pórtico cruza o meio e a sonda não aparece. O ponto está anotado em PLANO-SONDA §7
e VISUAL-BASE §11 e vai pela folha 2D com três caminhos. Ele toca o caminho A da tela de carga, que termina nesse
berço.

**Falta:** ele escolher o ícone e a tela de carga, e jogar a sujeira.

## 228. O ícone C e a tela de carga C

**A escolha dele** (2026-12-10, das folhas da §227): "ícone c, carga c".

### 228.1 O ícone: o emblema da missão

`python3 tools/icone_jogo.py` grava o emblema (o mesmo desenho da folha) em dois SVG e os passa para PNG pela própria
Godot (`tools/svg_png.gd`, `Image.load_svg_from_string`; o Mac não tem conversor de SVG instalado e não precisa):

- `assets/ui/icone.svg` e `icone.png` (512 px): o ícone do projeto (`application/config/icon`, que já apontava para o
  `icone.png`): a janela no Linux e no Windows. O quadrado de cantos redondos ocupa tudo.
- `assets/ui/icone_mac.svg` e `icone_mac.png` (1024 px): o do Mac, com a margem que o Dock espera (o desenho em 824
  de 1024), ligado na predefinição de exportação do macOS (`application/icon`; antes vazia).

O ícone antigo (a cabeça do robô da Etapa 0) foi trocado. A build com o ícone novo fica para a próxima ida ao PC e
ao Mac.

### 228.2 A tela de carga: a página do relatório

**O que saiu:** a descida (`Descida`: o módulo se soltando, o fogo da entrada, as nuvens, os retrofoguetes, 12,4 s)
e a cortina da poeira com a barra (`Cortina`). Também o letreiro "NOVO DESTINO" do salto no menu da órbita: a página
já mostra o planeta. O `chao_descida.gdshader` fica (a paisagem ao longe, `Longe`, usa).

**O que entrou:**

- **A carga** (`scripts/inicio/carga.gd`, `Carga`): é a da descida, sem o filme. Os scripts são compilados um por
  quadro; os modelos dos insetos e o relevo do Terrain3D carregam em threads; as plantas e as pedras do lugar são
  sorteadas aos poucos, para o jogo reaproveitar. Depois o jogo monta em etapas, parado, como antes (doc §87).
- **A página** (`scripts/inicio/pagina_carga.gd`, `PaginaCarga`): da órbita, o menu some e a página cobre a tela em
  0,35 s. A mente escreve, com um cursor ciano piscando:
  - "RELATÓRIO N · PARA A COLÔNIA" (N é a partida no arquivo da Terra);
  - o nome do planeta;
  - o bioma.
  Embaixo, as seis perguntas da colônia aparecem uma de cada vez, com o andamento, nos mesmos ícones da ficha da
  pausa. A difícil do bioma tem o nome em laranja. Montado o jogo, a mente escreve " · 13 lugares · 5 ninhos". No
  Continuar, as perguntas já respondidas acendem em ciano. A linha laranja embaixo do nome é o andamento: a metade é
  a carga, a outra metade a montagem. O olho da mente fica no canto da página, respirando enquanto escreve. Com tudo
  escrito, a página fica 1,1 s e esmaece em 0,8 s direto no jogo. Não há botão nenhum.
- **A pena:** a mente escreve só o que já existe, na ordem. Na 1ª versão, com a tela travada na montagem, o
  " · lugares" entrava no meio do "floresta", e as perguntas apareciam antes de o nome terminar.

**O relevo esperava parado:** na descida, a thread do relevo (`TerrenoTeste.preparar`) tinha os 12 s do filme. Sem
o filme, a montagem começava com 1 s e a etapa do chão esperava a thread parada: 4,9 s de tela presa (`TERRENO`
agora mostra a espera, o cálculo e o Terrain3D em separado). Agora a carga espera o relevo antes de montar
(`TerrenoTeste.preparado()`), com a página andando, e a linha laranja segue a thread (`TerrenoTeste.feito`). A thread
passou para a prioridade normal: a descida precisava da linha principal livre, e a página não precisa.

**Os tempos no Mac** (`--foto-orbita`, jogo novo):

| | antes (descida + cortina) | agora (página) |
|---|---|---|
| até o jogo montar | 12,4 s de descida + 2,6 s de cortina | 5,8–6,2 s de carga (a página andando) + 2,7 s de montagem |
| tela presa | a montagem (2,6 s, debaixo da cortina) | a montagem (2,7 s, nas etapas; a página para entre elas) |
| total até jogar (com os esmaeceres) | ~17 s | ~11 s |

Na 1ª versão, com a montagem esperando a thread, levava 8,5 s, com 5 s de tela presa. O que segura a página é o
relevo, calculado em GDScript. Calculá-lo no C++ do enxame é o caminho para encurtar a carga; fica anotado, não
feito nem medido.

**As fotos:** `--foto-orbita` agora fotografa `inicio_1_orbita`, `inicio_2_pagina` (1 s), `inicio_3_montando`,
`inicio_4_pronta` e `inicio_5_jogo` (2,5 s depois do esmaecer), em `tools/capturas/`. O primeiro quadro do jogo
continua dentro da fábrica: é o berço da sonda, que voltou para a lista (§227.4).

**Falta jogar** (o jogo novo e o Continuar).

## 229. A órbita do menu com a nave da base: folha com três caminhos

**O que ele pediu** (2026-12-10, depois de jogar a §228: "joguei, ficou bom"): "o modelo do módulo que desce e vira base
está ótimo hoje, então vale levar esse modelo pra tela inicial, que ainda usa um modelo diferente na órbita do
planeta. Vale refazer o conjunto todo da sonda na órbita e o módulo que pousa (usando o modelo que já temos na base,
mas fechado pronto pra descer)." E, no meio do trabalho: "remove a sombra da sonda em órbita no planeta; não parece
plausível um item pequeno assim fazer uma sombra tão grande num planeta."

**A sombra:** era a mancha em forma de nave embaixo, à direita, no planeta do menu. Saiu: na órbita, nenhuma peça da
nave projeta sombra (`Inicio._montar_nave`). Vale também para o conjunto novo.

**A nave fechada:** a pose fechada da chegada (as pétalas dobradas a 99,5°, o mastro recolhido 8,4 m, a rampa erguida a
124,4°) era de variáveis da `BaseNave`. Agora são constantes, e `BaseNave.fechar(no)` fecha qualquer cópia do
`nave.glb`. A órbita vai usar essa função. Fechada, a nave tem 17,2 × 15,2 m e 20,9 m de altura: uma torre com as quatro
pétalas dobradas sobre o corpo hexagonal, com as pernas de pouso.

**Os bots novos:**

- `--foto-sonda --nave-fechada`: a nave sozinha, num mundo à parte com o fundo transparente, de cinco lados (lado,
  três quartos, de baixo, de cima, costas), em `tools/capturas/nave_fechada/`.
- `--foto-orbita --sem-nave`: o fundo da órbita sem a nave, com e sem o menu (`tools/capturas/inicio_0_*.png`).

**A folha:** `python3 tools/rascunhos_orbita.py` → `tools/capturas/rascunhos_orbita/folha.png`. A de hoje em cima e
três caminhos, cada um no menu e numa planta em escala. A nave é a do jogo renderizada; o que a segura é desenho:

- **A. A nave sozinha:** a nave quase sozinha na tela, com um anel de empuxo entre as pernas (12 m, quatro motores
  pequenos, duas asas de painel de 11 m). A mais simples, e a que mais diz "esta é a base". Quando o jogo começa, o
  anel acende. Modelo novo: o anel (pequeno).
- **B. O rebocador:** o jeito da de hoje, com a nave no lugar do módulo antigo. Uma treliça de 46 m com dois tanques
  dourados, o motor grande e duas asas de 27 m; a nave fica deitada, presa pela coroa das pétalas na ponta. Quando o
  jogo começa, as garras soltam. Modelo novo: o rebocador (médio).
- **C. A nave-mãe:** a nave pendurada num braço embaixo do casco de uma nave maior, que sai da tela, com mais berços em
  fila, uns com naves iguais e outros vazios. O arquivo da Terra pode contar os vazios: as sondas que já desceram.
  Conta que a missão vai a muitos planetas. Quando o jogo começa, o braço solta a nave. Modelo novo: um pedaço do
  casco com os berços e o braço (o mais caro).

O que for escolhido nasce no kit Blender (`tools/kit_blender.py`, docs/PADRAO-MODELOS.md). Quando o jogo começa, o
momento (o anel, as garras, o braço) cabe nos 0,35 s antes de a página cobrir, ou pede uns segundos a mais.

**A decisão dele:** nenhum. "Ficou ruim: a base detalhada ficou boa em solo, mas a versão fechada dela em órbita
ficou ruim. Eu gosto da versão atual, o foguete e os painéis solares estão bons; só a sonda na ponta é muito
diferente da em solo, que ficou destoante, mas acho que está bom como está." A órbita fica como está, com o módulo
antigo. Fica só a sombra desligada. `BaseNave.fechar`, os dois bots e a folha ficam como registro.

## 230. O berço da sonda: folha com três caminhos

**O que ele pediu** (2026-12-10): "vamos à reimaginação da plataforma onde o robô é construído". O item estava na lista
desde a §227.4: "o que mais incomoda é esse prédio atrás dela, que tampa a visão inicial do jogador ao iniciar o jogo.
Uma plataforma mais limpa ou afastada do prédio deve resolver."

**Hoje:** o berço faz parte do modelo da fábrica (`tools/base_blender.py`, o nó `Berco`). Fica 9,4 m na frente do meio
dela, na saída do túnel, com o portal, o arco da treliça e os dois braços impressores. A sonda nasce virada para fora.
A câmera do começo (`CameraSonda`) fica 8 m atrás e 6 m acima dela: em cima do túnel da fábrica. Daí a viga laranja do
portal esconde a sonda, e a primeira imagem do jogo é a viga com o arco atrás (a foto do começo de verdade, no
`--foto-orbita`, `inicio_5_jogo.png`, é igual).

**Uma restrição medida:** a sonda só pisa no relevo do planeta (`Andador._chao` lê `TerrenoTeste.altura_rapida`), não
em prédios. Um deck alto, de onde ela desceria por uma rampa, pediria pés que pisam em colisão. Por isso nenhum dos
três caminhos sobe a sonda; todos a tiram de perto do prédio.

**O bot novo:** `--foto-sonda --berco` (de preferência com `--bioma=deserto --semente=12`). Tira a vista do começo pela
câmera do jogo e uma vista de fora. Faz isso para o berço de hoje e para cada caminho, com uma plataforma de maquete
(discos e caixas, cinza e laranja), em `tools/capturas/berco/`, mais a planta de cima.

**A folha:** `python3 tools/rascunhos_berco.py` → `tools/capturas/rascunhos_berco/folha.png`. Cada caminho tem a vista
do começo, a vista de fora e um corte de lado em escala, com a câmera e o que ela vê:

- **A. O pátio aberto:** o berço sai do prédio. Uma plataforma redonda e solta, 14 m mais longe, sem nada por cima. Os
  drones levam as peças da fábrica até ela, e os braços de montagem deitam no chão quando a sonda fica pronta. No
  começo, só a sonda e o planeta. Custo pequeno: o berço sai do modelo da fábrica, vira uma plataforma solta no kit
  Blender, e a vaga, a trilha e o caminho dos drones de solda mudam de ponto.
- **B. O casulo que abre:** uma cápsula de quatro pétalas, como as da nave, 14 m mais longe. A sonda é montada lá
  dentro; no começo as pétalas abrem e deitam, e a da frente vira a rampa. É o gesto da nave que se abre ao pousar.
  Volta a fechar para um corpo novo. Custo médio: a cápsula e a abertura (uns 2 s).
- **C. O berço que gira:** 10 m mais longe, com a sonda montada virada para a base. A primeira imagem é a base inteira
  com a sonda na frente; o disco gira meia volta (uns 3 s), com a câmera junto, e a sonda fica de frente para o
  planeta. Custo médio: o disco, os braços e o giro com a câmera; o controle vem depois do giro, ou o giro termina se
  o jogador mexer.

**A escolha dele:** nenhum dos três como desenhado; ver a §231.

## 231. O berço mais à frente, sem o arco, e a fábrica longe da pétala da nave

**O que ele disse** (2026-12-10): "eu notei aqui no jogo que já temos uma opção legal: esse pátio A que sugeriu já é
onde o robô aparece no jogo, então já temos isso. Desloca ele mais pra frente, mantendo o design e os braços mecânicos
que tem em volta dele, mas remove essas vigas e pilar de metal. Outra coisa: move esse prédio que hoje é onde o pátio
da sonda está mais pro lado, um pouco mais longe da base, porque um dos painéis solares está atravessando parte desse
prédio."

**O berço** (`tools/base_blender.py`, `build_fabrica`; `assets/base/fabrica.glb`):

- Fica 8 m mais à frente da saída do túnel (`AVANCO_BERCO`), a 17,4 m do meio da fábrica, em vez de 9,4 m. Com isso,
  a câmera do começo (8 m atrás e 6 m acima da sonda) fica 3 m na frente do portal, e não mais em cima do túnel.
- Mantém o desenho: a plataforma octogonal, o anel, a grade de luz, os apoios das patas e os dois braços impressores.
- Saíram o arco (os dois pilares, a treliça laranja e o cabeçote pendurado no meio).
- Do portal até o berço há uma passarela rente ao chão, com as duas faixas de luz. Não tem nada de pé, para não tampar
  a câmera.
- A luz da porta (`Luz_Porta`) foi junto, para cima do berço.

O jogo lê o berço pelo nó `Vaga` (`BaseNave.vaga()`), então a sonda, o corpo em obra, os drones de solda, o chão
pisado e a trilha foram juntos sem mexer no código.

**A fábrica:** a nave está girada meia volta no mundo, e a pétala virada para a fábrica vai até 13,8 m do meio da nave,
a uns 10 m de altura. Com a fábrica em x = −18, o silo dela (centro a 13,1 m, 1,75 m de raio, topo a 10,3 m)
atravessava a pétala. A fábrica foi para x = −24 (`BaseNave.ONDE`): o silo fica 2,5 m livre da ponta da pétala.
Ganhou uma placa a mais do piso hexagonal no caminho da nave até ela. O berço fica a 32 m do meio da base, dentro da
clareira plana de 45 m (`TerrenoTeste.BASE_RAIO`).

**Ferramentas:**

- `base_blender.py` aceita os nomes depois de `--` e exporta só esses:
  `Blender --background --python tools/base_blender.py -- fabrica`.
- O bot `--foto-sonda --berco` tira a vista do começo, o berço de fora, a pétala e a fábrica pela frente e por trás
  (`fabrica_e_nave*.png`) e a planta.
- As maquetes da folha da §230 só aparecem com `--maquetes`.

**Falta:** ele jogar.

## 232. Mais dois braços no berço, e o corpo novo pela câmera do jogo

**O que ele pediu** (2026-12-10): "adiciona mais 2 braços torre na plataforma, na parte de trás do robô." O berço tem
agora quatro braços impressores com o mesmo desenho (`build_fabrica`, ângulos ±116° e ±60°; o 0 aponta para a
fábrica). Os dois de antes ficam na frente, dos lados; os dois novos, atrás da sonda. Na vista do começo, os de trás
emolduram a sonda nos cantos de baixo, sem tampar nada (`tools/capturas/berco/hoje.png`).

**A pergunta dele:** "quando a sonda quebra e o drone volta, como é construído outro corpo visualmente enquanto o
jogador assiste?" Para responder com o que se vê, o bot novo `--foto-sonda --corpo-novo` quebra a sonda 40 m na
frente do berço. Ele fotografa pela câmera do jogo, sem mexer nela e no tempo de verdade, em `tools/capturas/corpo_novo/`.

**O que acontece hoje** (`ModoSonda`, estados `PARA_BASE` e `NA_BASE`; `BaseNave._aplicar_corpo_obra` e
`_aplicar_drones`):

1. O corpo quebra: aparece o aviso "corpo destruído · o drone volta à base". O drone sobe e voa a 15 m/s
   (`VOO_BASE`) até 7 m acima do berço; nesse voo, só os insetos que voam o alcançam. De 40 m, chega em 1,9 s.
2. O drone paira ali por 20 s (`CORPO_TEMPO`). No berço aparece uma cópia da sonda sem as armas, os foguetes e o
   drone, e ela é "impressa" de baixo para cima. O shader corta tudo acima de uma altura que sobe de 0,15 m a 2,75 m
   em 18 s, e a beira do corte brilha laranja, como solda. Os drones da base giram em volta, com o bico na altura
   da beira.
3. Aos 20 s, a cópia some e o corpo de verdade aparece no lugar, de uma vez, com as armas e as melhorias compradas.
   A câmera corta para trás dele, e o drone desce e entra no peito pela frente.

**O que o jogador vê:** a câmera segue o drone 7 m acima do berço com o ângulo que o jogador tinha. Nada a vira para
a obra. Com o ângulo de sempre, quase reto, ela fica a uns 11 m de altura, e o berço, logo abaixo, cai fora do
quadro. Nos 20 s, o jogador vê o horizonte, a carcaça ao longe, o drone e só as pontas dos braços do berço, a menos
que olhe para baixo. Olhando para baixo (`*_baixo.png`), vê a impressão de cima, pequena: a beira laranja e os
drones girando. Os braços do berço ficam parados, e as armas aparecem de repente no fim.

(No primeiro filme a câmera virou sozinha no meio: era o mouse em cima da janela do teste, porque o jogo captura o
mouse. O bot agora trava a sensibilidade, `CameraSonda.fator_sens = 0`.)

Grade: `tools/capturas/corpo_novo/grade.png`.

## 233. O berço sem braços; a câmera livre em volta do drone

**O que ele disse** (2026-12-10): "o corpo é montado pelos drones, então os braços torre não fazem sentido em volta
do pátio; pode remover. Deixa a câmera livre em volta do drone: o jogador pode olhar onde quiser, só não pode
controlar ele."

**O berço:** os quatro braços saíram (`build_fabrica`). Fica a plataforma octogonal com o anel, a grade de luz, os
apoios das patas, a faixa de aviso e a passarela até o portal. Quem monta o corpo novo são os drones da base, que
soldam em volta.

**A câmera:** já é assim, sem mudar nada. Sem corpo, a câmera segue o drone e gira com o mouse e o analógico
(`CameraSonda`), sem nada que a vire sozinha. O drone voa sozinho até a base e não aceita ordem: o △ não faz nada
nesses estados, e o menu responde "sem corpo: espere o corpo novo" (`ModoSonda._pode_menu`).


## 234. A nave de quem veio antes: três quedas da nave da base (folha 2D)

**O que ele disse** (2026-12-10): "vamos seguir pra melhoria dos modelos dos itens pesquisaveis, começando pelo
modulo caido que precisa ser igual ao modulo que temos na base hoje, mas danificado ou parcialmente destruido por uma
queda". E, vendo as primeiras maquetes: "dobra as pernas do modulo de pouso, pra ficar claro que algo deu errado e ele
nao conseguiu seguir com pouso planejado. A folha A e C estão ruins, nao tem como o modulo ficar apoiado nos paines
solares (sao frageis demais) e o peso faria o corpo do mudulo cair e encostar completamente no solo".

**Hoje:** o marco "nave de quem veio antes" (`Mundo.MARCOS`, em todos os biomas) é um casco de seis lados montado com
as peças da folha 2D (`rascunhos_biomas.nave_antiga`, exportado por `tools/lugares_glb.py`), tombado, com o enfeite do
bioma e a sonda morta no pé. Fotos novas dos quatro biomas: `--foto-sonda --lugares --tipo=nave` (o filtro
`--tipo=` é novo; o bot fecha depois do tipo pedido).

**As pernas dobradas no Blender:** `build_nave(pernas)` em `tools/base_blender.py` aceita seis poses (o joelho e o
pé em raio e altura, a torção, `quebra` para a perna partida no joelho). `_poses_caida(c)` tem as dos três caminhos,
exportadas só pelo nome (`-- nave_caida_a nave_caida_b nave_caida_c`) para `tools/capturas/nave_caida_folha/`,
fora do jogo. A nave da base não muda. Na B, os pés ficam num chão inclinado (`CAIDA_PLANO`, 12°) que fica plano
quando a nave é posta torta.

**As maquetes:** `--foto-sonda --nave-caida [--caminho=abc]` lê o glb de cada caminho, gasta os materiais (ferrugem
0,45, estrago 0,5, luzes apagadas), põe a nave torta com o casco no chão e as pétalas, a rampa e o mastro soltos como
cópias no chão. A vitrine é o chão plano a 90–200 m da base sem pedras em volta (a flora sólida, camada 2, por
`intersect_shape`). Nenhuma pétala escora a nave: na A só a de cima fica presa (aponta para o céu); na B as presas
estão no alto, longe do chão; na C as quatro saíram.

**A folha** (`tools/rascunhos_nave_caida.py` → `tools/capturas/rascunhos_nave_caida/folha.png`): a de hoje e a da
base; depois os três caminhos, cada um com duas fotos do jogo, um corte de lado em escala (como caiu, o rastro ou a
cratera, as peças pelo chão, a sonda para a escala), o que o modelo ganha, como fica em cada bioma e o custo.

- **A. De lado:** entrou baixa, raspou e escorregou uns 30 m até deitar. As pernas de baixo amassadas sob o casco,
  as de cima tortas no ar; três pétalas arrancadas pelo rastro, o mastro partido no começo dele.
- **B. Sentada e torta:** desceu rápido demais; as pernas cederam abertas, uma partida, e a barriga cavou de um lado
  (12°). Ainda tentou abrir as pétalas; o mastro torto, a rampa caída. A mais parecida com a base.
- **C. De cabeça para baixo:** capotou e bateu de topo; o topo enterrado, as pernas para o ar dobradas por cima da
  barriga, as quatro pétalas e o mastro espalhados.

Os amassados, as chapas arrancadas, o rastro e a cratera ainda não estão no modelo: ficam para depois da escolha,
no kit Blender. O enfeite de cada bioma e a sonda morta no pé seguem como estão.

## 235. As três quedas no jogo, sorteadas pelo planeta

**O que ele disse** (2026-12-10), vendo a folha da §234: "seria possivel usar as 3 de forma randomica? pra nao ficar
repetitivo mudar de planeta e ver o modulo caido exatamente igual".

**O sorteio:** a semente do planeta escolhe a queda (`LugaresVisual.queda_de`, `posmod(semente * 613 + 17, 3)`; o
`Planeta` põe em `LugaresVisual.queda` antes de montar os lugares). A mesma semente dá sempre a mesma queda, e o save
guarda a semente, então a nave não muda ao voltar ao jogo. O mesmo sorteio está em `tools/nave_caida.sorteio`.

**As poses num lugar só:** `tools/nave_caida.py` (só números e contas, sem o Blender) tem as três quedas: as pernas,
o giro e quanto o casco afunda, as pétalas, a rampa e o mastro presos ou soltos, as peças no chão, as chapas
arrancadas, os amassados, o rastro (a) e a cratera (b, c). `ponto(q, p, bioma)` leva um ponto da nave de pé até o
lugar; o Blender e a folha dos biomas usam a mesma conta, e as duas metades se encontram no jogo.

**O modelo** (`tools/base_blender.py`, `build_nave_caida`): a nave da base com as pernas da queda, as chapas
arrancadas (`build_nave(arrancar=...)`: o miolo à mostra, um pedaço torto no alto, os tubos rompidos), o casco
amassado para dentro nos pontos do choque, as luzes trocadas por escuro, o mastro partido em dois na queda a e na c, e
as peças soltas deitadas no chão. Já vem posta no lugar: `assets/lugares/nave_caida_<q>.glb`, a mesma nos quatro
biomas, uns 6.400 polígonos. A nave da base não muda.

**O enfeite de cada bioma** (`tools/rascunhos_biomas.py`, `nave_queda` + `d_nave`/`g_nave`/`f_nave`/`a_nave`, uma
por queda: `assets/lugares/<bioma>/nave_<q>.glb`): o rastro de 30 m com as bordas levantadas e a terra empurrada na
frente (a), ou a cratera com a borda (b, c); os caquinhos pelo caminho; e, nos pontos do casco rentes ao chão, a areia
amontoada (deserto), a neve e os pingentes nas pernas no ar (gelo), os cipós nas pernas, o musgo e uma árvore crescida
na nave (floresta: na barriga virada da c, no rastro da a), a água com marolas onde o casco sai dela (alagado). O casco
afunda mais no bioma (`nave_caida.AFUNDA_BIOMA`: deserto 0,6 m, gelo 0,3, floresta 0, alagado 1,6), pelas medidas do
lugar (`afunda`). A nave antiga de seis lados saiu (`<bioma>/nave.glb`).

**No jogo** (`LugaresVisual._nave_caida`): o enfeite e o modelo da queda, com os materiais das máquinas gastos
(ferrugem 0,45, estrago 0,5, sujeira 2, barro na floresta e no alagado; cópias guardadas, a base não muda). Ao
deitar o lugar no relevo, cada peça da nave fica inteira e assenta pelo pivô dela (`deitar`); o corpo sólido é a
malha exata, como nos outros lugares.

**O bot:** `--foto-sonda --lugares --tipo=nave` fotografa as três quedas (`--queda=a` só uma), de dia, de cima e de
noite. As maquetes da §234 (`--nave-caida`) saíram.

**As fotos** (`tools/capturas/nave_caida_jogo/`, semente 12): as três quedas nos quatro biomas, de lado e de cima. Ajustes
depois da primeira rodada: a areia amontoada do deserto mais escura e mais baixa (as dunas soltas em volta saíram, viravam
bolotas), o rastro da queda a mais largo, menos neve e lajes no gelo, as árvores da floresta mais longe da nave.

**O custo:** o lugar todo fica entre 54 e 61 mil triângulos (antes 40 a 48 mil): a sonda morta segue sendo a maior parte
(35 a 41 mil), e a nave caída soma uns 12 mil. Fica para o refazer dos modelos, com os 60 fps no PC (§223).

## 236. Os marcos dos biomas refeitos em Blender (o kit orgânico)

**O que ele disse** (2026-12-10): "segue pros marcos do bioma pra refazer usando a ferramenta (se der) que adicionou
cedo da mudança da base nova". A ferramenta é o kit do Blender da §222. Deu, mas não do jeito da base: o kit é
hard-surface (chanfro, painel, chapa), e os marcos são osso, pedra, barro, gelo e areia.

**O kit orgânico** (`tools/kit_organico.py`, o par do `kit_blender`; `docs/PADRAO-MODELOS.md` §6):
- **as formas:**
  - `tubo`: o tubo por uma curva, com o raio de cada ponto, a seção achatada e o bico (osso, costela, chifre, garra,
    cipó);
  - `aneis`: o loft com ruído (o crânio, a torre de barro, o monólito);
  - `bolha`: a pedra, o torrão;
  - `monte`: a areia e a neve que o vento empurrou, chegando ao chão sem degrau;
  - `lamina`: o caco de gelo, a folha;
  - `laje`: a placa quebrada.
- **a cor nos vértices:** a cor vai no atributo "Col" (a cor da folha do bioma, com a aspereza no alfa), no
  material `pecas`, como no resto dos lugares. O que acende de noite vai em `noite_<cor>`: os sinais dos monólitos
  e as tocas da colmeia. O kit agora grava a cor dos vértices (`exportar_modelo(cores=True)`) e o brilho exato
  (`EMISSAO`).
- **a sombra de contato** (`sombrear`): cada vértice escurece pela parte do céu que outra peça ou o chão tapa. É o
  que dá fundo às órbitas, às tocas e às juntas, e separa a peça do chão.

**Os quatro marcos** (`tools/marcos_blender.py`), na forma da folha aprovada (§189), nos mesmos lugares e
tamanhos:
- **Deserto, a ossada colossal:**
  - a coluna em vértebras (o corpo, o espinho deitado para a cauda e as asas), menores para a cauda, que afunda
    na areia;
  - as costelas da folha achatadas, com a cabeça no alto; as quebradas com a ponta rachada e o pedaço de baixo
    caído;
  - quatro vértebras do pescoço soltas na areia;
  - o crânio de 11 m caído de lado, com a crista, as arcadas, as órbitas e as narinas furadas de verdade (o fundo
    escuro lá dentro), os dentes, as presas, os chifres com os anéis e o queixo solto;
  - as dunas da folha e os montes no pé das costelas, na cor do chão subindo para a da crista.
- **Alagado, os monólitos:**
  - as nove lâminas da folha (a mesma altura e inclinação, 3,5 m afundadas), com a quina gasta, o topo lascado, os
    escorridos, o líquen em cima e o limo e o escuro molhado perto da água;
  - a gola de lama no pé de cada uma;
  - os sinais entalhados na face de dentro, que acendem de noite;
  - as 28 pedras de passar e a pedra do meio, com os sinais.
- **Floresta, a colmeia:**
  - a torre de 26 m em camadas de barro, cada uma com o beiral e o musgo em cima;
  - as sete tocas fundas com a beira torta (em brasa de noite);
  - as cinco trepadeiras em espiral com as folhas;
  - as três torres pequenas;
  - a boca no pé, o ponto de leitura: um monte com a entrada funda;
  - os torrões espalhados.
- **Gelo, a garra:**
  - a pata de quitina que furou o lago, com as juntas, os espinhos nas costas, a unha virada para baixo e o
    segundo dedo, quase sem geada;
  - as placas de gelo levantadas em volta do furo e os cacos;
  - na beira, os montes de neve e os grupos de lâminas de gelo.
  - O bicho sob o lago continua pintado no chão.

**No jogo:**
- **O arquivo:** cada marco vai em `assets/lugares/<bioma>/marco.glb`.
- **O enfeite fica no arquivo do lugar:** o `<bioma>/<tipo>.glb` (do `lugares_glb.py`, com
  `rascunhos_biomas.MARCO_3D`) traz só o chão pintado e o enfeite comum do bioma: as árvores, os fungos, os juncos,
  a água. A folha 2D continua desenhando o marco antigo.
- **A junção:** `LugaresVisual._marco_3d` junta os dois arquivos. O marco deita no relevo e ganha o corpo sólido
  como o resto do lugar.

**O bot:** nos marcos, o `--foto-sonda --lugares` tira também a vista de perto do ponto de leitura (`_perto`).

**As fotos** (`tools/capturas/marcos_blender/`, semente 12: de dia, de perto e de noite). Ajustes pelas vistas de
perto:
- as órbitas do crânio eram bolas escuras por fora e pareciam óculos; viraram furos;
- a garra ficou fosca e quase sem geada;
- a beira das tocas ficou torta e com o pé chato (era um anel perfeito, como uma escotilha).

Por causa da luz forte do gelo, a garra fica num cinza-azulado e não na quitina escura da folha, mas aparece bem
contra a neve.

**O custo** (o lugar todo, marco e arquivo do lugar juntos), antes e depois:

| Marco | Antes | Agora |
|---|---|---|
| deserto, a ossada | 5,2 mil | 14,2 mil (o marco 11,9 mil) |
| gelo, a garra | 14,1 mil | 14,7 mil (o marco 3,0 mil; o resto é o chão pintado do lago) |
| floresta, a colmeia | 12,5 mil | 15,0 mil (o marco 7,0 mil) |
| alagado, os monólitos | 7,5 mil | 12,8 mil (o marco 6,8 mil) |

Todos dentro dos 15 mil, com os níveis de LOD da importação, e uma ou duas superfícies por marco.

## §237 O piloto da qualidade: a ossada em alta (2026-12-10)

Ele viu o antes e o depois da ossada e da colmeia (§236) e disse: "melhorou, mas menos do que eu esperava […] eram
modelos temporários, eu esperava uma melhoria maior na qualidade". O que segurava a qualidade:
- a forma da folha antiga (§189), tratada como final;
- as regras técnicas (só a cor nos vértices, sem textura, 15 mil triângulos);
- a falta de uma referência do nível que ele quer.

Ele topou um piloto só na ossada, "livre das regras técnicas", sem se prender à folha e com texturas grátis de licença
livre.

**As texturas.** Do Poly Haven, licença CC0 (domínio público, sem trava nenhuma), em `tools/texturas/` (fora do Godot,
com `.gdignore`), com o `LICENCA.txt`:
- duas pedras secas, `rock_boulder_dry` e `rock_boulder_cracked`, que fazem o osso velho e rachado;
- duas areias, `gravelly_sand` e `aerial_sand`.

Cada uma vem com a cor, o relevo, a aspereza e a altura, em 1k. O Blender tinge a cor pela paleta do deserto do jogo
(`rascunhos_biomas.D`): divide a textura pela média dela e multiplica pela cor. Assim fica o desenho da foto com a cor
do jogo.

**A ossada em alta** (`tools/ossada_alta.py`, pelo kit orgânico):
- vértebras com o corpo cinturado, o arco, o espinho achatado deitado para a cauda, as asas e as juntas;
- costelas achatadas que deitam para trás, com a cabeça e o tubérculo;
- omoplatas e patas com as juntas grossas e as garras;
- o crânio de 12 m com a crista, as órbitas, as janelas de trás e as narinas furadas de verdade, os dentes, as presas,
  os chifres de carneiro com anéis e o queixo solto.

No Blender, cada peça ganha a subdivisão e o relevo grande do ruído. O material do osso junta as duas pedras por uma
máscara grande, as manchas do osso queimado e encardido, a areia que sobe do chão e assenta em cima, o escuro das
juntas e o relevo fino das duas alturas.

**A folha** (`tools/capturas/ossada_folha/folha.png`) tem três caminhos de composição:
- **A, o arco:** de bruços, a coluna em arco alto, as patas esticadas e o crânio virado entre elas;
- **B, tombado de lado:** as costelas de cima subindo como dedos, uma pata no ar, um chifre quebrado e caído;
- **C, o crânio:** o crânio enorme (×1,7) meio enterrado, de boca aberta como uma caverna, e o resto saindo da areia
  em arcos.

Cada caminho tem três vistas (de cima, de lado e no ponto de leitura com a RECON-02 para a escala), renderizadas no
Cycles pela GPU do Mac, cerca de 30 s cada caminho. O jogo desenha em tempo real, então lá vai ficar um pouco abaixo
do Cycles; o que leva a qualidade para o jogo é o passo seguinte. Para o caminho que ele escolher:
- a ossada leve, de até uns 40 mil triângulos, com LOD;
- os mapas assados da alta (cor, relevo e oclusão) numa textura dela, com o material próprio no `_vestir_bioma`.

## §238 A ossada A no jogo (2026-12-10)

Ele viu a folha do §237: "aaaaaaaagora sim, fiquei impressionado. sua limitação artística anterior foi culpa minha
te travando. a idei das texturas foi muito boa […] vamos na opção A da ossada". O padrão novo ficou em
PADRAO-MODELOS §7.

**O modelo** (`tools/ossada_alta.py -- jogo` → `assets/lugares/deserto/marco.glb`):
- `Osso_alto`: o arco com a subdivisão e o relevo do Blender, desbastado de 256 mil para 102 mil triângulos, no
  material `alto_osso`, com as máscaras nos vértices (as duas pedras, as manchas, a oclusão por 16 raios e a areia);
- `Escuro`: o fundo das órbitas;
- `Colisao`: o corpo sólido, com 14 mil triângulos, que não se desenha.

Os montes de areia da folha ficaram fora do jogo. Com a cor deles diferente da do chão do planeta, cada um aparecia
como um disco com borda.

**O shader** (`scripts/jogo/marco_alto.gdshader`):
- as texturas projetadas pelos três eixos no espaço do modelo, sem UV;
- o relevo de cada eixo juntado pela normal (o "whiteout") e passado para a vista;
- o tingimento pela média, igual ao do Blender, com a areia na cor do chão do planeta (`Acabamento.poeira`, clareada
  10%).

O `LugaresVisual` reconhece os materiais da tabela `ALTO`, põe a `Colisao` sem desenho (camadas 0, sem sombra) e o
`solido` pula as malhas `*_alto`. O bot de triângulos também pula o que não se desenha.

**O lugar:**
- a leitura foi para a frente do focinho, no ponto (6, 23) da folha;
- a área foi para 30 m e o tamanho do marco para 24 m;
- a mancha grande do chão da folha antiga não casava com o bicho novo (a borda dela aparecia clara do lado das
  costelas), então o chão do lugar ficou só com a marca mínima que o `deitar` usa para reconhecer o modelo.

A foto de perto do bot agora mira entre a leitura e o meio do marco, e não só o chão do lado.

**O custo** no Mac (`--custo-lugares`, deserto, semente 12):
- com a ossada à vista, o quadro vai de 5,0 para 6,3 ms;
- deitar os 13 lugares leva 234 ms e os corpos sólidos 109 ms, na carga;
- o LOD tem 10 níveis.

**As fotos** estão em `tools/capturas/ossada_folha/` (`jogo_*.png` e `jogo_antes_depois.png`: a primeira, a do §236
e a de agora, de dia e de noite). Falta ele jogar, e também levar os outros três marcos para o mesmo padrão: a
colmeia, os monólitos e a garra.

## §239 A colmeia, os monólitos e a garra em alta: as folhas (2026-12-10)

Depois do commit da ossada (5624aaf, sem push), ele disse "segue": levar os outros três marcos ao padrão da ossada.
Cada um ganhou uma folha de três caminhos no Cycles, com texturas de foto CC0, a sonda para a escala e três vistas
(de cima, de lado e no ponto de leitura). Nenhuma é presa à forma da folha antiga.

**O kit** (`tools/kit_alta.py`), tirado do que a ossada fez:
- **as peles** (`PELES`): cada material em alta junta quatro texturas, misturadas pela cor dos vértices:
  - `a` e `b` formam o corpo, misturadas pelo R;
  - `c` são as manchas (o musgo, o limo, a geada), pelo G;
  - `pe` é o pé (a lama, a neve), pelo A, na cor do chão do planeta;
  - o B é a oclusão.

  As peles novas:
  - `alto_colmeia`: barro seco, casca de pedra, musgo e lama da mata;
  - `alto_pedra`: pedra escura, pedra com líquen, limo e lama;
  - `alto_quitina`: pedra lisa e escura tingida de azul-noite, com geada;
  - `alto_gelo`: mármore azulado para as placas do lago.
- **o `Marco`**: as partes, cada uma com a sua subdivisão, o relevo, o desbaste do jogo e se entra no corpo sólido.
  Leva também a máscara de cada pele, a leitura, a sonda e o lado das vistas.
- **a cena de cada bioma** (`AMBIENTES`), sempre de dia, com as tocas e os sinais escuros como no jogo:
  - a floresta roxa com o chão de lama;
  - o alagado com a água em disco;
  - o gelo com o lago de mármore. O chão fica liso debaixo da água e do lago, para não furar.
- **a exportação** para o jogo: as partes em `<nome>_alto`, a `Colisao` leve e o `scripts/jogo/peles_alto.gd` com
  as médias medidas das texturas.

Foram baixadas 11 texturas novas do Poly Haven, todas CC0 (autores em `tools/texturas/LICENCA.txt`).

**Os caminhos** (`tools/marcos_alta.py`; as folhas em `tools/capturas/marcos_alta/<marco>/folha.png`):

A colmeia (floresta):
- **A, a catedral:** a torre de 28 m com as caneluras e três torres grudadas. Tem as tocas fundas, a boca no pé e
  trepadeiras que sobem tortas até meia altura.
- **B, a colmeia aberta:** a ponta quebrou e caiu do lado. A parede da frente desabou numa brecha de 12 m, e por
  dentro a torre é forrada de favos de seis lados com o fundo escuro.
- **C, as cúpulas:** seis montes de barro ligados por túneis em arco, com a boca grande na cúpula da frente.

Os monólitos (alagado):
- **A, o círculo:** dez lâminas em roda, afundadas na lama, com dois pórticos (a verga em cima de duas) e uma
  caindo para fora. O altar dos sinais fica na ilha do meio, com as pedras de passar.
- **B, a avenida:** duas filas de lâminas, cada vez mais altas, até o portal torto e meio afundado no fim (a
  leitura).
- **C, o tombado:** o monólito de 31 m caído e partido em três. A base ainda está meio de pé, os sinais ficaram
  para cima, e há pedras pequenas de pé, longe.

O bicho sob o lago (gelo):
- **A, a garra:** a pata de três gomos, com 16 m de altura, furando o gelo. A unha em gancho e os dois dedos
  cravam no lago, há espinhos nas costas e as placas de gelo levantadas em volta.
- **B, as costas:** o dorso furando o gelo em arco, placa atrás de placa, cada uma com a borda, o espinho grande e
  os dois do lado.
- **C, a cabeça:** a cabeça saindo do gelo, com o par de olhos grandes e dois pares pequenos, que de noite
  acendem. Tem as mandíbulas grossas em foice com os dentes, uma antena inteira e uma quebrada.

**Custo** (triângulos densos antes do desbaste do jogo, que leva para uns 40%):
- colmeia: 110 a 130 mil;
- monólitos: 110 a 170 mil;
- garra: 25 a 45 mil.

Falta ele escolher um caminho de cada. Depois disso, cada escolhido vai ao jogo pelo `-- jogo <marco> <caminho>`.
Antes, o `marco_alto.gdshader` passa a ler a textura `c` e o pé com a cor do chão, e o `LugaresVisual` passa a ler as
peles de `peles_alto.gd`, no lugar da tabela `ALTO`.

## §240 A catedral, o círculo e a cabeça no jogo (2026-12-10)

Ele escolheu pela folha do §239: "a,a,c". Foram para o jogo a colmeia A (a catedral), os monólitos A (o círculo) e
o bicho sob o lago C (a cabeça). Com a ossada do §238, os quatro marcos estão em alta.

**O caminho de cada um** (`tools/marcos_alta.py -- jogo <marco> <caminho>`):

| Marco | Arquivo | Partes desenhadas | Colisão |
| --- | --- | --- | --- |
| Catedral | `floresta/marco.glb` | `Torre_alto` 39 mil, `Boca_alto` 13 mil, `Cipos_alto` 6 mil | 15 mil |
| Círculo | `alagado/marco.glb` | `Pedras_alto` 59 mil, `Sinais_alto` 1 mil | 15 mil |
| Cabeça | `gelo/marco.glb` | `Cabeca_alto` 13 mil, `Gelo_alto` 0,8 mil | 7,6 mil |

A exportação também:
- escreve `scripts/jogo/peles_alto.gd` (as cinco peles, com as médias medidas das texturas);
- copia para `assets/lugares/texturas/` os mapas que o jogo lê de cada pele: a cor das quatro texturas, o relevo e a
  aspereza da `a` e o relevo do pé. Foram 22 arquivos novos, com o `.import` da compressão de vídeo, dos mipmaps e
  do relevo como mapa de normal.

**O jogo:**
- o `marco_alto.gdshader` lê a terceira textura (`c`, pelo G) e o pé (`pe`, pelo A), com o contraste do pé e a
  aspereza da `a` multiplicada pela pele (a quitina e o gelo são mais lisos);
- o `LugaresVisual` tira as peles do `PelesAlto` no lugar da tabela `ALTO`; o pé `chao` vai na cor do chão do
  planeta.

A ossada não mudou: a pele dela tem como `c` a mesma textura da `a`, que é a conta de antes.

**Os lugares** (`tools/rascunhos_biomas.py`; as medidas regeradas pelo `tools/lugares_glb.py`):
- colmeia: a leitura vai para a frente da boca, em (0, 15) da folha; a área fica em 24 m e o marco em 28 m. A
  árvore em cima da torre antiga saiu, e os fungos se afastaram para 12 a 17 m, porque a base da torre nova é mais
  larga.
- monólitos: a leitura fica na frente do altar, em (0, 4,5), e a área em 21 m.
- gelo: a leitura fica na frente das mandíbulas, já na neve, em (0, 22); a área vai para 24 m e o marco para 16 m.
  O furo escuro da garra antiga, na beira do lago, saiu. A sombra do corpo debaixo do gelo, a da §212, agora
  continua atrás da cabeça.

O `tools/marcos_blender.py`, dos marcos do §236, só gera os marcos se pedir com `--velho`, para não sobrescrever os
em alta.

**O que as fotos do jogo mostraram e foi acertado:**
- os sinais dos monólitos apareciam como varetas: a exportação deixava toda face lisa, e o sinal fino e liso
  parecia um bastão. Agora cada face guarda o liso dela, e os sinais e as placas de gelo saem chapados. Os sinais
  também passaram a ser postos na pedra já subdividida, a 3 cm dela.
- o fundo das tocas vem quase preto de dia, na cor dos vértices. No Cycles ele ficava escuro pela sombra, que o
  jogo não tem lá dentro.
- a geada da quitina ficou só no que está bem de cima, e mais fraca: no jogo ela manchava a cabeça toda.

As fotos estão em `tools/capturas/lugares/` (dia, perto e noite de cada um) e juntas em
`tools/capturas/marcos_alta/jogo.png`. De noite, as tocas viram brasa, os sinais acendem e os olhos da cabeça
acendem em azul.

**O custo** no Mac (`--foto-sonda --custo-lugares --semente=12`), com o marco à vista, com e sem os lugares:

| Bioma | Quadro na vista do marco | Média das 17 vistas | Deitar os 13 lugares | Corpos sólidos |
| --- | --- | --- | --- | --- |
| Floresta | 7,2 ms (6,9 sem) | 8,2 ms (8,0 sem) | 294 ms | 151 ms |
| Alagado | 8,5 ms (8,0 sem) | 8,8 ms (8,7 sem) | 238 ms | 106 ms |
| Gelo | 6,2 ms (5,6 sem) | 6,2 ms (5,9 sem) | 199 ms | 94 ms |

Os triângulos contados com o LOD da importação são 79 mil na colmeia, 81 mil nos monólitos e 33 mil na cabeça.
A ossada, refotografada com o shader novo, saiu igual à do §238.

A vitrine do bot no gelo, com a semente 12, cai num morro: o lugar se deita no relevo e a cabeça acompanha a
encosta. Num lugar calmo isso não aparece. Falta ele jogar.

## §241 Os lugares de estudo em alta: o plano em lotes e a folha do deserto (2026-12-10)

Ele pediu, depois do commit b699578: "pode passar pra melhorar os outros itens pesquisáveis no mapa da mesma forma?".
Ou seja, levar as perguntas e os achados ao padrão dos marcos, com uma folha de três caminhos no Cycles, com as
texturas CC0, e depois o escolhido no jogo.

**Quantos são.** Por bioma são 11 lugares de estudo, fora os dois marcos. Seis vêm da folha dos biomas (§9 do
VISUAL-LUGARES) e são só daquele bioma: a pergunta difícil, a água (ou o abrigo, no deserto), a ossada e os dois
achados. Os outros vêm dos oito comuns, que existem em todo planeta: ar, solo, energia, abrigo, perigo, água, cristal
e pedra marcada. São 20 modelos próprios (5 por bioma) e 8 comuns, 28 ao todo, além da nave de quem veio antes.

**Os lotes**, cada um com a sua folha:

1. o deserto: o poço, o abrigo, a ossada do verme, o vidro de raio e a carapaça trocada (esta folha);
2. os oito comuns, numa pele tingida por bioma;
3. o gelo;
4. a floresta;
5. o alagado;
6. a nave de quem veio antes, nas três quedas.

Com os lotes 1 e 2 no jogo, o deserto fica inteiro em alta, e dá para jogar um planeta todo assim antes de seguir.

**O kit** (`tools/kit_alta.py`):
- peles novas:
  - `alto_arenito`: as camadas do `cliff_side` e a rocha gasta do `rock_face_03`, em faixas vermelhas e claras pela
    altura, e a areia assentada em cima;
  - `alto_vidro`: o vidro verde e liso, com a crosta de areia fundida do `worn_rock_natural_01` e o chão queimado
    do `burned_ground_01` no pé;
  - `alto_casca`: a quitina cor de palha;
  - `alto_duna`: a areia toda na cor do chão.
- a vista `heroi` (de três quartos, do lado da leitura) e a `folha_lote` (uma linha por lugar, os três caminhos lado
  a lado);
- as peles sem a sombra de contato (`SEM_OCLUSAO`, os montes de areia);
- as partes vazias são puladas.

As quatro texturas novas vieram do Poly Haven e estão em `tools/texturas/LICENCA.txt`.

**O script** é o `tools/achados_alta.py`:

- `rochedo`, a mesa de arenito:
  - a planta tem lados quase retos entre 7 a 10 cantos (as juntas da rocha);
  - as camadas têm espessura e dureza sorteadas, e o degrau entre elas é reto;
  - os sulcos da chuva são em V;
  - o topo é fechado em anéis, porque a tampa de um polígono só fazia vincos em estrela.
- `torno`: a forma de revolução com estratos na parede de dentro e a brecha, usada no sumidouro, na boca do poço e
  na cratera.
- `anel_costela`, `espinha` e `cabeca_verme`: o verme é um tubo de anéis de osso, e o crânio é um funil com três
  fileiras de dentes virados para dentro.
- `raio_vidro`: o tubo do raio em zigue-zague, com galhos (em pé ou deitados na areia) e a ponta oca, que acende de
  noite.
- `casca_metade`, `pata` e `casco`: a seção em C da quitina, aberta pelas costas, e as patas ocas em três gomos.

**A folha** é `tools/capturas/achados_alta/deserto/folha.png`:

| Lugar | A | B | C |
| --- | --- | --- | --- |
| O poço (a água) | a fenda: o planalto partido e o poço na boca dela | o sumidouro: o chão desabou em roda, com a água no fundo e a brecha | as lajes: três lajes caídas em tenda sobre o poço |
| O abrigo | a boca na mesa: a caverna no pé da mesa em camadas | o arco: dois pilares e o vão de pedra | o rochedo partido: a pedra redonda rachada ao meio |
| A ossada do verme | a cabeça: o crânio empinado e as lombadas de anéis | o túnel de costelas: os anéis em fila curva e o crânio tombado | a boca na areia: o crânio enterrado de pé, só a boca dentada no chão |
| O vidro de raio | a árvore de raio: o tubo em pé, com os galhos | o leque: os tubos deitados pela areia queimada | a cratera vidrada: a borda fundida com os cacos |
| A carapaça trocada | aberta pelas costas: o casco deitado, com as patas abertas | agarrada na pedra: o casco de pé no rochedo | meio enterrada: só as costas e as patas fora da duna |

**O que as primeiras fotos mostraram e foi acertado:**
- a rocha parecia barro mole e tinha a cor do chão: a cor ficou mais vermelha, com as faixas claras, e as camadas
  viraram degraus retos;
- os montes de areia desenhavam um disco no chão da folha: saíram, menos na carapaça enterrada. No jogo, o chão do
  lugar já faz esse papel;
- as lajes caíam para fora: o giro estava trocado;
- a racha do rochedo saía preta: o corte foi trocado pelo lado achatado;
- o verme enrolado lia como uma coroa em pernas: virou a boca na areia.

**O custo.** A folha usa malhas densas: a rocha do poço A passa de 140 mil triângulos antes do desbaste. Os lugares
são 11 por planeta, então o escolhido vai para o jogo desbastado até uns 20 a 25 mil triângulos cada, e conferido
com o `--custo-lugares`.

Falta ele escolher um caminho de cada lugar.

## §242 Todos os lugares de estudo em alta, no jogo (2026-12-10)

Ele viu a folha do deserto (§241) e mudou o rumo: "nao precisa fazer folhas de decisao dessa vez, como são muitos
modelos, pode decidir por si mesmo. aplique as melhorias e texturas e mande apenas o final ja feito". Então eu
escolhi um caminho para cada lugar, fiz todos no jogo e mandei só as fotos do jogo.

**O que entrou.** São 44 lugares (11 por planeta, fora os dois marcos), saídos de 27 modelos:

- **o deserto**, os cinco da folha:
  - o poço: B, o sumidouro;
  - o abrigo: B, o arco;
  - a ossada: C, a boca na areia;
  - o vidro: A, a árvore de raio;
  - a carapaça: A, aberta pelas costas.
- **os comuns**, um modelo de cada, que muda a rocha pelo bioma:
  - o ar: a chaminé de enxofre de 8,5 m, com a crosta amarela e três bocas pequenas;
  - o solo: os fungos gigantes; as lamelas acendem de noite, roxas e verdes;
  - a energia: as colunas de basalto em volta da boca de magma, com as lajes pela fissura;
  - o abrigo: a laje caída sobre dois rochedos. No deserto o abrigo é o arco;
  - o perigo: o ninho de barro com as tocas que acendem vermelhas, os espinhos e os ovos vivos;
  - o cristal: o rochedo partido e o feixe de prismas roxos, com os menores pelo veio;
  - a pedra marcada: a lâmina dos sinais e o círculo de pedras, umas tombadas.
  A água comum não entra: os quatro biomas têm a água própria.
- **o gelo**:
  - a fissura quente;
  - o lago congelado com o buraco, a beira levantada e a crista de pressão;
  - o bicho de presas, com o peito num bloco de gelo de ver através;
  - o inseto dentro do bloco de gelo de ver através;
  - a cascata congelada.
- **a floresta**:
  - o toco gigante com as raízes em arco por cima do ninho;
  - a nascente entre as raízes, com o fio d'água;
  - o bicho de galhos, com os chifres galhados e uma árvore nova no peito;
  - a árvore que sangra resina, com a poça e os insetos presos;
  - a flor-armadilha, com as pontas que acendem de noite.
- **o alagado**:
  - a ilha de rocha com a árvore morta e os juncos;
  - a fonte limpa com as marolas e as pedras de passar;
  - o nadador, com as costas em arcos saindo da água e as nadadeiras;
  - a árvore de raízes altas pingando âmbar;
  - o ovo gigante com as veias que acendem de noite.

A nave de quem veio antes ficou como está: ela já é do Blender (§234–§235), com o material das máquinas da base
gasto pelo bioma. Pele de rocha não cabe numa nave.

**Os nomes na tela** mudaram com os modelos:
- o poço do deserto: "um poço num sumidouro";
- o abrigo do deserto: "um arco de rocha";
- o abrigo comum: "uma laje de abrigo";
- a energia comum: "uma boca de magma".

**Como funciona:**

- O `tools/achados_alta.py` monta e exporta os lugares em alta:
  - `-- jogo <bioma>` exporta cada lugar para `assets/lugares/<bioma>/<tipo>_alto.glb`;
  - `-- previa <bioma>` faz a foto de cada um no Cycles, para conferir antes do jogo;
  - os modelos novos estão em `tools/achados_comuns.py` (os comuns) e `tools/achados_biomas.py` (os próprios do
    gelo, da floresta e do alagado).
- Cada lugar fica com uns 22 mil triângulos. O kit desbasta todas as partes na mesma razão até caber (`alvo`). A
  colisão tem 5 mil.
- As medidas novas (a leitura, a área e a altura) vão para o `tools/achados_alta.json`.
- O `tools/lugares_glb.py` lê esse arquivo e tira do glb antigo o que o modelo novo substitui. Fica o chão da folha
  (as manchas, os lagos, a lama, as rachas) e, no poço, no ar e na fissura do gelo, o vapor, o gás e a fumaça. As
  medidas do jogo ganham `alta`, e o `LugaresVisual` põe o `<tipo>_alto.glb` junto do lugar, pelo mesmo caminho dos
  marcos.
- O kit ganhou:
  - 18 peles novas: a rocha de cada bioma, o enxofre, o basalto, o barro do ninho, os chapéus e o pé dos fungos, a
    casca das árvores, as copas, a pétala, o ovo, a neve e o osso com musgo e com limo;
  - o material de ver através (`transl_<cor>`, com o alfa), usado nos blocos de gelo.
- Duas texturas CC0 novas do Poly Haven, para a casca das árvores: `bark_brown_02` e `pine_bark`.
- O bot de fotos aceita vários tipos de uma vez: `--tipo=ar,solo,agua`.

**O que as fotos mostraram e foi acertado:**
- as tocas do ninho estavam dentro do barro: agora seguem o perfil do monte;
- o basalto saía preto, e as lajes da fissura pareciam rodas em pé: o basalto clareou e as lajes deitaram;
- a pedra marcada tinha musgo no deserto: no deserto e no gelo ela fica sem o limo;
- a água do buraco do lago congelado estava abaixo do chão;
- as raízes altas da árvore do âmbar saíram finas como pernas de aranha: engrossaram.

As fotos do jogo, de dia, dos 44 lugares estão juntas em `tools/capturas/achados_alta/jogo/folha.png`.

**O custo** no Mac (`--foto-sonda --custo-lugares --semente=12`), com e sem os lugares, na média das 17 vistas:

| Bioma | Quadro (sem os lugares) | Triângulos nos 13 lugares | Deitar os 13 lugares | Corpos sólidos |
| --- | --- | --- | --- | --- |
| Deserto | 6,6 ms (6,1) | 584 mil | 419 ms | 118 ms |
| Gelo | 6,3 ms (5,9) | 406 mil | 398 ms | 98 ms |
| Floresta | 8,4 ms (8,0) | 499 mil | 485 ms | 130 ms |
| Alagado | 8,9 ms (8,7) | 509 mil | 413 ms | 115 ms |

Os triângulos contam o LOD da importação.

- **O quadro** mudou pouco: no §240, com só os marcos em alta, eram 6,2 ms no gelo, 8,2 ms na floresta e 8,8 ms no
  alagado.
- **Deitar os lugares no relevo** dobrou: de uns 200–300 ms para uns 400 ms. É na carga do planeta, por trás da
  página do relatório.
- **Os 60 fps no PC** são do refazer dos modelos (decisão dele, §220); falta medir lá.

Falta ele jogar.


## §243 Os ninhos, os destroços e o chão da nave em alta (2026-12-10)

Com os lugares de estudo em alta (§242) no commit, perguntei o que mais o jogador encontra no mapa com o acabamento
antigo e sugeri começar pela nave, pelos destroços e pelos ninhos. Ele: "pode seguir pra nave, destrocos e ninhos".
Como no §242, escolhi sozinho e mando só o final. As formas de antes ficaram; mudou o acabamento.

**Os ninhos da horda** (`tools/ninhos_alta.py`, duas variações de cada tipo, a do ninho `k` é `k % 2`):
- **a toca:**
  - a boca funda no meio da cratera, com o beiço de carne, as dobras da garganta e a brasa no fundo;
  - os dentes de quitina na beira;
  - os espinhos grandes de quitina, com os gomos, saindo da borda e se curvando por cima da boca, e os menores pela
    encosta;
  - as veias acesas descendo pela cratera até a boca;
  - as cascas de ovo, as placas de quitina soltas e os torrões da borda.
- **a colmeia:**
  - o pé largo de barro e a torre do meio com as caneluras;
  - as torres do lado, inclinadas para fora, e as baixinhas;
  - as três bocas em capuz no pé, com o buraco aceso, o beiço e os dentes;
  - os respiros acesos nas torres;
  - os torrões e as cascas de ovo na frente das bocas.
- **a planta gigante:**
  - o tronco torcido de 22 m, com os sulcos da casca girando para cima;
  - as raízes em arco, fora das bocas, e as finas entre elas;
  - as duas tocas entre as raízes;
  - os sacos de ovos pendurados na copa, com as veias acesas;
  - as folhas que caem da copa e as velhas no chão.

No jogo:
- O modelo é feito com o ângulo do ninho em 0, e o `Ninhos` gira pelo ângulo dele.
- As bocas ficam onde o `Mundo` as põe. A cratera do relevo vem no chão da prévia, com a mesma conta do
  `Mundo.cratera`, para conferir.
- O modelo é deitado no relevo com a cratera (`LugaresVisual.deitar` ganhou o `forcar`, para os modelos sem o chão
  da folha).
- A brasa (as bocas, as veias, os sacos) usa um shader novo, o `ninho_brasa.gdshader`. Ela fica quase apagada de dia
  e acende com o ninho acordado, como a de antes.
- As peles de carne, de quitina, de barro, de casca e de folha são tingidas pela cor do bioma (`Ninhos._tintas`).
- Quando o ninho cai, tudo escurece como carvão: o `marco_alto.gdshader` ganhou o `morto`.
- O corpo sólido sai da `Colisao` do modelo (a colmeia e a planta). A toca não tem, como antes.
- Sem o glb, o desenho por código de antes continua valendo.

**Os destroços** (`tools/quedas_alta.py`, duas variações por bioma). A sonda morta é a mesma de antes (a sonda do
jogo, enferrujada). Em volta dela entrou o chão da queda: ela veio raspando de trás e deixou:
- o sulco queimado, que alarga até onde ela parou;
- a terra levantada dos dois lados, mais alta perto dela, com a crista do lado do sulco;
- as lajes do chão quebradas e deitadas para fora;
- o monte empurrado na frente;
- as pedras jogadas;
- os pedaços pelo caminho: as chapas tortas, os tubos e a pata que ela perdeu.

A terra, as lajes e as pedras mudam pelo bioma: a areia e o arenito no deserto, a neve e o gelo (com os cacos) no
gelo, a terra com musgo e a rocha na floresta, a lama e a rocha com limo no alagado. O chão da queda é girado pelo
rumo da sonda e deitado no relevo, e some de longe com ela. Não tem corpo sólido.

**A nave de quem veio antes:** o modelo ficou (§234–§235). O chão em volta dela foi para a alta pelo mesmo
`tools/quedas_alta.py`:
- na queda a (de lado), o rastro ganhou as bordas de terra, o monte da frente, as lajes, o chão raspado e a sucata;
- nas quedas b e c, a cratera ganhou a borda torta de terra e de lajes, o chão queimado (fora do alagado, onde a água
  cobre), as pedras jogadas longe e a sucata.

O glb antigo do lugar perde só as bordas e os caquinhos de antes (as peças do grupo "queda" do
`tools/rascunhos_biomas.py`). O enfeite do bioma fica: a areia contra o casco, os pingentes, os cipós, a árvore, a
água e os juncos. As lajes de gelo de caixa do gelo saíram, porque as novas as substituem.

**Dois defeitos antigos achados nas fotos:**
- A nave do deserto aparecia com a ossada gigante por cima. A nave também é marco (`marco` 15 nas medidas), e desde
  o §238 (5624aaf) o `LugaresVisual` punha o `marco.glb` do bioma em todo lugar com `marco`. Agora a nave fica de
  fora (`tipo != "nave"`).
- No gelo, a placa de gelo dos lagos tampava a boca da toca: a cratera desce abaixo do nível dos lagos. O gelo dos
  lagos agora é um shader (`scripts/mundo/lago_gelo.gdshader`, a mesma cor e o mesmo brilho) com um furo em cada
  cratera de boca (`Mundo.bocas_com_cratera`).

**O que as fotos mostraram e foi acertado:**
- as veias da toca eram grossas e saltadas do chão: afinaram e encostaram;
- os torrões eram grandes e redondos: achataram;
- a planta gigante saía cortada no alto da foto: o bot afasta a câmera;
- o ninho caído ficava cinza: escurece mais (carvão);
- a terra levantada dos destroços parecia dois troncos: primeiro eram tubos redondos, depois uma faixa lisa. Ficou
  uma faixa de chão com a crista perto do sulco, em montinhos que sobem e descem;
- a terra e o chão queimado saíam uns 30% mais escuros que o terreno, com a borda marcada: as peles da queda
  clareiam a cor do chão (`chao_luz` 1,4).

**As peles e as texturas novas:**
- as peles dos ninhos: a carne, a quitina, o barro, a casca e a folha;
- as peles da queda: a terra, a lama, a sucata (a tinta branca gasta, a ferrugem, a fuligem) e o chão queimado;
- duas texturas CC0 novas do Poly Haven, para a sucata: `rusty_metal_02` e `rust_coarse_01`.

**O bot:** `--foto-sonda --ninhos` fotografa o primeiro ninho de cada tipo de dia, de perto, de noite acordado e
caído; `--foto-sonda --destrocos` fotografa os quatro destroços. Os dois escondem a tela do jogo. O
`--custo-lugares` agora conta os ninhos e o chão das quedas, e tem uma vista de cada ninho.

As fotos do jogo ficam em `tools/capturas/ninhos_alta/jogo/` e `tools/capturas/quedas_alta/jogo/`. As de antes, em
`tools/capturas/ninhos_alta/antes/`.

**O custo** no Mac (`--foto-sonda --custo-lugares --semente=12`), agora com os ninhos e o chão das quedas entre os
lugares, e uma vista a mais por ninho (22 vistas):

| Bioma | Quadro (sem os lugares) | Ninhos | Chão das quedas | Montar os ninhos |
| --- | --- | --- | --- | --- |
| Deserto | 6,5 ms (6,0) | 170 mil tri | 4 × 14 mil | 466 ms |
| Gelo | 6,4 ms (6,0) | 170 mil tri | 4 × 14 mil | 460 ms |
| Floresta | 8,3 ms (8,0) | 215 mil tri | 4 × 14 mil | 672 ms |
| Alagado | 8,8 ms (8,6) | 195 mil tri | 4 × 14 mil | 807 ms |

- Cada ninho tem: a toca 30 mil triângulos, a colmeia 40 mil, a planta 45 mil, com o LOD da importação.
- O chão da nave tem uns 26 mil, junto do lugar.
- **O quadro** quase não mudou: no §242 eram 6,6, 6,3, 8,4 e 8,9 ms, com 17 vistas.
- **Montar os ninhos** é na carga do planeta, por trás da página do relatório: é carregar o glb, deitar no relevo e
  fazer o corpo sólido.
- **Os 60 fps no PC** seguem para o refazer dos modelos (§220).

Falta ele jogar.

## §244 O chão e a flora em alta (2026-12-10)

Com os ninhos e a queda no commit (§243, c2caf86), sobravam no mapa com o acabamento antigo os insetos, o chão e a
flora. Ele: "chao e flora". Como no §242 e no §243, escolhi sozinho e mando só o final. O mapa, o relevo e os pontos
das plantas ficaram; mudou o acabamento.

**O chão** (`tools/chao_alta.py`):
- antes eram duas texturas feitas à mão para todos os biomas (o grão e a rocha), pelo autoshader do Terrain3D, e o
  mapa de cor do planeta por cima;
- agora são quatro texturas de foto por bioma (CC0, Poly Haven), em quatro camadas:

| Bioma | Plano | Mancha | Cascalho | Rocha |
| --- | --- | --- | --- | --- |
| Deserto | areia (`sand_01`) | barro rachado (`mud_cracked_dry_03`) | chão de pedrinhas (`dry_ground_rocks`) | rocha em faixas (`tiger_rock`) |
| Gelo | neve (`snow_02`) | neve pisada (`snow_03`) | pedras no gelo (`rocks_ground_02`) | paredão (`rock_face_04`) |
| Floresta | chão da mata (`forest_ground_04`) | folhas caídas (`forest_leaves_04`) | raízes (`roots`) | rocha com musgo (`mossy_rock`) |
| Alagado | lama (`brown_mud_02`) | lama molhada (`brown_mud_03`) | seixos de rio (`river_small_rocks`) | chão de pedra (`rock_ground`) |

- a ferramenta passa as fotos para o formato do Terrain3D: a cor quase sem tinta (o mapa de cor do planeta segue
  pintando), a altura no alfa (as pedras saem por cima da areia na mistura) e a aspereza no alfa do relevo;
- quem escolhe a camada de cada ponto é o `Mundo.textura`, de 2 em 2 m, com as mesmas manchas do mapa de cor:
  - a rocha nas encostas fortes e na serra, nos quatro biomas;
  - o deserto: o barro rachado nas manchas, as pedrinhas no pé das encostas e o topo das mesas de pedra;
  - a floresta: as folhas caídas nas mesmas manchas que o mapa de cor já pintava de folha;
  - o alagado: a lama molhada na beira da água e a faixa de seixos na margem;
  - o gelo: a neve pisada e as pedras em manchas.
- `assets/chao/` tem 32 texturas de 1024 (31 MB).

**A flora** (`tools/flora_alta.py`): os 35 modelos das plantas e das pedras que o `Flora` espalha, pelo kit dos
marcos em alta, com as peles dos lugares de estudo do mesmo bioma. As formas e os tamanhos são os de antes:
- **o deserto:**
  - as agulhas de arenito em camadas, tortas e de planta elíptica (três alturas);
  - o arco de pedra;
  - as costelas do bicho gigante, de osso, umas caídas (as costelas grandes são as mesmas, maiores);
  - as pedras, os afloramentos de mesas pequenas, os seixos;
  - os bulbos de ponta laranja acesa, com os espinhos.
- **o gelo:** os cristais com o miolo aceso (azul, e um lilás), numa pele de gelo mais azul (`alto_cristal`), que os de
  antes eram de um azul forte; a agulha de gelo com as menores em volta, as pedras de quinas com neve por cima e os
  seixos de gelo.
- **a floresta:**
  - as árvores-tubo de casca, com as raízes de escora e a boca acesa no alto (ciano ou rosa), com os fios que pendem;
  - os fungos gigantes de lamelas acesas e manchas de luz no chapéu;
  - os tufos de bulbos ciano e rosa, as folhas, a pedra com musgo e as raízes baixas.
- **o alagado:** a árvore de raízes em arco com as gotas acesas penduradas, os juncos com o pendão, os lírios (um com
  a flor acesa), a pedra molhada e as folhas.
- cada modelo é uma malha só, uma superfície por pele ou luz, sem corpo sólido: a colisão segue a coluna de antes,
  da caixa do desenho;
- o `Flora` continua fazendo as malhas antigas, que o sorteio delas anda o mesmo gerador: as plantas ficam nos
  mesmos pontos;
- os miúdos (seixos, folhas, juncos, lírios, bulbos, raízes) ficam abaixo de 450 triângulos, que vão às dezenas de
  milhares pelo mapa.

**O bot:**
- `--foto-sonda --paisagem` fotografa o chão de perto e de meia distância, a encosta mais forte, a vista, cada tipo
  de planta e de pedra (a cópia mais perto da base) e a noite; conta as cópias e os triângulos de cada tipo;
- `--foto-sonda --custo-paisagem` mede o quadro em 20 vistas (16 do chão, na altura da câmera da sonda, e 4 do alto),
  com e sem a flora;
- `--antes` volta o chão e a flora antigos, para comparar.

As fotos ficam em `tools/capturas/paisagem_alta/`: `antes/`, `depois/` e as folhas `<bioma>_antes_depois.png`.

**O custo** no Mac (`--foto-sonda --custo-paisagem --semente=12`, média das 20 vistas):

| Bioma | Quadro antes (sem a flora) | Quadro agora (sem a flora) | Triângulos na tela antes → agora |
| --- | --- | --- | --- |
| Deserto | 6,0 ms (5,7) | 6,5 ms (6,1) | 918 mil → 515 mil |
| Gelo | 5,5 ms (5,3) | 6,3 ms (5,9) | 633 mil → 447 mil |
| Floresta | 7,7 ms (5,8) | 7,4 ms (6,2) | 1.672 mil → 532 mil |
| Alagado | 8,4 ms (6,5) | 7,9 ms (6,8) | 1.666 mil → 445 mil |

- **O chão** custa de 0,3 a 0,6 ms a mais: são quatro texturas de foto e a mistura pela altura.
- **A flora** ficou mais barata na floresta e no alagado: os modelos têm o LOD da importação, e as malhas antigas
  não tinham nenhum.
- **A carga:** o relevo calcula a camada de cada ponto junto da cor, por trás da página do relatório. No Mac o
  cálculo subiu de 5,1–5,8 s para 6,4–7,3 s (o Terrain3D, de 0,8 para 1,0 s). Já está com as manchas tiradas uma vez
  só para a cor e para a camada, e com o `smoothstep` direto (o `Mundo.textura` caiu de 0,95 para 0,57 µs por
  ponto).
- **Os 60 fps no PC** seguem para o refazer dos modelos (§220).

Falta ele jogar.

## §245 O clima dos biomas: o vento rente ao chão (2026-12-10)

Depois do chão e da flora (§244), ele: "queria ver se da pra melhorar os efeitos de clima nos biomas, por exemplo o
efeito de vendo no deserto esta ruim com aquelas linhas horizontais se movendo e uma areia bem simples voando". As
linhas eram a areia soprada do doc §122: fiapos retos, todos iguais, correndo a um palmo do chão na direção do vento,
numa caixa plana em volta da câmera.

**O vento rente ao chão** (`scripts/mundo/vento_chao.gdshader`, `Paisagem._veu`):
- é uma grade de 90 a 110 m em volta de quem olha, que anda de 2 em 2 m e se deita no relevo pela altura do mapa
  (`TerrenoTeste.textura_altura`, uma textura de meio float de 2.048 de lado, 8 MB);
- em cima dela, o que o vento arrasta é um ruído esticado na direção dele:
  - **os fios** (a areia, a neve): as cristas do ruído viram fios finos e compridos que serpenteiam de lado, em duas
    escalas que correm em velocidades diferentes; um ruído mais largo diz onde há fios, as manchas da areia que
    corre;
  - **a névoa** (o alagado, a floresta, o véu de neve): manchas macias e lentas;
- as frentes das rajadas passam por cima, mais devagar que os fios, e a borda some em volta de quem olha;
- encosta no chão e nas pedras sem corte (a profundidade da tela), recebe a luz e as sombras do chão e de noite fica
  escuro;
- são duas ou três camadas por bioma, de 4 cm a 1,6 m do chão, cada uma no seu ponto do ruído.

**Por bioma:**
- **o deserto:** os fios de areia em duas camadas (4 e 16 cm), de 8 a 10 m/s, e um véu baixo de poeira a meio metro;
  mais os grãos que o vento leva aos pulos e quicam no chão; os fiapos retos saíram;
- **o gelo:** os fios de neve rente ao chão e dois véus brancos que correm por cima (35 cm e 1,1 m), que se veem
  passando pelas pedras e pelas sombras; os grãos de neve; mais flocos caindo, de tamanhos variados, levados pela
  rajada;
- **o alagado:** a névoa baixa e lenta sobre o chão e a água, em duas camadas; a chuva some no chão e lá respinga
  (o respingo nasce onde a gota bateu, na água também); a gota que passava colada na câmera virava um risco enorme e
  agora some perto dela;
- **a floresta:** a névoa baixa, em duas camadas; os esporos acesos ficaram.

**As rajadas** (`Paisagem.rajada`) eram só da chuva (doc §120) e agora são do vento de todo bioma: sobem e descem a
força dos véus, a quantidade e a velocidade dos grãos, a poeira do deserto e o vento que leva a neve. O laço do vento
(`Ambiente`) sobe e desce com elas, uns 5 dB e um pouco do tom.

**O chão das partículas** (`Paisagem._chao_das_particulas`): um mapa de altura que segue a câmera (64 m, 512 pontos,
refeito quando ela anda), com o relevo, as pedras, as plantas e a água. A chuva e a neve somem nele, os grãos quicam.
Os véus ficam numa camada de desenho que ele não vê.

**O bot:** `--foto-sonda --clima` grava os quadros de três vistas (na altura da câmera da sonda, de lado para o vento;
contra o vento; do alto) em `tools/capturas/clima/<bioma>/`, com `--fixed-fps 30` (cada quadro anda 1/30 s de jogo,
por mais que gravar demore); `--quadros=` e `--hora=` mudam a duração e a hora. `--veu-teste` pinta os véus de
vermelho, para ver onde eles desenham. Os filmes de antes e de agora, lado a lado (o Blender junta os quadros num
MP4), ficam em `tools/capturas/clima/<bioma>_antes_agora.mp4`; os quadros não ficam no projeto.

**O custo** no Mac (`--foto-sonda --custo-paisagem --semente=12`, média das 20 vistas), contra o mesmo do §244:

| Bioma | Quadro no §244 | Quadro agora |
| --- | --- | --- |
| Deserto | 6,5 ms | 6,8 ms |
| Gelo | 6,3 ms | 6,7 ms |
| Floresta | 7,4 ms | 7,9 ms |
| Alagado | 7,9 ms | 8,2 ms |

O clima novo custa de 0,3 a 0,5 ms: os véus são duas ou três camadas transparentes sobre o chão perto de quem olha, e o
chão das partículas é refeito quando a câmera anda.

Falta ele jogar.

## §246 As estrelas atrás das luas (2026-12-10)

Ele, jogando: "o planeta que vejo a noite no céu está transparente, consigo ver estrelas brilhando por ele", na
floresta, o gigante gasoso de anel. No `ceu.gdshader` as estrelas entravam antes das luas, e o disco de cada lua
misturava 35% do que estava atrás dele (o brilho do ar), com as estrelas junto. Agora elas entram depois das luas,
tapadas pelo disco e pelo anel (o anel deixa passar 40%, como antes).

O bot: `--foto-sonda --ceu` fotografa cada lua de noite e de dia, de perto (campo de 28°), de um ponto calmo. Todo
planeta da floresta tem o gigante de anel; a semente 3 o põe baixo no céu. As fotos de antes e de agora ficam em
`tools/capturas/ceu/`.

## §247 A base viva (2026-12-10)

**O pedido** (ele, 2026-12-08, PLANO-SONDA §6, P6; "faz o 3" em 2026-12-10): robôs extratores entrando e saindo
com os recursos, máquinas e drones trabalhando, o chão em volta pisoteado, o lugar com cara de coisa feita; só
visual. Sem folha 2D: são coisas miúdas no estilo da base que ele já aprovou, e ele pediu para fazer e depois
discutir os insetos. O que foi feito está em `docs/VISUAL-BASE.md` §12. Em resumo:

- **O chão pisado:** o pátio e as trilhas trocam a camada do Terrain3D pela pisada do bioma e escurecem
  (`BaseNave._pintar_chao`, uns 3,2 mil pontos de 1 m). O Terrain3D aceita a troca depois de montado
  (`set_control_base_id` e `update_maps`), sem mexer na thread do relevo.
- **As coisas:** caixas, tambores, tanques, bobinas, lingotes, estantes, postes, balizas e o monte de minério,
  modelados no kit (`tools/base_vida.py` → `assets/base/vida.glb`). São 34 coisas em volta dos prédios, 17 balizas
  nas trilhas e 7 postes, numa `MultiMesh` por tipo.
- **De noite:** os postes acendem, e as balizas piscam em fila até a tremonha.
- **O vai e vem:**
  - dois drones de carga levam caixas da refinaria ao hangar e à fábrica;
  - a broca levanta poeira e faíscas;
  - o despejo na tremonha levanta poeira e soa;
  - os cristais sobem pela esteira;
  - a refinaria ronca.
- **O bot da base:** as vistas novas (`--vida` só elas), a noite que era o nascer do sol, o custo (`--custo-base`)
  e o filme (`--filme-base`).

**O custo** (Mac, deserto, a mediana do quadro em oito vistas):

| | Com a base viva | Sem |
|---|---|---|
| Quadro | 10,4 ms | 10,3 ms |
| Chamadas | 1.106 | 1.059 |
| Triângulos | 677 mil | 657 mil |

De noite são +0,4 ms, pelas sete luzes dos postes. A média simples do quadro não servia: os engasgos de carga (35 a
87 ms) caíam ao acaso nas duas medidas.

**Um descuido meu:** ao limpar as fotos do bot, apaguei também as duas folhas da base (`folha_base.png` e
`folha_obra.png`, fora do git). Refiz as duas pelos próprios geradores (`tools/rascunhos_base.py` e
`rascunhos_base2.py`). Agora só apago as fotos numeradas.

## §248 A pele do drone (2026-12-10)

**O pedido dele.** "Faz sentido colocar texturas na sonda e no drone ao invés de tentar fazer os materiais como
fizemos?" A resposta: sim, mas **por cima** do material de hoje, e não no lugar dele. O material de hoje guarda a
cor de cada parte (que a personalização das cores vai usar), o barro e a gosma. O que faltava era o detalhe miúdo:
o risco, a tinta gasta e o brilho que varia. A ordem dele: primeiro o drone, depois a sonda, o revestimento dos
prédios da base e, por fim, os insetos (PLANO-SONDA, "A ordem de agora").

**Os caminhos** (o C ficou só na conversa: uma textura pintada por peça refaz tudo a cada mudança do modelo e
atrapalha a cor por parte):

- **A, a foto:** uma foto de chapa pintada, a Blue Metal Plate do Poly Haven (CC0, em
  `assets/armaduras/texturas`), projetada pelos três eixos no espaço da máquina parada, sem UV, como nos marcos. O
  brilho dela, dividido pela média, multiplica a cor de cada peça. A aspereza e o relevo também vêm dela.
- **B, a foto + as quinas gastas:** a tinta gasta nas quinas vivas, mostrando o metal por baixo, com um fio escuro
  na beira da tinta. É um fio fino que some e volta, com uma lasca mais funda de vez em quando.

**Sem imagem assada.** O PADRAO-MODELOS proíbe cor assada em imagem (o atlas da nave caída foi recusado). Por isso o
desgaste não sai de um mapa do Blender: o exportador (`tools/recon02_glb.py`, `QUINAS`) grava a distância até as
quinas nos vértices do modelo.

- Cada face das peças vira um leque a partir do centro dela. No UV de cada vértice vão a distância até a quina
  daquele triângulo (em metros) e o raio da face. O shader gasta a tinta até uma largura que varia pelo ruído e
  nunca passa de 25% da face.
- **Quina viva** é onde as faces dobram mais que o liso (38°). Não conta:
  - a emenda com outra peça (a face do lado encostada numa face de outra peça, virada contra ela);
  - a dobra suave (a força cresce de 38° a 80°);
  - o degrau baixo. Os aros da lente, por exemplo, são discos de 4 mm empilhados, e a faixa visível de cada um tem
    só 12 a 14 mm. Na primeira versão eles descascavam inteiros.
- Só a face com quina viva que se veja vira leque. A face miúda (menos de 6 mm do centro à beira, como a de um
  parafuso) e a face sem quina viva ficam no leque do primeiro canto, como antes.

**No jogo.** `chapa_pele.gdshader` é a chapa da máquina com `#define PELE` (`chapa.gdshaderinc`). O material
`pecas_pele` do `Andador._material` passa pelo `Acabamento.pele`. O `Andador.vestir` o põe sozinho em toda peça que
traz as quinas no UV. Os parâmetros
`pele` e `gasto` (0 ou 1) fazem antes, A e B no mesmo modelo. **Ele escolheu o B** (2026-12-10): "vamos de b".

**O bot.** `--foto-sonda --pele` fotografa o drone encaixado e voando ao lado da sonda (frente, lado, cima, trás) e
a sonda inteira, nos três estados, em `tools/capturas/pele/`. A folha `tools/capturas/pele/folha.png` põe antes, A e
B lado a lado.

**A sonda** (pedido dele: "pode ir pra sonda", com o commit sem push até ela acabar). O exportador passou a gravar
as quinas na sonda e nos destacáveis, e o `vestir` veste a pele em todos: a sonda, o drone escaneador, a aranha, os
drones de apoio, de carga e de manutenção, as ferramentas deles, a caixa de munição e o corpo novo impresso na base.

| Modelo | Triângulos antes | Com as quinas |
|---|---|---|
| A sonda (`recon02.glb`) | 68.300 | 87.186 |
| O drone escaneador (`mente.glb`) | 6.804 | 7.736 |
| O drone padrão (`drone.glb`) | 3.748 | 4.204 |
| A aranha (`aranha.glb`) | 7.024 | 8.444 |

O custo no Mac (`--pele-sonda`, a mediana do quadro na mesma malha, com o shader de antes e com o da pele):

| Vista | Com a pele | Sem |
|---|---|---|
| A do jogo (atrás e acima) | 11,9 ms | 11,5 ms |
| Três quartos | 9,4 ms | 9,1 ms |
| A torre enchendo a tela | 7,1 ms | 6,3 ms |

**De muito perto** (menos de 1 m) aparecem dois defeitos da projeção pelos três eixos:
- as emendas retas da foto (as juntas da chapa dela) cruzam algumas peças;
- nas faces inclinadas das patas, a foto estica em diagonal.

Da distância do jogo não se veem. Se incomodarem, o caminho é projetar a foto no plano de cada face, que o exportador
já conhece.

O bot `--foto-sonda --pele-sonda` fotografa a sonda com a aranha e os drones de apoio nas baias, antes e com a pele
(do jogo, três quartos, lado, costas, a torre, uma pata e a baia da aranha de perto), em
`tools/capturas/pele_sonda/`, e mede o custo. A folha é `tools/capturas/pele_sonda/folha.png`.

**Falta:** ele ver a sonda e jogar, e medir o custo no PC (a build vai no fim).

## §249 O revestimento dos prédios: a folha (2026-12-10)

A pergunta dele depois da base viva: se os drones imprimem uma sonda bem acabada, por que os prédios ficam com o
acabamento rústico? A resposta (VISUAL-BASE §13): a casca impressa com o chão do planeta é só a primeira fase. Depois
os drones **vestem** cada prédio com o metal refinado, na língua da sonda (as chapas brancas com a pele da §248, as
faixas laranja e as luzes ciano). A fábrica e a refinaria já começam vestidas; o hangar e a torre nascem rústicos e se
vestem com o tempo, de baixo para cima, com os drones soldando na linha da obra.

A folha `tools/rascunhos_revestimento.py` roda no Blender. Monta o hangar e a fábrica do jogo
(`tools/base_blender.py`), veste os prismas impressos deles de três jeitos e renderiza no Cycles, na luz do deserto,
com a pele da sonda nas chapas:

- **A. As chapas em níveis (a armadura da sonda):** fileiras de chapas brancas entre as costelas impressas, uma
  faixa laranja embaixo e a coroa grafite com a luz.
- **B. O esqueleto por fora:** colunas nas quinas com a ponta laranja e a luz, anéis a cada 2 m, travas em X nas
  faces alternadas e chapas só na coroa. A casca fica à mostra entre as vigas.
- **C. A carenagem lisa (o casco da nave):** uma casca de metal contínua por cima de tudo, com frisos a cada 1,6 m,
  a faixa de luz no alto, a faixa laranja embaixo e a porta em moldura.

Em cada linha da folha: o hangar vestindo (60%, dois drones de manutenção soldando na fileira de cima, montados
como no jogo: o corpo `drone.glb` com o bico `drone_solda.glb` no engate, 1,4× para ler na folha), o hangar vestido
e a fábrica vestida (o salão, o telhado, o túnel da frente e os dois silos; o vão do portal fica aberto como hoje). Em cima, a casca de hoje para comparar. As fotos e a folha ficam em `tools/capturas/revestimento/`.

Na luz do Cycles, a média da foto da chapa é a linear do jogo (0,0456): o `media()` do kit lê os pixels na escala do
arquivo (0,23), e a primeira foto saiu escura. Os marcos em alta usam essa média do arquivo nos dois lados (o Cycles
e o `marco_alto.gdshader`), então ficam iguais nos dois e como foram aprovados; só a folha nova usa a linear.

**Falta:** ele escolher o jeito. Depois, no jogo: o revestimento como peças novas no `base_blender.py`, vestidas
pelo relógio da obra e pelos drones de manutenção.

## §250 O esqueleto por fora no jogo (2026-12-11)

Ele escolheu o B da folha da §249: "vamos de b". Os quatro prédios da base ganharam o esqueleto por fora, que os
drones soldam depois da impressão (VISUAL-BASE §14).

**A geometria.** O código do esqueleto saiu da folha para `tools/revestimento.py` (o `Prisma`, a `Caixa` e o
`esqueleto`), e a folha passou a usá-lo. O `tools/base_blender.py` põe o esqueleto de cada casca num nó `Veste_<nome>`.
Ficam livres a baia de serviço do hangar, a frente do salão da fábrica (onde o túnel entra) e, na refinaria, o
ciclone, os radiadores e a esteira. O andaime das peças da torre saiu: o esqueleto ficou no lugar dele.

Antes de mexer, conferi que o `base_blender.py` do commit gera os mesmos modelos que estão no jogo (os quatro com o
mesmo tamanho).

| Modelo | Polígonos antes | Com o esqueleto |
|---|---|---|
| A fábrica | 1.864 | 9.308 |
| O hangar | 2.778 | 7.802 |
| A refinaria | 2.106 | 5.274 |
| A torre | 1.042 | 2.942 |

**No jogo** (`scripts/jogo/base_nave.gd`):
- A obra tem duas fases. Primeiro a casca é impressa, como antes. Depois vem a veste: 120 s no hangar e 150 s na
  torre (`VESTE`). A fábrica e a refinaria já começam vestidas.
- O esqueleto sobe casca por casca, cortado na linha da obra pelo `sobe` da chapa da máquina, com a beira quente da
  solda. Não precisou de shader novo.
- O prédio serve desde que a casca fica pronta; a veste é só visual, e o save continua igual.
- Os drones da base rodam na linha do esqueleto. Na manutenção de um prédio vestido, soldam o esqueleto, 0,6 m fora
  da casca.
- As peças do esqueleto vestem a pele da sonda (§248). As quinas gastas ficam de fora: os modelos da base não têm o UV
  delas.
- O corpo sólido de cada casca agora alcança as colunas do esqueleto.

**O custo** (`--custo-base --veste`, Mac, deserto, a base crescida, mediana do quadro em oito vistas de dia e de
noite): 10,3 ms com o esqueleto e 10,2 ms sem, +31 chamadas e +22 mil triângulos. O pior caso é o hangar de noite,
com +0,4 ms.

**As fotos** (`--foto-sonda --base --veste`, em `tools/capturas/base/`, e a grade em
`tools/capturas/base/veste_folha.png`): o hangar recém-impresso, vestindo, um drone soldando de perto e vestido; a
torre vestindo; a fábrica, a refinaria e a base inteira vestidas.

**Falta:** ele ver e jogar, e medir no PC (a build vai no fim).

## §251 A fissura: a folha (2026-12-11)

Ele abriu um log no Mac em cima da fissura da base em (-124, -6), no gelo. O pedido: "essa faixa que é pra ser um tipo
de abertura no solo precisa de melhorias visuais, é só um conjunto de retangulos com brilho no centro hoje".

A folha em alta (`tools/fissura_alta.py`, Cycles, as texturas CC0 do kit, em `tools/capturas/fissura_alta/folha.png`)
mostrou três caminhos, cada um de longe, de lado, de perto e de noite:
- **A, a fenda:** uma rachadura funda e torta de 16 m. Tem paredes de rocha em camadas, a brasa lá no fundo, o
  enxofre na boca e lajes da crosta levantadas pela beira. Em volta, o chão onde o gelo derreteu.
- **B, a costura de brasa:** uma crosta de basalto rachada em linhas acesas.
- **C, os respiros:** bocas de sal e enxofre soltando vapor.

Ele escolheu o A: "A fenda".

De passagem, consertei o erro do Continuar no log dele: a página da carga perguntava os planetas do arquivo da Terra
antes do jogo ler o arquivo (`ArquivoTerra.planetas` agora lê antes, se precisar).

## §252 A fenda no jogo (2026-12-11)

As sete fissuras do mapa, as cinco da base e as duas do anel de fora, viraram a fenda do A, nos quatro biomas.

**O modelo** (`tools/fissura_alta.py -- jogo` → `assets/fissura/fenda.glb`, 22 mil triângulos, corpo sólido de 2.500):
- O que vai para o jogo:
  - as paredes até 4 m de fundo;
  - as lajes;
  - a brasa;
  - riscos no chão;
  - a saia do degelo em volta.
- Feito sobre chão liso: quem deita a fenda no relevo é o Godot.
- As peles `alto_fenda` e `alto_degelo` passaram para o `kit_alta.PELES`. As do B e do C só existem na folha.
- O kit ganhou a parte `SoColisao*`: só entra no corpo sólido e não se desenha. É a tampa da boca, por onde a sonda
  passa por cima.
- Saíram do jogo as poças, que espelhavam o céu como buracos brancos.
- A beira de pedra afina nas pontas: a ponta cortada reta aparecia.

**O terreno** (`Mundo` e `TerrenoTeste`):
- A linha da fenda é a mesma conta do Blender: a Catmull-Rom de 90 pontos, girada por um ângulo que sai da posição.
- **A vala:** o `Mundo.altura` cava a vala rasa, até 0,45 m. O fundo da boca é do modelo.
- **O furo:** os pontos do Terrain3D em cima da boca ganham o bit do buraco no controle (cerca de 320 pontos por mapa).
  O Terrain3D tira os triângulos em volta de cada ponto furado. A saia do modelo cobre essa beira e é sólida.
- **O chão em volta** (`Mundo.fenda_degelo`):
  - as camadas pintam o cascalho do bioma (na floresta, a rocha de musgo), de metro em metro perto da fenda; de
    2 em 2 m a borda saía em degraus;
  - a cor fica 0,6 mais escura, até uns 5 m da linha, e some em mais 2,8 m com a borda torta.
- **O que tampava a boca:** o gelo e a água dos lagos são um plano do mapa todo, um pouco abaixo do chão.
  - Com o terreno furado, eles apareciam na boca. Agora têm a fenda descontada (`fendas.gdshaderinc`, uma caixa
    girada por fenda).
  - Os véus de neve e areia do vento continuam passando por cima da boca. Cortados, faziam recortes retos.
- As fissuras do anel de fora não caem mais dentro de um lago (`_seco`).
- As contas da fenda só rodam nas células de 8 m em volta delas (`_grade_fenda`).

**A Base** (`Base._fenda`; sem o modelo, ficam as caixas de antes):
- O modelo é girado e deitado no relevo sem a vala, com o corpo sólido.
- A brasa é o `ninho_brasa.gdshader` aceso a 0,7. Duas luzes laranja ficam dentro da boca, e o vapor sai por ela toda.
- O pé das peles vira a textura do chão do bioma, na mesma escala e no tom do mapa de cor (`_fenda_saia`). A pedra
  vai metade para o tom do chão; na floresta e no alagado ela saía clara como gesso.
- A saia usa a variante `fenda_saia.gdshader` do `marco_alto`, cujo corpo foi para o `marco_alto.gdshaderinc`. A borda
  dela some no chão em manchas e ela é fosca. Lisa, espelhava o céu e saía branca.
- Assim a saia fica uma auréola um pouco mais escura que o chão: molhado no gelo e no alagado, queimado no deserto.

**O custo** (Mac): 22 mil triângulos por fenda, que somem a 320 m. Para o carregamento, uma medida limpa nos mesmos
360 mil pontos com e sem as fendas: o relevo fica 4% mais caro, a cor 2% e as camadas 7%, só na área da base. No mapa
todo isso dá menos de 0,1 s. Os quadros por segundo não foram medidos.

**As fotos** (`--foto-sonda --fissura --bioma=<b>`, em `tools/capturas/fissura_jogo/`, e a grade em
`tools/capturas/fissura_jogo/folha.png`): os quatro biomas de longe, de perto e de noite. `--de-cima` tira a vista de
cima com e sem o modelo, e `--sem-chao` a vista sem o terreno. O bot fecha o jogo no fim: antes deste conserto, a
janela ficava parada na última vista.

**Falta:** ele ver e jogar, e medir no PC (a build vai no fim).

## §253 Os insetos de hoje ao lado da sonda: a folha (2026-12-11)

Antes de conversar sobre os insetos, ele pediu uma folha com os modelos de hoje e o tamanho deles ao lado da sonda.
Ele também deixou uma nota para depois, na lista futura do PLANO-SONDA §7: mais fauna nos planetas, seres de cada
bioma, sem precisar de muitas espécies novas.

**A folha:**
- Gerada por `blender -b --factory-startup -P tools/insetos.py -- escala tools/capturas/insetos_escala`; o
  resultado é o `folha.png` dessa pasta.
- Mostra as dez espécies em fila de perfil, com a régua em metros, e a mesma fila vista de cima.
- Tem uma vista pela câmera do jogo e cada espécie de perto, num chão quadriculado de 1 m.
- O tamanho de cada bicho é o do jogo: o `escala` do esqueleto vezes o `TAMANHO` do `enxame_no.gd`, que a folha lê
  do script.
- A sonda é o `recon02.glb` com a mente no encaixe.

**As medidas** (altura × comprimento):

| | Altura | Comprimento |
|---|---|---|
| A sonda | 4,2 m até a antena (3,3 m até o teto da torre) | 5,0 × 5,1 m de patas abertas |
| Rastejador | 0,6 m | 1,5 m |
| Saltador | 1,1 m | 1,6 m |
| Escavador | 1,1 m | 2,2 m |
| Corredor | 1,8 m | 2,4 m |
| Ferrão | 2,2 m | 1,8 m |
| Cuspidor | 1,8 m | 2,0 m |
| Couraçado | 1,9 m | 4,0 m |
| Matriz | 4,4 m | 6,8 m |
| Zumbidor | 0,7 m de corpo, voa a ~3 m | 2,1 m |
| Bombardeiro | 1,1 m de corpo, voa a ~3 m | 3,0 m |

**O que a folha mostra:**
- Os tamanhos do `TAMANHO` foram acertados para o robô de 1,70 m (relatório §147). Os comuns tinham o lombo na
  altura do peito dele.
- Com a sonda de 4,2 m, todos ficam abaixo da barriga dela, menos a matriz. O lombo dos comuns fica em torno de
  1 m, e a barriga da sonda fica a 1,2 m do chão.
- Pela câmera do jogo, o bando parece de bichos pequenos.
- As dez espécies têm a mesma família de cor: casca ocre e marrom, brasa nas frestas. Só o saco do cuspidor sai do
  tom, em verde.

## §254 Menos insetos, maiores (2026-12-11)

Ele concordou que os insetos estavam pequenos demais e não pareciam perigo para a sonda. Pediu menos tipos, com
mais qualidade, e deu o papel de cada um:
- **Rastejador:** menor que os outros e bem comum.
- **Corredor:** o soldado e o trabalhador comum. Vem pouco nos grupos iniciais e é o que mais existe nos ninhos.
- **Cuspidor:** mais raro; só aparece na ameaça média ou grande ao ninho.
- **Couraçado:** o macho alfa do ninho, muito parecido com o corredor, um pouco maior e com mais placas.
- **Zumbidor:** comum onde os ninhos são em árvores; às vezes acompanha os grupos do chão.
- **Matriz:** rara, a mãe do ninho; só aparece nos casos extremos de ameaça (a frase dele cortou aqui).

Este é o passo 1 da ordem combinada. Os próximos: a folha em alta para o visual mais assustador, os seis modelos em
alta e, no fim, tirar do C++ as que saíram.

**As que saíram:**
- O saltador, o ferrão, o escavador e a vespa-bomba ficam com mistura zero (`EnxameNo.FORA`).
- Os índices de 0 a 9 continuam: o C++, as tabelas e o save usam esses números. O C++ ainda sabe fazer as quatro,
  então não precisou refazer a biblioteca do PC.
- O arquivo da Terra mostra só as seis, em duas fileiras de três, e não conta as outras, mesmo que um arquivo antigo
  tenha lido alguma.

**As misturas pelos papéis** (`ModoSonda.MISTURA` e `BandoNoite.MISTURA`): o nível é o tamanho do incômodo ao ninho.
- Nível 1: 25% de corredores e 85% de rastejadores (a onda de 12 traz 3 e 10).
- Nível 3: entram o cuspidor e o couraçado.
- Nível 5: a matriz.
- O zumbidor vale 2,5× onde o ninho é a planta gigante (floresta e alagado) e 0,5× no resto (`ModoSonda.mistura`).

**O tamanho, pela sonda** (`EnxameNo.TAMANHO`):

| Espécie | Altura | Comprimento |
|---|---|---|
| Rastejador | 1 m | — |
| Corredor | 2,8 m | — |
| Cuspidor | 3 m | — |
| Zumbidor | 1 m de corpo | 4 m de asa |
| Matriz | 7,5 m | — |
| Couraçado (o aríete de hoje, até o modelo novo) | 3 m | 6,3 m |

- O alcance da mordida e o espaço de cada bicho crescem juntos, porque o C++ multiplica o raio pela escala. A
  velocidade ficou igual.
- A primeira onda de cada nível ficou um quarto menor (12, 22, 36, 54 e 75), para não lotar a tela.

**Os testes:**
- `--foto-sonda --noite --bando` na floresta, nível 3: 16 insetos, com 7 corredores, 5 rastejadores, 3 zumbidores e
  1 cuspidor.
- `--foto-sonda --arquivo`: a onda 1 com 13 insetos (3 corredores e 10 rastejadores), sem erro.
- `--foto-arquivo`: a página das seis espécies.
- O bot novo `--foto-sonda --insetos`: solta as seis espécies de dia na frente da sonda, congela o enxame e
  fotografa pela câmera do jogo, de lado, de frente e de perto. As fotos ficam em `tools/capturas/sonda/0N_insetos_*`.
- O roteiro padrão do `--foto-sonda` falhou na floresta antes da horda: não achou o lugar de nível 1 e seguiu com um
  lugar vazio. Isso é do roteiro do bot, não desta mudança.

**Falta:**
- ele jogar e acertar o equilíbrio, porque bichos maiores mordem de mais longe;
- ver os rastejadores grudados nas patas no tamanho novo.

## §255 Os insetos em alta: a folha dos três caminhos (2026-12-11)

Ele jogou com os insetos maiores e achou que o perigo melhorou. Pediu para remodelar e texturizar os insetos. Esta é
a folha dos três caminhos do visual, começando pelo corredor e pelo alfa (o couraçado novo: o corredor maior, com
mais placas). O caminho escolhido vale depois para as seis espécies.

**A folha:** `tools/capturas/insetos_alta/folha.png`, feita por `tools/insetos_alta.py`
(`blender -b --factory-startup -P tools/insetos_alta.py -- folha`). Cada caminho tem três vistas no Cycles: o grupo
com a sonda ao fundo, de perto no bote (as foices erguidas e a boca aberta) e de lado. Os bichos estão no tamanho do
jogo (corredor 1,22; alfa 1,6).

**Os três caminhos:**
- **A, a quitina de guerra:** a quitina escura e molhada em placas serrilhadas e a gola alta, que deixa o bicho
  corcunda. As pontas são de osso, e as frestas e os olhos ficam em brasa. Tem pinças grandes e foices.
- **B, o couro e o osso:** o osso por cima da carne viva e molhada, com o crânio de órbitas fundas e a boca redonda
  de dentes. O abdome tem costelas e pústulas acesas.
- **C, a crosta do planeta:** lajes lascadas de rocha sobre um núcleo em brasa que brilha pelas juntas, com cristais
  e foices de obsidiana. É o bicho que nasce das fendas.

**Como é feito:**
- As peças são as do jogo: tórax, cabeça, mandíbulas, abdome, coxa e canela de cada par, braço e foice. Cada uma
  fica no próprio espaço, como o C++ espera.
- A pose é a do jogo (`insetos.pose`, que agora se importa com `-- biblioteca`). O que a folha mostra é o que o enxame
  consegue mexer.
- As peles são as do kit dos marcos: quatro texturas CC0 misturadas pela cor dos vértices, com a oclusão de cada peça
  no canal azul. As três peles novas (`alto_quitina`, `alto_carne`, `alto_crosta`) por enquanto só existem na folha.
- **Patas 0,8 do comprimento de hoje:** com 1,3 + 2,0, os joelhos ficavam a 2,4 m e o bicho tinha cara de aranha.
  Com 0,8, ficam a 1,9 m. Isso vai para o `esqueletos.json` no passo do jogo.
- **Mandíbulas mais à frente:** as pinças passam do focinho.
- **Sem subdivisão nem desbaste:** os dois comiam primeiro os espinhos pequenos. As peças já nascem na conta:

| Caminho | Corredor | Alfa |
|---|---|---|
| A | 11 mil triângulos | 12 mil |
| B | 11 mil | 11 mil |
| C | 9 mil | 10 mil |

  O corredor de hoje tem 7,3 mil.

**Os erros do caminho:**
- **O relevo dos marcos (5 cm):** entortava a luz numa pata de 10 cm. Nos insetos baixou para 1,2 cm.
- **O sol do deserto dos marcos (210°):** deixava os bichos contra a luz e pretos. A folha usa 35°, com o sol atrás da
  câmera.
- **Seis patas:** deixavam o B e o C com cara de aranha. Os três caminhos ficaram com o esqueleto do jogo, de quatro
  patas e as foices.

**O que ainda é rascunho:**
- A cara do A ainda lê como focinho redondo de frente.
- As veias da carne do B quase não aparecem.
- As lajes do C ainda formam gomos regulares nas patas.

O caminho escolhido recebe o acabamento no passo seguinte: as seis espécies em alta, a pele no shader do inseto e a
medida no PC.

## §256 Os inimigos alienígenas: a folha 2D das três famílias (2026-12-11)

**O retorno dele à folha da §255:** as texturas ficaram boas, mas os bichos ainda pareciam insetos da Terra. Ele quer
algo agressivo, feito para lutar e sobreviver em outro planeta. Mandou cinco modelos de outros jogos como referência
(em `enemy-models/`, fora do projeto). Ele perguntou se podíamos alterar um pouco essas malhas. A resposta foi não:
são personagens de outros jogos. Delas só se tira a leitura das qualidades, e a forma nasce aqui (memória
`feedback-insetos-alienigenas`).

**As qualidades que ele apontou, cada uma presa a uma função do ninho:**

| Espécie | Função | A qualidade |
|---|---|---|
| Rastejador | o pequeno, em bando | — |
| Corredor | o soldado | esguio, patas afiadas, braços em lâmina, boca de cortar |
| Cuspidor | a artilharia | o canhão natural no corpo: vira, mira e dispara |
| Zumbidor | o que voa | voa, pousa e luta, braços de foice |
| Couraçado | o alfa e aríete | tanque de carne e couraça, que esmaga |
| Matriz | a mãe colossal | placas no alto do corpo, patas cheias de partes de cortar |

**O que tira a cara de inseto, nas três famílias:**
- não há cabeça com antena nem pescoço;
- as bocas abrem para os lados;
- os membros acabam em arma, não em pé;
- os órgãos acesos ficam à mostra.

Tudo cabe no esqueleto do jogo: peças rígidas, patas e braços de dois segmentos e asas.

**As três famílias:**
- **A. A couraça:** o escudo de cima é uma peça só e esconde a cara. Debaixo da aba ficam a fileira de olhos em brasa
  e a boca de quatro garras. Por baixo do escudo fica a carne escura. As canelas têm uma placa e a beira de serra. O
  cuspidor é um cano que sai de trás e aponta por cima do corpo. Usa a pele da quitina (§255 A).
- **B. A carne aberta:** não há cabeça. A boca abre em pétalas de osso no peito ou na ponta do pescoço. O corredor
  fica de pé como um centauro, com o antebraço de osso afiado. As costelas ficam por fora e as pústulas acesas fazem
  as vezes de olhos. O couraçado bate com um crânio-aríete, e a matriz é uma gaiola de ossos. Usa a pele de carne e
  osso (§255 B).
- **C. A crosta:** lajes lascadas sobre o núcleo em brasa, com armas de cristal de obsidiana e uma viseira em fenda.
  O cuspidor é um vulcão que anda, o couraçado é uma cunha de pedra e a matriz é uma montanha de lajes. Usa a pele da
  crosta (§255 C).

**Como é feita:**
- O gerador é `tools/rascunhos_aliens.py`, no motor de peças 3D chapadas das folhas da sonda (`proposta_sonda`), com
  a sonda RECON-02 de `recon02.py` na mesma escala.
- Em cima vem a fila de lado, com a sonda de frente para os seis. Embaixo, cada um de três quartos, e o zumbidor visto
  mais de cima para as asas abrirem.
- Saída em `tools/capturas/aliens/`: `folha_a.png`, `folha_b.png`, `folha_c.png` e `folha.png` com as três.
- O comando:

```bash
python3 tools/rascunhos_aliens.py
```

**Os acertos depois da 1ª prova:**
- As patas da A eram varas de aranha. Ganharam a placa e a serra na canela.
- A caveira do couraçado B tinha olhos redondos de desenho animado. Virou fenda funda com três luzes pequenas.
- O aríete da C era uma caixa. Virou cunha lascada.
- A barriga acesa da matriz C era uma laje laranja. Virou bolsas.
- A bolsa da matriz A, que parecia um balão, encolheu e colou na barriga.

**O próximo passo:** a família escolhida vai para o 3D em alta, como na §255: as seis espécies com as peles CC0, o
`esqueletos.json`, a pele no shader do inseto, a medida no PC e, no fim, a limpeza das quatro espécies que saíram do
C++.

## §257 A couraça em alta: as seis no jogo, com a pele de cada bioma (2026-12-11)

Ele escolheu a família A, a couraça, e pediu que as texturas variassem entre os biomas. As seis espécies foram
refeitas em 3D e estão no jogo, com uma pele própria para cada bioma. As cores e as fotos mudam entre os planetas,
não é só uma tinta por cima.

**O gerador:** `tools/aliens_alta.py`, no Blender, sobre as peças do `insetos_alta.py` (§255):

```bash
blender -b --factory-startup -P tools/aliens_alta.py -- pele
blender -b --factory-startup -P tools/aliens_alta.py -- exportar
blender -b --factory-startup -P tools/aliens_alta.py -- estudo corredor gelo rapido
blender -b --factory-startup -P tools/aliens_alta.py -- folha deserto rapido herois
```

Depois de `pele` ou `exportar`, rodar `godot --headless --path . --import`. Sem isso o jogo lê os pacotes velhos e a
pele sai branca.

**As formas (o que mudou da folha 2D para o 3D):**
- **O escudo é um perfil só:** em cada ponto do corpo há uma largura, uma altura e uma seção quase quadrada, com a
  crista no alto e uma quina de cada lado. As chapas são trechos desse perfil, separadas por uma fenda com a brasa no
  fundo.
- **A beira da frente de cada chapa levanta:** a de trás cobre a da frente, e os degraus sobem para trás, como na
  folha. Na primeira prova as chapas eram arcos soltos, em telhado. Pareciam um tatuzinho-de-jardim e foram
  refeitas.
- **As chapas são facetadas,** como armadura lascada; lisas, pareciam plástico.
- **Os olhos em brasa ficam na beira de baixo da viseira,** dos dois lados. Escondidos debaixo dela, como na folha,
  não se viam nem de frente.
- **As patas:** a coxa é um músculo de carne com a chapa por cima. A canela vira lança: o colar de casco no joelho, a
  serra por dentro e a ponta de osso em que o bicho anda.
- **Os braços** do corredor e do zumbidor acabam em lâmina com serra e gancho.
- **Cada espécie:**
  - o cuspidor tem o cano por cima do corpo, com anéis de casco, ácido aceso entre eles, uma coroa de dentes na boca
    e a bolsa verde na base;
  - o zumbidor tem asas em folha (nervura de casco e membrana) e o ferrão;
  - o couraçado tem a proa-aríete baixa, a corcova alta e as presas;
  - a matriz tem a bolsa das crias acesa entre as costelas da barriga.

**A pele por bioma (o pedido dele):**
- **Quatro fotos CC0 por bioma** (Poly Haven, já baixadas em `tools/texturas`):

  | Bioma | Casco | Poeira |
  |---|---|---|
  | deserto | tiger_rock | aerial_sand |
  | gelo | rock_face | snow_02 |
  | floresta | lichen_rock | mossy_rock |
  | alagado | tiger_rock | brown_mud |

  A carne (dark_rock_02) e o osso (marble_rock_01) são as mesmas fotos nos quatro.
- **As cores de cada bioma:**
  - deserto: casco vermelho-escuro;
  - gelo: azul-acinzentado com neve;
  - floresta: roxo com líquen e musgo;
  - alagado: oliva com lama.
- **Os pacotes:** `assets/insetos/pele/<bioma>_cor.png` guarda o brilho das quatro fotos, um em cada canal.
  `<bioma>_rel.png` guarda o relevo e a aspereza do casco. As cores, as médias e os contrastes ficam em
  `scripts/enxame/peles_insetos.gd` (`PelesInsetos`, gerado; não editar à mão).
- **O shader:** o `inseto_corpo.gdshader` ganhou o tipo 3, a couraça. Ele lê o pacote em caixa no espaço da peça,
  tinge e mistura pela cor dos vértices:
  - R vai da carne ao casco;
  - G é a poeira do bioma;
  - B é a oclusão;
  - A é o osso.

  A elite roxa, o tom de cada bicho, a luz de contorno, a carcaça e a queima seguem como eram.
- **O jogo:** o `EnxameNo` escolhe o bioma pelo planeta. Um planeta sem bioma usa a pele do deserto.
- **A prévia:** a do Cycles faz a mesma conta com os mesmos pacotes.

**O cuspe sai da boca do cano:** o esqueleto do cuspidor ganhou `boca`. O C++ (`Enxame::saida_cuspe`) vira esse ponto
pelo rumo do bicho, e o cuspe sai do cano em vez de 0,6 m acima do corpo. O C++ está na versão 2026121101, com a
biblioteca do Mac refeita. **A `.so` do Linux ainda está por refazer no PC.**

**O custo:** o bot novo `--foto-sonda --custo-insetos` põe uma horda de 303 das seis espécies parada na frente da
sonda e mede três vistas. Também mede com a casca simples (o tipo 0), para separar o custo da pele do das malhas.
- **A primeira versão:** 20,1 ms no Mac, contra 16,8 ms com os modelos de antes. Os triângulos eram quase os mesmos,
  mas os vértices tinham dobrado: as facetas davam três vértices por triângulo.
- **O acerto:**
  - as faces facetadas saem lisas no `.glb`, marcadas no U = 1, e o shader refaz a normal chapada pela derivada da
    posição;
  - a face de dentro das chapas ficou lisa.

  O corredor caiu de 13,7 mil vértices para 6,4 mil (eram 7,0 mil antes).
- **Agora:** 15,4 ms com a pele e 15,1 ms com a casca simples, contra 16,8 ms antes. Ficou mais barato que os
  modelos velhos, e a pele custa 0,3 ms.
- **Triângulos dos vivos, com as patas dobradas:**

  | Espécie | Antes | Agora |
  |---|---|---|
  | rastejador | 6.704 | 5.058 |
  | corredor | 8.384 | 9.400 |
  | cuspidor | 6.974 | 8.852 |
  | zumbidor | 6.064 | 7.136 |
  | couraçado | 8.828 | 9.476 |
  | matriz | 10.704 | 12.468 |

  As carcaças seguem com 750.

**As fotos:**
- `tools/capturas/aliens_alta/folha.png`: o Cycles, as seis de três quartos e a fila com a sonda.
- `tools/capturas/aliens_alta/jogo/<bioma>_<vista>.png`: o bot `--foto-sonda --insetos --bioma=<bioma>` nos quatro
  biomas.

**No PC (2026-12-11):** a `.so` do Linux foi refeita lá (C++ 2026121101) e a build foi para o `~/Games` (o save
ficou em `~/Builds/relatorio-final/save-2026-12-11`). O mesmo bot `--custo-insetos`, aberto com janela pelo
`systemd-run` no Modo Jogo, mediu os novos e, numa build à parte, os modelos velhos (os `.glb` do commit anterior):

| Bioma | Velhos (GPU) | Novos (GPU) | Pele contra casca simples |
|---|---|---|---|
| gelo | 7,39 ms | 6,41 ms | +0,03 ms |
| deserto | 5,86 ms | 6,10 ms | +0,03 ms |

A diferença entre velhos e novos fica no ruído (o chão e a flora mudam de uma rodada para outra: de 450 a 640 mil
triângulos). Com 303 vivos, a GPU do PC fica entre 5,4 e 7,3 ms nas três vistas, longe dos 16,7 ms dos 60 fps. A
build à parte foi apagada depois.

**Falta:**
- ele jogar e aprovar;
- no fim, limpar do C++ as quatro espécies que saíram (saltador, ferrão, escavador e bombardeiro).

## §258 O rastejador esguio: folha 2D de três caminhos (2026-12-11)

Jogando a couraça no PC (a build da §257), ele achou o jogo fluido, mas os insetos ainda não estão bons. Pediu mais
estatura e escolheu fazer isso com patas maiores, em vez de tudo maior. Notou que o couraçado também tem as pernas
pequenas, e reclamou: "estão gordinhos demais, nao passam a sensacao de medo ou terror ao ver uma horda. rascunha o
rastejador de maneira q ele fique com pernas maiores e corpo mais esgui".

**As medidas de hoje** (no Blender, na escala do jogo, em pé):
- rastejador: 1,0 m de alto, barriga a 0,2 m, 2,3 m de comprido e 2,5 m de patas abertas;
- corredor: 2,4 m de alto (até os espinhos das costas), barriga a 0,8 m, 4,1 m de comprido e 3,2 m de largura;
- cada um varia 8% para mais ou para menos ao nascer (`enxame.cpp`).

**A folha** (`tools/rascunhos_rastejador.py` → `tools/capturas/rastejador/folha.png`, no desenho dos
`rascunhos_aliens`) mantém a couraça: o escudo em placas com brasa nas frestas, a cabeça em cunha com três olhos em
brasa na beira, a boca de garras e as patas finas que acabam em lâmina. Os três caminhos:

| Caminho | Como é | Alto | Barriga | Comprido | Patas abertas |
|---|---|---|---|---|---|
| A. O pernalta | o corpo lá em cima, em seis patas retas como estacas | 2,0 m | 1,2 m | 2,7 m | 2,4 m |
| B. O ceifeiro | o corpo-dardo baixo, entre seis patas em arco muito acima dele, e o rabo-chicote | 2,3 m | 0,6 m | 4,0 m | 3,6 m |
| C. O bote | quatro patas, as de trás com o joelho para trás; as da frente viram duas lanças erguidas | 1,9 m | 0,7 m | 3,3 m | 2,5 m |

A folha mostra os três na mesma escala ao lado do rastejador de hoje e da sonda. Cada um aparece de três quartos, de
frente e de cima, e numa horda de nove vindo, para julgar o medo.

**Falta:** ele escolher o caminho. A regra de patas e corpo do escolhido vale depois para o corredor e o couraçado.

## §259 O rastejador: a proposta nova pela descrição dele (2026-12-11)

Da folha da §258 ele gostou do C (o bote), "mas o corpo ainda nao ta bom", e mandou uma descrição para a proposta nova:
- **Silhueta e postura:** agressiva, inclinada para a frente, sem olhos visíveis; o corpo compacto no centro e a
  crista dorsal pontuda, angulada para trás.
- **Cabeça e mandíbulas:** sem rosto; a frente é tomada por mandíbulas enormes e alongadas em pinça horizontal. A
  beira de dentro tem fileiras de dentes serrilhados, e embaixo fica uma mandíbula menor e espinhosa, curvada para
  cima.
- **Braços:** dois, longos e articulados, dobrados sobre as costas, acabando em lâminas de foice.
- **Pernas:** quatro, longas, finas e de várias juntas, como as de aranha, acabando em ponta, sem pé nem dedo.
- **Cor:** a quitina preta e brilhante, de aspecto úmido, cortada por listras serrilhadas laranja e âmbar nas
  juntas, nos lados da carapaça e na beira das mandíbulas.

**A folha** (`tools/rascunhos_rastejador2.py` → `tools/capturas/rastejador/proposta.png`) segue a descrição com a
forma nossa:
- o corpo de placas, com a brasa fina nas frestas;
- as lâminas da crista, mais altas no meio das costas;
- as pinças achatadas e abertas, com nove dentes por dentro e a beira de fora acesa;
- as foices: o úmero sobe do ombro até acima das costas, e a lâmina volta por cima da cabeça com a ponta para baixo,
  com a serra na beira de baixo;
- as patas: três segmentos com anéis de serra acesos nas juntas.

Mede 2,1 m de alto, com a barriga a 0,7 m, 3,2 m de comprido e 2,6 m de patas abertas. A folha mostra a escala com
a sonda, o rastejador de hoje e o C, a proposta de três quartos pela frente e por trás, as quatro vistas (frente,
lado, costas e cima) e uma horda de nove.

**No jogo:** com quatro patas e dois braços, o esqueleto do rastejador fica como o do corredor (`braco` e `foice`).
As patas de três juntas viram uma dobra fixa na canela, porque o IK do enxame é de dois segmentos. Falta decidir se
o preto com laranja vira a cor de todos os biomas ou se a pele por bioma (§257) continua por baixo.

**Para discutir depois:** a sonda escalando morros de 40° ou mais, como uma máquina faria (PLANO-SONDA §7).

## §260 O rastejador em alta: o estudo 3D pelas qualidades da referência (2026-12-11)

Ele viu a proposta 2D (§259) e disse: "ainda nao é o que eu esperava". Mandou a foto de um boneco dos insetos de um
filme de guerra contra aracnídeos, como a referência forte que quer lembrar ao ver os nossos: "o seu modelo tem o
corpo redondo demais, as patas tem nenhum detalhe sendo quase um cilindro fino".

**O limite:** a forma daquele personagem não entra no jogo. A cabeça chata em martelo, a silhueta e a pintura dele
ficam de fora. Entram as qualidades:
- nada redondo: chapas facetadas, a seção em losango achatado, as quinas vivas, as beiras em lâmina;
- patas com anatomia: o fêmur com quilha de lâminas, anéis e farpas; a patela na junta com esporão; a tíbia em
  anéis, com a dobra de uma terceira junta (fixa na canela, porque o IK do jogo é de dois segmentos); a ponta em
  lâmina com serra;
- as listras serrilhadas e tortas só perto das juntas e nos lados, no preto da quitina molhada.

**O estudo** (`tools/rastejador_alta.py`, `blender -b --factory-startup -P tools/rastejador_alta.py -- estudo`) usa a
peça do `aliens_alta` e o esqueleto do corredor: duas patas por lado, `braco` e `foice`, e as pinças nas
`mandibula_e/d`, que no jogo abrem para os lados. Segue a descrição da §259:
- sem olhos, a cabeça baixa em cunha;
- as pinças horizontais com nove dentes por dentro e farpas por fora;
- a mandíbula de baixo espinhosa, que sobe;
- a crista de lâminas para trás e o abdome erguido atrás, com o espinho da ponta para cima (a postura inclinada para
  a frente);
- as foices dobradas sobre as costas, com onze dentes de osso.

No Cycles, a cor do estudo troca a do deserto por preto, âmbar e osso, e o verniz sobe para 0,45 (molhado). São uns
10.500 triângulos vivos, na escala 1,3: cerca de 2 m de alto.

O primeiro passe saiu com listras demais (parecia vespa) e espinhos claros nos lados (parecia pinha). As faixas
foram para perto das juntas, as lâminas ficaram pretas com o bico de osso, as pinças e as patas engrossaram, e as
patelas ficaram facetadas.

Fotos e folha em `tools/capturas/rastejador_alta/`.

**Falta:**
- ele ver;
- decidir a cor no jogo: o canal G, que hoje é a poeira do bioma, pode virar as listras (âmbar no deserto, e por
  bioma nos outros);
- levar ao jogo: o `.glb`, o esqueleto novo do rastejador no `esqueletos.json` e o custo.

## §261 O rastejador pelo rascunho dele (2026-12-11)

Ele viu o estudo da §260 e trouxe um rascunho próprio, "Fauna xeno-biológica · predador de enxame". Guardei o
rascunho em `tools/referencias/rastejador_rascunho_dele.webp`. O que o rascunho pede:
- a carapaça segmentada, tipo trilobita;
- a cauda longa, segmentada e com farpas, que sobe atrás;
- mandíbulas horizontais assimétricas;
- nenhum olho, só sensores de vibração;
- duas foices raptoriais nas costas, erguidas;
- quatro patas de agulha com as juntas saltadas e as unhas em gancho na ponta;
- preto com manchas âmbar e vermelhas.

**O estudo refeito** (`tools/rastejador_alta.py`):
- **A carapaça:** `trilobita` corta o tórax em 5 chapas e o abdome em 5. Cada segmento tem as pontas dos lados
  para fora e para trás, e não há frestas acesas.
- **A cauda:** `cauda`, nove anéis de casco encaixados (a boca de cada um mais larga que o anterior). Cada anel tem
  uma farpa em cima e duas nos lados, e a ponta é um ferrão curvo. Sobe uns 45° para trás e fica dentro da peça
  `abdomen`, que é rígida no jogo e balança junto.
- **A cabeça:** sem olhos. A `maxila` de cima é grande, fixa na cabeça e cai em gancho, com duas fileiras de dentes.
  A de baixo é a `mandibula_e/d`: duas metades que sobem, com dentes por cima, e abrem para os lados no jogo.
- **As foices:** `braco` e `foice`. O ombro fica nas costas e a guarda é alta e à frente da cabeça (o golpe desce
  na frente). A foice é uma lâmina larga em gancho, com dez dentes de osso e um esporão na base.
- **As patas:** a coxa é facetada, com farpas pretas e um anel saltado no joelho. A canela tem o anel e a dobra da
  junta falsa, depois a agulha comprida com mais um anel, e termina nas duas unhas em gancho.
- **A cor:** preto molhado, com manchas âmbar e vermelhas tiradas do ruído, mais nos lados e na beira de trás de
  cada chapa.
- **O custo:** uns 10.400 triângulos vivos, cerca do dobro do rastejador de hoje (o alvo dele soma uns 5 mil com seis patas). O alvo do abdome subiu para
  3.200 por causa da cauda.

**Falta:**
- ele ver e aprovar;
- decidir a cor das manchas por bioma (o canal G);
- levar ao jogo: o `.glb`, o esqueleto do rastejador de quatro patas com braços no `esqueletos.json` e o custo com
  a horda no PC.

## §262 O rastejador é o modelo dele (2026-12-11)

Ele fez o rastejador no Tripo a partir do próprio rascunho (§261) e pediu para usar esse modelo no jogo. O modelo
veio como uma malha só, com uns 14 mil triângulos e a cor numa textura de 2k (baixou em 2k por conselho meu). Está
guardado em `tools/referencias/rastejador_tripo/` (`modelo.fbx` e `textura.jpg`). Pus um `.gdignore` em
`tools/referencias` para o Godot não importar as referências.

**O corte** (`tools/rastejador_tripo.py`):
- **As juntas, sozinhas:**
  - os pés são os seis grupos mais baixos;
  - de cada pé e da ponta de cada foice, o caminho pela malha até o tórax dá a linha do meio do membro (o centro
    dos anéis de mesma distância);
  - o quadril e o ombro ficam onde a linha chega ao corpo;
  - o joelho e o cotovelo são o ponto mais longe da reta.
- **O lado de cada par:** o modelo não é simétrico, então de cada par de patas vale o lado mais dobrado, e o jogo
  espelha o outro.
- **As peças:** cada triângulo vai para o osso mais perto, com a distância dividida pela grossura do osso. O
  resultado:
  - tórax com a carapaça;
  - abdome com a cauda inteira;
  - cabeça com a maxila de cima;
  - as duas presas de baixo como `mandibula_e/d`, que abrem para os lados;
  - três pares de coxa e canela: as patas da frente, curtas sob a cabeça, as do meio e as de trás;
  - braço e foice.
- **O esqueleto** sai das mesmas juntas, então o bicho parado fica na pose do modelo. A cabeça e o abdome vêm
  desfeitos da inclinação que o C++ aplica parado. A `cauda` é 0,45: no golpe, o abdome gira e a cauda vem para a
  frente.
- **A carcaça** é o bicho inteiro, de costas, com 750 triângulos.
- **Os números:** 7.900 triângulos vivos, contra uns 5 mil do anterior. O `TAMANHO` é 1,25: 2,5 m da boca à ponta
  da cauda, as foices erguidas a 1,4 m e a ponta da cauda a 1,9 m.
- O `aliens_alta.py -- exportar` não refaz mais o rastejador (`DE_FORA`).

**No jogo:** o tipo 4 do `inseto_corpo.gdshader` lê a cor pelo UV numa textura da espécie
(`assets/insetos/foto/rastejador_cor.png`, 1k, compactada na placa). O material `foto` do `.glb` vira um material
por espécie no `enxame_no.gd`. A textura já traz um pouco de luz, por isso a cor entra a 0,8, com pouco verniz; no
primeiro teste ele saiu prateado. O bot `--foto-sonda --insetos` ganhou a vista dos rastejadores de perto. As fotos
estão em `tools/capturas/rastejador_tripo/jogo/`.

**O custo no Mac**, com o bot `--custo-insetos` no deserto (303 vivos, 110 deles rastejadores):

| | Quadro | Triângulos |
|---|---|---|
| Rastejador velho | 16,2 ms | 467 mil |
| Rastejador dele | 17,9 ms | 598 mil |

No PC essa horda dava uns 6 ms, então a sobra para os 16,7 ms continua grande. Se pesar, dá para baixar os alvos das
peças.

**A licença:** o modelo foi gerado no Tripo. No plano gratuito, o Tripo publica os modelos sob CC BY 4.0, o que
pede crédito. Se o plano dele for pago, o modelo é dele.

**Falta:**
- ele jogar;
- ver no jogo a carcaça e o andar (o bot congela os bichos parados);
- decidir se os outros insetos seguem o mesmo caminho, porque o rastejador agora destoa do estilo deles;
- a cor por bioma: a textura é uma só.

## §263 A cauda em juntas e a carcaça de barriga no chão (2026-12-11)

Ele marcou numa foto três pontos da cauda: a base, a curva lá no alto e o começo do ferrão. Pediu:
- juntas nesses pontos;
- a cauda mexendo um pouco no andar;
- uma morte que não deixe o bicho flutuar nem deitado de um jeito estranho. A carcaça de antes era o bicho de
  costas, com a cauda apontando para baixo; como ela era o ponto mais baixo, o corpo todo ficava no ar.

**A cauda** (`tools/rastejador_tripo.py`, hoje `tools/tripo_insetos.py`, §264):
- O abdome agora é cortado em quatro: o abdome e as peças `cauda_0` (da base até a curva), `cauda_1` (a parte de
  cima, com as farpas) e `cauda_2` (o ferrão).
- O corte é pelo plano de cada junta, com a normal no meio da direção de antes e da de depois. A peça de depois
  entra 2,5 cm na de antes, para a junta dobrada não abrir buraco.
- O esqueleto ganha `rabo` (as juntas no espaço do abdome parado), `rabo_ang` (o ângulo de cada osso em volta do X)
  e `rabo_balanco`. A `cauda` (o giro do abdome no golpe) caiu de 0,45 para 0,3, porque agora a cauda também se
  curva.

**No C++** (`enxame_corpo.cpp`, versão 2026121102), as peças novas `cauda_0..2` se encadeiam depois do abdome, cada
uma girando na junta dela:
- **de lado, no andar:** uma onda que vai da base para a ponta, cada pedaço atrasado do anterior (0,12 rad cada).
  Parado, balança devagar;
- **para a frente:** armando o golpe, a cauda recua; no golpe, curva por cima do corpo como um escorpião. Com as
  foices erguidas, fica um pouco curvada para a frente.

As outras espécies não têm `rabo` e não mudam. A .so do Linux precisa ser refeita no PC.

**A carcaça** é montada no Blender a partir das peças inteiras, antes do desbaste:
- o corpo desce até a barriga encostar no chão (0,26 m);
- as seis patas abertas, com os pés no chão um pouco mais para fora (o mesmo IK de dois ossos do jogo);
- as foices caídas na frente, com a ponta no chão;
- a cabeça apoiada nas presas;
- a cauda deitada para trás, virada um pouco de lado, com a ponta do ferrão no chão.

A cauda da carcaça dobra lisa: cada vértice mistura os ossos das juntas pela distância ao plano, então não abre
buraco. São 750 triângulos, como antes.

**No jogo:** o bot `--foto-sonda --insetos` ganhou o fim com quatro rastejadores vindo de lado até a sonda (andando,
atacando), mortos pelo cone, que não arremessa, e uma carcaça de perto. As fotos estão em
`tools/capturas/rastejador_tripo/jogo/`. A carcaça fica de barriga no chão, com a cauda deitada atrás, e nada
fica no ar.

**O custo no Mac**, com o bot `--custo-insetos`:
- **Triângulos:** 8.034 vivos, contra 7.900 antes.
- **A horda de 303 insetos:** 19,0 ms por quadro, contra 17,9 ms antes (+18 chamadas de desenho, das três peças
  novas com sombra).

**Falta:**
- ele jogar;
- refazer a .so do Linux no PC na próxima build.

## §264 O corredor é o modelo dele (2026-12-11)

Ele mandou um segundo modelo feito no Tripo para ser o corredor: um bicho de quatro patas finas, duas pinças rentes ao
chão na frente, sem mandíbulas soltas, e uma cauda grande de escorpião. A cauda sobe atrás, dá a volta lá em cima e
desce o ferrão por cima do meio do corpo. Os arquivos dele estão em `tools/referencias/corredor_tripo/` (o FBX e a
textura de 2k).

**A ferramenta virou uma só** (`tools/tripo_insetos.py`, antes `tools/rastejador_tripo.py`):
- Cada espécie tem uma ficha em `ESPECIES`: escala, giro, eixos do corpo, juntas da cauda, filtros das patas e das
  pinças, poses do golpe e da morte, alvos de triângulos.
- Para rodar: `blender -b --factory-startup -P tools/tripo_insetos.py -- <analise|corte|carcaca|exportar> <espécie>`.
- O rastejador saiu igual ao de antes: mesmos triângulos e mesmo esqueleto. Só a cauda mudou de formato, de
  `rabo_ang` para `rabo_base` (a base inteira de cada osso).
- O modelo do corredor veio girado uns 32° em volta do vertical. A ficha agora tem `YAW` para endireitar.
- A ficha escolhe o lado de cada par de patas (`LADO_PAR`). A pinça que vale é a da direita, porque a da esquerda
  cruza para o meio.
- O corte da cauda do corredor segue uma linha pelo meio dos anéis (`RABO_LINHA`), não planos, porque a cauda dá a
  volta por cima do corpo.

**As juntas da cauda** ficam na base, na volta de trás e no começo do ferrão. O corte deu:
- `cauda_0`: da base até as costas;
- `cauda_1`: a volta por cima;
- `cauda_2`: o ferrão.

**No C++** (versão 2026121103):
- **A cauda:** cada osso agora tem a base inteira (`rabo_base`), não só um ângulo em volta do X. Isso serve tanto para
  a cauda reta do rastejador quanto para a cauda torta do corredor.
- **Peças que faltam:** uma espécie sem uma peça (o corredor não tem mandíbulas) não escreve nela e não dá aviso.
- **A carcaça cresce pelo `TAMANHO` da espécie:**
  - Antes ela saía no tamanho do esqueleto, menor que o bicho vivo (o corredor de 2,2 vezes morria pela metade).
  - O `enxame_no.gd` passa o `tamanho` à parte, porque as malhas das carcaças antigas já têm a escala do esqueleto.
  - Isso conserta todas as espécies: as carcaças do couraçado, da matriz e das outras também eram menores que elas
    vivas.

**A carcaça do corredor:**
- A barriga encosta no chão pelos 5% mais baixos do tórax (`BARRIGA`), não pelo ponto mais baixo. As bases das patas e
  das pinças penduradas embaixo deixavam o corpo no ar, em cima das patas duras.
- As patas abrem 1,45 vezes para fora.
- A cauda desenrola e deita para trás.

**O tamanho:** `TAMANHO` do corredor passou de 1,22 para 2,2. Assim o corpo fica do tamanho do corredor de antes. A
cauda chega a uns 4 m de altura, mais alta que a sonda: é o bicho mais alto da horda depois da matriz.

**As fotos:** o bot `--foto-sonda --insetos` ganhou o corredor de perto, dois corredores andando junto com os
rastejadores, e a carcaça do corredor de perto (fotos 06, 08 e 13 em `tools/capturas/sonda/`).

**O custo no Mac**, com o bot `--custo-insetos` no deserto:
- **Triângulos:** 6.989 vivos e 749 na carcaça.
- **A horda de 303 insetos:** 16,6 ms por quadro em média, contra 19,0 ms no §263, e 557 mil triângulos.

**Falta:**
- ele jogar;
- refazer a .so do Linux no PC na próxima build (C++ 2026121103).

## §265 Os modelos Tripo guardados; a couraça volta com as pernas mais longas (2026-12-11)

Ele mandou mais um modelo Tripo, o zumbidor (sem textura nem UV), e eu abri o UV, assei a cor e cortei as asas em
peças. Antes de levar ao jogo, ele parou: "os modelos novos sao bons, mas destoam em acabamento do resto do nosso
jogo, estao tao bem acabados que parecem de outro jogo". Pediu para guardar e voltar à ideia da §258: "aumentar um
pouco as pernas dos insetos que estavamos usando e seguir deles".

**Guardado na branch `insetos-tripo`** (local, sem push; commit dfb19a7 por cima do 10f0e29):
- o rastejador (§262–§263) e o corredor (§264) do jogo;
- o zumbidor em andamento: `tools/referencias/zumbidor_tripo/` (o original, a textura assada e o modelo com UV), o
  passo `pintar` do `tools/tripo_insetos.py` (UV automático e a cor assada no Cycles), as asas como peças do voador e a
  carcaça de asas abertas.

**No main, a couraça da §257 volta:** os `.glb`, o `esqueletos.json` e o `tools/aliens_alta.py` do commit 826f5ef, e o
`TAMANHO` de antes (rastejador 1,44, corredor 1,22). Saíram do main o `tools/tripo_insetos.py`, as fotos em
`assets/insetos/foto/` e as referências dos dois modelos.

**Ficam no main**, porque não atrapalham e servem para depois:
- o C++ 2026121103: a cauda em juntas, peças que faltam sem aviso e a carcaça pelo `TAMANHO`. Isso conserta a couraça
  também: as carcaças dela eram menores que os bichos vivos (o rastejador morria com 70% do tamanho);
- o tipo 4 (`foto`) do `inseto_corpo.gdshader`.

**As pernas mais longas** (`PERNAS_LONGAS` no `aliens_alta.py`, aplicadas em `patas()` e `montar()`): para cada
espécie, a coxa e a canela crescem por um fator, o pé abre para os lados e desce mais. O quadril fica onde estava e o
corpo sobe junto, pela `altura`.

| Espécie | Coxa e canela | Pé para os lados | Pé para baixo | Altura do corpo |
|---|---|---|---|---|
| rastejador | 1,35× | 1,15× | 1,6× | 0,36 → 0,54 |
| corredor | 1,2× | 1,1× | 1,3× | 1,0 → 1,27 |
| cuspidor | 1,3× | 1,1× | 1,5× | 0,8 → 1,16 |
| zumbidor | 1,25× | 1,25× | 1,25× | (voa) |
| couraçado | 1,55× | 1,2× | 1,9× | 0,8 → 1,32 |
| matriz | 1,15× | 1,05× | 1,25× | 1,42 → 1,75 |

O couraçado, que tinha as pernas mais curtas (§258), ganhou mais. Os corpos e os triângulos são os mesmos da §257.

**As fotos:** o bot `--foto-sonda --insetos --bioma=deserto`, em `tools/capturas/sonda/`. A foto 02 (de lado) vai
junto com a mesma vista da §257 (`tools/capturas/aliens_alta/jogo/deserto_lado.png`).

**O custo no Mac**, com o bot `--custo-insetos` no deserto e 303 vivos: 17,2 ms por quadro em média com a pele, 16,6
sem, e 498 mil triângulos.

**Falta:**
- ele jogar e dizer se as pernas bastam;
- refazer a .so do Linux no PC na próxima build (C++ 2026121103).

## §266 O marcador dos lugares de estudo no topo do modelo (2026-12-11)

O defeito que ele anotou (PLANO-SONDA §8): na chaminé de gás, o marcador ficava bem acima do modelo. Ele precisava
virar a câmera para cima até ver o marcador, e só então aparecia o △ de estudar.

**A causa:** a altura da marca (`Planeta._alto`) somava a caixa inteira das malhas do modelo. Nos lugares com vapor,
as bolas da coluna de fumaça e de gás (`nuvem_*`) ficam na malha, mas não se desenham, porque as partículas tomam o
lugar delas (§196). Por isso a marca subia até o alto do vapor invisível. Medido nos quatro biomas, com o topo do que
se vê:

| Lugar | A marca antes | O topo do modelo |
|---|---|---|
| a chaminé de gás (ar), nos quatro biomas | 20,6 m | 8,5 m |
| a boca de magma (energia), em três biomas | 9,6 m | 3,9 m |
| a boca de magma no gelo | 9,3 m | 2,4 m |
| a fonte de água do deserto | 11,5 m | 2,75 m |

Os outros lugares já estavam certos (a copa da árvore na fonte da floresta, na resina e no âmbar é o modelo mesmo).

**O conserto:**
- `LugaresVisual.caixa_visivel` dá a caixa só das superfícies que se desenham. Ela é guardada por malha, e só percorre
  os vértices das malhas que têm vapor. O `Planeta._alto` usa essa caixa e pula o corpo sólido, que não se desenha.
- **O △ não depende mais da marca na tela:** perto do lugar, o botão do estudo fica em cima da sonda mesmo com o lugar
  fora da vista (`TelaSonda._no_mundo`). O anel continua em volta da marca.
- **Nos marcos**, o farol inteiro (a faixa e a marca) vai para o pé deles, no ponto onde o drone lê, e a marca fica na
  altura da leitura. Antes, no meio do marco, a faixa ficava dentro do modelo e a marca no alto dele, a 30 m na
  colmeia e a 18 m no colosso, fora da vista da sonda.

**As fotos:** um modo novo do bot, `--foto-sonda --marcador`. Ele leva a sonda até a chaminé, a boca de magma, um marco
e a nave, na vista do jogo com a tela. Na chaminé tira mais uma foto com a câmera virada para o lado: o lugar sai da
tela e o △ continua (`tools/capturas/sonda/*_marcador_*.png`). No deserto, a marca da chaminé ficou a 10,3 m do chão
(o topo dela mais 1,8 m) e a do colosso a 5,8 m, no pé dele.

**Falta:** ele jogar.

## §267 As quatro espécies que saíram, limpas do C++ (2026-12-11)

O pedido dele: "pode limpar as especieis que sairam do c++". O saltador, o ferrão, o escavador e a vespa-bomba
saíram na §254, mas o C++ ainda sabia fazê-los. O trabalho foi feito por um ajudante; eu conferi compilando e rodando
o bot.

**Os números das espécies ficam:** 1, 6, 7 e 8 viram vagas vazias, para as outras não mudarem de número (o save, o
arquivo da Terra e as tabelas do GDScript vão de 0 a 9). Soltar uma vaga vazia não solta nada e dá um aviso no log.
Antes, um número fora de 0 a 9 caía dentro da faixa (o 42 virava uma matriz).

**O que saiu do C++** (`enxame.cpp`: de 3.768 para 3.073 linhas; versão 2026121104):
- **do saltador:** o bote, o grudar na presa (com `presos` e `sacudir`) e o pulo do muro (com a contagem dos saltos);
- **do escavador:** os túneis (`tuneis`, `cuidar_tuneis`). O cavar dos presos (§90) ficou, porque usa só o estado de
  cavar, sem túnel;
- **da vespa-bomba:** o mergulho, o estouro (também ao morrer) e os eventos dele;
- **do ferrão:** só os números dele.

**No GDScript:**
- o `EnxameNo` perdeu as constantes dos quatro, o sinal do estouro e o "ninguém gruda" das presas;
- `NOMES` guarda os nomes velhos nas vagas, para o arquivo da Terra antigo ainda casar, e `CABE` tem 0 nelas;
- o `jogo.gd` perdeu o tremor da câmera do estouro;
- os testes `tools/teste_enxame.gd` e `tools/foto_enxame.gd` saíram dos bichos que não existem mais.

**Os arquivos:** os quatro `.glb` e as entradas deles no `esqueletos.json`. O `tools/insetos.py -- exportar`, que
refaria os modelos velhos com os dez, agora para com um aviso, a não ser com `--velhos`.

**Ficaram, de propósito:**
- o `_base_fora_do_enxame` (`modo_sonda.gd`): o módulo fora da grade nasceu por causa da vespa, mas tirar muda o jogo;
- o som `vespa_mergulho`, a `cauda` do corpo (sempre 0) e os tipos de estrutura (ninguém mais separa);
- as tabelas `MISTURA` de 10 colunas, com zeros nas vagas.

**As provas:** as duas bibliotecas do Mac compilam sem aviso novo. O bot `--foto-sonda --insetos` (11 vivos, sem
erro), o `tools/teste_presos.gd` (os presos ainda cavam) e o `tools/teste_enxame.gd` passam.

**Falta:** refazer a `.so` do Linux na próxima build do PC. A que está lá é a 2026121103, da build de hoje às 17:36, que
ainda tem as quatro.

## §268 A pintura das partes: as tintas no shader e a folha 2D (2026-12-11)

Das ideias guardadas, ele escolheu: "apenas pintar partes por enquanto basta" (PLANO-SONDA §7, "Personalizar as
cores"). Antes da tela, a folha 2D com três caminhos.

**As tintas no jogo (já funcionando, sem tela ainda):**
- O `chapa.gdshaderinc` (a máquina) ganhou três tintas por peça, `tinta_casco`, `tinta_laranja` e `tinta_grafite`.
  São parâmetros de instância em sRGB; o alfa 0 deixa a cor de fábrica.
- A cor do vértice diz qual tinta usar. O laranja é o saturado e quente. O casco é o quente e pouco saturado, com o
  que sai dele mais escuro (o friso e o fundo dos painéis). O grafite é o escuro neutro, não o vidro azulado.
- Cada tinta guarda o claro e o escuro da cor de fábrica, então os frisos e os fundos seguem a tinta.
- O prata, o cinza, o vidro e as luzes não mudam.
- Não precisou mexer no modelo: a prancha já usa poucas cores.

**As partes** (pelo nome das juntas, `_parte_pintura` no bot):
- o corpo: o casco e o que fica nele;
- a torre: a torre e os berços;
- as armas: metralhadoras, canhão, foguetes, morteiros e bico;
- as patas: quadris, coxas, canelas, pés, pistões e dedos;
- o drone.

**O bot `--foto-sonda --pintura`:** a sonda com tudo instalado, no ângulo da oficina e de dia. Tira:
- os oito esquemas inteiros: fábrica, deserto, gelo, floresta, alagado, noite, alerta e marinha;
- quatro misturas, com uma parte por vez em outra tinta;
- a marinha com as patas e as armas da noite;
- as partes de perto e os pontos das partes na tela (`tools/capturas/pintura/`).

**A folha** (`tools/rascunhos_pintura.py` → `tools/capturas/rascunhos_pintura/folha.png`, no estilo C do HUD):
- **A. Mais uma parte da oficina:** o pincel entra na coluna do menu. O carrossel passa pelas partes da sonda. O card
  mostra a parte de perto, já pintada, e as oito tintas.
- **B. Na própria sonda:** um ponto em cada parte. A escolhida abre um anel de tintas em volta dela, e a sonda muda
  na hora.
- **C. Os esquemas da missão:** a sonda inteira numa tinta. Os esquemas dos biomas se ganham estudando o marco deles,
  como recompensa. O pincel do card leva ao ajuste por parte.

**Falta:** ele escolher o caminho.

## §269 A pintura na oficina: o caminho A no jogo (2026-12-11)

Ele escolheu o caminho A da folha da §268: "gostei da opção de pintura a, na oficina".

**Como funciona** (`scripts/jogo/pintura.gd`, a classe `Pintura`):
- Cada parte tem uma tinta: corpo, torre, armas, patas e drone. Há oito tintas: fábrica, deserto, gelo, floresta,
  alagado, noite, alerta e marinha.
- A escolha é do jogador, não da partida. Ela fica em `user://pintura.json` e vale de uma partida para a outra, como o
  arquivo da Terra. Os bots usam `user://pintura_bot.json`, zerado, então a sonda deles é sempre de fábrica.
- As tintas dos biomas (deserto, gelo, floresta e alagado) começam fechadas. Cada uma abre quando o marco que só aquele
  bioma tem foi estudado em alguma partida: o colosso, o lugar sob o gelo, a colmeia e os monólitos. No teste com tudo
  liberado, todas abrem.
- A tinta se aplica a cada corpo novo (`_novo_corpo`), ao drone e na hora em que se escolhe.
- As partes saem do nome das juntas do modelo (`parte_da_malha`). O bot `--pintura` da §268 agora usa a mesma classe.

**A tela** (`MenuOficina`):
- A coluna ganhou a sexta parte, o pincel.
- O carrossel embaixo tem a sonda inteira e as cinco partes. Cada uma mostra a ficha da tinta dela: um disco com o casco,
  o laranja e o grafite. Embaixo da escolhida fica o nome da tinta, ou "mista" quando as partes têm tintas diferentes.
- Na sonda, um ponto por parte. O da escolhida fica laranja, com a linha até o card; na sonda inteira, todos ficam
  laranja.
- O card mostra a parte de perto pela câmera da peça e a grade 4 × 2 das tintas. A fechada aparece apagada, com o
  cadeado.
- Os botões:
  - o pedido ("pintar") abre a grade;
  - as setas andam por ela e a sonda já aparece na tinta (a fechada não pinta);
  - o pedido de novo ("usar") fica com a tinta;
  - na fechada, o lugar do pedido mostra o cadeado e o marco que a abre;
  - o cancelar fecha a grade e volta à tinta de antes; fechar o menu com a grade aberta também volta.
- Ícones novos: `pincel` e `torre`.

**Conferido** (bot `--foto-sonda --menu-pintura`, fotos em `tools/capturas/telas/pintura_*.png`): "SONDA MENU PINTURA
OK".
- A coluna chega à pintura e não passa dela.
- A tinta fechada não pinta e não é aceita.
- A noite fica nas patas e nas armas, e a sonda inteira aparece mista.
- O cancelar volta as tintas.
- O arquivo foi gravado.
- O bot `--menu` das melhorias continua certo ("as setas andaram... certo").

## §270 O ritmo: as armas pela ficha da colônia e as tintas aos poucos (2026-12-11)

O pedido dele: "não vamos liberar armas e pinturas muito rápido". A experiência deve ser divertida e equilibrada. A cor
nova deve chegar quando o jogador estiver enjoando do mesmo estilo da sonda. As armas não podem sair todas muito
rápido, mas também não podem demorar tanto que a última só chegue na etapa final.

**A medida** (`tools/ritmo.gd`, `godot --headless --path . -s tools/ritmo.gd -- 1.4`):
- Roda 100 planetas: os quatro biomas, 25 sementes cada.
- Usa os lugares, os níveis, as famílias e as horas do jogo, com dois jogadores:
  - o completo estuda tudo, de dentro para fora (13 estudos);
  - o direto faz as seis perguntas e os achados de nível 1 do caminho (7,8 estudos).
- O argumento multiplica a experiência. Nos jogos dele no PC, ela rendeu uns 40% a mais que a conta: 970 em 5 estudos
  no deserto, contra uns 690 aqui, por causa das carcaças e dos lugares da noite.

**Antes** (os preços da §155, sem travas):
- A primeira arma vinha no 2º estudo.
- O completo só tinha todas as armas com 94% do planeta, já na etapa final.
- O direto nunca tinha todas.
- O começo era barato e o fim, caro demais para o que sobrava.

**Agora** (`ModoSonda.MELHORIAS` "ficha"):
- Cada melhoria abre com as perguntas da colônia respondidas neste planeta: a Terra manda o projeto conforme a ficha
  anda. Sem a ficha, a melhoria fica fechada, com o cadeado, o ícone da ficha e quantas perguntas abrem.
- Quando a ficha abre melhorias, a notícia diz "nova(s) na oficina" com os nomes.
- No teste com tudo liberado e nos bots que compram tudo (`ModoSonda.travas = false`), não há trava.
- As listas estão na ordem em que as melhorias abrem.
- Os preços sobem com a ficha. Juntas, as melhorias custam 2.890 (eram 3.350).

| Ficha | Armas | Corpo | Drone |
|---|---|---|---|
| 0 | segunda metralhadora 150 | blindagem 150 | — |
| 1 | minas 180 | — | drone reforçado 120 |
| 2 | foguetes 220, lança-chamas 240 | pernas 150 | — |
| 3 | morteiro 260, drones de apoio 260 | — | escâner rápido 180 |
| 4 | canhão 280, torre aranha 300 | corrida 180 | — |
| 5 | — | — | pulso 220 |

**O resultado medido** (experiência × 1,4, perto da dele):
- A primeira arma vem no 2º estudo. As compras ficam em uma por estudo no começo e uma e meia no meio.
- O completo tem todas as armas no estudo 9,5 (73% do planeta) e tudo no 10,8 (83%). Sobram dois estudos e o último,
  com a sonda completa, e a experiência que sobra vai para os projetos da Terra.
- O direto tem metade das armas no estudo 5,9 (76%). Em metade dos planetas, ele tem todas no fim.
- Com a experiência da conta pura (× 1,0), o completo tem todas as armas com 83% do planeta.

**As tintas** (`Pintura.aberta`, pelo arquivo da Terra, de todas as partidas):

| Tinta | Abre com |
|---|---|
| fábrica | desde o começo |
| noite | 5 estudos (o meio do primeiro planeta) |
| a de cada bioma | o marco que só aquele bioma tem |
| alerta | o primeiro planeta estudado até o fim |
| marinha | 30 estudos (lá pelo terceiro planeta) |

- Isso dá mais ou menos uma tinta nova a cada meia hora.
- A tinta que abre vem com a notícia "tinta nova" e um ponto laranja no pincel e na ficha dela, até a grade ser aberta.
- A conferência acontece a cada estudo e 8 s depois do começo da partida. O alerta da vitória aparece no planeta
  seguinte.
- Na fechada, o lugar do pedido mostra o que falta: os estudos que faltam, o marco ou o planeta.
- O arquivo `user://pintura.json` agora guarda as tintas, as já conhecidas e as novas. O formato antigo ainda abre.

**Conferido:**
- `--menu`: as setas na ordem nova, certas; "o canhão sem a ficha: travado, certo".
- `--menu-pintura`: "SONDA MENU PINTURA OK". De começo só a fábrica abre; com 5 estudos, a noite abre com a notícia,
  uma vez só, e a grade apaga o ponto.
- `--foto-sonda`: "a ficha em 1 abriu minas, drone reforçado"; as 14 compradas sem travas; "SONDA FOTO OK".

## §271 A sonda nos morros: a folha dos três caminhos (2026-12-11)

O pedido dele, que estava na lista futura: "é possível ter um tipo de animação e andar diferente enquanto a sonda sobe
uma inclinação maior (tipo montanhas ou morros) de uns 40 graus ou mais? estilo escalada, mas como uma máquina faria".

**Hoje** (`Andador._corpo` e `_alvo`):
- O pé cai na vertical, onde cairia no plano, e o casco copia o chão pela média dos pés.
- A passada (o tripé) e a velocidade são as do plano. Ela sobe qualquer rampa igual: só a borda do mapa a segura
  (`Pilotagem._esbarrar`).

**A medida** (`tools/rampas.gd`, `godot --headless --path . -s tools/rampas.gd`):
- 24 planetas (6 sementes por bioma), numa grade de 6 m, dentro da serra.

| Bioma | 30° ou mais | 40° ou mais | O mais íngreme |
|---|---|---|---|
| gelo (as cristas) | 45% | 24% | 68° |
| deserto (os lados das mesas) | 10% | 6% | 81° |
| alagado | 0,6% | — | 56° |
| floresta | — | — | 51° |

O morro importa no gelo, onde é um quarto do chão, e nas mesas do deserto.

**A folha** (`tools/rascunhos_escalada.py`, saída em `tools/capturas/rascunhos_escalada/folha.png`):
- Os quadros são de lado. O IK de duas peças é resolvido em 3D, com o pé 1,2 m para fora do quadril, e o desenho é a
  sombra dele: de lado, as patas não ficam dobradas demais.
- **A. A garra:** de 25° para cima, o tripé vira a onda, uma pata no ar por vez. O casco fica rente ao morro, os pés
  giram e cravam a ponta, com jato de neve e vapor nos pistões. A velocidade cai: 60% a 45°, 30% a 60°, e acima de 65°
  ela escorrega meio passo.
- **B. A âncora:** de 35° para cima, ela para e dispara um arpão 12 m morro acima, e o guincho a puxa a 2,2 m/s. Sobe
  até 75°, os lados das mesas. No cabo, anda reto até a âncora; no alto, a âncora solta e volta enrolando. Pede uma
  peça nova.
- **C. O nível:** o casco fica sempre reto, de frente e de lado, como uma escavadeira aranha: as patas de cima dobram
  e as de baixo esticam. Chega até 34°, que é o alcance das patas; acima disso, só em zigue-zague.
- No pé da folha: a tabela que compara os caminhos (começa em, sobe até, a 45°, a mira, no gelo, para fazer).

Falta ele escolher.

## §272 A sonda nos morros: o casco de nível e a garra (2026-12-11)

Ele escolheu juntar os dois caminhos da folha (§271): o C, o casco de nível, até uns 30°, e o A, a garra, acima disso.
Tudo está em `Andador` (`scripts/jogo/andador.gd`).

**A rampa.**
- A cada quadro, a sonda mede a normal do chão a 2,2 m para cada lado do meio (`_medir_rampa`), suavizada.
- Dela saem `rampa` (os graus) e `garra`: 0 até 26° (`GARRA_DE`), 1 a partir de 40° (`GARRA_ATE`), e anda até o
  alvo em meio segundo.
- A `onda` (o andar novo das patas) liga com a garra acima de 0,6 e desliga abaixo de 0,4.

**Até 30°, o nível (o C).**
- O casco copia só 60% do morro para a frente e 70% de lado (`NIVEL_FRENTE`, `NIVEL_LADO`); antes copiava tudo.
- As patas de baixo esticam e as de cima dobram.
- As medidas do modelo mandam: a coxa tem 0,89 m e a canela 2,09 m, e do quadril ao pé a pata vai de 1,2 m a 3,0 m. No
  descanso ela está com 1,54 m, quase toda dobrada. Num morro de 30° com o casco reto de verdade, as de cima não dobram
  o bastante; por isso ele copia um pouco do morro.
- O casco sobe ou desce o que as patas precisam para alcançar os pés (`_alcance`). Ele conta os seis pés no descanso,
  meio passo adiante e meio passo atrás, e escolhe a altura em que nenhuma pata fica dobrada ou esticada além do que
  dá. Contando onde os pés estão no instante, o casco pulava 30 cm a cada passada.

**Acima, a garra (o A).**
- O casco cola no morro: a inclinação vem da normal do chão, e ele fica 20 cm mais baixo (`RENTE`).
- O desenho dos pés deita no morro e cada pé desce pela normal até o chão (`_apoio`, `_no_chao_n`, por bisseção).
- O tripé vira a onda (`_onda_passos`): de cada lado, uma pata no ar por vez, de trás para a frente. O lado direito
  começa um terço depois. Cada pé fica no chão o dobro do tempo, e o alvo vai um passo inteiro adiante.
- Os pés giram 22° com a ponta para dentro do chão (`CRAVA`).
- O baque da pisada fica mais seco e a poeira, quase o dobro (`Pilotagem._pisou`).

**A velocidade pela rampa** (`fator_rampa`):

| Rampa | Velocidade |
|---|---|
| até 15° | toda |
| 30° | 85% |
| 45° | 60% |
| 60° | 30% |
| 70° ou mais | 20% |

- Na garra, a marcha de corrida não vale.
- O escorregar acima de 65° da folha ficou de fora. Lugares de estudo podem ficar no alto das mesas, e a sonda não
  pode ficar sem chegar lá.

**O pé fora de alcance** (`_ao_alcance`): na garra e nos morros, o pé que a pata não alcança anda pelo chão, de 15 em
15 cm, até ela chegar. Acontece passando uma crista, quando o chão do outro lado cai longe.

**O bot** (`--foto-sonda --morro --bioma=gelo [--semente=N]`):
- Acha encostas firmes de 0°, 20°, 33°, 45° e 58°, anda 3 s em cada uma (morro acima, e de lado nas de 33° e 45°) e
  fotografa.
- Mede a rampa, a garra, a velocidade, as patas no ar juntas, o quanto um pé cravado fica longe de onde a pata alcança,
  e o tempo da física.
- `--morro-antigo` roda o andar de antes, para comparar; `--morro-detalhe` mostra os pés quadro a quadro.

Medido no gelo, na semente 4242, nas mesmas encostas:

| Encosta | Pé longe da pata: antes | Agora | Velocidade agora | Física: antes → agora |
|---|---|---|---|---|
| 20° | 0,36 m | 0,24 m | 87% | 0,54 → 0,66 ms |
| 33° | 1,42 m | 0,12 m | 60%, já na garra | 0,75 → 0,87 ms |
| 45° | 0,38 m | 0,40 m | 59%, em onda, no máximo duas patas no ar | 0,61 → 0,87 ms |
| 58°, passando uma crista | 3,79 m | 1,75 m, por um instante | — | 0,63 → 1,01 ms |
| de lado, 33° e 45° | 0,27 m | 0,00 a 0,04 m | — | — |

- Escalando, a física custa uns 0,3 ms a mais por quadro.
- "SONDA MORRO OK".

**O bot principal:**
- Perto da nave caída, ela voltava ao último ponto livre, longe, e o estudo começava sem lugar (32 mil erros no log, com
  o bot dizendo OK).
- `_por_sonda` agora zera o ponto livre, como o Continuar faz: "SONDA FOTO OK", sem erro.
- `--descarga`: os mortos e o choque, como antes.

**Falta:**
- Ele jogar.
- A conferir com ele: o vapor nos joelhos da folha não entrou (é acabamento).

## §273 A fauna: a folha 2D, três caminhos (2026-12-11)

Ele deixou a oficina de trocar o corpo para outro momento e pediu a fauna (PLANO-SONDA §7): "outros seres vivos de
cada bioma, além dos insetos da horda, para o planeta parecer mais vivo", com poucas espécies.

A folha sai de `python3 tools/rascunhos_fauna.py`, em `tools/capturas/rascunhos_fauna/folha.png`. Os quadros são de lado, em
metros, com a sonda em cinza para dar a escala. As luzes são as da noite, nas cores da flora de cada bioma. Os três
caminhos mudam o papel dos bichos, porque a regra da calma (P5) pede que cada sinal diga alguma coisa a quem joga:

| Caminho | Os bichos | No jogo | Para fazer |
|---|---|---|---|
| A. Os gigantes de longe | o andarilho (tripé de 45 m que varre a areia com fios), o monte que anda (gelo), o cacho de bolhas de gás (floresta), a coroa de barbatanas (alagado); os piões no céu de todo planeta | só se veem a 150 m ou mais, numa volta na beira da serra; não mudam o jogo | médio; leve no PC |
| B. Os que avisam | bandos de 5 a 8: os aros (rolam), as lentes (remam no gelo de barriga), os novelos de fios (fecham e caem), as boias de três olhos (afundam) | abrem caminho a 15 m; quando uma onda nasce, os bandos perto do estudo fogem para longe dela e mostram de que lado ela vem; não há bicho perto de ninho vivo | médio; leve no PC |
| C. A cadeia | presas (os saltões de um pé, as velas, os lampiões, os tapetes) e o carniceiro de todo planeta | 1 em cada 3 insetos da onda corre atrás de um bando perto; o carniceiro come uma carcaça em 40 s, e a espécie nova tem de ser lida antes | pesado: o enxame em C++ ganha outro alvo |

- Nos três, a sonda não fere os bichos.
- Todos são de outro mundo. Na primeira versão da folha, os balões e os sinos lembravam água-viva e o lampião tinha
  patas de aranha. Viraram o cacho de bolhas, os novelos de fios e o vaso sobre pés curtos.

Minha sugestão: o B agora, e um gigante do A no acabamento. Falta ele escolher.

## §274 A fauna no jogo: os que avisam (2026-12-11)

Ele escolheu o B da folha (§273): "vamos iniciar com B, mas gostei das outras propostas". O A e o C ficam na lista
futura.

**Os bichos.** Saem do kit orgânico (`tools/fauna_blender.py`, em `assets/fauna/<bicho>.glb`). A cor vai nos
vértices; as luzes de sempre vão em `luz_*` e as da noite em `noite_*`.

| Bioma | Bicho | Triângulos | Partes que mexem |
|---|---|---|---|
| deserto | o aro, 1,1 m | 1.776 | o corpo (rola; parado, deita) |
| gelo | a lente, 1,4 m | 1.232 | as quatro patas-remo |
| floresta | o novelo, 0,9 m | 3.726 | os fios, o miolo e o caroço |
| alagado | a boia, 1 m | 1.904 | os três olhos de talo |

- A membrana do aro acende laranja de noite, os cristais da lente lilás, os fios do novelo rosa, e os olhos da boia
  ficam acesos sempre.
- A primeira lente tinha patas altas com joelho e parecia uma aranha. Virou um remo curto e chato, rente ao gelo.

**O jogo** (`Fauna`, `scripts/mundo/fauna.gd`, montada depois da paisagem):
- **Os bandos:** 6 por planeta, de 5 a 8 bichos, a 22–55 m dos lugares de estudo (os mais perto da base primeiro),
  longe da base (80 m), dos ninhos vivos (80 m) e uns dos outros (35 m). Os de terra moram fora da água e de encosta
  (22°); a boia, na água funda.
- **Calmos:** cada bicho anda um pouco em volta da casa de vez em quando. O aro deitado gira devagar e levanta para
  rolar; a lente rema; o novelo bóia a 0,95 m, girando os fios; a boia balança e mexe os olhos.
- **A sonda a 15 m:** o bando todo foge dela, 16 a 26 m. O aro levanta e rola a 7,5 m/s; a lente recolhe os remos e
  desliza a 6,5 m/s; o novelo fecha os fios num caroço e cai; a boia recolhe os olhos e afunda, nadando para longe. O
  novelo e a boia se abrem de novo depois de 6 s sem susto e com a sonda longe. Depois, todos voltam para casa
  devagar.
- **A onda:** quando uma onda nasce (`ModoSonda._ondas` chama `Fauna.onda`), fogem os bandos a menos de 65 m dela ou
  do lugar. O susto anda a 12 m/s a partir dela: o bando mais perto foge primeiro, longe de onde ela nasceu. Cada
  susto toca o som do bicho (`fauna_<bicho>`, `tools/sons_fauna.py`: o alarme de dois trinados e o barulho do jeito
  de fugir), e o aro e a lente levantam poeira.
- **O ninho caído:** 120 s depois, um bando chega a 35–60 m dele.
- **O custo:** só os bandos a menos de 120 m da câmera se mexem. Os bichos somem a 140 m, e só o corpo faz sombra.

**O bot** (`--foto-sonda --fauna --bioma=<b>`):
- Fotografa o bando calmo.
- Anda com a sonda até ele: ele precisa abrir caminho, sem nenhum à vista a menos de 8 m.
- Solta uma onda de mentira do outro lado de outro bando: ele precisa correr 6 m ou mais para longe dela, ou se
  esconder.
- Fotografa de noite.
- Derruba um ninho de mentira e confere que um bando chega.

Nos quatro biomas: "SONDA FAUNA OK".

| Bioma | Bichos | Correram da onda | Custo por quadro |
|---|---|---|---|
| deserto | 41 | 18,7 m | 0,065 ms |
| gelo | 36 | 21 m | 0,099 ms |
| floresta | 38 | todos escondidos | 0,064 ms |
| alagado | 38 | todos afundados | 0,072 ms |

O bot principal (floresta): "SONDA FOTO OK", sem erro, pior fps 104 no Mac.

**Falta:**
- Ele jogar.
- A conferir com ele: os bichos não desviam das árvores nem das pedras grandes; atravessam.

## §275 Os bichos desviam dos sólidos (2026-12-11)

O que faltava na §274: os bichos atravessavam árvores e pedras grandes. Agora cada destino novo de um bicho (um passo
calmo perto da casa, uma fuga) só vale se dois raios da física passarem:
- um raio reto do bicho até o destino, a 0,7 m do chão;
- um raio de cima para baixo no destino, para ver se há algo em pé ali.

Os raios olham as camadas das árvores e dos sólidos (lugares, ninhos, prédios, pedras grandes). O terreno está na
mesma camada que os sólidos, então um raio que bate no próprio chão, numa lombada, não conta como obstáculo.

- **Na fuga:** se o caminho reto está fechado, o bicho tenta virar até ±126° e encurtar a fuga para 60%. Se nada
  passa, fica onde está.
- **Calmo:** se a casa está atrás de um sólido, ele espera o próximo sorteio.
- **Ao nascer:** os bandos e cada bicho também nascem só em chão livre.

Os raios saem só quando um bicho escolhe destino, não a cada quadro. O custo por quadro continua entre 0,06 e 0,2 ms.

**O bot** (`--fauna`) agora:
- conta os bichos dentro de algo sólido no fim, e diz em quê;
- conta os caminhos recusados;
- se a sonda empaca a caminho do primeiro bando, tenta outro.

| Bioma | Rodadas | Dentro de sólido | Caminhos recusados |
|---|---|---|---|
| deserto | 1 | 0 | 5 |
| gelo | 3 | 0 | 0 a 1 |
| floresta | 1 | 0 | 0 |
| alagado | 1 | 0 | 0 |

Antes do filtro do chão, a primeira versão recusava 36 caminhos no gelo. A lente não conseguia fugir da onda e
correu 2 m na direção dela. Com o filtro, correu 13 a 21 m para longe.

Numa rodada do gelo, antes do log que diz em quê o bicho estava, um bicho ficou dentro de um sólido. Não se repetiu
nas três seguintes. O bot agora escreve em quê, para a próxima vez.

## §276 A folha da história (2026-12-11)

Ele pediu: "vamos pra historia, o restante pode ser depois". O resto da lista futura (a oficina de trocar o corpo, a
fauna A e C, os insetos nativos) fica para depois.

**O que existe hoje:**
- O mundo está posto: a Terra manda sondas, o drone é a mente (a fagulha) e a horda acorda com o estudo.
- Há pedaços soltos: as 12 linhas das caixas-pretas, a ficha da colônia com as seis perguntas, o feixe do último
  estudo e o Arquivo da Terra entre as partidas.
- Falta o fio: ninguém responde, não há mistério e não há fim.
- O rascunho antigo da §4 (a sétima sonda, o enxame que é um só, o "venham ou não venham") nunca foi decidido.

**A folha** (`tools/rascunhos_historia.py`, `tools/capturas/rascunhos_historia/folha.png`) tem três caminhos. Cada um
traz o arco pelos quatro planetas vencidos, como as falas aparecem no jogo e o fim.

Nos três:
- O arco anda pelos planetas vencidos: quatro, um por bioma na ordem do sorteio, e depois sem fim.
- A história se conta onde o jogo já fala: a descida, o aviso em cima à esquerda, a tela do fim e uma página nova no
  Arquivo da Terra.
- Não há cena nem voz falada; as linhas são poucas e curtas.

| Caminho | A ideia | Quem fala | O fim | Para fazer |
|---|---|---|---|---|
| **A. A Arca** | uma nave com 3.400 pessoas dormindo espera os relatórios | a Arca e a vigia, a única acordada | o relatório final escolhe o destino entre os planetas vencidos, ou nenhum | médio: umas 30 falas, a nota de cada planeta pela ficha, a tela do relatório final |
| **B. O que guarda o planeta** | a horda é um ser só, o mesmo em todo planeta | a própria sonda, num diário | no coração dele (um lugar novo), transmitir tudo ou calar | médio a pesado: as falas abrem com as leituras; o coração e a tela da escolha |
| **C. A mesma fagulha** | as sondas de antes são a mesma mente, com a voz da sua | as caixas-pretas, e no fim a Terra | a primeira resposta da Terra: "Recebido." | baixo a médio: onde o drone caiu numa partida, nasce um destroço numa partida seguinte, com a linha daquela partida |

A folha diz que dá para juntar: o C cabe em qualquer um, e o A e o B se somam. Quatro planetas no arco é uma
proposta; quantos planetas fica com ele (PLANO-SONDA §7).

**Falta:** ele escolher.

## §277 A história A: o roteiro e a folha do fim (2026-12-11)

Ele escolheu o A da §276 (a Arca) e pediu:
- tocar o coração de quem joga: a vigia, acordada sozinha, conta coisas pessoais; sabe que o tempo acordada não
  volta e talvez não veja o destino;
- a sonda vai entendendo que as caídas antes eram ela (cópia e continuidade);
- a escolha final pesa as vidas de quem vai descer e as sondas mandadas e abandonadas, que sentiram;
- um depois do fim, para seguir jogando com o que ganhou, ainda ligado à história.

**O roteiro** (`docs/HISTORIA.md`) traz quem é quem, o tema, como se conta, o arco planeta a planeta com as falas, a
derrota, as caixas-pretas novas e o que fazer no jogo.

Quem é quem:
- **A sonda** é a sonda 9 na primeira partida; cada partida soma uma.
- **A Arca** tem 3.400 pessoas dormindo e 61 anos de viagem, e fala como sistema.
- **A vigia, Dalva**, é a única acordada, num turno de vinte anos, onze já passados. O nome fica para ele trocar.
- **As sondas de antes** são cópias da mesma mente, deixadas sem resposta pelo protocolo.

O tema:
- **Quem fica acordado para os outros dormirem:** a vigia e a sonda são a mesma coisa em duas formas.
- **Cópia e continuidade.**

O arco tem dois fios pelos quatro planetas vencidos:

| Planeta | A vigia | A sonda |
|---|---|---|
| 1 | a espera, o dia que ela inventou | — |
| 2 | o nome dela | a assinatura nas caixas-pretas; a vigia: "Eram você" |
| 3 | o módulo 14 falha, com o leito dela; "Chego aí com noventa anos, se chegar" | a lembrança do hangar ("Só uma de nós esteve lá") |
| 4 | "Alguém tem que ficar acordado para os outros dormirem" | a sonda 5, ainda ligada, pede para não ser apagada |

A derrota entra na história:
- A sonda nova é outra cópia: "Mandaram a sonda 10. Eu sei que você não é a mesma."
- A queda do jogador vira destroço num planeta seguinte do mesmo bioma, com a linha daquela partida.

A vigia só fala na calma, de 3 a 5 vezes por planeta.

**A folha** (`tools/rascunhos_historia_a.py`, `tools/capturas/rascunhos_historia/folha_a.png`) tem o arco em cima e
as duas decisões dele.

A escolha final, no último estudo do 4º planeta. Em todos, "nenhum" é legítimo:

| Caminho | O que se escolhe |
|---|---|
| 1. O protocolo | o destino, e cumprir o protocolo (as sondas do planeta apagam no pouso) ou poupar as sondas |
| 2. O relatório inteiro | o destino, e mandar os diários das sondas (os avisos salvam gente, mas o medo delas aciona o protocolo) ou mandar limpo |
| 3. A balança no destino | uma escolha só: o planeta mais seguro é onde mais sondas ainda estão ligadas |

O depois do fim:

| Caminho | O que é | Para fazer |
|---|---|---|
| 1. A colônia desce | ficar no planeta escolhido e defender as cápsulas | pesado |
| 2. As sondas que ficaram | buscar as sondas antigas ainda ligadas, planeta a planeta | médio |
| 3. A próxima vigia | outra vigia, planetas novos mais duros, uma carta por planeta | baixo |

Os do depois se juntam.

**Falta:** ele escolher o fim e o depois, e ler as falas. A tela do relatório final e a página da conversa no
arquivo ganham folha própria depois disso.

## §278 A folha da Arca: a animação e a forma (2026-12-11)

Ele pediu: "poderiamos colocar uma animacao simples mostrando a nave colonia pelo espaço enorme e o modulo com a base
se aproximando de algum planeta. se precisar de arte 3d podemos procurar".

**O que existe hoje:**
- O menu é a órbita: a `Nave` (o módulo de pouso do meio da base, preso ao estágio de órbita) sobre o planeta.
- Novo jogo corta para a página do relatório (§228: a descida de 12 s saiu, pela escolha dele).
- O céu, a nebulosa e o planeta já são shaders do jogo. A única forma nova é a Arca.

**Arte de fora:** não precisa. A Arca nasce no kit Blender como os outros modelos (PADRAO-MODELOS), para a cara do
jogo ficar igual. Se faltar detalhe no casco, entram texturas CC0, como nos marcos.

**A folha** (`tools/rascunhos_arca.py`, `tools/capturas/rascunhos_arca/folha.png`) traz o roteiro de câmera em
quadros.

A animação:

| Caminho | O que é | Quando | Quanto |
|---|---|---|---|
| 1. O prólogo | a Arca muito longe, o casco passando, o módulo se soltando, o módulo sozinho rumo ao planeta, a órbita | uma vez, na primeira partida; fica no arquivo para rever | uns 30 s |
| 2. A viagem a cada planeta | a Arca solta o módulo, ele vira para o planeta sorteado (com as cores dele), queima o motor e a página cobre | a cada Novo jogo | uns 10 s, com a carga por baixo |
| 3. O menu na Arca | a Arca é o fundo do menu, com o planeta pequeno ao longe; Novo jogo solta o módulo | sempre, no menu | uns 5 s na saída |

- No 1 e no 2, a fala da Arca do roteiro vai em legenda.
- O 1 e o 3 se juntam.

As formas da Arca, uns 2 km:

| Forma | O que é | O módulo 14 apagado |
|---|---|---|
| A. O fuso com o anel | a espinha, o escudo redondo e o anel que gira com os módulos de sono | um módulo do anel |
| B. O cacho | cachos de cápsulas de sono ao longo da espinha, um por módulo | um cacho inteiro |
| C. O escudo e o trem | um bloco de gelo na frente e o trem de módulos com os radiadores | um vagão; o gelo vai gastando |

Nas três, a luz âmbar do corredor da vigia fica sempre acesa. Dali em diante, a Arca acompanha a história.

**Falta:** ele escolher a animação e a forma, além do fim e do depois da §277.

## §279 O motor da história: a Arca, a vigia e as quedas (2026-12-11)

Ele escolheu: "historia 1, pos game 2. animacao vamos na 1 com nave c". Isso quer dizer:
- o fim é o 1, o protocolo;
- o depois do fim é o 2, as sondas que ficaram;
- a animação é o prólogo, com a Arca C, o escudo e o trem.

As escolhas estão anotadas no `docs/HISTORIA.md` §10. Este passo põe no jogo o que o roteiro já tinha, dos quatro
planetas; o fim e o depois ainda esperam a folha das telas.

**A `Historia`** (`scripts/jogo/historia.gd`) nasce com a partida, depois do modo da sonda:
- **As falas.** São dados: quem fala (a Arca, a vigia, a sonda), de que planeta em diante e o gatilho. Os gatilhos
  são a descida, o primeiro estudo, a calma, a noite, a segunda caixa-preta, a fala de antes, o pedido do último
  estudo e a vitória.
- **O arco.** Anda pelos planetas vencidos, e o capítulo fica fixo na partida.
- **O arquivo.** O que já foi dito fica no arquivo da Terra (`historia.vistas`), fora do save. Fala vista não volta,
  e a que não coube num planeta passa para o seguinte.
- **A calma.** A vigia fala só na calma:
  - a primeira vez, depois de 60 s de partida;
  - depois, uma a cada 5 min;
  - sempre depois de 20 s de calma seguida.

  As falas com gatilho entram na frente, com 4 s de calma. Entre duas falas seguidas há 7 s: a de antes ainda
  está na tela, e fica uma conversa.
- **O aviso.** Sai em cima à esquerda, por 16 s, com o ícone novo da Arca (o trem de módulos com o escudo) ou da
  vigia (o rádio), e com o som novo `historia_radio`: chiado curto e dois bipes, baixo
  (`tools/sons_historia.py`). Depois de dizer o nome, a vigia vira "Dalva" no título.
- **A descida.** A linha da Arca aparece no alto da página da carga, sem atrasar a carga: "Arca para a sonda 9. São
  3.400 dormindo e 61 anos de viagem. Aguardamos o seu relatório." A sonda é a 9 na primeira partida e conta mais
  uma a cada partida nova.
- **A tela do fim.** Na vitória, a Arca e a vigia respondem ("Ficha recebida. Planeta 1 de 4." e "Guardei a sua
  ficha junto com as minhas coisas..."). Na queda do drone, se a vigia já falou: "Perdi o seu sinal. Vou ficar
  olhando para a tela mais um pouco."

**As caixas-pretas.** Do 2º planeta em diante, as linhas de quem as sondas eram saem antes das 12 de hoje, com o
número da sonda, duas por planeta. A do hangar (sonda 2) e a da sonda 5, que ainda está ligada, saem na primeira
caixa do 3º e do 4º planeta. A sonda responde à do hangar ("Eu lembro da mão. Só uma de nós esteve lá."). Os números
das sondas de antes agora são sempre menores que o desta.

**As quedas.** Quando o drone cai, a queda vai para o arquivo (`historia.quedas`) com o bioma, se era noite, em que
estudo, quantos corpos foram perdidos e o lugar. Numa partida seguinte do mesmo bioma, ela vira o destroço 0, e a
caixa-preta conta a queda: "Caí no gelo, de noite, no terceiro estudo. Perdi o corpo duas vezes. Estudava uma chaminé
de gás." A sonda responde: "Essa era eu. Eu não lembro de cair." Na partida depois da queda, a vigia sabe: "Mandaram a
sonda 10. Eu sei que você não é a mesma. Vou falar com você do mesmo jeito."

**O bot `--historia`** usa o arquivo dos bots, zerado, e esperas curtas. Ele passa pelos quatro capítulos e confere
cada fala: as da calma, a noite, o "Recebido.", a assinatura, "Eram você... Você é a nona.", o nome, o hangar e a
resposta, a sonda 5, o pedido do último estudo, a queda no arquivo e lida de volta, a cópia e as duas linhas da tela
do fim. No gelo deu **SONDA HISTORIA OK**, com 0,03 ms por quadro. Fotos em `tools/capturas/sonda/*_historia_*`.

**Falta:**
- a Arca C no kit Blender e o prólogo;
- a folha das telas do relatório final (o protocolo) e do arquivo (a conversa e a rede);
- depois, o fim e o depois do fim.

## §280 A Arca C e o prólogo (2026-12-11)

**A Arca** (`tools/arca_blender.py` → `assets/arca/arca.glb`, no kit; `scripts/inicio/arca.gd`) é a forma C da folha
§278, o escudo e o trem. A escala é a do módulo da órbita (1 unidade = 10 m), e a Arca tem uns 2,1 km. As partes, da
frente para trás:
- o bloco de gelo lascado na frente, em facetas, preso por seis vigas;
- a ponte da vigia, com a luz âmbar do corredor (que segue pelos vãos do trem) e o prato da antena;
- o trem de 16 vagões de sono em volta da espinha, com três janelas acesas em cada face;
- três pares de radiadores;
- o tanque com a folha dourada, o motor com a chama azul, e a doca laranja onde o módulo viaja preso.

São 10 mil polígonos e 965 KB. O jogo troca os materiais do kit pelas chapas da Arca. A Arca acompanha a história
(`capitulo(c)`): o gelo gasta 14% a cada planeta, e as janelas do vagão 14 apagam do 3º planeta em diante.

**O prólogo** (`scripts/inicio/prologo.gd`) roda uma vez, no primeiro Novo jogo: o arquivo da Terra guarda
`prologo` nas falas vistas. Tem 30 s em cinco planos, com a fala da Arca em legenda:
1. "Arca.": ela longe, um risco com a chama;
2. "3.400 dormindo.": o casco passando perto, com as janelas;
3. "Arca para a sonda 9.": o módulo se solta da doca com os foguetinhos, e a Arca segue;
4. "Aguardamos o seu relatório.": o módulo sozinho, de motor aceso, rumo ao planeta de destino, que cresce;
5. a órbita de hoje, e a página do relatório cobre como sempre.

✕ ou ○ pulam. Monta na cena da órbita: o céu, o sol, o planeta e o módulo (`Nave`) são os dela, e a Arca é a única
peça nova. No espaço, o lado da Arca sem sol ficava preto; uma luz de enchimento fria resolveu.

O bot `--foto-prologo` tira uma foto no meio de cada plano e uma da página, e deu **PROLOGO FOTO OK**. As fotos estão
em `tools/capturas/prologo/`. O bot da órbita (`--foto-orbita`) pula o prólogo, e a página da carga mostra a linha da
Arca no alto. Rever o prólogo no arquivo entra com a folha da página da conversa.

## §281 A folha das telas da história (2026-12-11)

Faltam três telas novas, e a regra é folha 2D antes (`tools/rascunhos_telas_historia.py` →
`tools/capturas/rascunhos_historia/folha_telas.png`). São três caminhos para cada uma.

**O relatório final.** Sai no último estudo do 4º planeta e pede o destino da Arca (ou nenhum) e o protocolo de pouso,
que desliga as sondas do planeta.
1. **Duas perguntas:** primeiro o destino, depois o protocolo, em cartões grandes como os do fim de hoje. O segundo
   cartão mostra quantas sondas ainda estão ligadas no planeta escolhido.
2. **A mesa da vigia:** uma tela só, com o destino, a chave do protocolo (começa ligada, como o manual manda), a fala
   da Dalva e as duas assinaturas, a da sonda e a dela, antes de transmitir.
3. **A página do relatório:** a mesma página da carga, agora a final. Mostra os quatro planetas com as fichas, e a
   escolha fica escrita nas duas últimas linhas. O jogo começa e termina na mesma página.

**A conversa, no arquivo da Terra.** Uma aba nova, para reler e rever o prólogo.
1. **O fio:** as falas em ordem, com um divisor por planeta.
2. **Os capítulos:** um item por planeta, mais o prólogo e as quedas, como as abas de hoje.
3. **As vozes:** um item por quem falou. As sondas de antes e as quedas do jogador ficam lado a lado, iguais, e as
   que ainda estão ligadas ganham o ponto vermelho.

**A rede, no depois.**
1. **O mapa:** na escolha do próximo planeta, os planetas vencidos com as luzes das sondas ainda sozinhas.
2. **A aba da rede:** cada sonda trazida, com a fala e o presente que deu.
3. **As vozes na partida:** as trazidas falam na calma, como a Dalva, e um aviso aponta para a sonda ligada mais perto.

Em todas, o resgate é um estudo no destroço da sonda ligada, com a horda.

**Falta:** ele escolher um caminho de cada tela, que pode ser juntando caminhos. Depois vêm as falas dos três fins
(cumprir, poupar, nenhum) e o depois.

## §282 O relatório final, a conversa no arquivo, a rede, e ficar no meio da história (2026-12-11)

Ele escolheu "3,2,3": a página do relatório para o fim, os capítulos para a conversa e as vozes na partida para a rede.
E perguntou como a história segue se ele vencer um planeta no meio e **ficar** nele.

**Ficar no planeta.** Antes, ficar e depois Continuar fazia o capítulo andar, porque o capítulo contava os planetas
vencidos, e o de agora já contava. Agora o capítulo é o do planeta: os vencidos antes dele (`Historia.capitulo_de`).
Ficar segura a história ali: a Dalva fala de quem ficou (`FICAR`, uma fala a cada 10 min, em vez de 5), e a revelação
do capítulo seguinte só vem no planeta seguinte. Partir, pela pausa, tem a despedida dela na tela do fim; cair depois
de ficar tem outra ("Você já tinha cumprido. Ficou por quê?"). Ficar depois do 4º é o depois do fim. A página da
carga, no Continuar de um planeta estudado, diz "Planeta estudado, ficha recebida. A viagem segue."

**O relatório final (caminho 3).** Sai na tela do fim do último estudo do 4º planeta (`RelatorioFinal`, por cima do
fim). É a página da carga, agora a final: a linha da Arca, "Para onde a Arca vai", os planetas vencidos com o anel do
bioma, as sondas ainda ligadas (pontos vermelhos) e a ficha de cada um, e "nenhum · seguir procurando". Embaixo, o
destino escrito com o cursor, o protocolo de pouso (cumprir ou poupar as sondas, com o peso em vermelho) e transmitir.
A resposta se escreve na página (a Arca, a Dalva e, quando o destino é o planeta de agora, a sonda), e as mesmas linhas
ficam na tela do fim. As falas dos três fins estão em `Historia.FINS` e `FIM_AQUI`.

**A rede (caminho 3).** No depois do fim, cada planeta tem uma ou duas sondas antigas ainda ligadas, nos destroços
(fixas por planeta, guardadas no arquivo). O destroço delas pisca três vezes e para (o SOS), e um feixe de lugar
de estudo sobe dele. Na calma, um aviso aponta a mais perto ("sonda 5 · ainda ligada · 490 m para o sudoeste"). O
resgate é um estudo no destroço, com a horda; no fim, a sonda entra na rede, diz a primeira fala e dá 250 de
experiência. As trazidas falam na calma, alternando com a Dalva (`REDE`, `DEPOIS`). A pausa mostra a fileira da rede
(`FileiraRede`): as trazidas em ciano, as ligadas deste planeta em vermelho. No HUD, nada novo.

**A conversa no arquivo (caminho 2).** A aba CONVERSA: o prólogo (✕ revê, na órbita), um item por planeta com os
pontos das falas, as quedas e, no depois, a rede. O card mostra as falas do item em ordem, com quem falou na cor
dele; quando não cabem, ✕ passa a página.

Os bots:
- `--historia`: agora também fica no planeta e confere que o capítulo não andou, que a Dalva falou de quem ficou e
  que a despedida saiu ao partir. **SONDA HISTORIA OK**.
- `--historia-final` (novo): põe três planetas vencidos no arquivo dos bots e vence o 4º; escolhe o destino aqui e
  poupar, transmite, confere a escolha e a tela do fim; fica, confere o chamado da sonda ligada, simula o resgate,
  confere a rede e a voz, e fotografa a pausa e a conversa. **SONDA HISTORIA FINAL OK**.
- `--foto-sonda` (deserto): **SONDA FOTO OK**, 23 fotos, 0 SCRIPT ERROR, pior fps 77.
- `--foto-arquivo`: **ARQUIVO FOTO OK**, com a foto da aba nova.

Fotos em `tools/capturas/sonda/*historia_final*`, `*historia_rede*`, `*historia_arquivo*` e
`tools/capturas/arquivo_7_conversa.png`.

## §283 Os pensamentos da sonda, e a folha da pausa (2026-12-11)

Ele pediu: quem para com frequência para apreciar a vista, ver ou ouvir o planeta, lê pensamentos da sonda que ficam
cada vez mais vivos; quem corre de estudo em estudo quase não cria vínculo. E com cuidado para não disparar vários
pensamentos para quem largou o jogo ligado: um por calma, sem mexer no controle, depois de uma ação.

**A parada que conta** (`Pensamentos`, `scripts/jogo/pensamentos.gd`, filho da `Historia`): a sonda andou 8 m desde
o último pensamento (a ação), parou e ficou 14 s parada na calma (sem inseto perto, drone guardado, fora de menu),
longe de uma fala do rádio (8 s) e de outro pensamento (70 s). Sai um por parada; para o próximo, ela tem de andar de
novo. Quem largou o jogo vê no máximo um. Se a câmera girou na parada, o pensamento é de quem olha; tudo quieto, de
quem ouve.

**O tom** vem de quantas paradas já deram pensamento, no jogo todo (`historia.contemplou`, no arquivo): 0 o registro
(a sonda só mede: "Vento constante. Nada para anotar."), 3 a curiosa, 7 a pessoal, 13 a sentida e 21 a viva ("Eu paro
porque quero. Não está em protocolo nenhum. Acho que isso sou eu."). São 52 pensamentos, uns de cada bioma, da
noite ou do dia, de quem olha ou de quem ouve, e uns que só saem depois de uma fala da história (a Dalva dizer o
nome, a sonda saber que é a nona, o protocolo das sondas antigas), depois de uma queda (a cópia lembra de uma colina
que nunca viu) e no depois do fim. Escolhe o de tom mais alto que ainda não saiu, o mais justo para o lugar; sem
nenhum novo, o mais antigo. O vínculo é de quem joga: passa de uma cópia da sonda para a seguinte.

Na tela, por enquanto, é um aviso (título "pensamento", sem o chiado do rádio), com a cor esquentando do azul frio ao
dourado com o tom. A aba CONVERSA do arquivo ganhou "os pensamentos", na ordem em que saíram.

O bot `--contemplar` anda e para (sai um, de quem ouve), fica 14 s largado (nenhum outro), anda, para e gira a câmera
(um de quem olha), põe 25 paradas no arquivo (o tom vivo) e anda 8 s sem parar (nenhum). **SONDA CONTEMPLAR OK**.
O `--historia` segue **OK**.

**A folha** (`tools/rascunhos_pausa_pensamento.py` → `tools/capturas/rascunhos_historia/folha_pausa_pensamento.png`):
- **A pausa:** com a ficha e a rede, a coluna centrada passou da tela (o "Sair do jogo" some embaixo) e em cima sobra
  um vão grande. Os caminhos: 1 duas colunas (os botões do alto à esquerda, o planeta num cartão à direita); 2 a
  coluna compacta, do alto; 3 a fileira de ícones embaixo, com o planeta no alto.
- **O pensamento:** 1 o aviso, como agora; 2 a legenda no terço de baixo, sem caixa, entrando e saindo devagar; 3 o
  texto pequeno em cima da sonda, no mundo.

**Falta:** ele escolher um caminho de cada.

## §284 A pausa em duas colunas e o pensamento em legenda (2026-12-11)

Ele escolheu "1,2": a pausa em duas colunas e o pensamento como legenda.

**A pausa** (`Pausa`): o título e os sete botões começam do alto, à esquerda (y 96), e cabem todos; antes, a
coluna centrada empurrava o "Sair do jogo" para fora da tela. O planeta vai para um cartão à direita, no jeito do
card do arquivo da Terra (fundo escuro, filete laranja): o nome, o bioma (e "estudado"), a ficha da colônia, a rede
(no depois do fim) e o que o save diz. A sonda fica no meio, à vista. A tela dos controles esconde os dois.

**O pensamento** (`HudJogo.pensamento`): uma legenda centrada, sem caixa nem ícone, na letra inclinada, logo acima da
antena da sonda (a última linha a 57,5% da altura; as outras sobem), com o contorno escuro para ler na neve e na
areia. Entra em 1,4 s, fica, sai em 2,2 s (11 s ao todo); a cor é a do tom. A sonda andou, ela sai. O rádio espera o
pensamento acabar, e o pensamento espera 16 s depois de uma fala do rádio (o aviso dela já saiu): os dois nunca
disputam a tela.

Os bots: `--contemplar` **OK** (no gelo e no deserto), `--historia` **OK**, `--historia-final` **OK** (com a foto da
pausa nova) e `--foto-sonda` no deserto **OK**, 23 fotos, 0 SCRIPT ERROR. No `--foto-sonda` saiu um pensamento numa
parada de verdade, com os tempos de jogo.

## §285 A build no PC com §274–§284 (2026-12-12)

A pedido ("envia uma build pro pc"), do commit fe232ec:
- a build Linux foi para `~/Games/RelatorioFinal`, com a `.so` do enxame compilada no PC (versão 2026121104, md5
  `17bfce7f…`; a do `bin/` do Mac era outra e foi trocada pela do PC);
- o jogo não estava aberto; o save e o arquivo da Terra de lá foram copiados antes para
  `~/Builds/relatorio-final/save-2026-12-12`;
- o teste rápido lá (sem janela, 1.500 quadros, `--sonda`): o jogo montado em 16 s, a biblioteca na versão
  2026121104, a história no capítulo 0 e nenhum erro de script (só os avisos de sempre ao fechar).

Entram nela a fauna B (§274–§275), a história com a Arca e o prólogo (§279–§281), o relatório final, a rede e a
conversa (§282), os pensamentos (§283) e a pausa em duas colunas (§284). Falta ele jogar.


## §286 O acabamento da Arca do prólogo: o motor em cruzeiro e mais detalhe (2026-12-12)

O pedido: "a arca por exemplo nao precisa do motor ligado jogando fogo, acho que apenas brilhando um pouco
representando que esta em modo cruzeiro ja fica bom. o resto do modelo também pode ser um pouco mais trabalhado em
detalhes." A forma continua a C que ele escolheu (§280): o escudo de gelo, o trem de 16 vagões, o motor atrás.

**O motor em cruzeiro.** Saíram as duas plumas somadas (os cones de 70 e 34 unidades) de `scripts/inicio/arca.gd`.
Agora o nó `chama` é a casca de dentro do bocal e o disco da garganta, com `arca_brilho.gdshader`: um azul que vem
forte da garganta e some até a boca (`pow(1 - t, 2.4)`), respirando 18% a cada 5 s; mais um halo fraco (um quadro de
22 virado para a câmera, logo depois da boca: dentro do bocal ele virava uma tampa). De longe, no plano 1, sobra um
ponto azul pequeno na popa; de trás, o bocal aceso por dentro.

**O modelo** (`tools/arca_blender.py`: 30 mil faces, 61 mil triângulos; o arquivo foi de 1,0 para 2,7 MB):
- o escudo: a lente de gelo em 22 facetas com lascas soltas na frente, a placa de trás com o friso, 12 grampos com a
  ponta laranja, as caixas de serviço, e a armação com o anel de vigas e a treliça até a ponte;
- a ponte: os aros, a segunda fileira de janelas (os quartos da vigia), a antena grande e o mastro com duas
  pequenas e o chicote, os sensores de baixo, os foguetinhos nas quatro quinas e a escotilha lateral;
- os vagões: o casco octogonal com as pontas chanfradas e o friso escuro nas duas pontas, a faixa escura das
  janelas em cada face com duas fileiras de seis janelas menores (30% delas com a luz baixa, âmbar, no nó
  `janelas_NN_fraca`, filho do `janelas_NN`: o vagão 14 continua apagando inteiro), os dois canos e as caixas em
  cada quina, a marca laranja e uma antena pequena em três vagões;
- entre os vagões, o túnel com o anel de vedação e os canos; nos vãos dos radiadores, a treliça;
- os radiadores: a junta, a coletora laranja e os painéis em quatro trechos com moldura e nervuras;
- o motor: o tanque com a folha dourada, as cintas e as nervuras, a parede de trás, a estrutura de empuxo, três
  bobinas douradas em volta da garganta, o bocal aberto com as nervuras e o lábio, e os foguetinhos;
- a doca: os braços com os grampos, a plataforma, uma treliça e as duas luzes;
- as luzes de navegação: vermelha a bombordo e verde a boreste (no escudo e na boca do motor) e os estrobos brancos
  nas pontas, piscando duas vezes a cada 1,7 s (`arca.gd`).

**As chapas** (`arca_chapa.gdshader`, PADRAO-MODELOS §7): a foto de chapa pintada da sonda (CC0,
`assets/armaduras/texturas/blue_metal_plate`, a mesma da §248, com a mesma média de brilho e aspereza) pelos três eixos
no espaço do modelo, sem UV; os frisos das placas desencontradas como tijolos, com o tom de cada placa variando um
pouco (no casco e mais fraco no grafite; nos canos, vigas e no laranja, sem frisos); nos cilindros (a ponte e o
tanque) as placas correm em volta do eixo; a folha dourada amassada, com o brilho mudando de dobra em dobra.

Conferido: `--foto-prologo` (PROLOGO FOTO OK), e uma vista de teste de lado e de trás para o brilho do motor (o plano
1 vê a Arca quase de través, então o brilho ali é só um ponto). A folha `tools/capturas/prologo/arca_antes_depois.png`
põe os planos 1 a 3 antes e depois. O módulo de pouso (plano 4) continua com a chama dele: ele não foi citado, e ali
ele está freando para descer.

## §287 A build no PC com a Arca nova, e o custo do prólogo medido lá (2026-12-12)

A pedido ("manda a build pro pc, pode reabrir o jogo"), do commit 21ccc50:
- o bot do prólogo (`--foto-prologo`) agora mede cada plano: o tempo da GPU (o Vulkan mede; o Metal do Mac dá 0) e
  o quadro, médio e pior, sem o escuro dos cortes e sem os quadros da foto (gravar o PNG trava uns 140 ms);
- o jogo aberto no PC foi fechado (`kill -TERM`), o save copiado para `~/Builds/relatorio-final/save-2026-12-12b`, a
  build foi para `~/Games/RelatorioFinal` (a `.so` do enxame é a do PC, 17bfce7f);
- o teste rápido lá (sem janela, 1.500 quadros, `--sonda`): saiu com 0, nenhum erro de script, montado em 16,9 s;
- o bot do prólogo com janela no Modo Jogo (`systemd-run`, RTX 3060 Ti, 1600×900, preso nos 60 Hz):

| Plano | GPU média | GPU pior | Quadro médio | Quadro pior |
|---|---|---|---|---|
| 1 longe | 4,09 ms | 8,11 ms | 16,57 ms | 32,54 ms |
| 2 o casco | 5,80 ms | 6,17 ms | 16,60 ms | 24,50 ms |
| 3 a doca | 3,93 ms | 8,23 ms | 16,69 ms | 24,39 ms |
| 4 rumo ao planeta | 5,08 ms | 6,61 ms | 16,62 ms | 24,30 ms |
| 5 a órbita | 4,97 ms | 8,70 ms | 16,75 ms | 29,76 ms |

A GPU fica bem abaixo dos 16,7 ms dos 60 fps em todos os planos (a Arca nova, com 61 mil triângulos e a chapa pelos
três eixos, custa uns 6 ms no plano mais perto). O quadro fica nos 60 fps, com um ou outro quadro dobrado (24 a
32 ms), sem relação com a GPU. No Mac, sem a GPU medida, o quadro médio ficou entre 2 e 8 ms.

Depois o jogo foi reaberto pelo atalho da Steam. Falta ele jogar e ver o prólogo novo (pelo arquivo, CONVERSA →
o prólogo, ou numa partida nova).

## §288 O prólogo em todo Novo jogo, segurar ✕ para pular e a dica no arquivo (2026-12-12)

Ele começou um jogo novo no PC e não viu o prólogo: na §280 ele passava uma vez, no primeiro Novo jogo, e ele já o
tinha visto na build da §285 (a marca "prologo" já estava no arquivo da Terra antes desta build). O pedido: "muda pra
sempre mostrar o prologo em todo novo jogo, coloca o botao x com dica de segurar pra pular o video, coloca também no
menu onde da pra ir e ver o video novamente uma dica que se apertar x assiste o video".

- **Todo Novo jogo** passa o prólogo (`Inicio._comecar_novo`); a marca "prologo" continua, só para o arquivo saber
  se ele já foi visto.
- **Pular é segurar.** Antes um toque em ✕, ○ ou Options pulava na hora; agora segurar um deles por 1 s
  (`Prologo.SEGURA`) pula, e um toque curto não faz nada. A dica fica no canto de baixo à direita: "segure para
  pular" e o botão (✕ no controle, Espaço no teclado) num anel que enche de laranja enquanto segura e esvazia
  depressa ao soltar. Ela aparece nos 5 primeiros segundos e volta por 3 s a cada botão apertado.
- **No arquivo** (CONVERSA → o prólogo, na órbita), o card ganhou embaixo a dica "✕ assistir" (Espaço no
  teclado), que segue o aparelho em uso. Na pausa ela não aparece (lá o prólogo não se revê). O card de quem ainda
  não viu diz "no Novo jogo".

São glifos de botão na tela, a exceção que ele pediu à regra do HUD limpo (só aqui: no vídeo e no card dele).

Conferido: o bot novo `--pular-prologo` (com o prólogo já visto: o Novo jogo passa o prólogo; um toque de 0,3 s não
pula; segurando, pula com 1,0 s; "PULAR PROLOGO OK"), `--foto-prologo` (PROLOGO FOTO OK) e `--foto-arquivo` (ARQUIVO
FOTO OK, com a foto nova `arquivo_8_conversa_dica`).

**No PC** ("pode fechar e reabrir depois q subir a build"): o jogo aberto foi fechado, o save copiado para
`~/Builds/relatorio-final/save-2026-12-12c`, a build do commit b8345e2 foi para `~/Games/RelatorioFinal` (a `.so` do
enxame é a do PC, 17bfce7f); o teste rápido lá saiu com 0, sem erro de script, e o jogo foi reaberto pela Steam.
Falta ele jogar e pular o prólogo com o controle.

## §289 As folhas de foto do rastejador e da sonda (2026-12-12)

O pedido: "me manda uma folha de foto do inseto rastejador. e depois uma folha da sonda. mostrando fotos de frente,
costas e lado".

O bot novo `--foto-sonda --folha-modelos` (no deserto, de dia, no campo mais plano a 140 m da base):
- **a sonda** como começa, com o drone na doca e a torre para a frente, enquadrada pela caixa das malhas (5,3 × 4,3
  × 5,9 m);
- **um rastejador** solto 14 m na frente dela; ele anda 1,2 s e o enxame congela com os pés no chão. A sonda e o
  drone somem para não aparecer atrás dele. Tem 2,7 m da boca à ponta (`TAMANHO` 1,44).

São três vistas de cada um, de frente, de costas e de lado, com a câmera do bot (45°) um pouco acima. As folhas
estão em `tools/capturas/folhas/folha_rastejador.png` e `folha_sonda.png`, e as fotos soltas em `tools/capturas/sonda/`.

## §290 O rastejador novo, de quatro pares, do conceito dele (2026-12-12)

O pedido, com a folha de conceito dele ("O RASTEJADOR (CONCEITO DE REVISÃO) • INFANTARIA OPERÁRIA", de frente, de
costas e de lado, com a régua de 1 m): "cria esse modelo aqui no blender o mais próximo que conseguir".

**As medidas da folha** (a régua dá 337 px por metro):
- 2,25 m da ponta das pinças ao fim do casco;
- o alto do casco a 1,26 m do chão;
- 2,2 m de pata a pata;
- o casco tem 0,95 m de largura.

**O C++ com quatro pares** (versão 2026121201). O desenho tem quatro pares de patas, e o enxame só montava três:
- `PERNAS_MAX` foi de 6 para 8;
- o `par` vai até 3, com as peças novas `coxa_3` e `canela_3` no fim da lista, para as outras não mudarem de número
  (`enxame.h`, `enxame_corpo.cpp` e o `PECAS` do `enxame_no.gd`);
- o passo em diagonal, `(par + lado) % 2`, já serve para quatro pares: dois lados alternam como numa aranha.

As outras espécies não mudam (o `exportar` só trocou o `rastejador.glb` e a entrada dele no `esqueletos.json`).

**O modelo** (`rastejador()` em `tools/aliens_alta.py`):
- **O esqueleto em metros.** A `escala` é 1/1,44, o que desfaz o `TAMANHO`. A origem fica no quadril, a 0,62 m do
  chão. O raio de choque continua 0,58 m.
- **O casco**, um perfil só da cara à cauda. A seção é uma superelipse de expoente 1,85, com crista, pontuda em cima
  como no desenho de frente.
  - O tórax sobe em degraus. A beira da frente de cada chapa levanta no alto e aponta para a frente: é o serrote do
    lombo visto de lado.
  - O abdome é de telhas. A beira de trás de cada chapa levanta; de costas, a brasa aparece debaixo de cada uma.
  - Cada chapa passa 9 cm por cima da vizinha, e o casco não abre janela para dentro.
  - As costuras dos flancos são inclinadas, com o pé para a frente.
  - O brilho do tórax fica só nos flancos. De frente aparece só o chevron.
- **A cara.**
  - Uma viseira em V de facetas grandes, com quilha no meio, inclinada 34° com o bico para a frente. Por cima dela, a
    faixa de brasa em chevron.
  - O fundo escuro de carne tapa a boca do casco, na frente e atrás.
  - A boca tem presas em cima e embaixo, mais as duas grandes do canto.
  - As pinças de osso em C, com a serra por fora, são as mandíbulas do jogo.
- **As patas.**
  - A coxa é blindada e sobe do quadril ao joelho alto, a uns 0,9 m.
  - Os anéis de brasa ficam no quadril e no joelho.
  - A canela afina até a junta acesa, de onde sai a garra longa de osso até o pé.
- **O modo de foto novo:** `blender -b --factory-startup -P tools/aliens_alta.py -- conceito rastejador`.
  - Tira as três vistas do desenho sem perspectiva e na mesma escala (337 px/m), com o fundo transparente e o sol do
    lado da câmera.
  - Tira também uma de três quartos e uma da cara, de perto.

**A folha:** `tools/capturas/folhas/folha_rastejador_conceito.png`, com o conceito, o Blender e o jogo (deserto), de
frente, de costas e de lado.

O bot `--folha-modelos` agora escolhe, em volta da sonda, um lugar onde as três câmeras veem o bicho sem pedra no
meio. Na primeira rodada, a de frente pegou uma pedra, e a de lado começou dentro de outra.

**Os números:**
- 6.180 triângulos vivos, contra uns 5 mil do anterior (as oito patas custam o dobro de uma, como antes), e a carcaça
  com 750.
- O custo no Mac, com o bot `--custo-insetos` no deserto: 303 vivos, 110 deles rastejadores.

| | quadro médio | triângulos |
|---|---|---|
| antes | 15,6 ms | 477 mil |
| agora | 16,3 ms | 507 mil |

**Falta:**
- refazer a `.so` do Linux no PC antes da próxima build (C++ 2026121201), senão o jogo avisa que a biblioteca é outra;
- ele ver no jogo e dizer se ficou como o desenho.

## §291 O rastejador do Fable, aprovado, e as folhas das outras espécies (2026-12-12)

**O que ele achou da §290:** "a textura muito escura e esconde um pouco os detalhes. a cabeca do seu modelo esta
enfiado pra dentro do corpo, de lado só aparece as presas". Ele pediu que uma sessão com o modelo Fable tentasse o
mesmo bicho a partir da folha dele, para comparar. E corrigiu a leitura do desenho: "sao 3 pares de patas e nao 4".

A versão do Fable foi aprovada ("modelo do fable está aprovado. pode colocar ele no lugar do nosso atual") e é a que
fica. A minha correção da §290, que ficou pela metade e ainda tinha 4 pares, está só como patch em
`tools/capturas/conceito/rastejador_opus_em_andamento.patch` (a folha dele e os recortes também estão nessa pasta).

**O rastejador novo** (`rastejador()` em `tools/aliens_alta.py`, refeito do zero pelo Fable):
- **3 pares de patas** (`coxa_0`–`coxa_2`, `canela_0`–`canela_2`). O C++ continua aceitando 4 pares (2026121201),
  e com 3 funciona do mesmo jeito.
- **O casco:** um domo em ogiva com 6 chapas em telha, 3 no tórax e 3 no abdome.
  - A beira de trás de cada chapa levanta, o que dá o serrote de lado.
  - As costuras são inclinadas, com frestas de brasa no flanco. De costas aparecem 2 arcos de brasa.
  - O bico de osso fica atrás, embaixo.
- **A cabeça:** uma cunha blindada que sai do casco para a frente, de z ≈ 0,47 a 0,94 m. Tem capuz de 3 chapas e,
  embaixo, a carne com a boca escura e as presas. O chevron de brasa fica no tórax, logo acima dela.
- **As pinças:** lâminas de osso em C, com a serra no gume.
- **A pele:** mais clara, só pela pintura dos vértices dele. O shader e as paletas das outras espécies não mudaram.

**Os dois ajustes que ele pediu depois de ver:**
- **"a pata entrar no corpo quando ele anda"**
  - A causa: correndo, ele ergue o pé até 0,39 m. Com a coxa curta, a conta da pata virava o joelho para dentro do
    casco no meio do passo.
  - Uma junta do quadril, um toco curto, sai de baixo da beira do casco. A coxa gira na ponta dela, a 0,56–0,60 m
    do eixo.
  - A coxa passou a 0,76–0,80 m e a canela a 0,92–0,94 m.
  - O modo novo `blender ... -- passo rastejador` confere as patas contra o tórax e o abdome na mesma conta do jogo.
    Ele cobre 228 poses: o pé de −0,7 a 1,1 m para a frente, ±0,15 m para o lado e do chão a 0,39 m. Nenhuma pata
    cruza o corpo.
  - O preço: os joelhos abriram, e a postura ficou mais larga que a do desenho, com uns 2,3 m de pata a pata.
- **"a parte de baixo do corpo do inseto poderia nao ser tão reto"**
  - A barriga agora é de gomos que estufam para baixo e para os lados e apertam nas costuras.
  - O fundo faz um arco: 0,37 m do chão no meio, subindo para 0,47 m na cabeça e 0,54 m no rabo.

**Os números:**
- 5.166 triângulos vivos, sem desbaste (eram 6.180 na §290), e a carcaça com 749.
- `--custo-insetos` no Mac: 16,2 ms por quadro. Essa medida rodou junto com um render do Blender.
- O `exportar` refeito do gerador dá os mesmos arquivos, e só o rastejador muda.

**As folhas:**
- `tools/capturas/folhas/folha_rastejador_fable.png`: o conceito, o Blender e o jogo, de frente, de costas e de lado.
- `folha_rastejador_fable_passo.png`: o passo, em 4 fases no Blender e 4 fotos do jogo.
- As outras espécies, uma folha cada (`folha_corredor.png`, `folha_cuspidor.png`, `folha_zumbidor.png`,
  `folha_couracado.png`, `folha_matriz.png`): o Blender sem perspectiva em cima e o jogo (deserto) embaixo, de
  frente, de costas e de lado.

Para fazer as folhas das espécies:
- **`tools/folha_insetos.py`** é um script do Blender que usa o gerador como biblioteca. Ele enquadra cada bicho pela
  caixa dele e grava a caixa em `folha_medidas.json`.

  | espécie | largura | altura | comprimento |
  |---|---|---|---|
  | corredor | 3,97 | 2,90 | 4,11 |
  | cuspidor | 5,05 | 4,89 | 4,54 |
  | zumbidor | 4,54 | 1,94 | 3,81 |
  | couraçado | 5,79 | 5,56 | 8,55 |
  | matriz | 13,36 | 10,57 | 12,40 |

- **O bot `--folha-modelos`** aceita `--especie=<nome>`, que tira só o bicho, sem a sonda. O enquadramento vem da
  tabela `FOLHA_TAM`. O zumbidor já voa, e a posição dele é a do corpo.
- **`tools/folha_insetos_montar.py`** junta as fotos numa folha por espécie.

**O jeito de trabalhar daqui em diante:** ele vai trazer mais folhas de conceito, e a sessão do Fable faz os próximos.

**Falta:**
- refazer a `.so` do Linux no PC antes da próxima build (C++ 2026121201);
- ele ver o rastejador andando no jogo.

## §292 O corredor da folha dele, pelo Fable (2026-12-12)

Ele trouxe a folha "O CORREDOR (CONCEITO DE REVISÃO) • GUERREIRO DA COLÔNIA" e pediu que o Fable a fizesse, como no
rastejador da §291. Depois de ver as folhas, aprovou: "pode colocar no lugar do corredor nosso". O conceito está em
`tools/capturas/conceito/corredor_conceito.jpg`, com a régua de 270 px por metro.

**O bicho** (`corredor()` em `tools/aliens_alta.py`, refeito do zero):
- **Patas:** 2 pares, em zigue-zague como no desenho.
  - Uma junta fixa desce do tórax.
  - O fêmur sobe até um joelho alto, com espinho.
  - A canela desce até a garra de osso.
- **Foices:** 1 par, com as peças `braco` e `foice` de antes.
- **Cabeça:** uma cunha com crista de espinhos, a boca de dentes e duas presas curvas.
- **Abdome:** sobe para trás, com a fileira de espinhos e a treliça de brasa.
- **Tamanho:** pela régua, 2,03 m de largura, 2,66 m de altura e 2,54 m das presas à cauda. O de antes tinha
  3,97 × 2,9 × 4,11 m.
  - O `escala` do esqueleto (0,8197) desfaz o `TAMANHO` de 1,22, para ele ficar no jogo do tamanho da folha.
  - O raio de jogo continua 0,88 m.
- **Triângulos:** 5.414 vivos, contra 9.400 do de antes, e a carcaça com 750.
- **Custo:** `--custo-insetos` no Mac, no deserto, com 303 vivos, deu 14,9 ms por quadro.

**Conferido na conta do jogo** (o `-- passo corredor` agora também confere as foices):
- No passo, em 294 poses, nenhuma pata cruza o corpo, a cabeça ou as foices. Isso inclui a corrida a 7 m/s e o
  corpo empinado.
- Nas foices, em 237 poses, nada cruza: na guarda, na ameaça, no golpe quadro a quadro e encolhidas.
- Só no golpe com a cabeça virada de todo para um lado (0,6 rad) a ponta da foice roça a presa daquele lado.

**O que ficou diferente do desenho:**
- Na guarda, as foices ficam por dentro das patas, na frente do peito. Abertas por fora, a canela da frente
  passaria por elas a cada passo.
- Os joelhos ficam um pouco mais abertos, a 0,85 m do eixo em vez de uns 0,68 m. Mais fechado que isso, a coxa
  entrava no tórax com o pé erguido.
- As patas são de seção quadrada.
- A pele é mais clara.
- A cabeça é mais larga, e as frestas em V são menores.

**As folhas:** `tools/capturas/folhas/folha_corredor_fable.png` mostra o conceito, o Blender e o jogo.
`folha_corredor_fable_passo.png` mostra o passo e as foices. O `FOLHA_TAM` do bot passou a `[2.7, 1.33]`.

**Falta:**
- A foto `06_insetos_corredor` do bot `--insetos` ainda está enquadrada para o tamanho antigo.
- A `.so` do Linux ainda tem de ser refeita no PC.

## §293 O cuspidor da folha dele, pelo Fable (2026-12-12)

Ele trouxe a folha "O CUSPIDOR (CONCEITO DE REVISÃO) • ARTILHARIA DE ÁCIDO" para o Fable fazer. O conceito está em
`tools/capturas/conceito/cuspidor_conceito.jpg`, com 350 px por metro. Depois de ver as folhas, ele aprovou:
"aprovado, pode por no jogo".

**O bicho** (`cuspidor()` em `tools/aliens_alta.py`, refeito do zero):
- **Patas:** 2 pares em zigue-zague, como as do corredor.
- **Corpo:** baixo e comprido, com rachaduras de brasa e espinhos no topo.
- **Cabeça:** baixa, com dentes e duas mandíbulas de osso em gancho.
- **A cauda é o canhão de ácido.** Ela se curva por cima do corpo e acaba num bocal verde com ganchos de osso.
  - A bolsa de ácido e os quatro primeiros gomos vão presos ao abdome.
  - O quinto gomo (`cauda_0`) e o bocal (`cauda_1`) dobram cada um na sua junta. É a primeira espécie que usa a
    cauda em juntas do C++ (§263) desde o corredor Tripo.
  - As juntas ficam no alto porque, mais embaixo, o bocal batia na crista do casco no tiro.
  - Andando, a cauda balança de lado em onda.
  - No tiro, ela recua e depois curva para a frente. O bocal desce de 2,19 m para 1,80 m.
- **O cuspe:** a `boca` do esqueleto fica no bocal parado, a 2,19 m do chão. O jogo solta o cuspe no começo do
  movimento, e o bocal fica a no máximo 9 cm da saída.
- **A carcaça:** a de bicho com cauda cai de lado. De costas, a cauda ficava enterrada.
- **Tamanho:** pela régua, 2,08 m de largura, 2,69 m de altura e 2,40 m de comprimento.
  - O de antes tinha 5,05 × 4,89 × 4,54 m.
  - O raio de jogo continua 0,86 m.
- **Triângulos:** 4.910 vivos, contra 8.852 do de antes, e a carcaça com 749.
- **Custo:** `--custo-insetos` no Mac deu 15,1 ms por quadro.

**Conferido na conta do jogo:**
- **Passo:** 264 poses, até 0,32 m erguido, que é o andar dele a 5 m/s, e empinado.
- **Cauda:** 175 poses: balançando, parada, na ameaça, no tiro quadro a quadro e encolhida.
- **Resultado:** nada cruza.

**O que ficou diferente do desenho:**
- O ácido é o verde liso do shader, sem bolhas, e o miolo do bocal é um disco.
- Os joelhos estão mais abertos.
- A pele está mais clara, e o casco tem menos facetas.
- A cauda tem 6 gomos.

**As folhas:** `tools/capturas/folhas/folha_cuspidor_fable.png` e `folha_cuspidor_fable_passo.png`. O `FOLHA_TAM`
do bot ficou `[2.7, 1.33]`.

**Falta ver no jogo:**
- o tiro com a cauda curvando, que só foi conferido no Blender;
- a carcaça caída de lado.

## §294 O zumbidor da folha dele, pelo Fable (2026-12-12)

O usuário trouxe a folha "O ZUMBIDOR (CONCEITO DE REVISÃO) • UNIDADE VOADORA", que está em
`tools/capturas/conceito/zumbidor_conceito.jpg` (348 px por metro). A mesma sessão Fable das §291–§293 fez o modelo.
Ele aprovou ("Aprovado"). O Mac reiniciou depois que ela terminou, e os arquivos ficaram intactos.

**O bicho** (`zumbidor()` em `tools/aliens_alta.py`, refeito do zero):
- **Patas e voo:** um voador com 3 pares de patas penduradas e sem foices; o dict `bracos` saiu.
- **Asas:** 2 pares, de membrana âmbar com nervuras.
- **Corpo:**
  - a cabeça em cunha com 2 espinhos e mandíbulas de osso serrilhadas;
  - o anel de brasa entre a cabeça e o tórax;
  - o abdome segmentado, que cai para trás e acaba num ferrão de osso.
- **O ferrão:** com `cauda` −0,65, o abdome levanta ao armar e, no golpe, desce para a frente por baixo do corpo.
- **Tamanho** (pela régua):
  - 2,08 m de envergadura, 2,44 m da garra mais baixa à ponta da asa e 2,38 m das mandíbulas ao ferrão;
  - o de antes tinha 4,54 × 1,94 × 3,81 m;
  - o raio de jogo é o mesmo de antes.
- **Triângulos:** 5.890 vivos, contra 7.136 de antes, e a carcaça tem 750.
- **Custo:** `--custo-insetos` no Mac deu 14,7 ms por quadro.

**Conferido na conta do jogo, peça contra peça:**
- **Voo:** 16 poses, com a batida inteira das asas, de −0,65 a 1,05 rad.
- **Golpe:** 40 poses.
- **Tonto:** 6 poses.
- **Resultado:** nada cruza. O `-- passo zumbidor` tem agora um conferidor próprio para quem voa.

**O que ficou diferente do desenho:**
- **Asas:**
  - As quatro são a mesma peça, e o `comp` não estica a malha.
  - A de baixo sai menor só porque 25 cm da raiz ficam dentro do tórax: ~0,95 m contra 0,8 m do desenho.
  - Os dois pares vão mais para trás, e a de baixo sobe 12°. Assim elas não cruzam entre si nem com a pata de trás.
- **Patas:** mais grossas e menos abertas.
- **Abdome:** a treliça de brasa dos lados virou faixas sob a borda de cada placa.
- **Cor:** a pele é mais clara, como nas outras espécies.

**Mudanças de apoio:**
- **`exportar`:** o terceiro par de patas trocava o nome interno das malhas do `matriz.glb`. O `exportar` foi
  ajustado para os outros `.glb` saírem idênticos. O `exportar` refeito dá os mesmos arquivos para todas as espécies.
- **`FOLHA_TAM['zumbidor']`:** agora `[2.7, 0.1]`.
- **As folhas:** `tools/capturas/folhas/folha_zumbidor_fable.png` e `folha_zumbidor_fable_passo.png`.

**Falta ver no jogo:** o golpe, o tonto e a carcaça. Ela cai de costas, com as patas para cima. Por ora isso só foi
conferido no Blender.

## §295 O couraçado da folha dele, por uma segunda sessão Fable (2026-12-12)

O usuário trouxe a folha "O COURAÇADO (CONCEITO DE REVISÃO) • MACHO ALFA / TANQUE"
(`tools/capturas/conceito/couracado_conceito.jpg`, 348 px por metro) e pediu outra sessão Fable, em paralelo com a do
zumbidor.

**Como as duas sessões não se atrapalharam:**
- O `exportar` regrava todas as espécies, por isso a segunda sessão trabalhou num worktree git separado, na branch
  `couracado-fable`.
- No worktree, as bibliotecas do enxame e o `.godot` foram copiados, porque não estão no git.
- O Mac reiniciou no meio do trabalho dela. Ela retomou de onde parou.
- Ele aprovou: "esta bom, pode trocar pelo modelo no jogo".
- A branch entrou na `main` por merge. Os conflitos eram só de as duas espécies terem entrado no mesmo ponto: o dict
  `CONCEITO`, o começo de `passo()`, a carcaça e o `FOLHA_TAM`. Nos três primeiros ficaram as duas; no `FOLHA_TAM`,
  cada espécie ficou com o seu valor.

**O bicho** (`couracado()` em `tools/aliens_alta.py`, refeito do zero):
- **Patas:** 3 pares curtas e blindadas, com o anel de brasa nos quadris e o pé com garras curtas de osso. O de
  antes tinha 2 pares.
- **Casco:** um domo de oito faixas, com a brasa nas costuras e os espinhos de osso. Na frente, um escudo em
  chevron.
- **Cabeça:** baixa, debaixo do escudo, com duas mandíbulas de osso serrilhadas.
- **Tamanho no jogo:** 2,31 m de largura, 2,11 m de altura e 2,47 m de comprimento, com `escala` 0,625, `altura` 1,1
  e `raio` 1,15.
  - O de antes tinha 5,79 × 5,56 × 8,55 m.
  - O raio de jogo cai de 1,75 m para 1,15 m, e a altura onde o tiro mira, de 2,43 m para 1,1 m. Ele virou um alvo do
    porte dos outros insetos.
  - Para um tanque maior, basta subir a `escala` ou o `TAMANHO`.
- **Triângulos:** 5.428 vivos, contra 9.476 de antes, e a carcaça tem 749. A carcaça cai de costas, com o alto do
  casco no chão (`_carcaca` no esqueleto).
- **Custo:** `--custo-insetos` no Mac deu 15,6 ms por quadro, medido com load 5,3 depois do reinício.

**Conferido na conta do jogo** (`-- passo couracado`, que usa o novo `passo_patas`):
- Em 324 poses, nenhuma pata toca o casco.
- Em 4 poses, a canela da frente encosta na mandíbula aberta, com a cabeça toda virada.
- Andando, as patas vizinhas não se cruzam (116 poses).
- Arrancando e parando, as caneleiras vizinhas se tocam em 78 de 204 poses. Isso fica para depois: o conserto é
  afinar as caneleiras ou mudar o passo no C++.

**O que ficou diferente do desenho:**
- Sobra um vão escuro entre a beira do casco e as patas. Os quadris ficaram mais baixos para elas não entrarem no
  casco.
- O casco é liso de faixas, e não de placas grossas recortadas.
- A coxa sai quase deitada de frente.
- A chapa da cabeça é menor.
- A pele é mais clara.

**O `exportar`:**
- As malhas do terceiro par de patas saem do Blender depois de cada espécie, menos as do rastejador.
- Antes, o conserto da §294 valia só para o zumbidor. Com o couraçado também tendo 3 pares, o `matriz.glb` voltava a
  mudar de nome interno.
- Refeito depois do merge, o `exportar` dá arquivos idênticos aos aprovados para todas as espécies.

**As folhas:** `tools/capturas/folhas/folha_couracado_fable.png` e `folha_couracado_fable_passo.png`.

**Falta:**
- ver no jogo o golpe e a carcaça (no jogo ele só foi visto andando);
- os biomas: no gelo ele sai branco-azulado;
- a `.so` do Linux no PC.

## §296 A matriarca da folha dele, pelo Fable (2026-12-12)

O usuário trouxe a folha "A MATRIARCA (CONCEITO DE REVISÃO) • RAINHA DA COLÔNIA"
(`tools/capturas/conceito/matriz_conceito.jpg`, 348 px por metro). Pediu que uma das sessões Fable fizesse o modelo.
Ela foi para a mesma sessão do rastejador, do corredor, do cuspidor e do zumbidor, no checkout principal. A sonda foi
em paralelo para outra sessão, num worktree.

Ele aprovou: "aprovado".

**O bicho** (`matriz()` em `tools/aliens_alta.py`, refeito do zero):
- **Patas:** 4 pares compridas e espinhosas, com a garra de osso. A contagem no desenho foi conferida: são 4 mesmo.
  - A pata dobra no tornozelo aceso, não no joelho. A peça `coxa_k` é rígida: coxa, joelho alto e canela. A
    `canela_k` é só a garra.
  - Com a dobra no joelho, a coxa entrava no casco a cada passo. A única versão limpa ficava com cara de mesa.
- **Casco:** placas com a brasa nas costuras e os espinhos de osso.
- **Saco de crias:** usa o material da brasa (`tipo` 1), com o favo em fitas escuras e as chapas em chevron por cima.
  Nenhum shader foi mexido.
- **Cabeça:** a crista de espinhos, a linha de brasa em V e as duas mandíbulas de osso.
- **Triângulos:** 6.664 vivos, contra 12.468 de antes. A carcaça tem 749.
- **Custo:** `--custo-insetos` no Mac, no deserto com 303 vivos, deu 16,0 ms por quadro com a pele e 15,1 ms sem.
  Não houve medida antes da troca.

**Tamanho:**
- Ela ficou pela régua da folha, como os outros insetos: 2,19 m de pata a pata, 2,68 m até o espinho mais alto e
  2,53 m das mandíbulas ao fim do saco. A `escala` passou de 1,9 para 0,5848.
- A de antes tinha uns 13,4 m de largura e 10,6 m de altura no jogo (`escala` 1,9 × `TAMANHO` 1,71). Os "7,5 m"
  citados no pedido estavam errados.
- O raio de jogo cai de 2,76 m para 1,1 m, e a altura onde o tiro mira, de 5,7 m para 1,6 m.
- Para voltar ao tamanho de chefe, basta subir a `escala`. A regra é `escala` = 0,267 × largura em metros; para a
  largura de antes, cerca de 3,57. O raio, a mira e a saída das crias acompanham.

**As crias e o saco:**
- O jogo solta as crias num círculo de 0,9 m de raio, com o centro 1,4 m atrás do centro dela. O aviso sai a 1 m
  de altura.
- O saco termina a 1,2 m (1,3 m com as chapas e os espinhos). O centro do círculo cai uns 15 cm atrás do fim do
  saco, na altura do meio dele.

**Conferido na conta do jogo** (`-- passo matriz`):
- Em 324 poses, nenhuma pata cruza o casco, a cabeça, as mandíbulas ou o saco.
- As patas vizinhas não se cruzam (320 poses), e a cabeça com as mandíbulas também não (152 poses).
- A garra não chega ao chão em algumas poses extremas: até 22 cm no par da frente quando ela empina, até 16 cm no
  par de trás no golpe, e até 6 cm parada com o pé no limite da frente.

**O que ficou diferente do desenho:**
- Os joelhos ficaram a 1,75 m, em vez de ~1,94 m, e a parte de cima das patas ficou mais reta e grossa.
- O saco ficou um pouco mais estreito (0,77 m em vez de 0,88 m) para livrar as patas de trás. O favo é de
  hexágonos regulares, e não de células orgânicas.
- O casco é mais liso, e no deserto a pele sai mais clara que o marrom escuro da folha.
- A cabeça fica meio escondida sob o capuz do casco, e as mandíbulas são menos serrilhadas.

**Outros arquivos:**
- O conferidor de patas do couraçado (`passo_patas`) passou a ler uma tabela por espécie (`PATAS_CONTA`), mantendo
  os padrões dele.
- `FOLHA_TAM["matriz"]` em `scripts/jogo/foto_sonda.gd` ficou `[2.7, 1.34]`.
- Refeito depois da aprovação, o `exportar` dá arquivos idênticos aos entregues para todas as espécies, e no
  `esqueletos.json` só a chave `matriz` mudou.

**As folhas:** `tools/capturas/folhas/folha_matriz_fable.png` e `folha_matriz_fable_passo.png`.

**Falta:**
- ver no jogo a carcaça dela, as crias saindo e o tiro no saco por trás numa partida de verdade;
- a `.so` do Linux no PC.

## §297 A build no PC com os insetos do Fable (2026-12-12)

A pedido ("envia a build pro pc com os insetos novos"), do commit f8e67a0:
- **A biblioteca do enxame:** recompilada no PC na versão 2026121201 (md5 `1b487c47…`), a dos 4 pares de patas da
  §290. Era a pendência das §290–§296.
- **O jogo:** estava aberto no PC havia 5 h. Foi fechado, e o save foi copiado antes para
  `~/Builds/relatorio-final/save-2026-12-12b`.
- **A troca:** a build Linux foi para `~/Games/RelatorioFinal`.
- **O teste rápido lá** (sem janela, 1.500 quadros, `--sonda`):
  - o jogo foi montado em 16,8 s;
  - a biblioteca subiu na versão 2026121201;
  - não houve nenhum erro de script.
- **Depois do teste:** o jogo foi reaberto pela Steam.

**O que entra nela:**
- os seis insetos das folhas dele, feitos pelo Fable (§291–§296);
- o prólogo em todo Novo jogo (§288);
- a `.so` nova.

A sonda nova não entra: ela ainda está em outra sessão.

Falta ele jogar.
