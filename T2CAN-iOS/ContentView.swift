import SwiftUI

// MARK: - 通用分段按钮（仿 192.168.4.1 网页 5 格加热控件）

struct SegmentButtons: View {
    let titles: [String]
    let selection: Int
    let action: (Int) -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<titles.count, id: \.self) { idx in
                Button {
                    action(idx)
                } label: {
                    Text(titles[idx])
                        .font(.system(size: 12, weight: .semibold))
                        .frame(maxWidth: .infinity, minHeight: 38)
                        .foregroundColor(selection == idx ? .white : .primary)
                        .background(selection == idx ? Color.accentColor : (scheme == .dark ? Color(.systemGray5) : Color(.systemGray6)))
                        .cornerRadius(8)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct Card<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        VStack(alignment: .leading, spacing: 8) { content }
            .padding(14)
            .background(scheme == .dark ? Color(.systemGray6) : .white)
            .cornerRadius(14)
            .shadow(color: .black.opacity(scheme == .dark ? 0 : 0.05), radius: 6, x: 0, y: 2)
    }
}

// MARK: - 主页

struct HomeView: View {
    @EnvironmentObject var ble: BleManager
    private let featNames = ["TLSSC", "非高速 ALC", "自动转向灯", "HW3"]
    private let featKeys  = ["TLSSC=", "ALC=", "BLINK=", "HW3="]
    private let featVals: [KeyPath<DeviceStatus, Bool>] = [
        \DeviceStatus.tlssc, \DeviceStatus.alc, \DeviceStatus.blink, \DeviceStatus.hw3
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("TESLA 解锁")
                        .font(.system(size: 13, weight: .bold))
                        .tracking(2)
                    Spacer()
                    Circle().fill(ble.authed ? Color.green : .red).frame(width: 8, height: 8)
                    Text(ble.authed ? (ble.deviceName.isEmpty ? "在线" : ble.deviceName) : ble.connState)
                        .font(.caption).foregroundColor(.secondary)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(ble.authed ? "已连接" : "未连接")
                        .font(.system(size: 34, weight: .semibold))
                        .foregroundColor(ble.authed ? .green : .primary)
                    Text(ble.authed ? "蓝牙直连 · 实时控制" : "上车后打开 App 自动重连 2CAN")
                        .font(.caption).foregroundColor(.secondary)
                }
                .padding(.top, 4)

                HStack(spacing: 8) {
                    MetricCell(title: "SOC", value: String(format: "%.1f%%", ble.status.soc))
                    MetricCell(title: "电压", value: String(format: "%.1fV", ble.status.v))
                    MetricCell(title: "功率", value: String(format: "%.1fkW", ble.status.kw))
                }

                Card {
                    Text("快捷功能").font(.caption).foregroundColor(.secondary)
                    ForEach(0..<4, id: \.self) { i in
                        HStack {
                            Text(featNames[i]).font(.system(size: 14))
                            Spacer()
                            Button {
                                let cur = ble.status[keyPath: featVals[i]]
                                ble.setFeature(key: featKeys[i], on: !cur)
                            } label: {
                                Text(ble.status[keyPath: featVals[i]] ? "开" : "关")
                                    .font(.caption.bold())
                                    .frame(width: 46, height: 26)
                                    .foregroundColor(.white)
                                    .background(ble.status[keyPath: featVals[i]] ? Color.green : Color.gray)
                                    .cornerRadius(13)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.vertical, 4)
                        if i < 3 { Divider() }
                    }
                }

                Card {
                    Text("车辆总线").font(.caption).foregroundColor(.secondary)
                    HStack {
                        Label("CAN A (BODY)", systemImage: "circle.fill")
                            .font(.caption).foregroundColor(ble.status.canA ? .green : .red)
                        Spacer()
                        Label("CAN B (CHASSIS)", systemImage: "circle.fill")
                            .font(.caption).foregroundColor(ble.status.canB ? .green : .red)
                    }
                    Text(String(format: "固件 %@  ·  剩余 %.2f kWh  ·  运行 %d s",
                                ble.status.fw, ble.status.rem, ble.status.up))
                        .font(.caption2).foregroundColor(.secondary)
                }
            }
            .padding(16)
        }
    }
}

struct MetricCell: View {
    let title: String
    let value: String
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        VStack(spacing: 4) {
            Text(title).font(.caption2).foregroundColor(.secondary)
            Text(value).font(.system(size: 17, weight: .semibold))
        }
        .frame(maxWidth: .infinity, minHeight: 66)
        .background(scheme == .dark ? Color(.systemGray6) : .white)
        .cornerRadius(12)
    }
}

// MARK: - 加热页

struct HeatView: View {
    @EnvironmentObject var ble: BleManager
    private let swNames = ["原厂", "关闭", "自动", "1 档", "2 档"]
    private let swCmds  = ["STOCK", "OFF", "AUTO", "LOW", "HIGH"]
    private let rNames  = ["原厂", "关", "1 档", "2 档", "3 档"]
    private let rCmds   = ["S", "0", "1", "2", "3"]
    private let zones   = ["后排左", "后排中", "后排右"]
    private let zCodes  = ["L", "C", "R"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Card {
                    Text("方向盘加热 · 0x294").font(.headline)
                    Text("支持: \(ble.status.swhSup ? "是" : "否")  ·  原车: \(ble.status.swhStk)  ·  发送: \(ble.status.swhTx) / cfg \(ble.status.cfgTx)")
                        .font(.caption2).foregroundColor(.secondary)
                    SegmentButtons(titles: swNames, selection: ble.status.swh) { idx in
                        ble.setSteeringHeat(swCmds[idx])
                        ble.log("方向盘加热 → \(swNames[idx])")
                    }
                }

                Card {
                    Text("后排座椅加热 · 0x273").font(.headline)
                    ForEach(0..<3, id: \.self) { z in
                        Text(zones[z]).font(.caption).foregroundColor(.secondary)
                        SegmentButtons(titles: rNames, selection: ble.status.rsh[z]) { idx in
                            ble.setRearHeat(zone: zCodes[z], mode: rCmds[idx])
                            ble.log("\(zones[z]) → \(rNames[idx])")
                        }
                    }
                    Text("三座一起设").font(.caption).foregroundColor(.secondary)
                        .padding(.top, 4)
                    SegmentButtons(titles: rNames, selection: -1) { idx in
                        ble.setRearHeat(zone: "ALL", mode: rCmds[idx])
                        ble.log("后排全部 → \(rNames[idx])")
                    }
                }
            }
            .padding(16)
        }
        .navigationTitle("加热控制")
    }
}

// MARK: - 设置页

struct SettingsView: View {
    @EnvironmentObject var ble: BleManager
    @State private var showWifiConfirm = false
    @State private var showRebootConfirm = false
    @State private var showRestoreConfirm = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Card {
                    Text("蓝牙连接").font(.headline)
                    if ble.discovered.isEmpty {
                        Button("扫描设备") { ble.startScan() }
                            .buttonStyle(.borderedProminent)
                    } else {
                        ForEach(ble.discovered) { d in
                            Button(d.name) { ble.connect(d.peripheral) }
                                .frame(maxWidth: .infinity)
                                .buttonStyle(.bordered)
                        }
                        Button("重新扫描") { ble.startScan() }
                            .font(.caption)
                    }
                    HStack {
                        Text("鉴权口令").font(.caption)
                        TextField("12345678", text: $ble.password)
                            .textFieldStyle(.roundedBorder)
                            .keyboardType(.asciiCapable)
                            .autocapitalization(.none)
                            .disableAutocorrection(true)
                    }
                    Toggle("上车回到前台自动重连", isOn: $ble.autoConnect)
                        .font(.caption)
                    if ble.connected {
                        Button("断开连接") { ble.disconnect() }
                            .font(.caption).foregroundColor(.red)
                    }
                }

                Card {
                    Text("服务模式 · 恢复 TLSSC").font(.headline)
                    Text("当前：\(ble.status.restore ? "已开启" : "关闭")")
                        .font(.caption).foregroundColor(.secondary)
                    HStack {
                        Text("恢复 TLSSC 覆盖")
                            .font(.system(size: 14))
                        Spacer()
                        Button(ble.status.restore ? "关闭" : "开启") {
                            if ble.status.restore {
                                ble.setTlsscRestore(false)
                                ble.log("恢复 TLSSC → 关闭")
                            } else {
                                showRestoreConfirm = true
                            }
                        }
                        .font(.caption.bold())
                        .frame(width: 52, height: 26)
                        .foregroundColor(.white)
                        .background(ble.status.restore ? Color.red : Color.gray)
                        .cornerRadius(13)
                    }
                    Text("仅当前车型支持时生效；TLSSC 恢复覆盖可能导致封禁，请谨慎开启。")
                        .font(.caption2).foregroundColor(.red.opacity(0.85))
                }

                Card {
                    Text("设备维护").font(.headline)
                    Button("切 Wi-Fi 模式（OTA 升级用）") { showWifiConfirm = true }
                        .buttonStyle(.bordered)
                    Button("重启设备") { showRebootConfirm = true }
                        .buttonStyle(.bordered)
                        .foregroundColor(.red)
                    Text("硬件兜底：长按 BOOT 键 2 秒可强制切回 Wi-Fi")
                        .font(.caption2).foregroundColor(.secondary)
                }

                Card {
                    Text("连接日志").font(.headline)
                    ScrollView {
                        VStack(alignment: .leading, spacing: 3) {
                            ForEach(ble.logs.suffix(30), id: \.self) { l in
                                Text(l).font(.caption2).foregroundColor(.secondary)
                                    .textSelection(.enabled)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(minHeight: 140, maxHeight: 220)
                }

                Text("仅限台架测试与研究用途，请勿在公共道路使用")
                    .font(.caption2).foregroundColor(.secondary)
            }
            .padding(16)
        }
        .navigationTitle("设置")
        .alert("切换到 Wi-Fi 模式？", isPresented: $showWifiConfirm) {
            Button("取消", role: .cancel) {}
            Button("确认") { ble.switchToWifi() }
        } message: { Text("设备将重启并开启 192.168.4.1 热点") }
        .alert("重启 T2CAN 设备？", isPresented: $showRebootConfirm) {
            Button("取消", role: .cancel) {}
            Button("确认", role: .destructive) { ble.rebootDevice() }
        }
        .alert("确认开启「恢复 TLSSC」？", isPresented: $showRestoreConfirm) {
            Button("取消", role: .cancel) {}
            Button("确认开启", role: .destructive) {
                ble.setTlsscRestore(true)
                ble.log("恢复 TLSSC → 开启")
            }
        } message: {
            Text("TLSSC 恢复覆盖可能导致车辆封禁，仅限研究用途。确认已了解风险？")
        }
    }
}

// MARK: - 主视图 + 底部三栏导航

struct ContentView: View {
    @EnvironmentObject var ble: BleManager
    @Environment(\.scenePhase) private var scenePhase
    @State private var tab = 0

    var body: some View {
        TabView(selection: $tab) {
            HomeView().tabItem {
                Label("主页", systemImage: "house")
            }.tag(0)
            HeatView().tabItem {
                Label("加热", systemImage: "flame")
            }.tag(1)
            SettingsView().tabItem {
                Label("设置", systemImage: "gearshape")
            }.tag(2)
        }
        .accentColor(.green)
        .onChange(of: scenePhase) { phase in
            ble.setSceneActive(phase == .active)
        }
    }
}
