import UIKit
import SpriteKit

struct GravityCourse {
    let requiredCeiling:[Bool]
    let speed:CGFloat
    var length:CGFloat {CGFloat(requiredCeiling.count+2)*105}
    static let themes=["Зелёные холмы","Космическая станция","Пустыня","Ледяные пещеры","Вулкан","Футуристический город"]
    static let levels:[GravityCourse] = (0..<30).map { index in
        let theme=index/5,stage=index%5
        let gates=4+stage+theme
        let pattern=(0..<gates).map { step in
            // Every track has a safe floor start and enough travel between switches.
            step==0 ? false : ((step+theme+stage/2)%3 != 0)
        }
        return GravityCourse(requiredCeiling:pattern,speed:CGFloat(91+stage*5+theme*3))
    }
    func gate(_ index:Int)->CGFloat {CGFloat(index+1)*105+100}
}

final class GravityLevelScene:ArenaScene {
    let humans:Int,bots:Int
    init(size:CGSize,controller:GameController,humans:Int,bots:Int){
        self.humans=humans;self.bots=bots;super.init(size:size,controller:controller)
    }
    required init?(coder:NSCoder){fatalError()}
    private var page=0
    override func didMove(to view:SKView){draw()}
    private func draw(){
        removeAllChildren();buttons.removeAll();background()
        label("ГРАВИТАЦИЯ • 30 УРОВНЕЙ",at:CGPoint(x:0,y:160),size:25,color:.systemYellow)
        label(GravityCourse.themes[page],at:CGPoint(x:0,y:126),size:20)
        for stage in 0..<5 {
            let id=page*5+stage
            button("УРОВЕНЬ \(id+1)",at:CGPoint(x:CGFloat(stage)*145-290,y:0),width:135,color:SKColor(hue:CGFloat(page)/6,saturation:0.75,brightness:0.8,alpha:1)) {[weak self] in
                self?.controller?.startGame(35,humans:self?.humans ?? 1,bots:self?.bots ?? 0,track:id)
            }
        }
        button("◀",at:CGPoint(x:-150,y:-110),width:80){[weak self] in self?.page=(self!.page+5)%6;self?.draw()}
        label("\(page+1) / 6",at:CGPoint(x:0,y:-110),size:17)
        button("▶",at:CGPoint(x:150,y:-110),width:80){[weak self] in self?.page=(self!.page+1)%6;self?.draw()}
        button("НАЗАД",at:CGPoint(x:0,y:-160),width:150){[weak self] in self?.controller?.openMenu()}
    }
}

final class GravityScene:ArenaScene {
    let humans:Int,bots:Int,tournament:Tournament?,level:Int
    private var count:Int {humans+bots}
    private var course:GravityCourse {GravityCourse.levels[level%GravityCourse.levels.count]}
    private var lanes:[SKNode]=[],actors:[SKNode]=[]
    private var progress=Array(repeating:CGFloat.zero,count:4)
    private var vertical=Array(repeating:CGFloat(-16),count:4)
    private var verticalSpeed=Array(repeating:CGFloat.zero,count:4)
    private var ceiling=Array(repeating:false,count:4)
    private var alive=Array(repeating:true,count:4)
    private var finishedAt=Array(repeating:Double.infinity,count:4)
    private var botReady=Array(repeating:0.0,count:4)
    private var elapsed=0.0,last=0.0,firstFinish=Double.infinity
    private var started=false,ended=false
    private var hud:SKLabelNode?
    init(size:CGSize,controller:GameController,humans:Int,bots:Int,tournament:Tournament?,level:Int){
        self.humans=humans;self.bots=bots;self.tournament=tournament;self.level=level
        super.init(size:size,controller:controller)
    }
    required init?(coder:NSCoder){fatalError()}
    private func player(_ id:Int)->Int {tournament?.activeIDs[id] ?? id}
    private func laneY(_ id:Int)->CGFloat {CGFloat(count-1)*31-CGFloat(id)*62}
    override func didMove(to view:SKView){
        backgroundColor=SKColor(red:0.11,green:0.21,blue:0.42,alpha:1)
        label("\(GravityCourse.themes[level/5]) • УРОВЕНЬ \(level+1)",at:CGPoint(x:0,y:160),size:25,color:.systemYellow)
        hud=label(humans==1 ? "Касание свободной зоны меняет гравитацию" : "Коснись своего джойстика для смены гравитации",at:CGPoint(x:0,y:137),size:14)
        button("МЕНЮ",at:CGPoint(x:330,y:155),width:80){[weak self] in self?.controller?.openMenu()}
        for id in 0..<count {
            let y=laneY(id)
            let frame=SKShapeNode(rectOf:CGSize(width:656,height:58),cornerRadius:5)
            frame.position=CGPoint(x:0,y:y);frame.fillColor=SKColor(red:0.28,green:0.56,blue:0.74,alpha:1)
            frame.strokeColor=SKColor.players[player(id)];frame.lineWidth=2;addChild(frame)
            if id<humans && humans>1 {
                let stick=SKShapeNode(circleOfRadius:24)
                stick.fillColor=SKColor.players[player(id)].withAlphaComponent(0.32)
                stick.strokeColor=SKColor.players[player(id)];stick.lineWidth=3
                stick.position=CGPoint(x:-357,y:y);stick.zPosition=10;addChild(stick)
                let center=SKShapeNode(circleOfRadius:10);center.fillColor=SKColor.players[player(id)]
                center.strokeColor = .white;stick.addChild(center)
            }
            let mask=SKShapeNode(rectOf:CGSize(width:650,height:53));mask.fillColor = .white;mask.position.y=y
            let crop=SKCropNode();crop.maskNode=mask;addChild(crop)
            let lane=SKNode();lane.position=CGPoint(x:-302,y:y);crop.addChild(lane);lanes.append(lane)
            let sky=SKShapeNode(rectOf:CGSize(width:course.length+150,height:48))
            let palettes:[SKColor]=[.systemGreen,.systemIndigo,.systemOrange,.cyan,.systemRed,.systemPurple]
            sky.fillColor=palettes[level/5].withAlphaComponent(0.65)
            sky.strokeColor = .clear;sky.position.x=course.length/2;sky.zPosition = -2;lane.addChild(sky)
            for x in stride(from:CGFloat(0),through:course.length,by:55) {
                for yy in [-24.0,24.0] {
                    let platform=SKShapeNode(rectOf:CGSize(width:53,height:6),cornerRadius:2)
                    platform.fillColor=[SKColor.systemGreen,.systemGray,.systemBrown,.systemCyan,.systemOrange,.systemPurple][level/5]
                    platform.strokeColor = .white.withAlphaComponent(0.7)
                    platform.position=CGPoint(x:x,y:CGFloat(yy));lane.addChild(platform)
                }
            }
            for gate in course.requiredCeiling.indices {
                let x=course.gate(gate),ceilingRequired=course.requiredCeiling[gate]
                let hazard=SKShapeNode(rectOf:CGSize(width:22,height:21),cornerRadius:3)
                hazard.fillColor = .systemRed;hazard.strokeColor = .systemYellow;hazard.lineWidth=2
                hazard.position=CGPoint(x:x,y:ceilingRequired ? -13:13);lane.addChild(hazard)
                let arrows=SKLabelNode(text:ceilingRequired ? "↑":"↓")
                arrows.fontSize=18;arrows.fontColor = .white;arrows.position=CGPoint(x:x,y:ceilingRequired ? 4:-12)
                lane.addChild(arrows)
            }
            let finish=SKShapeNode(rectOf:CGSize(width:8,height:47))
            finish.fillColor = .white;finish.strokeColor = .black;finish.position.x=course.length-32;lane.addChild(finish)
            let avatar=ArenaArt.avatar(player(id),mode:15)
            avatar.setScale(0.52);avatar.position=CGPoint(x:0,y:-16);avatar.zPosition=4;lane.addChild(avatar);actors.append(avatar)
            let number=label("\(id+1)",at:CGPoint(x:-348,y:y),size:17,color:SKColor.players[player(id)])
            number.zPosition=6
        }
        beginCountdown {[weak self] in self?.started=true}
    }
    override func touchesBegan(_ touches:Set<UITouch>,with event:UIEvent?){
        guard started && !ended else{return}
        for touch in touches {
            let p=touch.location(in:self)
            if p.x>280 && p.y>130 {controller?.openMenu();continue}
            if humans==1 {
                if p.y<125 && p.y > -155 {flip(0)}
            } else if abs(p.x+357)<29,let id=(0..<humans).min(by:{abs(laneY($0)-p.y)<abs(laneY($1)-p.y)}),abs(laneY(id)-p.y)<29 {
                flip(id)
            }
        }
    }
    private func flip(_ id:Int){
        guard alive[id] && finishedAt[id].isInfinite else{return}
        ceiling[id].toggle()
        actors[id].run(.rotate(toAngle:ceiling[id] ? .pi:0,duration:0.18,shortestUnitArc:true))
    }
    override func update(_ now:TimeInterval){
        if last==0 {last=now;return}
        let dt=min(0.04,now-last);last=now
        guard started && !ended else{return}
        elapsed+=dt;Store.shared.addTime(35,dt)
        for id in 0..<count where alive[id] && finishedAt[id].isInfinite {
            let old=progress[id]
            let distance=course.speed*CGFloat(dt)
            if id>=humans,let gate=course.requiredCeiling.indices.first(where:{course.gate($0)>old}) {
                let required=course.requiredCeiling[gate]
                if ceiling[id] != required && course.gate(gate)-old<course.speed*0.32+16 && elapsed>=botReady[id] {
                    if Double.random(in:0...1)<[0.86,0.93,0.98][Store.shared.difficulty%3] {flip(id)}
                    botReady[id]=elapsed+Double.random(in:0.28...0.46)
                }
            }
            progress[id]=min(course.length,old+distance)
            verticalSpeed[id]+=CGFloat(ceiling[id] ? 490:-490)*CGFloat(dt)
            vertical[id]=max(-16,min(16,vertical[id]+verticalSpeed[id]*CGFloat(dt)))
            if abs(vertical[id])>=16 {verticalSpeed[id]=0}
            actors[id].position=CGPoint(x:progress[id],y:vertical[id])
            ArenaArt.animateActor(actors[id],velocity:CGVector(dx:course.speed,dy:verticalSpeed[id]),time:elapsed)
            lanes[id].position.x = -302-min(progress[id],course.length-420)
            if let gate=course.requiredCeiling.indices.first(where:{course.gate($0)>=old && course.gate($0)<progress[id]}) {
                let required=course.requiredCeiling[gate]
                if (required && vertical[id] < 6) || (!required && vertical[id] > -6) {
                    alive[id]=false
                    actors[id].run(.sequence([.group([.scale(to:0.12,duration:0.28),.fadeOut(withDuration:0.28)]),.removeFromParent()]))
                }
            }
            if progress[id]>=course.length-32 {finishedAt[id]=elapsed;if firstFinish.isInfinite {firstFinish=elapsed}}
        }
        hud?.text=String(format:"%.1f с • %@",elapsed,(0..<count).map{"\($0+1):\(Int(progress[$0]))"}.joined(separator:"   "))
        if (0..<count).allSatisfy({!alive[$0] || !finishedAt[$0].isInfinite}) || elapsed>=min(34,firstFinish+9) {finish()}
    }
    private func finish(){
        guard !ended else{return};ended=true
        let order=(0..<count).sorted{a,b in
            if finishedAt[a].isInfinite != finishedAt[b].isInfinite {return !finishedAt[a].isInfinite}
            if finishedAt[a] != finishedAt[b] {return finishedAt[a]<finishedAt[b]}
            return progress[a]>progress[b]
        }
        let draw=(0..<count).allSatisfy{abs(progress[$0]-progress[order[0]])<0.001 && finishedAt[$0]==finishedAt[order[0]]}
        presentVictory(at:draw ? []:[CGPoint(x:0,y:laneY(order[0]))],draw:draw){[weak self] in
            guard let self=self else{return}
            AchievementCenter.shared.recordMatch(game:35,winners:draw ? []:[self.player(order[0])],humans:self.humans,bots:self.bots,draw:draw)
            if draw {Store.shared.recordDraw()} else {Store.shared.record(self.player(order[0]))}
            if let tournament=self.tournament {
                tournament.award(order,draw:draw)
                if tournament.round>=tournament.games.count {Store.shared.completeTournament()}
                self.controller?.show(TournamentResultScene(size:self.size,controller:self.controller!,tournament:tournament,order:tournament.lastOrder))
            } else {
                let shade=SKShapeNode(rectOf:CGSize(width:530,height:225),cornerRadius:20)
                shade.fillColor = .black.withAlphaComponent(0.95);shade.strokeColor = .systemYellow;shade.zPosition=30;self.addChild(shade)
                let title=self.label(draw ? "НИЧЬЯ":"ПОБЕДИЛ ИГРОК \(self.player(order[0])+1)",at:CGPoint(x:0,y:70),size:23,color:.systemYellow);title.zPosition=31
                for (rank,id) in order.enumerated(){
                    let result=self.finishedAt[id].isInfinite ? "\(Int(self.progress[id])) м":"\(String(format:"%.2f",self.finishedAt[id])) с"
                    let line=self.label("\(rank+1). Игрок \(self.player(id)+1) • \(result)",at:CGPoint(x:0,y:25-CGFloat(rank)*27),size:16);line.zPosition=31
                }
                self.button("МЕНЮ",at:CGPoint(x:0,y:-108),width:160){[weak self] in self?.controller?.openMenu()}
                self.children.last?.zPosition=31
            }
        }
    }
}
