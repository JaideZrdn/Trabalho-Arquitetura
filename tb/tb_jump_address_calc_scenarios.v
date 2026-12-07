// ============================================================================
//  Testbench do calculo do endereco de salto
//
//  O endereco de um `j` ou `jal` nao esta inteiro na instrucao: so cabem 26
//  bits. O endereco final e montado com tres pedacos —
//
//      jump_address = { PC+4[31:28] , target[25:0] , 2'b00 }
//
//  Os 4 bits altos vem do PC atual, porque o salto nao atravessa regioes de
//  256 MB; os dois zeros no fim sao a multiplicacao por 4, ja que toda
//  instrucao ocupa uma palavra.
// ============================================================================
`timescale 1ns / 1ps

module tb_jump_address_calc_scenarios;
    reg  [31:0] pc_plus_4;
    reg  [25:0] target;
    wire [31:0] jump_addr_out;

    integer erros = 0;

    jump_address_calc #(.DATA_WIDTH(32), .TARGET_WIDTH(26)) dut (
        .pc_plus_4(pc_plus_4), .target(target), .jump_address(jump_addr_out)
    );

    task verifica;
        input [255:0] descricao;
        input [31:0]  esperado;
        begin
            #1;
            if (jump_addr_out !== esperado) begin
                $display("  ERRO  %0s: obtido %h, esperado %h",
                         descricao, jump_addr_out, esperado);
                erros = erros + 1;
            end else
                $display("  ok    %0s -> %h", descricao, jump_addr_out);
        end
    endtask

    initial begin
        $display("");
        $display("== calculo do endereco de salto: PC[31:28] | target | 00 ==");

        // caso do projeto: salto para 0x00401000 a partir de 0x00400044
        pc_plus_4 = 32'h00400044;
        target    = 26'h0100400;
        verifica("jal swap a partir de 0x00400044", 32'h00401000);

        // os 4 bits altos tem que vir do PC, nao da instrucao
        pc_plus_4 = 32'hF0400044;
        verifica("os 4 bits altos acompanham o PC", 32'hF0401000);

        // os dois bits baixos sao sempre zero: enderecos de instrucao sao
        // multiplos de 4
        pc_plus_4 = 32'h00000000;
        target    = 26'h3FFFFFF;
        verifica("target maximo: termina em 00", 32'h0FFFFFFC);

        target = 26'h0000000;
        verifica("target zero com PC zero", 32'h00000000);

        // os enderecos reais do programa da equipe
        pc_plus_4 = 32'd4;
        target    = 26'd42;          // 42 * 4 = 168 = main
        verifica("j main do programa: palavra 42 vira byte 168", 32'd168);

        target    = 26'd8;           // 8 * 4 = 32 = sort
        verifica("jal sort do programa: palavra 8 vira byte 32", 32'd32);

        $display("");
        if (erros == 0) $display("RESULTADO: todos os casos passaram");
        else            $display("RESULTADO: %0d caso(s) falharam", erros);
        $display("");
        $finish;
    end
endmodule
