# SPDX-FileCopyrightText: © 2024 Tiny Tapeout
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles

# Pin mapping, see info.yaml and docs/info.md.
# ui_in[0] = coin 5k, ui_in[1] = coin 10k, ui_in[2] = buy,
# ui_in[4:3] = drink selection (00/01 = 10k, 10/11 = 15k).
# uo_out[3:0] = drink one-hot, uo_out[4] = error, uo_out[5] = max balance,
# uo_out[7:6] = change code (00 = 0, 01 = 5, 10 = 10).
# uio_out[4:0] = balance in binary (0..20).
#
# Timing: DEB_CYC is 20 in src/project.v, so every button press is held
# for 40 clocks. T_DISP is 10000 and T_ERR is 5000, so a dispense wait is
# 10100 clocks and an error wait is 5100 clocks. At the 100 kHz test
# clock that is 101 ms and 51 ms of simulated time.


@cocotb.test()
async def test_vending_machine(dut):
    dut._log.info("Start")

    # Set the clock period to 10 us (100 KHz)
    clock = Clock(dut.clk, 10, unit="us")
    cocotb.start_soon(clock.start())

    drink = 0

    async def set_drink(sel):
        nonlocal drink
        drink = sel
        dut.ui_in.value = sel << 3
        await ClockCycles(dut.clk, 2)

    async def press(bit):
        dut.ui_in.value = (drink << 3) | (1 << bit)
        await ClockCycles(dut.clk, 40)
        dut.ui_in.value = drink << 3
        await ClockCycles(dut.clk, 40)

    async def do_reset():
        nonlocal drink
        dut.ui_in.value = 0
        dut.rst_n.value = 0
        await ClockCycles(dut.clk, 10)
        dut.rst_n.value = 1
        await ClockCycles(dut.clk, 10)
        await set_drink(0)

    def saldo():
        return int(dut.uio_out.value) & 0x1F

    def uo():
        return int(dut.uo_out.value)

    def change():
        return ((uo() >> 6) & 0x3) * 5

    def drink_led():
        return uo() & 0xF

    def err():
        return (uo() >> 4) & 1

    def max_led():
        return (uo() >> 5) & 1

    # Reset
    dut._log.info("Reset")
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 10)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 10)
    assert saldo() == 0
    assert drink_led() == 0
    assert err() == 0

    # Scenario 1: 5k + 10k = 15k, buy price 10k, change 5k
    dut._log.info("Scenario 1: 5k+10k, buy 10k, change 5k")
    await set_drink(0)
    await press(0)
    assert saldo() == 5, f"saldo after 5k is {saldo()}, expected 5"
    await press(1)
    assert saldo() == 15, f"saldo after 5k+10k is {saldo()}, expected 15"
    await press(2)
    assert drink_led() == 1, f"drink_led is {drink_led()}, expected 1"
    assert change() == 5, f"change is {change()}, expected 5"
    assert saldo() == 0
    await ClockCycles(dut.clk, 10100)
    assert drink_led() == 0
    assert change() == 0
    assert saldo() == 0

    # Scenario 2: balance too low, error, balance is kept
    dut._log.info("Scenario 2: 5k, buy 15k, error")
    await set_drink(2)
    await press(0)
    assert saldo() == 5
    await press(2)
    assert err() == 1, "error bit should be high after buying with 5k"
    assert saldo() == 5, f"saldo in error state is {saldo()}, expected 5"
    await ClockCycles(dut.clk, 5100)
    assert err() == 0
    assert saldo() == 5, f"saldo after error is {saldo()}, expected 5"

    # Scenario 3: 15k, buy price 15k, change 0
    dut._log.info("Scenario 3: 15k, buy 15k, change 0")
    await press(1)
    assert saldo() == 15
    await press(2)
    assert drink_led() == 4, f"drink_led is {drink_led()}, expected 4"
    assert change() == 0
    await ClockCycles(dut.clk, 10100)
    assert drink_led() == 0
    assert saldo() == 0

    # Scenario 4: clamp at 20k, buy price 10k, change 10k
    dut._log.info("Scenario 4: clamp 20k, buy 10k, change 10k")
    await do_reset()
    await set_drink(1)
    await press(1)
    await press(1)
    await press(1)
    assert saldo() == 20, f"saldo is {saldo()}, expected 20"
    assert max_led() == 1, "max balance bit should be high at 20k"
    await press(2)
    assert drink_led() == 2, f"drink_led is {drink_led()}, expected 2"
    assert change() == 10, f"change is {change()}, expected 10"
    await ClockCycles(dut.clk, 10100)
    assert drink_led() == 0
    assert saldo() == 0

    # Scenario 5: 10k, buy price 15k, error, back to 10k
    dut._log.info("Scenario 5: 10k, buy 15k, error")
    await set_drink(3)
    await press(1)
    assert saldo() == 10
    await press(2)
    assert err() == 1
    assert saldo() == 10
    await ClockCycles(dut.clk, 5100)
    assert err() == 0
    assert saldo() == 10, f"saldo after error is {saldo()}, expected 10"
