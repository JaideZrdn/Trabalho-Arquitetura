// ============================================================================
//  Testbench do multiplexador do dado escrito
//
//  Decide O QUE volta para o banco de registradores: o resultado da ALU, o
//  dado lido da memoria, ou PC+4 (o endereco de retorno gravado pelo jal).
// ============================================================================
`timescale 1ns / 1ps

module tb_mux_write_data;
    reg  [31:0] alu_result, mem_read_data, pc_plus_4;
    reg  [1:0]  mem_to_reg;
    wire [31:0] write_data;

    integer erros = 0;

    mux_write_data #(.DATA_WIDTH(32)) dut (
        .alu_result(alu_result), .mem_read_data(mem_read_data),
        .pc_plus_4(pc_plus_4), .mem_to_reg(mem_to_reg), .write_data(write_data)
    );

    task verifica;
        input [255:0] descricao;
        input [31:0]  esperado;
        begin
            #1;
            if (write_data !== esperado) begin
                $display("  ERRO  %0s: obtido %h, esperado %h",
                         descricao, write_data, esperado);
                erros = erros + 1;
            end else
                $display("  ok    %0s -> %h", descricao, write_data);
        end
    endtask

    // segunda instancia, outra largura, para provar a parametrizacao
    reg  [7:0] a8, m8, p8;
    reg  [1:0] sel8;
    wire [7:0] saida8;

    mux_write_data #(.DATA_WIDTH(8)) dut8 (
        .alu_result(a8), .mem_read_data(m8), .pc_plus_4(p8),
        .mem_to_reg(sel8), .write_data(saida8)
    );

    initial begin
        $display("");
        $display("== mux do dado escrito: o que volta para o banco ==");

        alu_result    = 32'hAAAABBBB;
        mem_read_data = 32'h12345678;
        pc_plus_4     = 32'h00000040;

        mem_to_reg = 2'b00; verifica("00 formato R: resultado da ALU", 32'hAAAABBBB);
        mem_to_reg = 2'b01; verifica("01 lw: dado lido da memoria",    32'h12345678);
        mem_to_reg = 2'b10; verifica("10 jal: endereco de retorno",    32'h00000040);
        mem_to_reg = 2'b11; verifica("11 nao usado: saida segura em 0", 32'h00000000);

        // as tres entradas precisam ser independentes
        mem_to_reg = 2'b01;
        alu_result = 32'hFFFFFFFF;
        verifica("alterar a ALU nao afeta a selecao da memoria", 32'h12345678);

        // valor com o bit mais alto ligado: nao pode haver extensao de sinal
        mem_read_data = 32'h80000000;
        verifica("dado negativo atravessa sem alteracao", 32'h80000000);

        // ---- parametrizacao -------------------------------------------------
        a8 = 8'hA1; m8 = 8'hB2; p8 = 8'hC3;
        sel8 = 2'b10; #1;
        if (saida8 !== 8'hC3) begin
            $display("  ERRO  DATA_WIDTH=8, seletor 10: obtido %h", saida8);
            erros = erros + 1;
        end else
            $display("  ok    mesma logica com DATA_WIDTH=8, seletor 10");

        sel8 = 2'b11; #1;
        if (saida8 !== 8'h00) begin
            $display("  ERRO  DATA_WIDTH=8, default: obtido %h", saida8);
            erros = erros + 1;
        end else
            $display("  ok    DATA_WIDTH=8: o default zera os 8 bits");

        $display("");
        if (erros == 0) $display("RESULTADO: todos os casos passaram");
        else            $display("RESULTADO: %0d caso(s) falharam", erros);
        $display("");
        $finish;
    end
endmodule
