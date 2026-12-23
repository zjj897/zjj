import SwiftUI

// MARK: - 主题（沿用现有 App 绿色系 + 系统深浅色卡片）

private enum AppTheme {
    static let accent = Color.green
    static func card(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(.systemGray6) : .white
    }
    static func inner(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(.systemGray5) : Color(.systemGray6)
    }
    static let subtle = Color.secondary
}

private struct StatusBanner: View {
    @EnvironmentObject var ble: BleManager
    var body: some View {
        HStack(spacing: 8) {
            Circle().fill(ble.authed ? Color.green : .orange).frame(width: 7, height: 7)
            Text(ble.authed ? "蓝牙直连 · 真实车辆 · \(ble.status.fw)" : "蓝牙未连接 · 请到「我的」扫描连接")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, minHeight: 34)
        .padding(.horizontal, 12)
        .background(LinearGradient(gradient: Gradient(colors: [Color.green.opacity(0.95), Color.teal.opacity(0.85)]), startPoint: .leading, endPoint: .trailing))
        .cornerRadius(10)
    }
}

private struct SectionHeading: View {
    let title: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil
    var body: some View {
        HStack(spacing: 8) {
            Capsule().fill(AppTheme.accent).frame(width: 3, height: 16)
            Text(title).font(.system(size: 17, weight: .bold))
            Spacer()
            if let t = actionTitle, let a = action {
                Button(t) { a() }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(AppTheme.accent)
                    .buttonStyle(.plain)
            }
        }
    }
}

private struct PillTag: View {
    let text: String
    var active: Bool = false
    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(active ? AppTheme.accent : .secondary)
            .padding(.horizontal, 10).padding(.vertical, 4)
            .overlay(Capsule().stroke(active ? AppTheme.accent.opacity(0.8) : Color.secondary.opacity(0.45), lineWidth: 1))
    }
}

private struct CardBox<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    @ViewBuilder let content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 10) { content }
            .padding(14)
            .background(AppTheme.card(scheme))
            .cornerRadius(14)
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.secondary.opacity(0.18), lineWidth: 1))
    }
}

private struct MetricBox: View {
    @Environment(\.colorScheme) private var scheme
    let title: String
    let value: String
    var sub: String = ""
    var highlight: Bool = false
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundColor(.secondary)
            Text(value)
                .font(.system(size: 22, weight: .semibold))
                .foregroundColor(highlight ? AppTheme.accent : .primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            if !sub.isEmpty {
                Text(sub).font(.caption2).foregroundColor(.secondary).lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(AppTheme.inner(scheme))
        .cornerRadius(12)
    }
}

private struct SwitchPill: View {
    let on: Bool
    var body: some View {
        ZStack(alignment: on ? .trailing : .leading) {
            Capsule().fill(on ? AppTheme.accent : Color(.systemGray4)).frame(width: 50, height: 28)
            Circle().fill(Color.white).frame(width: 24, height: 24).padding(2)
        }
        .animation(.easeInOut(duration: 0.18), value: on)
    }
}

private struct FeatureTile: View {
    @Environment(\.colorScheme) private var scheme
    let icon: String
    let title: String
    let statusText: String
    let subtitle: String
    let active: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(active ? AppTheme.accent : .secondary)
                        .frame(width: 40, height: 40)
                        .background(AppTheme.inner(scheme))
                        .cornerRadius(10)
                    Spacer()
                    Text(statusText)
                        .font(.caption)
                        .foregroundColor(active ? AppTheme.accent : .secondary)
                }
                Spacer(minLength: 6)
                Text(title)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 132, alignment: .leading)
            .background(AppTheme.card(scheme))
            .cornerRadius(14)
            .overlay(RoundedRectangle(cornerRadius: 14)
                .stroke(active ? AppTheme.accent.opacity(0.7) : Color.secondary.opacity(0.18), lineWidth: active ? 1.5 : 1))
        }
        .buttonStyle(.plain)
    }
}

private struct HeatRow: View {
    let title: String
    let currentName: String
    let titles: [String]
    let selection: Int
    let action: (Int) -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text(title).font(.system(size: 16, weight: .semibold))
                Spacer()
                Text(currentName).font(.system(size: 14, weight: .semibold)).foregroundColor(AppTheme.accent)
            }
            HStack(spacing: 6) {
                ForEach(0..<titles.count, id: \.self) { idx in
                    Button { action(idx) } label: {
                        Text(titles[idx])
                            .font(.system(size: 13, weight: .semibold))
                            .frame(maxWidth: .infinity, minHeight: 40)
                            .foregroundColor(selection == idx ? .white : .primary)
                            .background(selection == idx ? AppTheme.accent : Color(.systemGray5))
                            .cornerRadius(10)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

private struct ToggleRow: View {
    let title: String
    let isOn: Bool
    let warning: String?
    let action: (Bool) -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).font(.system(size: 16, weight: .medium))
                Spacer()
                Button { action(!isOn) } label: { SwitchPill(on: isOn) }
                    .buttonStyle(.plain)
            }
            .padding(.vertical, 4)
            if let w = warning { Text(w).font(.caption2).foregroundColor(.red.opacity(0.9)) }
        }
    }
}

private struct InfoRow: View {
    let title: String
    let value: String
    var body: some View {
        HStack {
            Text(title).foregroundColor(.secondary)
            Spacer()
            Text(value).fontWeight(.medium)
        }
        .font(.system(size: 14))
        .padding(.vertical, 5)
    }
}

private struct VoltageChart: View {
    let samples: [Double]
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("动力电压 · V").font(.system(size: 16, weight: .semibold))
                Spacer()
                Text(samples.last.map { String(format: "%.2f", $0) } ?? "—")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(AppTheme.accent)
            }
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let vals = samples.count >= 2 ? samples : [0, 0]
                let lo = vals.min() ?? 0
                let hi = vals.max() ?? 1
                let span = max(hi - lo, 0.5)
                let pts: [CGPoint] = vals.enumerated().map { idx, v in
                    let x = w * (CGFloat(idx) / CGFloat(max(vals.count - 1, 1)))
                    let y = h - 14 - (h - 28) * CGFloat((v - lo) / span)
                    return CGPoint(x: x, y: y)
                }
                ZStack {
                    VStack(spacing: 0) {
                        ForEach(0..<4, id: \.self) { _ in
                            Divider().background(Color.secondary.opacity(0.18))
                            Spacer()
                        }
                    }
                    Path { p in
                        guard let first = pts.first else { return }
                        p.move(to: CGPoint(x: first.x, y: h))
                        for pt in pts { p.addLine(to: pt) }
                        if let last = pts.last { p.addLine(to: CGPoint(x: last.x, y: h)) }
                        p.closeSubpath()
                    }
                    .fill(LinearGradient(gradient: Gradient(colors: [AppTheme.accent.opacity(0.28), AppTheme.accent.opacity(0.01)]), startPoint: .top, endPoint: .bottom))
                    Path { p in
                        guard let first = pts.first else { return }
                        p.move(to: first)
                        for pt in pts.dropFirst() { p.addLine(to: pt) }
                    }
                    .stroke(AppTheme.accent, lineWidth: 2.5)
                }
            }
            .frame(height: 140)
            Text("最近 \(samples.count) 个有效采样").font(.caption2).foregroundColor(.secondary)
        }
    }
}

// MARK: - 首页

struct HomeView: View {
    @EnvironmentObject var ble: BleManager
    @Environment(\.colorScheme) private var scheme
    @Binding var tab: Int
    private let swNames = ["原厂", "关闭", "自动", "低档", "高档"]
    private let swCmds  = ["STOCK", "OFF", "AUTO", "LOW", "HIGH"]
    private let rNames  = ["原厂", "关闭", "一档", "二档", "三档"]
    private let rCmds   = ["S", "0", "1", "2", "3"]

    private func heatName(_ idx: Int, names: [String]) -> String {
        (idx >= 0 && idx < names.count) ? names[idx] : "原厂"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Tesla CAN · 2CAN")
                        .font(.system(size: 26, weight: .bold))
                    Spacer()
                    PillTag(text: ble.authed ? "已连接" : "未连接", active: ble.authed)
                }
                StatusBanner()

                // 连接状态卡
                CardBox {
                    HStack {
                        Circle().fill(ble.authed ? Color.green : .red).frame(width: 11, height: 11)
                            .shadow(color: ble.authed ? Color.green.opacity(0.7) : .clear, radius: 6)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(ble.deviceName.isEmpty ? "T2CAN 设备" : ble.deviceName)
                                .font(.system(size: 17, weight: .bold))
                            Text(ble.authed ? "已建立加密链路 · 蓝牙直控" : ble.connState)
                                .font(.caption).foregroundColor(.secondary)
                        }
                        Spacer()
                        PillTag(text: ble.authed ? "已连接" : "未连接", active: ble.authed)
                    }
                }

                // Vehicle Profile 卡（四角绿框 + 车型 + 车影 + 双数据格）
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(.systemGray6).opacity(0.55))
                        .overlay(RoundedRectangle(cornerRadius: 16)
                            .stroke(AppTheme.accent.opacity(0.35), lineWidth: 1))
                    // 四角装饰
                    VStack {
                        HStack {
                            CornerMark(side: .topLeft)
                            Spacer()
                            CornerMark(side: .topRight)
                        }
                        Spacer()
                        HStack {
                            CornerMark(side: .bottomLeft)
                            Spacer()
                            CornerMark(side: .bottomRight)
                        }
                    }
                    .padding(8)

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("VEHICLE PROFILE")
                                    .font(.system(size: 11, weight: .bold)).tracking(1.5)
                                    .foregroundColor(AppTheme.accent)
                                Text("Tesla Model 3 / Y")
                                    .font(.system(size: 22, weight: .bold))
                            }
                            Spacer()
                            PillTag(text: "2CAN", active: true)
                        }
                        HStack {
                            Spacer()
                            Image(systemName: "car.fill")
                                .font(.system(size: 86))
                                .foregroundStyle(LinearGradient(gradient: Gradient(colors: [Color.gray.opacity(0.75), Color.gray.opacity(0.35)]), startPoint: .top, endPoint: .bottom))
                                .padding(.vertical, 6)
                            Spacer()
                        }
                        HStack(spacing: 10) {
                            MetricBox(title: "动力电池 SOC",
                                      value: String(format: "%.1f%%", ble.status.soc),
                                      sub: String(format: "%.1f kW", ble.status.kw),
                                      highlight: true)
                            MetricBox(title: "动力电池电压",
                                      value: String(format: "%.1f V", ble.status.v),
                                      sub: "0x331 补发 \(ble.status.r331Ok)")
                        }
                    }
                    .padding(16)
                }
                .frame(minHeight: 320)

                // 常用功能
                SectionHeading(title: "常用功能", actionTitle: "编辑") { tab = 1 }
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    FeatureTile(icon: "bolt.fill", title: "方向盘",
                                statusText: heatName(ble.status.swh, names: swNames),
                                subtitle: "点击调节目标 >", active: ble.status.swh > 0) { tab = 1 }
                    FeatureTile(icon: "bolt.fill", title: "后排全部",
                                statusText: heatName(ble.status.rsh.first ?? -1, names: rNames),
                                subtitle: "点击调节目标 >", active: (ble.status.rsh.first ?? -1) > 0) { tab = 1 }
                    FeatureTile(icon: "slider.horizontal.3", title: "TLSSC",
                                statusText: ble.status.tlssc ? "已开启" : "已关闭",
                                subtitle: "蓝牙直控", active: ble.status.tlssc) {
                        ble.setFeature(key: "TLSSC=", on: !ble.status.tlssc)
                        ble.log("TLSSC → \(ble.status.tlssc ? "关" : "开")")
                    }
                    FeatureTile(icon: "shield", title: "TLSSC 恢复",
                                statusText: ble.status.restore ? "已开启" : "已关闭",
                                subtitle: "蓝牙直控", active: ble.status.restore) { tab = 1 }
                    FeatureTile(icon: "arrow.left.arrow.right", title: "自动变道·强制开启",
                                statusText: ble.status.alc ? "已开启" : "已关闭",
                                subtitle: "蓝牙直控", active: ble.status.alc) {
                        ble.setFeature(key: "ALC=", on: !ble.status.alc)
                        ble.log("自动变道 → \(ble.status.alc ? "关" : "开")")
                    }
                    FeatureTile(icon: "arrow.turn.up.left", title: "自动转向灯",
                                statusText: ble.status.blink ? "已开启" : "已关闭",
                                subtitle: "蓝牙直控", active: ble.status.blink) {
                        ble.setFeature(key: "BLINK=", on: !ble.status.blink)
                        ble.log("自动转向灯 → \(ble.status.blink ? "关" : "开")")
                    }
                    FeatureTile(icon: "cpu", title: "HW3 兼容",
                                statusText: ble.status.hw3 ? "已开启" : "已关闭",
                                subtitle: "蓝牙直控", active: ble.status.hw3) {
                        ble.setFeature(key: "HW3=", on: !ble.status.hw3)
                        ble.log("HW3 兼容 → \(ble.status.hw3 ? "关" : "开")")
                    }
                }

                // 舒适加热目标
                CardBox {
                    HStack {
                        PillTag(text: "HEAT", active: true)
                        Text("舒适加热目标").font(.system(size: 16, weight: .bold))
                        Spacer()
                        Button("调节 >") { tab = 1 }
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(AppTheme.accent).buttonStyle(.plain)
                    }
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("方向盘加热").font(.caption).foregroundColor(.secondary)
                            Text(heatName(ble.status.swh, names: swNames))
                                .font(.system(size: 18, weight: .bold))
                        }.frame(maxWidth: .infinity, alignment: .leading).padding(10)
                            .background(AppTheme.inner(scheme)).cornerRadius(10)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("后排 · 左 / 中 / 右").font(.caption).foregroundColor(.secondary)
                            Text(heatName(ble.status.rsh[0], names: rNames) + " / " +
                                 heatName(ble.status.rsh[1], names: rNames) + " / " +
                                 heatName(ble.status.rsh[2], names: rNames))
                                .font(.system(size: 16, weight: .bold))
                        }.frame(maxWidth: .infinity, alignment: .leading).padding(10)
                            .background(AppTheme.inner(scheme)).cornerRadius(10)
                    }
                }

                Button {
                    tab = 1
                } label: {
                    HStack {
                        Text("全部功能与参数 >").font(.system(size: 15, weight: .semibold))
                        Spacer()
                        Text("0x331 补发 \(ble.status.r331Ok) 次").font(.caption).foregroundColor(.secondary)
                    }
                    .padding(14)
                    .background(AppTheme.card(scheme)).cornerRadius(12)
                }.buttonStyle(.plain)

                // 总线通信
                SectionHeading(title: "总线通信", actionTitle: "查看诊断 >") { tab = 2 }
                HStack(spacing: 10) {
                    BusBox(title: "CAN-A", ok: ble.status.canA)
                    BusBox(title: "CAN-B", ok: ble.status.canB)
                }
                HStack {
                    Text("固件版本 \(ble.status.fw)").font(.caption).foregroundColor(.secondary)
                    Spacer()
                    Button("设备设置 >") { tab = 3 }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(AppTheme.accent).buttonStyle(.plain)
                }
            }
            .padding(16)
        }
    }
}

private struct CornerMark: View {
    enum Pos { case topLeft, topRight, bottomLeft, bottomRight }
    let side: Pos
    var body: some View {
        ZStack(alignment: .topLeading) {
            Rectangle().fill(AppTheme.accent).frame(width: 16, height: 2)
            Rectangle().fill(AppTheme.accent).frame(width: 2, height: 16)
        }
        .frame(width: 16, height: 16)
        .rotationEffect(angle)
    }
    private var angle: Angle {
        switch side {
        case .topLeft: return .zero
        case .topRight: return .degrees(90)
        case .bottomRight: return .degrees(180)
        case .bottomLeft: return .degrees(270)
        }
    }
}

private struct BusBox: View {
    @Environment(\.colorScheme) private var scheme
    let title: String
    let ok: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.caption).foregroundColor(.secondary)
                Spacer()
                Circle().fill(ok ? Color.green : .red).frame(width: 9, height: 9)
            }
            Text(ok ? "正常" : "无报文")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(ok ? .green : .red)
            Text("—").font(.caption2).foregroundColor(.secondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.card(scheme))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke((ok ? Color.green : Color.red).opacity(0.35), lineWidth: 1))
    }
}

// MARK: - 功能中心

struct FunctionView: View {
    @EnvironmentObject var ble: BleManager
    @State private var showRestoreConfirm = false
    private let swNames = ["原厂", "关闭", "自动", "低档", "高档"]
    private let swCmds  = ["STOCK", "OFF", "AUTO", "LOW", "HIGH"]
    private let rNames  = ["原厂", "关闭", "一档", "二档", "三档"]
    private let rCmds   = ["S", "0", "1", "2", "3"]
    private let zones   = ["后排左座", "后排中座", "后排右座", "后排全部"]
    private let zCodes  = ["L", "C", "R", "ALL"]

    private func heatName(_ idx: Int, names: [String]) -> String {
        (idx >= 0 && idx < names.count) ? names[idx] : "原厂"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("功能中心 · 2CAN").font(.system(size: 26, weight: .bold))
                    Spacer()
                    PillTag(text: ble.authed ? "已连接" : "未连接", active: ble.authed)
                }
                StatusBanner()
                HStack {
                    Text("Tesla Model 3 / Y").font(.system(size: 15, weight: .semibold))
                    Spacer()
                    PillTag(text: "V1 · \(ble.authed ? "已连接" : "未连接")", active: ble.authed)
                }
                Text("2CAN 无挡位与车速信号，修改车辆控制开关前请自行确认已安全停车。")
                    .font(.caption).foregroundColor(.secondary)
                HStack {
                    Text("停车状态未确认").font(.caption).foregroundColor(.secondary)
                    Spacer()
                    Button("重新读取") { ble.requestStatus() }
                        .font(.caption.weight(.semibold)).foregroundColor(AppTheme.accent).buttonStyle(.plain)
                }
                Text("请停车后操作。加热目标仅本次上电有效，选择原厂可交回车辆控制。实际发热请在车内确认。")
                    .font(.caption2).foregroundColor(.secondary)

                SectionHeading(title: "加热目标")
                CardBox {
                    HeatRow(title: "方向盘", currentName: heatName(ble.status.swh, names: swNames),
                            titles: swNames, selection: ble.status.swh) { idx in
                        ble.setSteeringHeat(swCmds[idx])
                        ble.log("方向盘加热 → \(swNames[idx])")
                    }
                    Divider()
                    ForEach(0..<3, id: \.self) { z in
                        HeatRow(title: zones[z], currentName: heatName(ble.status.rsh[z], names: rNames),
                                titles: rNames, selection: ble.status.rsh[z]) { idx in
                            ble.setRearHeat(zone: zCodes[z], mode: rCmds[idx])
                            ble.log("\(zones[z]) → \(rNames[idx])")
                        }
                        if z < 2 { Divider() }
                    }
                    Divider()
                    HeatRow(title: "后排全部", currentName: heatName(ble.status.rsh.first ?? -1, names: rNames),
                            titles: rNames, selection: -1) { idx in
                        ble.setRearHeat(zone: "ALL", mode: rCmds[idx])
                        ble.log("后排全部 → \(rNames[idx])")
                    }
                }

                SectionHeading(title: "车辆功能")
                CardBox {
                    ToggleRow(title: "TLSSC", isOn: ble.status.tlssc, warning: nil) { on in
                        ble.setFeature(key: "TLSSC=", on: on)
                        ble.log("TLSSC → \(on ? "开" : "关")")
                    }
                    Divider()
                    ToggleRow(title: "TLSSC 恢复", isOn: ble.status.restore,
                              warning: ble.status.restore ? "TLSSC 恢复覆盖可能导致封禁，请谨慎开启。" : nil) { on in
                        if on { showRestoreConfirm = true }
                        else {
                            ble.setTlsscRestore(false)
                            ble.log("TLSSC 恢复 → 关闭")
                        }
                    }
                    Divider()
                    ToggleRow(title: "自动变道·强制开启", isOn: ble.status.alc, warning: nil) { on in
                        ble.setFeature(key: "ALC=", on: on)
                        ble.log("自动变道 → \(on ? "开" : "关")")
                    }
                    Divider()
                    ToggleRow(title: "自动转向灯", isOn: ble.status.blink, warning: nil) { on in
                        ble.setFeature(key: "BLINK=", on: on)
                        ble.log("自动转向灯 → \(on ? "开" : "关")")
                    }
                    Divider()
                    ToggleRow(title: "HW3 兼容", isOn: ble.status.hw3, warning: nil) { on in
                        ble.setFeature(key: "HW3=", on: on)
                        ble.log("HW3 兼容 → \(on ? "开" : "关")")
                    }
                }

                CardBox {
                    Text("更多设置").font(.system(size: 16, weight: .bold))
                    Text("完整车辆配置请使用 Wi-Fi 控制台（192.168.4.1）。部分车型相关设置仅在固件支持时生效。")
                        .font(.caption).foregroundColor(.secondary)
                }
                Text("仅限台架测试与研究用途，请勿在公共道路使用")
                    .font(.caption2).foregroundColor(.secondary)
            }
            .padding(16)
        }
        .alert("确认开启「TLSSC 恢复」？", isPresented: $showRestoreConfirm) {
            Button("取消", role: .cancel) {}
            Button("确认开启", role: .destructive) {
                ble.setTlsscRestore(true)
                ble.log("TLSSC 恢复 → 开启")
            }
        } message: {
            Text("TLSSC 恢复覆盖可能导致车辆封禁，仅限研究用途。确认已了解风险？")
        }
    }
}

// MARK: - 数据中心

struct DataView: View {
    @EnvironmentObject var ble: BleManager

    private func swLabel(_ v: Int) -> String {
        let names = ["原厂", "关闭", "自动", "低档", "高档"]
        return (v >= 0 && v < names.count) ? names[v] : "原厂"
    }
    private func rearLabel(_ v: Int) -> String {
        let names = ["原厂", "关闭", "一档", "二档", "三档"]
        return (v >= 0 && v < names.count) ? names[v] : "原厂"
    }

    var body: some View {
        let s = ble.status
        let up = s.up
        let cells: [(String, String)] = [
            ("车辆电量", String(format: "%.1f%%", s.soc)),
            ("SOH · 容量估算", s.bol > 0 ? String(format: "%.1f%%", s.bol) : "—"),
            ("电压", String(format: "%.1f V", s.v)),
            ("功率", String(format: "%.1f kW", s.kw)),
            ("电流", "—"),
            ("电芯压差", s.dMv != 0 ? "\(abs(s.dMv)) mV" : "—"),
            ("最高单体", s.cMax > 0 ? String(format: "%.3f V", s.cMax) : "—"),
            ("最低单体", s.cMin > 0 ? String(format: "%.3f V", s.cMin) : "—"),
            ("最高温度", s.tMax != 0 ? String(format: "%.1f°C", s.tMax) : "—"),
            ("最低温度", s.tMin != 0 ? String(format: "%.1f°C", s.tMin) : "—"),
            ("满充容量", s.full > 0 ? String(format: "%.2f kWh", s.full) : "—"),
            ("剩余容量", s.rem > 0 ? String(format: "%.2f kWh", s.rem) : "—"),
            ("标称容量", "—"),
            ("缓冲容量", s.buf > 0 ? String(format: "%.2f kWh", s.buf) : "—")
        ]
        let rows: [(String, String)] = [
            ("固件版本", s.fw),
            ("运行时长", String(format: "%d时 %d分 %d秒", up / 3600, (up % 3600) / 60, up % 60)),
            ("可用内存", "\(s.heap) B"),
            ("原厂 0x331", "\(s.r331Rx)"),
            ("成功补发", "\(s.r331Ok)"),
            ("方向盘目标", swLabel(s.swh)),
            ("方向盘原厂", s.swhStk),
            ("方向盘占空比", s.swhDc == 127 ? "—" : "\(s.swhDc)"),
            ("方向盘接收 / 补发", "\(s.swhRx) / \(s.swhTx)"),
            ("联动补发", "\(s.cfgTx)"),
            ("后排目标 · 左中右", s.rsh.map { rearLabel($0) }.joined(separator: " / ")),
            ("后排原厂 · 左中右", s.rshStk.map { String($0) }.joined(separator: " / ")),
            ("后排接收 / 补发", "\(s.rshRx) / \(s.rshTx)")
        ]
        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("数据中心 · 2CAN").font(.system(size: 26, weight: .bold))
                    Spacer()
                    PillTag(text: ble.authed ? "已连接" : "未连接", active: ble.authed)
                }
                StatusBanner()
                HStack {
                    PillTag(text: ble.authed ? (s.bms ? "已连接 · BMS 在线" : "已连接 · 等待 BMS") : "未连接", active: ble.authed)
                    Spacer()
                    Button("刷新") { ble.requestStatus() }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(AppTheme.accent).buttonStyle(.plain)
                }

                CardBox { VoltageChart(samples: ble.voltageSamples) }

                SectionHeading(title: "动力电池")
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(Array(cells.enumerated()), id: \.offset) { _, c in
                        MetricBox(title: c.0, value: c.1)
                    }
                }

                SectionHeading(title: "通信状态")
                HStack(spacing: 10) {
                    BusBox(title: "CAN-A", ok: s.canA)
                    BusBox(title: "CAN-B", ok: s.canB)
                }

                SectionHeading(title: "设备状态")
                CardBox {
                    ForEach(Array(rows.enumerated()), id: \.offset) { idx, r in
                        if idx > 0 { Divider() }
                        InfoRow(title: r.0, value: r.1)
                    }
                }
                Text("第三方自研车载硬件配套工具，非特斯拉官方产品")
                    .font(.caption2).foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 4)
            }
            .padding(16)
        }
    }
}

// MARK: - 我的

struct MineView: View {
    @EnvironmentObject var ble: BleManager
    @Environment(\.colorScheme) private var scheme
    @State private var showWifiOnce = false
    @State private var showWifi = false
    @State private var showReboot = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("我的 · 2CAN").font(.system(size: 26, weight: .bold))
                    Spacer()
                    PillTag(text: ble.authed ? "已连接" : "未连接", active: ble.authed)
                }
                StatusBanner()

                SectionHeading(title: "当前设备", actionTitle: ble.connected ? "断开 >" : "管理 >") {
                    if ble.connected { ble.disconnect() }
                    else { ble.startScan() }
                }
                CardBox {
                    Text(ble.deviceName.isEmpty ? "T2CAN 设备" : ble.deviceName)
                        .font(.system(size: 21, weight: .bold))
                    Text("Tesla Model 3 / Y · \(ble.authed ? "已连接" : ble.connState)")
                        .font(.caption).foregroundColor(.secondary)
                    Divider()
                    InfoRow(title: "固件版本", value: ble.status.fw)
                    Divider()
                    InfoRow(title: "通信协议", value: "V1 · BLE")
                }

                SectionHeading(title: "体验与连接")
                CardBox {
                    if ble.discovered.isEmpty {
                        Button {
                            ble.startScan()
                        } label: {
                            HStack {
                                Image(systemName: "bluetooth")
                                Text(ble.isScanning ? "扫描中…" : "扫描 T2CAN 蓝牙设备")
                                Spacer()
                                Image(systemName: "chevron.right").font(.caption)
                            }
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(AppTheme.accent)
                        }.buttonStyle(.plain)
                    } else {
                        ForEach(ble.discovered) { d in
                            Button {
                                ble.connect(d.peripheral)
                            } label: {
                                HStack {
                                    Image(systemName: "bluetooth")
                                    Text(d.name)
                                    Spacer()
                                    Text("连接 >").font(.caption)
                                }
                                .font(.system(size: 15, weight: .semibold))
                            }.buttonStyle(.plain)
                            Divider()
                        }
                    }
                    Divider()
                    HStack {
                        Text("鉴权口令").font(.system(size: 14))
                        Spacer()
                        TextField("12345678", text: $ble.password)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 140)
                            .keyboardType(.asciiCapable)
                            .autocapitalization(.none)
                            .disableAutocorrection(true)
                    }
                    Divider()
                    Toggle("上车回到前台自动重连", isOn: $ble.autoConnect)
                        .font(.system(size: 14))
                        .tint(AppTheme.accent)
                }

                SectionHeading(title: "Wi-Fi 与 OTA")
                CardBox {
                    Text("停车后开启临时热点，在系统 Wi-Fi 中加入设备网络。用 Safari 打开热点网关地址，进入固件升级页，选择对应硬件的 OTA 文件。保持供电，重启后重新连接并核对版本。")
                        .font(.caption).foregroundColor(.secondary)
                    Text("临时 Wi-Fi 需要下次设备重启才恢复 BLE。永久模式需在网页手动切回。操作会中断蓝牙。")
                        .font(.caption).foregroundColor(.orange)
                    Button {
                        showWifiOnce = true
                    } label: {
                        Text("临时开启 Wi-Fi").font(.system(size: 15, weight: .bold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .foregroundColor(.white)
                            .background(AppTheme.accent).cornerRadius(10)
                    }.buttonStyle(.plain)
                    Button {
                        showWifi = true
                    } label: {
                        Text("切换至长期 Wi-Fi").font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .foregroundColor(.primary)
                            .background(AppTheme.inner(scheme)).cornerRadius(10)
                    }.buttonStyle(.plain)
                    Button {
                        showReboot = true
                    } label: {
                        Text("重启 ESP32").font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .foregroundColor(.primary)
                            .background(AppTheme.inner(scheme)).cornerRadius(10)
                    }.buttonStyle(.plain)
                    Text("2CAN 无挡位与车速信号，切换 Wi-Fi 或重启前请自行确认已安全停车。")
                        .font(.caption2).foregroundColor(.secondary)
                }

                SectionHeading(title: "连接日志", actionTitle: "重新读取 >") { ble.requestStatus() }
                CardBox {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 3) {
                            ForEach(ble.logs.suffix(40), id: \.self) { l in
                                Text(l).font(.caption2).foregroundColor(.secondary).textSelection(.enabled)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(minHeight: 130, maxHeight: 200)
                }

                CardBox {
                    Text("隐私与帮助").font(.system(size: 15, weight: .bold))
                    Text("绑定信息和上次状态仅存本机。密码仅用于当次认证与前台断线恢复。离线时请检查设备供电和手机蓝牙权限，蓝牙不能唤醒已休眠的板子。设备改名、改密和恢复设置请使用 Wi-Fi 网页。")
                        .font(.caption2).foregroundColor(.secondary)
                }
                Text("第三方自研车载硬件配套工具，非特斯拉官方产品")
                    .font(.caption2).foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            .padding(16)
        }
        .alert("临时开启 Wi-Fi？", isPresented: $showWifiOnce) {
            Button("取消", role: .cancel) {}
            Button("确认") { ble.switchToWifiOnce() }
        } message: { Text("设备将重启并临时开启 192.168.4.1 热点，下次重启恢复蓝牙。") }
        .alert("切换至长期 Wi-Fi？", isPresented: $showWifi) {
            Button("取消", role: .cancel) {}
            Button("确认") { ble.switchToWifi() }
        } message: { Text("设备将重启并持续开启 Wi-Fi，需在网页手动切回蓝牙模式。") }
        .alert("重启 ESP32？", isPresented: $showReboot) {
            Button("取消", role: .cancel) {}
            Button("确认", role: .destructive) { ble.rebootDevice() }
        }
    }
}

// MARK: - 主视图 + 底部四栏导航

struct ContentView: View {
    @EnvironmentObject var ble: BleManager
    @Environment(\.scenePhase) private var scenePhase
    @State private var tab = 0

    var body: some View {
        TabView(selection: $tab) {
            HomeView(tab: $tab).tabItem {
                Label("首页", systemImage: "car")
            }.tag(0)
            FunctionView().tabItem {
                Label("功能", systemImage: "slider.horizontal.3")
            }.tag(1)
            DataView().tabItem {
                Label("数据", systemImage: "waveform.path.ecg")
            }.tag(2)
            MineView().tabItem {
                Label("我的", systemImage: "gearshape")
            }.tag(3)
        }
        .accentColor(AppTheme.accent)
        .onChange(of: scenePhase) { phase in
            ble.setSceneActive(phase == .active)
        }
    }
}
