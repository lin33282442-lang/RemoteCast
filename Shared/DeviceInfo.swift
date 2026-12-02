import Foundation
import UIKit

enum DeviceInfo {
    static var name: String { UIDevice.current.name }
    static var model: String { UIDevice.current.model }
    static var osVersion: String { UIDevice.current.systemVersion }
    static var udid: String { UIDevice.current.identifierForVendor?.uuidString ?? "unknown" }

    static func helloJSON(width: Int, height: Int, config: CastConfig) -> Data {
        let object: [String: Any] = [
            "app": "RemoteCast",
            "ver": 1,
            "deviceName": name,
            "model": model,
            "os": osVersion,
            "udid": udid,
            "width": width,
            "height": height,
            "fps": config.fps,
            "quality": config.quality,
            "bitrate": config.bitrate
        ]
        return (try? JSONSerialization.data(withJSONObject: object, options: [])) ?? Data()
    }
}
