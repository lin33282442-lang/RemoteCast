import Foundation
import CoreMedia
import CoreVideo
import VideoToolbox

/// 将 ReplayKit 送来的 CVPixelBuffer 编码为 Annex-B H.264 并回调输出
final class H264Encoder {

    private var session: VTCompressionSession?
    private let onPacket: (Data, Bool, CMTime) -> Void  // (Annex-B data, isKeyFrame, PTS)
    private let bitrate: Int
    private let fps: Int

    init(width: Int, height: Int, bitrate: Int, fps: Int, onPacket: @escaping (Data, Bool, CMTime) -> Void) {
        self.bitrate = bitrate
        self.fps = fps
        self.onPacket = onPacket

        var newSession: VTCompressionSession?
        let status = VTCompressionSessionCreate(
            allocator: nil,
            width: Int32(width),
            height: Int32(height),
            codecType: kCMVideoCodecType_H264,
            encoderSpecification: nil,
            imageBufferAttributes: nil,
            compressedDataAllocator: nil,
            outputCallback: Self.outputCallback,
            refcon: Unmanaged.passUnretained(self).toOpaque(),
            compressionSessionOut: &newSession
        )
        guard status == noErr, let session = newSession else {
            NSLog("[RemoteCast] VTCompressionSessionCreate 失败: \(status)")
            return
        }
        self.session = session

        VTSessionSetProperty(session, key: kVTCompressionPropertyKey_RealTime, value: kCFBooleanTrue)
        VTSessionSetProperty(session, key: kVTCompressionPropertyKey_ProfileLevel, value: kVTProfileLevel_H264_Main_AutoLevel)
        VTSessionSetProperty(session, key: kVTCompressionPropertyKey_AverageBitRate, value: bitrate as CFNumber)
        VTSessionSetProperty(session, key: kVTCompressionPropertyKey_ExpectedFrameRate, value: fps as CFNumber)
        VTSessionSetProperty(session, key: kVTCompressionPropertyKey_MaxKeyFrameInterval, value: Int32(fps * 2) as CFNumber)
        VTSessionSetProperty(session, key: kVTCompressionPropertyKey_AllowFrameReordering, value: kCFBooleanFalse)
        VTCompressionSessionPrepareToEncodeFrames(session)
    }

    deinit {
        if let session { VTCompressionSessionInvalidate(session) }
    }

    func encode(_ pixelBuffer: CVPixelBuffer, presentationTime: CMTime) {
        guard let session else { return }
        VTCompressionSessionEncodeFrame(
            session,
            imageBuffer: pixelBuffer,
            presentationTimeStamp: presentationTime,
            duration: .invalid,
            frameProperties: nil,
            sourceFrameRefcon: nil,
            infoFlagsOut: nil
        )
    }

    // MARK: - 编码回调

    private static let outputCallback: VTCompressionOutputCallback = { refcon, _, status, _, sampleBuffer in
        guard let refcon, status == noErr, let sampleBuffer else { return }
        let encoder = Unmanaged<H264Encoder>.fromOpaque(refcon).takeUnretainedValue()
        encoder.handleEncoded(sampleBuffer: sampleBuffer)
    }

    private func handleEncoded(sampleBuffer: CMSampleBuffer) {
        let keyFrame = Self.isKeyFrame(sampleBuffer)

        var parameterSets = Data()
        if keyFrame, let description = CMSampleBufferGetFormatDescription(sampleBuffer) {
            parameterSets = Self.parameterSets(from: description)
        }

        guard let annexB = Self.annexBData(from: sampleBuffer, parameterSets: parameterSets, prependParameters: keyFrame) else {
            return
        }
        let pts = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
        onPacket(annexB, keyFrame, pts)
    }

    // MARK: - 工具

    private static func isKeyFrame(_ sampleBuffer: CMSampleBuffer) -> Bool {
        guard let attachments = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: false) as? [NSDictionary],
              let first = attachments.first else { return false }
        // 没有 kCMSampleAttachmentKey_NotSync 即为同步帧 (IDR)
        return first[kCMSampleAttachmentKey_NotSync as String] as? Bool != true
    }

    /// 从 CMVideoFormatDescription 取 SPS/PPS，转成 Annex-B
    private static func parameterSets(from description: CMVideoFormatDescription) -> Data {
        var result = Data()
        var count: Int = 0
        let status = CMVideoFormatDescriptionGetH264ParameterSetAtIndex(
            description, parameterSetIndex: 0,
            parameterSetPointerOut: nil, parameterSetSizeOut: nil,
            parameterSetCountOut: &count, nalUnitHeaderLengthOut: nil
        )
        guard status == noErr else { return result }

        for index in 0..<count {
            var pointer: UnsafePointer<UInt8>?
            var size: Int = 0
            let s = CMVideoFormatDescriptionGetH264ParameterSetAtIndex(
                description, parameterSetIndex: index,
                parameterSetPointerOut: &pointer, parameterSetSizeOut: &size,
                parameterSetCountOut: nil, nalUnitHeaderLengthOut: nil
            )
            guard s == noErr, let pointer, size > 0 else { continue }
            result.append(contentsOf: [0x00, 0x00, 0x00, 0x01])
            result.append(pointer, count: size)
        }
        return result
    }

    /// VideoToolbox 输出为 4 字节长度前缀 (AVCC)，转换为 00 00 00 01 起始码 (Annex-B)
    private static func annexBData(from sampleBuffer: CMSampleBuffer, parameterSets: Data, prependParameters: Bool) -> Data? {
        guard let blockBuffer = CMSampleBufferGetDataBuffer(sampleBuffer) else { return nil }

        var totalLength: Int = 0
        var baseAddress: UnsafeMutablePointer<Int8>?
        let status = CMBlockBufferGetDataPointer(
            blockBuffer, atOffset: 0,
            lengthAtOffsetOut: nil, totalLengthOut: &totalLength,
            dataPointerOut: &baseAddress
        )
        guard status == noErr, let baseAddress, totalLength > 4 else { return nil }

        var result = Data()
        if prependParameters { result.append(parameterSets) }

        var offset = 0
        while offset + 4 <= totalLength {
            var nalLengthBigEndian: UInt32 = 0
            memcpy(&nalLengthBigEndian, baseAddress.advanced(by: offset), 4)
            let nalLength = Int(nalLengthBigEndian.bigEndian)
            guard nalLength > 0, offset + 4 + nalLength <= totalLength else { break }

            result.append(contentsOf: [0x00, 0x00, 0x00, 0x01])
            let nalStart = baseAddress.advanced(by: offset + 4).assumingMemoryBound(to: UInt8.self)
            result.append(nalStart, count: nalLength)
            offset += 4 + nalLength
        }

        return result.isEmpty ? nil : result
    }
}
