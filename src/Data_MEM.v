`default_nettype none

module Data_MEM(clk, rst_n, Data_Address, WE1, WD1, Data_RD);

    input clk, rst_n, WE1;
    input [31:0] Data_Address, WD1;
    output [31:0] Data_RD;

    wire clk, rst_n, WE1;
    wire [31:0] Data_Address, WD1, Data_RD;

    reg [31:0] Data_Mem [4:0];
    wire [2:0] DataIndx = (Data_Address[4:2] > 3'd4) ? 3'd4 :
                          Data_Address[4:2];

integer i;
always @(posedge clk or negedge rst_n)
    begin

        if (rst_n == 1'b0)
            for (i = 0; i < 5; i = i + 1)
                begin
                    Data_Mem[i] <= 32'h00000000;
                end
            else
                if ((WE1 == 1'b1) 
                    && (Data_Address[4:2] <= 3'd4))
                begin
                    Data_Mem[DataIndx] <= WD1;
                end

    end

    assign Data_RD = Data_Mem[DataIndx];

endmodule
