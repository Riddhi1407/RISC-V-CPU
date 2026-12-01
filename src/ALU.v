`default_nettype none

module ALU (ALU_Control, zero, RS1, RS2, RD);

    input [2:0] ALU_Control;
    input[31:0] RS1, RS2;
    output zero;
    output[31:0] RD;

    wire [31:0] a_and_b;
    wire [31:0] a_or_b;
    wire [31:0] not_b;
    wire [31:0] mux_1;
    wire [31:0] sum;
    wire [31:0] SLT;

    assign a_and_b = RS1 & RS2;                                // AND
    assign a_or_b = RS1 | RS2;                                 // OR
    assign not_b = ~RS2;                                       // NOT
    assign mux_1 = (ALU_Control[0] == 1'b0) ? RS2 : not_b;     // 2x1 MUX
    assign sum = RS1 + mux_1 + ALU_Control[0];                 // Addition/Subtraction
    assign SLT = {31'd0, sum[31]};
    assign RD = (ALU_Control == 3'b000) ? sum :
                (ALU_Control == 3'b001) ? sum :
                (ALU_Control == 3'b010) ? a_and_b :
                (ALU_Control == 3'b011) ? a_or_b :
                (ALU_Control == 3'b101) ? SLT :
                32'h00000000;                                    // 4x1 MUX
    
    assign zero = (RD == 32'h00000000);

endmodule