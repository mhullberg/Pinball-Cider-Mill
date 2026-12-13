import AppKit
import AVFoundation

let w = 1280, h = 720
func image(_ file:String) -> CGImage {
    let src = CGImageSourceCreateWithURL(URL(fileURLWithPath:file+".png") as CFURL,nil)!
    return CGImageSourceCreateImageAtIndex(src,0,nil)!
}
let cartridge = image("Export")
let space = CGColorSpaceCreateDeviceRGB()
func color(_ rgb:Int, _ a:Double=1) -> CGColor {
    CGColor(colorSpace:space,components:[Double(rgb>>16)/255,Double((rgb>>8)&255)/255,Double(rgb&255)/255,a])!
}
func ease(_ v:Double)->Double { let x = min(max(v,0),1); return x*x*(3-2*x) }
func frame(_ c:CGContext, _ bg:CGImage, _ mill:Bool, _ t:Double) {
    let full = CGRect(x:0,y:0,width:w,height:h)
    c.draw(bg,in:full)
    func disc(_ x:Double,_ y:Double,_ r:Double,_ col:CGColor) {
        c.setFillColor(col);c.fillEllipse(in:CGRect(x:x-r,y:y-r,width:r*2,height:r*2))
    }
    func glow(_ x:Double,_ y:Double,_ r:Double,_ rgb:Int,_ a:Double){
        let g = CGGradient(colorsSpace:space,colors:[color(rgb,a),color(rgb,0)] as CFArray,locations:nil)!
        let p = CGPoint(x:x,y:y)
        c.saveGState();c.setBlendMode(.plusLighter)
        c.drawRadialGradient(g,startCenter:p,startRadius:0,endCenter:p,endRadius:r,options:[])
        c.restoreGState()
    }
    func wheel(_ x:Double,_ y:Double,_ r:Double,_ angle:Double) {
        c.saveGState(); c.translateBy(x:x,y:y); c.scaleBy(x:r*0.83,y:r);c.rotate(by:angle)
        for i in 0..<32 {
            c.rotate(by:Double.pi/16)
            c.setFillColor(color(0x63330c));c.fill(CGRect(x:-0.055,y:0.82,width:0.11,height:0.18))
            c.setFillColor(color(0xffbf44));c.fill(CGRect(x:-0.045,y:0.82,width:0.09,height:0.16))
            c.setFillColor(color(0xffedac));c.fill(CGRect(x:-0.045,y:0.96,width:0.09,height:0.024))
            if i%4==0 {
                c.setFillColor(color(0x8c4207)); c.fill(CGRect(x:-0.075,y:0,width:0.15,height:0.84))
                c.setFillColor(color(0xffbc36)); c.fill(CGRect(x:-0.05,y:0,width:0.065,height:0.84))
            }
        }
        for (size,width,rgb) in [(0.83,0.13,0x7b3306),(0.84,0.08,0xe99822),(0.88,0.015,0xffecaf),(0.79,0.012,0xffd250)] {
            c.setStrokeColor(color(rgb));c.setLineWidth(width);c.strokeEllipse(in:CGRect(x:-size,y:-size,width:size*2,height:size*2))
        }
        disc(0,0,0.29,color(0x442004));disc(0,0,0.24,color(0xffc54a));disc(0,0,0.19,color(0x6d3509));disc(0,0,0.1,color(0xffdf86))
        c.restoreGState()
    }
    if mill {
        let angle = 2*t + 0.7*t*t
        for side in [-1.0,1.0] {
            let x = 640+side*517
            wheel(x,237,145,side*angle)
            glow(x-32,310,88,0xffb639,0.48)
            for i in 0..<28 {
                let age = (t+Double(i)*0.143).truncatingRemainder(dividingBy:0.48)
                let sx = 640+side*(225+sin(Double(i)*31)*140*age)
                let sy = 148+age*(210+120*cos(Double(i)*14))-650*age*age
                glow(sx,sy,6,0xffaa13,0.92);disc(sx,sy,1.6,color(0xfffacc))
            }
        }
        for i in 0..<3 {
            let u = (t*0.91+Double(i)/3).truncatingRemainder(dividingBy:1)
            let x = 633+7*sin(u*6), y = 425-207*u*u
            let r = 21+5*u
            disc(x,y,r,color(0x8e0412));disc(x-2,y+3,r*0.87,color(0xd41910))
            disc(x-8,y+12,5,color(0xffebbe))
            c.setFillColor(color(0xa0d633));c.fillEllipse(in:CGRect(x:x,y:y+r-3,width:16,height:8))
        }
    } else {
        let path:[(Double,Double)] = [(780,198),(300,482),(1005,613),(1110,469),(431,191),(258,510),(785,198)]
        for k in 0...14 {
            let p = max(0,t-Double(k)*0.009)*1.7
            let i = Int(p)%6, u = p-floor(p)
            let x = path[i].0*(1-u)+path[i+1].0*u
            let y = path[i].1*(1-u)+path[i+1].1*u+115*u*(1-u)
            glow(x,y,46,0x47deff,0.55-Double(k)*0.034)
            if k==0 {
                glow(path[i].0,path[i].1,142,0xffb535,pow(1-u,6))
                disc(x,y,25,color(0x001426));disc(x,y+2,23,color(0x9cb7ce))
                disc(x-3,y+8,16,color(0x293c52));disc(x-10,y+13,9,color(0xffffff))
                disc(x+12,y-12,5,color(0xffeca8))
            }
        }
    }
    let a = ease((t-(mill ? 3.4:2.8))/0.75)
    if a>0 {
        c.setFillColor(color(0x00101b,a*0.86));c.fill(full)
        c.setAlpha(a)
        if mill {
            let y = 294-260*(1-a)
            glow(640,y+155,360,0x008f9d,0.55)
            c.draw(cartridge,in:CGRect(x:465,y:y,width:350,height:350))
        }
        func title(_ s:String,_ size:Double,_ y:Double,_ rgb:Int,_ tracking:Double) {
            let text = NSAttributedString(string:s,attributes:[.font:NSFont(name:"AvenirNext-Heavy",size:size)!, .kern:tracking,.foregroundColor:NSColor(cgColor:color(rgb))!])
            let line = CTLineCreateWithAttributedString(text)
            c.textPosition = CGPoint(x:640-CTLineGetTypographicBounds(line,nil,nil,nil)/2,y:y-40*(1-a))
            CTLineDraw(line,c)
        }
        title(mill ? "ROM READY" : "PINBALL CIDER MILL",mill ? 72:87,mill ? 190:335,0xffedc4,1)
        title(mill ? "APPLE MULTIBALL  /  N64  /  .Z64" : "APPLE MULTIBALL",23,mill ? 130:268,0xffbb38,7)
    }
}
for mill in [false,true] {
    let name = mill ? "ROM-Reveal" : "Opening"
    let bg = image(mill ? "Apple-Multiball":"Silver-Multiball")
    let url = URL(fileURLWithPath:name+"-PCM.mp4")
    let writer = try AVAssetWriter(outputURL:url,fileType:.mp4)
    let input = AVAssetWriterInput(mediaType:.video,outputSettings:[AVVideoCodecKey:AVVideoCodecType.h264,AVVideoWidthKey:w,AVVideoHeightKey:h,AVVideoCompressionPropertiesKey:[AVVideoAverageBitRateKey:11000000]])
    let adapter = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput:input,sourcePixelBufferAttributes:[kCVPixelBufferPixelFormatTypeKey as String:kCVPixelFormatType_32BGRA,kCVPixelBufferWidthKey as String:w,kCVPixelBufferHeightKey as String:h])
    writer.add(input)
    guard writer.startWriting() else {fatalError(String(describing:writer.error))}
    writer.startSession(atSourceTime:.zero)
    for n in 0..<(mill ? 195:165) {
        while !input.isReadyForMoreMediaData {
            if writer.status != .writing {fatalError(String(describing:writer.error))}
            Thread.sleep(forTimeInterval:0.005)
        }
        autoreleasepool {
            var b:CVPixelBuffer?
            CVPixelBufferPoolCreatePixelBuffer(nil,adapter.pixelBufferPool!,&b)
            CVPixelBufferLockBaseAddress(b!,[])
            let ctx = CGContext(data:CVPixelBufferGetBaseAddress(b!),width:w,height:h,bitsPerComponent:8,bytesPerRow:CVPixelBufferGetBytesPerRow(b!),space:space,bitmapInfo:CGImageAlphaInfo.premultipliedFirst.rawValue|CGBitmapInfo.byteOrder32Little.rawValue)!
            frame(ctx,bg,mill,Double(n)/30)
            CVPixelBufferUnlockBaseAddress(b!,[])
            precondition(adapter.append(b!,withPresentationTime:CMTime(value:Int64(n),timescale:30)))
        }
    }
    input.markAsFinished()
    let done = DispatchSemaphore(value:0)
    writer.finishWriting { done.signal() }
    done.wait()
    print(name,writer.status.rawValue,writer.error as Any)
}
