import SwiftUI

extension MetricCell where Detail == Text? {
    /// A caption whose detail is plain text, or none.
    init(title: LocalizedStringKey, value: String, detail: String?, chart: Content) {
        self.init(title: title, value: value, detail: detail.map { Text($0) }, chart: chart)
    }
}
