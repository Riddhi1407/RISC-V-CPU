`default_nettype none

module Baud_Rate_Generator(clk, rst_n, RX_Enable, TX_Enable);

input clk, rst_n;
output RX_Enable, TX_Enable;

wire clk, rst_n, RX_Enable, TX_Enable;

reg [8:0] RX_Counter;
reg [12:0]TX_Counter;

always @(posedge clk or negedge rst_n)
    begin

        if (rst_n == 1'b0)
            begin
                RX_Counter <= 9'd0;
                TX_Counter <= 13'd0;
            end
        else
            begin
                RX_Counter <= (RX_Counter == 9'd324)  ? 9'd0  : (RX_Counter + 9'd1);
                TX_Counter <= (TX_Counter == 13'd5207) ? 13'd0 : (TX_Counter + 13'd1);
            end
    end

    assign RX_Enable = (RX_Counter == 9'd324) ? 1'b1 : 1'b0;
    assign TX_Enable = (TX_Counter == 13'd5207) ? 1'b1 : 1'b0;

endmodule