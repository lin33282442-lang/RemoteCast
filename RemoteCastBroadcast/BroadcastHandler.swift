import Foundation
import ReplayKit
import CoreMedia
import CoreVideo

/// 广播上传扩展：采集屏幕 -> 编码 -> 发送到 PC
class BroadcastHandler: RPBroadcastSampleHandler {

    private var sender: CastSender?
    private var encoder: H264Encoder?
    private let videoQueue = DispatchQueue(label: "com.remotecast.video", qos: .userInitiated)
    private var config = CastConfig.load()
    private var helloSent = false

    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        NSLog("[RemoteCast] 广播开始")

        config = CastConfig.load()
        let client = CastSender(host: config.serverIP, port: config.serverPort)
        client.onStateChange = { message in
            NSLog("[RemoteCast] \(message)")
        }
        client.connect()
        sender = client
        helloSent = false
    }

    override func broadcastPaused() {
        // 系统暂停广播（例如来电），保持连接
    }

    override func broadcastResumed() {
        // 恢复后下一个关键帧会重新带 SPS/PPS
    }

    override func broadcastFinished() {
        sender?.send(type: .goodbye, payload: Data("broadcast finished".utf8))
        sender?.disconnect()
        sender = nil
        encoder = nil
        helloSent = false
        NSLog("[RemoteCast] 广播结束")
    }

    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        switch sampleBufferType {
        case .video:
            guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

            // 必须在回调线程内保留，异步队列使用后再释放
            CVPixelBufferRetain(pixelBuffer)
            let pts = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)

            videoQueue.async { [weak self] in
                guard let self else {
                    CVPixelBufferRelease(pixelBuffer)
                    return
                }
                self.handleVideo(pixelBuffer: pixelBuffer, pts: pts)
                CVPixelBufferRelease(pixelBuffer)
            }

        case .audioApp, .audioMic:
            // v1 仅视频；如需音频可在 HELLO 声明后追加 AUDIO 包
            break

        @unknown default:
            break
        }
    }

    private func handleVideo(pixelBuffer: CVPixelBuffer, pts: CMTime) {
        if encoder == nil {
            let width = CVPixelBufferGetWidth(pixelBuffer)
            let height = CVPixelBufferGetHeight(pixelBuffer)
            encoder = H264Encoder(
                width: width,
                height: height,
                bitrate: config.bitrate,
                fps: config.fps,
                onPacket: { [weak self] data, keyFrame, encodedPTS in
                    self?.sendVideo(data, keyFrame: keyFrame, pts: encodedPTS)
                }
            )
        }

        if !helloSent {
            let width = CVPixelBufferGetWidth(pixelBuffer)
            let height = CVPixelBufferGetHeight(pixelBuffer)
            let json = DeviceInfo.helloJSON(width: width, height: height, config: config)
            sender?.send(type: .hello, payload: json)
            helloSent = true
        }

        encoder?.encode(pixelBuffer, presentationTime: pts)
    }

    private func sendVideo(_ data: Data, keyFrame: Bool, pts: CMTime) {
        let milliseconds = UInt64(max(0, pts.seconds * 1000))
        sender?.send(
            type: .video,
            flags: keyFrame ? 0x01 : 0,
            payload: data,
            timestampMs: milliseconds
        )
    }
}
