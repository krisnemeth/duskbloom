import AVFoundation
import CoreVideo
import ImageIO
import Metal

/// Renders a seamlessly looping H.264 video of a preset, for the website:
/// `Duskbloom --video <out.mp4> <preset> [seconds [style [width height]]]`.
///
/// The animation never repeats, so the loop is made by crossfading: the
/// last `crossfade` seconds blend into the first frame, so the video's end
/// meets its start exactly.
enum VideoExport {
    static func render(engine: Engine, preset: Preset, to url: URL, seconds: Double = 12,
                       width: Int = 1728, height: Int = 1116, fps: Int = 30, crossfade: Double = 2,
                       speed: Double = 1.5, style: Style = .clean) throws {
        try? FileManager.default.removeItem(at: url)
        let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: width,
            AVVideoHeightKey: height,
            AVVideoColorPropertiesKey: [
                AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2,
                AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
                AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2,
            ],
            AVVideoCompressionPropertiesKey: [
                // 3.5 Mbit/s at the default size, less for smaller videos
                AVVideoAverageBitRateKey: 3_500_000 * width * height / (1728 * 1116),
                AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
                AVVideoMaxKeyFrameIntervalKey: fps * 2,
            ],
        ])
        input.expectsMediaDataInRealTime = false
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: width,
            kCVPixelBufferHeightKey as String: height,
        ])
        writer.add(input)
        guard writer.startWriting() else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
        writer.startSession(atSourceTime: .zero)

        let size = CGSize(width: width, height: height)
        let placement = Placement(canvas: size)
        let frameCount = Int(seconds * Double(fps))
        let fadeFrames = Int(crossfade * Double(fps))
        let start = 40.0 // a point in the animation that opens well
        func clock(_ frame: Int) -> Double { start + Double(frame) / Double(fps) * Uniforms.timeSpeed * speed }
        func pixels(_ frame: Int) -> [UInt8]? {
            let u = Uniforms(t: clock(frame), palette: preset.palette, placement: placement,
                             drawable: size, pxPerPt: 1, style: style)
            guard let (texture, _) = engine.renderOffscreen(u, width: width, height: height) else { return nil }
            var bytes = [UInt8](repeating: 0, count: width * height * 4)
            texture.getBytes(&bytes, bytesPerRow: width * 4, from: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0)
            return bytes
        }

        for frame in 0..<frameCount {
            guard var bytes = pixels(frame) else { throw CocoaError(.fileWriteUnknown) }
            // Over the last frames, blend towards the frames just before the
            // start, so the last frame leads straight into the first.
            let intoFade = frame - (frameCount - fadeFrames)
            if intoFade >= 0, let lead = pixels(intoFade - fadeFrames) {
                let w = Float(intoFade + 1) / Float(fadeFrames + 1)
                let s = w * w * (3 - 2 * w)
                for i in 0..<bytes.count {
                    bytes[i] = UInt8((Float(bytes[i]) * (1 - s) + Float(lead[i]) * s).rounded())
                }
            }
            while !input.isReadyForMoreMediaData { Thread.sleep(forTimeInterval: 0.002) }
            guard let pool = adaptor.pixelBufferPool else { throw CocoaError(.fileWriteUnknown) }
            var buffer: CVPixelBuffer?
            CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer)
            guard let buffer else { throw CocoaError(.fileWriteUnknown) }
            CVPixelBufferLockBaseAddress(buffer, [])
            let base = CVPixelBufferGetBaseAddress(buffer)!.assumingMemoryBound(to: UInt8.self)
            let rowBytes = CVPixelBufferGetBytesPerRow(buffer)
            bytes.withUnsafeBufferPointer { src in
                for row in 0..<height {
                    (base + row * rowBytes).update(from: src.baseAddress! + row * width * 4, count: width * 4)
                }
            }
            CVPixelBufferUnlockBaseAddress(buffer, [])
            adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: CMTimeScale(fps)))
        }
        input.markAsFinished()
        let done = DispatchSemaphore(value: 0)
        writer.finishWriting { done.signal() }
        done.wait()
        if writer.status != .completed { throw writer.error ?? CocoaError(.fileWriteUnknown) }

        // The first frame as a poster image, shown while the video loads.
        let first = Uniforms(t: clock(0), palette: preset.palette, placement: placement,
                             drawable: size, pxPerPt: 1, style: style)
        if let image = Snapshot.render(engine: engine, uniforms: first, width: width, height: height),
           let destination = CGImageDestinationCreateWithURL(
               url.deletingPathExtension().appendingPathExtension("jpg") as CFURL, "public.jpeg" as CFString, 1, nil) {
            CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary)
            CGImageDestinationFinalize(destination)
        }
    }
}
