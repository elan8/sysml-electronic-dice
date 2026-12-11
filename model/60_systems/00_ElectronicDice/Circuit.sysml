package DiceCircuit {
    private import Elan8::PhysicalModeling::ModelicaModel;
    private import ISQ::*;
    private import SI::*;

    port def Pin;

    part def RegulatedSupply {
        @ModelicaModel { className = "ElectronicDiceBoard.RegulatedSupply"; resourceUri = "ElectronicDiceBoard.mo"; }
        attribute voltage : ElectricPotentialValue;
        attribute internalResistance : ResistanceValue;
        attribute current : ElectricCurrentValue;
        port positive : Pin;
        port negative : Pin;
    }

    part def Resistor {
        @ModelicaModel { className = "ElectronicDiceBoard.Resistor"; resourceUri = "ElectronicDiceBoard.mo"; }
        attribute resistance : ResistanceValue;
        port positive : Pin;
        port negative : Pin;
    }

    part def DecouplingCapacitor {
        @ModelicaModel { className = "ElectronicDiceBoard.DecouplingCapacitor"; resourceUri = "ElectronicDiceBoard.mo"; }
        attribute capacitance : CapacitanceValue;
        attribute initialVoltage : ElectricPotentialValue;
        port positive : Pin;
        port negative : Pin;
    }

    abstract part def ButtonContact {
        port positive : Pin;
        port negative : Pin;
    }

    part def PushButtonContact :> ButtonContact {
        @ModelicaModel { className = "ElectronicDiceBoard.PushButtonContact"; resourceUri = "ElectronicDiceBoard.mo"; }
    }

    part def BouncingButtonContact :> ButtonContact {
        @ModelicaModel { className = "ElectronicDiceBoard.BouncingButtonContact"; resourceUri = "ElectronicDiceBoard.mo"; }
    }

    part def LedBranch {
        @ModelicaModel { className = "ElectronicDiceBoard.LedBranch"; resourceUri = "ElectronicDiceBoard.mo"; }
        attribute resistance : ResistanceValue default 560 [ohm];
        attribute forwardVoltage : ElectricPotentialValue = 1.9 [V];
        attribute current : ElectricCurrentValue;
        port positive : Pin;
        port negative : Pin;
    }

    part def Stm32GpioIo :> DiceLibrary::STM32F407VGT6 {
        doc /* Electrical equivalent of the supply, PA0 and PD0 through PD6. */
        @ModelicaModel { className = "ElectronicDiceBoard.Stm32GpioIo"; resourceUri = "ElectronicDiceBoard.mo"; }
        attribute railVoltage : ElectricPotentialValue;
        attribute buttonVoltage : ElectricPotentialValue;
        port vdd : Pin;
        port gnd : Pin;
        port button : Pin;
        port topLeft : Pin;
        port topRight : Pin;
        port middleLeft : Pin;
        port center : Pin;
        port middleRight : Pin;
        port bottomLeft : Pin;
        port bottomRight : Pin;
    }

    part def Ground {
        @ModelicaModel { className = "ElectronicDiceBoard.Ground"; resourceUri = "ElectronicDiceBoard.mo"; }
        port pin : Pin;
    }

    part def ScriptedStm32Io :> Stm32GpioIo {
        @ModelicaModel { className = "ElectronicDiceBoard.ScriptedStm32Io"; resourceUri = "ElectronicDiceBoard.mo"; }
    }

    abstract part def Circuit {
        doc /* Electrical realization of the selected die. Seven branches
             * represent R1–R7 and D1–D7. The power switch is held on in these
             * fixtures and modeled as its contact resistance. */
        part supplySource : RegulatedSupply {
            attribute :>> voltage default 3.3 [V];
            attribute :>> internalResistance = 0.9 [ohm];
        }
        part powerSwitch : Resistor { attribute :>> resistance = 0.1 [ohm]; }
        part mcu : Stm32GpioIo;
        part ground : Ground;
        part decoupling : DecouplingCapacitor {
            attribute :>> capacitance = 0.1 [micro * F];
            attribute :>> initialVoltage default 3.3 [V];
        }
        part bulk : DecouplingCapacitor {
            attribute :>> capacitance = 10 [micro * F];
            attribute :>> initialVoltage default 3.3 [V];
        }
        part rollSwitch : ButtonContact;
        part pullup : Resistor { attribute :>> resistance = 10 [kilo * ohm]; }
        part topLeft : LedBranch;
        part topRight : LedBranch;
        part middleLeft : LedBranch;
        part center : LedBranch;
        part middleRight : LedBranch;
        part bottomLeft : LedBranch;
        part bottomRight : LedBranch;

        connect supplySource.positive to powerSwitch.positive;
        connect powerSwitch.negative to mcu.vdd;
        connect mcu.vdd to decoupling.positive;
        connect mcu.vdd to bulk.positive;
        connect mcu.vdd to pullup.positive;
        connect pullup.negative to mcu.button;
        connect mcu.button to rollSwitch.positive;

        connect ground.pin to supplySource.negative;
        connect ground.pin to mcu.gnd;
        connect ground.pin to bulk.negative;
        connect ground.pin to decoupling.negative;
        connect ground.pin to rollSwitch.negative;

        connect mcu.topLeft to topLeft.positive;
        connect topLeft.negative to ground.pin;
        connect mcu.topRight to topRight.positive;
        connect topRight.negative to ground.pin;
        connect mcu.middleLeft to middleLeft.positive;
        connect middleLeft.negative to ground.pin;
        connect mcu.center to center.positive;
        connect center.negative to ground.pin;
        connect mcu.middleRight to middleRight.positive;
        connect middleRight.negative to ground.pin;
        connect mcu.bottomLeft to bottomLeft.positive;
        connect bottomLeft.negative to ground.pin;
        connect mcu.bottomRight to bottomRight.positive;
        connect bottomRight.negative to ground.pin;

        attribute railVoltage : ElectricPotentialValue;
        attribute buttonVoltage : ElectricPotentialValue;
        attribute supplyCurrent : ElectricCurrentValue;
        bind railVoltage = mcu.railVoltage;
        bind buttonVoltage = mcu.buttonVoltage;
        bind supplyCurrent = supplySource.current;
        attribute topLeftCurrent : ElectricCurrentValue;
        bind topLeftCurrent = topLeft.current;
        attribute topRightCurrent : ElectricCurrentValue;
        bind topRightCurrent = topRight.current;
        attribute middleLeftCurrent : ElectricCurrentValue;
        bind middleLeftCurrent = middleLeft.current;
        attribute centerCurrent : ElectricCurrentValue;
        bind centerCurrent = center.current;
        attribute middleRightCurrent : ElectricCurrentValue;
        bind middleRightCurrent = middleRight.current;
        attribute bottomLeftCurrent : ElectricCurrentValue;
        bind bottomLeftCurrent = bottomLeft.current;
        attribute bottomRightCurrent : ElectricCurrentValue;
        bind bottomRightCurrent = bottomRight.current;
    }

    part def Board :> Circuit {
        part redefines rollSwitch : BouncingButtonContact;
    }

    part def ScriptedBoard :> Circuit {
        part redefines mcu : ScriptedStm32Io;
        part redefines rollSwitch : PushButtonContact;
    }

    requirement <'DICE-ELEC-001'> railAndCurrent {
        doc /* With a nominal 3.3 V source and six lit pips, the modeled rail
             * shall be 2.7–3.6 V and modeled supply current shall be below 30 mA. */
    }
    requirement <'DICE-ELEC-002'> pipDrive {
        doc /* In the nominal electrical fixture, each commanded pip shall
             * draw 2–5 mA. Each uncommanded pip shall draw less than 0.01 mA. */
    }
    requirement <'DICE-ELEC-003'> buttonLevels {
        doc /* With the nominal supply, the released input shall be above 0.7 VDD
             * and the pressed input below 0.3 VDD. */
    }
}
