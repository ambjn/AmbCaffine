import SwiftUI

struct DurationEditor: View {
    @Binding var input: String
    let start: () -> Void
    @FocusState private var editing: Bool
    private var minutes: Int? { Session.customMinutes(input) }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                HStack(spacing: 0) {
                    stepButton(-1)
                    Divider().frame(height: 16)
                    HStack(spacing: 4) {
                        TextField("45", text: $input)
                            .textFieldStyle(.plain)
                            .multilineTextAlignment(.trailing)
                            .monospacedDigit()
                            .frame(width: 44)
                            .focused($editing)
                            .accessibilityLabel("Duration in minutes")
                            .onSubmit { if minutes != nil { start() } }
                        Text("min").foregroundStyle(.secondary).frame(width: 44, alignment: .leading)
                    }.frame(maxWidth: .infinity)
                    Divider().frame(height: 16)
                    stepButton(1)
                }
                .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
                .overlay {
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(minutes == nil ? Color.red : editing ? Color.teal : Color.primary.opacity(0.08),
                                      lineWidth: editing ? 1.5 : 1)
                        .allowsHitTesting(false)
                }
                Button(action: start) {
                    Text("Start").fontWeight(.semibold)
                        .frame(width: 82, height: 34).contentShape(Rectangle())
                }
                .buttonStyle(RowStyle(preset: true, selected: true))
                .disabled(minutes == nil).opacity(minutes == nil ? 0.45 : 1)
            }
            if minutes == nil {
                Text("Enter 1 to 1,440 whole minutes.").font(.callout).foregroundStyle(.secondary)
            }
        }
        .padding(.bottom, 5)
    }

    private func stepButton(_ delta: Int) -> some View {
        Button {
            input = String((minutes ?? 0) + delta)
        } label: {
            Image(systemName: delta > 0 ? "plus" : "minus")
                .font(.system(size: 12, weight: .semibold))
                .frame(width: 36, height: 34).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .buttonRepeatBehavior(.enabled)
        .disabled(delta < 0 ? (minutes ?? 0) <= 1 : (minutes ?? 1440) >= 1440)
        .accessibilityLabel(delta > 0 ? "Add a minute" : "Subtract a minute")
    }
}

struct DisclosureArrow: View {
    let expanded: Bool
    var body: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 10, weight: .bold)).foregroundStyle(.secondary)
            .rotationEffect(.degrees(expanded ? 90 : 0))
            .frame(width: 12, height: 12)
            .accessibilityHidden(true)
    }
}
