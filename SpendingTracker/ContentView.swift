import SwiftUI

// MARK: - Data Models

struct CategoryData: Identifiable {
    let id = UUID()
    let name: String
    let emoji: String
    let color: Color
    let amount: Double
    let transactions: Int
}

struct MonthData {
    let month: String
    let year: Int
    let total: Double
    let categories: [CategoryData]
}

// MARK: - Mock Data

let mockMonths: [MonthData] = [
    MonthData(
        month: "May", year: 2024, total: 3210,
        categories: [
            CategoryData(name: "Groceries",   emoji: "🛒", color: Color(hex: "#00CEC9"), amount: 980,  transactions: 14),
            CategoryData(name: "Shopping",    emoji: "🛍️", color: Color(hex: "#E8647A"), amount: 870,  transactions: 5),
            CategoryData(name: "Restaurants", emoji: "🍽️", color: Color(hex: "#C4A0A0"), amount: 620,  transactions: 18),
            CategoryData(name: "Travel",      emoji: "✈️", color: Color(hex: "#6C5CE7"), amount: 540,  transactions: 2),
            CategoryData(name: "General",     emoji: "💳", color: Color(hex: "#A8C5A0"), amount: 200,  transactions: 9),
        ]
    ),
    MonthData(
        month: "June", year: 2024, total: 2780,
        categories: [
            CategoryData(name: "Shopping",    emoji: "🛍️", color: Color(hex: "#E8647A"), amount: 1100, transactions: 8),
            CategoryData(name: "Groceries",   emoji: "🛒", color: Color(hex: "#00CEC9"), amount: 740,  transactions: 11),
            CategoryData(name: "Restaurants", emoji: "🍽️", color: Color(hex: "#C4A0A0"), amount: 490,  transactions: 20),
            CategoryData(name: "General",     emoji: "💳", color: Color(hex: "#A8C5A0"), amount: 450,  transactions: 7),
        ]
    ),
    MonthData(
        month: "July", year: 2024, total: 4841,
        categories: [
            CategoryData(name: "Shopping",    emoji: "🛍️", color: Color(hex: "#E8647A"), amount: 1452, transactions: 6),
            CategoryData(name: "Travel",      emoji: "✈️", color: Color(hex: "#6C5CE7"), amount: 1403, transactions: 3),
            CategoryData(name: "Restaurants", emoji: "🍽️", color: Color(hex: "#C4A0A0"), amount: 823,  transactions: 24),
            CategoryData(name: "General",     emoji: "💳", color: Color(hex: "#A8C5A0"), amount: 680,  transactions: 12),
            CategoryData(name: "Groceries",   emoji: "🛒", color: Color(hex: "#00CEC9"), amount: 483,  transactions: 9),
        ]
    ),
    MonthData(
        month: "August", year: 2024, total: 3650,
        categories: [
            CategoryData(name: "Travel",      emoji: "✈️", color: Color(hex: "#6C5CE7"), amount: 1850, transactions: 4),
            CategoryData(name: "Restaurants", emoji: "🍽️", color: Color(hex: "#C4A0A0"), amount: 650,  transactions: 22),
            CategoryData(name: "Groceries",   emoji: "🛒", color: Color(hex: "#00CEC9"), amount: 610,  transactions: 13),
            CategoryData(name: "Shopping",    emoji: "🛍️", color: Color(hex: "#E8647A"), amount: 340,  transactions: 3),
            CategoryData(name: "General",     emoji: "💳", color: Color(hex: "#A8C5A0"), amount: 200,  transactions: 6),
        ]
    ),
    MonthData(
        month: "September", year: 2024, total: 2190,
        categories: [
            CategoryData(name: "Groceries",   emoji: "🛒", color: Color(hex: "#00CEC9"), amount: 890,  transactions: 16),
            CategoryData(name: "Shopping",    emoji: "🛍️", color: Color(hex: "#E8647A"), amount: 560,  transactions: 4),
            CategoryData(name: "Restaurants", emoji: "🍽️", color: Color(hex: "#C4A0A0"), amount: 420,  transactions: 15),
            CategoryData(name: "General",     emoji: "💳", color: Color(hex: "#A8C5A0"), amount: 320,  transactions: 8),
        ]
    ),
]

// MARK: - Helpers

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        self.init(
            red:   Double((int >> 16) & 0xFF) / 255,
            green: Double((int >>  8) & 0xFF) / 255,
            blue:  Double( int        & 0xFF) / 255
        )
    }
}

private let currencyFormatter: NumberFormatter = {
    let f = NumberFormatter()
    f.numberStyle = .decimal
    f.groupingSeparator = ","
    f.maximumFractionDigits = 0
    return f
}()

func formattedAmount(_ value: Double) -> String {
    "£" + (currencyFormatter.string(from: NSNumber(value: value)) ?? "\(Int(value))")
}

// Angles where -90° = 12 o'clock. Returns (startDeg, endDeg) per segment.
func segmentAngles(for categories: [CategoryData], total: Double, gap: Double = 4.0)
    -> [(start: Double, end: Double)] {
    var result: [(Double, Double)] = []
    var cursor = -90.0
    for cat in categories {
        let fullSpan = (cat.amount / total) * 360.0
        let drawSpan = max(fullSpan - gap, 0)
        result.append((cursor + gap / 2, cursor + gap / 2 + drawSpan))
        cursor += fullSpan
    }
    return result
}

// MARK: - AnimatableNumber

struct AnimatableNumber: View, Animatable {
    var value: Double
    var animatableData: Double {
        get { value }
        set { value = newValue }
    }
    var body: some View {
        Text(formattedAmount(value))
            .font(.system(size: 42, weight: .bold, design: .rounded))
            .foregroundColor(.white)
            .monospacedDigit()
    }
}

// MARK: - Arc Shapes

// Shape for a single arc segment with an animatable progress (0→1) that extends the end angle.
struct ArcSegmentShape: Shape {
    var startDeg: Double
    var endDeg: Double
    var progress: Double

    var animatableData: AnimatablePair<Double, AnimatablePair<Double, Double>> {
        get { .init(startDeg, .init(endDeg, progress)) }
        set { startDeg = newValue.first; endDeg = newValue.second.first; progress = newValue.second.second }
    }

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        let span   = (endDeg - startDeg) * progress
        var p = Path()
        p.addArc(center: center, radius: radius,
                 startAngle: .degrees(startDeg),
                 endAngle:   .degrees(startDeg + span),
                 clockwise: false)
        return p
    }
}

// Annular sector used as a tap-target.
struct ArcHitArea: Shape {
    let startDeg: Double
    let endDeg: Double
    let outerRadius: CGFloat
    let innerRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        var p = Path()
        p.addArc(center: center, radius: outerRadius,
                 startAngle: .degrees(startDeg), endAngle: .degrees(endDeg),   clockwise: false)
        p.addArc(center: center, radius: innerRadius,
                 startAngle: .degrees(endDeg),   endAngle: .degrees(startDeg), clockwise: true)
        p.closeSubpath()
        return p
    }
}

// MARK: - Donut Ring

struct DonutRingView: View {
    let monthData: MonthData
    let selectedCategory: CategoryData?
    let animationProgress: Bool
    let onSegmentTap: (CategoryData) -> Void

    private let strokeWidth: CGFloat = 22
    private let gap: Double = 4.0

    var body: some View {
        GeometryReader { geo in
            let diameter = min(geo.size.width, geo.size.height)
            let radius   = diameter / 2
            let angles   = segmentAngles(for: monthData.categories, total: monthData.total, gap: gap)
            let hasSelection = selectedCategory != nil

            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.07), lineWidth: strokeWidth)
                    .frame(width: diameter, height: diameter)

                ForEach(Array(monthData.categories.enumerated()), id: \.element.id) { index, cat in
                    let angle      = angles[index]
                    let isSelected = selectedCategory?.id == cat.id

                    ArcSegmentShape(
                        startDeg:  angle.start,
                        endDeg:    angle.end,
                        progress:  animationProgress ? 1.0 : 0.0
                    )
                    .stroke(cat.color, style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round))
                    .frame(width: diameter, height: diameter)
                    .opacity(hasSelection ? (isSelected ? 1.0 : 0.3) : 1.0)
                    .scaleEffect(isSelected ? 1.05 : 1.0)
                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: hasSelection)
                    .animation(
                        .easeOut(duration: 0.5).delay(Double(index) * 0.06),
                        value: animationProgress
                    )
                    .contentShape(
                        ArcHitArea(
                            startDeg:     angle.start,
                            endDeg:       angle.end,
                            outerRadius:  radius + strokeWidth / 2 + 4,
                            innerRadius:  radius - strokeWidth / 2 - 4
                        )
                    )
                    .onTapGesture { onSegmentTap(cat) }
                }
            }
            .frame(width: diameter, height: diameter)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

// MARK: - Center Label

struct CenterLabel: View {
    let monthData: MonthData
    let selectedCategory: CategoryData?
    let animatedTotal: Double

    var body: some View {
        VStack(spacing: 4) {
            if let cat = selectedCategory {
                Text(cat.name)
                    .font(.caption)
                    .foregroundColor(.gray)
                Text(formattedAmount(cat.amount))
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .monospacedDigit()
                Text("\(cat.transactions) transactions")
                    .font(.subheadline)
                    .foregroundColor(.gray)
            } else {
                Text("Spent")
                    .font(.caption)
                    .foregroundColor(.gray)
                AnimatableNumber(value: animatedTotal)
                Text(monthData.month)
                    .font(.subheadline)
                    .foregroundColor(.gray)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: selectedCategory?.id)
    }
}

// MARK: - Time Filter Pills

struct TimePillRow: View {
    @Binding var selected: String
    let periods: [String]
    @Namespace private var pillNS

    var body: some View {
        HStack(spacing: 4) {
            ForEach(periods, id: \.self) { p in
                ZStack {
                    if selected == p {
                        Capsule()
                            .fill(Color.white)
                            .matchedGeometryEffect(id: "activePill", in: pillNS)
                            .shadow(color: .black.opacity(0.35), radius: 4, y: 2)
                    }
                    Text(p)
                        .font(.system(size: 14, weight: selected == p ? .semibold : .regular))
                        .foregroundColor(selected == p ? Color(hex: "#1C1C1E") : .gray)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                }
                .onTapGesture {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        selected = p
                    }
                }
            }
            Spacer()
            Circle()
                .fill(Color(hex: "#2C2C2E"))
                .overlay(
                    Image(systemName: "ellipsis")
                        .foregroundColor(.white)
                        .font(.system(size: 12))
                )
                .frame(width: 36, height: 36)
        }
        .padding(4)
        .background(Capsule().fill(Color(hex: "#1C1C1E")))
    }
}

// MARK: - Category Row

struct CategoryRow: View {
    let cat: CategoryData
    let total: Double
    let isLast: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(cat.color.opacity(0.22))
                        .frame(width: 44, height: 44)
                    Text(cat.emoji)
                        .font(.system(size: 20))
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(cat.name)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                    Text("\(cat.transactions) transactions")
                        .font(.caption)
                        .foregroundColor(.gray)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("-" + formattedAmount(cat.amount))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                    Text("\(Int((cat.amount / total) * 100))%")
                        .font(.caption)
                        .foregroundColor(.gray)
                }

                Image(systemName: "chevron.right")
                    .font(.caption2)
                    .foregroundColor(.gray.opacity(0.5))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)

            if !isLast {
                Divider()
                    .background(Color.white.opacity(0.08))
                    .padding(.leading, 74)
            }
        }
    }
}

// MARK: - Category List

struct CategoryListView: View {
    let categories: [CategoryData]
    let total: Double

    private var sorted: [CategoryData] { categories.sorted { $0.amount > $1.amount } }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(sorted.enumerated()), id: \.element.id) { index, cat in
                CategoryRow(cat: cat, total: total, isLast: index == sorted.count - 1)
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .offset(y: 8)),
                        removal:   .opacity.combined(with: .offset(y: -8))
                    ))
            }
        }
        .background(RoundedRectangle(cornerRadius: 16).fill(Color(hex: "#1C1C1E")))
    }
}

// MARK: - Top Nav

struct TopNavBar: View {
    var body: some View {
        HStack {
            Button(action: {}) {
                Circle()
                    .fill(Color(hex: "#1C1C1E"))
                    .frame(width: 40, height: 40)
                    .overlay(
                        Image(systemName: "chevron.left")
                            .foregroundColor(.white)
                            .font(.system(size: 15, weight: .semibold))
                    )
            }

            Spacer()

            HStack(spacing: 0) {
                ForEach(
                    [("waveform", false), ("chart.bar", false), ("arrow.clockwise", true)],
                    id: \.0
                ) { icon, active in
                    Button(action: {}) {
                        Image(systemName: icon)
                            .foregroundColor(active ? .white : .gray)
                            .font(.system(size: 13))
                            .frame(width: 36, height: 36)
                    }
                }
            }
            .background(Capsule().fill(Color(hex: "#1C1C1E")))
        }
        .padding(.horizontal, 20)
    }
}

// MARK: - Content View

struct ContentView: View {
    @State private var currentMonthIndex: Int = 2
    @State private var selectedCategory: CategoryData? = nil
    @State private var animationProgress: Bool = false
    @State private var animatedTotal: Double = mockMonths[2].total
    @State private var selectedPeriod: String = "1M"
    @State private var dragOffset: CGFloat = 0
    @State private var isDragging: Bool = false

    private let periods      = ["1W", "1M", "6M", "1Y"]
    private let dragThreshold: CGFloat = 50

    private var month: MonthData { mockMonths[currentMonthIndex] }
    private var atStart: Bool    { currentMonthIndex == 0 }
    private var atEnd: Bool      { currentMonthIndex == mockMonths.count - 1 }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    TopNavBar()
                        .padding(.top, 8)

                    // Ring + center label
                    ZStack {
                        DonutRingView(
                            monthData: month,
                            selectedCategory: selectedCategory,
                            animationProgress: animationProgress,
                            onSegmentTap: handleSegmentTap(_:)
                        )
                        .padding(.horizontal, 40)
                        .offset(x: isDragging ? dragOffset * 0.12 : 0)
                        .animation(.interactiveSpring(), value: isDragging ? dragOffset : 0)

                        CenterLabel(
                            monthData: month,
                            selectedCategory: selectedCategory,
                            animatedTotal: animatedTotal
                        )
                        .onTapGesture { deselect() }
                    }
                    .padding(.top, 20)
                    .gesture(swipeGesture)

                    // Pagination dots
                    HStack(spacing: 6) {
                        ForEach(0..<mockMonths.count, id: \.self) { i in
                            Capsule()
                                .fill(i == currentMonthIndex ? Color.white : Color.gray.opacity(0.4))
                                .frame(width: i == currentMonthIndex ? 16 : 6, height: 6)
                                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: currentMonthIndex)
                        }
                    }
                    .padding(.top, 14)

                    // Time filter pills
                    TimePillRow(selected: $selectedPeriod, periods: periods)
                        .padding(.horizontal, 20)
                        .padding(.top, 22)

                    // Section header
                    HStack {
                        Text("By Category")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                        Image(systemName: "chevron.down")
                            .font(.caption)
                            .foregroundColor(.gray)
                        Spacer()
                        Button("Manage") {}
                            .font(.system(size: 15))
                            .foregroundColor(Color(hex: "#4A90E2"))
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 28)
                    .padding(.bottom, 10)

                    // Category list
                    CategoryListView(categories: month.categories, total: month.total)
                        .padding(.horizontal, 20)
                        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: currentMonthIndex)

                    Spacer(minLength: 48)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                withAnimation { animationProgress = true }
            }
        }
    }

    // MARK: Gestures

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 10)
            .onChanged { value in
                let x = value.translation.width
                let rubber = (x > 0 && atStart) || (x < 0 && atEnd)
                isDragging = true
                dragOffset  = rubber ? x * 0.25 : x
            }
            .onEnded { value in
                let x = value.translation.width
                isDragging = false
                if      x < -dragThreshold && !atEnd   { changeMonth(to: currentMonthIndex + 1) }
                else if x >  dragThreshold && !atStart  { changeMonth(to: currentMonthIndex - 1) }
                else {
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) { dragOffset = 0 }
                }
            }
    }

    // MARK: Actions

    private func handleSegmentTap(_ cat: CategoryData) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            selectedCategory = (selectedCategory?.id == cat.id) ? nil : cat
        }
    }

    private func deselect() {
        guard selectedCategory != nil else { return }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selectedCategory = nil }
    }

    private func changeMonth(to index: Int) {
        let fromTotal = month.total
        withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
            dragOffset = 0
            animationProgress = false
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            selectedCategory  = nil
            currentMonthIndex = index
            withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                animationProgress = true
            }
            stepAnimate(from: fromTotal, to: mockMonths[index].total)
        }
    }

    // Manually step a counter animation using easeInOut easing.
    private func stepAnimate(from: Double, to: Double, steps: Int = 28, duration: Double = 0.4) {
        let dt = duration / Double(steps)
        for i in 0...steps {
            DispatchQueue.main.asyncAfter(deadline: .now() + dt * Double(i)) {
                let t = Double(i) / Double(steps)
                let e = t < 0.5 ? 2 * t * t : 1 - pow(-2 * t + 2, 2) / 2
                animatedTotal = from + (to - from) * e
            }
        }
    }
}

// MARK: - Preview

#Preview {
    ContentView()
}
