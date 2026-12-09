import Darwin

/// Facts about the Mac WattKit runs on.
public enum SystemInfo {
    /// The chip name, for example `Apple M3 Max`; empty if the system does not report one.
    public static func chipName() -> String {
        let key = "machdep.cpu.brand_string"
        var size = 0
        sysctlbyname(key, nil, &size, nil, 0)
        var buffer = [CChar](repeating: 0, count: size)
        sysctlbyname(key, &buffer, &size, nil, 0)
        return String(decoding: buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)
    }
}
