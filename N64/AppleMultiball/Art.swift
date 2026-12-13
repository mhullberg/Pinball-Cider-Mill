// Build the two static RGBA5551 screens for the cartridge, in scanline order.
import AppKit
import CoreText

let size = 4
let rgb = CGColorSpaceCreateDeviceRGB()
let ctx = CGContext(data:nil,width:320*size,height:240*size,bitsPerComponent:8,bytesPerRow:0,space:rgb,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.scaleBy(x:4,y:4)
ctx.translateBy(x:0,y:240)
ctx.scaleBy(x:1,y:-1)
let ink=0x03111e, cream=0xfff2c6, gold=0xffb52e, mint=0x51ffec
func color(_ c:Int, _ a:Double=1)->CGColor {
    CGColor(colorSpace:rgb,components:[Double(c>>16)/255,Double((c>>8)&255)/255,Double(c&255)/255,a])!
}
func panel(_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ r:Double,_ c:Int,_ alpha:Double=1){
    ctx.setFillColor(color(c,alpha))
    ctx.addPath(CGPath(roundedRect:CGRect(x:x,y:y,width:w,height:h),cornerWidth:r,cornerHeight:r,transform:nil))
    ctx.fillPath()
}
func oval(_ x:Double,_ y:Double,_ r:Double,_ c:Int){
    ctx.setFillColor(color(c));ctx.fillEllipse(in:CGRect(x:x-r,y:y-r,width:2*r,height:2*r))
}
func stroke(_ pts:[(Double,Double)],_ w:Double,_ c:Int){
    ctx.setStrokeColor(color(c));ctx.setLineWidth(w);ctx.setLineCap(.round);ctx.setLineJoin(.round)
    ctx.addLines(between:pts.map{CGPoint(x:$0.0,y:$0.1)});ctx.strokePath()
}
func rail(_ p:[(Double,Double)],_ w:Double=5){
    stroke(p,w+3,0x010912);stroke(p,w+1,0x96371c);stroke(p,w,0xed8a22)
    stroke(p.map{($0.0,$0.1-0.65)},w*0.43,0xffe682)
    stroke(p.map{($0.0,$0.1-1)},0.55,0xffffff)
}
func title(_ s:String,_ x:Double,_ y:Double,_ sz:Double,_ c:Int,_ name:String="AvenirNext-Heavy",_ kern:Double=0){
    let f=NSFont(name:name,size:sz) ?? NSFont.boldSystemFont(ofSize:sz)
    let a=NSAttributedString(string:s,attributes:[.font:f,.kern:kern,.foregroundColor:NSColor(cgColor:color(c))!])
    let l=CTLineCreateWithAttributedString(a)
    ctx.saveGState();ctx.translateBy(x:x,y:y);ctx.scaleBy(x:1,y:-1)
    ctx.textMatrix = .identity
    ctx.textPosition=CGPoint(x:-CTLineGetTypographicBounds(l,nil,nil,nil)/2,y:0)
    CTLineDraw(l,ctx);ctx.restoreGState()
}
func art(_ name:String,_ rect:CGRect){
    let url=URL(fileURLWithPath:"../../Brand/PCM/"+name+".png")
    let im=CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithURL(url as CFURL,nil)!,0,nil)!
    ctx.saveGState();ctx.translateBy(x:0,y:2*rect.midY);ctx.scaleBy(x:1,y:-1)
    ctx.draw(im,in:rect);ctx.restoreGState()
}
func save(_ name:String){
    let p=ctx.data!.assumingMemoryBound(to:UInt8.self)
    var bytes=Data()
    for y in 0..<240 {
        for x in 0..<320 {
            var col=1
            for c in 0..<3 {
                var total=0
                for j in 0..<4 {
                    for i in 0..<4 {total += Int(p[(4*y+j)*ctx.bytesPerRow+16*x+4*i+c])}
                }
                col |= min(31,(total+32)/128) << (11-5*c)
            }
            bytes.append(UInt8(col>>8));bytes.append(UInt8(col&255))
        }
    }
    try! bytes.write(to:URL(fileURLWithPath:"build/"+name+".bin"))
}

art("Apple-Multiball",CGRect(x:-53,y:0,width:426,height:240))
panel(0,0,320,240,0,0x001321,0.20)
panel(31,35,258,105,24,0x001222,0.94)
panel(33,37,254,101,22,gold)
panel(35,39,250,97,20,0x051b2c)
title("PINBALL CIDER MILL",160,55,10,mint,"AvenirNext-Bold",1.7)
for y in [3.0,0] {
    title("APPLE",160,97+y,51,y>0 ? 0x9c210c:cream,"AvenirNext-HeavyItalic",-2)
    title("MULTIBALL",160,127+y,35,y>0 ? 0xb12512:gold,"AvenirNext-HeavyItalic",-1)
}
panel(33,189,254,42,11,ink,0.95)
title("L + R   FLIPPERS     /     D-PAD   NUDGE",160,222,8,cream)
save("splash")

panel(0,0,320,240,0,ink)
art("Silver-Multiball",CGRect(x:-55,y:0,width:430,height:240))
panel(0,0,320,240,0,ink,0.65)
for x in [6.0,254] {
    panel(x,8,60,224,9,0xaa571a)
    panel(x+1,9,58,222,8,0xffcc5c)
    panel(x+2,10,56,220,7,0x031324)
    for y in [18.0,222] { for u in [x+8,x+52]{oval(u,y,2,0xbb7626);oval(u-0.4,y-0.4,1,cream)} }
}
art("App",CGRect(x:15,y:21,width:42,height:42))
title("APPLE",36,76,13,cream,"AvenirNext-HeavyItalic")
title("MULTIBALL",36,86,8.7,gold,"AvenirNext-HeavyItalic")
title("SCORE",36,111,8,mint,"AvenirNext-Bold",1)
title("WAVE",36,157,8,mint,"AvenirNext-Bold",1)
title("P C M",36,209,9,gold)
title("CIDER",284,37,12,cream)
title("METER",284,48,9,gold)
title("LIGHT",284,142,8,cream)
title("ALL 3",284,151,8,cream)
title("BONUS",284,187,8,mint)
title("500",284,201,14,gold)
for x in [68.0,249] {panel(x,0,3,240,0,0xfdb434)}
panel(71,0,178,240,0,0x071427)
panel(78,9,164,211,32,0x073544)
for r in stride(from:80.0,through:20,by:-7){
    ctx.setStrokeColor(color(0x0c4a54));ctx.setLineWidth(0.7)
    ctx.strokeEllipse(in:CGRect(x:160-r,y:95-r,width:2*r,height:2*r))
}
for y in stride(from:25.0,to:186,by:8){
    for x in stride(from:88.0,to:238,by:8){oval(x,y,0.48,0x228080)}
}
for s in [-1.0,1.0] {
    func mirror(_ p:[(Double,Double)])->[(Double,Double)]{p.map{(160+s*($0.0-160),$0.1)}}
    rail(mirror([(160,11),(212,11),(240,39),(240,144),(230,166),(194,190)]))
    rail(mirror([(218,126),(204,149),(218,157),(218,126)]),3)
    stroke(mirror([(214,138),(210,148),(214,151)]),2,mint)
    rail(mirror([(213,11),(239,37)]),3)
    for i in 0..<6 {
        let p=mirror([(225,68+Double(i)*8)])[0]
        oval(p.0,p.1,2,0x082030);oval(p.0,p.1,1,0x00dfeb)
    }
    for y in [24.0,42,60,78,96,114,132,150,168,186,204] {oval(160+86*s,y,1.6,0x925c20)}
}
title("C I D E R",160,136,10,0x348585)
title("M I L L",160,146,8,0x348585)
for i in 0..<3 {
    let x=[120.0,200,160][i], y=[63.0,63,98][i]
    for (r,col) in [(19.0,0x022131),(17.5,0xd98929),(16.0,0x181e29),(14.0,0x49fffe),(12.5,0x0b1b32),(11.0,0xc72720),(9.5,0xff5534),(8.0,0x960c20)]{oval(x,y,r,col)}
    title("100",x,y+2.6,8,cream)
}
for i in 0..<2 {
    let x=i==0 ? 110.0:210.0
    oval(x,214,20,0x72371a);oval(x,214,18,0x151328)
}
panel(134,215,52,28,5,0x762a0e)
for i in 0..<10 {panel(136+5*Double(i),218,4,20,1,i%2==0 ? 0xcb6321:0xab4711)}
for y in [215.0,230] {rail([(135,y),(185,y)],3)}
title("PRESS",160,227,8,cream)
save("table")
