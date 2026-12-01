`default_nettype none

`include "Bootloader.v"
`include "GPIO.v"
`include "Baud_Rate_Generator.v"
`include "UART_RX.v"
`include "UART_TX.v"
`include "Pipeline.v"
`include "PC.v"
`include "Instruction_MEM.v"
`include "Control_Unit.v"
`include "ALU_Control_Unit.v"
`include "Register_File.v"
`include "Imm_Extender.v"
`include "Adder.v"
`include "Mux.v"
`include "ALU.v"
`include "Data_MEM.v"
`include "Hazard_Unit.v"

module tt_um_RISCV_CPU_top (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    input  wire       ena,      // always 1 when the design is powered, so you can ignore it
    input  wire       clk,      // clock
    input  wire       rst_n     // reset_n - low to reset
);

  // All output pins must be assigned. If not used, assign to 0.
    assign uio_oe  = 8'b00000010;
    assign uio_out = {6'b000000, tx_serial, 1'b0};

// List all unused inputs to prevent warnings
wire _unused = &{ena, uio_in[1], uio_in[7:4], MMIO_Select, RX_FIFO_Full, TX_FIFOEmpty, 1'b0};

    wire rx_serial  = uio_in[0];
    wire tx_serial;
    wire In_Valid   = uio_in[2];
    wire reload_pin = uio_in[3];
    wire RX_BaudEN, TX_BaudEN;
    wire [7:0] RX_ByteD;
    wire       RX_Valid;
    wire [7:0] RX_FIFOD;
    wire       RX_FIFO_Empty, RX_FIFO_Full, RX_FIFORdEN;
    wire        Boot_RXRE, MMIO_UartRE;
    wire [31:0] UART_RXW;
    wire        RX_UartRdy, RX_UartFull;
    wire        boot_stall, IMem_WriteEN;
    wire [4:0]  IMem_AddressW;
    wire [31:0] IMem_Write;
    wire        MMIO_UartWE;
    wire [31:0] MMIO_Write;
    wire        FIFO_TX_Full, TX_FIFOWEN;
    wire [7:0]  TX_FIFOWD;
    wire        UTWF, UTWB;
    wire        UTSB, TX_UartStart;
    wire [7:0]  TX_UartByte;
    wire        TX_FIFOEmpty, TX_FIFO_Busy;
    wire [1:0]  Mode;
    wire        GPIO_Pulse;
    wire        MMIO_GPIOREN;
    wire [31:0] GPIO_ReadWord, GPIO_ReadByte;
    wire        GPIO_InReady, GPIO_InFull;
    wire MMIO_GPIOWEN, MMIO_GPIOControl;
    wire GPIO_OutBusy, GPIO_OutFull;
    wire        MMIO_Select, MMIO_WriteEN, MMIO_ReadEN;
    wire [4:0]  MMIO_Offset;
    wire UTAB = UTWB || TX_FIFO_Busy;
    wire [31:0] InstrcD, PCD, PC_Plus4D, PC_TargetE;
    wire        PC_SrcE, Reg_WriteW, Reg_WriteE, ALU_SrcE, Mem_WriteE, BranchE;
    wire [1:0]  Result_SrcE, ForwardAE, ForwardBE, Result_SrcM, Result_SrcW;
    wire [2:0]  ALU_ControlE;
    wire [31:0] RD1E, RD2E, PCE, PC_Plus4E, Imm_ExtE, ResultW;
    wire [4:0]  RDE, RDW, RS1E, RS2E, RDM;
    wire        Reg_WriteM, Mem_WriteM;
    wire [31:0] ALU_OPM, RD2M, PC_Plus4M, Read_Data_W, ALU_OPW, PC_Plus4W;

    reg  [31:0] MMIO_Read;

    assign MMIO_GPIOWEN = MMIO_WriteEN && (MMIO_Offset == 5'h00);
    assign MMIO_GPIOREN = MMIO_ReadEN  && (MMIO_Offset == 5'h00);
    assign MMIO_GPIOControl = MMIO_WriteEN && (MMIO_Offset == 5'h04);
    assign GPIO_Pulse = MMIO_WriteEN && (MMIO_Offset == 5'h04) && MMIO_Write[2];
    assign MMIO_UartWE = MMIO_WriteEN && (MMIO_Offset == 5'h0C);
    assign MMIO_UartRE = MMIO_ReadEN  && (MMIO_Offset == 5'h0C);

always @(*)
    begin
        case (MMIO_Offset)
            5'h00: MMIO_Read = GPIO_ReadWord;
            5'h04: MMIO_Read = {22'd0, UTAB, UTWF, RX_UartFull, RX_UartRdy,
                                  Mode, GPIO_OutBusy, GPIO_OutFull, GPIO_InFull, GPIO_InReady};
            5'h08: MMIO_Read = GPIO_ReadByte;
            5'h0C: MMIO_Read = UART_RXW;
            5'h10: MMIO_Read = {28'd0, UTAB, UTWF, RX_UartFull, RX_UartRdy};
            default: MMIO_Read = 32'h00000000;
         endcase
     end  

    Baud_Rate_Generator Baud_Rate_Generator (
                                .clk(clk),
                                .rst_n(rst_n),
                                .RX_Enable(RX_BaudEN),
                                .TX_Enable(TX_BaudEN)
                               );

    UART_RX UART_RX (
                     .clk(clk),
                     .rst_n(rst_n),
                     .CLK_Enable(RX_BaudEN),
                     .RX(rx_serial),
                     .RX_Data(RX_ByteD),
                     .ready(RX_Valid)
                    );

    RX_FIFO RX_FIFO (
                     .clk (clk),
                     .rst_n(rst_n),
                     .RX_WriteEN(RX_Valid),
                     .RX_Write(RX_ByteD),
                     .RX_ReadEN(RX_FIFORdEN),
                     .RX_Read(RX_FIFOD),
                     .RX_Empty(RX_FIFO_Empty),
                     .RX_Full(RX_FIFO_Full)
    );

    RX_Shift_Latch Rx_Shift_Latch (
                                     .clk(clk),
                                     .rst_n(rst_n),
                                     .FIFO_Data(RX_FIFOD),
                                     .FIFO_RX_Empty(RX_FIFO_Empty),
                                     .FIFO_ReadEN(RX_FIFORdEN),
                                     .Boot_RXRE(Boot_RXRE),
                                     .MMIO_RE(MMIO_UartRE),
                                     .RX_ReadData(UART_RXW),
                                     .RX_Ready(RX_UartRdy),
                                     .RX_Full(RX_UartFull)
                                    );

    TX_Shift_Latch TX_Shift_Latch (
                                   .clk(clk),
                                   .rst_n(rst_n),
                                   .MMIO_Write(MMIO_Write),
                                   .MMIO_WriteEN (MMIO_UartWE),
                                   .FIFO_TX_Full(FIFO_TX_Full),
                                   .FIFO_WriteEN(TX_FIFOWEN),
                                   .FIFO_Data(TX_FIFOWD),
                                   .TX_Full(UTWF),
                                   .TX_Word_Busy(UTWB)
                                   );

    Bootloader Bootloader (
                             .clk(clk),
                             .rst_n(rst_n),
                             .reload(reload_pin),
                             .RX_Ready(RX_UartRdy),
                             .RX_ReadData(UART_RXW),
                             .boot(boot_stall),
                             .Boot_RXRE(Boot_RXRE),
                             .IMem_WriteEN(IMem_WriteEN),
                             .IMem_Address(IMem_AddressW),
                             .IMem_Write(IMem_Write)
                            );

    TX_FIFO TX_FIFO (
                       .clk(clk),
                       .rst_n(rst_n),
                       .TX_WriteEN(TX_FIFOWEN),
                       .TX_Write(TX_FIFOWD),
                       .Busy(UTSB),
                       .Byte(TX_UartByte),
                       .Start(TX_UartStart),
                       .TX_Empty(TX_FIFOEmpty),
                       .TX_Full(FIFO_TX_Full),
                       .TX_FIFO_Busy(TX_FIFO_Busy)
                      );

    UART_TX UART_TX (
                     .clk(clk),
                     .rst_n(rst_n),
                     .TX_WriteENable(TX_UartStart),
                     .CLK_Enable(TX_BaudEN),
                     .TX_Data(TX_UartByte),
                     .busy(UTSB),
                     .TX(tx_serial)
                   );

    In_Shift_Latch u_gpio_in (
                              .clk(clk),
                              .rst_n(rst_n),
                              .ui_in(ui_in),
                              .In_Valid(In_Valid),
                              .Mode(Mode),
                              .Pulse(GPIO_Pulse),
                              .MMIO_RE(MMIO_GPIOREN),
                              .Read_Word(GPIO_ReadWord),
                              .Read_Byte(GPIO_ReadByte),
                              .In_Ready(GPIO_InReady),
                              .In_Full(GPIO_InFull)
                            );

    Out_Shift_Latch u_gpio_out (
                                .clk(clk),
                                .rst_n(rst_n),
                                .ui_in(ui_in),
                                .In_Valid(In_Valid),
                                .uo_out(uo_out),
                                .MMIO_WriteEN(MMIO_GPIOWEN),
                                .MMIO_Control(MMIO_GPIOControl),
                                .MMIO_Write(MMIO_Write),
                                .Mode(Mode),
                                .Out_Bsy(GPIO_OutBusy),
                                .Out_Full(GPIO_OutFull)
                               );

    Fetch_Cycle Fetch_Cycle (
                             .clk(clk),
                             .rst_n(rst_n),
                             .boot(boot_stall),
                             .Instrc_MemWE(IMem_WriteEN),
                             .Word_Address(IMem_AddressW),
                             .Write_Instrc(IMem_Write),
                             .PC_SrcE(PC_SrcE),
                             .PC_TargetE(PC_TargetE),
                             .PC_Plus4D(PC_Plus4D),
                             .InstrcD(InstrcD),
                             .PCD(PCD)
                            );

    Decode_Cycle Decode_Cycle (
                               .clk(clk),
                               .rst_n(rst_n),
                               .Flush(boot_stall || PC_SrcE),
                               .InstrcD(InstrcD),
                               .PCD(PCD),
                               .PC_Plus4D(PC_Plus4D),
                               .Reg_WriteW(Reg_WriteW),
                               .RDW(RDW),
                               .ResultW(ResultW),
                               .Reg_WriteE(Reg_WriteE),
                               .ALU_ControlE(ALU_ControlE),
                               .BranchE(BranchE),
                               .ALU_SrcE(ALU_SrcE),
                               .Mem_WriteE(Mem_WriteE),
                               .Result_SrcE(Result_SrcE),
                               .RD1E(RD1E),
                               .RD2E(RD2E),
                               .RDE(RDE),
                               .PCE(PCE),
                               .PC_Plus4E(PC_Plus4E),
                               .Imm_ExtE(Imm_ExtE),
                               .RS1E(RS1E),
                               .RS2E(RS2E)
                              );

    Execute_Cycle Execute_Cycle (
                               .clk(clk),
                               .rst_n(rst_n),
                               .Reg_WriteE(Reg_WriteE),
                               .ALU_SrcE(ALU_SrcE),
                               .Mem_WriteE(Mem_WriteE),
                               .Result_SrcE(Result_SrcE),
                               .BranchE(BranchE),
                               .ALU_ControlE(ALU_ControlE),
                               .RD1E(RD1E),
                               .RD2E(RD2E),
                               .RDE(RDE),
                               .PCE(PCE),
                               .PC_Plus4E(PC_Plus4E),
                               .Imm_ExtE(Imm_ExtE),
                               .Forward_AE(ForwardAE),
                               .Forward_BE(ForwardBE),
                               .ResultW(ResultW),
                               .Result_FwdM(ALU_OPM),
                               .PC_SrcE(PC_SrcE),
                               .PC_TargetE(PC_TargetE),
                               .Reg_WriteM(Reg_WriteM),
                               .Mem_WriteM(Mem_WriteM),
                               .Result_SrcM(Result_SrcM),
                               .RDM(RDM),
                               .ALU_OPM(ALU_OPM),
                               .RD2M(RD2M),
                               .PC_Plus4M(PC_Plus4M)
                               );

    Memory_Cycle Memory_Cycle (
                               .clk(clk),
                               .rst_n(rst_n),
                               .Result_SrcW(Result_SrcW),
                               .Reg_WriteM(Reg_WriteM),
                               .Result_SrcM(Result_SrcM),
                               .Mem_WriteM(Mem_WriteM),
                               .ALU_OPM(ALU_OPM),
                               .PC_Plus4M(PC_Plus4M),
                               .RDM(RDM),
                               .RD2M(RD2M),
                               .Reg_WriteW(Reg_WriteW),
                               .RDW(RDW),
                               .MMIO_Select(MMIO_Select),
                               .MMIO_Offset(MMIO_Offset),
                               .MMIO_WriteEN(MMIO_WriteEN),
                               .MMIO_ReadEN(MMIO_ReadEN),
                               .MMIO_Write(MMIO_Write),
                               .MMIO_Read(MMIO_Read),
                               .Read_Data_W(Read_Data_W),
                               .ALU_OPW(ALU_OPW),
                               .PC_Plus4W(PC_Plus4W)
                               );

    WriteBack_Cycle WriteBack_Cycle (
                                     .Result_SrcW(Result_SrcW),
                                     .ALU_OPW(ALU_OPW),
                                     .Read_Data_W(Read_Data_W),
                                     .PC_Plus4W(PC_Plus4W),
                                     .ResultW(ResultW)
                                     );

    Hazard_Unit Hazard_Unit (
                        .rst_n(rst_n),
                         .Reg_WriteM(Reg_WriteM),
                         .Reg_WriteW(Reg_WriteW),
                         .RDM(RDM),
                         .RDW(RDW),
                         .RS1(RS1E),
                         .RS2(RS2E),
                         .ForwardAE(ForwardAE),
                         .ForwardBE(ForwardBE)
                         );

endmodule
