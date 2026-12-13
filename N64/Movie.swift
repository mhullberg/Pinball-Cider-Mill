import AVFoundation
let raw=try FileHandle(forReadingFrom:URL(fileURLWithPath:"build/test/play.bgra"))
let url=URL(fileURLWithPath:"PCM-Gameplay.mp4")
let writer=try AVAssetWriter(outputURL:url,fileType:.mp4)
let input=AVAssetWriterInput(mediaType:.video,outputSettings:[AVVideoCodecKey:AVVideoCodecType.h264,AVVideoWidthKey:640,AVVideoHeightKey:480,AVVideoCompressionPropertiesKey:[AVVideoAverageBitRateKey:4500000]])
let adapter=AVAssetWriterInputPixelBufferAdaptor(assetWriterInput:input,sourcePixelBufferAttributes:[kCVPixelBufferPixelFormatTypeKey as String:kCVPixelFormatType_32BGRA,kCVPixelBufferWidthKey as String:640,kCVPixelBufferHeightKey as String:480])
writer.add(input)
precondition(writer.startWriting())
writer.startSession(atSourceTime:.zero)
var n=0
while let data=try raw.read(upToCount:640*240*4), !data.isEmpty {
    precondition(data.count==640*240*4)
    while !input.isReadyForMoreMediaData {precondition(writer.status == .writing);Thread.sleep(forTimeInterval:0.002)}
    autoreleasepool {
        var buf:CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil,adapter.pixelBufferPool!,&buf)
        let b=buf!
        CVPixelBufferLockBaseAddress(b,[])
        let p=CVPixelBufferGetBaseAddress(b)!
        data.withUnsafeBytes { src in
            for row in 0..<480 {
                memcpy(p+row*CVPixelBufferGetBytesPerRow(b),src.baseAddress!+(row/2)*2560,2560)
            }
        }
        CVPixelBufferUnlockBaseAddress(b,[])
        precondition(adapter.append(b,withPresentationTime:CMTime(value:Int64(n),timescale:60)))
    }
    n+=1
}
input.markAsFinished()
let done=DispatchSemaphore(value:0)
writer.finishWriting { done.signal() }
done.wait()
precondition(writer.status == .completed)
print(n,"frames")
