import UIKit
import SpriteKit

final class SpecialGameScene: ArenaScene {
    let game:Int, humans:Int, bots:Int, tournament:Tournament?
    private var count:Int {humans+bots}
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
    private var cards:[Int] = [], opened:[Int] = [], found = Set<Int>(), seen:[Int:Int] = [:]
    private var cups = Array(0..<6), original = Array(0..<4)
    private var bees = [Int](), beeSpawn = 0
    private var info:SKLabelNode?
    private var ended = false
    init(size:CGSize,controller:GameController,game:Int,humans:Int,bots:Int,tournament:Tournament?){
        self.game=game;self.humans=humans;self.bots=bots;self.tournament=tournament
        super.init(size:size,controller:controller)
    }
    required init?(coder:NSCoder){fatalError()}
    override func didMove(to view:SKView){
        background()
        label(MiniGame.all[game].title.uppercased(),at:CGPoint(x:0,y:164),size:27,color:.systemYellow)
        info=label(MiniGame.all[game].rule,at:CGPoint(x:0,y:127),size:15)
        button("МЕНЮ",at:CGPoint(x:356,y:164),width:90){[weak self] in self?.controller?.openMenu()}
        if game==30 {resetTeeth()}
        if game==31 {signal=Double.random(in:1.5...4);drawSignal()}
        if game==32 {drawTargets()}
        if game==33 {targetSeconds=Double(Int.random(in:500...1000))/100;drawTime()}
        if game==34 {loot=(0..<12).map{_ in [-2,0,1,2,3,5].randomElement()!}.shuffled();remaining=Set(loot.indices);drawChests()}
        if game==35 {drawBridge()}
        if game==36 {cards=(Array(0..<15)+Array(0..<15)).shuffled();drawCards()}
        if game==37 {startCups()}
        if game==38 {startBees()}
    }
    private func heading(_ message:String){info?.text=message}
    private func player(_ id:Int)->String{["Красный","Синий","Зелёный","Жёлтый"][id]+(id>=humans ? " бот":" игрок")}
    private func clear(_ prefix:String){
        for child in children where child.name?.hasPrefix(prefix)==true {child.removeFromParent()}
    }
    private func symbol(_ text:String,_ x:CGFloat,_ y:CGFloat,_ size:CGFloat,_ name:String)->SKLabelNode{
        let n=label(text,at:CGPoint(x:x,y:y),size:size,name:name);n.zPosition=4;return n
    }
    private func resetTeeth(){
        clear("tooth");clear("croc")
        remaining=Set(0..<12);bad=Int.random(in:0..<12)
        let face=SKShapeNode(ellipseOf:CGSize(width:330,height:205))
        face.fillColor = .systemGreen;face.strokeColor = .white;face.lineWidth=4;face.name="croc";addChild(face)
        let mouth=SKShapeNode(ellipseOf:CGSize(width:300,height:110))
        mouth.fillColor = .systemRed;mouth.strokeColor = .white;mouth.lineWidth=3
        mouth.name="crocMouth";mouth.zPosition=1;addChild(mouth)
        for i in 0..<12 {
            let x=CGFloat(i%6)*49-122, y:CGFloat=i<6 ? 42:-42
            let tooth=SKShapeNode(rectOf:CGSize(width:36,height:36),cornerRadius:8)
            tooth.fillColor = .white;tooth.strokeColor = .black;tooth.lineWidth=2
            tooth.position=CGPoint(x:x,y:y);tooth.name="tooth\(i)";tooth.zPosition=5;addChild(tooth)
        }
        heading("Ход: \(player(turn)) • зубов: \(remaining.count)")
    }
    private func chooseTooth(_ i:Int){
        guard remaining.remove(i) != nil else{return}
        childNode(withName:"tooth\(i)")?.run(.sequence([.scale(to:0,duration:0.18),.removeFromParent()]))
        if i==bad {
            let mouth=childNode(withName:"crocMouth")
            mouth?.run(.sequence([.scaleY(to:0.06,duration:0.13),.scaleY(to:1,duration:0.26)]))
            alive[turn]=false
            if alive.prefix(count).filter({$0}).count==1 {
                run(.sequence([.wait(forDuration:0.45),.run{[weak self] in self?.finish()}]))
            } else {
                advanceTurn()
                run(.sequence([.wait(forDuration:0.45),.run{[weak self] in self?.resetTeeth()}]))
            }
        } else {advanceTurn();heading("Ход: \(player(turn)) • зубов: \(remaining.count)")}
    }
    private func drawSignal(){
        clear("signal")
        let light=SKShapeNode(circleOfRadius:60)
        light.fillColor=phase==0 ? .red:.green;light.strokeColor = .white;light.lineWidth=4
        light.name="signal";addChild(light)
        heading(phase==0 ? "Ждите зелёный свет" : "НАЖИМАЙ! Реакция в миллисекундах")
    }
    private func drawTargets(){
        clear("target")
        for id in 0..<count {
            let center=zone(id)
            let box=SKShapeNode(rectOf:CGSize(width:190,height:215),cornerRadius:16)
            box.fillColor=SKColor.players[id].withAlphaComponent(0.13)
            box.strokeColor=SKColor.players[id];box.position=center;box.name="targetBox\(id)";addChild(box)
            let x=center.x+CGFloat.random(in:-60...60),y=center.y+CGFloat.random(in:-64...64)
            let bull=SKShapeNode(circleOfRadius:17);bull.fillColor = .red;bull.strokeColor = .white;bull.lineWidth=5
            bull.position=CGPoint(x:x,y:y);bull.name="target\(id)";bull.zPosition=5;addChild(bull)
        }
        heading("30 секунд • попадания: \(scores.prefix(count).map(String.init).joined(separator:" / "))")
    }
    private func drawTime(){
        symbol("⏱",0,25,85,"timerIcon")
        heading(String(format:"Запомните время: %.2f с",targetSeconds))
        for id in 0..<count {button("СТОП \(id+1)",at:zone(id),width:125,color:SKColor.players[id]){[weak self] in self?.stopTimer(id)}}
    }
    private func stopTimer(_ id:Int){
        guard !submitted[id] else{return}
        submitted[id]=true;response[id]=elapsed
        if submitted.prefix(count).allSatisfy({$0}) {finish()}
        else {heading("Таймер скрыт • остановилось \(submitted.prefix(count).filter{$0}.count)/\(count)")}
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
        heading("Ход: \(player(turn)) • сундуков: \(remaining.count)")
    }
    private func chooseChest(_ id:Int){
        guard remaining.remove(id) != nil else{return}
        scores[turn]=max(0,scores[turn]+loot[id])
        for child in children where child.name=="chest\(id)" {child.removeFromParent()}
        let x=CGFloat(id%6)*91-227,y=CGFloat(id/6)*82-48
        let reveal=symbol("\(loot[id])",x,y,30,"reveal")
        reveal.run(.sequence([.wait(forDuration:0.7),.removeFromParent()]))
        if remaining.isEmpty {finish()} else {advanceTurn();drawChests()}
    }
    private func drawBridge(){
        clear("bridge")
        bad=Int.random(in:0...1)
        for id in 0...1 {
            let platform=SKShapeNode(rectOf:CGSize(width:155,height:55),cornerRadius:12)
            platform.fillColor = .systemTeal;platform.strokeColor = .white;platform.lineWidth=3
            platform.position=CGPoint(x:id==0 ? -110:110,y:0);platform.name="bridge\(id)";addChild(platform)
        }
        heading("Этап \(round+1) • ход: \(player(turn))")
    }
    private func chooseBridge(_ id:Int){
        if id==bad {
            alive[turn]=false
            childNode(withName:"bridge\(id)")?.run(.sequence([.rotate(byAngle:1.0,duration:0.25),.fadeOut(withDuration:0.25)]))
        } else {scores[turn]+=1}
        if alive.prefix(count).filter({$0}).count<=1 {finish();return}
        round+=1;advanceTurn()
        run(.sequence([.wait(forDuration:0.4),.run{[weak self] in self?.drawBridge()}]))
    }
    private func drawCards(){
        clear("card")
        for i in cards.indices where !found.contains(i) {
            let x=CGFloat(i%10)*53-239,y=CGFloat(i/10)*67-66
            let card=SKShapeNode(rectOf:CGSize(width:46,height:57),cornerRadius:6)
            card.fillColor=opened.contains(i) ? .systemYellow:.systemIndigo
            card.strokeColor = .white;card.position=CGPoint(x:x,y:y);card.name="card\(i)";addChild(card)
            if opened.contains(i) {symbol(String(cards[i]+1),x,y,21,"card\(i)")}
        }
        heading("Ход: \(player(turn)) • пар: \(found.count/2)/15")
    }
    private func flip(_ id:Int){
        guard !found.contains(id) && !opened.contains(id) && opened.count<2 else{return}
        opened.append(id);seen[id]=cards[id];drawCards()
        if opened.count==2 {
            let first=opened[0],second=opened[1]
            if cards[first]==cards[second] {
                scores[turn]+=1;found.insert(first);found.insert(second)
                opened.removeAll()
                if found.count==30 {finish()} else {advanceTurn();drawCards()}
            } else {
                run(.sequence([.wait(forDuration:0.8),.run{[weak self] in
                    guard let self=self else{return};self.opened.removeAll();self.advanceTurn();self.drawCards()
                }]))
            }
        }
    }
    private func startCups(){
        phase=0;round=0
        cups=Array(0..<6);original=Array(0..<count)
        drawCups()
        run(.sequence([.wait(forDuration:1.6),.run{[weak self] in self?.phase=1;self?.shuffleCups()}]))
    }
    private func drawCups(){
        clear("cup")
        for position in 0..<6 {
            let identity=cups[position]
            let disk=SKShapeNode(circleOfRadius:31)
            disk.fillColor=phase==0 && identity<count ? SKColor.players[identity]:.systemIndigo
            disk.strokeColor = .white;disk.lineWidth=3
            disk.position=CGPoint(x:CGFloat(position)*83-208,y:0)
            disk.name="cup\(position)";addChild(disk)
        }
        heading(phase==0 ? "Запомни свой цветной круг" : phase==1 ? "Следи за перемешиванием" : "Выбери положение своего круга")
    }
    private func shuffleCups(){
        guard game==37 && phase==1 else{return}
        for _ in 0..<(5+round*3) {
            let a=Int.random(in:0..<6),b=Int.random(in:0..<6)
            cups.swapAt(a,b)
        }
        drawCups()
        run(.sequence([.wait(forDuration:Double(3+round)),.run{[weak self] in
            self?.phase=2;self?.submitted=Array(repeating:false,count:4);self?.drawCups()
        }]))
    }
    private func chooseCup(_ pos:Int){
        guard !submitted[turn] else{return}
        answers[turn]=pos;submitted[turn]=true
        if submitted.prefix(count).allSatisfy({$0}) {scoreCups()} else {advanceTurn();heading("Выбор сохранён • ход: \(player(turn))")}
    }
    private func scoreCups(){
        for id in 0..<count where cups[answers[id]]==original[id] {scores[id]+=1}
        round+=1
        if round==5 {finish();return}
        phase=0;submitted=Array(repeating:false,count:4);answers=Array(repeating:-1,count:4)
        cups=Array(0..<6);drawCups()
        run(.sequence([.wait(forDuration:1.4),.run{[weak self] in self?.phase=1;self?.shuffleCups()}]))
    }
    private func startBees(){
        bees=(0..<4).map{_ in Int.random(in:1...20)}
        while Set(bees).filter({$0==bees.max()}).count>1 || bees.filter({$0==bees.max()}).count>1 {
            bees=(0..<4).map{_ in Int.random(in:1...20)}
        }
        for i in 0..<4 {symbol("⌂",CGFloat(i)*144-216,0,70,"hive\(i)")}
        heading("Считай пчёл, залетающих в ульи")
        phase=0;beeSpawn=0
    }
    private func beeAnswer(_ id:Int){
        guard !submitted[turn] else{return}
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
            if ended {continue}
            if game==31 {
                let id=actionOwner(point);guard id<humans && !submitted[id] else{continue}
                submitted[id]=true
                response[id]=elapsed<signal ? 100:elapsed-signal
                if submitted.prefix(count).allSatisfy({$0}){finish()}
            } else if game==32 {
                let id=actionOwner(point)
                if name=="target\(id)" {scores[id]+=1;drawTargets()}
            } else if game==33 {continue}
            else if game==30,let id=Int(name.dropFirst(5)),name.hasPrefix("tooth"),turn<humans {chooseTooth(id)}
            else if game==34,let id=Int(name.dropFirst(5)),name.hasPrefix("chest"),turn<humans {chooseChest(id)}
            else if game==35,let id=Int(name.dropFirst(6)),name.hasPrefix("bridge"),turn<humans {chooseBridge(id)}
            else if game==36,let id=Int(name.dropFirst(4)),name.hasPrefix("card"),turn<humans {flip(id)}
            else if game==37 && phase==2,let id=Int(name.dropFirst(3)),name.hasPrefix("cup"),turn<humans {chooseCup(id)}
            else if game==38 && phase==1,let id=Int(name.dropFirst(4)),name.hasPrefix("hive"),turn<humans {beeAnswer(id)}
        }
    }
    override func update(_ now:TimeInterval){
        if last==0 {last=now;return}
        let dt=min(0.05,now-last);last=now
        if ended{return}
        elapsed+=dt;botTick+=dt;Store.shared.addTime(game,dt)
        if game==31 && phase==0 && elapsed>=signal {phase=1;drawSignal()}
        if game==32 && elapsed>=30 {finish();return}
        if game==33 && elapsed>targetSeconds+5 {
            for id in 0..<count where !submitted[id] {submitted[id]=true;response[id]=elapsed}
            finish();return
        }
        if game==38 {
            let total=bees.reduce(0,+)
            if phase==0 && beeSpawn<total && botTick>0.12 {
                botTick=0;var left=beeSpawn,hive=0
                for i in 0..<4 {if left<bees[i] {hive=i;break};left-=bees[i]}
                let bee=symbol("•",CGFloat.random(in:-320...320),-125,18,"bee")
                bee.fontColor = .systemYellow
                bee.run(.sequence([.move(to:CGPoint(x:CGFloat(hive)*144-216,y:0),duration:0.5),.removeFromParent()]))
                beeSpawn+=1
            }
            if phase==0 && beeSpawn==total {phase=1;signal=elapsed+7;heading("7 секунд • выбери улей с наибольшим числом пчёл")}
            if phase==1 && elapsed>=signal {finish();return}
        }
        if bots>0 && botTick>0.55 {
            botTick=0
            for id in humans..<count {
                if game==30 && turn==id,let pick=remaining.randomElement(){chooseTooth(pick)}
                if game==31 && !submitted[id] && elapsed>=signal+Double([0.65,0.35,0.19][Store.shared.difficulty%3]) {
                    submitted[id]=true;response[id]=elapsed-signal
                    if submitted.prefix(count).allSatisfy({$0}) {finish()}
                }
                if game==32 {scores[id]+=Int.random(in:0...1)}
                if game==33 && !submitted[id] && elapsed>=targetSeconds+Double.random(in:-0.8...0.8) {stopTimer(id)}
                if game==34 && turn==id,let pick=remaining.randomElement(){chooseChest(pick)}
                if game==35 && turn==id {chooseBridge(Int.random(in:0...1))}
                if game==36 && turn==id && opened.isEmpty {
                    let pool=cards.indices.filter{!found.contains($0)}
                    let known=pool.first{a in pool.contains{b in a != b && seen[a] != nil && seen[a]==seen[b]}}
                    if let first=known,Store.shared.difficulty>0,
                       let second=pool.first(where:{$0 != first && seen[$0]==seen[first]}) {flip(first);flip(second)}
                    else {for pick in pool.shuffled().prefix(2){flip(pick)}}
                }
                if game==37 && phase==2 && turn==id {chooseCup(Int.random(in:0..<6))}
                if game==38 && phase==1 && turn==id {beeAnswer(Int.random(in:0..<4))}
            }
        }
    }
    private func finish(){
        guard !ended else{return};ended=true
        if game==33 {
            for id in 0..<count {scores[id]=max(0,1000-Int(abs(response[id]-targetSeconds)*100))}
        }
        if game==31 {for id in 0..<count {scores[id]=response[id]>=100 ? -1000:Int(10000/(response[id]+0.01))}}
        if game==38 {
            for id in 0..<count {scores[id]=answers[id]>=0 && bees[answers[id]]==bees.max() ? 1000-Int(response[id]*10):0}
            heading("Пчёлы: \(bees.map(String.init).joined(separator:" / "))")
        }
        let order=(0..<count).sorted{
            if alive[$0] != alive[$1] {return alive[$0]}
            return scores[$0] == scores[$1] ? $0<$1:scores[$0]>scores[$1]
        }
        Store.shared.record(order[0])
        if let tournament=tournament {
            tournament.award(order)
            if tournament.round>=tournament.games.count {Store.shared.completeTournament()}
            controller?.show(TournamentResultScene(size:size,controller:controller!,tournament:tournament,order:order))
        } else {
            let shade=SKShapeNode(rectOf:CGSize(width:580,height:290),cornerRadius:25)
            shade.fillColor = .black.withAlphaComponent(0.96);shade.strokeColor = .systemYellow;shade.zPosition=30;addChild(shade)
            let title=label("🏆 \(player(order[0]))",at:CGPoint(x:0,y:100),size:25,color:.systemYellow);title.zPosition=31
            for (rank,id) in order.enumerated(){
                let line=label("\(rank+1). \(player(id)) • \(scores[id])",at:CGPoint(x:0,y:55-CGFloat(rank)*35),size:17)
                line.zPosition=31
            }
            button("МЕНЮ",at:CGPoint(x:0,y:-110),width:170){[weak self] in self?.controller?.openMenu()}
            children.last?.zPosition=31
        }
    }
}
