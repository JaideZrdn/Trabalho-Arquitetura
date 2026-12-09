#!/bin/bash
# ============================================================================
#  teste_mutacao.sh — confere que os testbenches realmente testam
#
#  POR QUE ESTE SCRIPT EXISTE
#  Um testbench que imprime valores e nao os compara passa sempre, inclusive
#  quando o modulo esta errado. Sete modulos deste projeto estavam nessa
#  situacao ate a 4a entrega.
#
#  A unica forma de provar que um teste testa e QUEBRAR o modulo de proposito
#  e verificar que o teste acusa. E o que este script faz: para cada modulo,
#  troca uma linha por uma versao errada, roda o testbench, confere que ele
#  reprova, e restaura o arquivo original.
#
#  Uso:  bash tools/teste_mutacao.sh
#
#  Saida esperada: PEGOU em todas as linhas. Um PASSOU! significa que aquele
#  testbench nao detecta aquele defeito.
# ============================================================================
set -u
cd "$(dirname "$0")/.." || exit 1

tentar () {
    local modulo="$1" arquivo="$2" de="$3" para="$4"
    cp "$arquivo" "$arquivo.orig"
    python3 - "$arquivo" "$de" "$para" <<'PY'
import io, sys
p, de, para = sys.argv[1], sys.argv[2], sys.argv[3]
s = io.open(p, encoding='utf-8').read()
assert s.count(de) >= 1, f'padrao nao encontrado em {p}: {de}'
io.open(p, 'w', encoding='utf-8').write(s.replace(de, para, 1))
PY
    saida=$(make run-"$modulo" 2>&1)
    cp "$arquivo.orig" "$arquivo"
    rm -f "$arquivo.orig"
    if echo "$saida" | grep -q FALHOU; then
        printf '  PEGOU    %-22s %s\n' "$modulo" "$5"
    else
        printf '  PASSOU!  %-22s %s  <- o teste NAO acusou\n' "$modulo" "$5"
    fi
}

echo ""
echo "== teste de mutacao: o testbench acusa quando o modulo erra? =="

tentar mux_pc          rtl/mux_pc.v          "2'b01: next_pc = branch_target;"     "2'b01: next_pc = jump_target;"       "troca branch por jump"
tentar mux_write_reg   rtl/mux_write_reg.v   "2'b00: write_register = rt;"         "2'b00: write_register = rd;"         "troca rt por rd"
tentar mux_write_data  rtl/mux_write_data.v  "2'b01: write_data = mem_read_data;"  "2'b01: write_data = alu_result;"     "lw devolve a ALU"
tentar mux_alu_a       rtl/mux_alu_a.v       "{ {(DATA_WIDTH - SHAMT_WIDTH){1'b0}}, shamt }" "{ {(DATA_WIDTH - SHAMT_WIDTH){1'b1}}, shamt }" "estende shamt com uns"
tentar jump_address_calc rtl/jump_address_calc.v "target, 2'b00}"                  "target, 2'b01}"                      "endereco impar"
tentar mux_forwarding  rtl/mux_forwarding.v  "2'b10: saida = dado_ex_mem;"         "2'b10: saida = dado_mem_wb;"         "troca EX/MEM por MEM/WB"
tentar unidade_forwarding rtl/unidade_forwarding.v "if (!ex_mem_eh_load)
                    forward_a = 2'b10;"     "forward_a = 2'b10;"                   "encaminha o endereco do lw"
tentar jr_hazard       rtl/control_unit.v    "usa_rs      = 1'b1;       // le o registrador do retorno" "usa_rs      = 1'b0;" "jr deixa de declarar que le rs"
echo ""
