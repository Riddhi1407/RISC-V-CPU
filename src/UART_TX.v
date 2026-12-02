`default_nettype none

module UART_TX(clk, rst_n, TX_WriteENable, CLK_Enable, TX_Data, busy, TX);

input clk, rst_n, TX_WriteENable, CLK_Enable;
input [7:0] TX_Data;
output busy;
output TX;

wire busy;

parameter Idle_State = 2'b00;
parameter Start_State = 2'b01;
parameter Data_State = 2'b10;
parameter Stop_State = 2'b11;

reg TX;
reg [7:0] Data;
reg [2:0] Index;
reg [1:0] State = Idle_State;

always @(posedge clk or negedge rst_n)
    begin

        if (!rst_n)
             begin
                 State <= Idle_State;
                 Data  <= 8'h00;
                 Index <= 3'b000;
                 TX    <= 1'b1;
             end
        else

        case(State)

            Idle_State :
                begin
                    TX <= 1'b1;
                    if (TX_WriteENable == 1'b1)
                        begin
                            State <= Start_State;
                            Data <= TX_Data;
                            Index <= 3'b000;
                        end
                end

            Start_State :
                begin
                    if (CLK_Enable == 1'b1)
                        begin
                            TX <= 1'b0;
                            State <= Data_State;
                        end
                end

            Data_State :
                begin
                    if (CLK_Enable == 1'b1)
                        begin
                            TX <= Data[Index];
                            if (Index == 3'b111)
                                State <= Stop_State;
                            else
                                Index <= Index + 3'b001;
                        end
                end

            Stop_State :
                begin
                    if (CLK_Enable == 1'b1)
                        begin
                            TX <= 1'b1;
                            State <= Idle_State;
                        end
                end

            default : 
                begin
                    TX <= 1'b1;
                    State <= Idle_State;
                end

        endcase

    end

    assign busy = (State != Idle_State) ? 1'b1 : 1'b0;

endmodule

module TX_FIFO (clk, rst_n, TX_WriteEN, TX_Write, Busy, Byte, Start, TX_Empty, TX_Full, TX_FIFO_Busy);
    
input clk, rst_n, TX_WriteEN, Busy;
input [7:0] TX_Write;
output TX_Empty, TX_Full, TX_FIFO_Busy;
output Start;
output [7:0] Byte;

wire clk, rst_n, TX_WriteEN, Busy, TX_Empty, TX_Full, TX_FIFO_Busy, TX_Push, TX_Pop;
wire [7:0] TX_Write;

reg Start;
reg [1:0] TX_WritePtr;
reg [1:0] TX_ReadPtr;
reg [2:0] TX_Count;
reg [7:0] Byte;
reg [7:0] TX_Mem [0:3];

    always @(posedge clk or negedge rst_n)
        begin

            if (!rst_n)
                begin
                    TX_Mem[0] <= 8'h00;
                    TX_Mem[1] <= 8'h00;
                    TX_Mem[2] <= 8'h00;
                    TX_Mem[3] <= 8'h00;
                    TX_WritePtr <= 2'd0;
                    TX_ReadPtr <= 2'd0;
                    TX_Count <= 3'd0;
                    Byte<= 8'h00;
                    Start <= 1'b0;
                end
            else
                begin
                    if (TX_Push)
                        begin
                             TX_Mem[TX_WritePtr] <= TX_Write;
                             TX_WritePtr<= TX_WritePtr + 2'd1;
                        end

            Start <= TX_Pop;

            if (TX_Pop)
                begin
                Byte <= TX_Mem[TX_ReadPtr];
                TX_ReadPtr <= TX_ReadPtr + 2'd1;
                end

            TX_Count <= TX_Count + {2'b00, TX_Push} - {2'b00, TX_Pop};
        end

    end

    assign TX_Empty = (TX_Count == 3'd0);
    assign TX_Full = (TX_Count == 3'd4);
    assign TX_FIFO_Busy = (!TX_Empty) || Start || Busy;
    assign TX_Push = TX_WriteEN && (!TX_Full);
    assign TX_Pop = (!Busy) && (!Start) && (!TX_Empty);

endmodule

module TX_Shift_Latch ( clk, rst_n, MMIO_WriteEN, MMIO_Write, FIFO_TX_Full, FIFO_WriteEN, FIFO_Data, TX_Full, TX_Word_Busy);
    
input  clk, rst_n, MMIO_WriteEN, FIFO_TX_Full;
input [31:0] MMIO_Write;
output FIFO_WriteEN, TX_Full, TX_Word_Busy;
output [7:0]FIFO_Data;

wire clk, rst_n, TX_Empty, TX_Full, TX_Word_Busy, MMIO_WriteEN, FIFO_TX_Full, FIFO_WriteEN, word_Push, word_Pop;
wire [7:0]FIFO_Data;
wire [31:0] MMIO_Write, CRR_Word;
    
    reg TX_WordWP;
    reg TX_WordRP;
    reg [1:0] TX_Byte_Count;
    reg [1:0] TX_Word_Count;

    reg [31:0] TX_Latch [0:1];

    always @(posedge clk or negedge rst_n)
        begin
            if (rst_n == 1'b0)
                begin
                    TX_Latch[0] <= 32'h00000000;
                    TX_Latch[1] <= 32'h00000000;
                    TX_Byte_Count <= 2'd0;
                    TX_WordWP <= 1'b0;
                    TX_WordRP <= 1'b0;
                    TX_Word_Count <= 2'd0;
                end
            else
                begin
                    if (word_Push)
                        begin
                            TX_Latch[TX_WordWP] <= MMIO_Write;
                            TX_WordWP <= ~TX_WordWP;
                        end

                    if (FIFO_WriteEN)
                        begin
                            if (TX_Byte_Count == 2'd3) 
                                begin
                                    TX_Byte_Count <= 2'd0;
                                    TX_WordRP <= ~TX_WordRP;
                                end
                            else
                                begin
                                    TX_Byte_Count <= TX_Byte_Count + 2'd1;
                                end
                        end

    TX_Word_Count <= TX_Word_Count + {1'b0, word_Push} - {1'b0, word_Pop};
                end

        end

    assign TX_Empty = (TX_Word_Count == 2'd0);
    assign TX_Full= (TX_Word_Count == 2'd2);
    assign TX_Word_Busy = !TX_Empty;
    assign word_Push = MMIO_WriteEN && (!TX_Full);
    assign FIFO_WriteEN = (!TX_Empty) && (!FIFO_TX_Full);
    assign word_Pop = FIFO_WriteEN && (TX_Byte_Count == 2'd3);
    assign CRR_Word = TX_Latch[TX_WordRP];
    assign FIFO_Data = (TX_Byte_Count == 2'd0) ? CRR_Word[7:0]   :
                       (TX_Byte_Count == 2'd1) ? CRR_Word[15:8]  :
                       (TX_Byte_Count == 2'd2) ? CRR_Word[23:16] :
                                                 CRR_Word[31:24];

endmodule
