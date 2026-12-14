import UIKit
import SpriteKit

struct HorseCourse {
    let theme:Int,obstacles:[CGFloat],height:[CGFloat],speed:CGFloat
    static let names=["Зелёное поле","Лесная трасса","Ипподром","Пустыня","Снежная местность"]
    static let tracks:[HorseCourse]=(0..<10).map(makeTrack)
    private static func makeTrack(_ index:Int)->HorseCourse {
        let stage=index%2,theme=index/2,count=2+(index%3==2 ? 1:0)
        var points:[CGFloat]=[],heights:[CGFloat]=[]
        for i in 0..<count {
            let spacing=CGFloat(175+stage*12+theme*3)
            points.append(-150+CGFloat(i)*spacing+CGFloat((i+theme)%3)*4)
            heights.append(CGFloat(19+(i+theme+stage)%3*4))
        }
        return HorseCourse(theme:theme,obstacles:points,height:heights,speed:CGFloat(111+theme*3+stage*4))
    }
}

final class HorseLevelScene:ArenaScene {
    let humans:Int,bots:Int
    init(size:CGSize,controller:GameController,humans:Int,bots:Int){self.humans=humans;self.bots=bots;super.init(size:size,controller:controller)}
    required init?(coder:NSCoder){fatalError()}
    override func didMove(to view:SKView){
        background();label("СКАЧКИ • ВЫБОР ТРАССЫ",at:CGPoint(x:0,y:155),size:26,color:.systemYellow)
        for theme in 0..<5 {
            label(HorseCourse.names[theme],at:CGPoint(x:CGFloat(theme%3)*255-255,y:CGFloat(1-theme/3)*105+35),size:16)
            for stage in 0..<2 {
                let level=theme*2+stage
                button("ТРЕК \(level+1)",at:CGPoint(x:CGFloat(theme%3)*255-305+CGFloat(stage)*100,y:CGFloat(1-theme/3)*105-5),width:91){[weak self] in
                    guard let self=self else{return}
                    self.controller?.startGame(28,humans:self.humans,bots:self.bots,track:level)
                }
            }
        }
        button("НАЗАД",at:CGPoint(x:0,y:-166),width:140){[weak self] in self?.controller?.openMenu()}
    }
}

final class HorseRaceScene:ArenaScene {
    let humans:Int,bots:Int,tournament:Tournament?,track:Int
    private var course:HorseCourse{HorseCourse.tracks[track%10]}
    private var count:Int{humans+bots}
    private var progress=[CGFloat](repeating:-325,count:4),jump=[Double](repeating:0,count:4)
    private var cooldown=[Double](repeating:0,count:4),best=[CGFloat](repeating:-325,count:4)
    private var finishTime=[Double](repeating:0,count:4),horses:[SKNode]=[]
    private var elapsed=0.0,last=0.0,started=false,done=false
    private func distance(_ a:CGPoint,_ b:CGPoint)->CGFloat {hypot(a.x-b.x,a.y-b.y)}
    private func original(_ id:Int)->Int{tournament?.activeIDs[id] ?? id}
    private func lane(_ id:Int)->CGFloat{CGFloat(id)*64-96}
    private func stick(_ id:Int)->CGPoint{[CGPoint(x:-310,y:-112),CGPoint(x:310,y:65),CGPoint(x:-310,y:65),CGPoint(x:310,y:-112)][id]}
    init(size:CGSize,controller:GameController,humans:Int,bots:Int,tournament:Tournament?,track:Int){
        self.humans=humans;self.bots=bots;self.tournament=tournament;self.track=track;super.init(size:size,controller:controller)
    }
    required init?(coder:NSCoder){fatalError()}
    override func didMove(to view:SKView){
        background()
        label("СКАЧКИ • \(HorseCourse.names[course.theme]) \(track%2+1)",at:CGPoint(x:0,y:162),size:24,color:.systemYellow)
        let field=SKShapeNode(rectOf:CGSize(width:690,height:275),cornerRadius:8)
        field.fillColor=[SKColor.systemGreen,.systemBrown,.systemGray,.systemOrange,.systemCyan][course.theme].withAlphaComponent(0.26)
        field.strokeColor = .white;field.lineWidth=5;addChild(field)
        for id in 0..<4 {
            let y=lane(id)
            if id>0 {let line=SKShapeNode(rectOf:CGSize(width:680,height:2));line.position.y=y-32;line.fillColor = .white.withAlphaComponent(0.5);line.strokeColor = .clear;addChild(line)}
            for (index,x) in course.obstacles.enumerated() {
                let barrier=SKShapeNode(rectOf:CGSize(width:11,height:course.height[index]),cornerRadius:2)
                barrier.position=CGPoint(x:x,y:y-10+course.height[index]/2)
                barrier.fillColor = .systemRed;barrier.strokeColor = .white;barrier.lineWidth=2;addChild(barrier)
            }
        }
        for (x,color) in [(-327.0,SKColor.systemGreen),(328.0,SKColor.systemBlue)] {
            let line=SKShapeNode(rectOf:CGSize(width:7,height:258));line.fillColor=color;line.strokeColor = .white
            line.position.x=CGFloat(x);addChild(line)
        }
        for id in 0..<count {
            let horse=makeHorse(id);horse.position=CGPoint(x:progress[id],y:lane(id));horse.zPosition=5;addChild(horse);horses.append(horse)
        }
        for id in 0..<humans {
            let control=SKShapeNode(circleOfRadius:44*CGFloat(Store.shared.joystickScale))
            control.position=stick(id);control.fillColor=SKColor.players[original(id)].withAlphaComponent(0.25)
            control.strokeColor=SKColor.players[original(id)];control.lineWidth=3;control.name="stick\(id)";control.zPosition=10;addChild(control)
        }
        button("МЕНЮ",at:CGPoint(x:320,y:163),width:80){[weak self] in self?.controller?.openMenu()}
        beginCountdown{[weak self] in self?.started=true}
    }
    private func makeHorse(_ id:Int)->SKNode {
        let root=SKNode(),coat=SKColor(red:0.43+CGFloat(id)*0.1,green:0.24+CGFloat(id)*0.045,blue:0.14,alpha:1)
        func oval(_ w:CGFloat,_ h:CGFloat,_ x:CGFloat,_ y:CGFloat,_ fill:SKColor)->SKShapeNode{
            let n=SKShapeNode(ellipseOf:CGSize(width:w,height:h));n.position=CGPoint(x:x,y:y)
            n.fillColor=fill;n.strokeColor = .black;n.lineWidth=2;root.addChild(n);return n
        }
        oval(73,35,0,1,coat);oval(24,45,28,15,coat);oval(31,22,39,31,coat)
        oval(20,12,52,26,.systemBrown);oval(5,5,44,35,.white)
        for x in [-27.0,-13.0,17.0,29.0] {
            let leg=oval(9,29,CGFloat(x),-20,coat)
            leg.name="leg";leg.zPosition = -1
        }
        oval(8,34,-41,8,.darkGray).zRotation = -0.6
        oval(33,11,0,16,SKColor.players[original(id)])
        let rider=ArenaArt.avatar(original(id),mode:28)
        rider.setScale(0.43);rider.position=CGPoint(x:0,y:44);rider.name="rider";root.addChild(rider)
        root.setScale(0.72);return root
    }
    private func leap(_ id:Int){guard started && !done && id<count && finishTime[id]==0 && jump[id]<=0 && cooldown[id]<=0 else{return};jump[id]=0.86;cooldown[id]=0.17}
    override func touchesBegan(_ touches:Set<UITouch>,with event:UIEvent?){
        for touch in touches {
            let p=touch.location(in:self),hit=atPoint(p)
            if let name=hit.name ?? hit.parent?.name,let action=buttons[name]{action();continue}
            guard started && !done else{continue}
            if let id=(0..<humans).min(by:{distance(stick($0),p)<distance(stick($1),p)}),distance(stick(id),p)<70*CGFloat(Store.shared.joystickScale){leap(id)}
            else if humans==1 {leap(0)}
        }
    }
    override func update(_ now:TimeInterval){
        if last==0{last=now;return};let dt=min(0.04,now-last);last=now
        guard started && !done else{return}
        elapsed+=dt;Store.shared.addTime(28,dt)
        for id in 0..<count where finishTime[id]==0 {
            cooldown[id]=max(0,cooldown[id]-dt)
            let speed=course.speed
            if id>=humans && jump[id]<=0 {
                if let next=course.obstacles.first(where:{$0>progress[id]-6}) {
                    let gap=next-progress[id]
                    // The jump lasts 0.86 s; crossing at ~0.40 s gives maximum clearance.
                    // Each bot may miss occasionally, but it can retry from the start.
                    if gap<=speed*0.41 && gap>0 && cooldown[id]<=0 {leap(id)}
                }
            }
            progress[id]+=speed*CGFloat(dt)
            jump[id]=max(0,jump[id]-dt)
            let elevation=jump[id]>0 ? CGFloat(sin((0.86-jump[id])/0.86 * .pi))*52:0
            horses[id].position=CGPoint(x:progress[id],y:lane(id)+elevation*0.72)
            let legs=horses[id].children.filter{$0.name=="leg"}
            for (index,leg) in legs.enumerated(){leg.zRotation=sin(CGFloat(elapsed)*13+CGFloat(index) * .pi)*0.32}
            best[id]=max(best[id],progress[id])
            for (index,x) in course.obstacles.enumerated() where abs(progress[id]-x)<11 && elevation<course.height[index]+5 {
                progress[id] = -325;jump[id]=0;cooldown[id]=0.24
                horses[id].position=CGPoint(x:-325,y:lane(id))
                let flash=SKShapeNode(circleOfRadius:17);flash.position=CGPoint(x:x,y:lane(id));flash.fillColor = .systemRed;flash.strokeColor = .white;addChild(flash)
                flash.run(.sequence([.fadeOut(withDuration:0.25),.removeFromParent()]))
                break
            }
            if progress[id]>=325 {finishTime[id]=elapsed}
        }
        if finishTime.prefix(count).allSatisfy({$0>0}) || elapsed>=120 {end()}
    }
    private func end(){
        guard !done else{return};done=true
        let order=(0..<count).sorted{a,b in
            if finishTime[a]>0 && finishTime[b]==0{return true}
            if finishTime[b]>0 && finishTime[a]==0{return false}
            if finishTime[a]>0{return finishTime[a]<finishTime[b]}
            return best[a]>best[b]
        }
        let top=order[0],winners=order.filter{finishTime[top]>0 ? finishTime[$0]>0 && abs(finishTime[$0]-finishTime[top])<0.01:abs(best[$0]-best[top])<0.1}
        let draw=winners.count==count
        presentVictory(at:draw ? []:winners.map{horses[$0].position},draw:draw){[weak self] in
            guard let self=self else{return}
            AchievementCenter.shared.recordMatch(game:28,winners:draw ? []:winners.map{self.original($0)},humans:self.humans,bots:self.bots,draw:draw)
            if draw {Store.shared.recordDraw()} else {Store.shared.record(self.original(top))}
            if let tournament=self.tournament {
                let ranks=order.map{id in order.firstIndex(where:{self.finishTime[id]>0 ? self.finishTime[$0]>0 && abs(self.finishTime[$0]-self.finishTime[id])<0.01:self.finishTime[$0]==0 && abs(self.best[$0]-self.best[id])<0.1}) ?? 0}
                tournament.award(order,draw:draw,tieRanks:ranks)
                if tournament.round>=tournament.games.count {Store.shared.completeTournament()}
                self.controller?.show(TournamentResultScene(size:self.size,controller:self.controller!,tournament:tournament,order:tournament.lastOrder))
            } else {self.button("МЕНЮ",at:CGPoint(x:0,y:-158),width:140){[weak self] in self?.controller?.openMenu()}}
        }
    }
}
