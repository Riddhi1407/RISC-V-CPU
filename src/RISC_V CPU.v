module PC(clk, reset, PC, PC_Next);

input clk, reset;
input [31:0] PC_Next;
output reg [31:0] PC;

always @(posedge)
begin

    if (reset == 1'b0)
        begin
            PC <= 32'h00000000;
        end
    else
        begin
            PC <= PC_Next;
        end

end

endmodule;

module Instuction_MEM(Instrc_Address, reset, Instrc_RD);

input reset;
input [31:0] address;
output [31:0] Mem_Rd;

reg [31:0] Instrc_Mem [31:0];

assign Mem_Rd = (reset == 1'b0) ? 32'h00000000 : Instrc_Mem[Address[32:2]];

endmodule;

module Register_File(clk, reset,  Address1, Address2, Address3, WE, WD, Reg_RD1, Reg_RD2);

input clk, reset, WE;
input [4:0] Address1, Address2, Address3;
input [31:0] WD;
output [31:0] Reg_RD1, Reg_RD2;

reg [31:0] Registers [31:0];

assign Reg_RD1 = (reset == 1'b0) ? 32'h00000000 ; Registers [Address1];
assign Reg_RD2 = (reset == 1'b0) ? 32'h00000000 ; Registers [Address2];

always @(posedge)
begin

    if(WE == 1'b1)
        begin
            Registers[Address3] <= WD;
        end
        
end

endmodule;

module Data_MEM (clk, reset, Data_Address, WE1, WD1, Data_RD);

input clk, reset, WE1;
input [31:0] Data_Address, WD1;
output [31:0] Data_RD

reg [31:0] Data_Mem [31:0]

always @(posedge)
begin

    if(WE1 == 1'b1)
        begin
            Data_Mem[Data_Address] = WD1;
        end
    else
        begin
            assign Data_RD = Data_Mem[Data_Address];
        end

end

endmodule;

module ALU(ALU_control, zero, Rs1, Rs2, Rd);

input [3:0] ALU_control;
input zero
input[32:0] Rs1, Rs2;
outout[32:0] Rd;

endmodule;
