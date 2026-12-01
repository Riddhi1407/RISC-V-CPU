`default_nettype none

module Hazard_Unit (rst_n, Reg_WriteM, Reg_WriteW, RDM, RDW, RS1, RS2, ForwardAE, ForwardBE);

input rst_n, Reg_WriteM, Reg_WriteW;
input [4:0] RDM, RDW, RS1, RS2;
output [1:0] ForwardAE, ForwardBE;

wire rst_n, Reg_WriteM, Reg_WriteW;
wire [1:0] ForwardAE, ForwardBE;
wire [4:0] RDM, RDW, RS1, RS2;

    assign ForwardAE = (!rst_n) ? 2'b00 :
                       (Reg_WriteM && (RDM != 5'd0) && (RDM == RS1)) ? 2'b10 :
                       (Reg_WriteW && (RDW != 5'd0) && (RDW == RS1)) ? 2'b01 :
                       2'b00;

    assign ForwardBE = (!rst_n) ? 2'b00 :
                       (Reg_WriteM && (RDM != 5'd0) && (RDM == RS2)) ? 2'b10 :
                       (Reg_WriteW && (RDW != 5'd0) && (RDW == RS2)) ? 2'b01 :
                       2'b00;

endmodule