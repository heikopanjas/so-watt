import Foundation

/// The system calls behind the memory, network, disk and temperature sensors (`DS-2`), so tests can replace them with
/// fakes.
///
/// ``LiveSystem`` forwards each call and returns its raw result; every decision lives in the code that uses it (`DM-1`).
/// I/O Registry entries are plain handles: each one returned by ``ioService(bsdName:)`` or ``ioParent(of:)`` must be
/// released with ``ioRelease(_:)``.
protocol SystemAPI {
    /// `host_statistics64` with `HOST_VM_INFO64`.
    func virtualMemoryPages() -> SystemCallResult<VirtualMemoryPages>

    /// `sysctlbyname` for an integer value.
    func sysctlInteger(_ name: String) -> SystemCallResult<Int64>

    /// `sysctl` `IFMIB_IFDATA` (`IFDATA_GENERAL`) for the interface at `index`: its name and 64-bit byte counters. The
    /// routing-socket and `getifaddrs` counters wrap at 4 GiB for apps, which a 10 Gb/s link passes every few seconds.
    func interfaceData(index: UInt16) -> SystemCallResult<InterfaceCounters>

    /// Every entry of `getifaddrs`.
    func interfaceAddresses() -> [InterfaceAddress]

    /// SystemConfiguration's hardware ports.
    func hardwarePorts() -> [HardwarePort]

    /// `getfsstat` with `MNT_NOWAIT`: every mounted file system, without asking any volume, so it never blocks.
    func mountedFileSystems() -> [MountedFileSystem]

    /// A volume's name and space. Asks the volume, so call it only for local volumes.
    func volumeCapacity(of url: URL) -> VolumeCapacity

    /// The I/O Registry entry for a BSD device name such as `disk3s1`; 0 when there is none.
    func ioService(bsdName: String) -> UInt32

    /// The entry's parent in the service plane; 0 when there is none.
    func ioParent(of entry: UInt32) -> UInt32

    func ioConforms(_ entry: UInt32, to className: String) -> Bool
    func ioProperty(_ key: String, of entry: UInt32) -> Any?
    func ioRelease(_ entry: UInt32) -> Void

    /// Opens a connection to the System Management Controller (`AppleSMC`). Close it with ``smcClose(_:)``.
    func smcOpen() -> SystemCallResult<UInt32>

    /// One SMC request: an ``SMCMessage`` in, the controller's answer of the same size out.
    func smcCall(_ connection: UInt32, _ request: [UInt8]) -> SystemCallResult<[UInt8]>

    func smcClose(_ connection: UInt32) -> Void
}
