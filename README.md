# Electronic dice

An STM32F407VGT6 reads an active-low roll button on PA0 and drives seven red
LED pips from PD0 through PD6. The electrical model uses a regulated 3.3 V input
and 560 Ω LED resistors. [Circuit and pin map](hardware/README.md)

| Model or evidence | Purpose |
| --- | --- |
| [System](model/60_systems/00_ElectronicDice/system.sysml) | Requirements, architecture and selected STM32F407 integration |
| [Roll controller](model/60_systems/RollController/system.sysml) | SysML reference behavior and its allocation to the MCU |
| [Circuit](model/60_systems/00_ElectronicDice/Circuit.sysml) | Shared electrical topology with scripted and firmware-driven test configurations |
| [STM32 firmware](co-simulation/stm32/main.rs) | Cortex-M ELF that samples PA0 and sets the seven outputs |
| [Firmware verification](co-simulation/stm32/ElfPlay.sysml) | Six bouncing presses, end-time checks and trace evidence |

## Run the firmware and circuit together

Use PowerShell 7, Python 3, Spec42, Run42 0.3 or later, and Rust with the
`thumbv7em-none-eabihf` target. Run42 needs an Elan8 account with Run42 access.
The script uses the STM32F407 chip descriptor shipped beside the Run42 executable
and configures LabWired for the same 16 MHz reset clock as the firmware. Run42
installs its pinned LabWired host on first use.

```powershell
rustup target add thumbv7em-none-eabihf
./scripts/labwired-elf.ps1 -StdlibPath <expanded-stdlib> -DomainLibraryPath <domain-library-model>
```

The SysML scenario `DiceElf::playOnBoard` supplies the firmware and GPIO mappings.
Use a domain library that includes `PhysicalModeling::SampledController`.
Run42 drives PA0 from the Modelica button voltage every millisecond and
applies the seven GPIO outputs to the LED circuit. The case checks six rolls
from 24 contact edges and a 250 ms display timeout. An independent checker
verifies each LED current and the face sequence across 801 samples, then
checks blanking. The script writes the verdict and CSV/SVG traces under
`generated/labwired-elf-*`. Add `-CheckFailures` to exercise missing-host and
unsupported-pad errors, or `-Doc42 doc42` to generate `DICE-VR-002.pdf`.
With a Run42 source build, pass `-Run42LibraryPath` with the checkout’s
`run42-library` and `-LabWiredChip` with the packaged
`examples/bldc/board/chips/stm32f407.yaml`.

## Run the reference and electrical checks

```powershell
./scripts/demo.ps1 -StdlibPath <expanded-stdlib> -DomainLibraryPath <domain-library-model>
```

The two SysML debounce cases compare 3 ms and 10 ms settings. Three scripted
electrical cases test blank, six pips and one pip on the same STM32F407 circuit.
These checks use their own test stimuli and end-time verdicts. The script writes
both model snapshots, verdicts, traces and the Doc42 report `DICE-VR-001.pdf`
under `generated/`. Use `-SkipReport` to run the checks without Doc42.

See the [project baseline](project.md) for tool versions and model assumptions.
