/// One step of a calibration run, published by ``CalibrationCoordinator/progress``.
public enum CalibrationProgress: Sendable, Equatable {
    /// `processor` is under full load; this takes ``WattKitEnvironment/calibrationDuration``.
    case measuring(Processor)

    /// `processor` was measured and its new entry stored.
    case measured(Processor, ProcessorCalibration)

    /// `processor` could not be measured. After a first calibration its power has no % scale (`WK-14`); after
    /// Calibrate again its earlier entry is kept (`UI-15a`).
    case failed(Processor)

    /// The run is over.
    case finished
}
