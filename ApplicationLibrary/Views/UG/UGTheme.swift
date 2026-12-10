#if os(iOS)
    import SwiftUI

    /// UG Box theme — black background, red #ff2d55 accent (same style as UG Sign).
    public enum UGTheme {
        /// #000000
        public static let background = Color(red: 0.0, green: 0.0, blue: 0.0)
        /// #141414
        public static let card = Color(red: 0.078, green: 0.078, blue: 0.078)
        /// #232323
        public static let border = Color(red: 0.137, green: 0.137, blue: 0.137)
        /// #ff2d55
        public static let accent = Color(red: 1.0, green: 0.176, blue: 0.333)
        /// #ffffff
        public static let text = Color.white
        /// #888888
        public static let muted = Color(red: 0.533, green: 0.533, blue: 0.533)
    }

    public extension View {
        /// Dark card with a subtle border.
        func ugCard() -> some View {
            background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(UGTheme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(UGTheme.border, lineWidth: 1)
            )
        }

        /// Card with a red border for the active / selected item.
        func ugActiveCard() -> some View {
            background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(UGTheme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(UGTheme.accent, lineWidth: 1.5)
            )
        }
    }
#endif
