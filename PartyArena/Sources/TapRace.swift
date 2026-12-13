import UIKit
import SpriteKit

final class TapRaceScene:ArenaScene {
    let humans:Int,bots:Int,tournament:Tournament?
    private var count:Int {humans+bots}
    private var cars:[SKNode]=[]
    private var progress=Array(repeating:0.0,count:4)
    private var finishedAt=Array(repeating:Double.infinity,count:4)
    private var nextBotTap=Array(repeating:0.0,count:4)
    private var recentTaps=[[Double]](repeating:[],count:4)
    private var elapsed=0.0,last=0.0,firstFinish=Double.infinity
    private var started=false,ended=false
    private var hud:SKLabelNode?
    init(size:CGSize,controller:GameController,humans:Int,bots:Int,tournament:Tournament?){
        self.humans=humans;self.bots=bots;self.tournament=tournament
        super.init(size:size,controller:controller)
    }
    required init?(coder:NSCoder){fatalError()}
    private func laneY(_ id:Int)->CGFloat {CGFloat(count-1)*31-CGFloat(id)*62}
    private func player(_ id:Int)->Int {tournament?.activeIDs[id] ?? id}
    override func didMove(to view:SKView){
        backgroundColor=SKColor(red:0.12,green:0.35,blue:0.25,alpha:1)
        label("ТАП-ГОНКА",at:CGPoint(x:0,y:160),size:28,color:.systemYellow)
        hud=label("Быстро нажимай на свою полосу",at:CGPoint(x:0,y:137),size:15)
        button("МЕНЮ",at:CGPoint(x:330,y:155),width:80){[weak self] in self?.controller?.openMenu()}
        for id in 0..<count {
            let y=laneY(id)
            let asphalt=SKShapeNode(rectOf:CGSize(width:570,height:55),cornerRadius:7)
            asphalt.position=CGPoint(x:0,y:y);asphalt.fillColor = SKColor(white:0.17,alpha:1)
            asphalt.strokeColor=SKColor.players[player(id)];asphalt.lineWidth=2;addChild(asphalt)
            for x in stride(from:-260.0,through:250.0,by:45) {
                let dash=SKShapeNode(rectOf:CGSize(width:20,height:2));dash.fillColor = .white.withAlphaComponent(0.5)
                dash.strokeColor = .clear;dash.position=CGPoint(x:x,y:y-26);addChild(dash)
            }
            for (x,color) in [(-260.0,SKColor.systemGreen),(250.0,SKColor.white)] {
                let line=SKShapeNode(rectOf:CGSize(width:7,height:53));line.fillColor=color
                line.strokeColor = .black;line.position=CGPoint(x:x,y:y);addChild(line)
            }
            let car=ArenaArt.avatar(player(id),mode:2)
            car.position=CGPoint(x:-248,y:y);car.setScale(0.9);car.zPosition=5;addChild(car);cars.append(car)
            let number=label("\(id+1)",at:CGPoint(x:-299,y:y),size:18,color:SKColor.players[player(id)])
            number.zPosition=6
            nextBotTap[id]=Double.random(in:0.14...0.32)
        }
        beginCountdown {[weak self] in self?.started=true}
    }
    override func touchesBegan(_ touches:Set<UITouch>,with event:UIEvent?){
        guard started && !ended else{return}
        for touch in touches {
            let p=touch.location(in:self)
            guard p.y<122 && p.y > -155 && abs(p.x)<310 else{continue}
            if let id=(0..<humans).min(by:{abs(laneY($0)-p.y)<abs(laneY($1)-p.y)}),abs(laneY(id)-p.y)<29 {tap(id)}
        }
    }
    private func tap(_ id:Int){
        guard finishedAt[id].isInfinite else{return}
        progress[id]=min(500,progress[id]+8)
        if id<humans {
            recentTaps[id].append(elapsed)
            recentTaps[id].removeAll{elapsed-$0>5}
            if recentTaps[id].count>=50 {AchievementCenter.shared.mark("tapBurst")}
        }
        cars[id].position.x = -248+CGFloat(progress[id])
        cars[id].run(.sequence([.scale(to:1.04,duration:0.04),.scale(to:0.9,duration:0.08)]))
        if progress[id]>=500 {
            finishedAt[id]=elapsed
            if firstFinish.isInfinite {firstFinish=elapsed}
            let flash=label("ФИНИШ!",at:CGPoint(x:205,y:laneY(id)+17),size:16,color:.systemYellow)
            flash.run(.sequence([.wait(forDuration:1),.removeFromParent()]))
        }
    }
    override func update(_ now:TimeInterval){
        if last==0 {last=now;return}
        let dt=min(0.05,now-last);last=now
        guard started && !ended else{return}
        elapsed+=dt;Store.shared.addTime(4,dt)
        for id in humans..<count where finishedAt[id].isInfinite && elapsed>=nextBotTap[id] {
            tap(id)
            let base=[0.27,0.20,0.16][Store.shared.difficulty%3]
            nextBotTap[id]=elapsed+max(0.115,base+Double.random(in:-0.045...0.075))
        }
        hud?.text=String(format:"%.1f с • %@",elapsed,(0..<count).map{"\($0+1):\(Int(progress[$0]/8))"}.joined(separator:"    "))
        if (0..<count).allSatisfy({!finishedAt[$0].isInfinite}) || elapsed>=min(30,firstFinish+8) {finish()}
    }
    private func finish(){
        guard !ended else{return};ended=true
        let order=(0..<count).sorted{a,b in
            if finishedAt[a] != finishedAt[b] {return finishedAt[a]<finishedAt[b]}
            return progress[a]>progress[b]
        }
        let best=order[0]
        presentVictory(at:[cars[best].position],draw:false){[weak self] in
            guard let self=self else{return}
            AchievementCenter.shared.recordMatch(game:4,winners:[self.player(best)],humans:self.humans,bots:self.bots,draw:false)
            Store.shared.record(self.player(best))
            if let tournament=self.tournament {
                tournament.award(order)
                if tournament.round>=tournament.games.count {Store.shared.completeTournament()}
                self.controller?.show(TournamentResultScene(size:self.size,controller:self.controller!,tournament:tournament,order:tournament.lastOrder))
            } else {
                let shade=SKShapeNode(rectOf:CGSize(width:480,height:190),cornerRadius:19)
                shade.fillColor = .black.withAlphaComponent(0.95);shade.strokeColor = .systemYellow;shade.zPosition=30;self.addChild(shade)
                let title=self.label("ПОБЕДИЛ ИГРОК \(self.player(best)+1)",at:CGPoint(x:0,y:55),size:23,color:.systemYellow);title.zPosition=31
                for (rank,id) in order.enumerated(){let line=self.label("\(rank+1). Игрок \(self.player(id)+1) • \(Int(self.progress[id]/8)) нажатий",at:CGPoint(x:0,y:18-CGFloat(rank)*25),size:15);line.zPosition=31}
                self.button("МЕНЮ",at:CGPoint(x:0,y:-92),width:160){[weak self] in self?.controller?.openMenu()}
                self.children.last?.zPosition=31
            }
        }
    }
}
