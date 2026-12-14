## How it works

This is a vending machine. Insert coins, select a drink, and press buy.

Coins are 5k and 10k. The balance is capped at 20k. Drink selection
`00` and `01` cost 10k, selection `10` and `11` cost 15k.

The finite state machine tracks the balance in states for 0, 5, 10, 15
and 20k, plus dispense and error states. If the balance is enough, buy
moves to dispense, latches the selected drink and the change, and then
returns to idle when the dispense timer finishes. If the balance is too
low, buy moves to the error state for a short time and then returns to
the previous balance, so the inserted money is not lost.

Inputs are on `ui_in`: bit 0 is coin 5k, bit 1 is coin 10k, bit 2 is buy,
and bits 4:3 are the drink selection. Outputs are on `uo_out`: bits 3:0
are a one-hot drink indicator, bit 4 is the low-balance error, bit 5 is
the maximum-balance indicator, and bits 7:6 are the change code
(`00` = 0, `01` = 5, `10` = 10). The balance is a 5-bit binary value on
`uio_out[4:0]`, with `uio_oe` set for those pins only.

The dispense and error durations are set by the `T_DISP` and `T_ERR`
parameters in `src/project.v`. The defaults are chosen for cocotb
testing at 100 kHz. See `docs/FPGA_ASIC_NOTES.md` before changing them
for a real demo board clock.

## How to test

Reset the design, then drive `ui_in` and check `uo_out` and `uio_out`.

1. Select drink `00` (price 10k).
2. Press coin 5k, then coin 10k. The balance on `uio_out[4:0]` is 15.
3. Press buy. `uo_out[3:0]` is `0001`, the change code on `uo_out[7:6]`
   is `01` (5k), and the balance returns to 0 after the dispense timer.
4. Select drink `10` (price 15k), insert 5k, and press buy. The error
   bit `uo_out[4]` goes high and the balance stays at 5k, then the
   design returns to the 5k state.
5. Insert coins until the balance is 20k. The maximum-balance bit
   `uo_out[5]` goes high and further coins are ignored until a purchase.

The cocotb suite in `test/test.py` covers these cases, including
exact payment, overpayment with change, low-balance error, and the
20k clamp. Run it with `make` in the `test` directory, or watch the
test workflow in GitHub Actions.

## External hardware

No external hardware is required for simulation. On a demo board the
design needs only push buttons or a microcontroller driving `ui_in`,
and LEDs or a microcontroller reading `uo_out` and `uio_out`. There is
no LCD and no seven-segment display in this Tiny Tapeout version; the
FPGA version had both, and they were removed for the reasons in
`docs/FPGA_ASIC_NOTES.md`.
