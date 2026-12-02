# SPDX-FileCopyrightText: © 2024 Tiny Tapeout
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles


@cocotb.test()
async def test_project(dut):
    dut._log.info("Start")

    # Set the clock period to 111.11 ns (9 MHz)
    clock = Clock(dut.clk, 111.11, unit="ns")
    cocotb.start_soon(clock.start())

    # Reset
    dut._log.info("Reset")
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 1
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 10)
    dut.rst_n.value = 1

    dut._log.info("Test project behavior")

    BIT_CYCLES = 938

    program = [
               0x00700093,     # addi x1, x0, 7
               0x01400113,     # addi x2, x0, 20
               0x002081B3,     # add x3,x1, x2
               0x10302023,     # sw x3, 0x100(x0)
               0x00000063,     # beq x0, x0, 0
              ]

    instructions = program + [0x00000013] * 11

    Word = []
    for Instrc in instructions:
        Word += Instrc.to_bytes(4, "little")

    for Byte in Word[:-1]:
        Frame = [0] + [(Byte >> i) & 1 for i in range(8)] + [1]
        for bit in Frame:
            dut.uio_in.value = bit
            await ClockCycles(dut.clk, BIT_CYCLES)

    dut.uio_in.value = 0
    await ClockCycles(dut.clk, BIT_CYCLES * 9)
    dut.uio_in.value = 1

    while int(dut.uo_out.value) == 0:
        await ClockCycles(dut.clk, 1)

    dut._log.info(f"Output = {int(dut.uo_out.value)} (0x{int(dut.uo_out.value):02x})")
    assert dut.uo_out.value == 27

    # Keep testing the module by changing the input values, waiting for
    # one or more clock cycles, and asserting the expected output values.
