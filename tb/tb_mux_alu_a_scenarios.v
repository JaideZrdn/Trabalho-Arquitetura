// ============================================================================
//  Testbench do multiplexador da primeira entrada da ALU
//
//  Este bloco escolhe entre o valor lido do banco e o campo shamt da
//  instrucao. Sem ele o `sll $t1, $a1, 2` — que multiplica o indice por 4
//  para achar a posicao no vetor — deslocaria pela quantidade errada, e o
//  programa ordenaria lixo SEM GERAR ERRO ALGUM. Por isso o teste confere.
// ============================================================================
`timescale 1ns / 1ps

module tb_mux_alu_a_scenarios;
    reg  [31:0] read_data_1;
    reg  [4:0]  shamt;
    reg         alu_src_a;
    wire [31:0] alu_input_a;

    integer erros = 0;

    mux_alu_a #(.DATA_WIDTH(32), .SHAMT_WIDTH(5)) dut (
        .read_data_1(read_data_1), .shamt(shamt),
        .alu_src_a(alu_src_a), .alu_input_a(alu_input_a)
    );

    task verifica;
        input [255:0] descricao;
        input [31:0]  esperado;
        begin
            #1;
            if (alu_input_a !== esperado) begin
                $display("  ERRO  %0s: obtido %h, esperado %h",
                         descricao, alu_input_a, esperado);
                erros = erros + 1;
            end else
                $display("  ok    %0s -> %h", descricao, alu_input_a);
        end
    endtask

    // segunda instancia, outra largura, para provar a parametrizacao
    reg  [15:0] rd16;
    reg  [3:0]  sh4;
    reg         sel16;
    wire [15:0] saida16;

    mux_alu_a #(.DATA_WIDTH(16), .SHAMT_WIDTH(4)) dut16 (
        .read_data_1(rd16), .shamt(sh4), .alu_src_a(sel16), .alu_input_a(saida16)
    );

    initial begin
        $display("");
        $display("== mux da primeira entrada da ALU: registrador ou shamt ==");

        read_data_1 = 32'd50;   // valor de $a1 no programa
        shamt       = 5'd2;     // shamt real do `sll $t1, $a1, 2`

        alu_src_a = 1'b0; verifica("0 add/sub: usa o valor do banco", 32'd50);
        alu_src_a = 1'b1; verifica("1 sll: usa o shamt da instrucao", 32'd2);

        // o shamt tem que chegar estendido com ZEROS, nunca com sinal
        shamt = 5'd31;
        alu_src_a = 1'b1;
        verifica("shamt maximo chega como 31, nao como -1", 32'd31);

        // e o caminho do banco nao pode ser contaminado pelo shamt
        read_data_1 = 32'hFFFFFFFF;
        alu_src_a = 1'b0;
        verifica("valor negativo do banco atravessa intacto", 32'hFFFFFFFF);

        // ---- parametrizacao -------------------------------------------------
        rd16 = 16'hBEEF; sh4 = 4'd9;
        sel16 = 1'b0; #1;
        if (saida16 !== 16'hBEEF) begin
            $display("  ERRO  DATA_WIDTH=16, seletor 0: obtido %h", saida16);
            erros = erros + 1;
        end else
            $display("  ok    mesma logica com DATA_WIDTH=16, seletor 0");

        sel16 = 1'b1; #1;
        if (saida16 !== 16'd9) begin
            $display("  ERRO  SHAMT_WIDTH=4, seletor 1: obtido %h, esperado 0009", saida16);
            erros = erros + 1;
        end else
            $display("  ok    SHAMT_WIDTH=4: 12 zeros de enchimento, nao 27");

        $display("");
        if (erros == 0) $display("RESULTADO: todos os casos passaram");
        else            $display("RESULTADO: %0d caso(s) falharam", erros);
        $display("");
        $finish;
    end
endmodule
