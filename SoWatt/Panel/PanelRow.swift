/// One interface or disk row: its id (BSD name) and the name it shows.
struct PanelRow: Equatable, Identifiable {
    let id: String
    let name: String
}
