package DiceElf {
    private import Elan8::PhysicalModeling::*;
    private import ISQ::ElectricCurrentValue;
    private import ISQ::ElectricPotentialValue;
    private import Run42Controller::*;
    private import ScalarValues::Integer;
    private import SI::*;
    private import VerificationCases::*;

    part def Firmware :> DiceLibrary::STM32F407VGT6 {
        state running {
            attribute rolls : Integer;
            attribute contactEdges : Integer;
            attribute blankMs : Integer;
            attribute lastRollMs : Integer;
            attribute topLeft : Integer;
            attribute topLeftCurrent : ElectricCurrentValue;
            attribute topRight : Integer;
            attribute topRightCurrent : ElectricCurrentValue;
            attribute middleLeft : Integer;
            attribute middleLeftCurrent : ElectricCurrentValue;
            attribute center : Integer;
            attribute centerCurrent : ElectricCurrentValue;
            attribute middleRight : Integer;
            attribute middleRightCurrent : ElectricCurrentValue;
            attribute bottomLeft : Integer;
            attribute bottomLeftCurrent : ElectricCurrentValue;
            attribute bottomRight : Integer;
            attribute bottomRightCurrent : ElectricCurrentValue;
            entry;
            then ready;
            state ready;
        }
    }

    analysis def playOnBoard :> SimulationScenario {
        subject board : DiceCircuit::Board :>> simulatedSystem;
        attribute :>> stopTime = 0.800 [s];
        attribute :>> solver {
            :>> name = "auto";
            :>> relativeTolerance = 0.0000001;
            :>> absoluteTolerance = 0.000000001;
        }
        out buttonVoltage : ElectricPotentialValue;
        @ExternalVariable about buttonVoltage { variableName = "mcu.buttonVoltage"; }
    }

    verification <'DICE-VER-007'> playSixRolls {
        @VerificationMethod { kind = VerificationMethodKind::test; }
        subject firmware : Firmware;
        objective {
            verify ElectronicDice::oneRollPerPress;
            verify ElectronicDice::displayTimeout;
            verify DiceCircuit::pipDrive;
        }
        action play { accept after 0.800 [s]; }
        then action evaluate {
            out verdict : VerdictKind = PassIf(
                firmware.running.rolls == 6 and firmware.running.contactEdges == 24
                and firmware.running.blankMs - firmware.running.lastRollMs == 250
                and firmware.running.topLeft == 0 and firmware.running.topLeftCurrent < 0.00001 [A]
                and firmware.running.topRight == 0 and firmware.running.topRightCurrent < 0.00001 [A]
                and firmware.running.middleLeft == 0 and firmware.running.middleLeftCurrent < 0.00001 [A]
                and firmware.running.center == 0 and firmware.running.centerCurrent < 0.00001 [A]
                and firmware.running.middleRight == 0 and firmware.running.middleRightCurrent < 0.00001 [A]
                and firmware.running.bottomLeft == 0 and firmware.running.bottomLeftCurrent < 0.00001 [A]
                and firmware.running.bottomRight == 0 and firmware.running.bottomRightCurrent < 0.00001 [A]);
        }
        return verdict : VerdictKind = evaluate.verdict;
    }

    @SampledController about playOnBoard, Firmware::running, playSixRolls {
        samplePeriod = 0.001 [s];
    }
    @LabWiredFirmware about playOnBoard, Firmware::running {
        imagePath = "../../../dice.elf";
        boardPath = "../../../board.yaml";
        peripheralCycles = 16;
    }
    @ControllerInput about playOnBoard, playOnBoard::buttonVoltage { unit = "V"; }
    @DigitalPinInput about playOnBoard, playOnBoard::buttonVoltage {
        pinName = "PA0";
        threshold = 1.65;
    }
    @ControllerOutput about playOnBoard, Firmware::running::rolls;
    @IntegerSymbolOutput about playOnBoard, Firmware::running::rolls { symbolName = "DICE_ROLLS"; }
    @ControllerOutput about playOnBoard, Firmware::running::contactEdges;
    @IntegerSymbolOutput about playOnBoard, Firmware::running::contactEdges { symbolName = "DICE_EDGES"; }
    @ControllerOutput about playOnBoard, Firmware::running::blankMs;
    @IntegerSymbolOutput about playOnBoard, Firmware::running::blankMs { symbolName = "DICE_BLANK_MS"; }
    @ControllerOutput about playOnBoard, Firmware::running::lastRollMs;
    @IntegerSymbolOutput about playOnBoard, Firmware::running::lastRollMs { symbolName = "DICE_LAST_ROLL_MS"; }

    @ControllerOutput about playOnBoard, Firmware::running::topLeft;
    @DigitalPinOutput about playOnBoard, Firmware::running::topLeft { pinName = "PD0"; }
    @ExternalVariable about Firmware::running::topLeft { variableName = "pd0"; }
    @PlantObservation about playOnBoard, Firmware::running::topLeftCurrent { variableName = "topLeft.current"; unit = "A"; }

    @ControllerOutput about playOnBoard, Firmware::running::topRight;
    @DigitalPinOutput about playOnBoard, Firmware::running::topRight { pinName = "PD1"; }
    @ExternalVariable about Firmware::running::topRight { variableName = "pd1"; }
    @PlantObservation about playOnBoard, Firmware::running::topRightCurrent { variableName = "topRight.current"; unit = "A"; }

    @ControllerOutput about playOnBoard, Firmware::running::middleLeft;
    @DigitalPinOutput about playOnBoard, Firmware::running::middleLeft { pinName = "PD2"; }
    @ExternalVariable about Firmware::running::middleLeft { variableName = "pd2"; }
    @PlantObservation about playOnBoard, Firmware::running::middleLeftCurrent { variableName = "middleLeft.current"; unit = "A"; }

    @ControllerOutput about playOnBoard, Firmware::running::center;
    @DigitalPinOutput about playOnBoard, Firmware::running::center { pinName = "PD3"; }
    @ExternalVariable about Firmware::running::center { variableName = "pd3"; }
    @PlantObservation about playOnBoard, Firmware::running::centerCurrent { variableName = "center.current"; unit = "A"; }

    @ControllerOutput about playOnBoard, Firmware::running::middleRight;
    @DigitalPinOutput about playOnBoard, Firmware::running::middleRight { pinName = "PD4"; }
    @ExternalVariable about Firmware::running::middleRight { variableName = "pd4"; }
    @PlantObservation about playOnBoard, Firmware::running::middleRightCurrent { variableName = "middleRight.current"; unit = "A"; }

    @ControllerOutput about playOnBoard, Firmware::running::bottomLeft;
    @DigitalPinOutput about playOnBoard, Firmware::running::bottomLeft { pinName = "PD5"; }
    @ExternalVariable about Firmware::running::bottomLeft { variableName = "pd5"; }
    @PlantObservation about playOnBoard, Firmware::running::bottomLeftCurrent { variableName = "bottomLeft.current"; unit = "A"; }

    @ControllerOutput about playOnBoard, Firmware::running::bottomRight;
    @DigitalPinOutput about playOnBoard, Firmware::running::bottomRight { pinName = "PD6"; }
    @ExternalVariable about Firmware::running::bottomRight { variableName = "pd6"; }
    @PlantObservation about playOnBoard, Firmware::running::bottomRightCurrent { variableName = "bottomRight.current"; unit = "A"; }
}
