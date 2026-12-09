@testable import WattKit

extension IOReportSubscription {
    /// Every channel of `groups`, for tests that are not about channel selection.
    convenience init(groups: [String]?, api: any IOReportAPI) throws {
        try self.init(groups: groups, api: api) { _, _, _ in
            return true
        }
    }
}
