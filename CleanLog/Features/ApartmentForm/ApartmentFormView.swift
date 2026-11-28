import SwiftUI

private enum FormLayout {
    static let rowMinHeight: CGFloat = 44
    static let stackedRowSpacing: CGFloat = 4
}

private struct FormRowStyle: LabeledContentStyle {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func makeBody(configuration: Configuration) -> some View {
        rowLayout {
            configuration.label
            configuration.content
        }
        .frame(minHeight: FormLayout.rowMinHeight)
    }

    private var rowLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: FormLayout.stackedRowSpacing))
            : AnyLayout(HStackLayout())
    }
}

private struct NameField: View {
    @Bindable var viewModel: ApartmentFormViewModel
    let isFocused: FocusState<Bool>.Binding

    var body: some View {
        LabeledContent {
            TextField(text: $viewModel.name, prompt: Text(.apartmentsFormPlaceholderName)) {
                Text(.apartmentsFormFieldName)
            }
            .multilineTextAlignment(.trailing)
            .autocorrectionDisabled()
            .focused(isFocused)
        } label: {
            Text(.apartmentsFormFieldName)
        }
        if let nameError = viewModel.nameError {
            Text(nameError)
                .font(.footnote)
                .foregroundStyle(Color.warning)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct PriceField: View {
    @Binding var priceText: String

    var body: some View {
        LabeledContent {
            HStack {
                TextField(text: $priceText) {
                    Text(.apartmentsFormFieldPrice)
                }
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                Text(verbatim: MoneyFormat.currencySymbol)
                    .foregroundStyle(Color.inkSecondary)
            }
        } label: {
            Text(.apartmentsFormFieldPrice)
        }
    }
}

private struct AccessCodeField: View {
    @Binding var accessCode: String

    var body: some View {
        LabeledContent {
            TextField(text: $accessCode, prompt: Text(.apartmentsFormPlaceholderOptional)) {
                Text(.apartmentsFormFieldAccessCode)
            }
            .multilineTextAlignment(.trailing)
            .autocorrectionDisabled()
        } label: {
            Text(.apartmentsFormFieldAccessCode)
        }
    }
}

private struct FormCard: View {
    @Bindable var viewModel: ApartmentFormViewModel
    let isNameFocused: FocusState<Bool>.Binding

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                NameField(viewModel: viewModel, isFocused: isNameFocused)
                Divider().overlay(Color.hairline)
                PriceField(priceText: $viewModel.priceText)
                Divider().overlay(Color.hairline)
                AccessCodeField(accessCode: $viewModel.accessCode)
            }
            .labeledContentStyle(FormRowStyle())
            Divider().overlay(Color.hairline)
            Toggle(isOn: $viewModel.isReportedSeparately) {
                Text(.apartmentsFormFieldSeparate)
            }
            .tint(Color.accent)
            .frame(minHeight: FormLayout.rowMinHeight)
        }
        .foregroundStyle(Color.ink)
        .cardSurface()
    }
}

struct ApartmentFormView: View {
    private enum Layout {
        static let margin: CGFloat = 20
        static let maxCardWidth: CGFloat = 480
        static let initialHeight: CGFloat = 340
    }

    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: ApartmentFormViewModel
    @State private var sheetHeight = Layout.initialHeight
    @FocusState private var isNameFocused: Bool

    init(viewModel: ApartmentFormViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                FormCard(viewModel: viewModel, isNameFocused: $isNameFocused)
                    .frame(maxWidth: Layout.maxCardWidth)
                    .padding(Layout.margin)
                    .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            .screenBackground([])
            .onScrollGeometryChange(for: CGFloat.self, of: fittedHeight) { _, height in
                sheetHeight = height
            }
            .navigationTitle(Text(verbatim: viewModel.title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(action: close) {
                        Label {
                            Text(.commonActionCancel)
                        } icon: {
                            Image(systemName: "xmark")
                        }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(action: requestSave) {
                        Label {
                            Text(.commonActionSave)
                        } icon: {
                            Image(systemName: "checkmark")
                        }
                    }
                    .disabled(!viewModel.canSave)
                }
            }
        }
        .presentationDetents([.height(sheetHeight)])
        .alert(viewModel.errorMessage ?? "", isPresented: $viewModel.isShowingError) {}
        .task(focusName)
    }

    private func fittedHeight(_ geometry: ScrollGeometry) -> CGFloat {
        geometry.contentSize.height + geometry.contentInsets.top
    }

    private func focusName() async {
        isNameFocused = viewModel.isAdding
    }

    private func close() {
        dismiss()
    }

    private func requestSave() {
        Task { await save() }
    }

    private func save() async {
        if await viewModel.save() {
            close()
        }
    }
}

#if DEBUG
    #Preview("New") {
        ApartmentFormView(
            viewModel: ApartmentFormViewModel(repository: FakeApartmentRepository(), editing: nil)
        )
    }

    #Preview("Edit") {
        ApartmentFormView(
            viewModel: ApartmentFormViewModel(
                repository: FakeApartmentRepository(ApartmentsPreviewData.template),
                editing: ApartmentsPreviewData.template.last
            )
        )
    }
#endif
