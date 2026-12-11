package DiceCircuitChecks {
    private import DiceCircuit::*;
    private import SI::*;
    private import VerificationCases::*;

    verification <'DICE-VER-003'> blankReleased {
        @VerificationMethod { kind = VerificationMethodKind::test; }
        subject board : ScriptedBoard;
        objective { verify pipDrive; verify buttonLevels; }
        action observe { accept after 0.0005 [s]; }
        then action evaluate {
            out verdict : VerdictKind = PassIf(
                (board.buttonVoltage > 0.7 * board.railVoltage)
                and (board.topLeftCurrent < 0.00001 [A])
                and (board.topRightCurrent < 0.00001 [A])
                and (board.middleLeftCurrent < 0.00001 [A])
                and (board.centerCurrent < 0.00001 [A])
                and (board.middleRightCurrent < 0.00001 [A])
                and (board.bottomLeftCurrent < 0.00001 [A])
                and (board.bottomRightCurrent < 0.00001 [A]));
        }
        return verdict : VerdictKind = evaluate.verdict;
    }

    verification <'DICE-VER-004'> sixPressed {
        @VerificationMethod { kind = VerificationMethodKind::test; }
        subject board : ScriptedBoard;
        objective { verify railAndCurrent; verify pipDrive; verify buttonLevels; }
        action observe { accept after 0.005 [s]; }
        then action evaluate {
            out verdict : VerdictKind = PassIf(
                (board.railVoltage >= 2.7 [V] and board.railVoltage <= 3.6 [V])
                and (board.supplyCurrent > 0 [A] and board.supplyCurrent < 0.03 [A])
                and (board.buttonVoltage < 0.3 * board.railVoltage)
                and (board.topLeftCurrent >= 0.002 [A] and board.topLeftCurrent <= 0.005 [A])
                and (board.topRightCurrent >= 0.002 [A] and board.topRightCurrent <= 0.005 [A])
                and (board.middleLeftCurrent >= 0.002 [A] and board.middleLeftCurrent <= 0.005 [A])
                and (board.centerCurrent < 0.00001 [A])
                and (board.middleRightCurrent >= 0.002 [A] and board.middleRightCurrent <= 0.005 [A])
                and (board.bottomLeftCurrent >= 0.002 [A] and board.bottomLeftCurrent <= 0.005 [A])
                and (board.bottomRightCurrent >= 0.002 [A] and board.bottomRightCurrent <= 0.005 [A]));
        }
        return verdict : VerdictKind = evaluate.verdict;
    }

    verification <'DICE-VER-005'> oneReleased {
        @VerificationMethod { kind = VerificationMethodKind::test; }
        subject board : ScriptedBoard;
        objective { verify pipDrive; verify buttonLevels; }
        action observe { accept after 0.01 [s]; }
        then action evaluate {
            out verdict : VerdictKind = PassIf(
                (board.buttonVoltage > 0.7 * board.railVoltage)
                and (board.topLeftCurrent < 0.00001 [A])
                and (board.topRightCurrent < 0.00001 [A])
                and (board.middleLeftCurrent < 0.00001 [A])
                and (board.centerCurrent >= 0.002 [A] and board.centerCurrent <= 0.005 [A])
                and (board.middleRightCurrent < 0.00001 [A])
                and (board.bottomLeftCurrent < 0.00001 [A])
                and (board.bottomRightCurrent < 0.00001 [A]));
        }
        return verdict : VerdictKind = evaluate.verdict;
    }
}
