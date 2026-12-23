import Foundation
import CoreBluetooth
import CryptoKit
import Combine

// MARK: - 设备实时状态

struct DeviceStatus {
    var fw: String = "-"
    var name: String = "-"
    var heap: Int = 0
    var up: Int = 0
    var canA: Bool = false
    var canB: Bool = false
    var tlssc: Bool = false
    var restore: Bool = false
    var alc: Bool = false
    var blink: Bool = false
    var hw3: Bool = false
    var swhSup: Bool = false
    var swh: Int = -1
    var swhStk: String = "-"
    var swhRx: Int = 0
    var swhTx: Int = 0
    var swhDc: Int = 0
    var cfgTx: Int = 0
    var rsh: [Int] = [-1, -1, -1]
    var rshStk: [Int] = [-1, -1, -1]
    var rshRx: Int = 0
    var rshTx: Int = 0
    var r331Ok: Int = 0
    var r331Rx: Int = 0
    var bms: Bool = false
    var full: Double = 0
    var bol: Double = 0
    var rem: Double = 0
    var buf: Double = 0
    var dMv: Int = 0
    var cMax: Double = 0
    var cMin: Double = 0
    var tMax: Double = 0
    var tMin: Double = 0
    var soc: Double = 0
    var v: Double = 0
    var kw: Double = 0
}

// MARK: - BLE 管理器（CoreBluetooth 直连，无需任何浏览器）

final class BleManager: NSObject, ObservableObject {
    static let svcUUID = CBUUID(string: "6e400001-b5a3-f393-e0a9-e50e24dcca9e")
    static let rxUUID  = CBUUID(string: "6e400002-b5a3-f393-e0a9-e50e24dcca9e")
    static let txUUID  = CBUUID(string: "6e400003-b5a3-f393-e0a9-e50e24dcca9e")

    struct DiscoveredDevice: Identifiable {
        let id: UUID
        let name: String
        let peripheral: CBPeripheral
    }

    @Published var discovered: [DiscoveredDevice] = []
    @Published var isScanning = false
    @Published var connected = false
    @Published var authed = false
    @Published var connState = "未连接"
    @Published var deviceName = ""
    @Published var status = DeviceStatus()
    @Published var voltageSamples: [Double] = []
    @Published var logs: [String] = []
    @Published var password: String {
        didSet { UserDefaults.standard.set(password, forKey: "t2can_pin") }
    }
    @Published var savedDeviceId: String? {
        didSet { UserDefaults.standard.set(savedDeviceId, forKey: "t2can_device_id") }
    }
    @Published var autoConnect: Bool {
        didSet { UserDefaults.standard.set(autoConnect, forKey: "t2can_auto") }
    }

    private var central: CBCentralManager!
    private var peripheral: CBPeripheral?
    private var rxChar: CBCharacteristic?
    private var txChar: CBCharacteristic?
    private var notifyBuffer = ""
    private var commandQueue: [String] = []
    private var writing = false
    private var autoConnectWork: DispatchWorkItem?
    private var sceneActive = true

    override init() {
        password = UserDefaults.standard.string(forKey: "t2can_pin") ?? "12345678"
        savedDeviceId = UserDefaults.standard.string(forKey: "t2can_device_id")
        autoConnect = (UserDefaults.standard.object(forKey: "t2can_auto") as? Bool) ?? true
        super.init()
        central = CBCentralManager(delegate: self, queue: .main)
    }

    func log(_ s: String) {
        let ts = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        logs.append("[\(ts)] \(s)")
        if logs.count > 120 { logs.removeFirst(logs.count - 120) }
    }

    // MARK: 扫描（仅手动触发，不在后台扫描，避免干扰车辆蓝牙解锁）

    func startScan() {
        guard central.state == .poweredOn else {
            log("蓝牙未开启或不可用 (\(central.state.rawValue))")
            return
        }
        disconnect(explicit: false)
        discovered.removeAll()
        isScanning = true
        connState = "扫描中…"
        // 只扫 Nordic UART 服务，不扫全部设备
        central.scanForPeripherals(withServices: [BleManager.svcUUID], options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
        log("开始扫描 T2CAN…")
    }

    func stopScan() {
        if isScanning {
            central.stopScan()
            isScanning = false
            if !connected { connState = "未连接" }
        }
    }

    // MARK: 连接 / 断开

    func connect(_ p: CBPeripheral) {
        stopScan()
        disconnect(explicit: false)
        peripheral = p
        p.delegate = self
        connState = "连接中…"
        log("连接 \(p.name ?? p.identifier.uuidString) …")
        central.connect(p, options: [CBConnectPeripheralOptionNotifyOnDisconnectionKey: true])
    }

    func disconnect(explicit: Bool = true) {
        autoConnectWork?.cancel()
        autoConnectWork = nil
        stopScan()
        commandQueue.removeAll()
        writing = false
        notifyBuffer = ""
        connected = false
        authed = false
        if let p = peripheral {
            central.cancelPeripheralConnection(p)
            peripheral = nil
        }
        rxChar = nil
        txChar = nil
        connState = "未连接"
        deviceName = ""
        if explicit { log("已断开，暂停自动重连") }
    }

    // MARK: 上车回到前台：错峰 2 秒静默自动重连

    func setSceneActive(_ active: Bool) {
        sceneActive = active
        if active { scheduleAutoConnect(2.0) }
        else { autoConnectWork?.cancel() }
    }

    func scheduleAutoConnect(_ delay: TimeInterval) {
        autoConnectWork?.cancel()
        guard sceneActive, autoConnect, !connected, !isScanning,
              let id = savedDeviceId,
              let uuid = UUID(uuidString: id) else { return }
        let work = DispatchWorkItem { [weak self] in
            guard let self = self, !self.connected, !self.isScanning else { return }
            let ids = self.central.retrievePeripherals(withIdentifiers: [uuid])
            if let p = ids.first {
                self.log("自动重连上次设备…")
                self.connect(p)
            }
        }
        autoConnectWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    // MARK: 命令发送（串行写队列）

    func send(_ cmd: String) {
        guard connected else { return }
        commandQueue.append(cmd)
        flushQueue()
    }

    private func flushQueue() {
        guard !writing, connected, let p = peripheral, let rx = rxChar else { return }
        guard !commandQueue.isEmpty else { return }
        let cmd = commandQueue.removeFirst()
        writing = true
        p.writeValue(Data(cmd.utf8), for: rx, type: .withResponse)
    }

    //  heating 命令封装
    func setSteeringHeat(_ cmd: String) { send("SWHEAT=" + cmd) }
    func setRearHeat(zone: String, mode: String) { send("RSEAT=" + zone + ":" + mode) }
    func setFeature(key: String, on: Bool) { send(key + (on ? "1" : "0")) }
    func setTlsscRestore(_ on: Bool) { send("RESTORE=" + (on ? "1" : "0")) }
    func switchToWifi() { send("WIFI") }
    func switchToWifiOnce() { send("WIFI_ONCE") }
    func rebootDevice() { send("REBOOT") }
    func requestStatus() { send("STATUS") }

    // MARK: 通知分包拼接 + JSON 解析

    private func onChunk(_ data: Data) {
        guard let chunk = String(data: data, encoding: .utf8) else { return }
        notifyBuffer += chunk
        while let nl = notifyBuffer.firstIndex(of: "\n") {
            let line = String(notifyBuffer[..<nl]).trimmingCharacters(in: .whitespacesAndNewlines)
            notifyBuffer.removeSubrange(notifyBuffer.startIndex...nl)
            if !line.isEmpty { handleLine(line) }
        }
        if notifyBuffer.count > 8192 { notifyBuffer = "" }
    }

    private func handleLine(_ line: String) {
        guard let data = line.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }

        let auth = (obj["auth"] as? Int) ?? 0
        if auth == 0 {
            if let err = obj["err"] as? String {
                if err == "bad_pin" {
                    log("口令错误，还可尝试 \((obj["left"] as? Int) ?? 0) 次")
                } else if err == "locked" {
                    log("鉴权锁定 \((obj["sec"] as? Int) ?? 60) 秒")
                }
            }
            if let nonce = obj["nonce"] as? String {
                let payload = nonce + ":" + password
                let digest = SHA256.hash(data: Data(payload.utf8))
                let hex = digest.map { String(format: "%02x", $0) }.joined()
                send("AUTH=" + hex)
                log("发送鉴权响应…")
            }
            return
        }

        if !authed {
            authed = true
            connState = "已连接 · 已鉴权"
            log("鉴权成功，开始实时控制")
        }

        let i = { (k: String) -> Int in (obj[k] as? Int) ?? 0 }
        let d = { (k: String) -> Double in (obj[k] as? Double) ?? 0 }
        var s = DeviceStatus()
        s.fw = (obj["fw"] as? String) ?? "-"
        s.name = (obj["name"] as? String) ?? "-"
        deviceName = s.name
        s.heap = i("heap")
        s.up = i("up")
        s.canA = i("canA") == 1
        s.canB = i("canB") == 1
        s.tlssc = i("tlssc") == 1
        s.restore = i("restore") == 1
        s.alc = i("alc") == 1
        s.blink = i("blink") == 1
        s.hw3 = i("hw3") == 1
        s.swhSup = i("swhSup") == 1
        s.swh = i("swh")
        s.swhStk = (obj["swhStk"] as? String) ?? "-"
        s.swhRx = i("swhRx")
        s.swhTx = i("swhTx")
        s.swhDc = i("swhDc")
        s.cfgTx = i("cfgTx")
        if let arr = obj["rsh"] as? [Int], arr.count >= 3 {
            s.rsh = Array(arr.prefix(3))
        }
        if let arr = obj["rshStk"] as? [Int], arr.count >= 3 {
            s.rshStk = Array(arr.prefix(3))
        }
        s.rshRx = i("rshRx")
        s.rshTx = i("rshTx")
        s.r331Ok = i("r331Ok")
        s.r331Rx = i("r331Rx")
        s.bms = i("bms") == 1
        s.full = d("full")
        s.bol = d("bol")
        s.rem = d("rem")
        s.buf = d("buf")
        s.dMv = i("dMv")
        s.cMax = d("cMax")
        s.cMin = d("cMin")
        s.tMax = d("tMax")
        s.tMin = d("tMin")
        s.soc = d("soc")
        s.v = d("v")
        s.kw = d("kw")
        status = s
        if s.v > 0 {
            voltageSamples.append(s.v)
            if voltageSamples.count > 12 { voltageSamples.removeFirst(voltageSamples.count - 12) }
        }
    }
}

// MARK: - CBCentralManagerDelegate

extension BleManager: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            log("蓝牙已就绪")
            scheduleAutoConnect(2.0)
        case .poweredOff:
            connState = "蓝牙未开启"
            log("蓝牙未开启")
        default:
            log("蓝牙状态: \(central.state.rawValue)")
        }
    }

    func centralManager(_ central: CBCentralManager,
                        didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any],
                        rssi RSSI: NSNumber) {
        let name = peripheral.name ?? (advertisementData[CBAdvertisementDataLocalNameKey] as? String) ?? "T2CAN"
        if discovered.contains(where: { $0.id == peripheral.identifier }) { return }
        discovered.append(DiscoveredDevice(id: peripheral.identifier, name: name, peripheral: peripheral))
        log("发现设备: \(name)")
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        connected = true
        authed = false
        connState = "鉴权中…"
        deviceName = peripheral.name ?? "T2CAN"
        savedDeviceId = peripheral.identifier.uuidString
        peripheral.discoverServices([BleManager.svcUUID])
    }

    func centralManager(_ central: CBCentralManager,
                        didFailToConnect peripheral: CBPeripheral,
                        error: Error?) {
        connected = false
        connState = "连接失败"
        log("连接失败: \(error?.localizedDescription ?? "未知")")
        scheduleAutoConnect(5.0)
    }

    func centralManager(_ central: CBCentralManager,
                        didDisconnectPeripheral peripheral: CBPeripheral,
                        error: Error?) {
        connected = false
        authed = false
        rxChar = nil
        txChar = nil
        commandQueue.removeAll()
        writing = false
        notifyBuffer = ""
        connState = "未连接"
        log("BLE 已断开")
        // 前台静默退避重连，不后台扫描
        scheduleAutoConnect(4.0)
    }
}

// MARK: - CBPeripheralDelegate

extension BleManager: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        if let error = error { log("发现服务失败: \(error.localizedDescription)"); return }
        guard let svc = peripheral.services?.first(where: { $0.uuid == BleManager.svcUUID }) else {
            log("未找到 Nordic UART 服务")
            return
        }
        peripheral.discoverCharacteristics([BleManager.rxUUID, BleManager.txUUID], for: svc)
    }

    func peripheral(_ peripheral: CBPeripheral,
                    didDiscoverCharacteristicsFor service: CBService,
                    error: Error?) {
        if let error = error { log("发现特征失败: \(error.localizedDescription)"); return }
        for c in service.characteristics ?? [] {
            if c.uuid == BleManager.rxUUID { rxChar = c }
            if c.uuid == BleManager.txUUID {
                txChar = c
                peripheral.setNotifyValue(true, for: c)
            }
        }
    }

    func peripheral(_ peripheral: CBPeripheral,
                    didUpdateNotificationStateFor characteristic: CBCharacteristic,
                    error: Error?) {
        if let error = error { log("开启通知失败: \(error.localizedDescription)"); return }
        if characteristic.isNotifying {
            log("请求鉴权 nonce…")
            send("HELLO")
        }
    }

    func peripheral(_ peripheral: CBPeripheral,
                    didWriteValueFor characteristic: CBCharacteristic,
                    error: Error?) {
        writing = false
        if let error = error {
            log("写入失败: \(error.localizedDescription)")
            commandQueue.removeAll()
        }
        flushQueue()
    }

    func peripheral(_ peripheral: CBPeripheral,
                    didUpdateValueFor characteristic: CBCharacteristic,
                    error: Error?) {
        if let error = error { log("读取通知失败: \(error.localizedDescription)"); return }
        if let data = characteristic.value { onChunk(data) }
    }
}
