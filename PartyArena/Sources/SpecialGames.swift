import UIKit
import SpriteKit

final class SpecialGameScene: ArenaScene {
    let game:Int, humans:Int, bots:Int, tournament:Tournament?
    private var count:Int {humans+bots}
    private func original(_ id:Int)->Int{tournament?.activeIDs[id] ?? id}
    private var scores = [Int](repeating:0,count:4)
    private var alive = [Bool](repeating:true,count:4)
    private var submitted = [Bool](repeating:false,count:4)
    private var answers = [Int](repeating:-1,count:4)
    private var response = [Double](repeating:100,count:4)
    private var elapsed = 0.0, last = 0.0, signal = 0.0, botTick = 0.0
    private var phase = 0, turn = 0, round = 0, bad = 0
    private var remaining = Set<Int>()
    private var target = 0
    private var targetSeconds = 0.0
    private var loot:[Int] = []
    private var treasureCount=Array(repeating:0,count:4)
    private var cards:[Int] = [], opened:[Int] = [], found = Set<Int>(), seen:[Int:Int] = [:], foundOwner:[Int:Int]=[:]
    private var botTurnReady=0.0
    private var cups = Array(0..<6), original = Array(0..<4)
    private let cupColors:[SKColor]=[.systemRed,.systemBlue,.systemGreen,.systemYellow,.systemOrange,.systemPurple]
    private var cupNodes:[Int:SKShapeNode]=[:]
    private var revealPending=false
    private var botChestReady=Array(repeating:0.0,count:4)
    private var cupMoves:[(Int,Int)]=[]
    private var bees = [Int](), beeFlight = [Int](), beeSpawn = 0, beeTick = 0.0
    private var botTracksCircle=[Bool](repeating:false,count:4)
    private var botBeeCount=[[Int]](repeating:[0,0,0,0],count:4)
    private var info:SKLabelNode?
    private var clockLabel:SKLabelNode?
    private var targetRects:[CGRect] = []
    private var targetVelocity=Array(repeating:CGVector(dx:51,dy:29),count:4)
    private var botTargetSeen=Array(repeating:CGPoint.zero,count:4)
    private var botTargetNext=Array(repeating:0.0,count:4)
    private var botTargetObserve=Array(repeating:0.0,count:4)
    private var reactionMoment:[Double] = [Double](repeating:0,count:4)
    private var botStop:[Double] = [Double](repeating:0,count:4)
    private var ended = false,started=false
    init(size:CGSize,controller:GameController,game:Int,humans:Int,bots:Int,tournament:Tournament?){
        self.game=game;self.humans=humans;self.bots=bots;self.tournament=tournament
        super.init(size:size,controller:controller)
    }
    required init?(coder:NSCoder){fatalError()}
    override func didMove(to view:SKView){
        background()
        label(MiniGame.all[game].title.uppercased(),at:CGPoint(x:0,y:164),size:27,color:.systemYellow)
        info=label(MiniGame.all[game].rule,at:CGPoint(x:0,y:127),size:15)
        if game==30 {info?.position.y = -164}
        button("МЕНЮ",at:CGPoint(x:320,y:155),width:80){[weak self] in self?.controller?.openMenu()}
        if game==30 {resetTeeth()}
        if game==31 || game==23 {
            signal=Double.random(in:2...6)
            for id in humans..<count {
                let ranges:[ClosedRange<Double>] = [0.36...0.68,0.23...0.4,0.15...0.26]
                reactionMoment[id]=Double.random(in:ranges[Store.shared.difficulty%3])
            }
            drawSignal()
        }
        if game==32 {drawTargets()}
        if game==33 {
            targetSeconds=Double(Int.random(in:500...1000))/100
            for id in humans..<count {botStop[id]=targetSeconds+Double.random(in:-0.85...0.85)}
            drawTime()
        }
        if game==34 {loot=(0..<12).map{_ in [-2,0,1,2,3,5].randomElement()!}.shuffled();remaining=Set(loot.indices);for id in humans..<count {botChestReady[id]=Double.random(in:2.5...3.5)};drawChests()}
        if game==36 {cards=ArenaRules.shuffledPairs();botTurnReady=3;drawCards()}
        if game==37 {startCups()}
        if game==38 {startBees()}
        beginCountdown {[weak self] in
            guard let self=self else{return}
            self.started=true
            if self.game==37 {self.run(.sequence([.wait(forDuration:1.6),.run{[weak self] in self?.flipCups()}]))}
        }
    }
    private func heading(_ message:String){info?.text=message}
    private func player(_ id:Int)->String{["Красный","Синий","Зелёный","Жёлтый"][original(id)]+(id>=humans ? " бот":" игрок")}
    private func clear(_ prefix:String){
        for child in children where child.name?.hasPrefix(prefix)==true {child.removeFromParent()}
    }
    private func symbol(_ text:String,_ x:CGFloat,_ y:CGFloat,_ size:CGFloat,_ name:String)->SKLabelNode{
        let n=label(text,at:CGPoint(x:x,y:y),size:size,name:name);n.zPosition=4;return n
    }
    private func resetTeeth(){
        clear("tooth");clear("croc")
        phase=0
        remaining=Set(0..<12);bad=ArenaRules.dangerousTooth()
        let rings=SKNode();rings.name="crocRings";rings.zPosition = -4;addChild(rings)
        for radius in stride(from:105,through:390,by:55) {
            let ring=SKShapeNode(circleOfRadius:CGFloat(radius));ring.strokeColor = .cyan.withAlphaComponent(0.18)
            ring.lineWidth=20;ring.fillColor = .clear;rings.addChild(ring)
        }
        let face=SKShapeNode(ellipseOf:CGSize(width:555,height:290))
        face.fillColor = SKColor(red:0.22,green:0.7,blue:0.29,alpha:1);face.strokeColor = .white.withAlphaComponent(0.65)
        face.lineWidth=6;face.name="crocFace";face.position.y=0;face.zPosition=0;addChild(face)
        let snout=SKShapeNode(ellipseOf:CGSize(width:530,height:100));snout.fillColor = .systemGreen
        snout.strokeColor = .white.withAlphaComponent(0.5);snout.lineWidth=4;snout.position.y=70
        snout.name="crocSnout";snout.zPosition=3;addChild(snout)
        let mouth=SKShapeNode(ellipseOf:CGSize(width:475,height:182))
        mouth.fillColor = SKColor(red:0.31,green:0.035,blue:0.12,alpha:1)
        mouth.strokeColor = SKColor(red:0.95,green:0.75,blue:0.44,alpha:1);mouth.lineWidth=12
        mouth.name="crocMouth";mouth.position.y = -25;mouth.zPosition=1;addChild(mouth)
        let tongue=SKShapeNode(ellipseOf:CGSize(width:245,height:55));tongue.fillColor = .systemPink
        tongue.strokeColor = .clear;tongue.position.y = -85;tongue.zPosition=2;tongue.name="crocTongue";addChild(tongue)
        for x in [-105.0,105.0] {
            let eye=SKShapeNode(circleOfRadius:35);eye.fillColor = .white;eye.strokeColor = .darkGray;eye.lineWidth=3
            eye.position=CGPoint(x:x,y:115);eye.name="crocEye";eye.zPosition=5;addChild(eye)
            let brow=SKShapeNode(rectOf:CGSize(width:73,height:14),cornerRadius:7)
            brow.fillColor = SKColor(red:0.12,green:0.38,blue:0.16,alpha:1)
            brow.strokeColor = .clear;brow.position=CGPoint(x:x,y:141)
            brow.zRotation=x<0 ? -0.18:0.18;brow.name="crocBrow";brow.zPosition=7;addChild(brow)
            let pupil=SKShapeNode(circleOfRadius:13);pupil.fillColor = .black;pupil.strokeColor = .clear
            pupil.position=CGPoint(x:x+6,y:109);pupil.name="crocPupil";pupil.zPosition=6;addChild(pupil)
            let nostril=SKShapeNode(circleOfRadius:8);nostril.fillColor = .darkGray;nostril.strokeColor = .clear
            nostril.position=CGPoint(x:x*1.72,y:78);nostril.name="crocNostril";nostril.zPosition=6;addChild(nostril)
        }
        for i in 0..<12 {
            let x=CGFloat(i%6)*72-180, y:CGFloat=i<6 ? 15:-62
            let tooth=SKShapeNode(rectOf:CGSize(width:48,height:48),cornerRadius:18)
            tooth.fillColor = SKColor(white:0.96,alpha:1);tooth.strokeColor = SKColor(white:0.75,alpha:1);tooth.lineWidth=3
            tooth.position=CGPoint(x:x,y:y);tooth.name="tooth\(i)";tooth.zPosition=5;addChild(tooth)
        }
        heading("Ход: \(player(turn)) • зубов: \(remaining.count)")
        botTurnReady=elapsed+3
    }
    private func chooseTooth(_ i:Int){
        guard !ended,phase==0,remaining.remove(i) != nil else{return}
        childNode(withName:"tooth\(i)")?.run(.sequence([.moveBy(x:0,y:i<6 ? 20:-20,duration:0.15),.scale(to:0.14,duration:0.15),.removeFromParent()]))
        if i==bad {
            phase=1
            let mouth=childNode(withName:"crocMouth")
            mouth?.run(.sequence([.scaleY(to:0.03,duration:0.12),.wait(forDuration:0.32)]))
            for node in children where node.name?.hasPrefix("croc")==true && node.name != "crocRings" {
                if let part=node as? SKShapeNode,part.name != "crocEye",part.name != "crocPupil" {
                    part.fillColor=SKColor(red:0.48,green:0.06,blue:0.1,alpha:1)
                }
            }
            alive[turn]=false
            if alive.prefix(count).filter({$0}).count==1 {
                run(.sequence([.wait(forDuration:0.45),.run{[weak self] in self?.finish()}]))
            } else {
                advanceTurn()
                run(.sequence([.wait(forDuration:0.45),.run{[weak self] in self?.resetTeeth()}]))
            }
        } else {advanceTurn();botTurnReady=elapsed+3;heading("Ход: \(player(turn)) • зубов: \(remaining.count)")}
    }
    private func drawSignal(){
        clear("signal")
        for id in 0..<count {
            let p=zone(id)
            let light=SKShapeNode(circleOfRadius:55)
            light.position=p;light.fillColor=phase==0 ? .red:.green;light.strokeColor=SKColor.players[original(id)];light.lineWidth=5
            light.name="signal\(id)";addChild(light)
            let avatar=ArenaArt.avatar(original(id),mode:4);avatar.position=CGPoint(x:p.x+67,y:p.y-31)
            avatar.setScale(0.56);avatar.name="signalAvatar";addChild(avatar)
            if submitted[id] {symbol(response[id]>=100 ? "ФАЛЬСТАРТ":String(format:"%.0f мс",response[id]*1000),p.x,p.y+63,15,"signalResult")}
        }
        heading(phase==0 ? "Ждите зелёный свет" : "НАЖИМАЙ! Реакция в миллисекундах")
    }
    private func drawTargets(){
        clear("target")
        targetRects = (0..<count).map{targetRect($0)}
        for id in 0..<count {
            let rect=targetRects[id],center=CGPoint(x:rect.midX,y:rect.midY)
            let box=SKShapeNode(rectOf:rect.size,cornerRadius:16)
            box.fillColor=SKColor.players[original(id)].withAlphaComponent(0.13)
            box.strokeColor=SKColor.players[original(id)];box.position=center;box.name="targetBox\(id)";addChild(box)
            spawnTarget(id)
            let score=symbol("\(player(id)): \(scores[id])",center.x,rect.maxY-21,16,"targetScore\(id)")
            score.fontColor=SKColor.players[original(id)]
        }
        clockLabel=label("30.0 с",at:CGPoint(x:0,y:103),size:24,color:.systemYellow,name:"targetClock")
        heading("Нажимай на мишени своего цвета")
    }
    private func targetRect(_ id:Int)->CGRect {
        let full=CGRect(x:-385,y:-145,width:770,height:225)
        if count==1{return full}
        if count==2{return CGRect(x:id==0 ? -385:5,y:-145,width:380,height:225)}
        let column=id%2,row=id/2
        return CGRect(x:column==0 ? -385:5,y:row==0 ? -145:-29,width:380,height:109)
    }
    private func spawnTarget(_ id:Int){
        let area=targetRects[id].insetBy(dx:33,dy:31)
        let bull=SKShapeNode(circleOfRadius:22);bull.fillColor=SKColor.players[original(id)];bull.strokeColor = .white;bull.lineWidth=5
        bull.position=CGPoint(x:CGFloat.random(in:area.minX...area.maxX),y:CGFloat.random(in:area.minY...area.maxY))
        bull.name="target\(id)";bull.zPosition=5;addChild(bull)
        let center=SKShapeNode(circleOfRadius:7);center.fillColor = .white;center.strokeColor = .clear;bull.addChild(center)
    }
    private func drawTime(){
        let dial=SKShapeNode(circleOfRadius:37);dial.fillColor = .systemIndigo;dial.strokeColor = .white
        dial.position=CGPoint(x:0,y:15);addChild(dial)
        heading(String(format:"Запомните время: %.2f с",targetSeconds))
        clockLabel=label("0,00",at:CGPoint(x:0,y:15),size:28,color:.white,name:"timeClock")
        for id in 0..<humans {button("СТОП \(id+1)",at:zone(id),width:125,color:SKColor.players[original(id)]){[weak self] in self?.stopTimer(id)}}
    }
    private func stopTimer(_ id:Int){
        guard started,!ended,!submitted[id] else{return}
        submitted[id]=true;response[id]=(elapsed*100).rounded()/100
        symbol(String(format:"%.2f с",response[id]),zone(id).x,zone(id).y+35,15,"timeResult")
        if submitted.prefix(count).allSatisfy({$0}) {finish()}
        else {heading(String(format:"Задание: %.2f с • остановилось %d/%d",targetSeconds,submitted.prefix(count).filter{$0}.count,count))}
    }
    private func drawChests(){
        clear("chest")
        for i in remaining {
            let x=CGFloat(i%6)*91-227,y=CGFloat(i/6)*82-48
            let box=SKShapeNode(rectOf:CGSize(width:68,height:55),cornerRadius:9)
            box.fillColor = .brown;box.strokeColor = .systemYellow;box.lineWidth=4;box.position=CGPoint(x:x,y:y)
            box.name="chest\(i)";addChild(box)
            symbol("✦",x,y,24,"chest\(i)")
        }
        heading("Ход: \(player(turn)) • сундуков: \(remaining.count) • " + (0..<count).map{"\(original($0)+1): \(treasureCount[$0]) сокр. / \(scores[$0]) очк."}.joined(separator:"   "))
    }
    private func chooseChest(_ id:Int){
        guard !ended,remaining.remove(id) != nil else{return}
        scores[turn]=max(0,scores[turn]+loot[id])
        if loot[id]>0 {treasureCount[turn]+=1}
        for child in children where child.name=="chest\(id)" {child.removeFromParent()}
        let x=CGFloat(id%6)*91-227,y=CGFloat(id/6)*82-48
        let reveal=symbol("\(loot[id])",x,y,30,"reveal")
        reveal.run(.sequence([.wait(forDuration:0.7),.removeFromParent()]))
        if remaining.isEmpty {finish()} else {advanceTurn();drawChests()}
    }
    private func drawCards(){
        clear("card");clear("foundCard")
        for i in cards.indices {
            let x=CGFloat(i%10)*53-239,y=CGFloat(i/10)*67-66
            let card=SKShapeNode(rectOf:CGSize(width:46,height:57),cornerRadius:6)
            card.fillColor=found.contains(i) ? SKColor.players[original(foundOwner[i] ?? 0)].withAlphaComponent(0.65):opened.contains(i) ? .systemYellow:.systemIndigo
            card.strokeColor = .white;card.position=CGPoint(x:x,y:y);card.name=found.contains(i) ? "foundCard":"card\(i)";addChild(card)
            if opened.contains(i) || found.contains(i) {
                let number=symbol("\(cards[i]+1)",x,y-9,26,"card\(i)")
                number.fontColor = .black;number.zPosition=5
                if found.contains(i){number.name="foundCard"}
            }
        }
        heading("Ход: \(player(turn)) • пар: \(found.count/2)/15")
    }
    private func flip(_ id:Int){
        guard !ended && !found.contains(id) && !opened.contains(id) && opened.count<2 else{return}
        let position=childNode(withName:"card\(id)")?.position ?? .zero
        opened.append(id);seen[id]=cards[id]
        let anim=SKShapeNode(rectOf:CGSize(width:46,height:57),cornerRadius:6)
        anim.fillColor = .systemIndigo;anim.strokeColor = .white;anim.position=position
        anim.zPosition=8;addChild(anim)
        anim.run(.sequence([.scaleX(to:0.02,duration:0.13),.run{[weak self] in self?.drawCards()},.scaleX(to:1,duration:0.13),.removeFromParent()]))
        if opened.count==2 {
            let first=opened[0],second=opened[1]
            run(.sequence([.wait(forDuration:3.26),.run{[weak self] in
                guard let self=self,!self.ended else{return}
                let matched=self.cards[first]==self.cards[second]
                if matched {
                    self.scores[self.turn]+=1;self.found.insert(first);self.found.insert(second)
                    self.foundOwner[first]=self.turn;self.foundOwner[second]=self.turn
                    if self.turn<self.humans {AchievementCenter.shared.increment("pairsStreak")}
                } else if self.turn<self.humans {
                    UserDefaults.standard.set(0,forKey:"achievement.pairsStreak")
                }
                self.opened.removeAll()
                if self.found.count==30 {self.finish()}
                else {
                    if !matched {self.advanceTurn()}
                    self.botTurnReady=self.elapsed+3
                    self.drawCards()
                    if matched {self.heading("ЕЩЁ ОДИН ХОД! • \(self.player(self.turn))")}
                }
            }]))
        }
    }
    private func startCups(){
        phase=0;round=0
        cups=Array(0..<6);original=Array(repeating:Int.random(in:0..<count),count:count)
        refreshCircleTracking()
        drawCups()
        // The initial reveal stays visible through the common countdown.
    }
    private func refreshCircleTracking(){
        let chance=[0.42,0.7,0.9][Store.shared.difficulty%3]
        for id in humans..<count {botTracksCircle[id]=Double.random(in:0...1)<chance}
    }
    private func drawCups(){
        clear("cup");cupNodes.removeAll()
        for position in 0..<6 {
            let identity=cups[position]
            let disk=SKShapeNode(circleOfRadius:31)
            disk.fillColor=phase==0 || phase==4 || phase==5 ? cupColors[identity]:.systemIndigo
            disk.strokeColor = .white;disk.lineWidth=3
            disk.position=CGPoint(x:CGFloat(position)*83-208,y:0)
            disk.name="cup\(identity)";addChild(disk);cupNodes[identity]=disk
        }
        let names=["КРАСНЫЙ","СИНИЙ","ЗЕЛЁНЫЙ","ЖЁЛТЫЙ","ОРАНЖЕВЫЙ","ФИОЛЕТОВЫЙ"]
        heading(phase==0 ? "Запомни \(names[original[0]]) круг • видны все цвета" : phase==1 ? "Круги переворачиваются" : phase==2 ? "Следи за кругами" : "ВЫБИРАЕТ \(player(turn)) • \(submitted.prefix(count).filter{$0}.count)/\(count)")
    }
    private func flipCups(){
        guard game==37 && phase==0 && started else{return}
        phase=1
        for identity in 0..<6 {
            guard let node=cupNodes[identity] else{continue}
            node.run(.sequence([.scaleX(to:0.05,duration:0.22),.run{node.fillColor = .systemIndigo},.scaleX(to:1,duration:0.22)]))
        }
        run(.sequence([.wait(forDuration:0.46),.run{[weak self] in self?.phase=2;self?.shuffleCups()}]))
    }
    private func shuffleCups(){
        guard game==37 && phase==2 else{return}
        cupMoves=ArenaRules.cupSwaps(marked:count,steps:5+round*3)
        animateCupSwap(0)
    }
    private func animateCupSwap(_ move:Int){
        guard phase==2 else{return}
        if move==cupMoves.count {
            phase=3;submitted=Array(repeating:false,count:4);drawCups();botTurnReady=elapsed+3;return
        }
        let (a,b)=cupMoves[move]
        let first=cupNodes[cups[a]],second=cupNodes[cups[b]]
        let p=CGPoint(x:CGFloat(a)*83-208,y:0),q=CGPoint(x:CGFloat(b)*83-208,y:0)
        let duration=max(0.19,0.48-Double(round)*0.055)
        let top=CGPoint(x:(p.x+q.x)/2,y:48),bottom=CGPoint(x:(p.x+q.x)/2,y:-48)
        first?.run(.sequence([.move(to:top,duration:duration/2),.move(to:q,duration:duration/2)]))
        second?.run(.sequence([.move(to:bottom,duration:duration/2),.move(to:p,duration:duration/2)]))
        run(.sequence([.wait(forDuration:duration),.run{[weak self] in
            guard let self=self else{return}
            self.cups.swapAt(a,b);self.animateCupSwap(move+1)
        }]))
    }
    private func chooseCup(_ pos:Int){
        guard !ended,!submitted[turn] else{return}
        answers[turn]=pos;submitted[turn]=true
        if ArenaRules.cupsReadyToReveal(submitted,count:count) {scoreCups()} else {advanceTurn();botTurnReady=elapsed+3;heading("ВЫБИРАЕТ \(player(turn)) • \(submitted.prefix(count).filter{$0}.count)/\(count)")}
    }
    private func scoreCups(){
        guard !revealPending else{return}
        revealPending=true;phase=4
        for identity in 0..<6 {
            cupNodes[identity]?.run(.sequence([.scaleX(to:0.08,duration:0.18),.run{[weak self] in
                self?.cupNodes[identity]?.fillColor=self?.cupColors[identity] ?? .white
            },.scaleX(to:1,duration:0.18)]))
        }
        run(.sequence([.wait(forDuration:0.46),.run{[weak self] in self?.phase=5;self?.resolveCups()}]))
    }
    private func resolveCups(){
        guard !ended else{return}
        revealPending=false
        for id in 0..<count {
            if answers[id]>=0 && cups[answers[id]]==original[id] {
                scores[id]+=1
                if id<humans {AchievementCenter.shared.increment("circleStreak")}
            } else if id<humans {UserDefaults.standard.set(0,forKey:"achievement.circleStreak")}
        }
        round+=1
        if round==5 {finish();return}
        phase=0;submitted=Array(repeating:false,count:4);answers=Array(repeating:-1,count:4)
        cups=Array(0..<6);original=Array(repeating:Int.random(in:0..<count),count:count);refreshCircleTracking();drawCups()
        run(.sequence([.wait(forDuration:1.4),.run{[weak self] in self?.flipCups()}]))
    }
    private func startBees(){
        bees=(0..<4).map{_ in Int.random(in:1...30)}
        while Set(bees).filter({$0==bees.max()}).count>1 || bees.filter({$0==bees.max()}).count>1 {
            bees=(0..<4).map{_ in Int.random(in:1...30)}
        }
        beeFlight=bees.enumerated().flatMap{Array(repeating:$0.offset,count:$0.element)}.shuffled()
        botBeeCount=[[Int]](repeating:[0,0,0,0],count:4)
        for i in 0..<4 {symbol("⌂",CGFloat(i)*144-216,0,70,"hive\(i)")}
        heading("Считай пчёл, залетающих в ульи")
        phase=0;beeSpawn=0;beeTick=0
    }
    private func beeAnswer(_ id:Int){
        guard !ended,!submitted[turn] else{return}
        answers[turn]=id;response[turn]=elapsed;submitted[turn]=true
        if submitted.prefix(count).allSatisfy({$0}) {finish()} else {advanceTurn();heading("Ответ принят • ход: \(player(turn))")}
    }
    private func advanceTurn(){
        turn=(turn+1)%count
        var safety=0
        while !alive[turn] && safety<count {turn=(turn+1)%count;safety+=1}
    }
    private func zone(_ id:Int)->CGPoint{
        let p=[CGPoint(x:-300,y:-60),CGPoint(x:300,y:60),CGPoint(x:-300,y:60),CGPoint(x:300,y:-60)]
        return p[id]
    }
    private func actionOwner(_ point:CGPoint)->Int{
        if humans==1{return 0}
        if humans==2{return point.x<0 ? 0:1}
        if humans==3{return point.y<0 ? (point.x<0 ? 0:1):2}
        return point.y<0 ? (point.x<0 ? 0:3):(point.x<0 ? 2:1)
    }
    override func touchesEnded(_ touches:Set<UITouch>,with event:UIEvent?){
        for touch in touches {
            let point=touch.location(in:self),node=atPoint(point)
            let name=node.name ?? node.parent?.name ?? ""
            if let action=buttons[name] {action();continue}
            if ended || !started {continue}
            if game==31 || game==23 {
                let id=actionOwner(point);guard id<humans && !submitted[id],name=="signal\(id)" else{continue}
                submitted[id]=true
                response[id]=elapsed<signal ? 100:(Double((elapsed-signal)*1000).rounded()/1000)
                drawSignal()
                if submitted.prefix(count).allSatisfy({$0}){finish()}
            } else if game==32 {
                guard let id=(0..<humans).first(where:{targetRects[$0].contains(point)}),name=="target\(id)" else{continue}
                scores[id]+=1
                if let old=childNode(withName:"target\(id)") {
                    let burst=SKShapeNode(circleOfRadius:22);burst.position=old.position;burst.strokeColor=SKColor.players[original(id)]
                    burst.lineWidth=4;burst.fillColor = .clear;addChild(burst)
                    burst.run(.sequence([.group([.scale(to:2.1,duration:0.22),.fadeOut(withDuration:0.22)]),.removeFromParent()]))
                    old.removeFromParent()
                }
                childNode(withName:"targetScore\(id)").flatMap{$0 as? SKLabelNode}?.text="\(player(id)): \(scores[id])"
                spawnTarget(id)
            } else if game==33 {continue}
            else if game==30,let id=Int(name.dropFirst(5)),name.hasPrefix("tooth"),turn<humans {chooseTooth(id)}
            else if game==34,let id=Int(name.dropFirst(5)),name.hasPrefix("chest"),turn<humans {chooseChest(id)}
            else if game==36,let id=Int(name.dropFirst(4)),name.hasPrefix("card"),turn<humans {flip(id)}
            else if game==37 && phase==3,let id=Int(name.dropFirst(3)),name.hasPrefix("cup"),turn<humans,let position=cups.firstIndex(of:id) {chooseCup(position)}
            else if game==38 && phase==1,let id=Int(name.dropFirst(4)),name.hasPrefix("hive"),turn<humans {beeAnswer(id)}
        }
    }
    override func update(_ now:TimeInterval){
        if last==0 {last=now;return}
        let dt=min(0.05,now-last);last=now
        if ended || !started{return}
        elapsed+=dt;botTick+=dt;Store.shared.addTime(game,dt)
        if game==33 {clockLabel?.text=elapsed>=1 ? "" : String(format:"%.2f",elapsed)}
        if (game==31 || game==23) && phase==0 && elapsed>=signal {phase=1;drawSignal()}
        if game==31 || game==23 {
            for id in humans..<count where !submitted[id] && elapsed>=signal+reactionMoment[id] {
                submitted[id]=true;response[id]=Double((elapsed-signal)*1000).rounded()/1000;drawSignal()
            }
            if submitted.prefix(count).allSatisfy({$0}) {finish();return}
        }
        if game==32 {
            clockLabel?.text=String(format:"%.1f с",max(0,30-elapsed))
            info?.text=(0..<count).map{"\(player($0)): \(scores[$0])"}.joined(separator:"   ")
            for id in 0..<count {
                guard let target=childNode(withName:"target\(id)") else{continue}
                let rect=targetRects[id].insetBy(dx:35,dy:33)
                var next=CGPoint(x:target.position.x+targetVelocity[id].dx*CGFloat(dt),y:target.position.y+targetVelocity[id].dy*CGFloat(dt))
                if next.x<rect.minX || next.x>rect.maxX {targetVelocity[id].dx *= -1;next.x=max(rect.minX,min(rect.maxX,next.x))}
                if next.y<rect.minY || next.y>rect.maxY {targetVelocity[id].dy *= -1;next.y=max(rect.minY,min(rect.maxY,next.y))}
                target.position=next
                if id>=humans && elapsed>=botTargetObserve[id] {
                    botTargetSeen[id]=next
                    botTargetObserve[id]=elapsed+Double.random(in:0.15...0.42)
                }
                if id>=humans && elapsed>=botTargetNext[id] {
                    botTargetNext[id]=elapsed+Double.random(in:0.55...1.25)
                    if hypot(next.x-botTargetSeen[id].x,next.y-botTargetSeen[id].y)<23 {
                        scores[id]+=1;target.removeFromParent();spawnTarget(id)
                        childNode(withName:"targetScore\(id)").flatMap{$0 as? SKLabelNode}?.text="\(player(id)): \(scores[id])"
                    }
                }
            }
        }
        if game==32 && elapsed>=30 {finish();return}
        if (game==31 || game==23) && elapsed>signal+3 {
            for id in 0..<count where !submitted[id] {submitted[id]=true;response[id]=100}
            finish();return
        }
        if game==33 && elapsed>targetSeconds+5 {
            for id in 0..<count where !submitted[id] {submitted[id]=true;response[id]=elapsed}
            finish();return
        }
        if game==38 {
            beeTick+=dt
            if phase==0 && beeSpawn<beeFlight.count && beeTick>Double.random(in:0.07...0.16) {
                beeTick=0;let hive=beeFlight[beeSpawn]
                let bee=SKNode();bee.name="bee";bee.position=CGPoint(x:CGFloat.random(in:-320...320),y:-125);addChild(bee)
                let body=SKShapeNode(ellipseOf:CGSize(width:13,height:9));body.fillColor = .systemYellow;body.strokeColor = .black;body.lineWidth=1;bee.addChild(body)
                for x in [-3.0,2.0] {let band=SKShapeNode(rectOf:CGSize(width:2,height:8));band.fillColor = .black;band.strokeColor = .clear;band.position.x=CGFloat(x);bee.addChild(band)}
                let head=SKShapeNode(circleOfRadius:4);head.fillColor = .systemYellow;head.strokeColor = .black;head.position.x=7;bee.addChild(head)
                let eye=SKShapeNode(circleOfRadius:1);eye.fillColor = .black;eye.strokeColor = .clear;eye.position=CGPoint(x:9,y:1);bee.addChild(eye)
                for x in [4.0,7.0] {
                    let wing=SKShapeNode(ellipseOf:CGSize(width:6,height:8));wing.fillColor = .white.withAlphaComponent(0.82);wing.strokeColor = .cyan
                    wing.position=CGPoint(x:CGFloat(x)-5,y:7);bee.addChild(wing)
                    wing.run(.repeatForever(.sequence([.scaleY(to:0.45,duration:0.09),.scaleY(to:1,duration:0.09)])))
                }
                let destination=CGPoint(x:CGFloat(hive)*144-216+CGFloat.random(in:-14...14),y:CGFloat.random(in:-13...13))
                bee.xScale=destination.x<bee.position.x ? -1:1
                bee.run(.sequence([.move(to:destination,duration:Double.random(in:0.5...1.2)),.removeFromParent()]))
                for id in humans..<count {
                    let accuracy=[0.64,0.82,0.96][Store.shared.difficulty%3]
                    if Double.random(in:0...1)<accuracy {botBeeCount[id][hive]+=1}
                }
                beeSpawn+=1
            }
            if phase==0 && beeSpawn==beeFlight.count {
                phase=2
                run(.sequence([.wait(forDuration:0.9),.run{[weak self] in
                    guard let self=self,!self.ended else{return}
                    self.phase=1;self.signal=self.elapsed+7
                    self.heading("7 секунд • выбери улей с наибольшим числом пчёл")
                }]))
            }
            if phase==1 && elapsed>=signal {finish();return}
        }
        if bots>0 && botTick>0.55 {
            botTick=0
            for id in humans..<count {
                if game==30 && turn==id && phase==0 && elapsed>=botTurnReady,let pick=remaining.randomElement(){chooseTooth(pick)}
                if game==33 && !submitted[id] && elapsed>=botStop[id] {stopTimer(id)}
                if game==34 && turn==id && elapsed>=botChestReady[id],let pick=remaining.randomElement(){chooseChest(pick);botChestReady[id]=elapsed+Double.random(in:2.5...3.5)}
                if game==36 && turn==id && opened.isEmpty && elapsed>=botTurnReady {
                    botTurnReady=elapsed+3
                    let pool=cards.indices.filter{!found.contains($0)}
                    let known=pool.first{a in pool.contains{b in a != b && seen[a] != nil && seen[a]==seen[b]}}
                    if let first=known,Store.shared.difficulty>0,
                       let second=pool.first(where:{$0 != first && seen[$0]==seen[first]}) {flip(first);flip(second)}
                    else {for pick in pool.shuffled().prefix(2){flip(pick)}}
                }
                if game==37 && phase==3 && turn==id && elapsed>=botTurnReady {
                    let observed=botTracksCircle[id] ? cups.firstIndex(of:original[id]):nil
                    chooseCup(observed ?? Int.random(in:0..<6))
                }
                if game==38 && phase==1 && turn==id {
                    let best=botBeeCount[id].max() ?? 0
                    beeAnswer((0..<4).filter{botBeeCount[id][$0]==best}.randomElement() ?? Int.random(in:0..<4))
                }
            }
        }
    }
    private func finish(){
        guard !ended else{return};ended=true
        if game==33 {
            for id in 0..<count {scores[id]=max(0,1000-Int(abs(response[id]-targetSeconds)*100))}
        }
        if game==31 || game==23 {for id in 0..<count {scores[id]=response[id]>=100 ? -1000:Int(10000/(response[id]+0.01))}}
        if game==38 {
            for id in 0..<count {scores[id]=answers[id]>=0 && bees[answers[id]]==bees.max() ? 1000-Int(response[id]*10):0}
            if (0..<humans).contains(where:{scores[$0]>0}) {AchievementCenter.shared.increment("beeAnswers");AchievementCenter.shared.increment("beesStreak")}
            else {UserDefaults.standard.set(0,forKey:"achievement.beesStreak")}
            heading("Пчёлы: \(bees.map(String.init).joined(separator:" / "))")
        }
        let order=(0..<count).sorted{
            if alive[$0] != alive[$1] {return alive[$0]}
            return scores[$0] == scores[$1] ? $0<$1:scores[$0]>scores[$1]
        }
        let draw=([32,34,36,37,38].contains(game) && scores.prefix(count).allSatisfy{$0==0}) || ((game==23 || game==31) && response.prefix(count).allSatisfy{$0>=100})
        let tied=(0..<count).filter{scores[$0]==scores[order[0]]}
        if game==33 {clockLabel?.text=String(format:"%.2f",elapsed)}
        presentVictory(at:draw ? []:tied.map{zone($0)},draw:draw){[weak self] in
            self?.showFinished(order:order,draw:draw,ties:tied)
        }
    }
    private func showFinished(order:[Int],draw:Bool,ties:[Int]){
        AchievementCenter.shared.recordMatch(game:game,winners:draw ? []:ties.map{original($0)},humans:humans,bots:bots,draw:draw)
        if game==33 {for id in 0..<humans where submitted[id] {AchievementCenter.shared.timeError(abs(response[id]-targetSeconds))}}
        if game==23 || game==31 {for id in 0..<humans where submitted[id] {AchievementCenter.shared.reaction(response[id],fault:response[id]>=100)}}
        if draw {Store.shared.recordDraw()} else {Store.shared.record(original(order[0]))}
        if let tournament=tournament {
            let ranks=order.map{ id in order.firstIndex(where:{scores[$0]==scores[id]}) ?? 0 }
            tournament.award(order,draw:draw,tieRanks:ranks)
            if tournament.round>=tournament.games.count {Store.shared.completeTournament()}
            controller?.show(TournamentResultScene(size:size,controller:controller!,tournament:tournament,order:tournament.lastOrder))
        } else {
            let shade=SKShapeNode(rectOf:CGSize(width:580,height:290),cornerRadius:25)
            shade.fillColor = .black.withAlphaComponent(0.96);shade.strokeColor = .systemYellow;shade.zPosition=30;addChild(shade)
            let title=label(draw ? "НИЧЬЯ":"🏆 \(player(order[0]))",at:CGPoint(x:0,y:100),size:25,color:.systemYellow);title.zPosition=31
            for (rank,id) in order.enumerated(){
                let detail:String
                if game==33 {detail=String(format:"%.2f с • ошибка %.2f с",response[id],abs(response[id]-targetSeconds))}
                else if game==31 || game==23 {detail=response[id]>=100 ? "ФАЛЬСТАРТ / без ответа":String(format:"%.3f с",response[id]).replacingOccurrences(of:".",with:",")}
                else {detail="\(scores[id]) очков"}
                let line=label("\(rank+1). \(player(id)) • \(detail)",at:CGPoint(x:0,y:55-CGFloat(rank)*35),size:17)
                line.zPosition=31
            }
            if game==33 {let target=label(String(format:"Заданное время: %.2f с",targetSeconds),at:CGPoint(x:0,y:79),size:17,color:.systemYellow);target.zPosition=31}
            postMatchButtons(y:-110)
        }
    }
}
