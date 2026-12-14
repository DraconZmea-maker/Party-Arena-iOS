import UIKit
import SpriteKit

final class ArcheryScene: ArenaScene {
    let humans:Int, bots:Int, tournament:Tournament?
    private var count:Int {humans+bots}
    private var turn=0, power=65, scores=[Int](repeating:0,count:4)
    private var angle:CGFloat=0.27, flight=0.0, previous=0.0, botDelay=0.0
    private var started=false, flying=false, ended=false
    private var arrow:SKNode?, actor:SKNode?, bow:SKNode?
    private var heading:SKLabelNode?, powerLabel:SKLabelNode?, angleLabel:SKLabelNode?, result:SKLabelNode?
    private var slider:SKShapeNode?
    init(size:CGSize,controller:GameController,humans:Int,bots:Int,tournament:Tournament?){
        self.humans=humans;self.bots=bots;self.tournament=tournament
        super.init(size:size,controller:controller)
    }
    required init?(coder:NSCoder){fatalError()}
    private func original(_ id:Int)->Int {tournament?.activeIDs[id] ?? id}
    override func didMove(to view:SKView){
        background()
        label("ЛУЧНИКИ",at:CGPoint(x:0,y:164),size:27,color:.systemYellow)
        button("МЕНЮ",at:CGPoint(x:348,y:158),width:100){[weak self] in self?.controller?.openMenu()}
        let ground=SKShapeNode(rectOf:CGSize(width:780,height:9));ground.fillColor = .systemGreen
        ground.strokeColor = .brown;ground.position.y=ArcheryPhysics.groundY;addChild(ground)
        let marker=SKShapeNode(rectOf:CGSize(width:3,height:90));marker.fillColor = .white
        marker.strokeColor = .systemYellow;marker.position=CGPoint(x:ArcheryPhysics.markerX,y:-83);addChild(marker)
        label("100%",at:CGPoint(x:ArcheryPhysics.markerX,y:12),size:18,color:.systemYellow)
        for (radius,color) in [(CGFloat(62),SKColor.systemBlue),(35,.systemRed),(16,.systemYellow)] {
            let ring=SKShapeNode(circleOfRadius:radius);ring.fillColor=color;ring.strokeColor = .white
            ring.lineWidth=3;ring.position=CGPoint(x:ArcheryPhysics.targetX,y:ArcheryPhysics.targetY);addChild(ring)
        }
        for x in [ArcheryPhysics.targetX-40,ArcheryPhysics.targetX+40] {
            let leg=SKShapeNode(rectOf:CGSize(width:7,height:58));leg.fillColor = .brown;leg.strokeColor = .black
            leg.position=CGPoint(x:x,y:-98);leg.zPosition = -1;addChild(leg)
        }
        heading=label("",at:CGPoint(x:0,y:130),size:20,color:.systemYellow)
        angleLabel=label("",at:CGPoint(x:-290,y:-164),size:16)
        powerLabel=label("",at:CGPoint(x:10,y:-164),size:16)
        result=label("",at:CGPoint(x:120,y:100),size:20,color:.systemYellow)
        let slider=SKShapeNode(rectOf:CGSize(width:170,height:17),cornerRadius:8)
        slider.fillColor = .systemGray;slider.strokeColor = .white;slider.position=CGPoint(x:5,y:-136)
        slider.name="powerSlider";slider.zPosition=5;addChild(slider);self.slider=slider
        button("УГОЛ −",at:CGPoint(x:-320,y:-133),width:102){[weak self] in self?.changeAngle(-0.025)}
        button("УГОЛ +",at:CGPoint(x:-202,y:-133),width:102){[weak self] in self?.changeAngle(0.025)}
        button("ВЫСТРЕЛ",at:CGPoint(x:254,y:-143),width:145,color:.systemOrange){[weak self] in self?.shoot()}
        prepare();beginCountdown{[weak self] in self?.started=true;self?.botDelay=1.0}
    }
    private func prepare(){
        actor?.removeFromParent();bow?.removeFromParent();arrow?.removeFromParent()
        let id=original(turn%count)
        actor=ArenaArt.avatar(id,mode:14);actor?.position=CGPoint(x:-350,y:-83)
        if let actor=actor {addChild(actor)}
        let bow=SKNode();bow.position=ArcheryPhysics.launch;bow.zRotation=angle;addChild(bow);self.bow=bow
        let arc=CGMutablePath();arc.move(to:CGPoint(x:0,y:-25));arc.addQuadCurve(to:CGPoint(x:0,y:25),control:CGPoint(x:19,y:0))
        let wood=SKShapeNode(path:arc);wood.strokeColor = .brown;wood.lineWidth=7;bow.addChild(wood)
        let string=SKShapeNode();string.path=CGPath(rect:CGRect(x:-1,y:-24,width:2,height:48),transform:nil)
        string.strokeColor = .white;string.fillColor = .white;bow.addChild(string)
        let shaft=SKShapeNode(rectOf:CGSize(width:36,height:3));shaft.fillColor = .brown;shaft.strokeColor = .white
        shaft.position.x=18;bow.addChild(shaft)
        heading?.text="СТРЕЛЯЕТ \(["КРАСНЫЙ","СИНИЙ","ЗЕЛЁНЫЙ","ЖЁЛТЫЙ"][id]) \(turn/count+1)/2"
        for index in 0..<count {childNode(withName:"archeryScore\(index)")?.removeFromParent()
            label("\(["К","С","З","Ж"][original(index)]): \(scores[index])",at:CGPoint(x:CGFloat(index)*92-360,y:94),size:17,color:SKColor.players[original(index)],name:"archeryScore\(index)")
        }
        refreshControls()
    }
    private func refreshControls(){
        angleLabel?.text=String(format:"Угол: %.0f°",angle*180 / .pi)
        powerLabel?.text="Сила: \(power)%"
        bow?.zRotation=angle
        slider?.xScale=1
    }
    private func changeAngle(_ delta:CGFloat){guard started,!flying,!ended,turn%count<humans else{return}
        angle=min(0.7,max(-0.1,angle+delta));refreshControls()
    }
    private func setPower(_ point:CGPoint){guard started,!flying,!ended,turn%count<humans else{return}
        power=max(0,min(100,Int(((point.x+80)/160*100).rounded())));refreshControls()
    }
    override func touchesBegan(_ touches:Set<UITouch>,with event:UIEvent?){for t in touches where abs(t.location(in:self).y+136)<24 && abs(t.location(in:self).x-5)<90 {setPower(t.location(in:self))}}
    override func touchesMoved(_ touches:Set<UITouch>,with event:UIEvent?){for t in touches where abs(t.location(in:self).y+136)<30 {setPower(t.location(in:self))}}
    private func shoot(bot:Bool=false){
        guard started,!ended,!flying,(turn%count>=humans)==bot else{return}
        flying=true;flight=0;result?.text=""
        let node=SKNode();node.position=ArcheryPhysics.launch;node.zPosition=8;addChild(node);arrow=node
        let shaft=SKShapeNode(rectOf:CGSize(width:35,height:4));shaft.fillColor = .brown;shaft.strokeColor = .black;node.addChild(shaft)
        let tip=SKShapeNode(path:CGPath(ellipseIn:CGRect(x:15,y:-4,width:9,height:8),transform:nil))
        tip.fillColor = .lightGray;tip.strokeColor = .white;node.addChild(tip)
        let feather=SKShapeNode(rectOf:CGSize(width:8,height:9));feather.fillColor = SKColor.players[original(turn%count)]
        feather.strokeColor = .white;feather.position.x = -15;node.addChild(feather)
        bow?.run(.sequence([.scaleX(to:1.2,duration:0.08),.scaleX(to:1,duration:0.14)]))
    }
    override func update(_ time:TimeInterval){
        if previous==0 {previous=time;return}
        let dt=min(0.05,max(0,time-previous));previous=time
        guard started,!ended else{return}
        Store.shared.addTime(14,dt)
        if !flying {
            if turn%count>=humans {
                botDelay-=dt
                if botDelay<=0 {aimBot();shoot(bot:true)}
            }
            return
        }
        let old=ArcheryPhysics.position(power:power,angle:angle,time:CGFloat(flight))
        flight+=dt
        let current=ArcheryPhysics.position(power:power,angle:angle,time:CGFloat(flight))
        arrow?.position=current
        arrow?.zRotation=atan2(current.y-old.y,current.x-old.x)
        if old.x<ArcheryPhysics.targetX && current.x>=ArcheryPhysics.targetX {
            let height=old.y+(current.y-old.y)*(ArcheryPhysics.targetX-old.x)/max(0.001,current.x-old.x)
            let score=ArcheryPhysics.points(height)
            if score>0 {finishShot(score);return}
        }
        if current.y<=ArcheryPhysics.groundY || current.x>395 || flight>8 {finishShot(0)}
    }
    private func aimBot(){
        let target=ArcheryPhysics.targetY
        let trials=(40...100).flatMap{p in (0...28).map{(p,CGFloat($0)*0.02)}}
        let best=trials.min{abs((ArcheryPhysics.impactHeight(power:$0.0,angle:$0.1) ?? -1000)-target)<abs((ArcheryPhysics.impactHeight(power:$1.0,angle:$1.1) ?? -1000)-target)}!
        let error=Double.random(in:-0.055...0.055)
        power=max(0,min(100,best.0+Int.random(in:-4...4)))
        angle=best.1+CGFloat(error);refreshControls()
    }
    private func finishShot(_ value:Int){
        guard flying else{return};flying=false
        scores[turn%count]+=value
        result?.text=value>0 ? "+\(value)":"ПРОМАХ"
        arrow?.run(.sequence([.wait(forDuration:0.9),.removeFromParent()]))
        turn+=1
        run(.sequence([.wait(forDuration:1.25),.run{[weak self] in
            guard let self=self else{return}
            if self.turn>=self.count*2 {self.finish()}
            else {self.power=65;self.angle=0.27;self.botDelay=1.15;self.prepare()}
        }]))
    }
    private func finish(){
        guard !ended else{return};ended=true
        let order=Array(0..<count).sorted{scores[$0]==scores[$1] ? $0<$1:scores[$0]>scores[$1]}
        let draw=scores.prefix(count).allSatisfy{$0==scores[0]}
        let winners=order.filter{scores[$0]==scores[order[0]]}
        presentVictory(at:winners.map{_ in CGPoint(x:0,y:40)},draw:draw){[weak self] in
            guard let self=self else{return}
            AchievementCenter.shared.recordMatch(game:14,winners:draw ? []:winners.map{self.original($0)},humans:self.humans,bots:self.bots,draw:draw)
            if draw {Store.shared.recordDraw()} else {for id in winners {Store.shared.record(self.original(id))}}
            if let t=self.tournament {
                let ranks=order.map{ id in self.scores.prefix(self.count).filter{$0>self.scores[id]}.count }
                t.award(order,draw:draw,tieRanks:ranks)
                if t.round>=t.games.count {Store.shared.completeTournament()}
                self.controller?.show(TournamentResultScene(size:self.size,controller:self.controller!,tournament:t,order:t.lastOrder))
            } else {
                let panel=SKShapeNode(rectOf:CGSize(width:580,height:270),cornerRadius:22);panel.fillColor = .black.withAlphaComponent(0.94)
                panel.strokeColor = .systemYellow;panel.zPosition=30;self.addChild(panel)
                self.label(draw ? "НИЧЬЯ":"ПОБЕДИТЕЛЬ!",at:CGPoint(x:0,y:90),size:27,color:.systemYellow).zPosition=31
                for (rank,id) in order.enumerated(){self.label("\(rank+1). \(["Красный","Синий","Зелёный","Жёлтый"][self.original(id)]): \(self.scores[id])",at:CGPoint(x:0,y:50-CGFloat(rank)*29),size:18).zPosition=31}
                self.button("ИГРАТЬ СНОВА",at:CGPoint(x:-95,y:-95),width:170,color:.systemGreen){[weak self] in self?.controller?.replay()}
                self.button("МЕНЮ",at:CGPoint(x:115,y:-95),width:135){[weak self] in self?.controller?.openMenu()}
            }
        }
    }
}
