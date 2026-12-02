import Foundation

/// 主 App 与广播扩展共享的配置，通过 App Group UserDefaults 传递
struct CastConfig: Codable {
    var serverIP: String = "192.168.1.100"
    var serverPort: Int = 8899
    var quality: String = "hd"   // low / sd / hd / uhd
    var fps: Int = 30
    var includeAudio: Bool = false

    private static let groupID = "group.com.remotecast.app"
    private static let storageKey = "cast.config.v1"

    static func load() -> CastConfig {
        guard let defaults = UserDefaults(suiteName: groupID),
              let data = defaults.data(forKey: storageKey),
              let config = try? JSONDecoder().decode(CastConfig.self, from: data) else {
            return CastConfig()
        }
        return config
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self),
              let defaults = UserDefaults(suiteName: CastConfig.groupID) else { return }
        defaults.set(data, forKey: CastConfig.storageKey)
        defaults.synchronize()
    }

    /// 目标码率 (bps)
    var bitrate: Int {
        switch quality {
        case "low":  return 800_000
        case "sd":   return 1_500_000
        case "uhd":  return 4_000_000
        default:     return 2_500_000
        }
    }

    /// 相对分辨率缩放
    var scale: Double {
        switch quality {
        case "low": return 0.5
        case "sd":  return 0.7
        default:    return 1.0
        }
    }
}
