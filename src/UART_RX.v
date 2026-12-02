`default_nettype none

module UART_RX(clk, rst_n, CLK_Enable, RX_Data, ready, RX);

input clk, rst_n, CLK_Enable;
input RX;
output reg ready;
output reg [7:0] RX_Data;

localparam [1:0] IDLE_STATE = 2'b00;
localparam [1:0] START_STATE = 2'b01;
localparam [1:0] DATA_STATE = 2'b10;
localparam [1:0] STOP_STATE = 2'b11;

reg [1:0] State;
reg [3:0] Sample;
reg [2:0] Index;
reg [7:0] Temp_Reg;
reg [1:0] RX_Sync;

always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
            begin
                 State <= IDLE_STATE;
                 Sample <= 4'd0;
                 Index <= 3'd0;
                 Temp_Reg <= 8'h00;
                 RX_Data <= 8'h00;
                 ready <= 1'b0;
                 RX_Sync <= 2'b11;
            end
        else
            begin
                RX_Sync <= {RX_Sync[0], RX};
                ready <= 1'b0;

        if (CLK_Enable == 1'b1)
            begin
                case(State)
                    IDLE_STATE :
                        begin
                            Sample <= 4'd0;
                               Index  <= 3'd0;
                                  if (RX_Sync[1] == 1'b0)
                                      State <= START_STATE;
                        end

                    START_STATE :
                        begin
                            if (Sample == 4'd7)
                                begin
                                    if (RX_Sync[1] == 1'b0)
                                        begin
                                            Sample <= 4'd0;
                                            State  <= DATA_STATE;
                                        end
                                    else
                                        begin
                                            State <= IDLE_STATE;
                                        end
                                end
                                    else
                                       Sample <= Sample + 4'd1;
                        end

                    DATA_STATE :
                        begin
                                if (Sample == 4'd15)
                                     begin
                                        Sample <= 4'd0;
                                        Temp_Reg[Index] <= RX_Sync[1];
                                    if (Index == 3'd7)
                                       State <= STOP_STATE;
                                    else
                                        Index <= Index + 3'd1;
                                    end
                                else
                                    Sample <= Sample + 4'd1;
                        end

                    STOP_STATE :
                        begin
                            if (Sample == 4'd15)
                                    begin
                                        State   <= IDLE_STATE;
                                        Sample  <= 4'd0;
                                        RX_Data <= Temp_Reg;
                                        ready   <= 1'b1;
                                    end
                            else
                                Sample <= Sample + 4'd1;
                        end

                        default :
                            begin
                                State <= IDLE_STATE;
                            end

                endcase
            end
        end

    end

endmodule

module RX_FIFO (clk, rst_n, RX_WriteEN, RX_Write, RX_ReadEN, RX_Read, RX_Empty, RX_Full);

input clk, rst_n, RX_WriteEN, RX_ReadEN;
input [7:0] RX_Write;
output [7:0] RX_Read; 
output RX_Empty, RX_Full;

wire clk, rst_n, RX_WriteEN, RX_ReadEN, RX_Empty, RX_Full, Pop, Push;
wire [7:0] RX_Write, RX_Read;

reg [1:0] RX_WritePtr;
reg [1:0] RX_ReadPtr;
reg [2:0] RX_Count;

reg [7:0] RX_Mem [0:3];

    assign RX_Empty = (RX_Count == 3'd0);
    assign RX_Full = (RX_Count == 3'd4);
    assign RX_Read = RX_Mem[RX_ReadPtr];

    assign Push = RX_WriteEN && (!RX_Full);
    assign Pop = RX_ReadEN  && (!RX_Empty);

    always @(posedge clk or negedge rst_n)
        begin

            if (!rst_n)
                begin
                    RX_Mem[0] <= 8'h00;
                    RX_Mem[1] <= 8'h00;
                    RX_Mem[2] <= 8'h00;
                    RX_Mem[3] <= 8'h00;
                    RX_WritePtr <= 2'd0;
                    RX_ReadPtr <= 2'd0;
                    RX_Count <= 3'd0;
            end
            else 
                begin
                    if (Push) 
                        begin
                            RX_Mem[RX_WritePtr] <= RX_Write;
                            RX_WritePtr <= RX_WritePtr + 2'd1;
                        end

                    if (Pop)
                        begin
                            RX_ReadPtr <= RX_ReadPtr + 2'd1;
                        end

    RX_Count <= RX_Count + {2'b00, Push} - {2'b00, Pop};
       
                end

        end

endmodule

module RX_Shift_Latch (clk, rst_n, FIFO_Data, FIFO_RX_Empty, FIFO_ReadEN, Boot_RXRE, MMIO_RE, RX_ReadData, RX_Ready, RX_Full);
input clk, rst_n, FIFO_RX_Empty, Boot_RXRE, MMIO_RE;
input [7:0] FIFO_Data;
output FIFO_ReadEN, RX_Ready, RX_Full;
output [31:0] RX_ReadData;

wire clk, rst_n, FIFO_RX_Empty, Boot_RXRE, MMIO_RE, FIFO_ReadEN, RX_Ready, RX_Full, word_Push, word_Pop;
wire [7:0] FIFO_Data;
wire [31:0] RX_ReadData;

reg RX_WordWP;
reg RX_WordRP;
reg [1:0]  RX_ByteRX_Count;
reg [1:0]  RX_WordRX_Count;
reg [31:0] RX_Latch [0:1];
reg [23:0] RX_Shift;

always @(posedge clk or negedge rst_n)
    begin

        if (!rst_n)
            begin
                RX_Latch[0] <= 32'h00000000;
                RX_Latch[1] <= 32'h00000000;
                RX_Shift <= 24'h000000;
                RX_ByteRX_Count <= 2'd0;
                RX_WordWP <= 1'b0;
                RX_WordRP <= 1'b0;
                RX_WordRX_Count <= 2'd0;
            end
            else
                begin
                    if (FIFO_ReadEN)
                        begin
                            if (RX_ByteRX_Count == 2'd3)
                                begin
                                    RX_Latch[RX_WordWP] <= {FIFO_Data, RX_Shift};
                                    RX_WordWP <= ~RX_WordWP;
                                    RX_ByteRX_Count <= 2'd0;
                                end
                            else
                                begin
                                    RX_Shift    <= {FIFO_Data, RX_Shift[23:8]};
                                    RX_ByteRX_Count <= RX_ByteRX_Count + 2'd1;
                                end
                        end

                    if (word_Pop)
                        begin
                            RX_WordRP <= ~RX_WordRP;
                        end

            RX_WordRX_Count <= RX_WordRX_Count + {1'b0, word_Push} - {1'b0, word_Pop};
        end

    end

    assign RX_Ready = (RX_WordRX_Count != 2'd0);
    assign RX_Full = (RX_WordRX_Count == 2'd2);
    assign RX_ReadData = RX_Latch[RX_WordRP];
    assign FIFO_ReadEN = (!FIFO_RX_Empty) && (!RX_Full);
    assign word_Push = FIFO_ReadEN && (RX_ByteRX_Count == 2'd3);
    assign word_Pop  = (MMIO_RE || Boot_RXRE) && RX_Ready;

endmodule
