`default_nettype none

module PC_Mux(PCSrcE, PC_Plus4F, PC_TargetE, PCF);

input PCSrcE;
input [31:0] PC_Plus4F, PC_TargetE;
output [31:0] PCF;

wire [31:0] PC_Plus4F, PCF;

    assign PCF = (PCSrcE == 1'b0) ? PC_Plus4F : PC_TargetE;

endmodule

module ALU_Mux(ALU_SrcE, RD2E, Imm_ExtE, ALU_B);

input ALU_SrcE;
input [31:0] RD2E, Imm_ExtE;
output [31:0] ALU_B;

wire ALU_SrcE;
wire [31:0] RD2E, Imm_ExtE, ALU_B;

    assign ALU_B = (ALU_SrcE == 1'b0) ? RD2E : Imm_ExtE;

endmodule

module Result_Mux(Result_SrcW, ALU_OPW, Read_Data_W, ResultW, PC_Plus4W);

input [1:0] Result_SrcW;
input [31:0] ALU_OPW, Read_Data_W, PC_Plus4W;
output [31:0] ResultW;

wire [1:0] Result_SrcW;
wire [31:0] ALU_OPW, Read_Data_W, PC_Plus4W, ResultW;

    assign ResultW = (Result_SrcW == 2'b00) ? ALU_OPW :
                     (Result_SrcW == 2'b01) ? Read_Data_W :
                     (Result_SrcW == 2'b10) ? PC_Plus4W :
                     ALU_OPW;

endmodule

module Hazard_Mux(RD1, ResultW, ALU_OPM, Forward_AE, SrcA);

input [1:0]  Forward_AE;
input [31:0] RD1, ResultW, ALU_OPM;
output [31:0] SrcA;

wire [1:0]  Forward_AE;
wire [31:0] RD1, ResultW, ALU_OPM, SrcA;

    assign SrcA = (Forward_AE == 2'b00) ? RD1 :
                  (Forward_AE == 2'b01) ? ResultW :
                  (Forward_AE == 2'b10) ? ALU_OPM :
                   RD1;

endmodule