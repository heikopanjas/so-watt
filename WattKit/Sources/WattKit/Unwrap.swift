/// Returns `value`, or throws `error` when it is `nil`.
///
/// Turns failable system calls into throwing ones without a branch at the call site, so thin adapters stay fully covered.
func unwrap<Value>(_ value: Value?, or error: any Error) throws -> Value {
    guard let value else {
        throw error
    }

    return value
}
