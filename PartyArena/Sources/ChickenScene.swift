import UIKit
import SpriteKit

private final class FarmChicken {
    let node:SKNode
    var velocity=CGVector.zero
    var owner:Int? = nil
    init(_ node:SKNode){self.node=node}
}

final class ChickenScene:ArenaScene {
    let humans:Int,bots:Int,tournament:Tournament?
    private var count:Int{humans+bots}
    private var people:[SKNode]=[],birds:[FarmChicken]=[]
    private var input=Array(repeating:CGVector.zero,count:4)
    private var touches:[ObjectIdentifier:Int]=[:]
    private var points=Array(repeating:0,count:4)
    private var scoreLabels:[SKLabelNode]=[]
    private var timer:SKLabelNode?,remaining:SKLabelNode?
    private var elapsed=0.0,last=0.0,started=false,ended=false
    private let limits=CGRect(x:-377,y:-149,width:754,height:298)
    private func original(_ id:Int)->Int{tournament?.activeIDs[id] ?? id}
    private func pen(_ id:Int)->CGPoint{
        [CGPoint(x:-312,y:-97),CGPoint(x:312,y:97),CGPoint(x:-312,y:97),CGPoint(x:312,y:-97)][id]
    }
    private func stick(_ id:Int)->CGPoint{
        [CGPoint(x:-315,y:-115),CGPoint(x:315,y:67),CGPoint(x:-315,y:67),CGPoint(x:315,y:-115)][id]
    }
    private func length(_ a:CGPoint,_ b:CGPoint)->CGFloat{hypot(a.x-b.x,a.y-b.y)}
    init(size:CGSize,controller:GameController,humans:Int,bots:Int,tournament:Tournament?){
        self.humans=humans;self.bots=bots;self.tournament=tournament
        super.init(size:size,controller:controller)
    }
    required init?(coder:NSCoder){fatalError()}
    override func didMove(to view:SKView){
        background()
        let grass=SKShapeNode(rectOf:limits.size,cornerRadius:12)
        grass.fillColor=SKColor(red:0.16,green:0.46,blue:0.28,alpha:1)
        grass.strokeColor = .white;grass.lineWidth=5;addChild(grass)
        label("СБОР КУРИЦ",at:CGPoint(x:0,y:172),size:23,color:.systemYellow)
        timer=label("01:00",at:CGPoint(x:0,y:139),size:23,color:.white)
        remaining=label("Свободных куриц: 31",at:CGPoint(x:0,y:-174),size:15)
        for id in 0..<count {
            let p=pen(id),tint=SKColor.players[original(id)]
            let floor=SKShapeNode(rectOf:CGSize(width:100,height:65),cornerRadius:8)
            floor.position=p;floor.fillColor=tint.withAlphaComponent(0.22)
            floor.strokeColor=tint;floor.lineWidth=3;addChild(floor)
            // Three wooden fence sides; the inward-facing edge has a wide gate.
            for side in [-1.0,1.0] {
                let fence=SKShapeNode(rectOf:CGSize(width:6,height:68),cornerRadius:2)
                fence.position=CGPoint(x:p.x+CGFloat(side)*49,y:p.y)
                fence.fillColor = .brown;fence.strokeColor = .white;addChild(fence)
            }
            let back=SKShapeNode(rectOf:CGSize(width:100,height:6),cornerRadius:2)
            back.position=CGPoint(x:p.x,y:p.y+(p.y>0 ? 32:-32))
            back.fillColor = .brown;back.strokeColor = .white;addChild(back)
            let title=label("ИГРОК \(original(id)+1): 0",at:CGPoint(x:p.x,y:p.y),size:12,color:tint)
            title.zPosition=14;scoreLabels.append(title)
            let avatar=ArenaArt.avatar(original(id),mode:25)
            avatar.position=CGPoint(x:p.x+(p.x<0 ? 82:-82),y:p.y+(p.y<0 ? 42:-42))
            avatar.zPosition=6;addChild(avatar);people.append(avatar)
            if id<humans {
                let joystick=SKShapeNode(circleOfRadius:44*CGFloat(Store.shared.joystickScale))
                joystick.fillColor=tint.withAlphaComponent(0.22);joystick.strokeColor=tint
                joystick.position=stick(id);joystick.name="farmStick\(id)"
                joystick.zPosition=15;addChild(joystick)
            }
        }
        for i in 0..<31 {
            let node=makeChicken(i)
            node.position=CGPoint(x:CGFloat.random(in:-185...185),y:CGFloat.random(in:-105...105))
            node.zPosition=4;addChild(node);birds.append(FarmChicken(node))
        }
        button("МЕНЮ",at:CGPoint(x:322,y:168),width:85){[weak self] in self?.controller?.openMenu()}
        beginCountdown{[weak self] in self?.started=true}
    }
    private func makeChicken(_ index:Int)->SKNode{
        let root=SKNode()
        let coats:[SKColor]=[.white,.brown,.darkGray,.systemOrange,SKColor(red:0.86,green:0.72,blue:0.5,alpha:1)]
        let coat=coats[index%coats.count]
        let shadow=SKShapeNode(ellipseOf:CGSize(width:19,height:5))
        shadow.position.y = -13;shadow.fillColor = .black.withAlphaComponent(0.3);shadow.strokeColor = .clear;root.addChild(shadow)
        let tail=SKShapeNode(ellipseOf:CGSize(width:13,height:8));tail.position=CGPoint(x:-10,y:6)
        tail.fillColor=coat;tail.strokeColor = .brown;tail.zRotation = -.pi/4;root.addChild(tail)
        let body=SKShapeNode(ellipseOf:CGSize(width:24,height:17));body.fillColor=coat
        body.strokeColor = .black;body.lineWidth=1.4;root.addChild(body)
        let wing=SKShapeNode(ellipseOf:CGSize(width:10,height:9));wing.position=CGPoint(x:-2,y:1)
        wing.fillColor=coat.withAlphaComponent(0.8);wing.strokeColor = .brown;root.addChild(wing)
        wing.run(.repeatForever(.sequence([.rotate(toAngle:0.32,duration:0.13),.rotate(toAngle:-0.15,duration:0.19)])))
        let head=SKShapeNode(circleOfRadius:7);head.position=CGPoint(x:10,y:9)
        head.fillColor=coat;head.strokeColor = .black;head.lineWidth=1.2;root.addChild(head)
        let comb=SKShapeNode(circleOfRadius:3);comb.position=CGPoint(x:10,y:17)
        comb.fillColor = .systemRed;comb.strokeColor = .black;root.addChild(comb)
        let beak=SKShapeNode(rectOf:CGSize(width:7,height:4),cornerRadius:2);beak.position=CGPoint(x:19,y:8)
        beak.fillColor = .systemOrange;beak.strokeColor = .black;root.addChild(beak)
        let eye=SKShapeNode(circleOfRadius:1.6);eye.position=CGPoint(x:13,y:11)
        eye.fillColor = .black;eye.strokeColor = .clear;root.addChild(eye)
        for x in [-5.0,5.0] {
            let leg=SKShapeNode(rectOf:CGSize(width:2,height:8));leg.position=CGPoint(x:x,y:-11)
            leg.fillColor = .systemOrange;leg.strokeColor = .clear;root.addChild(leg)
            leg.run(.repeatForever(.sequence([.rotate(toAngle:0.4,duration:0.15),.rotate(toAngle:-0.4,duration:0.15)])))
        }
        return root
    }
    override func touchesBegan(_ touches:Set<UITouch>,with event:UIEvent?){
        for touch in touches {
            let p=touch.location(in:self),hit=atPoint(p)
            if let name=hit.name ?? hit.parent?.name,let action=buttons[name] {action();continue}
            guard started && !ended else{continue}
            if let id=(0..<humans).min(by:{length(stick($0),p)<length(stick($1),p)}),
               length(stick(id),p)<70*CGFloat(Store.shared.joystickScale) {
                self.touches[ObjectIdentifier(touch)]=id;move(touch)
            }
        }
    }
    override func touchesMoved(_ touches:Set<UITouch>,with event:UIEvent?){for touch in touches{move(touch)}}
    override func touchesEnded(_ touches:Set<UITouch>,with event:UIEvent?){for touch in touches{if let id=self.touches.removeValue(forKey:ObjectIdentifier(touch)){input[id] = .zero}}}
    override func touchesCancelled(_ touches:Set<UITouch>,with event:UIEvent?){touchesEnded(touches,with:event)}
    private func move(_ touch:UITouch){
        guard let id=touches[ObjectIdentifier(touch)] else{return}
        let p=touch.location(in:self),s=stick(id),dx=p.x-s.x,dy=p.y-s.y
        let n=max(15,hypot(dx,dy));input[id]=CGVector(dx:dx/n,dy:dy/n)
    }
    override func update(_ now:TimeInterval){
        if last==0{last=now;return};let dt=min(0.04,now-last);last=now
        guard started && !ended else{return}
        elapsed+=dt;Store.shared.addTime(25,dt)
        let time=max(0,60-elapsed);timer?.text=String(format:"%02d:%02d",Int(time)/60,Int(time)%60)
        for id in 0..<count {
            var direction=input[id]
            if id>=humans,let bird=birds.filter({$0.owner==nil}).min(by:{
                length($0.node.position,people[id].position)<length($1.node.position,people[id].position)
            }) {
                let p=bird.node.position,g=pen(id)
                let vx=p.x-g.x,vy=p.y-g.y,n=max(1,hypot(vx,vy))
                let behind=CGPoint(x:p.x+vx/n*29,y:p.y+vy/n*29)
                let aim=length(behind,people[id].position)>19 ? behind:p
                let dx=aim.x-people[id].position.x,dy=aim.y-people[id].position.y,d=max(1,hypot(dx,dy))
                direction=CGVector(dx:dx/d,dy:dy/d)
            }
            let actor=people[id],speed:CGFloat=86
            actor.position.x=max(limits.minX+18,min(limits.maxX-18,actor.position.x+direction.dx*speed*CGFloat(dt)))
            actor.position.y=max(limits.minY+19,min(limits.maxY-19,actor.position.y+direction.dy*speed*CGFloat(dt)))
        }
        for (index,bird) in birds.enumerated() where bird.owner==nil {
            let p=bird.node.position
            var dx:CGFloat=0,dy:CGFloat=0
            for actor in people {
                let d=length(p,actor.position)
                if d<78 && d>1 {let weight=(78-d)/d;dx+=(p.x-actor.position.x)*weight;dy+=(p.y-actor.position.y)*weight}
            }
            if hypot(dx,dy)<1 {dx=cos(CGFloat(elapsed)*1.4+CGFloat(index)*2);dy=sin(CGFloat(elapsed)*1.2+CGFloat(index)*3)}
            let n=max(1,hypot(dx,dy)),speed:CGFloat=hypot(dx,dy)>9 ? 90:18
            let vx=dx/n*speed,vy=dy/n*speed
            bird.velocity=CGVector(dx:bird.velocity.dx*0.84+vx*0.16,dy:bird.velocity.dy*0.84+vy*0.16)
            var next=CGPoint(x:max(limits.minX+13,min(limits.maxX-13,p.x+bird.velocity.dx*CGFloat(dt))),
                             y:max(limits.minY+13,min(limits.maxY-13,p.y+bird.velocity.dy*CGFloat(dt))))
            for owner in 0..<count {
                let center=pen(owner)
                // The wooden side fences are solid. The open edge faces the arena.
                if abs(next.y-center.y)<32 && abs(next.x-center.x)<52 &&
                   abs(p.x-center.x)>=52 && abs(p.y-center.y)<32 {
                    next.x=p.x;bird.velocity.dx = -bird.velocity.dx*0.35
                }
                if abs(next.x-center.x)<50 && abs(next.y-center.y)<33 &&
                   abs(p.y-center.y)>=33 && (p.y-center.y)*(center.y)>0 {
                    next.y=p.y;bird.velocity.dy = -bird.velocity.dy*0.35
                }
            }
            bird.node.position=next;bird.node.xScale=bird.velocity.dx<0 ? -1:1
            for owner in 0..<count {
                let center=pen(owner)
                if abs(next.x-center.x)<39 && abs(next.y-center.y)<22 {
                    bird.owner=owner;points[owner]+=1
                    scoreLabels[owner].text="ИГРОК \(original(owner)+1): \(points[owner])"
                    bird.node.run(.sequence([.scale(to:1.25,duration:0.16),.scale(to:0.85,duration:0.16)]))
                    break
                }
            }
        }
        remaining?.text="Свободных куриц: \(birds.filter{$0.owner==nil}.count)"
        if elapsed>=60 {finish()}
    }
    private func finish(){
        guard !ended else{return};ended=true
        let order=(0..<count).sorted{points[$0]==points[$1] ? $0<$1:points[$0]>points[$1]}
        let leaders=order.filter{points[$0]==points[order[0]]},draw=leaders.count==count
        presentVictory(at:draw ? []:leaders.map{people[$0].position},draw:draw){[weak self] in
            guard let self=self else{return}
            AchievementCenter.shared.recordMatch(game:25,winners:draw ? []:leaders.map{self.original($0)},humans:self.humans,bots:self.bots,draw:draw)
            if draw {Store.shared.recordDraw()} else {Store.shared.record(self.original(order[0]))}
            if let tournament=self.tournament {
                let ranks=order.map{v in order.firstIndex(where:{self.points[$0]==self.points[v]}) ?? 0}
                tournament.award(order,draw:draw,tieRanks:ranks)
                if tournament.round>=tournament.games.count {Store.shared.completeTournament()}
                self.controller?.show(TournamentResultScene(size:self.size,controller:self.controller!,tournament:tournament,order:tournament.lastOrder))
            } else {self.button("МЕНЮ",at:CGPoint(x:0,y:-166),width:140){[weak self] in self?.controller?.openMenu()}}
        }
    }
}
