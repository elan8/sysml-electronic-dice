# STM32F407 dice circuit

![Functional schematic for the STM32F407 electronic dice simulation](schematic.svg)

The selected device is the STM32F407VGT6. The model uses a nominal regulated
3.3 V input, compatible with the device's 1.8–3.6 V supply range. The figure
shows the simulated connections. Package pinout, decoupling and programming
connections for a physical implementation are specified in the device
reference. [STMicroelectronics STM32F407VG and datasheet](https://www.st.com/en/microcontrollers-microprocessors/STM32F407vg.html)

| Connection | Simulated circuit |
| --- | --- |
| VDD and VSS | Regulated 3.3 V and common return. The supply equivalent has 0.9 Ω source resistance and a 0.1 Ω closed power switch |
| Decoupling | 100 nF and 10 µF across the rails, each initialized at 3.3 V |
| PA0 | Active-low roll input with a 10 kΩ pull-up and a normally open switch to ground |
| PD0 | Upper left |
| PD1 | Upper right |
| PD2 | Middle left |
| PD3 | Center |
| PD4 | Middle right |
| PD5 | Lower left |
| PD6 | Lower right |

Every output drives an active-high red LED through a 560 Ω resistor. The
piecewise-linear LED model uses a 1.9 V forward drop and 20 Ω slope resistance.
The 50 Ω push-pull resistance and 2 mA background load are circuit-model
assumptions. The 30 mA limit applies to this equivalent circuit. Hardware
power consumption needs a separate bench measurement.

## Simulation boundary

The [SysML circuit](../model/60_systems/00_ElectronicDice/Circuit.sysml) and
[Modelica equations](../model/60_systems/00_ElectronicDice/ElectronicDiceBoard.mo)
share the same supply and LED topology across both fixtures. The standalone
fixture scripts the button and pip outputs for independent electrical checks.
In the closed loop, Modelica supplies the bouncing contact and branch currents.
Run42 maps the PA0 voltage to a digital level at 1.65 V and samples the actual
firmware's PD0–PD6 outputs. LabWired and the firmware use the 16 MHz internal
reset clock. The firmware samples the button every millisecond.

The model covers nominal behavior at recorded instants. Component tolerances,
regulator dynamics, enclosure, PCB layout and physical validation are separate
engineering work.
