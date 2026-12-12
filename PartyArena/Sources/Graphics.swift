import UIKit
import SpriteKit

enum ArenaArt {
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
        case 0,2,19,27,28:
            prop=SKShapeNode(rectOf:CGSize(width:45,height:24),cornerRadius:7)
            prop.fillColor=SKColor.players[index%4]
            for x in [-17.0,17.0] {for y in [-15.0,15.0] {
                let wheel=SKShapeNode(circleOfRadius:5);wheel.fillColor = .black;wheel.strokeColor = .white
                wheel.position=CGPoint(x:x,y:y);prop.addChild(wheel)
            }}
        case 1,9,17,20,23,31,32:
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
            stickman(root, tint: tint)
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
    private static func stickman(_ root: SKNode,tint: SKColor) {
        let head = SKShapeNode(ellipseOf:CGSize(width:22,height:20))
        head.fillColor = tint;head.strokeColor = .white;head.lineWidth = 2;head.position.y = 15
        root.addChild(head)
        shape(root,size:CGSize(width:17,height:20),radius:7,color:tint,at:CGPoint(x:0,y:-3))
        for x in [-1.0,1.0] {
            let shoulder=SKNode();shoulder.position=CGPoint(x:x*10,y:4);root.addChild(shoulder)
            let arm=SKShapeNode(rectOf:CGSize(width:7,height:17),cornerRadius:3)
            arm.fillColor=tint;arm.strokeColor = .white;arm.lineWidth=1.3
            arm.position.y = -8;shoulder.addChild(arm)
            let hand=SKShapeNode(circleOfRadius:4);hand.fillColor=tint;hand.strokeColor = .white
            hand.position.y = -16;shoulder.addChild(hand)
            let hip=SKNode();hip.position=CGPoint(x:x*5,y:-12);root.addChild(hip)
            let leg=SKShapeNode(rectOf:CGSize(width:8,height:17),cornerRadius:3)
            leg.fillColor=tint;leg.strokeColor = .white;leg.lineWidth=1.3
            leg.position.y = -8;hip.addChild(leg)
            let shoe=SKShapeNode(ellipseOf:CGSize(width:12,height:5));shoe.fillColor = .white
            shoe.strokeColor = tint;shoe.position=CGPoint(x:x*2,y:-16);hip.addChild(shoe)
            let gait=SKAction.sequence([.rotate(toAngle:x*0.48,duration:0.19),.rotate(toAngle:-x*0.48,duration:0.19)])
            shoulder.run(.repeatForever(gait));hip.run(.repeatForever(.sequence([.rotate(toAngle:-x*0.48,duration:0.19),.rotate(toAngle:x*0.48,duration:0.19)])))
        }
        for x in [-4.0,4.0] {
            let eye=SKShapeNode(circleOfRadius:2.5);eye.fillColor = .white;eye.strokeColor = .clear
            eye.position=CGPoint(x:x+2,y:2);head.addChild(eye)
            let pupil=SKShapeNode(circleOfRadius:1);pupil.fillColor = .black;pupil.strokeColor = .clear
            pupil.position=CGPoint(x:x+3,y:2);head.addChild(pupil)
        }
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
            let body = SKShapeNode(path:CGPath(ellipseIn:CGRect(x:-18,y:-11,width:36,height:22),transform:nil))
            body.fillColor = tint;body.strokeColor = .white;body.lineWidth = 2;root.addChild(body)
            let nose = SKShapeNode(path:CGPath(ellipseIn:CGRect(x:8,y:-5,width:16,height:10),transform:nil))
            nose.fillColor = .white;nose.strokeColor = .clear;root.addChild(nose)
            shape(root,size:CGSize(width:13,height:5),radius:2,color:.orange,at:CGPoint(x:-20,y:0))
            let flame = SKShapeNode(circleOfRadius:4);flame.fillColor = .yellow;flame.strokeColor = .clear
            flame.position.x = -30;root.addChild(flame)
            flame.run(.repeatForever(.sequence([.scale(to:0.5,duration:0.15),.scale(to:1.4,duration:0.15)])))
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
