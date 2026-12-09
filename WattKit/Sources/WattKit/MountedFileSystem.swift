/// A mounted file system as `getfsstat` reports it, without asking the volume anything, so an unreachable network volume
/// cannot block the call (`DSK-2`).
struct MountedFileSystem {
    let mountPoint: String

    /// For example `/dev/disk3s1`, or `//server/share` for a network volume.
    let device: String

    /// `f_flags`: `MNT_LOCAL`, `MNT_DONTBROWSE` and the others.
    let flags: UInt32
}
