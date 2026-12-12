`default_nettype none

module Instruction_MEM(clk, Instrc_Address, rst_n, Instrc_MemWE, Instrc_RD, Word_Address, Write_Instrc);

    input clk, rst_n, Instrc_MemWE;
    input [2:0] Word_Address;
    input [31:0] Instrc_Address, Write_Instrc;
    output [31:0] Instrc_RD;

    reg [31:0] Instrc_Mem [4:0];
    wire [2:0] RDIndx = (Instrc_Address[4:2] > 3'd4) ? 3'd4 :
                         Instrc_Address[4:2];
    wire [2:0] WRIndx = (Word_Address > 3'd4) ? 3'd4 : Word_Address;

    integer i;
    always @(posedge clk or negedge rst_n)
        begin

            if (!rst_n)
                begin
                    for (i = 0; i < 5; i =i + 1)
                        Instrc_Mem[i] <= 32'h00000013;
                end 
            else 
                if ((Instrc_MemWE == 1'b1)
                    && (Word_Address<= 3'd4))
                    begin
                        Instrc_Mem[WRIndx] <= Write_Instrc;
                    end

        end

    assign Instrc_RD = (rst_n == 1'b0) ? 32'h00000013 : Instrc_Mem[RDIndx];

endmodule
