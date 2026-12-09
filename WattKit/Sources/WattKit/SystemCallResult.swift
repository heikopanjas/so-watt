/// The raw outcome of a system call: its status (0 is success) and the value it produced, valid only on success.
struct SystemCallResult<Value: Sendable>: Sendable {
    let status: Int32
    let value: Value
}
