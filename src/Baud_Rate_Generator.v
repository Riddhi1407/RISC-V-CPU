`default_nettype none

module Baud_Rate_Generator(clk, rst_n, RX_Enable, TX_Enable);

input clk, rst_n;
output RX_Enable, TX_Enable;

wire clk, rst_n, RX_Enable, TX_Enable;

reg [7:0] RX_Counter;
reg [11:0]TX_Counter;

always @(posedge clk or negedge rst_n)
    begin

        if (rst_n == 1'b0)
            begin
                RX_Counter <= 8'd0;
                TX_Counter <= 12'd0;
            end
        else
            begin
                RX_Counter <= (RX_Counter == 8'd162)  ? 8'd0  : (RX_Counter + 8'd1);
                TX_Counter <= (TX_Counter == 12'd2603) ? 12'd0 : (TX_Counter + 12'd1);
            end
    end

    assign RX_Enable = (RX_Counter == 8'd162) ? 1'b1 : 1'b0;
    assign TX_Enable = (TX_Counter == 12'd2603) ? 1'b1 : 1'b0;

endmodule
