# ============================================================================
#  Makefile — compila e executa os testbenches do processador MIPS
#
#    make            roda todos os testbenches e imprime um resumo
#    make V=1        o mesmo, mostrando a saida completa de cada testbench
#    make verbose    atalho para `make V=1`
#    make run-alu    roda apenas o testbench do modulo `alu`
#    make run-alu V=1   a saida completa de um modulo so
#    make lint       so confere a sintaxe de todos os modulos de rtl/
#    make mif        regera mem/programa.mif e mem/programa.txt do assembly
#    make qsf        regera a pinagem da versao pipeline a partir da do monociclo
#    make clean      apaga build/
#
#  Descobre os modulos sozinho, em rtl/ (processador) e fpga/ (invólucro de
#  placa). Para cada <nome>.v procura o testbench em tb/<nome>_tb.v,
#  tb/tb_<nome>_scenarios.v ou fpga/tb/<nome>_tb.v. Modulo sem testbench e
#  listado como pendente, nao como falha.
#
#  Requer Icarus Verilog:  brew install icarus-verilog  (macOS)
#                          apt install iverilog         (Linux)
# ============================================================================

IVERILOG := iverilog
FLAGS    := -g2012
BUILD    := build
STATUS   := $(BUILD)/status

# rtl/  = o processador em si        fpga/ = invólucro de placa (DE2-115)
RTL_CPU  := $(wildcard rtl/*.v)
RTL_FPGA := $(wildcard fpga/*.v)
RTL      := $(RTL_CPU) $(RTL_FPGA)

# Testbenches de integracao que NAO pertencem a um modulo: exercitam o
# processador inteiro com um programa proprio. Entram na lista como se fossem
# modulos, mas nao tem .v — por isso compilam contra $(RTL_CPU).
EXTRAS   := jr_hazard

MODULOS  := $(sort $(basename $(notdir $(RTL))) $(EXTRAS))

# caminho do testbench de um modulo, nas convencoes de nome em uso
tb_de = $(firstword $(wildcard tb/$(1)_tb.v tb/tb_$(1).v tb/tb_$(1)_scenarios.v fpga/tb/$(1)_tb.v))

# fontes a compilar: modulo de fpga/ precisa de tudo; modulo do processador
# compila so o processador, para que o involucro de placa (e o caminho de
# arquivo que ele assume) nao interfira nos testes do core
fontes_de = $(if $(wildcard fpga/$(1).v),$(RTL),$(RTL_CPU))

# O nome do modulo de testbench e lido DO ARQUIVO, nao deduzido do nome dele:
# nem sempre coincidem. Ele e passado ao iverilog com -s para fixar a raiz da
# elaboracao — sem isso, todo modulo nao instanciado vira raiz tambem, e o
# de2_115_top acaba sendo elaborado em testes que nao sao dele, procurando o
# programa pelo caminho relativo da placa.

COM_TB = $(foreach m,$(MODULOS),$(if $(call tb_de,$(m)),$(m)))
SEM_TB = $(foreach m,$(MODULOS),$(if $(call tb_de,$(m)),,$(m)))

.PHONY: all test verbose lint mif qsf clean
.NOTPARALLEL:

all: test

verbose:
	@$(MAKE) --no-print-directory test V=1

test:
	@rm -rf $(STATUS) && mkdir -p $(STATUS)
	@$(MAKE) --no-print-directory $(addprefix run-,$(COM_TB))
	@echo ""
	@echo "---------------------------------------------------------------"
	@casos=$$(cat $(STATUS)/*.casos 2>/dev/null | awk '{s+=$$1} END {print s+0}'); \
	 falhas=$$(ls $(STATUS)/*.falha 2>/dev/null | wc -l | tr -d ' '); \
	 sem=$$(echo "$(SEM_TB)" | wc -w | tr -d ' '); \
	 echo "$(words $(COM_TB)) modulo(s) com testbench, $$casos caso(s)"; \
	 if [ "$$sem" -gt 0 ]; then echo "$$sem modulo(s) ainda sem testbench: $(SEM_TB)"; fi; \
	 if [ "$$falhas" -gt 0 ]; then echo "$$falhas modulo(s) COM FALHA"; exit 1; \
	 else echo "todos passaram"; fi

run-%: force
	@mkdir -p $(BUILD) $(STATUS)
	@tb="$(call tb_de,$*)"; \
	 if [ -z "$$tb" ]; then printf '  %-10s %s\n' "pendente" "$*  (sem testbench)"; exit 0; fi; \
	 raiz=$$(grep -m1 -oE '^[[:space:]]*module[[:space:]]+[A-Za-z_][A-Za-z0-9_]*' $$tb | awk '{print $$2}'); \
	 if ! $(IVERILOG) $(FLAGS) -s $$raiz -o $(BUILD)/sim_$* $(call fontes_de,$*) $$tb 2>$(BUILD)/$*.log; then \
	    printf '  %-10s %-24s %s\n' "COMPILA!" "$*" "veja $(BUILD)/$*.log"; \
	    touch $(STATUS)/$*.falha; exit 0; fi; \
	 saida=$$(./$(BUILD)/sim_$* 2>&1); codigo=$$?; \
	 casos=$$(printf '%s\n' "$$saida" | grep -c '^  ok'); \
	 if [ "$$codigo" -ne 0 ] || printf '%s\n' "$$saida" | grep -q 'ERRO\|falharam'; then \
	    printf '  %-10s %-24s\n' "FALHOU" "$*"; \
	    printf '%s\n' "$$saida" | grep 'ERRO' | sed 's/^/             /'; \
	    touch $(STATUS)/$*.falha; \
	 elif printf '%s\n' "$$saida" | grep -q 'RESULTADO:'; then \
	    printf '  %-10s %-24s %s casos\n' "ok" "$*" "$$casos"; \
	    echo $$casos > $(STATUS)/$*.casos; \
	 else \
	    printf '  %-10s %-24s %s\n' "ok*" "$*" "(testbench sem auto-verificacao)"; \
	    echo 0 > $(STATUS)/$*.casos; \
	 fi; \
	 if [ -n "$(V)" ]; then \
	    printf '%s\n' "$$saida" | grep -v '^$$' | sed 's/^/           | /'; \
	    echo ""; \
	 fi

# Duas conferencias: o Icarus elabora tudo, e um script reproduz uma regra de
# sintese que o Icarus NAO verifica — a forma do reset assincrono. Sem a
# segunda, um erro que so o Quartus pega viajaria ate a bancada.
lint:
	@mkdir -p $(BUILD)
	@if $(IVERILOG) $(FLAGS) -t null $(RTL) 2>$(BUILD)/lint.log; then \
	    echo "$(words $(MODULOS)) modulo(s) elaboram sem erro"; \
	 else sed 's/^/  /' $(BUILD)/lint.log; exit 1; fi
	@python3 tools/checa_reset_assincrono.py $(RTL)

mif:
	@python3 tools/assembler.py mem/programa.asm mem/programa.mif
	@python3 tools/assembler.py mem/teste_jr.asm mem/teste_jr.mif

# A pinagem das duas versoes e identica: so muda a entidade de topo. Gerar em
# vez de manter duas copias a mao evita que elas saiam de sincronia.
qsf:
	@sed -e 's/^set_global_assignment -name TOP_LEVEL_ENTITY de2_115_top$$/set_global_assignment -name TOP_LEVEL_ENTITY de2_115_top_pipeline/' \
	     -e 's|^#  pinos_de2_115.qsf — atribuicao de pinos da DE2-115$$|#  pinos_de2_115_pipeline.qsf — atribuicao de pinos da DE2-115 (PIPELINE)\n#\n#  ARQUIVO GERADO. Nao edite a mao: ele sai de pinos_de2_115.qsf com\n#  `make qsf`, trocando apenas a entidade de topo. A pinagem das duas\n#  versoes e exatamente a mesma, porque de2_115_top_pipeline tem as mesmas\n#  portas de de2_115_top.|' \
	     quartus/pinos_de2_115.qsf > quartus/pinos_de2_115_pipeline.qsf
	@echo "  quartus/pinos_de2_115_pipeline.qsf regerado"

force:
	@:

clean:
	@rm -rf $(BUILD)
	@echo "build/ removido"
