

import SwiftUI
import Foundation

struct ContentView: View {
    @State private var viewModel = CalculatorViewModel()
    @State private var showMenu = false
    @State private var showHistory = false
    @State private var showSettings = false
    @State private var showLanguage = false
    @State private var showPrivacy = false
    @State private var showTools = false
    
    
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 4)

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                let width = geometry.size.width
                let height = geometry.size.height
                let horizontalPadding = max(16, width * 0.04)
                let spacing = max(10, width * 0.032)
                let buttonSize = (width - (horizontalPadding * 2) - (spacing * 3)) / 4
                let displayFontSize = min(92, width * 0.22)
                let historyFontSize = min(28, width * 0.07)

                ZStack(alignment: .top) {
                    VStack(spacing: 0) {
                        //  TOP BAR
                        HStack {

                            // TOOLS BUTTON

                            Button {

                                showTools = true

                            } label: {

                                Image(systemName: "square.grid.2x2.fill")
                                    .font(.system(size: 40, weight: .semibold))
                                    .foregroundStyle(Color.calculatorOperator)
                            }
                            .buttonStyle(.plain)

                            Spacer()

                            // MENU BUTTON

                            Button {

                                withAnimation(.easeInOut(duration: 0.2)) {

                                    showMenu.toggle()
                                }

                            } label: {

                                Image(systemName: "ellipsis")
                                    .rotationEffect(.degrees(90))
                                    .font(.system(size: 40, weight: .semibold))
                                    .foregroundStyle(Color.calculatorOperator)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.top, geometry.safeAreaInsets.top)
                        .padding(.horizontal, horizontalPadding)
                        
                        Spacer(minLength: max(12, height * 0.08))

                        // DISPLAY
                        VStack(alignment: .trailing, spacing: 6) {
                            Text(viewModel.historyText)
                                .font(.system(size: historyFontSize))
                                .foregroundStyle(.white.opacity(0.4))

                            Text(viewModel.displayText)
                                .font(.system(size: displayFontSize, weight: .bold))
                                .foregroundStyle(.white)
                        }
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.horizontal, horizontalPadding)
                        .padding(.bottom, 12)

                        // BUTTON GRID
                        LazyVGrid(columns: columns, spacing: spacing) {
                            ForEach(CalculatorButton.layout) { button in
                                CalculatorButtonView(
                                    button: button,
                                    size: buttonSize,
                                    isSelected: viewModel.activeOperator == button.operation
                                ) {
                                    viewModel.tap(button)
                                }
                            }
                        }
                        .padding(.horizontal, horizontalPadding)
                        .padding(.bottom, geometry.safeAreaInsets.bottom + 6)
                    }
                    .frame(width: width, height: height)
                    .background(Color.calculatorBackground.ignoresSafeArea())

                    // BACKDROP
                    if showMenu {
                        Color.black.opacity(0.35)
                            .ignoresSafeArea()
                            .onTapGesture {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    showMenu = false
                                }
                            }
                    }

                    //  MENU
                    if showMenu {
                        EllipsisMenuView(
                            onHistory: {
                                showMenu = false
                                showHistory = true
                            },
                            onSetting: {
                                showMenu = false
                                showSettings = true
                            },
                            onScientific: { }
                        )
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                        .padding(.top, geometry.safeAreaInsets.top + 45)
                        .padding(.trailing, horizontalPadding)
                        .transition(
                            .scale(scale: 0.92, anchor: .topTrailing)
                                .combined(with: .opacity)
                        )
                    }

                }
                .animation(.easeInOut(duration: 0.2), value: showMenu)
            }
            .hideNavigationBarIfAvailable()
            .navigationDestination(isPresented: $showHistory) {
                HistoryView(history: $viewModel.history)
                    .hideNavigationBarIfAvailable()
            }
            .navigationDestination(isPresented: $showSettings) {
                SettingsView(showLanguage: $showLanguage, showPrivacy: $showPrivacy)
                    .hideNavigationBarIfAvailable()
            }
            .navigationDestination(isPresented: $showTools) {

                ToolsView()
                    .hideNavigationBarIfAvailable()
            }
        }
    }
}


struct CalculatorButtonView: View {
    let button: CalculatorButton
    let size: CGFloat
    let isSelected: Bool
    let action: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().fill(backgroundColor)

                if button.title == "⌫" {
                    Image(systemName: "delete.left")
                        .font(.system(size: size * 0.38))
                        .foregroundStyle(foregroundColor)
                } else {
                    Text(button.title)
                        .font(.system(size: fontSize))
                        .foregroundStyle(foregroundColor)
                }
            }
            .frame(width: size, height: size)
            .scaleEffect(isPressed ? 0.94 : 1)
            .opacity(isPressed ? 0.7 : 1)
            .animation(.easeInOut(duration: 0.08), value: isPressed)
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
    }

    private var fontSize: CGFloat {
        button.title == "+/−" ? size * 0.34 : size * 0.42
    }

    private var backgroundColor: Color {
        switch button.kind {
        case .operation: return .calculatorOperator
        default: return Color.white.opacity(0.9)
        }
    }

    private var foregroundColor: Color {
        switch button.kind {
        case .operation: return .white
        default: return .calculatorOperator
        }
    }

}


struct CalculatorViewModel {
    private(set) var displayText = "0"
    private(set) var historyText = ""
    private(set) var activeOperator: CalculatorOperation?
    var history: [HistoryItem] = []

    private var storedValue: Double?
    private var pendingOperation: CalculatorOperation?
    private var isEnteringNumber = false
    private var shouldResetDisplay = false

    mutating func tap(_ button: CalculatorButton) {
        switch button.kind {
        case .number: inputDigit(button.title)
        case .decimal: inputDecimal()
        case .utility: inputUtility(button.title)
        case .operation(let op): inputOperation(op)
        }
    }

    private mutating func inputDigit(_ digit: String) {
        if shouldResetDisplay || displayText == "0" {
            displayText = digit
            shouldResetDisplay = false
        } else {
            displayText += digit
        }
        isEnteringNumber = true
    }

    private mutating func inputDecimal() {
        if shouldResetDisplay {
            displayText = "0."
            shouldResetDisplay = false
        } else if !displayText.contains(".") {
            displayText += "."
        }
        isEnteringNumber = true
    }

    private mutating func inputUtility(_ utility: String) {
        switch utility {
        case "AC": clear()
        case "+/−": toggleSign()
        case "%": displayText = format(numericDisplayValue / 100)
        case "⌫":
            displayText = String(displayText.dropLast())
            if displayText.isEmpty { displayText = "0" }
        default: break
        }
    }

    private mutating func inputOperation(_ operation: CalculatorOperation) {
        let current = numericDisplayValue

        if let pending = pendingOperation, isEnteringNumber {
            let leftValue = storedValue ?? current
            let expression = "\(format(leftValue)) \(symbol(for: pending)) \(format(current))"
            let result = calculate(leftValue, current, pending)
            let resultText = format(result)

            historyText = "\(expression) ="
            displayText = resultText
            storedValue = result

            if operation == .equals {
                history.insert(
                    HistoryItem(
                        expression: expression,
                        result: resultText,
                        date: Date()
                    ),
                    at: 0
                )
            }
        } else {
            storedValue = current
        }

        isEnteringNumber = false
        shouldResetDisplay = true

        if operation == .equals {
            pendingOperation = nil
            activeOperator = nil
            storedValue = nil
        } else {
            pendingOperation = operation
            activeOperator = operation
            historyText = "\(displayText) \(symbol(for: operation))"
        }
    }

    private mutating func clear() {
        displayText = "0"
        historyText = ""
        storedValue = nil
        pendingOperation = nil
        activeOperator = nil
    }

    private mutating func toggleSign() {
        if displayText != "0" {
            displayText = displayText.hasPrefix("-")
                ? String(displayText.dropFirst())
                : "-" + displayText
        }
    }

    private func calculate(_ l: Double, _ r: Double, _ op: CalculatorOperation) -> Double {
        switch op {
        case .add: return l + r
        case .subtract: return l - r
        case .multiply: return l * r
        case .divide: return r == 0 ? .nan : l / r
        case .equals: return r
        }
    }

    private func symbol(for op: CalculatorOperation) -> String {
        switch op {
        case .add: return "+"
        case .subtract: return "−"
        case .multiply: return "×"
        case .divide: return "÷"
        case .equals: return "="
        }
    }

    private var numericDisplayValue: Double {
        Double(displayText) ?? 0
    }

    private func format(_ value: Double) -> String {
        if value.rounded() == value { return String(Int(value)) }
        return String(value)
    }
}


struct CalculatorButton: Identifiable, Equatable {
    let id: String
    let title: String
    let kind: Kind

    enum Kind: Equatable {
        case number
        case decimal
        case utility
        case operation(CalculatorOperation)
    }

    var operation: CalculatorOperation? {
        if case .operation(let op) = kind { return op }
        return nil
    }

    static let layout: [CalculatorButton] = [
        .init("⌫", kind: .utility),
        .init("AC", kind: .utility),
        .init("%", kind: .utility),
        .init("÷", kind: .operation(.divide)),

        .init("7", kind: .number),
        .init("8", kind: .number),
        .init("9", kind: .number),
        .init("×", kind: .operation(.multiply)),

        .init("4", kind: .number),
        .init("5", kind: .number),
        .init("6", kind: .number),
        .init("−", kind: .operation(.subtract)),

        .init("1", kind: .number),
        .init("2", kind: .number),
        .init("3", kind: .number),
        .init("+", kind: .operation(.add)),

        .init("+/−", kind: .utility),
        .init("0", kind: .number),
        .init(".", kind: .decimal),
        .init("=", kind: .operation(.equals))
    ]

    init(_ title: String, kind: Kind) {
        self.id = title
        self.title = title
        self.kind = kind
    }
}


enum CalculatorOperation: Equatable {
    case add, subtract, multiply, divide, equals
}


private extension Color {
    static let calculatorBackground = Color.black
    static let calculatorNumber = Color(red: 51 / 255, green: 51 / 255, blue: 51 / 255)
    static let calculatorUtility = Color(red: 165 / 255, green: 165 / 255, blue: 165 / 255)
    static let calculatorOperator = Color(red: 255 / 255, green: 149 / 255, blue: 0 / 255)
}


private extension View {
    @ViewBuilder
    func hideNavigationBarIfAvailable() -> some View {
        #if os(iOS)
        self.toolbar(.hidden, for: .navigationBar)
        #else
        self
        #endif
    }
}


// MARK: - Ellipsis Menu View
struct EllipsisMenuView: View {
    let onHistory: () -> Void
    let onSetting: () -> Void
    let onScientific: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            menuRow(icon: "clock.arrow.circlepath", title: "History", action: onHistory)
            divider()
            menuRow(icon: "gearshape.fill", title: "Setting", action: onSetting)
            divider()
            menuRow(icon: "function", title: "Scientific", action: onScientific)
            divider()
        }
        .frame(width: 230, height: 170)

        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(red: 50/255, green: 50/255, blue: 52/255))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(.white.opacity(0.12), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.45), radius: 16, x: 0, y: 6)
    }

    private func menuRow(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.calculatorOperator)

                Text(title)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(.white)

                Spacer()
            }
            .padding(.horizontal, 16)
            .frame(height: 50)
        }
        .buttonStyle(.plain)
    }

    private func divider() -> some View {
        Rectangle()
            .fill(.white.opacity(0.08))
            .frame(height: 0.5)
            .padding(.leading, 44)
    }
}


struct HistoryView: View {
    @Binding var history: [HistoryItem]
    @Environment(\.dismiss) private var dismiss

    @State private var showDeletePopup = false

    var body: some View {
        GeometryReader { geometry in

            ZStack {

                VStack(spacing: 0) {
                    HStack {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundStyle(Color.calculatorOperator)
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Text("History")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundStyle(.white)

                        Spacer()

                    
                        Button {
                            withAnimation(.easeInOut(duration: 0.25)) {
                                showDeletePopup = true
                            }
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundStyle(Color.calculatorOperator)
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.top, max(geometry.safeAreaInsets.top + 1, 1))
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)

                    if history.isEmpty {
                        Spacer()

                        Text("No History")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(.white.opacity(0.45))

                        Spacer()
                    } else {
                        ScrollView(showsIndicators: false) {
                            LazyVStack(spacing: 16) {
                                ForEach(history) { item in
                                    HistoryCardView(item: item)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.bottom, max(geometry.safeAreaInsets.bottom + 18, 28))
                        }
                    }
                }
                .frame(width: geometry.size.width, height: geometry.size.height)
                .background(Color.calculatorBackground.ignoresSafeArea())

                // BACKGROUND DIM
                if showDeletePopup {
                    Color.black.opacity(0.5)
                        .ignoresSafeArea()
                        .onTapGesture {
                            withAnimation {
                                showDeletePopup = false
                            }
                        }
                }

                // POPUP
                if showDeletePopup {
                    DeleteConfirmationView(
                        onCancel: {
                            withAnimation {
                                showDeletePopup = false
                            }
                        },
                        onDelete: {
                            withAnimation {
                                history.removeAll()
                                showDeletePopup = false
                            }
                        }
                    )
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .animation(.easeInOut(duration: 0.25), value: showDeletePopup)
        }
    }
}


struct HistoryCardView: View {
    let item: HistoryItem

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(item.expression)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.calculatorOperator)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Spacer(minLength: 12)

                Text(dayLabel)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white.opacity(0.45))
            }

            Text(item.result)
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(red: 44 / 255, green: 44 / 255, blue: 46 / 255))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(.white.opacity(0.06), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.18), radius: 12, x: 0, y: 6)
    }

    private var dayLabel: String {
        Calendar.current.isDateInToday(item.date)
            ? "Today"
            : item.date.formatted(date: .abbreviated, time: .omitted)
    }
}

struct HistoryItem: Identifiable, Equatable {
    let id = UUID()
    let expression: String
    let result: String
    let date: Date
}


struct DeleteConfirmationView: View {
    let onCancel: () -> Void
    let onDelete: () -> Void

    var body: some View {
        VStack(spacing: 20) {

            // delete ICON
            Image(systemName: "trash.fill")
                .font(.system(size: 38))
                .foregroundStyle(Color.calculatorOperator)
                .padding()
                .background(
                    Circle()
                        .fill(Color.calculatorOperator.opacity(0.2))
                )

            // TITLE
            Text("Delete?")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(.white)

            // MESSAGE
            Text("Are you sure you want to delete all history?")
                .font(.system(size: 16))
                .foregroundStyle(.white.opacity(0.7))
                .multilineTextAlignment(.center)

            // BUTTONS
            HStack(spacing: 12) {

                // DENY
                Button(action: onCancel) {
                    Text("Deny")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(Color.gray.opacity(0.3))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                // DELETE
                Button(action: onDelete) {
                    Text("Delete")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(Color.calculatorOperator)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }
        }
        .padding(24)
        .frame(maxWidth: 320)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color(red: 45/255, green: 45/255, blue: 47/255))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(.white.opacity(0.08), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.4), radius: 20, x: 0, y: 10)
    }
}


// MARK: - SettingsView
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var showLanguage: Bool
    @Binding var showPrivacy: Bool
    @State private var showRatePopup = false

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                VStack(spacing: 0) {
                    
                    HStack {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                        }

                        Spacer()

                        Text("Setting")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(.white)

                        Spacer()

                        Color.clear.frame(width: 44, height: 44)
                    }
                    .padding(.top, geometry.safeAreaInsets.top)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 20)

                   
                    VStack(spacing: 14) {
                        Button {
                            showLanguage = true
                        } label: {
                            settingsRow(icon: "globe", title: "Select Language")
                        }
                        settingsRow(icon: "square.and.arrow.up", title: "Share")

                        //Privacy Policy row
                        Button {
                            showPrivacy = true
                        } label: {
                            settingsRow(icon: "checkmark.shield", title: "Privacy Policy")
                        }

                        // Rate Us row
                        Button {
                            showRatePopup = true
                        } label: {
                            settingsRow(icon: "hand.thumbsup.fill", title: "Rate us")
                        }

                        settingsRow(icon: "square.grid.2x2", title: "More Apps (AD)")
                    }
                    .padding(.horizontal, 16)

                    Spacer()
                }
                .frame(width: geometry.size.width, height: geometry.size.height, alignment: .top)
                .background(Color.black.ignoresSafeArea())

                // Overlay Rate Us Popup
                RateUsPopupView(isVisible: $showRatePopup)
            }
            .navigationDestination(isPresented: $showLanguage) {
                LanguageView()
                    .hideNavigationBarIfAvailable()
            }
            .navigationDestination(isPresented: $showPrivacy) {
                PrivacyPolicyView()
                    .hideNavigationBarIfAvailable()
            }
        }
    }

    // ROW COMPONENT
    private func settingsRow(icon: String, title: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Color.calculatorOperator)

            Text(title)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.white)

            Spacer()
        }
        .padding(.horizontal, 16)
        .frame(height: 64)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(red: 44/255, green: 44/255, blue: 46/255))
        )
        .shadow(color: .black.opacity(0.25), radius: 10, x: 0, y: 6)
    }
}


// MARK: - Language Screen
struct LanguageView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selectedLanguage: String = "English"

    private let languages: [(String, String)] = [
        ("🇺🇸", "English"),
        ("🇻🇳", "Tiếng Việt"),
        ("🇹🇭", "ไทย"),
        ("🇹🇷", "Türkçe"),
        ("🇸🇦", "العربية"),
        ("🇩🇪", "Deutsch"),
        ("🇵🇹", "Português"),
        ("🇫🇷", "Français"),
        ("🇪🇸", "Español"),
        ("🇳🇱", "Nederlands")
    ]

    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 0) {
                //  HEADER
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                    }

                    Spacer()

                    Text("Select Language")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white)

                    Spacer()

                    Color.clear.frame(width: 44, height: 44)
                }
                .padding(.top, geometry.safeAreaInsets.top)
                .padding(.horizontal, 16)
                .padding(.bottom, 20)

                // LANGUAGE LIST
                ScrollView {
                    VStack(spacing: 14) {
                        ForEach(languages, id: \.1) { flag, name in
                            HStack(spacing: 14) {
                                Text(flag)
                                    .font(.system(size: 24))

                                Text(name)
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundStyle(.white)

                                Spacer()

                                if selectedLanguage == name {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundStyle(Color.calculatorOperator)
                                }
                            }
                            .padding(.horizontal, 16)
                            .frame(height: 64)
                            .background(
                                RoundedRectangle(cornerRadius: 20)
                                    .fill(Color(red: 44/255, green: 44/255, blue: 46/255))
                            )
                            .shadow(color: .black.opacity(0.25), radius: 10, x: 0, y: 6)
                            .onTapGesture {
                                withAnimation {
                                    selectedLanguage = name
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }

                Spacer()
            }
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .top)
            .background(Color.black.ignoresSafeArea())
        }
    }
}


// MARK: - Privacy Policy Screen
struct PrivacyPolicyView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        GeometryReader { geometry in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    
                    //  HEADER
                    HStack {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                        }
                        
                        Spacer()
                        
                        Text("Privacy Policy")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(.white)
                        
                        Spacer()
                        
                        Color.clear.frame(width: 44, height: 44)
                    }
                    .padding(.top, geometry.safeAreaInsets.top)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                    
                    // CONTENT (no card, just text)
                    Text("May 03, 2026")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.white.opacity(0.7))
                    
                    Text("Privacy Policy\n\nLast Updated: May 2026")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                    
                    Text("""

Privacy Policy for Mobile Applications

Non-Personal Data
We may collect non-personal data such as your device model, operating system version, country code, and similar technical details.

Disclaimers
a. TS Gaming Studio is not responsible for any personal information you choose to disclose.
b. We are not responsible for data loss or exposure caused by hacker attacks, viruses, or government actions.

Personal Data
TS Gaming Studio does not collect or store personal data.

Third-Party Terms
Your use of apps may be subject to third-party terms.

Contact Us
zkofficiaal@gmail.com
Muhammad Zahid Khan
""")
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(0.9))
                    .multilineTextAlignment(.leading)
                    .padding(.horizontal, 16)
                    
                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 16)
            }
            .background(Color.black.ignoresSafeArea())
        }
    }
}


// MARK: - Rate Us Popup
struct RateUsPopupView: View {
    @Binding var isVisible: Bool
    @State private var rating: Int = 0   // current rating

    var body: some View {
        if isVisible {
            ZStack {
                // Dimmed background
                Color.black.opacity(0.5)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation { isVisible = false }
                    }

                // Popup
                VStack(spacing: 20) {
                    // Icon
                    Image(systemName: "hand.thumbsup.fill")
                        .font(.system(size: 38))
                        .foregroundStyle(Color.calculatorOperator)
                        .padding()
                        .background(
                            Circle()
                                .fill(Color.calculatorOperator.opacity(0.2))
                        )

                    // Title
                    Text("Rate us")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(.white)

                    //  Stars Row (Interactive)
                    HStack(spacing: 8) {
                        ForEach(1...5, id: \.self) { index in
                            Image(systemName: index <= rating ? "star.fill" : "star")
                                .font(.system(size: 28))
                                .foregroundStyle(Color.calculatorOperator)
                                .onTapGesture {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                                        rating = index
                                    }
                                }
                        }
                    }

                    // Message
                    Text("How was your experience with us?")
                        .font(.system(size: 16))
                        .foregroundStyle(.white.opacity(0.7))
                        .multilineTextAlignment(.center)

                    // Buttons
                    HStack(spacing: 12) {
                        Button {
                            withAnimation { isVisible = false }
                        } label: {
                            Text("Cancel")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 50)
                                .background(Color.gray.opacity(0.3))
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }

                        Button {
                            // Later: connect to App Store link
                            withAnimation { isVisible = false }
                        } label: {
                            Text("Rate Us")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 50)
                                .background(Color.calculatorOperator)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                    }
                }
                .padding(24)
                .frame(maxWidth: 320)
                .background(
                    RoundedRectangle(cornerRadius: 24)
                        .fill(Color(red: 45/255, green: 45/255, blue: 47/255))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(.white.opacity(0.08), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.4), radius: 20, x: 0, y: 10)
                .transition(.scale.combined(with: .opacity))
            }
            .animation(.easeInOut(duration: 0.25), value: isVisible)
        }
    }
}


//  ToolsView.swift
// MARK: - MODEL

struct ToolItem: Identifiable {
    let id = UUID()
    let title: String
    let icon: String
}

// MARK: - VIEW
struct ToolsView: View {
    @Environment(\.dismiss) private var dismiss
    private let columns = [
        GridItem(.flexible(), spacing: 22),
        GridItem(.flexible(), spacing: 22)
    ]

    private let tools: [ToolItem] = [

        ToolItem(
            title: "Length\nCalculator",
            icon: "arrow.up.and.down"
        ),

        ToolItem(
            title: "Time\nCalculator",
            icon: "clock"
        ),

        ToolItem(
            title: "Temperature\nCalculator",
            icon: "thermometer"
        ),

        ToolItem(
            title: "Mass\nCalculator",
            icon: "scalemass"
        ),

        ToolItem(
            title: "Area\nCalculator",
            icon: "arrow.up.left.and.arrow.down.right"
        ),

        ToolItem(
            title: "Speed\nCalculator",
            icon: "gauge.medium"
        )
    ]

    var body: some View {
        ZStack {
            Color.black
                .ignoresSafeArea()
            VStack(alignment: .leading, spacing: 0) {

                // MARK: - TOP BAR
                HStack(spacing: 18) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 28, weight: .semibold))
                            .foregroundStyle(.white)
                    }

                    Text("Tools")
                        .font(
                            .system(
                                size: 28,
                                weight: .bold
                            )
                        )
                        .foregroundStyle(.white)

                    Spacer()
                }
                .padding(.horizontal, 24)
                .padding(.top, 18)

                // MARK: - GRID
                ScrollView(showsIndicators: false) {
                    LazyVGrid(
                        columns: columns,
                        spacing: 22
                    ) {
                        ForEach(tools) { tool in
                            ToolCard(tool: tool)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 40)
                    .padding(.bottom, 40)
                }

                Spacer(minLength: 0)
            }
        }
        .navigationBarBackButtonHidden(true)
    }
}

// MARK: - TOOL CARD

struct ToolCard: View {

    let tool: ToolItem

    @State private var pressed = false

    var body: some View {

        Button {

        } label: {

            VStack(spacing: 18) {

                Spacer()

                // ICON

                Image(systemName: tool.icon)
                    .font(
                        .system(
                            size: 52,
                            weight: .regular
                        )
                    )
                    .foregroundStyle(
                        Color(
                            red: 255 / 255,
                            green: 165 / 255,
                            blue: 0 / 255
                        )
                    )

                // TITLE

                Text(tool.title)
                    .font(
                        .system(
                            size: 16,
                            weight: .semibold
                        )
                    )
                    .foregroundStyle(
                        Color(
                            white: 0.82
                        )
                    )
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)

                Spacer()
            }
            .frame(height: 180)
            .frame(maxWidth: .infinity)
            .background(

                RoundedRectangle(cornerRadius: 30)
                    .fill(
                        LinearGradient(
                            colors: [

                                Color(
                                    red: 40 / 255,
                                    green: 40 / 255,
                                    blue: 43 / 255
                                ),

                                Color(
                                    red: 32 / 255,
                                    green: 32 / 255,
                                    blue: 35 / 255
                                )
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(

                RoundedRectangle(cornerRadius: 30)
                    .stroke(
                        Color.white.opacity(0.04),
                        lineWidth: 1
                    )
            )
            .shadow(
                color: .black.opacity(0.35),
                radius: 10,
                x: 0,
                y: 6
            )
            .scaleEffect(pressed ? 0.96 : 1)
            .animation(
                .easeOut(duration: 0.12),
                value: pressed
            )
        }
        .buttonStyle(.plain)
        .simultaneousGesture(

            DragGesture(minimumDistance: 0)

                .onChanged { _ in

                    pressed = true
                }

                .onEnded { _ in

                    pressed = false
                }
        )
    }
}


private extension String {
    var isOperator: Bool {
        ["÷", "×", "−", "+", "="].contains(self)
    }
}


struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
