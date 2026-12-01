`default_nettype none

module PC_Adder(PCF, PC_Plus4F);

input [31:0] PCF;
output [31:0] PC_Plus4F;

    assign PC_Plus4F = PCF + 32'd4;

endmodule

module Adder1(PCE, Imm_ExtE, PC_TargetE);

input [31:0] PCE, Imm_ExtE;
output [31:0] PC_TargetE;

    assign PC_TargetE = PCE + Imm_ExtE;

endmodule