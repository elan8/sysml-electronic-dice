# Project baseline

The system of interest is `ElectronicDice::demoDie`, a pushbutton and a seven-pip
LED display driven by one STM32F407VGT6. The SysML specification, architecture
and integration follow the Elan8 system-engineering roles. The architecture
allocates a reference debounce behavior to the MCU. The co-simulation executes
its Cortex-M firmware on LabWired.

| Component | Baseline |
| --- | --- |
| SysML language and library | SysML v2.0, 2026-04 standard-library sources |
| Model checker | Spec42 0.64.0 |
| Run42 interface | 0.2.0, including whole-run assertions and explicit `PassIf` verdicts |
| Simulation engines | Run42's Rumoca 0.11.1 and pinned LabWired host `labwired-v0.1.0` |
| Elan8 library | Domain library 0.11.0, including physical-modeling metadata |
| Report generation | Doc42 with Run42 verdict-evidence support |

## Verification

- The reference behavior receives logical button events. The 10 ms setting
  qualifies stable presses and releases. The 3 ms comparison intentionally
  accepts extra rolls in both scripted debounce cases.
- The standalone electrical cases script the contact and GPIO states. They
  check the rail, supply current, button and LED currents at the specified
  end times. They share the topology and electrical assumptions of the
  firmware-driven model.
- The LabWired case accepts one roll for each bouncing press. The applied
  GPIO transitions are observed at 29, 129, 229, 329, 429 and 529 ms. The
  display blanks at 779 ms. The fixture checks current at every observed
  millisecond and reports the ELF, board and engine fingerprints.

See [reproduction commands](README.md) and [electrical assumptions](hardware/README.md).
