import UIKit
import SpriteKit

enum ArenaArt {
    static func avatar(_ id: Int, mode: Int) -> SKNode {
        let root = SKNode()
        let tint = SKColor.players[id]
        let shadow = SKShapeNode(ellipseOf: CGSize(width: 36, height: 12))
        shadow.fillColor = .black.withAlphaComponent(0.35)
        shadow.strokeColor = .clear
        shadow.position.y = -16
        root.addChild(shadow)
        if [0,2,10,18,19,28].contains(mode) {
            vehicle(root, tint: tint, mode: mode)
        } else {
            stickman(root, tint: tint)
        }
        return root
    }
    private static func shape(_ root: SKNode, size: CGSize, radius: CGFloat, color: SKColor, at point: CGPoint = .zero) {
        let part = SKShapeNode(rectOf:size,cornerRadius:radius)
        part.fillColor = color;part.strokeColor = .white.withAlphaComponent(0.75);part.lineWidth = 1.5
        part.position = point;root.addChild(part)
    }
    private static func stickman(_ root: SKNode,tint: SKColor) {
        let head = SKShapeNode(circleOfRadius:9)
        head.fillColor = tint;head.strokeColor = .white;head.lineWidth = 1.5;head.position.y = 13
        root.addChild(head)
        shape(root,size:CGSize(width:12,height:19),radius:5,color:tint,at:CGPoint(x:0,y:-3))
        for x in [-1.0,1.0] {
            let arm = SKShapeNode(rectOf:CGSize(width:5,height:16),cornerRadius:2)
            arm.fillColor = tint;arm.strokeColor = .white;arm.lineWidth = 1
            arm.position = CGPoint(x:x*10,y:-2);arm.zRotation = -x*0.35;root.addChild(arm)
            let leg = SKShapeNode(rectOf:CGSize(width:5,height:16),cornerRadius:2)
            leg.fillColor = tint;leg.strokeColor = .white;leg.lineWidth = 1
            leg.position = CGPoint(x:x*5,y:-17);leg.zRotation = -x*0.2;root.addChild(leg)
        }
        let eyes = SKShapeNode(circleOfRadius:1.8);eyes.fillColor = .white;eyes.strokeColor = .clear
        eyes.position = CGPoint(x:3,y:15);root.addChild(eyes)
        let walk = SKAction.sequence([.rotate(toAngle:0.12,duration:0.22),.rotate(toAngle:-0.12,duration:0.22)])
        root.run(.repeatForever(walk))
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
