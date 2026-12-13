import UIKit
import SpriteKit

enum ArenaArt {
    static func fish(variant:Int)->SKNode {
        let root=SKNode()
        let palette:[SKColor]=[.systemTeal,.systemOrange,.systemPink,.systemBlue,.systemYellow]
        let tint=palette[abs(variant)%palette.count]
        let scale=CGFloat(0.8+Double(abs(variant)%3)*0.16)
        root.setScale(scale)
        let shadow=SKShapeNode(ellipseOf:CGSize(width:37,height:12));shadow.fillColor = .black.withAlphaComponent(0.2)
        shadow.strokeColor = .clear;shadow.position.y = -8;root.addChild(shadow)
        let tail=SKShapeNode(path:CGPath(ellipseIn:CGRect(x:-26,y:-12,width:18,height:24),transform:nil))
        tail.fillColor=tint;tail.strokeColor = .white;tail.lineWidth=2;tail.position.x = -12
        root.addChild(tail)
        tail.run(.repeatForever(.sequence([.rotate(toAngle:-0.34,duration:0.22),.rotate(toAngle:0.34,duration:0.22)])))
        let body=SKShapeNode(ellipseOf:CGSize(width:40,height:24));body.fillColor=tint
        body.strokeColor = .white;body.lineWidth=2.5;root.addChild(body)
        let fin=SKShapeNode(ellipseOf:CGSize(width:16,height:8));fin.fillColor=tint.withAlphaComponent(0.8)
        fin.strokeColor = .white;fin.position=CGPoint(x:-4,y:12);root.addChild(fin)
        fin.run(.repeatForever(.sequence([.scaleY(to:0.5,duration:0.27),.scaleY(to:1,duration:0.27)])))
        for x in [-8.0,0.0,8.0] {
            let scale=SKShapeNode(ellipseOf:CGSize(width:6,height:5));scale.fillColor = .white.withAlphaComponent(0.35)
            scale.strokeColor = .clear;scale.position=CGPoint(x:CGFloat(x),y:CGFloat(x==0 ? -4:2));root.addChild(scale)
        }
        let eye=SKShapeNode(circleOfRadius:4);eye.fillColor = .white;eye.strokeColor = .black
        eye.position=CGPoint(x:12,y:5);root.addChild(eye)
        let pupil=SKShapeNode(circleOfRadius:1.7);pupil.fillColor = .black;pupil.strokeColor = .clear
        pupil.position.x=1;eye.addChild(pupil)
        root.run(.repeatForever(.sequence([.moveBy(x:0,y:3,duration:0.45),.moveBy(x:0,y:-3,duration:0.45)])))
        return root
    }
    static func policeOutfit(_ actor:SKNode,police:Bool){
        let uniform=SKShapeNode(rectOf:CGSize(width:18,height:19),cornerRadius:4)
        uniform.fillColor=police ? SKColor(red:0.07,green:0.18,blue:0.42,alpha:1):.white
        uniform.strokeColor = .white;uniform.lineWidth=1.3;uniform.position.y = -3
        uniform.zPosition=4;actor.addChild(uniform)
        if police {
            let badge=SKShapeNode(circleOfRadius:3);badge.fillColor = .systemYellow;badge.strokeColor = .black
            badge.position=CGPoint(x:5,y:3);uniform.addChild(badge)
            let cap=SKShapeNode(rectOf:CGSize(width:26,height:8),cornerRadius:3)
            cap.fillColor = .systemBlue;cap.strokeColor = .white;cap.position.y=27;cap.zPosition=5;actor.addChild(cap)
            let visor=SKShapeNode(rectOf:CGSize(width:33,height:3),cornerRadius:1)
            visor.fillColor = .black;visor.strokeColor = .white;visor.position.y=24;visor.zPosition=6;actor.addChild(visor)
        } else {
            for y in [-6.0,0.0,6.0] {
                let stripe=SKShapeNode(rectOf:CGSize(width:16,height:3))
                stripe.fillColor = .black;stripe.strokeColor = .clear;stripe.position.y=CGFloat(y)
                uniform.addChild(stripe)
            }
        }
        let title=SKLabelNode(text:police ? "ПОЛИЦЕЙСКИЙ":"БАНДИТ")
        title.fontName="AvenirNext-Bold";title.fontSize=9;title.fontColor = .white
        title.position.y=37;title.zPosition=8;actor.addChild(title)
    }
    static func pairPicture(_ index:Int)->SKNode {
        let root=SKNode()
        let colors:[SKColor]=[.systemRed,.systemBlue,.systemGreen,.systemYellow,.systemPurple,.systemOrange,.cyan,.systemPink,.brown,.systemTeal,.white,.magenta,.lightGray,.systemMint,.systemIndigo]
        let tint=colors[index%colors.count]
        func part(_ shape:SKShapeNode,_ x:CGFloat=0,_ y:CGFloat=0){shape.fillColor=tint;shape.strokeColor = .white;shape.lineWidth=1.5;shape.position=CGPoint(x:x,y:y);root.addChild(shape)}
        switch index {
        case 0,1,2: // fruit: apple, pear, berries
            part(SKShapeNode(ellipseOf:CGSize(width:index==1 ? 18:23,height:25)))
            let leaf=SKShapeNode(ellipseOf:CGSize(width:11,height:5));leaf.fillColor = .systemGreen;leaf.strokeColor = .white
            leaf.position=CGPoint(x:5,y:14);leaf.zRotation = .pi/4;root.addChild(leaf)
            if index==2 {for x in [-6.0,6.0] {part(SKShapeNode(circleOfRadius:6),CGFloat(x),-9)}}
        case 3,4,5: // planet, rocket, star
            if index==3 {part(SKShapeNode(circleOfRadius:11));let ring=SKShapeNode(ellipseOf:CGSize(width:31,height:10));ring.fillColor = .clear;ring.strokeColor = .white;root.addChild(ring)}
            else if index==4 {part(SKShapeNode(ellipseOf:CGSize(width:12,height:28)));part(SKShapeNode(circleOfRadius:4),0,3)}
            else {let path=CGMutablePath();for i in 0..<10 {let a=CGFloat(i) * .pi / 5 - .pi / 2,r:CGFloat=i%2==0 ? 14:7;let p=CGPoint(x:cos(a)*r,y:sin(a)*r);if i==0 {path.move(to:p)}else{path.addLine(to:p)}};path.closeSubpath();part(SKShapeNode(path:path))}
        case 6,7,8: // car, train, boat
            part(SKShapeNode(rectOf:CGSize(width:29,height:14),cornerRadius:4))
            if index==8 {part(SKShapeNode(ellipseOf:CGSize(width:27,height:7)),0,-9)}
            else {for x in [-9.0,9.0] {let wheel=SKShapeNode(circleOfRadius:4);wheel.fillColor = .black;wheel.strokeColor = .white;wheel.position=CGPoint(x:x,y:-9);root.addChild(wheel)}}
        case 9,10,11: // fish, cat, butterfly
            part(SKShapeNode(ellipseOf:CGSize(width:25,height:16)))
            if index==9 {let tail=SKShapeNode(rectOf:CGSize(width:8,height:13));tail.fillColor=tint;tail.strokeColor = .white;tail.position.x = -15;tail.zRotation = .pi/4;root.addChild(tail)}
            else if index==10 {for x in [-8.0,8.0] {part(SKShapeNode(circleOfRadius:5),CGFloat(x),9)}}
            else {for x in [-12.0,12.0] {part(SKShapeNode(ellipseOf:CGSize(width:11,height:22)),CGFloat(x),0)}}
        default: // present, key, gemstone
            if index==12 {part(SKShapeNode(rectOf:CGSize(width:25,height:24),cornerRadius:3));part(SKShapeNode(rectOf:CGSize(width:5,height:26)),0,0)}
            else if index==13 {part(SKShapeNode(circleOfRadius:8),-7,4);part(SKShapeNode(rectOf:CGSize(width:19,height:4)),7,-3)}
            else {let path=CGMutablePath();path.move(to:CGPoint(x:0,y:14));path.addLine(to:CGPoint(x:13,y:0));path.addLine(to:CGPoint(x:0,y:-14));path.addLine(to:CGPoint(x:-13,y:0));path.closeSubpath();part(SKShapeNode(path:path))}
        }
        return root
    }
    static func cover(_ index:Int,size:CGSize)->SKNode {
        let root=SKNode(),hue=CGFloat((index*17)%39)/39
        let base=SKColor(hue:hue,saturation:0.72,brightness:0.48,alpha:1)
        let card=SKShapeNode(rectOf:size,cornerRadius:14)
        card.fillColor=base;card.strokeColor = .white;card.lineWidth=3;root.addChild(card)
        for i in 0..<5 {
            let ray=SKShapeNode(rectOf:CGSize(width:10,height:size.height*1.7))
            ray.fillColor = .white.withAlphaComponent(0.07);ray.strokeColor = .clear
            ray.zRotation=CGFloat(i)*0.65;root.addChild(ray)
        }
        let prop:SKShapeNode
        switch index {
        case 5:
            let path=CGMutablePath();path.move(to:CGPoint(x:-28,y:-13))
            path.addCurve(to:CGPoint(x:23,y:7),control1:CGPoint(x:28,y:-32),control2:CGPoint(x:-20,y:25))
            prop=SKShapeNode(path:path);prop.strokeColor = .systemGreen;prop.lineWidth=15
            let head=SKShapeNode(ellipseOf:CGSize(width:23,height:18));head.fillColor = .systemGreen
            head.strokeColor = .white;head.position=CGPoint(x:23,y:7);prop.addChild(head)
            let eye=SKShapeNode(circleOfRadius:3);eye.fillColor = .white;eye.strokeColor = .black
            eye.position=CGPoint(x:28,y:12);prop.addChild(eye)
            let apple=SKShapeNode(circleOfRadius:8);apple.fillColor = .systemRed;apple.strokeColor = .white
            apple.position=CGPoint(x:-29,y:18);prop.addChild(apple)
        case 7:
            prop=SKShapeNode(rectOf:CGSize(width:25,height:38),cornerRadius:5)
            prop.fillColor = .systemRed;prop.strokeColor = .white;prop.lineWidth=3
            let fuse=SKShapeNode(rectOf:CGSize(width:4,height:13));fuse.fillColor = .brown
            fuse.position.y=24;prop.addChild(fuse)
            let spark=SKShapeNode(circleOfRadius:6);spark.fillColor = .yellow;spark.strokeColor = .orange
            spark.position=CGPoint(x:1,y:32);prop.addChild(spark)
        case 12:
            prop=SKShapeNode(rectOf:CGSize(width:55,height:45),cornerRadius:3)
            prop.fillColor = .clear;prop.strokeColor = .white;prop.lineWidth=3
            for p in [CGPoint(x:-12,y:9),CGPoint(x:7,y:-5),CGPoint(x:18,y:14)] {
                let wall=SKShapeNode(rectOf:CGSize(width:25,height:5),cornerRadius:2)
                wall.fillColor = .cyan;wall.strokeColor = .white;wall.position=p;prop.addChild(wall)
            }
            let explorer=SKShapeNode(circleOfRadius:6);explorer.fillColor = .systemYellow
            explorer.position=CGPoint(x:-19,y:-12);prop.addChild(explorer)
        case 0,2,4,19,27,28:
            prop=SKShapeNode(rectOf:CGSize(width:45,height:24),cornerRadius:7)
            prop.fillColor=SKColor.players[index%4]
            for x in [-17.0,17.0] {for y in [-15.0,15.0] {
                let wheel=SKShapeNode(circleOfRadius:5);wheel.fillColor = .black;wheel.strokeColor = .white
                wheel.position=CGPoint(x:x,y:y);prop.addChild(wheel)
            }}
        case 17:
            prop=SKShapeNode(circleOfRadius:8);prop.fillColor = .white;prop.strokeColor = .cyan;prop.lineWidth=2
            for sign in [-1.0,1.0] {
                let hinge=SKShapeNode(circleOfRadius:5);hinge.position=CGPoint(x:CGFloat(sign)*32,y:-5)
                hinge.fillColor = .white;hinge.strokeColor = sign<0 ? .systemRed:.systemBlue;hinge.lineWidth=2;prop.addChild(hinge)
                let blade=SKShapeNode(rectOf:CGSize(width:32,height:8),cornerRadius:4)
                blade.position=CGPoint(x:CGFloat(sign)*18,y:8);blade.zRotation=CGFloat(sign)*0.6
                blade.fillColor = .white;blade.strokeColor = sign<0 ? .systemRed:.systemBlue;blade.lineWidth=2;prop.addChild(blade)
            }
        case 1,9,20,23,31,32:
            prop=SKShapeNode(circleOfRadius:22);prop.fillColor = .white;prop.strokeColor = .systemYellow;prop.lineWidth=5
            let spot=SKShapeNode(circleOfRadius:8);spot.fillColor=SKColor.players[index%4];spot.strokeColor = .clear;prop.addChild(spot)
        case 10,26:
            let path=CGMutablePath();path.move(to:CGPoint(x:25,y:0));path.addLine(to:CGPoint(x:-18,y:20));path.addLine(to:CGPoint(x:-12,y:0));path.addLine(to:CGPoint(x:-18,y:-20));path.closeSubpath()
            prop=SKShapeNode(path:path);prop.fillColor = .cyan;prop.strokeColor = .white;prop.lineWidth=2
        case 13,34,36:
            prop=SKShapeNode(circleOfRadius:22);prop.fillColor = .systemYellow;prop.strokeColor = .orange;prop.lineWidth=4
            let shine=SKShapeNode(circleOfRadius:5);shine.position=CGPoint(x:-7,y:8)
            shine.fillColor = .white;shine.strokeColor = .clear;prop.addChild(shine)
        case 30:
            prop=SKShapeNode(ellipseOf:CGSize(width:69,height:40));prop.fillColor = .systemGreen;prop.strokeColor = .white;prop.lineWidth=3
            let jaw=SKShapeNode(ellipseOf:CGSize(width:52,height:19));jaw.fillColor = .systemRed;jaw.strokeColor = .white
            jaw.position.y = -7;prop.addChild(jaw)
            for x in [-13.0,13.0] {
                let eye=SKShapeNode(circleOfRadius:6);eye.fillColor = .white;eye.strokeColor = .black
                eye.position=CGPoint(x:x,y:14);prop.addChild(eye)
            }
        case 35:
            prop=SKShapeNode(rectOf:CGSize(width:58,height:42),cornerRadius:4)
            prop.fillColor = .clear;prop.strokeColor = .cyan;prop.lineWidth=3
            for y in [-18.0,18.0] {
                let platform=SKShapeNode(rectOf:CGSize(width:54,height:5),cornerRadius:2)
                platform.fillColor = .systemPurple;platform.strokeColor = .white
                platform.position.y=y;prop.addChild(platform)
            }
            let traveler=SKShapeNode(circleOfRadius:8);traveler.fillColor = .systemYellow
            traveler.strokeColor = .white;traveler.position=CGPoint(x:0,y:-7);prop.addChild(traveler)
        case 8,14,21,29:
            prop=SKShapeNode(rectOf:CGSize(width:8,height:65),cornerRadius:3);prop.fillColor = .systemRed
            prop.strokeColor = .yellow;prop.lineWidth=3;prop.zRotation = .pi/4
        default:
            prop=SKShapeNode(circleOfRadius:22);prop.fillColor=SKColor.players[index%4]
            prop.strokeColor = .white;prop.lineWidth=3
            let eye=SKShapeNode(circleOfRadius:5);eye.fillColor = .white;eye.strokeColor = .clear
            eye.position=CGPoint(x:7,y:7);prop.addChild(eye)
        }
        prop.position.y=7;root.addChild(prop)
        return root
    }
    static func avatar(_ id: Int, mode: Int) -> SKNode {
        let root = SKNode()
        let tint = SKColor.players[id]
        let shadow = SKShapeNode(ellipseOf: CGSize(width: 36, height: 12))
        shadow.fillColor = .black.withAlphaComponent(0.35)
        shadow.strokeColor = .clear
        shadow.position.y = -16
        root.addChild(shadow)
        if mode==5 {
            snakeHead(root,tint:tint)
        } else if [0,2,10,18,19,28].contains(mode) {
            vehicle(root, tint: tint, mode: mode)
        } else {
            stickman(root, tint: tint,slot:id)
        }
        return root
    }
    private static func snakeHead(_ root:SKNode,tint:SKColor){
        let head=SKShapeNode(ellipseOf:CGSize(width:32,height:25))
        head.fillColor=tint;head.strokeColor = .white;head.lineWidth=2.5
        root.addChild(head)
        for y in [-7.0,7.0] {
            let eye=SKShapeNode(circleOfRadius:4.5);eye.fillColor = .white;eye.strokeColor = .black
            eye.position=CGPoint(x:8,y:y);head.addChild(eye)
            let pupil=SKShapeNode(circleOfRadius:1.8);pupil.fillColor = .black;pupil.strokeColor = .clear
            pupil.position=CGPoint(x:9,y:y);head.addChild(pupil)
        }
        let tongue=SKShapeNode(rectOf:CGSize(width:12,height:2),cornerRadius:1)
        tongue.fillColor = .systemPink;tongue.strokeColor = .clear;tongue.position.x=20
        head.addChild(tongue)
        tongue.run(.repeatForever(.sequence([.scaleX(to:0.4,duration:0.25),.scaleX(to:1.2,duration:0.25)])))
    }
    private static func shape(_ root: SKNode, size: CGSize, radius: CGFloat, color: SKColor, at point: CGPoint = .zero) {
        let part = SKShapeNode(rectOf:size,cornerRadius:radius)
        part.fillColor = color;part.strokeColor = .white.withAlphaComponent(0.75);part.lineWidth = 1.5
        part.position = point;root.addChild(part)
    }
    private static func stickman(_ root: SKNode,tint: SKColor,slot:Int) {
        let head = SKShapeNode(ellipseOf:CGSize(width:22,height:20))
        head.fillColor = Store.shared.faceColor(slot);head.strokeColor = .white;head.lineWidth = 2;head.position.y = 15;head.name="head"
        root.addChild(head)
        shape(root,size:CGSize(width:17,height:20),radius:7,color:tint,at:CGPoint(x:0,y:-3))
        for x in [-1.0,1.0] {
            let shoulder=SKNode();shoulder.name=x<0 ? "armLeft":"armRight";shoulder.position=CGPoint(x:x*10,y:4);root.addChild(shoulder)
            let arm=SKShapeNode(rectOf:CGSize(width:7,height:17),cornerRadius:3)
            arm.fillColor=tint;arm.strokeColor = .white;arm.lineWidth=1.3
            arm.position.y = -8;shoulder.addChild(arm)
            let hand=SKShapeNode(circleOfRadius:4);hand.fillColor=tint;hand.strokeColor = .white
            hand.position.y = -16;shoulder.addChild(hand)
            let hip=SKNode();hip.name=x<0 ? "legLeft":"legRight";hip.position=CGPoint(x:x*5,y:-12);root.addChild(hip)
            let leg=SKShapeNode(rectOf:CGSize(width:8,height:17),cornerRadius:3)
            leg.fillColor=tint;leg.strokeColor = .white;leg.lineWidth=1.3
            leg.position.y = -8;hip.addChild(leg)
            let shoe=SKShapeNode(ellipseOf:CGSize(width:12,height:5));shoe.fillColor = .white
            shoe.strokeColor = tint;shoe.position=CGPoint(x:x*2,y:-16);hip.addChild(shoe)
        }
        for x in [-4.0,4.0] {
            let eye=SKShapeNode(circleOfRadius:2.5);eye.fillColor = .white;eye.strokeColor = .clear
            eye.position=CGPoint(x:x+2,y:2);head.addChild(eye)
            let pupil=SKShapeNode(circleOfRadius:1);pupil.fillColor = .black;pupil.strokeColor = .clear
            pupil.position=CGPoint(x:x+3,y:2);head.addChild(pupil)
        }
        addAccessories(to:head,slot:slot)
    }
    private static func addAccessories(to head:SKNode,slot:Int){
        let hat=Store.shared.hat(slot),mask=Store.shared.mask(slot)
        if hat>0 && (hat<12 || AchievementCenter.shared.crownUnlocked) {
            let roof=SKShapeNode(rectOf:CGSize(width:hat==12 ? 27:25,height:hat==12 ? 13:9),cornerRadius:hat==12 ? 2:4)
            roof.fillColor=hat==12 ? .systemYellow:SKColor(hue:CGFloat(hat%11)/11,saturation:0.72,brightness:0.75,alpha:1)
            roof.strokeColor = .white;roof.lineWidth=2;roof.position.y=12;head.addChild(roof)
            let brim=SKShapeNode(rectOf:CGSize(width:hat==12 ? 31:32,height:3),cornerRadius:1)
            brim.fillColor=hat==12 ? .orange:.darkGray;brim.strokeColor = .white;brim.position.y=8;head.addChild(brim)
            if hat==12 {
                for x in [-10.0,-5.0,0.0,5.0,10.0] {
                    let point=SKShapeNode(path:CGPath(ellipseIn:CGRect(x:-2,y:0,width:4,height:11),transform:nil))
                    point.fillColor = .systemYellow;point.strokeColor = .orange
                    point.position=CGPoint(x:x,y:18);head.addChild(point)
                }
                for (x,color) in [(-7.0,SKColor.systemRed),(0.0,SKColor.systemBlue),(7.0,SKColor.systemPurple)] {
                    let gem=SKShapeNode(circleOfRadius:2);gem.fillColor=color;gem.strokeColor = .white
                    gem.position=CGPoint(x:x,y:14);head.addChild(gem)
                }
            }
        }
        if mask>0 {
            let band=SKShapeNode(rectOf:CGSize(width:22,height:mask%3==0 ? 9:6),cornerRadius:3)
            band.fillColor=SKColor(hue:CGFloat(mask%11)/11,saturation:0.7,brightness:0.44,alpha:0.95)
            band.strokeColor = .white;band.lineWidth=1;band.position.y=mask%3==0 ? -5:0
            head.addChild(band)
            if mask%3 != 0 {
                for x in [-5.0,5.0] {
                    let lens=SKShapeNode(circleOfRadius:2.3);lens.fillColor = .cyan;lens.strokeColor = .white
                    lens.position=CGPoint(x:x,y:0);head.addChild(lens)
                }
            }
        }
    }
    static func animateActor(_ root:SKNode,velocity:CGVector,time:Double) {
        guard root.childNode(withName:"head") != nil else{return}
        let speed=hypot(velocity.dx,velocity.dy)
        let strength=min(0.62,speed/230)
        let step=sin(CGFloat(time)*max(4,speed*0.055))*strength
        for (name,angle) in [("legLeft",step),("legRight",-step),("armLeft",-step*0.8),("armRight",step*0.8)] {
            if let part=root.childNode(withName:name) {part.zRotation+=(angle-part.zRotation)*0.22}
        }
        if abs(velocity.dx)>8 {root.xScale=velocity.dx<0 ? -1:1}
        if let head=root.childNode(withName:"head") {head.zRotation+=(max(-0.12,min(0.12,velocity.dy/500))-head.zRotation)*0.18}
    }
    private static func vehicle(_ root: SKNode,tint: SKColor,mode: Int) {
        switch mode {
        case 0:
            shape(root,size:CGSize(width:38,height:24),radius:5,color:.darkGray)
            shape(root,size:CGSize(width:29,height:18),radius:6,color:tint)
            let turret = SKNode();turret.name = "turret"
            shape(turret,size:CGSize(width:13,height:11),radius:5,color:.lightGray)
            shape(turret,size:CGSize(width:18,height:5),radius:2,color:.lightGray,at:CGPoint(x:15,y:0))
            root.addChild(turret)
        case 2,28:
            shape(root,size:CGSize(width:36,height:22),radius:7,color:tint)
            shape(root,size:CGSize(width:14,height:17),radius:4,color:.cyan,at:CGPoint(x:-1,y:0))
            for x in [-12.0,12.0] {for y in [-13.0,13.0] {
                shape(root,size:CGSize(width:8,height:6),radius:2,color:.black,at:CGPoint(x:x,y:y))
            }}
        case 10:
            let hull=CGMutablePath();hull.move(to:CGPoint(x:26,y:0));hull.addLine(to:CGPoint(x:7,y:11))
            hull.addLine(to:CGPoint(x:-15,y:9));hull.addLine(to:CGPoint(x:-23,y:0))
            hull.addLine(to:CGPoint(x:-15,y:-9));hull.addLine(to:CGPoint(x:7,y:-11));hull.closeSubpath()
            let body=SKShapeNode(path:hull);body.fillColor=tint;body.strokeColor = .white;body.lineWidth=2;root.addChild(body)
            for side in [-1.0,1.0] {
                let wing=CGMutablePath();wing.move(to:CGPoint(x:-5,y:CGFloat(side)*8))
                wing.addLine(to:CGPoint(x:-18,y:CGFloat(side)*20));wing.addLine(to:CGPoint(x:-26,y:CGFloat(side)*18))
                wing.addLine(to:CGPoint(x:-18,y:CGFloat(side)*5));wing.closeSubpath()
                let panel=SKShapeNode(path:wing);panel.fillColor=tint.withAlphaComponent(0.9);panel.strokeColor = .white;panel.lineWidth=1.5;root.addChild(panel)
                shape(root,size:CGSize(width:12,height:4),radius:1,color:.darkGray,at:CGPoint(x:8,y:CGFloat(side)*12))
                shape(root,size:CGSize(width:8,height:5),radius:1,color:.systemOrange,at:CGPoint(x:-21,y:CGFloat(side)*6))
                let flame=SKShapeNode(circleOfRadius:3);flame.fillColor = .systemYellow;flame.strokeColor = .orange
                flame.position=CGPoint(x:-28,y:CGFloat(side)*6);root.addChild(flame)
                flame.run(.repeatForever(.sequence([.scale(to:0.5,duration:0.14),.scale(to:1.6,duration:0.16)])))
            }
            let canopy=SKShapeNode(ellipseOf:CGSize(width:16,height:13))
            canopy.position=CGPoint(x:5,y:0);canopy.fillColor = .cyan;canopy.strokeColor = .white;canopy.lineWidth=1.5;root.addChild(canopy)
            shape(root,size:CGSize(width:10,height:3),radius:1,color:.white.withAlphaComponent(0.65),at:CGPoint(x:2,y:3))
        default:
            shape(root,size:CGSize(width:39,height:16),radius:8,color:tint)
            shape(root,size:CGSize(width:12,height:5),radius:2,color:.white,at:CGPoint(x:0,y:7))
            for y in [-1.0,1.0] {
                let wake = SKShapeNode(circleOfRadius:3);wake.fillColor = .cyan.withAlphaComponent(0.65)
                wake.strokeColor = .clear;wake.position = CGPoint(x:-19,y:y*7);root.addChild(wake)
            }
        }
    }
    static func themedField(mode:Int, size:CGSize) -> SKNode {
        let root = SKNode()
        let palette: [SKColor] = [.brown,.systemGreen,.darkGray,.systemOrange,.purple,.systemGreen,
            .cyan,.orange,.red,.systemOrange,.black,.systemTeal,.systemIndigo,.systemYellow,
            .brown,.systemGreen,.purple,.cyan,.systemBlue,.systemTeal,.orange,.cyan,.systemPink,
            .systemPurple,.systemIndigo,.systemGreen,.darkGray,.blue,.brown,.purple]
        let board = SKShapeNode(rectOf:size,cornerRadius: mode == 3 ? 100:18)
        board.fillColor = palette[mode % palette.count].withAlphaComponent(0.28)
        board.strokeColor = palette[mode % palette.count].withAlphaComponent(0.9);board.lineWidth = 3
        board.zPosition = -2;root.addChild(board)
        if mode==10 {
            for i in 0..<32 {
                let star = SKShapeNode(circleOfRadius:CGFloat(i%3+1))
                star.fillColor = .white;star.strokeColor = .clear
                star.position = CGPoint(x:CGFloat((i*73)%520)-260,y:CGFloat((i*47)%230)-115)
                root.addChild(star)
            }
            let planet = SKShapeNode(circleOfRadius:25)
            planet.fillColor = .systemPurple;planet.strokeColor = .cyan;planet.lineWidth = 2
            planet.position = CGPoint(x:173,y:-62);root.addChild(planet)
        } else if mode==13 {
            board.fillColor=SKColor(red:0.31,green:0.19,blue:0.10,alpha:1)
            for i in 0..<12 {
                let x=CGFloat((i*89)%500)-250,y=CGFloat((i*53)%210)-105
                let rock=SKShapeNode(ellipseOf:CGSize(width:CGFloat(22+i%4*5),height:CGFloat(14+i%3*4)))
                rock.fillColor=SKColor(red:0.44,green:0.36,blue:0.28,alpha:1)
                rock.strokeColor = .black.withAlphaComponent(0.3);rock.position=CGPoint(x:x,y:y);root.addChild(rock)
                if i%3==0 {
                    let nugget=SKShapeNode(circleOfRadius:5);nugget.fillColor = .systemYellow
                    nugget.strokeColor = .orange;nugget.position=CGPoint(x:x+9,y:y+5);root.addChild(nugget)
                }
            }
            for x in [-225.0,215.0] {
                let crate=SKShapeNode(rectOf:CGSize(width:36,height:31),cornerRadius:3)
                crate.fillColor = .brown;crate.strokeColor = .orange;crate.lineWidth=4
                crate.position=CGPoint(x:x,y:-77);root.addChild(crate)
            }
        } else if [18,19].contains(mode) {
            for i in 0..<7 {
                let wave = SKShapeNode(rectOf:CGSize(width:460,height:2))
                wave.fillColor = .cyan.withAlphaComponent(0.2);wave.strokeColor = .clear
                wave.position.y = CGFloat(i*34-100);root.addChild(wave)
            }
        }
        return root
    }
}
