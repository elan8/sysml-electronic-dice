package DiceLibrary {
    private import ScalarValues::*;

    item def ButtonClosed;
    item def ButtonOpened;

    port def ActuationPort {
        out attribute pressed : Boolean;
    }
    port def ContactPort {
        out attribute closed : Boolean;
    }
    port def FacePort {
        out attribute face : Integer;
    }
    port def PipPort {
        out attribute litPips : Integer;
    }
    port def SupplyPort {
        out attribute voltage : ISQ::ElectricPotentialValue;
    }

    part def PushButton {
        port actuator : ~ActuationPort;
        port contact : ContactPort;
    }
    part def PipDisplay {
        port command : ~FacePort;
        port pips : PipPort;
        port supply : ~SupplyPort;
        attribute ledCount : Integer = 7;
    }
    part def PowerSupply {
        port supply : SupplyPort;
    }
    part def Regulated3v3Supply :> PowerSupply {
        attribute nominalVoltage : ISQ::ElectricPotentialValue = 3.3 [SI::V];
        bind supply.voltage = nominalVoltage;
    }
    part def STM32F407VGT6 {
        doc /* Arm Cortex-M4F. PA0 receives the active-low roll contact and
             * PD0 through PD6 drive the seven LED pips. */
        attribute resetClock : ISQ::FrequencyValue = 16000000 [SI::Hz];
    }
}
