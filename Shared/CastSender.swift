import Foundation
import Network

/// 基于 Network.framework 的 TCP 发送器，主 App 与广播扩展共用
final class CastSender {
    private let host: String
    private let port: UInt16
    private let queue = DispatchQueue(label: "com.remotecast.net", qos: .userInitiated)
    private var connection: NWConnection?
    private var sequence: UInt32 = 0

    private(set) var isConnected = false
    var onStateChange: ((String) -> Void)?

    init(host: String, port: Int) {
        self.host = host
        self.port = UInt16(truncatingIfNeeded: port)
    }

    func connect() {
        let endpoint = NWEndpoint.hostPort(
            host: NWEndpoint.Host(host),
            port: NWEndpoint.Port(integerLiteral: port)
        )
        let conn = NWConnection(to: endpoint, using: .tcp)

        conn.stateUpdateHandler = { [weak self, weak conn] state in
            guard let self else { return }
            switch state {
            case .ready:
                self.isConnected = true
                self.onStateChange?("已连接 \(self.host):\(self.port)")
                if let conn { self.receiveLoop(on: conn) }
            case .failed(let error):
                self.isConnected = false
                self.onStateChange?("连接失败: \(error.localizedDescription)")
            case .cancelled:
                self.isConnected = false
                self.onStateChange?("连接已断开")
            default:
                self.onStateChange?("连接状态: \(state)")
            }
        }

        self.connection = conn
        conn.start(queue: queue)
    }

    func disconnect() {
        isConnected = false
        connection?.cancel()
        connection = nil
    }

    /// 发送一个完整数据包
    func send(type: CastPacketType, flags: UInt8 = 0, payload: Data = Data(), timestampMs: UInt64 = 0) {
        guard isConnected, let connection else { return }
        sequence &+= 1
        let packet = CastProtocol.packet(
            type: type,
            flags: flags,
            payload: payload,
            sequence: sequence,
            timestampMs: timestampMs
        )
        connection.send(content: packet, completion: .contentProcessed { [weak self] error in
            if let error, let self {
                self.onStateChange?("发送失败: \(error.localizedDescription)")
            }
        })
    }

    /// 持续读取以感知服务端断开
    private func receiveLoop(on connection: NWConnection) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 4096) { [weak self] _, _, isComplete, error in
            guard let self else { return }
            if isComplete || error != nil {
                self.isConnected = false
                self.onStateChange?("服务端已断开")
                return
            }
            self.receiveLoop(on: connection)
        }
    }
}
