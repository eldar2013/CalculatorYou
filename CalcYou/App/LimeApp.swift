import SwiftUI

@main struct CalculatorYouApp: App {
    var body: some Scene { WindowGroup { MainView() } }
}
struct ThemePalette {
    let background: Color
    let panel: Color
    let digit: Color
    let lime: Color
    let text: Color
    let action: Color
    static let light = ThemePalette(
        background: Color(red: 0.216, green: 0.271, blue: 0.039),
        panel: Color(red: 0.114, green: 0.153, blue: 0.016),
        digit: Color(red: 0.333, green: 0.388, blue: 0.078),
        lime: Color(red: 0.714, green: 0.827, blue: 0.090),
        text: Color(red: 0.91, green: 0.98, blue: 0.259),
        action: Color(red: 0.675, green: 0.776, blue: 0.153)
    )
    static let dark = ThemePalette(
        background: Color(red: 0.025, green: 0.035, blue: 0.008),
        panel: Color(red: 0.055, green: 0.075, blue: 0.012),
        digit: Color(red: 0.105, green: 0.145, blue: 0.018),
        lime: Color(red: 0.82, green: 0.94, blue: 0.12),
        text: Color(red: 0.88, green: 1.0, blue: 0.30),
        action: Color(red: 0.72, green: 0.86, blue: 0.08)
    )
}
enum StyleID: String, CaseIterable { case circle = "Circle", square = "Square", slanted = "Slanted", arch = "Arch", sunny = "Sunny", flower = "Flower" }
struct KeyShape: Shape {
    let style: StyleID
    func path(in r: CGRect) -> Path {
        let d = min(r.width, r.height)
        switch style {
        case .circle: return Path(ellipseIn: r)
        case .square: return RoundedRectangle(cornerRadius: d * 0.32, style: .continuous).path(in: r)
        case .slanted:
            let box = r.insetBy(dx: d * 0.06, dy: d * 0.04)
            return RoundedRectangle(cornerRadius: d * 0.19).path(in: box).applying(CGAffineTransform(a: 1,b: 0,c: -0.12,d: 1,tx: r.midY * 0.12,ty: 0))
        case .arch:
            var p = Path()
            p.addArc(center: CGPoint(x:r.midX,y:r.midY), radius:d/2, startAngle:.degrees(180), endAngle:.degrees(360), clockwise:false)
            p.addLine(to: CGPoint(x:r.maxX,y:r.maxY-d*0.15))
            p.addQuadCurve(to:CGPoint(x:r.maxX-d*0.15,y:r.maxY), control:CGPoint(x:r.maxX,y:r.maxY))
            p.addLine(to:CGPoint(x:r.minX+d*0.15,y:r.maxY))
            p.addQuadCurve(to:CGPoint(x:r.minX,y:r.maxY-d*0.15), control:CGPoint(x:r.minX,y:r.maxY))
            p.closeSubpath(); return p
        case .sunny, .flower:
            var p = Path()
            let depth: CGFloat = style == .sunny ? 0.08 : 0.21
            for j in 0..<160 {
                let t = CGFloat(j) * .pi / 80
                let radius = d * 0.5 * (1 - depth * (1 - cos(8*t))/2)
                let point = CGPoint(x:r.midX + radius*cos(t), y:r.midY + radius*sin(t))
                if j == 0 { p.move(to:point) } else { p.addLine(to:point) }
            }
            p.closeSubpath(); return p
        }
    }
}
extension StyleID {
    var title: String {
        switch self {
        case .circle: return "Круг"
        case .square: return "Квадрат"
        case .slanted: return "Наклонный квадрат"
        case .arch: return "Арка"
        case .sunny: return "Солнце"
        case .flower: return "Цветок"
        }
    }
}
struct Stretch: GeometryEffect {
    var animatableData: CGSize.AnimatableData
    func effectValue(size: CGSize) -> ProjectionTransform {
        var v = CGSize.zero
        v.animatableData = animatableData
        let r = max(0.001, hypot(v.width,v.height))
        let x = v.width/r, y = v.height/r
        let k = 0.65*r/(r + max(1,size.width)*0.65)
        let a = k*(x*x - 0.12*y*y)
        let b = k*1.12*x*y
        let e = k*(y*y - 0.12*x*x)
        let h = size.width/2
        return ProjectionTransform(CGAffineTransform(a:1+a,b:b,c:b,d:1+e,tx:h*(k*x-a-b),ty:h*(k*y-b-e)))
    }
}
struct ElasticKey<Label: View>: View {
    let action: () -> Void
    @ViewBuilder let label: () -> Label
    @GestureState(resetTransaction: Transaction(animation: .spring(response:0.32,dampingFraction:0.62))) private var drag: CGSize? = nil
    var body: some View {
        label().modifier(Stretch(animatableData:(drag ?? .zero).animatableData))
            .opacity(drag == nil ? 1 : 0.86)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance:0,coordinateSpace:.global)
                .updating($drag) { value,state,_ in state = value.translation }
                .onEnded { _ in action() })
            .accessibilityAddTraits(.isButton).accessibilityAction { action() }
    }
}
struct MainView: View {
    @AppStorage("shape") var shape = StyleID.circle.rawValue
    @AppStorage("records") var records = ""
    @State private var model = Calculator()
    @State private var settings = false
    @State private var history = false
    @AppStorage("secretEasterEggEnabled") private var secretEasterEggEnabled = true
    @AppStorage("appearanceMode") private var appearanceMode = "system"
    @Environment(\.colorScheme) private var systemColorScheme
    var isDarkTheme: Bool { appearanceMode == "dark" || (appearanceMode == "system" && systemColorScheme == .dark) }
    var palette: ThemePalette { isDarkTheme ? .dark : .light }
    var preferredColorScheme: ColorScheme? {
        switch appearanceMode {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }
    @State private var secretVisible = false
    @State private var secretMotion = false
    @State private var secretTask: Task<Void, Never>?
    let keys = ["AC","del","()","÷","7","8","9","×","4","5","6","−","1","2","3","+","0",".","%","="]
    var style: StyleID { StyleID(rawValue: shape) ?? .circle }
    func tap(_ key: String) {
        let fresh = model.previous.isEmpty
        model.press(key)
        if key == "=" && fresh && !model.previous.isEmpty {
            let line = model.previous + " = " + model.text
            records = ([line] + records.components(separatedBy:"\n").filter { !$0.isEmpty }).prefix(50).joined(separator:"\n")
            if secretEasterEggEnabled, Decimal(string: model.text, locale: Locale(identifier: "en_US_POSIX")) == 67 {
                secretTask?.cancel()
                secretVisible = true
                secretMotion = false
                withAnimation(.easeInOut(duration: 0.65).repeatForever(autoreverses: true)) { secretMotion = true }
                secretTask = Task {
                    try? await Task.sleep(nanoseconds: 3_000_000_000)
                    guard !Task.isCancelled else { return }
                    await MainActor.run {
                        withAnimation(.easeOut(duration: 0.25)) { secretVisible = false }
                        secretMotion = false
                    }
                }
            }
        }
    }
    func button(_ i: Int, _ d: CGFloat, palette: ThemePalette) -> some View {
        let key = keys[i]
        let dark = i < 3 || i % 4 == 3
        let bg: Color = i == 19 ? palette.text : (i < 3 ? palette.action : (dark ? palette.lime : palette.digit))
        return ElasticKey(action: { tap(key) }, label: {
            ZStack {
                KeyShape(style:style).fill(bg)
                Group {
                    if key == "del" { Image(systemName:"delete.left") }
                    else { Text(verbatim:key) }
                }.font(.system(size:d * (i < 3 || key == "del" ? 0.34 : 0.43),weight:.regular,design:.rounded))
                    .foregroundStyle(dark ? palette.panel : palette.text)
            }.frame(width:d,height:d).contentShape(Rectangle())
        }).accessibilityLabel(key == "del" ? "Стереть символ" : key)
    }
    var body: some View {
        GeometryReader { geo in
            let w = min(geo.size.width - 32, 500)
            let h = geo.size.height
            let d = min(w / 4.46, h * 0.125)
            let gap = d * 0.15
            VStack(spacing: 0) {
                HStack(spacing:16) {
                    Text("CalculatorYou").font(.system(size:24,weight:.medium,design:.rounded))
                    Spacer()
                    Button { history = true } label: { Image(systemName:"clock.arrow.circlepath").frame(width:44,height:44) }.accessibilityLabel("История")
                    Button { settings = true } label: { Image(systemName:"ellipsis").rotationEffect(.degrees(90)).frame(width:32,height:44) }.accessibilityLabel("Настройки")
                }.font(.title2).foregroundStyle(palette.text).frame(height:min(68,h*0.10))
                VStack(alignment:.trailing,spacing:8) {
                    Text(verbatim:(!model.previous.isEmpty || model.text.isEmpty || !model.error.isEmpty || model.preview == "…") ? "" : "= " + model.preview).font(.system(size:min(30,h*0.041))).foregroundStyle(palette.action).truncationMode(.head)
                    Text(verbatim:model.text.isEmpty ? "0" : model.text).font(.system(size:min(68,h*0.09),weight:.medium,design:.rounded)).foregroundStyle(palette.text).truncationMode(.head).textSelection(.enabled)
                }.lineLimit(1).minimumScaleFactor(0.32).padding(.horizontal,18)
                    .frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.trailing).background(palette.panel,in:RoundedRectangle(cornerRadius:26))
                VStack(spacing:gap * 0.68) {
                    ForEach(0..<5,id: \.self) { row in
                        HStack(spacing:gap) {
                            ForEach(0..<4,id: \.self) { col in button(row*4+col,d,palette:palette) }
                        }
                    }
                }.padding(.top,16).padding(.bottom,8)
            }.frame(width:w,height:h).frame(maxWidth:.infinity)
            .overlay {
                if secretVisible {
                    ZStack {
                        Image("Secret67").resizable().scaledToFit().frame(width:min(w * 0.42, 170))
                        Image("SecretHandUp").resizable().scaledToFit().frame(width:min(w * 0.30, 122))
                            .offset(x: -w * 0.29, y: secretMotion ? -h * 0.13 : h * 0.13)
                        Image("SecretHandDown").resizable().scaledToFit().frame(width:min(w * 0.30, 122))
                            .offset(x: w * 0.29, y: secretMotion ? h * 0.13 : -h * 0.13)
                    }
                    .frame(maxWidth:.infinity,maxHeight:.infinity)
                    .background(Color.black.opacity(0.12))
                    .allowsHitTesting(false)
                    .transition(.opacity)
                }
            }
        }.background(palette.background.ignoresSafeArea()).tint(palette.text)
        .sheet(isPresented:$settings) {
            NavigationStack {
                List {
                    Section("Внешний вид") {
                        Picker("Тема", selection: $appearanceMode) {
                            Text("Авто").tag("system")
                            Text("Светлая").tag("light")
                            Text("Тёмная").tag("dark")
                        }.pickerStyle(.segmented)
                    }
                    ForEach(StyleID.allCases,id: \.rawValue) { item in
                        Button { shape = item.rawValue } label: {
                            HStack(spacing:16) {
                                KeyShape(style:item).fill(palette.lime).frame(width:42,height:42)
                                Text(item.title)
                                Spacer()
                                if item == style { Image(systemName:"checkmark") }
                            }.foregroundStyle(palette.text).contentShape(Rectangle())
                        }.listRowBackground(palette.panel)
                    }
                    Section {
                        Toggle("Секретная пасхалка", isOn: $secretEasterEggEnabled).tint(palette.lime)
                    }.listRowBackground(palette.panel)
                }.scrollContentBackground(.hidden).background(palette.background).navigationTitle("Настройки").navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("Готово") { settings = false } }
            }.tint(palette.text)
        }
        .sheet(isPresented:$history) {
            NavigationStack {
                List {
                    if records.isEmpty { Text("Пока нет вычислений") }
                    ForEach(Array(records.split(separator:"\n").enumerated()),id: \.offset) { entry in
                        Button(String(entry.element)) {
                            if let value = entry.element.split(separator:" ").last { model = Calculator(); model.text = String(value) }
                            history = false
                        }
                    }
                }.navigationTitle("История").toolbar {
                    ToolbarItem(placement:.cancellationAction) { Button("Очистить") { records = "" } }
                    ToolbarItem(placement:.confirmationAction) { Button("Готово") { history = false } }
                }
            }.tint(palette.text)
        }
        .preferredColorScheme(preferredColorScheme)
    }
}

