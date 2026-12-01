// Trim + scale + re-encode (H.264, no audio, fast-start) without ffmpeg.
// trans.swift <input> <output.mp4> <start:dur[,start:dur...]> <outWidth> <kbps> <maxFps> [posterPath.jpg]
import AVFoundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let a = CommandLine.arguments
let input = URL(fileURLWithPath: a[1])
let output = URL(fileURLWithPath: a[2])
// segments: "start:dur,start:dur" — concatenated in order
let segs: [(Double, Double)] = a[3].split(separator: ",").map { s in
  let p = s.split(separator: ":"); return (Double(p[0])!, Double(p[1])!)
}
let outW = Int(a[4])!
let kbps = Int(a[5])!
let maxFps = Double(a[6])!
let poster: URL? = a.count > 7 ? URL(fileURLWithPath: a[7]) : nil

try? FileManager.default.removeItem(at: output)
let asset = AVURLAsset(url: input)
let sem = DispatchSemaphore(value: 0)
var track: AVAssetTrack!
var natural = CGSize.zero
var fps: Float = 0
Task {
  track = try await asset.loadTracks(withMediaType: .video).first!
  natural = try await track.load(.naturalSize)
  fps = try await track.load(.nominalFrameRate)
  sem.signal()
}
sem.wait()

var w = min(outW, Int(natural.width))
w -= w % 2
var h = Int((Double(w) * Double(natural.height) / Double(natural.width)).rounded())
h -= h % 2
print("source \(Int(natural.width))x\(Int(natural.height)) @\(fps)fps -> \(w)x\(h) \(kbps)kbps, segments \(segs)")

let writer = try AVAssetWriter(outputURL: output, fileType: .mp4)
writer.shouldOptimizeForNetworkUse = true
let wIn = AVAssetWriterInput(mediaType: .video, outputSettings: [
  AVVideoCodecKey: AVVideoCodecType.h264,
  AVVideoWidthKey: w,
  AVVideoHeightKey: h,
  AVVideoCompressionPropertiesKey: [
    AVVideoAverageBitRateKey: kbps * 1000,
    AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
    AVVideoMaxKeyFrameIntervalDurationKey: 2.0,
    AVVideoAllowFrameReorderingKey: true,
    AVVideoExpectedSourceFrameRateKey: Int(min(Double(fps), maxFps)),
  ] as [String: Any],
])
wIn.expectsMediaDataInRealTime = false
writer.add(wIn)
writer.startWriting()
writer.startSession(atSourceTime: .zero)

var kept = 0
var offset = 0.0          // output time where the current segment starts
var lastOut = -1.0
let minGap = 1.0 / maxFps - 0.002
for (start, dur) in segs {
  let reader = try AVAssetReader(asset: asset)
  reader.timeRange = CMTimeRange(start: CMTime(seconds: start, preferredTimescale: 600),
                                 duration: CMTime(seconds: dur, preferredTimescale: 600))
  let rOut = AVAssetReaderTrackOutput(track: track, outputSettings: [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange,
    kCVPixelBufferWidthKey as String: w,
    kCVPixelBufferHeightKey as String: h,
  ])
  reader.add(rOut)
  reader.startReading()
  while let sb = rOut.copyNextSampleBuffer() {
    let s = CMSampleBufferGetPresentationTimeStamp(sb).seconds - start
    if s < 0 { continue }
    let t = offset + s
    if lastOut >= 0 && t - lastOut < minGap { continue }
    lastOut = t
    var timing = CMSampleTimingInfo(duration: .invalid,
                                    presentationTimeStamp: CMTime(seconds: t, preferredTimescale: 600),
                                    decodeTimeStamp: .invalid)
    var out: CMSampleBuffer?
    CMSampleBufferCreateCopyWithNewTiming(allocator: nil, sampleBuffer: sb, sampleTimingEntryCount: 1,
                                          sampleTimingArray: &timing, sampleBufferOut: &out)
    while !wIn.isReadyForMoreMediaData { usleep(2000) }
    if let out, wIn.append(out) { kept += 1 }
  }
  offset = lastOut + 1.0 / Double(max(fps, 1))
}
wIn.markAsFinished()
let fin = DispatchSemaphore(value: 0)
writer.finishWriting { fin.signal() }
fin.wait()
if writer.status != .completed { print("WRITER ERROR: \(String(describing: writer.error))"); exit(1) }
let size = (try? FileManager.default.attributesOfItem(atPath: output.path)[.size] as? Int) ?? 0
print("wrote \(output.lastPathComponent): \(kept) frames, \(size / 1024) KB")

if let poster {
  let gen = AVAssetImageGenerator(asset: AVURLAsset(url: output))
  gen.requestedTimeToleranceBefore = .zero
  gen.requestedTimeToleranceAfter = .zero
  let img = try gen.copyCGImage(at: .zero, actualTime: nil)
  let dest = CGImageDestinationCreateWithURL(poster as CFURL, UTType.jpeg.identifier as CFString, 1, nil)!
  CGImageDestinationAddImage(dest, img, [kCGImageDestinationLossyCompressionQuality: 0.72] as CFDictionary)
  CGImageDestinationFinalize(dest)
  let ps = (try? FileManager.default.attributesOfItem(atPath: poster.path)[.size] as? Int) ?? 0
  print("poster \(poster.lastPathComponent): \(ps / 1024) KB")
}
