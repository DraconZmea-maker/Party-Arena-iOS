import UIKit
import SpriteKit

// Four independently operated pinball bats. Match state belongs only to this scene.
final class PinballScene: ArenaScene {
    let humans:Int, bots:Int, tournament:Tournament?
    private let arenaBounds=CGRect(x:-355,y:-139,width:710,height:278)
    private var bats:[SKNode]=[]
    private var batAngles:[CGFloat]=[]
    private var batTimers:[Double]=[0,0,0,0]
    private var botCooldown:[Double]=[0,0,0,0]
    private var ball=SKShapeNode(circleOfRadius:9)
    private var velocity=CGVector.zero
    private var score=[0,0], elapsed=0.0, last=0.0
    private var started=false, done=false, serving=false
    private var scoreLabel:SKLabelNode?
    private func distance(_ a:CGPoint,_ b:CGPoint)->CGFloat {hypot(a.x-b.x,a.y-b.y)}
    private func original(_ id:Int)->Int {tournament?.activeIDs[id] ?? id}
    private func team(_ id:Int)->Int {id==0 || id==3 ? 0:1}
    private func slot(_ id:Int)->CGPoint { [CGPoint(x:-310,y:-89),CGPoint(x:310,y:89),CGPoint(x:310,y:-89),CGPoint(x:-310,y:89)][id] }
    init(size:CGSize,controller:GameController,humans:Int,bots:Int,tournament:Tournament?){
        self.humans=humans;self.bots=bots;self.tournament=tournament
        super.init(size:size,controller:controller)
    }
    required init?(coder:NSCoder){fatalError()}
    override func didMove(to view:SKView){
        background()
        let field=SKShapeNode(rect:arenaBounds,cornerRadius:24)
        field.fillColor=SKColor(red:0.14,green:0.09,blue:0.31,alpha:1)
        field.strokeColor = .systemPurple;field.lineWidth=7;addChild(field)
        for x in [-355.0,355.0] {
            let goal=SKShapeNode(rectOf:CGSize(width:8,height:105),cornerRadius:3)
            goal.position=CGPoint(x:CGFloat(x),y:0);goal.fillColor=x<0 ? .systemRed:.systemBlue
            goal.strokeColor = .white;goal.lineWidth=2;addChild(goal)
        }
        for y in [-108.0,108.0] {
            let bumper=SKShapeNode(circleOfRadius:22);bumper.position=CGPoint(x:0,y:CGFloat(y))
            bumper.fillColor = .systemCyan;bumper.strokeColor = .white;bumper.lineWidth=4;addChild(bumper)
        }
        let origins=[CGPoint(x:-278,y:-64),CGPoint(x:278,y:64),CGPoint(x:278,y:-64),CGPoint(x:-278,y:64)]
        for id in 0..<4 {
            let bat=SKNode();bat.position=origins[id];addChild(bat);bats.append(bat)
            let hinge=SKShapeNode(circleOfRadius:11);hinge.fillColor = .white;hinge.strokeColor=team(id)==0 ? .systemRed:.systemBlue;hinge.lineWidth=4;bat.addChild(hinge)
            let blade=SKShapeNode(rectOf:CGSize(width:67,height:17),cornerRadius:8)
            blade.position.x=team(id)==0 ? 30:-30;blade.fillColor = .white;blade.strokeColor=team(id)==0 ? .systemRed:.systemBlue;blade.lineWidth=4;bat.addChild(blade)
            batAngles.append(team(id)==0 ? (id==0 ? -0.52:0.52):(id==1 ? 3.66:2.62))
            bat.zRotation=batAngles[id]
        }
        for id in 0..<humans {
            let stick=SKShapeNode(circleOfRadius:44*CGFloat(Store.shared.joystickScale))
            stick.position=slot(id);stick.fillColor=SKColor.players[original(id)].withAlphaComponent(0.26)
            stick.strokeColor=SKColor.players[original(id)];stick.lineWidth=3;stick.name="stick\(id)";stick.zPosition=10;addChild(stick)
        }
        ball.fillColor = .white;ball.strokeColor = .cyan;ball.lineWidth=2;ball.zPosition=8;addChild(ball)
        scoreLabel=label("0 : 0",at:CGPoint(x:0,y:157),size:28,color:.systemYellow)
        button("МЕНЮ",at:CGPoint(x:320,y:163),width:80){[weak self] in self?.controller?.openMenu()}
        beginCountdown{[weak self] in self?.started=true;self?.serve()}
    }
    private func serve(){
        ball.position = .zero
        let side:CGFloat=Bool.random() ? 1:-1
        velocity=CGVector(dx:side*CGFloat.random(in:300...360),dy:CGFloat.random(in:-125...125))
        serving=false
    }
    private func flip(_ id:Int){
        guard id>=0 && id<4 && batTimers[id]<=0 && !done && started else{return}
        batTimers[id]=0.34
    }
    override func touchesBegan(_ touches:Set<UITouch>,with event:UIEvent?){
        for touch in touches {
            let p=touch.location(in:self),hit=atPoint(p)
            if let name=hit.name ?? hit.parent?.name,let action=buttons[name]{action();continue}
            guard started && !done else{continue}
            if let id=(0..<humans).min(by:{distance(slot($0),p)<distance(slot($1),p)}),distance(slot(id),p)<70*CGFloat(Store.shared.joystickScale){
                if humans==2 {for bat in 0..<4 where team(bat)==team(id){flip(bat)}}
                else {flip(id)}
            } else if humans==1 {flip(0);flip(3)}
        }
    }
    override func update(_ now:TimeInterval){
        if last==0 {last=now;return}
        let dt=min(0.04,now-last);last=now
        guard started && !done else{return}
        elapsed+=dt;Store.shared.addTime(17,dt)
        if serving {return}
        for id in 0..<4 {
            batTimers[id]=max(0,batTimers[id]-dt)
            let swing:CGFloat=batTimers[id]>0 ? sin(CGFloat(batTimers[id]/0.34) * .pi)*0.96:0
            bats[id].zRotation=batAngles[id]+(team(id)==0 ? 1:-1)*(id%3==0 ? 1:-1)*swing
            if id>=humans || (humans==2 && id>=2) {
                botCooldown[id]=max(0,botCooldown[id]-dt)
                if botCooldown[id]<=0 && abs(ball.position.x-bats[id].position.x)<105 &&
                    abs(ball.position.y-bats[id].position.y)<74 && (team(id)==0 ? velocity.dx<0:velocity.dx>0) {
                    botCooldown[id]=Double.random(in:0.25...0.5)
                    if Double.random(in:0...1)>0.18 {flip(id)}
                }
            }
        }
        // Substeps prevent a fast ball from tunnelling through a bat or bumper.
        let steps=max(1,Int(ceil(hypot(velocity.dx,velocity.dy)*CGFloat(dt)/5)))
        let step=CGFloat(dt)/CGFloat(steps)
        for _ in 0..<steps {
            let previous=ball.position
            ball.position.x+=velocity.dx*step;ball.position.y+=velocity.dy*step
            if abs(ball.position.y)>arenaBounds.maxY-10 {
                ball.position.y=max(arenaBounds.minY+10,min(arenaBounds.maxY-10,ball.position.y));velocity.dy = -velocity.dy
            }
            for y in [-108.0,108.0] {
                let center=CGPoint(x:0,y:CGFloat(y)),dx=ball.position.x-center.x,dy=ball.position.y-center.y
                let d=hypot(dx,dy)
                if d<31 && d>0 {let nx=dx/d,ny=dy/d;ball.position=CGPoint(x:center.x+nx*31,y:center.y+ny*31)
                    let dot=velocity.dx*nx+velocity.dy*ny
                    if dot<0 {velocity.dx-=2*dot*nx;velocity.dy-=2*dot*ny}
                }
            }
            for id in 0..<4 {
                let bat=bats[id],vector=CGVector(dx:cos(bat.zRotation),dy:sin(bat.zRotation))
                let rel=CGVector(dx:ball.position.x-bat.position.x,dy:ball.position.y-bat.position.y)
                let along=rel.dx*vector.dx+rel.dy*vector.dy
                let normal=abs(rel.dx*vector.dy-rel.dy*vector.dx)
                let approaching=team(id)==0 ? velocity.dx<0:velocity.dx>0
                if approaching && along>0 && along<72 && normal<18 &&
                    abs(previous.x-ball.position.x)+abs(previous.y-ball.position.y)>0 {
                    let sign:CGFloat=team(id)==0 ? 1:-1
                    let speed=min(490,max(310,hypot(velocity.dx,velocity.dy)+CGFloat(batTimers[id]>0 ? 45:0)))
                    velocity=CGVector(dx:sign*speed*0.87,dy:max(-205,min(205,velocity.dy*0.35+rel.dy*2)))
                    ball.position.x+=sign*5
                }
            }
            if abs(ball.position.x)>arenaBounds.maxX-9 {
                if abs(ball.position.y)<52 {
                    score[ball.position.x<0 ? 1:0]+=1
                    scoreLabel?.text="\(score[0]) : \(score[1])"
                    serving=true
                    run(.sequence([.wait(forDuration:0.7),.run{[weak self] in self?.serve()}]))
                    break
                }
                ball.position.x=max(arenaBounds.minX+9,min(arenaBounds.maxX-9,ball.position.x));velocity.dx = -velocity.dx
            }
        }
        if elapsed>=45 {finish()}
    }
    private func finish(){
        guard !done else{return};done=true
        let draw=score[0]==score[1]
        let winner=score[0]>score[1] ? 0:1
        let participants=Array(0..<(humans+bots))
        let order=participants.sorted{team($0)==team($1) ? $0<$1:team($0)==winner}
        let winners=draw ? []:participants.filter{team($0)==winner}
        presentVictory(at:winners.map{slot($0)},draw:draw){[weak self] in
            guard let self=self else{return}
            AchievementCenter.shared.recordMatch(game:17,winners:winners.map{self.original($0)},humans:self.humans,bots:self.bots,draw:draw)
            if draw {Store.shared.recordDraw()} else if let first=winners.first {Store.shared.record(self.original(first))}
            if let tournament=self.tournament {
                tournament.awardTeams(winners,order:order,draw:draw)
                if tournament.round>=tournament.games.count {Store.shared.completeTournament()}
                self.controller?.show(TournamentResultScene(size:self.size,controller:self.controller!,tournament:tournament,order:tournament.lastOrder))
            } else {
                self.button("МЕНЮ",at:CGPoint(x:0,y:-155),width:145){[weak self] in self?.controller?.openMenu()}
            }
        }
    }
}
