class_name Pesquisa
extends RefCounted
## Os lugares já estudados pela sonda (relatório §149): o drone escaneador lê um lugar e ele entra aqui; a bússola,
## os sensores e o △ deixam de oferecer. A antena, os relatórios, os projetos e os marcos do jogo antigo saíram na
## limpeza do relatório §162.

var lugares: Array[int] = []  # os ids dos lugares já estudados
