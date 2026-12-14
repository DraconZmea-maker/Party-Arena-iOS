import UIKit
import SpriteKit

final class MemoryGameScene: ArenaScene {
    let humans:Int,bots:Int,tournament:Tournament?
    private var count:Int {humans+bots}
    private var pattern:[Int]=[]
    private var progress=Array(repeating:0,count:4)
    private var alive=Array(repeating:true,count:4)
    private var score=Array(repeating:0,count:4)
    private var complete=Array(repeating:false,count:4)
    private var round=1,phase=0
    private var elapsed=0.0,last=0.0,phaseEnd=0.0,botReady=0.0
    private var ended=false,started=false
    private let palette:[SKColor]=[SKColor(red:244/255,green:67/255,blue:54/255,alpha:1), SKColor(red:33/255,green:150/255,blue:243/255,alpha:1), SKColor(red:76/255,green:175/255,blue:80/255,alpha:1), SKColor(red:255/255,green:235/255,blue:59/255,alpha:1), SKColor(red:255/255,green:152/255,blue:0,alpha:1), SKColor(red:156/255,green:39/255,blue:176/255,alpha:1), SKColor(red:0,green:188/255,blue:212/255,alpha:1), SKColor(red:233/255,green:30/255,blue:99/255,alpha:1), SKColor(red:121/255,green:85/255,blue:72/255,alpha:1)]
    private var status:SKLabelNode?
    init(size:CGSize,controller:GameController,humans:Int,bots:Int,tournament:Tournament?){
        self.humans=humans;self.bots=bots;self.tournament=tournament
        super.init(size:size,controller:controller)
    }
    required init?(coder:NSCoder){fatalError()}
    override func didMove(to view:SKView){
        background()
        label("ПОВТОРИ ЦВЕТ",at:CGPoint(x:0,y:165),size:25,color:.systemYellow)
        status=label("",at:CGPoint(x:0,y:135),size:15)
        button("МЕНЮ",at:CGPoint(x:323,y:156),width:80){[weak self] in self?.controller?.openMenu()}
        beginRound()
        beginCountdown {[weak self] in self?.started=true}
    }
    private func origin(_ id:Int)->CGPoint {
        if humans==1 {return CGPoint(x:0,y:-19)}
        if humans==2 {return CGPoint(x:id==0 ? -195:195,y:-27)}
        return [CGPoint(x:-200,y:-100),CGPoint(x:200,y:48),CGPoint(x:-200,y:48),CGPoint(x:200,y:-100)][id]
    }
    private func beginRound(){
        phase=0;progress=Array(repeating:0,count:4);complete=Array(repeating:false,count:4)
        pattern=(0..<ArenaRules.memoryLength(round)).map{_ in Int.random(in:0..<9)}
        phaseEnd=elapsed+7
        drawBoard()
    }
    private func drawBoard(){
        for child in children where child.name?.hasPrefix("memory") == true {child.removeFromParent()}
        let side:CGFloat=humans==1 ? 40:humans==2 ? 34:27
        let spacing=side+5
        for id in 0..<humans {
            let center=origin(id)
            let name=label("\(["КРАСНЫЙ","СИНИЙ","ЗЕЛЁНЫЙ","ЖЁЛТЫЙ"][id])",at:CGPoint(x:center.x,y:center.y+76),size:13,color:SKColor.players[id])
            name.name="memoryHeader"
            let maxDots=min(12,pattern.count)
            for i in 0..<maxDots {
                let dot=SKShapeNode(circleOfRadius:humans==1 ? 8:6)
                dot.position=CGPoint(x:center.x+(CGFloat(i)-CGFloat(maxDots-1)/2)*CGFloat(humans==1 ? 21:16),y:center.y+54)
                dot.fillColor=phase==0 ? palette[pattern[i]] : i<progress[id] ? .systemGreen:alive[id] ? .white:.systemRed
                dot.strokeColor = .white;dot.lineWidth=1.2;dot.name="memoryDot\(id)_\(i)";addChild(dot)
            }
            for index in 0..<9 {
                let tile=SKShapeNode(rectOf:CGSize(width:side,height:side),cornerRadius:6)
                tile.position=CGPoint(x:center.x+CGFloat(index%3-1)*spacing,y:center.y-14+CGFloat(1-index/3)*spacing)
                tile.fillColor=palette[index];tile.strokeColor = .white;tile.lineWidth=2
                tile.name="memoryTile\(id)_\(index)";addChild(tile)
            }
        }
        status?.text=phase==0 ? "Раунд \(round) • запоминай 7 секунд" : "Раунд \(round) • нажимай цвета по порядку"
    }
    override func touchesEnded(_ touches:Set<UITouch>,with event:UIEvent?){
        for touch in touches {
            let hit=atPoint(touch.location(in:self))
            var node:SKNode?=hit
            var name=""
            while let current=node {
                if let candidate=current.name,buttons[candidate] != nil {buttons[candidate]?();break}
                if let candidate=current.name,candidate.hasPrefix("memoryTile") {name=candidate;break}
                node=current.parent
            }
            guard started,phase==1,!ended,name.hasPrefix("memoryTile") else{continue}
            let parts=name.dropFirst(10).split(separator:"_")
            guard parts.count==2,let id=Int(parts[0]),let tile=Int(parts[1]),id<humans else{continue}
            answer(id,tile)
        }
    }
    private func answer(_ id:Int,_ tile:Int){
        guard phase==1,!ended,alive[id],!complete[id],progress[id]<pattern.count else{return}
        let right=tile==pattern[progress[id]]
        let index=progress[id]
        progress[id]+=1
        if let dot=childNode(withName:"memoryDot\(id)_\(index)") as? SKShapeNode {dot.fillColor=right ? .systemGreen:.systemRed}
        if let square=childNode(withName:"memoryTile\(id)_\(tile)") {
            square.run(.sequence([.scale(to:1.22,duration:0.1),.scale(to:1,duration:0.15)]))
        }
        if !right {alive[id]=false;complete[id]=true}
        else if progress[id]==pattern.count {score[id]+=1;complete[id]=true}
        resolveRound()
    }
    private func resolveRound(){
        guard phase==1 else{return}
        if alive.prefix(count).filter({$0}).count<=1 {finish();return}
        if complete.prefix(count).allSatisfy({$0}) {
            phase=2;phaseEnd=elapsed+0.8
            status?.text="Раунд \(round) завершён"
        }
    }
    override func update(_ time:TimeInterval){
        if last==0 {last=time;return}
        let dt=min(0.05,time-last);last=time
        if ended || !started{return}
        elapsed+=dt;Store.shared.addTime(24,dt)
        if phase==0 && elapsed>=phaseEnd {phase=1;phaseEnd=elapsed+20;botReady=elapsed+0.65;drawBoard()}
        else if phase==1 {
            if elapsed>=botReady {
                botReady=elapsed+0.55
                let chance=[0.72,0.87,0.96][Store.shared.difficulty%3]
                for id in humans..<count where alive[id] && !complete[id] {
                    let correct=pattern[progress[id]]
                    answer(id,Double.random(in:0...1)<chance ? correct:(correct+Int.random(in:1...8))%9)
                }
            }
            if elapsed>=phaseEnd {
                for id in 0..<count where !complete[id] {alive[id]=false;complete[id]=true}
                finish()
            }
        } else if phase==2 && elapsed>=phaseEnd {round+=1;beginRound()}
    }
    private func finish(){
        guard !ended else{return};ended=true
        let winners=(0..<count).filter{alive[$0]}
        let draw=winners.isEmpty
        let order=(0..<count).sorted{alive[$0] != alive[$1] ? alive[$0] : score[$0]>score[$1]}
        presentVictory(at:winners.map{$0<humans ? origin($0):CGPoint.zero},draw:draw){[weak self] in
            guard let self=self else{return}
            AchievementCenter.shared.recordMatch(game:24,winners:draw ? []:[self.tournament?.activeIDs[order[0]] ?? order[0]],humans:self.humans,bots:self.bots,draw:draw)
            if draw {Store.shared.recordDraw()}else{Store.shared.record(self.tournament?.activeIDs[order[0]] ?? order[0])}
            if let tournament=self.tournament {
                tournament.award(order,draw:draw)
                if tournament.round>=tournament.games.count {Store.shared.completeTournament()}
                self.controller?.show(TournamentResultScene(size:self.size,controller:self.controller!,tournament:tournament,order:tournament.lastOrder))
            } else {
                let shade=SKShapeNode(rectOf:CGSize(width:520,height:240),cornerRadius:22)
                shade.fillColor = .black;shade.strokeColor = .systemYellow;shade.zPosition=40;self.addChild(shade)
                let title=self.label(draw ? "НИЧЬЯ":"ПОБЕДИЛ \(order[0]+1)-Й ИГРОК",at:CGPoint(x:0,y:57),size:25)
                title.zPosition=41
                self.button("МЕНЮ",at:CGPoint(x:0,y:-70),width:170){[weak self] in self?.controller?.openMenu()}
                self.children.last?.zPosition=41
            }
        }
    }
}
