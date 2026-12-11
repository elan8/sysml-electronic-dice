# Electronic dice

A pocket-sized electronic die with a pushbutton, an ATtiny1616, and seven red LEDs. It runs on three replaceable AAA alkaline cells in series for a nominal 4.5 V. The demo checks button debounce and simulates the circuit under three display and button conditions.

## Model

The project follows [Elan8 MBSE Methodology](https://github.com/elan8/mbse-methodology). [Root.sysml](model/Root.sysml) aliases the selected product as `systemOfInterest`.

| Area | Contents |
| --- | --- |
| [Context](model/00_context/Context.sysml) and [use case](model/10_usecases/UseCases.sysml) | The player presses the button and reads the pips. |
| [Stakeholder needs](model/20_requirements/StakeholderRequirements.sysml) | One throw per deliberate press and a readable result. |
| [Electronic dice](model/60_systems/00_ElectronicDice/system.sysml) | Black-box specification, gray-box architecture and white-box selection of the controller design. |
| [Roll controller](model/60_systems/RollController/system.sysml) | Controller contract and firmware behavior allocated to the microcontroller. |
| [Verification](model/60_systems/00_ElectronicDice/Verification.sysml) | Timed raw-contact inputs and assertions on roll count and face. |
| [Circuit](hardware/README.md) | Schematic, physical net connections, pip mapping, and SysML/Modelica electrical simulation. |
| [Closed-loop fixture](co-simulation/ClosedLoop.sysml) | A bouncing contact drives the actual simulated GPIO input. A Wasm controller reads that voltage and commands the LED circuit. |
| [Report](model/80_documents/Documents.sysml) | Doc42 architecture, requirement traceability and Run42 verdicts. |

## Run the demo

Use PowerShell 7, Spec42 0.60.2, the SysML v2 2026-04 standard-library sources, the Elan8 domain-library sources, a Run42 build with SysML state-machine and Modelica verification, and Doc42 0.8.1. The verified local tool and dependency details are in [project.md](project.md). Commercial builds use the applicable Elan8 credentials.

From this project directory, with the tools on PATH:

```powershell
./scripts/demo.ps1 -StdlibPath <expanded-stdlib> -DomainLibraryPath <domain-library-model>
```

Pass `-Spec42`, `-Run42` and `-Doc42` to select specific executables. Each execution stores its model snapshots and evidence in a new `generated/` subdirectory. The script checks the selected model, changes only the debounce setting in the comparison snapshot, runs both snapshots, and builds `DICE-VR-001.pdf` from the verdicts. The selected run also writes CSV trajectories and SVG plots for the physical cases to `traces/`.

| Scenario | 3 ms comparison | 10 ms selected |
| --- | --- | --- |
| One bouncing press | Fail. The count and face assertions fail. | Pass. One roll registers. |
| Release bounce and a second deliberate press | Fail. The count and face assertions fail. | Pass. Two rolls register. |

The standalone controller uses raw contact edges with 6 ms transient pulses and 40 ms stable intervals. The selected design qualifies closure before accepting a roll and qualifies opening before re-arming. It advances through a deterministic 1–6 sequence for verification.

The standalone circuit cases apply scripted button and GPIO states. They verify blank with the button released, six pips with the button held, and the center pip with the button released. The simulation uses nominal component equivalents and a fixed battery model.

## Historical WebAssembly closed-loop demo

Use the same toolchain plus Rust with the `wasm32-unknown-unknown` target. Run42 needs its Wasm–Modelica execution driver with ABI 2. From this project directory:

```powershell
rustup target add wasm32-unknown-unknown
./scripts/closed-loop.ps1 -StdlibPath <expanded-stdlib> -DomainLibraryPath <domain-library-model>
```

The script builds the [Rust controller](co-simulation/controller.rs) with no external Rust dependencies, stages the co-simulation case, and runs it alongside the standalone cases. The Modelica contact makes six presses 100 ms apart. Each starts with a 6 ms closure, followed by a 6 ms opening and a 40 ms stable closure. Run42 feeds the controller the simulated button and rail voltages every millisecond. The 10 ms debounce accepts one roll per press, and each accepted roll restarts the 250 ms display timer.

The [verification monitor](co-simulation/play_monitor.rs) checks the roll count and command at every tick. It compares all seven measured currents with the expected pip pattern for each of the six faces, then checks that the display blanks. The output directory contains the Run42 JSON verdicts, CSV and SVG traces, and the Doc42 report `DICE-VR-002.pdf`.

The controller runs as a Wasm guest with a deterministic face sequence. Random face selection, a flashable ATtiny1616 build, battery life, and bench validation are follow-on work.

## Verify the STM32 GPIO loop on LabWired

The STM32F407 bench uses a 3.3 V supply and seven 560 Ω LED resistors. The Rust ELF
uses the MCU’s SysTick and GPIO registers. Run42 sends the circuit’s button level
to PA0 and drives the Modelica LED branches with PD0 through PD6.

Use a [Run42 build with `verify --case`](https://github.com/elan8/run42/pull/91), Python 3, and the Rust
`thumbv7em-none-eabihf` target. Run42 installs its pinned LabWired host on first
use. Use the `nucleo-f407.yaml` manifest from the Run42 package's
`examples/bldc/board/systems` directory and keep it beside its board resources.

```powershell
rustup target add thumbv7em-none-eabihf
./scripts/labwired-elf.ps1 -StdlibPath <expanded-stdlib> -DomainLibraryPath <domain-library-model> -LabWiredSystem <nucleo-f407.yaml>
```

The script builds one ELF and runs `DiceElf::playSixRolls`. The case checks six
accepted rolls from 24 contact edges and a 250 ms display timeout. An independent
trace check verifies all seven LED currents at each millisecond from 0 to 800 ms
and confirms the face sequence and display blanking. The verdict and traces are
written under `generated/labwired-elf-*`. Add `-CheckFailures` to also verify that
a missing host and an unsupported GPIO pad produce case-level errors.
