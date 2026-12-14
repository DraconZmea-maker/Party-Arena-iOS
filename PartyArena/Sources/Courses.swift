import UIKit
import SpriteKit

final class ParkourLevelScene:ArenaScene {
    let humans:Int,bots:Int
    init(size:CGSize,controller:GameController,humans:Int,bots:Int){self.humans=humans;self.bots=bots;super.init(size:size,controller:controller)}
    required init?(coder:NSCoder){fatalError()}
    override func didMove(to view:SKView){
        background();label("ПАРКУР • 15 УРОВНЕЙ",at:CGPoint(x:0,y:156),size:26,color:.systemYellow)
        for id in 0..<15 {
            let x=CGFloat(id%5)*145-290,y=CGFloat(1-id/5)*96-10
            button("УРОВЕНЬ \(id+1)",at:CGPoint(x:x,y:y),width:135){[weak self] in
                guard let self=self else{return}
                self.controller?.startGame(15,humans:self.humans,bots:self.bots,track:id)
            }
        }
        button("НАЗАД",at:CGPoint(x:0,y:-166),width:130){[weak self] in self?.controller?.openMenu()}
    }
}

final class CourseScene: ArenaScene {
    let game:Int,humans:Int,bots:Int,tournament:Tournament?
    let track:Int
    private var cars:[SKNode]=[],velocity:[CGVector]=[],steering:[CGVector]=[]
    private var nextGate:[Int]=[],laps:[Int]=[],checkpoints:[CGFloat]=[],jump:[CGFloat]=[],finished:[Bool]=[]
    private var elapsed=0.0,last=0.0
    private var hud:SKLabelNode?
    private var racePoints:[CGPoint]=[]
    private var finishPoint=CGPoint.zero,finishDirection=CGVector(dx:1,dy:0)
    private var done=false,started=false
    private var activeSticks:[ObjectIdentifier:Int]=[:]
    private var blockedTime:[Double]=[],reverseTime:[Double]=[]
    private var parkourPits:[CGFloat]=[]
    private var recovering=Set<Int>()
    private var count:Int {humans+bots}
    private func original(_ id:Int)->Int{tournament?.activeIDs[id] ?? id}
    init(size:CGSize,controller:GameController,game:Int,humans:Int,bots:Int,tournament:Tournament?,track:Int=0){
        self.game=game;self.humans=humans;self.bots=bots;self.tournament=tournament;self.track=track
        super.init(size:size,controller:controller)
    }
    required init?(coder:NSCoder){fatalError()}
    override func didMove(to view:SKView){
        background()
        if game==2 {drawTrack()} else {drawParkour()}
        label(game==2 ? ["ГОРОД","ПУСТЫНЯ","ЛЕС","СНЕГ","АВТОДРОМ"][track%5] : "ПАРКУР • УРОВЕНЬ \(track%15+1)",at:CGPoint(x:0,y:158),size:26,color:.systemYellow)
        hud=label("",at:CGPoint(x:0,y:132),size:14)
        button("МЕНЮ",at:CGPoint(x:320,y:155),width:80){[weak self] in self?.controller?.openMenu()}
        let starts:[CGPoint]=game==2 ?
            [CGPoint(x:-218,y:-82),CGPoint(x:-180,y:-82),CGPoint(x:-218,y:-56),CGPoint(x:-180,y:-56)] :
            [CGPoint(x:-240,y:-70),CGPoint(x:-228,y:-65),CGPoint(x:-216,y:-70),CGPoint(x:-204,y:-65)]
        for id in 0..<count {
            let model=ArenaArt.avatar(original(id),mode:game)
            model.position=starts[id];model.zPosition=5;addChild(model);cars.append(model)
            velocity.append(.zero);steering.append(.zero);nextGate.append(1);laps.append(0)
            blockedTime.append(0);reverseTime.append(0)
            checkpoints.append(-240);jump.append(0);finished.append(false)
        }
        for id in 0..<humans {
            let center=corner(id),radius=44*CGFloat(Store.shared.joystickScale)
            let stick=SKShapeNode(circleOfRadius:radius)
            stick.fillColor=SKColor.players[original(id)].withAlphaComponent(0.22)
            stick.strokeColor=SKColor.players[original(id)];stick.position=center;stick.name="stick\(id)"
            stick.zPosition=12;addChild(stick)
        }
        beginCountdown {[weak self] in self?.started=true}
    }
    private func corner(_ id:Int)->CGPoint {
        [CGPoint(x:-300,y:-105),CGPoint(x:300,y:60),CGPoint(x:-300,y:60),CGPoint(x:300,y:-105)][id]
    }
    private func drawTrack(){
        let presets:[[CGPoint]]=[
            [CGPoint(x:-215,y:-70),CGPoint(x:-100,y:-86),CGPoint(x:120,y:-80),CGPoint(x:220,y:-30),CGPoint(x:160,y:70),CGPoint(x:-115,y:83),CGPoint(x:-220,y:25)],
            [CGPoint(x:-210,y:-70),CGPoint(x:-45,y:-80),CGPoint(x:158,y:-63),CGPoint(x:220,y:37),CGPoint(x:93,y:83),CGPoint(x:-125,y:68),CGPoint(x:-228,y:12)],
            [CGPoint(x:-215,y:-70),CGPoint(x:-95,y:-76),CGPoint(x:90,y:-86),CGPoint(x:200,y:-25),CGPoint(x:135,y:65),CGPoint(x:-125,y:78),CGPoint(x:-205,y:30)],
            [CGPoint(x:-210,y:-72),CGPoint(x:16,y:-82),CGPoint(x:208,y:-45),CGPoint(x:185,y:61),CGPoint(x:-55,y:82),CGPoint(x:-215,y:28)],
            [CGPoint(x:-215,y:-70),CGPoint(x:0,y:-79),CGPoint(x:215,y:-65),CGPoint(x:220,y:55),CGPoint(x:0,y:80),CGPoint(x:-210,y:60)]
        ]
        racePoints=presets[track%5]
        let path=CGMutablePath()
        let last=racePoints.last!,first=racePoints[0]
        path.move(to:CGPoint(x:(last.x+first.x)/2,y:(last.y+first.y)/2))
        for index in racePoints.indices {
            let point=racePoints[index],next=racePoints[(index+1)%racePoints.count]
            path.addQuadCurve(to:CGPoint(x:(point.x+next.x)/2,y:(point.y+next.y)/2),control:point)
        }
        path.closeSubpath()
        let verge=SKShapeNode(path:path)
        verge.strokeColor=track==1 ? .systemOrange:track==3 ? .white:.systemGreen
        verge.lineWidth=88;verge.fillColor = .clear;verge.zPosition = -2;addChild(verge)
        let road=SKShapeNode(path:path)
        road.strokeColor=SKColor(white:0.22,alpha:1);road.lineWidth=65;road.fillColor = .clear
        road.zPosition = -1;addChild(road)
        let stripe=SKShapeNode(path:path)
        stripe.strokeColor = .white.withAlphaComponent(0.65);stripe.lineWidth=2
        stripe.zPosition=0;addChild(stripe)
        let before=racePoints.last!,after=racePoints[1],center=racePoints[0]
        let dx=after.x-before.x,dy=after.y-before.y,mag=max(1,hypot(dx,dy))
        finishDirection=CGVector(dx:dx/mag,dy:dy/mag)
        // The quadratic track passes near this point, not exactly through its control point.
        finishPoint=CGPoint(x:(before.x+6*center.x+after.x)/8,y:(before.y+6*center.y+after.y)/8)
        for row in 0..<8 {for col in 0..<2 {
            let lateral=(CGFloat(row)-3.5)*7.5,forward=(CGFloat(col)-0.5)*7
            let tile=SKShapeNode(rectOf:CGSize(width:7,height:7.5))
            tile.position=CGPoint(x:finishPoint.x-finishDirection.dy*lateral+finishDirection.dx*forward,
                                  y:finishPoint.y+finishDirection.dx*lateral+finishDirection.dy*forward)
            tile.zRotation=atan2(finishDirection.dy,finishDirection.dx)
            tile.fillColor=(row+col)%2==0 ? .white:.black;tile.strokeColor = .clear
            tile.zPosition=2;addChild(tile)
        }}
        if track%5==2 {
            for i in 0..<14 {
                let x=CGFloat((i*89)%500)-250,y=i%2==0 ? CGFloat(102+i%3*3):CGFloat(-111-i%3*4)
                let trunk=SKShapeNode(rectOf:CGSize(width:7,height:14),cornerRadius:2)
                trunk.fillColor = .brown;trunk.strokeColor = .clear
                trunk.position=CGPoint(x:x,y:y-8);trunk.zPosition=0;addChild(trunk)
                let canopy=CGMutablePath()
                canopy.move(to:CGPoint(x:-13,y:-9));canopy.addLine(to:CGPoint(x:0,y:19))
                canopy.addLine(to:CGPoint(x:13,y:-9));canopy.closeSubpath()
                let crown=SKShapeNode(path:canopy)
                crown.fillColor = SKColor(red:0.05,green:0.35+CGFloat(i%3)*0.08,blue:0.15,alpha:1)
                crown.strokeColor = .systemGreen;crown.position=CGPoint(x:x,y:y)
                crown.zPosition=1;addChild(crown)
            }
        }
    }
    private func drawParkour(){
        let map=track%3
        let stage=track/3
        parkourPits=map==0 ? [-86+CGFloat(stage*4),114-CGFloat(stage*5)]:map==1 ? [-117+CGFloat(stage*3),81+CGFloat(stage*4)]:[-50-CGFloat(stage*5),147-CGFloat(stage*4)]
        let sky=SKShapeNode(rectOf:CGSize(width:540,height:220))
        sky.fillColor = [SKColor.systemOrange,.systemIndigo,.systemCyan][map].withAlphaComponent(0.25)
        sky.strokeColor = .clear;sky.zPosition = -3;addChild(sky)
        for i in 0..<18 {
            let x=CGFloat(i)*30-255
            guard !parkourPits.contains(where:{abs($0-x)<24}) else{continue}
            let ground=SKShapeNode(rectOf:CGSize(width:31,height:23))
            ground.fillColor = map==0 ? .brown:map==1 ? .darkGray:.white
            ground.strokeColor = map==2 ? .cyan:.black;ground.position=CGPoint(x:x,y:-102)
            ground.zPosition = -1;addChild(ground)
        }
        for i in 0..<8 {
            let x=parkourObstacle(i)
            let block=SKShapeNode(rectOf:CGSize(width:i%3==0 ? 32:44,height:12),cornerRadius:3)
            block.position=CGPoint(x:x,y:CGFloat(i%3)*25-82)
            block.fillColor=i%4==0 ? .systemRed:.systemGray;block.strokeColor = .white
            block.name="obstacle\(i)";addChild(block)
            if i%4==0 {
                let spike=SKShapeNode(circleOfRadius:8);spike.fillColor = .orange;spike.strokeColor = .white
                spike.position=CGPoint(x:x,y:block.position.y+13);addChild(spike)
            }
            if i%3==1 {
                let flag=SKShapeNode(rectOf:CGSize(width:3,height:45))
                flag.position=CGPoint(x:x+20,y:-66);flag.fillColor = .systemGreen;flag.strokeColor = .clear
                addChild(flag)
            }
        }
        let moving=SKShapeNode(rectOf:CGSize(width:42,height:9),cornerRadius:4)
        moving.fillColor = .systemYellow;moving.strokeColor = .white
        moving.position=CGPoint(x:parkourPits[1],y:-28);moving.zPosition=2;addChild(moving)
        moving.run(.repeatForever(.sequence([.moveBy(x:0,y:25,duration:1.1),.moveBy(x:0,y:-25,duration:1.1)])))
        let finish=SKShapeNode(rectOf:CGSize(width:8,height:205))
        finish.position=CGPoint(x:245,y:0);finish.fillColor = .systemYellow;finish.strokeColor = .clear
        addChild(finish)
    }
    private func parkourObstacle(_ i:Int)->CGFloat {
        CGFloat(i)*67-220+CGFloat((track/3+i*7)%5-2)*CGFloat(2+track/3)
    }
    override func touchesBegan(_ touches:Set<UITouch>,with event:UIEvent?){
        for touch in touches {
            let p=touch.location(in:self),name=atPoint(p).name ?? ""
            if let action=buttons[name]{action();continue}
            if !started || done {continue}
            let near=(0..<humans).min{distance(corner($0),p)<distance(corner($1),p)} ?? 0
            if distance(corner(near),p)<CGFloat(70*Store.shared.joystickScale) {
                activeSticks[ObjectIdentifier(touch)]=near
                updateStick(near,p)
            } else {
                let id=humans==1 ? 0:humans==2 ? (p.x<0 ? 0:1):
                    p.y<0 ? (p.x<0 ? 0:min(1,humans-1)) : (p.x<0 ? min(2,humans-1):humans-1)
                if game==2 {velocity[id].dx *= 0.55;velocity[id].dy *= 0.55}
                else if jump[id] <= 0 {jump[id]=0.7}
            }
        }
    }
    override func touchesMoved(_ touches:Set<UITouch>,with event:UIEvent?){
        guard started && !done else{return}
        for touch in touches {
            if let id=activeSticks[ObjectIdentifier(touch)] {updateStick(id,touch.location(in:self))}
        }
    }
    override func touchesEnded(_ touches:Set<UITouch>,with event:UIEvent?){
        for touch in touches {
            if let id=activeSticks.removeValue(forKey:ObjectIdentifier(touch)) {steering[id] = .zero}
        }
    }
    override func touchesCancelled(_ touches:Set<UITouch>,with event:UIEvent?){touchesEnded(touches,with:event)}
    private func updateStick(_ id:Int,_ p:CGPoint){
        let c=corner(id),dx=p.x-c.x,dy=p.y-c.y,sensitivity:[CGFloat]=[1.25,1,0.8],mag=max(44*CGFloat(Store.shared.joystickScale)*sensitivity[Store.shared.option("joystickSensitivity")%3],hypot(dx,dy))
        steering[id]=CGVector(dx:dx/mag,dy:dy/mag)
    }
    override func update(_ now:TimeInterval){
        if last==0 {last=now;return}
        let dt=min(0.05,now-last);last=now
        if done || !started{return}
        elapsed+=dt;Store.shared.addTime(game,dt)
        for id in 0..<count where !finished[id] {
            if game==2 {drive(id,dt)} else {runParkour(id,dt)}
        }
        if game==2 {resolveCarContacts()}
        for id in cars.indices where game==15 && !finished[id] {
            ArenaArt.animateActor(cars[id],velocity:CGVector(dx:steering[id].dx*130,dy:0),time:elapsed)
        }
        let raceOrder=cars.indices.sorted{laps[$0]==laps[$1] ? nextGate[$0]>nextGate[$1]:laps[$0]>laps[$1]}
        hud?.text=game==2 ?
            String(format:"%.1f с • место %d/%d • круг %d/3",elapsed,(raceOrder.firstIndex(of:0) ?? 0)+1,count,min(3,laps[0]+1)) :
            String(format:"%.1f с • впереди %@",elapsed,["🔴","🔵","🟢","🟡"][cars.indices.max(by:{cars[$0].position.x<cars[$1].position.x}) ?? 0])
        if elapsed>=120 {end()}
    }
    private func drive(_ id:Int,_ dt:Double){
        let p=cars[id].position
        let goal=nextGate[id]==0 ? CGPoint(x:finishPoint.x+finishDirection.dx*24,y:finishPoint.y+finishDirection.dy*24):racePoints[nextGate[id]]
        if id>=humans {
            let dx=goal.x-p.x,dy=goal.y-p.y,mag=max(1,hypot(dx,dy))
            let obstacle=cars.indices.first{other in
                other != id && distance(cars[other].position,p)<54 && distance(cars[other].position,goal)<distance(p,goal)
            }
            if reverseTime[id]>0 {
                reverseTime[id]-=dt
                steering[id]=CGVector(dx:-dx/mag,dy:-dy/mag)
            } else if obstacle != nil {
                let side:CGFloat=id%2==0 ? 1:-1
                steering[id]=CGVector(dx:(dx-dy*side*0.8)/mag,dy:(dy+dx*side*0.8)/mag)
            } else {steering[id]=CGVector(dx:dx/mag,dy:dy/mag)}
            if hypot(velocity[id].dx,velocity[id].dy)<12 && distance(p,goal)>45 {blockedTime[id]+=dt}
            else {blockedTime[id]=max(0,blockedTime[id]-dt*2)}
            if blockedTime[id]>0.8 {blockedTime[id]=0;reverseTime[id]=0.55}
        }
        let push=CGFloat(210*dt)
        velocity[id].dx += steering[id].dx*push;velocity[id].dy += steering[id].dy*push
        let speed=hypot(velocity[id].dx,velocity[id].dy),limit:CGFloat=160
        if speed>limit {velocity[id].dx*=limit/speed;velocity[id].dy*=limit/speed}
        var nearestPoint=CGPoint.zero
        let nearest=racePoints.indices.map{index -> CGFloat in
            let a=racePoints[index],b=racePoints[(index+1)%racePoints.count]
            let dx=b.x-a.x,dy=b.y-a.y
            let t=max(0,min(1,((p.x-a.x)*dx+(p.y-a.y)*dy)/max(1,dx*dx+dy*dy)))
            let point=CGPoint(x:a.x+t*dx,y:a.y+t*dy),d=distance(p,point)
            if nearestPoint == .zero || d<distance(p,nearestPoint){nearestPoint=point}
            return d
        }.min() ?? 0
        let offTrack=nearest>35
        velocity[id].dx*=offTrack ? 0.9:0.985
        velocity[id].dy*=offTrack ? 0.9:0.985
        if nearest>57 {
            velocity[id].dx *= -0.35;velocity[id].dy *= -0.35
            cars[id].position=nearestPoint
        }
        cars[id].position.x+=velocity[id].dx*CGFloat(dt)
        cars[id].position.y+=velocity[id].dy*CGFloat(dt)
        cars[id].zRotation=atan2(velocity[id].dy,velocity[id].dx)
        if nextGate[id]==0 {
            let oldProjection=(p.x-finishPoint.x)*finishDirection.dx+(p.y-finishPoint.y)*finishDirection.dy
            let newPosition=cars[id].position
            let newProjection=(newPosition.x-finishPoint.x)*finishDirection.dx+(newPosition.y-finishPoint.y)*finishDirection.dy
            let lateral=abs(-(newPosition.x-finishPoint.x)*finishDirection.dy+(newPosition.y-finishPoint.y)*finishDirection.dx)
            if oldProjection<0 && newProjection>=0 && lateral<31 && !offTrack &&
                velocity[id].dx*finishDirection.dx+velocity[id].dy*finishDirection.dy>0 {
                nextGate[id]=1;laps[id]+=1
                if laps[id]>=3 {finished[id]=true;end(winner:id)}
            }
        } else if distance(cars[id].position,goal)<36 && !offTrack {
            nextGate[id]=(nextGate[id]+1)%racePoints.count
        }
    }
    private func resolveCarContacts(){
        var points=cars.map{$0.position},speeds=velocity
        RaceCollision.resolve(&points,&speeds)
        for id in cars.indices {
            cars[id].position=points[id]
            velocity[id]=speeds[id]
        }
    }
    private func runParkour(_ id:Int,_ dt:Double){
        if recovering.contains(id){return}
        let p=cars[id].position
        if id>=humans {
            steering[id].dx=1
            let obstacleAhead=(0..<8).contains{let x=parkourObstacle($0);return x-p.x>0 && x-p.x<45}
            let pitAhead=parkourPits.contains{$0-p.x>0 && $0-p.x<43}
            if (obstacleAhead || pitAhead) && jump[id]<=0 {jump[id]=0.7}
        }
        let speed:CGFloat=130
        cars[id].position.x+=steering[id].dx*speed*CGFloat(dt)
        jump[id]=max(0,jump[id]-dt)
        cars[id].position.y = -70+CGFloat(sin((0.7-jump[id])/0.7 * .pi))*52*(jump[id]>0 ? 1:0)
        if parkourPits.contains(where:{abs(cars[id].position.x-$0)<20}) && jump[id]<=0 {
            recovering.insert(id);steering[id] = .zero
            cars[id].run(.sequence([.moveBy(x:0,y:-110,duration:0.28),.wait(forDuration:0.2),.run{[weak self] in
                guard let self=self else{return}
                self.cars[id].position=CGPoint(x:self.checkpoints[id],y:-70)
                self.recovering.remove(id)
            }]))
            return
        }
        for i in 0..<8 {
            let x=parkourObstacle(i)
            if abs(cars[id].position.x-x)<14 && jump[id]<=0 {
                cars[id].position.x=checkpoints[id]
                break
            }
            if cars[id].position.x>x+20 && i%3==1 {checkpoints[id]=x+20}
        }
        if cars[id].position.x>240 {finished[id]=true;end(winner:id)}
    }
    private func end(winner:Int?=nil){
        guard !done else{return};done=true
        let order=(0..<count).sorted{
            if $0==winner{return true};if $1==winner{return false}
            return game==2 ? laps[$0]==laps[$1] ? nextGate[$0]>nextGate[$1]:laps[$0]>laps[$1] :
                cars[$0].position.x>cars[$1].position.x
        }
        presentVictory(at:[cars[order[0]].position],draw:false){[weak self] in
            self?.showEnd(order:order)
        }
    }
    private func showEnd(order:[Int]){
        AchievementCenter.shared.recordMatch(game:game,winners:[original(order[0])],humans:humans,bots:bots,draw:false)
        Store.shared.record(original(order[0]))
        if let tournament=tournament {
            tournament.award(order)
            if tournament.round>=tournament.games.count {Store.shared.completeTournament()}
            controller?.show(TournamentResultScene(size:size,controller:controller!,tournament:tournament,order:tournament.lastOrder))
        } else {
            let panel=SKShapeNode(rectOf:CGSize(width:460,height:230),cornerRadius:25)
            panel.fillColor = .black;panel.strokeColor = .systemYellow;panel.zPosition=20;addChild(panel)
            let title=label("🏆 ПОБЕДИЛ \(order[0]+1)-Й ИГРОК",at:CGPoint(x:0,y:53),size:25)
            title.zPosition=21
            postMatchButtons(y:-55)
            children.last?.zPosition=21
        }
    }
    private func distance(_ a:CGPoint,_ b:CGPoint)->CGFloat{hypot(a.x-b.x,a.y-b.y)}
}
