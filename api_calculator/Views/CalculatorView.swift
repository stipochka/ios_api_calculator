import SwiftUI

// MARK: - Main View

struct CalculatorView: View {
    @State private var calcVM = CalculatorViewModel()
    @State private var showResults = false
    @State private var showError = false

    var body: some View {
        NavigationStack {
            CalculatorForm(calcVM: calcVM)
                .navigationTitle("Calculator")
                .navigationBarTitleDisplayMode(.large)
                .navigationDestination(isPresented: $showResults) {
                    if let response = calcVM.calculationResponse {
                        ResultsViewWrapper(calcVM: calcVM, response: response)
                    }
                }
                .alert("Error", isPresented: $showError) {
                    Button("OK", role: .cancel) {}
                } message: {
                    Text(calcVM.errorMessage ?? "Unknown error")
                }
                .onChange(of: calcVM.errorMessage) { _, msg in
                    showError = msg != nil
                }
                .onChange(of: calcVM.calculationResponse) { _, r in
                    showResults = r != nil
                }
        }
    }
}

// MARK: - Results wrapper (needed for environment access)

private struct ResultsViewWrapper: View {
    let calcVM: CalculatorViewModel
    let response: CalculationResponse
    @Environment(AppViewModel.self) private var appVM

    var body: some View {
        ResultsView(response: response, apiDescriptions: appVM.apiDescriptions)
    }
}

// MARK: - Form

private struct CalculatorForm: View {
    let calcVM: CalculatorViewModel
    @Environment(AppViewModel.self) private var appVM
    @FocusState private var focusedField: String?

    var body: some View {
        Form {
            CurrencySection(currency: Binding(
                get: { calcVM.currency },
                set: { calcVM.currency = $0 }
            ))

            OptionsSection(
                disableFreeTier: Binding(
                    get: { calcVM.disableFreeTier },
                    set: { calcVM.disableFreeTier = $0 }
                ),
                disableCredit: Binding(
                    get: { calcVM.disableNewCustomerCredit },
                    set: { calcVM.disableNewCustomerCredit = $0 }
                )
            )

            APISelectionSection(
                calcVM: calcVM,
                apiTypes: appVM.apiTypes,
                apiDescriptions: appVM.apiDescriptions,
                focusedField: $focusedField
            )

            if calcVM.isDistanceMatrixSelected {
                MatrixSection(calcVM: calcVM, focusedField: $focusedField)
            }

            CalculateButtonSection(calcVM: calcVM, apiTypes: appVM.apiTypes, focusedField: $focusedField)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Reset") { calcVM.reset() }.foregroundStyle(.red)
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focusedField = nil }
            }
        }
    }
}

// MARK: - Currency Section

private struct CurrencySection: View {
    @Binding var currency: Currency

    var body: some View {
        Section {
            Picker("Currency", selection: $currency) {
                ForEach(Currency.allCases) { c in
                    Text("\(c.flag) \(c.rawValue) \(c.symbol)").tag(c)
                }
            }
            .pickerStyle(.segmented)
        } header: {
            Label("Currency", systemImage: "dollarsign.circle")
        }
    }
}

// MARK: - Options Section

private struct OptionsSection: View {
    @Binding var disableFreeTier: Bool
    @Binding var disableCredit: Bool

    var body: some View {
        Section {
            OptionToggle(
                isOn: $disableFreeTier,
                title: "Disable Free Tier",
                subtitle: "Calculate as if no free quota applies"
            )
            OptionToggle(
                isOn: $disableCredit,
                title: "Disable New Customer Credit",
                subtitle: "Skip one-time free credits for new accounts"
            )
        } header: {
            Label("Options", systemImage: "slider.horizontal.3")
        }
    }
}

// MARK: - API Selection Section

private struct APISelectionSection: View {
    let calcVM: CalculatorViewModel
    let apiTypes: [String]
    let apiDescriptions: [String: APITypeDescription]
    var focusedField: FocusState<String?>.Binding

    var body: some View {
        Section {
            ForEach(apiTypes, id: \.self) { apiType in
                APISelector(
                    apiType: apiType,
                    displayName: apiDescriptions[apiType]?.name ?? apiType,
                    description: apiDescriptions[apiType]?.description ?? "",
                    isSelected: calcVM.selectedAPIs.contains(apiType),
                    count: Binding(
                        get: { calcVM.apiCounts[apiType] ?? "" },
                        set: { calcVM.apiCounts[apiType] = $0 }
                    ),
                    onToggle: { _ in
                        calcVM.toggleAPI(apiType) { isOn in
                            if isOn { focusedField.wrappedValue = apiType }
                        }
                    },
                    focusedField: focusedField,
                    fieldID: apiType
                )
            }
        } header: {
            Label("API Types & Request Counts", systemImage: "cpu")
        } footer: {
            if calcVM.selectedAPIs.isEmpty {
                Text("Select at least one API to calculate costs").foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Matrix Section

private struct MatrixSection: View {
    let calcVM: CalculatorViewModel
    var focusedField: FocusState<String?>.Binding

    var body: some View {
        Section {
            MatrixParamRow(
                label: "Origins", icon: "location",
                value: Binding(get: { calcVM.originsCount }, set: { calcVM.originsCount = $0 }),
                focusedField: focusedField, fieldID: "origins"
            )
            MatrixParamRow(
                label: "Destinations", icon: "mappin",
                value: Binding(get: { calcVM.destinationsCount }, set: { calcVM.destinationsCount = $0 }),
                focusedField: focusedField, fieldID: "destinations"
            )
            HStack {
                Text("Total elements").foregroundStyle(.secondary)
                Spacer()
                Text(calcVM.totalMatrixElements.formatted()).bold().foregroundStyle(.blue)
            }
        } header: {
            Label("Distance Matrix Parameters", systemImage: "grid")
        } footer: {
            Text("Google charges per element (origins × destinations × requests)").font(.caption)
        }
    }
}

// MARK: - Calculate Button Section

private struct CalculateButtonSection: View {
    let calcVM: CalculatorViewModel
    let apiTypes: [String]
    var focusedField: FocusState<String?>.Binding

    var body: some View {
        Section {
            Button {
                focusedField.wrappedValue = nil
                Task { await calcVM.calculate(apiTypes: apiTypes) }
            } label: {
                HStack {
                    Spacer()
                    if calcVM.isCalculating {
                        ProgressView().tint(.white)
                    } else {
                        Label("Calculate Costs", systemImage: "chart.bar.fill")
                    }
                    Spacer()
                }
                .padding(.vertical, 4)
            }
            .disabled(calcVM.isCalculating || !calcVM.hasValidSelection)
            .listRowBackground(
                RoundedRectangle(cornerRadius: 10)
                    .fill(calcVM.hasValidSelection ? Color.blue : Color.gray.opacity(0.4))
            )
            .foregroundStyle(.white)
            .font(.headline)
        }
    }
}

// MARK: - Reusable subviews

struct OptionToggle: View {
    @Binding var isOn: Bool
    let title: String
    let subtitle: String

    var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

struct MatrixParamRow: View {
    let label: String
    let icon: String
    @Binding var value: String
    var focusedField: FocusState<String?>.Binding
    let fieldID: String

    var body: some View {
        HStack {
            Label(label, systemImage: icon)
            Spacer()
            TextField("5", text: $value)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 80)
                .focused(focusedField, equals: fieldID)
        }
    }
}

struct APISelector: View {
    let apiType: String
    let displayName: String
    let description: String
    let isSelected: Bool
    @Binding var count: String
    let onToggle: (Bool) -> Void
    var focusedField: FocusState<String?>.Binding
    let fieldID: String

    @State private var showDescription = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle(isOn: Binding(get: { isSelected }, set: { onToggle($0) })) {
                HStack(spacing: 6) {
                    Text(displayName).font(.subheadline)
                    if !description.isEmpty {
                        Button {
                            withAnimation { showDescription.toggle() }
                        } label: {
                            Image(systemName: "info.circle").font(.caption).foregroundStyle(.blue)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if isSelected {
                HStack {
                    Image(systemName: "number").font(.caption).foregroundStyle(.secondary)
                    TextField("Requests/month", text: $count)
                        .keyboardType(.numberPad)
                        .focused(focusedField, equals: fieldID)
                    Text("req/mo").font(.caption).foregroundStyle(.secondary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            if showDescription && !description.isEmpty {
                Text(description).font(.caption).foregroundStyle(.secondary).transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: isSelected)
    }
}
