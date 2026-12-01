`default_nettype none

module Control_Unit(OP, zero, PC_Src, Result_Src, Mem_Write, ALU_Src, Imm_Src, Reg_Write, ALU_OP);

input zero;
input [6:0] OP;
output PC_Src, Mem_Write, ALU_Src, Reg_Write;
output [1:0] ALU_OP, Imm_Src, Result_Src;

wire zero, PC_Src, Mem_Write, ALU_Src, Reg_Write;
wire Load, RType, IType, Branch, Store;
wire [6:0] OP;

    assign Load = (OP == 7'b0000011);
    assign Store = (OP == 7'b0100011);
    assign RType = (OP == 7'b0110011);
    assign IType = (OP == 7'b0010011);
    assign Branch = (OP == 7'b1100011);
    assign PC_Src = Branch & zero;
    assign Result_Src = Load ? 2'b01 : 2'b00;
    assign Mem_Write = Store;
    assign ALU_Src = Load | Store | IType;
    assign Imm_Src = Store  ? 2'b01 : Branch ? 2'b10 : 2'b00;
    assign Reg_Write = Load | RType | IType;
    assign ALU_OP = (RType | IType) ? 2'b10 :
                    Branch ? 2'b01 : 2'b00;

endmodule