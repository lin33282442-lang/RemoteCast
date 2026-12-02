import Foundation

/// RemoteCast 包类型
enum CastPacketType: UInt8 {
    case hello   = 0x01
    case video   = 0x02
    case audio   = 0x03
    case ping    = 0x04
    case pong    = 0x05
    case goodbye = 0x06
}

/// 包头部定义：24 字节，大端序
enum CastProtocol {
    static let magic: [UInt8] = [0x52, 0x43, 0x50, 0x31] // "RCP1"
    static let version: UInt8 = 1
    static let headerLength = 24

    /// 构造完整数据包（头部 + payload）
    static func packet(
        type: CastPacketType,
        flags: UInt8 = 0,
        payload: Data,
        sequence: UInt32,
        timestampMs: UInt64
    ) -> Data {
        var data = Data(capacity: headerLength + payload.count)
        data.append(contentsOf: magic)
        data.append(version)
        data.append(type.rawValue)
        data.append(flags)
        data.append(0) // reserved
        appendBE(UInt32(payload.count), to: &data)
        appendBE(sequence, to: &data)
        appendBE(timestampMs, to: &data)
        data.append(payload)
        return data
    }

    private static func appendBE<T: FixedWidthInteger>(_ value: T, to data: inout Data) {
        var big = value.bigEndian
        withUnsafeBytes(of: &big) { data.append(contentsOf: $0) }
    }
}
