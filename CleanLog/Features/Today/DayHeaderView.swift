import SwiftUI

private struct ShowTodayButton: View {
    private enum Layout {
        static let target: CGFloat = 44
        static let padding = EdgeInsets(
            top: 10,
            leading: 16,
            bottom: 10,
            trailing: 16
        )
    }

    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(.todayHeaderShowToday)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.ink)
                .padding(Layout.padding)
                .frame(minHeight: Layout.target)
                .glassSurface(.capsule)
        }
        .buttonStyle(.plain)
    }
}

struct DayHeaderView: View {
    private enum Layout {
        static let titleSpacing: CGFloat = 2
        static let stepSpacing: CGFloat = 0
    }

    let header: DayHeader
    let onStep: (Int) -> Void
    let onShowToday: () -> Void
    let onShowCalendar: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Layout.titleSpacing) {
            rowLayout {
                HStack(spacing: Layout.stepSpacing) {
                    StepButton(
                        systemImage: "chevron.left",
                        label: .todayHeaderPrevious,
                        action: stepBack
                    )
                    Text(verbatim: header.subtitle)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Color.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    StepButton(
                        systemImage: "chevron.right",
                        label: .todayHeaderNext,
                        action: stepForward
                    )
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if !header.isToday {
                    ShowTodayButton(action: onShowToday)
                }
            }
            rowLayout {
                Text(verbatim: header.title)
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(Color.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                GlassIconButton(
                    systemImage: "calendar",
                    label: .todayHeaderCalendar,
                    action: onShowCalendar
                )
            }
        }
    }

    private var rowLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Layout.titleSpacing))
            : AnyLayout(HStackLayout())
    }

    private func stepBack() {
        onStep(-1)
    }

    private func stepForward() {
        onStep(1)
    }
}

#if DEBUG
    #Preview {
        VStack(spacing: 32) {
            DayHeaderView(
                header: DayHeader(
                    day: TodayPreviewData.today,
                    kind: .today,
                    calendar: .current,
                    locale: .current
                ),
                onStep: { _ in },
                onShowToday: {},
                onShowCalendar: {}
            )
            DayHeaderView(
                header: DayHeader(
                    day: TodayPreviewData.today.adding(days: -1, calendar: .current),
                    kind: .past,
                    calendar: .current,
                    locale: .current
                ),
                onStep: { _ in },
                onShowToday: {},
                onShowCalendar: {}
            )
        }
        .padding()
        .background(Color.background)
    }
#endif
