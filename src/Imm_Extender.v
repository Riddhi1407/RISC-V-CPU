`default_nettype none

module Imm_Extender(Imm_SrcD, InstrcD, Imm_ExtD);

input [1:0] Imm_SrcD;
input [31:0] InstrcD;
output [31:0]Imm_ExtD;

wire [1:0] Imm_SrcD;
wire [31:0] InstrcD, Imm_ExtD;

    assign Imm_ExtD = (Imm_SrcD == 2'b00) ? {{20{InstrcD[31]}}, InstrcD[31:20]} :
                      (Imm_SrcD == 2'b01) ? {{20{InstrcD[31]}}, InstrcD[31:25], InstrcD[11:7]} :
                      (Imm_SrcD == 2'b10) ? {{19{InstrcD[31]}}, InstrcD[31], InstrcD[7], InstrcD[30:25], InstrcD[11:8], 1'b0} :
                    32'h00000000;
endmodule