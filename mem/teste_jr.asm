# ============================================================================
#  Programa de teste: dependencia de dados no jr
#
#  POR QUE ESTE PROGRAMA EXISTE
#  Os relatorios das entregas anteriores declararam, como limitacao conhecida,
#  que uma dependencia de dados sobre o registrador lido pelo `jr` nao era
#  tratada. Isso estava errado, e este programa prova.
#
#  O `jr` e tratado como qualquer outra instrucao que le um registrador:
#    - a control_unit marca usa_rs = 1 para ele
#    - o destino do jr usa a saida JA ENCAMINHADA do mux de forwarding
#    - a deteccao_hazard enxerga o mesmo usa_rs e insere a parada no load-use
#
#  O programa de ordenacao nao exercita esses casos, porque os dois `jr` dele
#  leem $ra escrito muito antes. Este exercita.
#
#  Se o encaminhamento falhar, o jr salta para lixo e $t3 ou $t4 ficam em 0.
# ============================================================================

        addi $sp, $zero, 64
        addi $t0, $zero, 44       # endereco de alvo2
        sw   $t0, 4($sp)          # guarda na memoria para o lw buscar depois

        addi $ra, $zero, 28       # endereco de alvo1
        jr   $ra                  # CASO 1: $ra escrito pela instrucao ANTERIOR
                                  #         exige encaminhamento de EX/MEM
        addi $t1, $zero, 99       # PC=20 — buscada e descartada
        addi $t2, $zero, 99       # PC=24 — buscada e descartada

alvo1:  addi $t3, $zero, 7        # PC=28 — so executa se o caso 1 acertou
        lw   $ra, 4($sp)          # PC=32 — carrega 44 da memoria
        jr   $ra                  # PC=36 — CASO 2: load-use no jr
                                  #         exige parada de um ciclo
        addi $t1, $zero, 99       # PC=40 — buscada e descartada

alvo2:  addi $t4, $zero, 8        # PC=44 — so executa se o caso 2 acertou
fim:    j    fim
