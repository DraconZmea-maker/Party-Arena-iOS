import UIKit
import SpriteKit

private struct Fighter {
    var node: SKNode
    var velocity = CGVector.zero
    var input = CGVector.zero
    var health = 3
    var score = 0
    var alive = true
    var cooldown = 0.0
    var trail: [CGPoint] = []
    var human: Bool
    var target = CGPoint.zero
    var boostUntil = 0.0
}
private struct LaserHazard {
    let angle:CGFloat,offset:CGFloat,drift:CGFloat,born:Double
    let node:SKShapeNode
}

final class PlayScene: ArenaScene {
    let game:Int, humans:Int, bots:Int
    let tournament:Tournament?
    private var fighters:[Fighter] = []
    private var inputTouches:[ObjectIdentifier:(Int,CGPoint)] = [:]
    private var objects:[SKNode] = []
    private var ball:SKShapeNode?
    private var ballVelocity = CGVector(dx:125,dy:80)
    private var teamGoals=[0,0]
    private var botStuck=[Double](repeating:0,count:4)
    private var botLastPosition=Array(repeating:CGPoint.zero,count:4)
    private var botEscapeUntil=Array(repeating:0.0,count:4)
    private var botEscapeTarget=Array(repeating:CGPoint.zero,count:4)
    private var botAim=Array(repeating:CGVector(dx:1,dy:0),count:4)
    private var botNextShot=Array(repeating:0.0,count:4)
    private var clock = 0.0, elapsed = 0.0, previous = 0.0, spawn = 0.0, hazard = 0.0
    private var started = false, finished = false, pausedGame = false
    private var holder = 0, signal = 0.0, memoryIndex = 0
    private var memoryPattern:[Int] = []
    private var memoryProgress = [Int](repeating:0,count:4)
    private var countdown:SKLabelNode?
    private var hud:SKLabelNode?
    private var soccerClock:SKLabelNode?
    private var overlay:[SKNode] = []
    private var tiles:[Int:Int] = [:]
    private var fallingWarnings:[Int:Double]=[:]
    private var fallenTiles=Set<Int>()
    private var shrinkingBorder:SKShapeNode?
    private var phase = 0
    private var teeth: Set<Int> = [], badTooth = 0, turn = 0
    private var choiceDelay = 0.0
    private var potatoNode:SKNode?
    private var potatoLock = 0.0
    private var potatoPauseRemaining=0.0
    private var potatoWinnerPending=false
    private var speedBonus:SKNode?
    private var bonusSpawnAt=4.0
    private var placements:[Int] = []
    private var caughtAt=[Double](repeating:60,count:4)
    private var snakeHeadings:[CGVector]=[]
    private var snakeBodies:[[SKShapeNode]]=[]
    private var snakeLengths:[Int]=[]
    private var mazePassages=Set<String>()
    private var mazeWallNodes:[SKShapeNode]=[]
    private var mazeExit:SKShapeNode?
    private var mazeBotTargets:[Int]=[]
    private var mazeBotVisited:[[Int:Int]]=[]
    private var mazeRoute:[Int] = []
    private var mazeDistances:[Int]=[]
    private let mazeColumns = 13, mazeRows = 5
    private var laserBeams:[LaserHazard]=[]
    private var nextLaserWave=1.8
    private var laserWave=0
    private var laserBorder:SKShapeNode?
    private let smokeMetrics=ProcessInfo.processInfo.environment["ARENA_SMOKE_METRICS"]=="1"
    private var smokeBattleRecorded=false
    private var field:CGRect {[5,7,8,12,27].contains(game) ? CGRect(x:-375,y:-151,width:750,height:302):CGRect(x:-270,y:-125,width:540,height:250)}
    private var participants:Int { min(4,humans+bots) }
    private func original(_ id:Int)->Int{tournament?.activeIDs[id] ?? id}
    private func soccerTeam(_ id:Int)->Int{ArenaRules.soccerTeam(original(id))}
    init(size:CGSize,controller:GameController,game:Int,humans:Int,bots:Int,tournament:Tournament? = nil) {
        self.game = game;self.humans = humans;self.bots = bots;self.tournament = tournament
        super.init(size:size,controller:controller)
    }
    required init?(coder:NSCoder){fatalError()}
    override func didMove(to view:SKView) {
        background(); drawArena(); setupPlayers(); setupGame()
        label(MiniGame.all[game].title.uppercased(),at:CGPoint(x:0,y:166),size:23,color:.systemYellow)
        hud = label("",at:CGPoint(x:0,y:140),size:15)
        if game==16 {hud?.isHidden=true}
        if game==1 {soccerClock=label("",at:CGPoint(x:-340,y:140),size:14,color:.systemYellow)}
        label(game==30 ? "По очереди нажимайте на зубы" : "Джойстик — двигаться • касание второй рукой — действие",at:CGPoint(x:0,y:-175),size:11,color:.lightGray)
        let pause = label("Ⅱ",at:CGPoint(x:338,y:157),size:27,name:"pause");pause.zPosition = 20
        countdown = label(MiniGame.all[game].rule,at:CGPoint(x:0,y:9),size:20,color:.white)
        countdown?.zPosition = 20
        let backdrop = SKShapeNode(rectOf:CGSize(width:590,height:72),cornerRadius:15)
        backdrop.fillColor = .black.withAlphaComponent(0.85);backdrop.strokeColor = .systemYellow;backdrop.position = CGPoint(x:0,y:9);backdrop.zPosition = 19;backdrop.name = "intro";addChild(backdrop)
        countdown?.removeFromParent();backdrop.removeFromParent()
        if game==5 {
            let warning=label("КРАЁВ КАРТЫ КАСАТЬСЯ НЕЛЬЗЯ!",at:CGPoint(x:0,y:0),size:29,color:.systemRed)
            warning.zPosition=25
            run(.sequence([.wait(forDuration:2),.run{[weak self] in
                warning.removeFromParent()
                self?.beginCountdown {[weak self] in self?.started=true}
            }]))
        } else {beginCountdown { [weak self] in self?.started=true }}
    }
    private func drawArena(){
        addChild(ArenaArt.themedField(mode:game,size:field.size))
        let mode = game
        if mode==5 || mode==8 {
            let border=SKShapeNode(rectOf:field.size,cornerRadius:5)
            border.strokeColor = .systemRed;border.lineWidth=7;border.fillColor = .clear
            border.zPosition=5;addChild(border)
            if mode==8 {laserBorder=border}
        }
        if [3,6].contains(mode) {
            let circle = SKShapeNode(circleOfRadius:113);circle.strokeColor = .white.withAlphaComponent(0.55);circle.lineWidth = 5;circle.fillColor = .clear;addChild(circle)
        }
        if mode==29 {
            let border=SKShapeNode(rectOf:CGSize(width:506,height:230),cornerRadius:8)
            border.strokeColor = .systemRed;border.lineWidth=5;border.fillColor = .clear
            border.zPosition=3;addChild(border);shrinkingBorder=border
        }
        if mode==1 {drawSoccerField()}
        if mode==27 {
            for position in [CGPoint(x:-95,y:75),CGPoint(x:95,y:-75),CGPoint(x:0,y:0)] {
                let wall=SKShapeNode(rectOf:CGSize(width:52,height:24),cornerRadius:6)
                wall.fillColor = .darkGray;wall.strokeColor = .white;wall.lineWidth=2
                wall.position=position;wall.name="wall";wall.zPosition=1;addChild(wall);objects.append(wall)
            }
        }
        if [9,17,20].contains(mode) {
            for x in [-258,258] { let goal = SKShapeNode(rectOf:CGSize(width:8,height:80));goal.fillColor = .white;goal.strokeColor = .clear;goal.position = CGPoint(x:x,y:0);addChild(goal) }
        }
        if [2,19,28].contains(mode) {
            for x in [-240,-120,0,120,240] { let line = SKShapeNode(rectOf:CGSize(width:4,height:245));line.fillColor = .white.withAlphaComponent(0.2);line.strokeColor = .clear;line.position = CGPoint(x:x,y:0);addChild(line) }
        }
        if mode == 22 || mode == 16 {
            for x in 0..<12 {for y in 0..<5 {
                let tile = SKShapeNode(rectOf:CGSize(width:43,height:43),cornerRadius:3)
                tile.position = CGPoint(x:CGFloat(x)*46-253,y:CGFloat(y)*46-92);tile.fillColor = mode==16 ? .systemTeal:.white.withAlphaComponent(0.09);tile.strokeColor = .white.withAlphaComponent(0.35);tile.name = "tile\(x*5+y)";tile.zPosition = -1;addChild(tile)
            }}
        }
        if mode == 12 {buildMaze()}
        if [0,4,21].contains(mode) {
            for p in [CGPoint(x:-100,y:48),CGPoint(x:90,y:-35)] {
                let cover = SKShapeNode(rectOf:CGSize(width:38,height:34),cornerRadius:7);cover.fillColor = .darkGray;cover.strokeColor = .clear;cover.position = p;cover.name = "wall";addChild(cover);objects.append(cover)
            }
        }
    }
    private func drawSoccerField(){
        let lines=SKNode();lines.zPosition = -1;addChild(lines)
        let outer=SKShapeNode(rectOf:CGSize(width:525,height:233));outer.fillColor = .clear;outer.strokeColor = .white;outer.lineWidth=3;lines.addChild(outer)
        let middle=SKShapeNode(rectOf:CGSize(width:2,height:233));middle.fillColor = .white;middle.strokeColor = .clear;lines.addChild(middle)
        let circle=SKShapeNode(circleOfRadius:42);circle.fillColor = .clear;circle.strokeColor = .white;circle.lineWidth=2;lines.addChild(circle)
        for sign in [-1.0,1.0] {
            let box=SKShapeNode(rectOf:CGSize(width:74,height:124));box.fillColor = .clear;box.strokeColor = .white;box.lineWidth=2
            box.position.x=sign*225;lines.addChild(box)
            let goal=SKShapeNode(rectOf:CGSize(width:14,height:84));goal.fillColor = .white.withAlphaComponent(0.12)
            goal.strokeColor = .white;goal.lineWidth=3;goal.position.x=sign*264;lines.addChild(goal)
            for y in stride(from:-35,through:35,by:14) {
                let mesh=SKShapeNode(rectOf:CGSize(width:14,height:1));mesh.fillColor = .white.withAlphaComponent(0.6)
                mesh.strokeColor = .clear;mesh.position=CGPoint(x:sign*264,y:CGFloat(y));lines.addChild(mesh)
            }
        }
        for i in 0..<18 {
            let stripe=SKShapeNode(rectOf:CGSize(width:29,height:222));stripe.fillColor = .white.withAlphaComponent(i%2==0 ? 0.045:0.01)
            stripe.strokeColor = .clear;stripe.position.x=CGFloat(i)*29-246;stripe.zPosition = -2;lines.addChild(stripe)
        }
    }
    private func setupPlayers(){
        let positions:[CGPoint]
        if game==29 {
            positions=ArenaRules.battleSpawns(participants)
        } else if game==3 || game==6 {
            positions = ArenaRules.arenaSpawns(participants)
        } else if game==27 {
            positions=[CGPoint(x:-275,y:0),CGPoint(x:270,y:105),CGPoint(x:270,y:-105),CGPoint(x:90,y:0)]
        } else if game==12 {
            positions=(0..<4).map{mazePoint(mazeRoute[min($0,mazeRoute.count-1)])}
        } else if game==1 {
            positions=[CGPoint(x:-170,y:-45),CGPoint(x:170,y:-45),CGPoint(x:170,y:45),CGPoint(x:-170,y:45)]
        } else {positions = [CGPoint(x:-190,y:-65),CGPoint(x:190,y:65),CGPoint(x:-190,y:65),CGPoint(x:190,y:-65)]}
        for i in 0..<participants {
            let icon = ArenaArt.avatar(original(i),mode:game)
            icon.position = positions[i];icon.zPosition = 4;addChild(icon)
            fighters.append(Fighter(node:icon,human:i<humans,target:CGPoint(x:0,y:0)))
            if game==12 {mazeBotTargets.append(mazeRoute[min(i,mazeRoute.count-1)]);mazeBotVisited.append([:])}
            if game==5 {
                snakeHeadings.append(CGVector(dx:i%2==0 ? 1:-1,dy:0))
                snakeLengths.append(4)
                var segments:[SKShapeNode]=[]
                for part in 0..<4 {
                    let body=SKShapeNode(circleOfRadius:CGFloat(11-part/3))
                    body.fillColor=SKColor.players[original(i)].withAlphaComponent(0.9)
                    body.strokeColor = .white.withAlphaComponent(0.8);body.lineWidth=1.5
                    body.position=CGPoint(x:positions[i].x+CGFloat(i%2==0 ? -1:1)*CGFloat(part+1)*15,y:positions[i].y)
                    body.zPosition=3;addChild(body);segments.append(body)
                }
                snakeBodies.append(segments)
                fighters[i].trail=(0..<90).map{step in
                    CGPoint(x:positions[i].x+CGFloat(i%2==0 ? -1:1)*CGFloat(step)*2,y:positions[i].y)
                }
            }
            if game==27 {ArenaArt.policeOutfit(icon,police:i==0)}
            if i<humans && game != 23 && game != 24 {
                let corners = [CGPoint(x:-300,y:-105),CGPoint(x:300,y:60),CGPoint(x:-300,y:60),CGPoint(x:300,y:-105)]
                let radius=44*CGFloat(Store.shared.joystickScale)
                let stick = SKShapeNode(circleOfRadius:radius);stick.fillColor = SKColor.players[original(i)].withAlphaComponent(Store.shared.joystickOpacity*0.5);stick.strokeColor = SKColor.players[original(i)].withAlphaComponent(Store.shared.joystickOpacity);stick.lineWidth = 2;stick.position = corners[i];stick.name = "stick\(i)";stick.zPosition = 10;addChild(stick)
                let dot = SKShapeNode(circleOfRadius:radius*0.27);dot.fillColor = SKColor.players[original(i)];dot.strokeColor = .white;dot.name="knob\(i)";stick.addChild(dot)
            }
        }
    }
    private func setupGame(){
        clock = game==27 ? 60:([2,8,15,19,28].contains(game) ? 75:45)
        if [1,9,17,20].contains(game){makeBall(11,game==1 || game==17 ? .white:.systemOrange)}
        if game==5 {spawnItem(kind:"apple")}
        if game==7 {holder = Int.random(in:0..<participants);hazard = 8;showDynamite()}
        if game==23 { signal = Double.random(in:1.5...4) }
        if game==24 {memoryPattern = (0..<5).map{_ in Int.random(in:0..<4)};signal = 2}
        if game==24 {drawMemoryPads()}
        if game==15 {for i in 0..<5 {spawnItem(at:CGPoint(x:CGFloat(i)*96-192,y:CGFloat(i%2)*110-55),kind:"▣",value:0)}}
        if game==29 {hazard = 115}
        if smokeMetrics {
            if game==10 || game==21 {UserDefaults.standard.set(0,forKey:"smokeBotsFired\(game)")}
            if game==29 {UserDefaults.standard.set(0,forKey:"smokeBattleAliveStart")}
            if game==8 {UserDefaults.standard.set(0,forKey:"smokeLaserCount")}
            UserDefaults.standard.synchronize()
        }
        if game==10 || game==21 {
            for id in humans..<participants {botNextShot[id]=Double.random(in:0.4...0.9)}
        }
        if game==30 {resetTeeth()}
        if game==31 {signal = Double.random(in:1.5...4)}
        if game==32 {
            for id in 0..<3 {
                let chest = label("🎁",at:CGPoint(x:CGFloat(id-1)*125,y:0),size:58,name:"chest\(id)")
                chest.zPosition = 12
            }
        }
    }
    private func memoryZone(_ id:Int)->CGPoint {
        if humans==1{return .zero}
        if humans==2{return CGPoint(x:id==0 ? -190:190,y:0)}
        if humans==3{return [CGPoint(x:-190,y:-65),CGPoint(x:190,y:-65),CGPoint(x:0,y:65)][id]}
        return [CGPoint(x:-190,y:-65),CGPoint(x:190,y:65),CGPoint(x:-190,y:65),CGPoint(x:190,y:-65)][id]
    }
    private func drawMemoryPads(){
        for id in 0..<humans {
            let center=memoryZone(id)
            for (direction,offset) in [("←",CGPoint(x:-52,y:0)),("→",CGPoint(x:52,y:0)),("↑",CGPoint(x:0,y:33)),("↓",CGPoint(x:0,y:-33))] {
                let chip=SKShapeNode(circleOfRadius:20)
                chip.fillColor=SKColor.players[original(id)].withAlphaComponent(0.38)
                chip.strokeColor = .white;chip.position=CGPoint(x:center.x+offset.x,y:center.y+offset.y)
                addChild(chip)
                let text=SKLabelNode(fontNamed:"AvenirNext-Bold")
                text.text=direction;text.fontSize=23;text.verticalAlignmentMode = .center
                chip.addChild(text)
            }
        }
    }
    private func resetTeeth(){
        for node in children where node.name?.hasPrefix("tooth")==true {node.removeFromParent()}
        childNode(withName:"croc")?.removeFromParent()
        teeth = Set(0..<10); badTooth = Int.random(in:0..<10)
        let croc = label("🐊",at:CGPoint(x:0,y:5),size:105,name:"croc");croc.zPosition = 2
        for id in 0..<10 {
            let x = CGFloat(id%5-2)*67, y = id<5 ? 75.0:-68.0
            let tooth = label("🦷",at:CGPoint(x:x,y:y),size:34,name:"tooth\(id)")
            tooth.zPosition = 12
        }
        hud?.text = "Ход: \(playerName(turn))"
    }
    private func playerName(_ id:Int)->String{["КРАСНЫЙ","СИНИЙ","ЗЕЛЁНЫЙ","ЖЁЛТЫЙ"][id]}
    private func pickTooth(_ id:Int){
        guard started && !finished && !pausedGame && game==30 && teeth.contains(id) else{return}
        teeth.remove(id);childNode(withName:"tooth\(id)")?.removeFromParent()
        if id==badTooth {
            fighters[turn].alive = false;fighters[turn].health = 0
            fighters[turn].node.alpha = 0.25
            if fighters.filter({$0.alive}).count<=1 {endGame();return}
            turn = (turn+1)%participants
            while !fighters[turn].alive {turn = (turn+1)%participants}
            resetTeeth()
        } else {
            turn = (turn+1)%participants
            while !fighters[turn].alive {turn = (turn+1)%participants}
            hud?.text = "Ход: \(playerName(turn))"
        }
    }
    private func pickChest(_ id:Int){
        guard started && !finished && !pausedGame && game==32 else{return}
        fighters[turn].score += [0,1,2,3,5].randomElement()!
        turn = (turn+1)%participants
        hud?.text = "Ход: \(playerName(turn))"
    }
    private func makeBall(_ radius:CGFloat,_ color:SKColor){
        let node=SKShapeNode(circleOfRadius:radius);node.fillColor=color;node.strokeColor = .white;node.lineWidth=2
        node.position = .zero;node.zPosition=2;addChild(node);ball=node
        if game==1 {
            let center=SKShapeNode(circleOfRadius:4);center.fillColor = .black;center.strokeColor = .clear;node.addChild(center)
            for i in 0..<5 {
                let angle=CGFloat(i)*(.pi*2/5)
                let spot=SKShapeNode(circleOfRadius:2.1);spot.fillColor = .black;spot.strokeColor = .clear
                spot.position=CGPoint(x:cos(angle)*8,y:sin(angle)*8);node.addChild(spot)
            }
        }
    }
    private func mazeCell(_ x:Int,_ y:Int)->Int{y*mazeColumns+x}
    private func mazePoint(_ cell:Int)->CGPoint{CGPoint(x:CGFloat(cell%mazeColumns)*58-348,y:CGFloat(cell/mazeColumns)*58-116)}
    private func buildMaze(){
        let columns=mazeColumns,rows=mazeRows
        let layout=MazeLayout(columns:columns,rows:rows)
        let edges=layout.passages;mazePassages=edges;mazeRoute=layout.route
        mazeDistances=Array(repeating:9999,count:columns*rows)
        let exitCell=columns*rows-1
        mazeDistances[exitCell]=0
        var frontier=[exitCell],cursor=0
        while cursor<frontier.count {
            let cell=frontier[cursor];cursor+=1
            let x=cell%columns,y=cell/columns
            for (nx,ny) in [(x-1,y),(x+1,y),(x,y-1),(x,y+1)] where nx>=0 && nx<columns && ny>=0 && ny<rows {
                let next=mazeCell(nx,ny)
                if edges.contains(MazeLayout.edge(cell,next)) && mazeDistances[next]==9999 {
                    mazeDistances[next]=mazeDistances[cell]+1;frontier.append(next)
                }
            }
        }
        for y in 0..<rows {for x in 0..<columns {
            let cell=mazeCell(x,y),p=mazePoint(cell)
            for (nx,ny) in [(x+1,y),(x,y+1)] where nx<columns && ny<rows {
                let next=mazeCell(nx,ny)
                if !edges.contains(MazeLayout.edge(cell,next)) {
                    let q=mazePoint(next),wall=SKShapeNode(rectOf:CGSize(width:nx==x ? 58:6,height:nx==x ? 6:58),cornerRadius:3)
                    wall.fillColor = .systemIndigo;wall.strokeColor = .cyan.withAlphaComponent(0.5)
                    wall.position=CGPoint(x:(p.x+q.x)/2,y:(p.y+q.y)/2);wall.name="mazeWall";wall.zPosition=2
                    wall.alpha=0;addChild(wall);objects.append(wall);mazeWallNodes.append(wall)
                }
            }
        }}
        let exit=SKShapeNode(circleOfRadius:14);exit.position=mazePoint(columns*rows-1)
        exit.fillColor = .systemGreen;exit.strokeColor = .white;exit.name="exit";exit.alpha=0
        addChild(exit);mazeExit=exit
    }
    private func spawnItem(at point:CGPoint? = nil,kind:String,value:Int = 1){
        let node:SKNode
        if kind=="coin" {
            let coin=SKShapeNode(circleOfRadius:12);coin.fillColor = .systemYellow;coin.strokeColor = .orange;coin.lineWidth=3
            let shine=SKShapeNode(circleOfRadius:4);shine.fillColor = .white.withAlphaComponent(0.9);shine.strokeColor = .clear
            shine.position=CGPoint(x:-4,y:5);coin.addChild(shine)
            coin.run(.repeatForever(.sequence([.scaleX(to:0.22,duration:0.42),.scaleX(to:1,duration:0.42)])))
            node=coin
        } else if kind=="fish" {
            node=ArenaArt.fish(variant:Int.random(in:0..<5))
        } else {
            let object:SKShapeNode
            switch kind {
            case "apple":
                object=SKShapeNode(circleOfRadius:11);object.fillColor = .systemRed
                let leaf=SKShapeNode(ellipseOf:CGSize(width:10,height:5));leaf.fillColor = .systemGreen
                leaf.position=CGPoint(x:4,y:13);object.addChild(leaf)
            case "chicken":
                object=SKShapeNode(ellipseOf:CGSize(width:24,height:19));object.fillColor = .white
                let beak=SKShapeNode(circleOfRadius:4);beak.fillColor = .orange;beak.position.x=13;object.addChild(beak)
            case "meteor":
                object=SKShapeNode(circleOfRadius:13);object.fillColor = .brown
                let ember=SKShapeNode(circleOfRadius:6);ember.fillColor = .orange;ember.position=CGPoint(x:-7,y:6);object.addChild(ember)
            case "barrier":
                object=SKShapeNode(rectOf:CGSize(width:24,height:24),cornerRadius:3);object.fillColor = .systemOrange
            default:
                object=SKShapeNode(ellipseOf:CGSize(width:24,height:18));object.fillColor = .gray
            }
            object.strokeColor = .white;object.lineWidth=2;node=object
        }
        node.position = point ?? CGPoint(x:CGFloat.random(in:-240...240),y:CGFloat.random(in:-99...99));node.name = "item\(value)";node.zPosition = 1;addChild(node);objects.append(node)
    }
    private func fire(_ id:Int){
        guard started && !finished && !pausedGame && potatoPauseRemaining<=0 && fighters[id].alive && fighters[id].cooldown<=0 else{return}
        if game==23 || game==31 { reaction(id);return }
        if game==24 {return}
        if game==3 || game==6 {
            let origin=fighters[id].node.position
            var direction=fighters[id].input
            if hypot(direction.dx,direction.dy)<0.15 {
                if let nearest=fighters.indices.filter({$0 != id && fighters[$0].alive}).min(by:{distance(origin,fighters[$0].node.position)<distance(origin,fighters[$1].node.position)}) {
                    direction=unit(from:origin,to:fighters[nearest].node.position)
                }
            }
            let length=max(0.001,hypot(direction.dx,direction.dy))
            direction=CGVector(dx:direction.dx/length,dy:direction.dy/length)
            fighters[id].cooldown=0.5
            fighters[id].node.run(.sequence([.scaleX(to:1.22,duration:0.12),.scaleX(to:1,duration:0.18)]))
            for other in fighters.indices where other != id && fighters[other].alive {
                let p=fighters[other].node.position,dx=p.x-origin.x,dy=p.y-origin.y,d=hypot(dx,dy)
                if d<54 && d>0.1 && (dx*direction.dx+dy*direction.dy)/d>0.55 {
                    fighters[other].velocity.dx+=direction.dx*(game==6 ? 180:240)
                    fighters[other].velocity.dy+=direction.dy*(game==6 ? 180:240)
                    let flash=SKShapeNode(circleOfRadius:13);flash.fillColor = .systemYellow;flash.strokeColor = .white
                    flash.position=CGPoint(x:(p.x+origin.x)/2,y:(p.y+origin.y)/2);addChild(flash)
                    flash.run(.sequence([.group([.scale(to:2,duration:0.2),.fadeOut(withDuration:0.2)]),.removeFromParent()]))
                }
            }
            return
        }
        if game==28 { fighters[id].velocity.dy += 155;return }
        if [1,9,17,20].contains(game){
            if let ball = ball, distance(ball.position,fighters[id].node.position)<55 {let dir = unit(from:fighters[id].node.position,to:ball.position);ballVelocity = CGVector(dx:dir.dx*250,dy:dir.dy*250); fighters[id].cooldown = 0.3 }
            return
        }
        if game==11 {spawnItem(at:fighters[id].node.position,kind:"fish",value:3);fighters[id].cooldown = 1;return}
        if game==7 {return}
        if game==8 {
            fighters[id].cooldown=0.55
            fighters[id].node.run(.sequence([.scale(to:1.5,duration:0.16),.scale(to:1,duration:0.3)]))
            return
        }
        if [0,4,10,14,18,21,29].contains(game) {
            let vector:CGVector
            if !fighters[id].human && (game==10 || game==21) {vector=botAim[id]}
            else if fighters[id].input.dx == 0 && fighters[id].input.dy == 0 {
                let target=fighters.indices.first{$0 != id && fighters[$0].alive} ?? id
                vector=unit(from:fighters[id].node.position,to:fighters[target].node.position)
            } else {vector=fighters[id].input}
            let projectile = SKShapeNode(circleOfRadius:game==14 ? 4:6);projectile.fillColor = game==21 ? .white:SKColor.players[original(id)];projectile.strokeColor = game==21 ? .lightGray:.white;projectile.position = fighters[id].node.position;projectile.name = "shot\(id)";projectile.userData = NSMutableDictionary(dictionary:["vx":vector.dx*CGFloat(game==14 ? 225:300),"vy":vector.dy*CGFloat(game==14 ? 225:300),"owner":id]);addChild(projectile);objects.append(projectile);fighters[id].cooldown = game==14 ? 0.65:0.42
            if smokeMetrics && !fighters[id].human && (game==10 || game==21) {
                let key="smokeBotsFired\(game)"
                UserDefaults.standard.set(UserDefaults.standard.integer(forKey:key)+1,forKey:key)
                UserDefaults.standard.synchronize()
            }
        } else {fighters[id].velocity.dx += fighters[id].input.dx*110;fighters[id].velocity.dy += fighters[id].input.dy*110;fighters[id].cooldown = 0.35}
    }
    private func reaction(_ id:Int){if elapsed>=signal && phase==0 {fighters[id].score+=2;phase = 1;signal = elapsed+Double.random(in:1.3...3)} else {fighters[id].score-=1}}
    private func memoryTap(_ id:Int,_ selected:Int){
        guard elapsed>=signal else{return}
        if selected == memoryPattern[memoryProgress[id]] {
            memoryProgress[id]+=1
            if memoryProgress[id] == memoryPattern.count {
                fighters[id].score+=memoryPattern.count
                memoryProgress[id] = 0
                memoryPattern.append(Int.random(in:0..<4))
                signal = elapsed+2
            }
        } else {fighters[id].score = max(0,fighters[id].score-1);memoryProgress[id] = 0}
        fighters[id].cooldown = 0.35
    }
    override func touchesBegan(_ touches:Set<UITouch>,with event:UIEvent?){
        for touch in touches {
            let point = touch.location(in:self),hit = atPoint(point)
            if hit.name=="pause" {pauseMenu();continue}
            if pausedGame || finished {let node = hit.name == nil ? hit.parent:hit;if let key = node?.name,let action = buttons[key]{action()};continue}
            guard started else{continue}
            if game==7 && potatoPauseRemaining>0 {continue}
            let node = hit.name == nil ? hit.parent:hit
            if game==24 {
                let id:Int
                if humans==1{id=0}
                else if humans==2{id=point.x<0 ? 0:1}
                else if humans==3{id=point.y<0 ? (point.x<0 ? 0:1):2}
                else{id=point.y<0 ? (point.x<0 ? 0:3):(point.x<0 ? 2:1)}
                if id<humans {
                    let center=memoryZone(id),dx=point.x-center.x,dy=point.y-center.y
                    let selected=abs(dx)>abs(dy) ? (dx<0 ? 0:1):(dy>0 ? 2:3)
                    memoryTap(id,selected)
                }
                continue
            }
            if game==30 {if turn<humans,let name=node?.name,name.hasPrefix("tooth"),let id=Int(name.dropFirst(5)){pickTooth(id)};continue}
            if game==32 {if turn<humans,let name=node?.name,name.hasPrefix("chest"),let id=Int(name.dropFirst(5)){pickChest(id)};continue}
            let corners = [CGPoint(x:-300,y:-105),CGPoint(x:300,y:60),CGPoint(x:-300,y:60),CGPoint(x:300,y:-105)]
            if let id = (0..<humans).min(by:{distance(corners[$0],point)<distance(corners[$1],point)}),distance(corners[id],point)<CGFloat(70*Store.shared.joystickScale) {
                if game==10 || game==3 || game==6 {fire(id)}
                inputTouches[ObjectIdentifier(touch)] = (id,corners[id])
                if game != 10 {updateTouch(touch)}
            } else {
                let id:Int
                if humans==1{id=0}
                else if humans==2{id=point.x<0 ? 0:1}
                else if humans==3{id=point.y<0 ? (point.x<0 ? 0:1):2}
                else{id=point.y<0 ? (point.x<0 ? 0:3):(point.x<0 ? 2:1)}
                if id<humans {fire(id)}
            }
        }
    }
    override func touchesMoved(_ touches:Set<UITouch>,with event:UIEvent?){for touch in touches {updateTouch(touch)}}
    override func touchesCancelled(_ touches:Set<UITouch>,with event:UIEvent?){release(touches)}
    override func touchesEnded(_ touches:Set<UITouch>,with event:UIEvent?){release(touches)}
    private func updateTouch(_ touch:UITouch){guard let (id,center) = inputTouches[ObjectIdentifier(touch)] else{return};let point = touch.location(in:self);let dx = point.x-center.x,dy = point.y-center.y;let sensitivity:[CGFloat]=[1.25,1,0.8];let length = max(44*CGFloat(Store.shared.joystickScale)*sensitivity[Store.shared.option("joystickSensitivity")%3],sqrt(dx*dx+dy*dy));fighters[id].input = CGVector(dx:dx/length,dy:dy/length);if let knob=childNode(withName:"stick\(id)")?.childNode(withName:"knob\(id)"){knob.position=CGPoint(x:dx/length*30,y:dy/length*30)}}
    private func release(_ touches:Set<UITouch>){for touch in touches {if let (id,_) = inputTouches.removeValue(forKey:ObjectIdentifier(touch)){fighters[id].input = .zero;childNode(withName:"stick\(id)")?.childNode(withName:"knob\(id)")?.position = .zero}}}
    private func pauseMenu(){guard started && !finished else{return};pausedGame = true;let shade = SKShapeNode(rectOf:CGSize(width:520,height:260),cornerRadius:25);shade.fillColor = .black.withAlphaComponent(0.93);shade.strokeColor = .systemYellow;shade.zPosition = 30;shade.name = "shade";addChild(shade);overlay.append(shade)
        menuButton("ПРОДОЛЖИТЬ",at:CGPoint(x:0,y:60)){[weak self] in self?.closePause()}
        menuButton("ЗАНОВО",at:CGPoint(x:0,y:0)){[weak self] in guard let self = self else{return};self.controller?.startGame(self.game,humans:self.humans,bots:self.bots,tournament:self.tournament)}
        menuButton("ГЛАВНОЕ МЕНЮ",at:CGPoint(x:0,y:-60)){[weak self] in self?.controller?.openMenu()}
    }
    private func menuButton(_ text:String,at point:CGPoint,action:@escaping()->Void){button(text,at:point,width:205,color:.systemIndigo,action:action);children.last?.zPosition = 31; if let last = children.last{overlay.append(last)}}
    private func closePause(){overlay.forEach{$0.removeFromParent()};overlay.removeAll();buttons.removeAll();pausedGame = false;previous = 0}
    override func update(_ currentTime:TimeInterval){
        if previous==0 {previous = currentTime;return}
        let dt = min(0.05,currentTime-previous);previous = currentTime
        if !started || pausedGame || finished {return}
        if game==7 && potatoPauseRemaining>0 {
            potatoPauseRemaining=max(0,potatoPauseRemaining-dt)
            hud?.text=String(format:"ВЗРЫВ • продолжение через %.1f с",potatoPauseRemaining)
            if potatoPauseRemaining<=0 {
                if potatoWinnerPending {endGame(skipVictoryDelay:true)}
                else {
                    holder=fighters.indices.filter{fighters[$0].alive}.randomElement() ?? 0
                    hazard=8;potatoLock=0.8;showDynamite()
                }
            }
            return
        }
        elapsed+=dt;clock-=dt;spawn+=dt
        if smokeMetrics && game==29 && !smokeBattleRecorded {
            smokeBattleRecorded=true
            UserDefaults.standard.set(fighters.filter{$0.alive}.count,forKey:"smokeBattleAliveStart")
            UserDefaults.standard.synchronize()
        }
        Store.shared.addTime(game,dt)
        if game==8 && fighters.prefix(humans).contains(where:{$0.alive}) {
            if elapsed>=30 {AchievementCenter.shared.mark("laser30")}
            if elapsed>=60 {AchievementCenter.shared.mark("laser60")}
        }
        if game==30 || game==32 {
            choiceDelay+=dt
            if turn>=humans && choiceDelay>0.8 {
                choiceDelay=0
                if game==30,let tooth=teeth.randomElement(){pickTooth(tooth)}
                if game==32 {pickChest(Int.random(in:0..<3))}
            }
            if game==32 && clock<=0 {endGame()}
            return
        }
        // Elimination matches continue until a survivor is decided, including bot-only finales.
        if clock<=0 && ![0,3,5,6,7,8,10,14,16,18,21,26,27,29].contains(game) {endGame();return}
        for id in fighters.indices {
            fighters[id].cooldown = max(0,fighters[id].cooldown-dt)
            if !fighters[id].human {bot(id,dt)}
            if !fighters[id].alive {continue}
            if game==5 {
                let input=fighters[id].input,old=snakeHeadings[id]
                let amount=hypot(input.dx,input.dy)
                if amount>0.22 {
                    let direction=CGVector(dx:input.dx/amount,dy:input.dy/amount)
                    if direction.dx*old.dx+direction.dy*old.dy > -0.8 {snakeHeadings[id]=direction}
                }
                let direction=snakeHeadings[id]
                fighters[id].node.position.x+=direction.dx*CGFloat(dt)*96
                fighters[id].node.position.y+=direction.dy*CGFloat(dt)*96
                fighters[id].node.zRotation=atan2(direction.dy,direction.dx)
                if !field.insetBy(dx:15,dy:15).contains(fighters[id].node.position) {eliminate(id)}
                continue
            }
            let friction:CGFloat = game==6 ? 0.985:game==3 ? 0.74:0.88
            let speed:CGFloat = ([2,19,28].contains(game) ? 118:game==6 ? 92:145) * (game==7 && elapsed<fighters[id].boostUntil ? 1.5:1)
            fighters[id].velocity.dx = fighters[id].velocity.dx*friction+fighters[id].input.dx*speed*CGFloat(dt)*5
            fighters[id].velocity.dy = fighters[id].velocity.dy*friction+fighters[id].input.dy*speed*CGFloat(dt)*5
            let maxSpeed:CGFloat = (game==6 ? 175:225) * (game==7 && elapsed<fighters[id].boostUntil ? 1.5:1)
            let length = hypot(fighters[id].velocity.dx,fighters[id].velocity.dy)
            if length>maxSpeed {fighters[id].velocity.dx *= maxSpeed/length;fighters[id].velocity.dy *= maxSpeed/length}
            let previous=fighters[id].node.position
            fighters[id].node.position.x+=fighters[id].velocity.dx*CGFloat(dt);fighters[id].node.position.y+=fighters[id].velocity.dy*CGFloat(dt)
            if game==12 || game==27 {
                let walls=game==12 ? mazeWallNodes.map{$0.frame}:objects.filter{$0.name=="wall"}.map{$0.frame}
                let resolved=MazeCollision.slide(from:previous,to:fighters[id].node.position,radius:10,walls:walls)
                if abs(resolved.x-fighters[id].node.position.x)>0.01 {fighters[id].velocity.dx=0}
                if abs(resolved.y-fighters[id].node.position.y)>0.01 {fighters[id].velocity.dy=0}
                fighters[id].node.position=resolved
            }
            let position = fighters[id].node.position
            if ((game==3 || game==6) && distance(position,.zero)>110) || (game==29 && (abs(position.x)>CGFloat(hazard*2.2) || abs(position.y)>CGFloat(hazard))) {eliminate(id);continue}
            else if !field.insetBy(dx:12,dy:12).contains(position) {
                if [3,6,15,16,26].contains(game) {damage(id,1)}
                let limits=field.insetBy(dx:13,dy:13)
                fighters[id].node.position.x = max(limits.minX,min(limits.maxX,position.x))
                fighters[id].node.position.y = max(limits.minY,min(limits.maxY,position.y))
                fighters[id].velocity = CGVector(dx:-fighters[id].velocity.dx*0.3,dy:-fighters[id].velocity.dy*0.3)
            }
        }
        if ![5,12,24,27].contains(game) {pushArena(dt)}
        mechanics(dt)
        if game==27 && clock<=0 {endGame();return}
        for id in fighters.indices where fighters[id].alive {ArenaArt.animateActor(fighters[id].node,velocity:fighters[id].velocity,time:elapsed)}
        for id in fighters.indices {if !fighters[id].alive {fighters[id].node.alpha = 0.25}}
        let timeText=game==7 ? "ДИНАМИТ \(max(0,Int(ceil(hazard)))) с    ":clock<=0 && [0,3,5,6,8,10,14,16,18,21,26,29].contains(game) ? "ДО ПОСЛЕДНЕГО    ":"\(max(0,Int(clock))) с    "
        hud?.text = timeText + fighters.enumerated().map{"\(["К","С","З","Ж"][original($0.offset)]): \($0.element.score)"}.joined(separator:"     ")
        if game==27 {let seconds=max(0,Int(ceil(clock)));hud?.text=String(format:"%02d:%02d",seconds/60,seconds%60)}
        if game==1 {
            hud?.text="КРАСНЫЙ + ЖЁЛТЫЙ  \(teamGoals[0]) : \(teamGoals[1])  СИНИЙ + ЗЕЛЁНЫЙ"
            soccerClock?.text="\(Int(clock)) с"
        }
        if game==24 {hud?.text = elapsed<signal ? "Запомни: \(memoryPattern.map{["←","→","↑","↓"][$0]}.joined(separator:"  "))" : "Повтори касаниями: \(memoryPattern.count) шагов"}
        if game==31 {hud?.text = elapsed<signal ? "Жди зелёный..." : "🟢 НАЖМИ!"}
        if game==7 && potatoPauseRemaining>0 {return}
        if fighters.filter({$0.alive}).count<=1 && participants>1 {endGame()}
    }
    private func bot(_ id:Int,_ dt:Double){
        guard fighters[id].alive else{return}
        let difficulty = Store.shared.difficulty%3
        if Int(elapsed*Double([2,4,8][difficulty])) == Int((elapsed-dt)*Double([2,4,8][difficulty])) {return}
        var target = CGPoint.zero
        if game==5 {
            let p=fighters[id].node.position
            let apple=objects.first{$0.name=="item1"}?.position ?? .zero
            let toward=unit(from:p,to:apple),old=snakeHeadings[id]
            let options=[toward,old,CGVector(dx:-old.dy,dy:old.dx),CGVector(dx:old.dy,dy:-old.dx)]
            let safe=options.filter{direction in
                let ahead=CGPoint(x:p.x+direction.dx*48,y:p.y+direction.dy*48)
                return field.insetBy(dx:22,dy:22).contains(ahead) && !snakeBodies.flatMap{$0}.contains(where:{distance($0.position,ahead)<18})
            }
            fighters[id].input=safe.first ?? CGVector(dx:-old.dy,dy:old.dx)
            return
        }
        if [1,9,17,20].contains(game) {target = ball?.position ?? .zero}
        if game==1 {
            let p=fighters[id].node.position,b=ball?.position ?? .zero
            let side:CGFloat=soccerTeam(id)==0 ? 1:-1
            let teammates=fighters.indices.filter{$0 != id && soccerTeam($0)==soccerTeam(id) && fighters[$0].alive}
            if teammates.contains(where:{distance(fighters[$0].node.position,b)<distance(p,b)}) {
                target=CGPoint(x:side * -145,y:CGFloat(id%2==0 ? 42:-42)+b.y*0.3)
            } else {target=CGPoint(x:b.x-side*24,y:b.y)}
            for other in fighters.indices where other != id && fighters[other].alive {
                let near=fighters[other].node.position
                if distance(p,near)<55 {
                    let away=unit(from:near,to:p)
                    target.x+=away.dx*35;target.y+=away.dy*35
                }
            }
        }
        else if [5,11,13,25].contains(game),let item = objects.filter({$0.name?.hasPrefix("item")==true}).min(by:{distance($0.position,fighters[id].node.position)<distance($1.position,fighters[id].node.position)}) {target = item.position}
        else if game==12 {
            let p=fighters[id].node.position
            let current=mazeBotTargets[id]
            if distance(p,mazePoint(current))<12 {
                mazeBotVisited[id][current,default:0]+=1
                let x=current%mazeColumns,y=current/mazeColumns
                let neighbours=[(x-1,y),(x+1,y),(x,y-1),(x,y+1)]
                    .filter{$0.0>=0 && $0.0<mazeColumns && $0.1>=0 && $0.1<mazeRows}
                    .map{mazeCell($0.0,$0.1)}
                    .filter{mazePassages.contains(MazeLayout.edge(current,$0))}
                if let next=neighbours.shuffled().min(by:{mazeBotVisited[id][$0,default:0]<mazeBotVisited[id][$1,default:0]}) {
                    mazeBotTargets[id]=next
                }
            }
            target=mazePoint(mazeBotTargets[id])
        }
        else if [2,15,19,28].contains(game) {target = CGPoint(x:250,y:fighters[id].node.position.y)}
        else if game==3 || game==6 {
            let p=fighters[id].node.position
            if distance(p,.zero)>83 {target = .zero}
            else if let enemy=fighters.indices.filter({$0 != id && fighters[$0].alive}).min(by:{distance(fighters[$0].node.position,p)<distance(fighters[$1].node.position,p)}) {
                target=fighters[enemy].node.position
            }
        }
        else if [8,16,26,29].contains(game) {target = CGPoint(x:CGFloat.random(in:-70...70),y:CGFloat.random(in:-70...70))}
        if game==16 {
            let p=fighters[id].node.position
            let choices=(0..<60).filter{!fallenTiles.contains($0) && fallingWarnings[$0]==nil}
            if let safe=choices.min(by:{distance(tilePoint($0),p)<distance(tilePoint($1),p)}) {target=tilePoint(safe)}
        }
        if game==27 {
            let p=fighters[id].node.position
            if id==0,let bandit=fighters.indices.filter({$0>0 && fighters[$0].alive}).min(by:{distance(fighters[$0].node.position,p)<distance(fighters[$1].node.position,p)}) {target=fighters[bandit].node.position}
            else if id>0 && fighters[0].alive {
                let cop=fighters[0].node.position
                target=CGPoint(x:max(-340,min(340,p.x+(p.x-cop.x)*1.8)),y:max(-125,min(125,p.y+(p.y-cop.y)*1.8)))
            }
            let forward=CGPoint(x:p.x+(target.x-p.x)*0.3,y:p.y+(target.y-p.y)*0.3)
            if let wall=objects.first(where:{$0.name=="wall" && $0.frame.insetBy(dx:-22,dy:-22).contains(forward)}) {
                target=CGPoint(x:wall.position.x,y:wall.position.y+(p.y>=wall.position.y ? 43:-43))
            }
        }
        if game==29 {
            let p=fighters[id].node.position
            if abs(p.x)>CGFloat(hazard*2.2-32) || abs(p.y)>CGFloat(hazard-28) {target = .zero}
        }
        else if [0,4,10,14,18,21].contains(game),let enemy = fighters.indices.filter({$0 != id && fighters[$0].alive}).min(by:{distance(fighters[$0].node.position,fighters[id].node.position)<distance(fighters[$1].node.position,fighters[id].node.position)}) {target = fighters[enemy].node.position}
        if [0,4,14,18,29].contains(game) && Double.random(in:0...1)<[0.1,0.23,0.42][difficulty] {fire(id)}
        if (game==3 || game==6) && fighters[id].cooldown<=0 && distance(fighters[id].node.position,target)<52 {fire(id)}
        if game==10 || game==21 {target=battleBotTarget(id,defaultTarget:target)}
        if [1,9,17,20].contains(game) && distance(fighters[id].node.position,target)<45 {fire(id)}
        if game==7 {
            let others=fighters.indices.filter{$0 != id && fighters[$0].alive}
            if holder==id,let nearest=others.min(by:{distance(fighters[$0].node.position,fighters[id].node.position)<distance(fighters[$1].node.position,fighters[id].node.position)}) {target=fighters[nearest].node.position}
            else if holder != id, fighters[holder].alive {let p=fighters[id].node.position,h=fighters[holder].node.position;target=CGPoint(x:p.x+(p.x-h.x),y:p.y+(p.y-h.y))}
        }
        if game==8 {
            let p=fighters[id].node.position
            if let hazard=laserBeams.min(by:{laserDistance($0,at:p)<laserDistance($1,at:p)}),laserDistance(hazard,at:p)<54 {
                let projected=hazard.offset+hazard.drift*CGFloat(min(1.7,max(1,elapsed-hazard.born)))
                let side:CGFloat=p.x*cos(hazard.angle)+p.y*sin(hazard.angle)>projected ? 1:-1
                target=CGPoint(x:p.x+cos(hazard.angle)*side*82,y:p.y+sin(hazard.angle)*side*82)
            }
        }
        if distance(fighters[id].node.position,botLastPosition[id])<5 {botStuck[id]+=0.25}
        else {botStuck[id]=0;botLastPosition[id]=fighters[id].node.position}
        if botStuck[id]>1.0 && elapsed>=botEscapeUntil[id] {
            let p=fighters[id].node.position
            botEscapeTarget[id]=CGPoint(x:p.x+CGFloat(id%2==0 ? -95:95),y:p.y+CGFloat(id%2==0 ? 65:-65))
            botEscapeUntil[id]=elapsed+0.9;botStuck[id]=0
        }
        if elapsed<botEscapeUntil[id] {target=botEscapeTarget[id]}
        fighters[id].input = unit(from:fighters[id].node.position,to:target)
        if (game==23 || game==31) && elapsed>signal+Double([0.8,0.4,0.12][difficulty]) {fire(id)}
        if game==24 && elapsed>signal+0.3 && fighters[id].cooldown<=0 {
            let correct=memoryPattern[memoryProgress[id]]
            let accuracy=[0.55,0.76,0.92][difficulty]
            memoryTap(id,Double.random(in:0...1)<accuracy ? correct:Int.random(in:0..<4))
        }
        if game==28 && Double.random(in:0...1)<0.12 {fire(id)}
    }
    private func battleBotTarget(_ id:Int,defaultTarget:CGPoint)->CGPoint {
        let p=fighters[id].node.position
        guard let enemy=fighters.indices.filter({$0 != id && fighters[$0].alive}).min(by:{distance(fighters[$0].node.position,p)<distance(fighters[$1].node.position,p)}) else{return defaultTarget}
        let enemyPoint=fighters[enemy].node.position
        let distanceToEnemy=distance(p,enemyPoint)
        let lead=min(CGFloat(0.28),distanceToEnemy/900)
        let predicted=CGPoint(x:enemyPoint.x+fighters[enemy].velocity.dx*lead,y:enemyPoint.y+fighters[enemy].velocity.dy*lead)
        let error:CGFloat=[0.18,0.1,0.045][Store.shared.difficulty%3]
        botAim[id]=ArenaRules.projectileDirection(from:p,to:enemyPoint,velocity:fighters[enemy].velocity,lead:lead,error:CGFloat.random(in:-error...error))
        let angle=atan2(botAim[id].dy,botAim[id].dx)
        if game==10 {fighters[id].node.zRotation=angle}
        else {fighters[id].node.xScale=cos(angle)<0 ? -1:1}
        if elapsed>=botNextShot[id] && fighters[id].cooldown<=0 && distanceToEnemy<600 {
            fire(id)
            botNextShot[id]=elapsed+Double.random(in:ArenaRules.botShotInterval())
        }
        for shot in objects where shot.name?.hasPrefix("shot")==true {
            let owner=Int(shot.name?.dropFirst(4) ?? "") ?? id
            if owner==id {continue}
            let vx=shot.userData?["vx"] as? CGFloat ?? 0,vy=shot.userData?["vy"] as? CGFloat ?? 0
            let length=max(1,vx*vx+vy*vy)
            let dx=p.x-shot.position.x,dy=p.y-shot.position.y
            let time=(dx*vx+dy*vy)/length
            if time>0 && time<0.55 && hypot(dx-vx*time,dy-vy*time)<31 {
                let side:CGFloat=(-vy*dx+vx*dy)>=0 ? 1:-1
                let dodge=CGPoint(x:p.x-vy*side*0.3,y:p.y+vx*side*0.3)
                return CGPoint(x:max(-235,min(235,dodge.x)),y:max(-94,min(94,dodge.y)))
            }
        }
        return CGPoint(x:predicted.x-botAim[id].dx*65,y:predicted.y-botAim[id].dy*65)
    }
    private func mechanics(_ dt:Double){
        switch game {
        case 0,4,10,14,18,21: updateShots(dt)
        case 1,9,17,20: updateBall(dt)
        case 2,19,28: race(dt)
        case 3,6: break
        case 5: snakes(dt)
        case 7: hotPotato(dt)
        case 8: lasers(dt)
        case 11: fishing(dt)
        case 12: maze(dt)
        case 13: collect(dt,kind:"coin",interval:0.65)
        case 15: parkour(dt)
        case 16: fallingTiles(dt)
        case 22: territory(dt)
        case 23,31: phase = elapsed>=signal ? 0:1
        case 24: break
        case 25: collect(dt,kind:"chicken",interval:0.7)
        case 26: meteors(dt)
        case 27: chase(dt)
        case 29:
            hazard=max(35,hazard-dt*1.3)
            shrinkingBorder?.path=CGPath(roundedRect:CGRect(x:-hazard*2.2,y:-hazard,width:hazard*4.4,height:hazard*2),cornerWidth:8,cornerHeight:8,transform:nil)
            updateShots(dt)
        default: break
        }
    }
    private func updateShots(_ dt:Double){
        for object in objects where object.name?.hasPrefix("shot")==true {
            let owner = Int(object.name!.dropFirst(4)) ?? 0
            let vx = object.userData?["vx"] as? CGFloat ?? 0,vy = object.userData?["vy"] as? CGFloat ?? 0
            object.position.x+=vx*CGFloat(dt);object.position.y+=vy*CGFloat(dt)
            if !field.contains(object.position) || self.objects.contains(where:{$0.name=="wall" && distance($0.position,object.position)<25}) {object.removeFromParent();continue}
            for i in fighters.indices where i != owner && fighters[i].alive && distance(object.position,fighters[i].node.position)<22 {
                damage(i,1);fighters[owner].score+=1
                if owner<humans && game==21 {AchievementCenter.shared.increment("snowHits")}
                if owner<humans && game==10 {AchievementCenter.shared.increment("spaceHits")}
                object.removeFromParent();break
            }
        }
        objects.removeAll{$0.parent == nil}
    }
    private func updateBall(_ dt:Double){
        guard let ball = ball else{return}
        ball.position.x+=ballVelocity.dx*CGFloat(dt);ball.position.y+=ballVelocity.dy*CGFloat(dt)
        ballVelocity.dx *= 0.997;ballVelocity.dy *= 0.997
        if abs(ball.position.y)>110 {ballVelocity.dy *= -1;ball.position.y = max(-110,min(110,ball.position.y))}
        if abs(ball.position.x)>255 {
            if abs(ball.position.y)<42 {
                if game==1 {
                    let team=ball.position.x>0 ? 0:1
                    teamGoals[team]+=1
                    if fighters.indices.contains(0) && soccerTeam(0)==team {AchievementCenter.shared.increment("goals")}
                    for id in fighters.indices where soccerTeam(id)==team {fighters[id].score=teamGoals[team]}
                    let goalText=label("ГОЛ!",at:CGPoint(x:0,y:20),size:45,color:SKColor.players[team])
                    goalText.zPosition=16;goalText.run(.sequence([.scale(to:1.4,duration:0.3),.fadeOut(withDuration:0.7),.removeFromParent()]))
                } else {let scorer=ball.position.x>0 ? 0:min(1,participants-1);fighters[scorer].score+=1}
                ball.position = .zero;ballVelocity = CGVector(dx:CGFloat.random(in:-110...110),dy:CGFloat.random(in:-80...80))
            }
            else {ballVelocity.dx *= -1;ball.position.x = max(-250,min(250,ball.position.x))}
        }
        if let i=fighters.indices.filter({fighters[$0].alive && distance(ball.position,fighters[$0].node.position)<28}).min(by:{distance(ball.position,fighters[$0].node.position)<distance(ball.position,fighters[$1].node.position)}) {
            var direction=unit(from:fighters[i].node.position,to:ball.position)
            if game==1 {
                let attack:CGFloat=soccerTeam(i)==0 ? 1:-1
                direction.dx=direction.dx*0.35+attack*0.65
                ball.position.x=fighters[i].node.position.x+direction.dx*29
                ball.position.y=fighters[i].node.position.y+direction.dy*29
            }
            ballVelocity = CGVector(dx:direction.dx*235+fighters[i].velocity.dx*0.4,dy:direction.dy*235+fighters[i].velocity.dy*0.4)
        }
        if game==9 && ball.position.y>87 && abs(ball.position.x)<80 {fighters[(0..<participants).min(by:{distance(fighters[$0].node.position,ball.position)<distance(fighters[$1].node.position,ball.position)}) ?? 0].score+=1;ball.position = .zero}
        if game==20 && abs(ball.position.x)>230 && abs(ball.position.y)>42 {ballVelocity.dx *= -1}
    }
    private func race(_ dt:Double){
        for i in fighters.indices where fighters[i].alive {
            let p = fighters[i].node.position
            if p.x>235 && fighters[i].target.x<0 {fighters[i].score+=1;fighters[i].target.x = 1;fighters[i].node.position.x = -235}
            else if p.x < -210 {fighters[i].target.x = -1}
            if game==28 && spawn>1.8 {spawn = 0;spawnItem(at:CGPoint(x:CGFloat.random(in:-50...240),y:CGFloat.random(in:-98...98)),kind:"barrier",value:0)}
            for obstacle in objects where obstacle.name=="item0" && distance(obstacle.position,p)<27 {fighters[i].velocity.dx *= -0.55;fighters[i].score = max(0,fighters[i].score-1)}
        }
        if game==19 && spawn>2.4 {spawn = 0;spawnItem(kind:"rock",value:0)}
    }
    private func pushArena(_ dt:Double){
        for pass in 0..<6 {
        for i in fighters.indices where fighters[i].alive {
            for j in fighters.indices where j>i && fighters[j].alive {
                let a=fighters[i].node.position,b=fighters[j].node.position,d=distance(a,b)
                guard d<35 else{continue}
                let normal=d<0.001 ? CGVector(dx:1,dy:0):CGVector(dx:(b.x-a.x)/d,dy:(b.y-a.y)/d)
                let overlap=(35-d)*0.5
                fighters[i].node.position.x-=normal.dx*overlap;fighters[i].node.position.y-=normal.dy*overlap
                fighters[j].node.position.x+=normal.dx*overlap;fighters[j].node.position.y+=normal.dy*overlap
                let relative=(fighters[i].velocity.dx-fighters[j].velocity.dx)*normal.dx+(fighters[i].velocity.dy-fighters[j].velocity.dy)*normal.dy
                if pass==0 && relative>0 {
                    let impulse=min(80,relative*(game==6 ? 0.62:0.45))
                    fighters[i].velocity.dx-=normal.dx*impulse;fighters[i].velocity.dy-=normal.dy*impulse
                    fighters[j].velocity.dx+=normal.dx*impulse;fighters[j].velocity.dy+=normal.dy*impulse
                }
            }
        }
        }
    }
    private func snakes(_ dt:Double){
        for i in fighters.indices where fighters[i].alive {
            let head=fighters[i].node.position
            fighters[i].trail.insert(head,at:0)
            if fighters[i].trail.count>360 {fighters[i].trail.removeLast()}
            let trail=fighters[i].trail
            var cursor=1,travel:CGFloat=0
            for (part,body) in snakeBodies[i].enumerated() {
                let desired=CGFloat(part+1)*14
                while cursor<trail.count && travel+distance(trail[cursor-1],trail[cursor])<desired {
                    travel+=distance(trail[cursor-1],trail[cursor]);cursor+=1
                }
                if cursor<trail.count {
                    let a=trail[cursor-1],b=trail[cursor],amount=min(1,(desired-travel)/max(0.001,distance(a,b)))
                    body.position=CGPoint(x:a.x+(b.x-a.x)*amount,y:a.y+(b.y-a.y)*amount)
                }
            }
            if let apple=objects.first(where:{$0.name=="item1"}),distance(head,apple.position)<25 {
                fighters[i].score+=1;snakeLengths[i]+=1
                let body=SKShapeNode(circleOfRadius:10);body.fillColor=SKColor.players[original(i)]
                body.strokeColor = .white;body.lineWidth=1
                body.position=snakeBodies[i].last?.position ?? head;body.zPosition=3;addChild(body)
                snakeBodies[i].append(body)
                let sparkle=SKShapeNode(circleOfRadius:8);sparkle.position=apple.position
                sparkle.fillColor = .systemYellow;sparkle.strokeColor = .white;addChild(sparkle)
                sparkle.run(.sequence([.scale(to:2,duration:0.2),.fadeOut(withDuration:0.2),.removeFromParent()]))
                apple.removeFromParent();objects.removeAll{$0.parent == nil};spawnItem(kind:"apple")
            }
        }
        for i in fighters.indices where fighters[i].alive {
            let head=fighters[i].node.position
            if snakeBodies[i].dropFirst(3).contains(where:{distance($0.position,head)<16}) {eliminate(i);continue}
            for j in fighters.indices where j != i && fighters[j].alive {
                if distance(fighters[j].node.position,head)<19 || snakeBodies[j].contains(where:{distance($0.position,head)<16}) {
                    eliminate(i);break
                }
            }
        }
    }
    private func hotPotato(_ dt:Double){
        if elapsed>=bonusSpawnAt && speedBonus == nil {
            let bonus=SKNode()
            let plate=SKShapeNode(circleOfRadius:16);plate.fillColor = .systemYellow;plate.strokeColor = .white;plate.lineWidth=2;bonus.addChild(plate)
            let boltPath=CGMutablePath();boltPath.move(to:CGPoint(x:2,y:13));boltPath.addLine(to:CGPoint(x:-7,y:1))
            boltPath.addLine(to:CGPoint(x:-1,y:1));boltPath.addLine(to:CGPoint(x:-5,y:-13))
            boltPath.addLine(to:CGPoint(x:9,y:2));boltPath.addLine(to:CGPoint(x:3,y:2))
            boltPath.closeSubpath()
            let bolt=SKShapeNode(path:boltPath);bolt.fillColor = .systemOrange;bolt.strokeColor = .white;bolt.lineWidth=1;bonus.addChild(bolt)
            bonus.position=CGPoint(x:CGFloat.random(in:field.minX+35...field.maxX-35),y:CGFloat.random(in:field.minY+35...field.maxY-35))
            bonus.zPosition=6;addChild(bonus);speedBonus=bonus
            bonus.run(.repeatForever(.sequence([.scale(to:1.13,duration:0.4),.scale(to:0.9,duration:0.4)])))
        }
        if let bonus=speedBonus,let id=fighters.indices.first(where:{fighters[$0].alive && distance(fighters[$0].node.position,bonus.position)<29}) {
            fighters[id].boostUntil=elapsed+2
            bonus.removeFromParent();speedBonus=nil;bonusSpawnAt=elapsed+Double.random(in:3...6)
            let glow=SKShapeNode(circleOfRadius:22);glow.fillColor = .systemYellow.withAlphaComponent(0.5);glow.strokeColor = .clear
            fighters[id].node.addChild(glow);glow.run(.sequence([.fadeOut(withDuration:0.45),.removeFromParent()]))
        }
        potatoLock=max(0,potatoLock-dt);hazard-=dt
        if potatoLock<=0,let other=fighters.indices.first(where:{$0 != holder && fighters[$0].alive && distance(fighters[$0].node.position,fighters[holder].node.position)<36}) {
            holder=other;potatoLock=0.6;showDynamite()
        }
        if hazard<=0 {
            let burst=SKShapeNode(circleOfRadius:26);burst.fillColor = .orange;burst.strokeColor = .yellow
            burst.position=fighters[holder].node.position;burst.zPosition=12;addChild(burst)
            burst.run(.sequence([.scale(to:2.3,duration:0.2),.fadeOut(withDuration:0.2),.removeFromParent()]))
            for index in 0..<18 {
                let angle=CGFloat(index)*(.pi/9),radius=CGFloat(35+index%4*11)
                let particle=SKShapeNode(circleOfRadius:CGFloat(3+index%3))
                particle.fillColor=index%3==0 ? .darkGray:index%2==0 ? .systemOrange:.systemYellow
                particle.strokeColor = .clear;particle.position=fighters[holder].node.position
                particle.zPosition=13;addChild(particle)
                particle.run(.sequence([.group([.moveBy(x:cos(angle)*radius,y:sin(angle)*radius,duration:0.65),.fadeOut(withDuration:0.8)]),.removeFromParent()]))
            }
            potatoNode?.removeFromParent();potatoNode=nil
            eliminate(holder)
            potatoWinnerPending=fighters.filter{$0.alive}.count<=1
            potatoPauseRemaining=ArenaRules.victoryDelay
            if potatoWinnerPending {
                let remaining=fighters.indices.filter{fighters[$0].alive}
                showVictory(at:remaining.map{fighters[$0].node.position},draw:remaining.isEmpty)
            }
        }
    }
    private func showDynamite(){
        potatoNode?.removeFromParent()
        let stick=SKShapeNode(rectOf:CGSize(width:19,height:30),cornerRadius:4)
        stick.fillColor = .systemRed;stick.strokeColor = .white;stick.lineWidth=2
        stick.position=CGPoint(x:16,y:1);stick.zPosition=8
        let fuse=SKShapeNode(rectOf:CGSize(width:3,height:11));fuse.fillColor = .brown;fuse.strokeColor = .clear;fuse.position.y=20;stick.addChild(fuse)
        let spark=SKShapeNode(circleOfRadius:4);spark.fillColor = .yellow;spark.strokeColor = .orange;spark.position=CGPoint(x:0,y:27);stick.addChild(spark)
        spark.run(.repeatForever(.sequence([.scale(to:0.4,duration:0.12),.scale(to:1.3,duration:0.12)])))
        fighters[holder].node.addChild(stick);potatoNode=stick
    }
    private func lasers(_ dt:Double){
        let inset=min(CGFloat(75),CGFloat(elapsed)*1.2)
        let safe=field.insetBy(dx:inset,dy:inset*0.36)
        if let border=laserBorder {border.path=CGPath(roundedRect:CGRect(x:-safe.width/2,y:-safe.height/2,width:safe.width,height:safe.height),cornerWidth:5,cornerHeight:5,transform:nil)}
        for id in fighters.indices where fighters[id].alive && !safe.insetBy(dx:8,dy:8).contains(fighters[id].node.position) {eliminate(id)}
        if elapsed>=nextLaserWave {
            laserWave+=1
            let count=min(4,laserWave),speed=CGFloat(1+0.25*Double(count-1))+CGFloat(elapsed/70)
            if smokeMetrics {
                UserDefaults.standard.set(count,forKey:"smokeLaserCount")
                UserDefaults.standard.synchronize()
            }
            nextLaserWave=elapsed+max(1.8,3.5-Double(count-1)*0.34-elapsed*0.008)
            for index in 0..<count {
                let angle:CGFloat=index%2==0 ? 0:.pi/2
                let sign:CGFloat=(index+(Int(elapsed)/5))%2==0 ? 1:-1
                let offset=sign*CGFloat(68+(index/2)*24)
                let drift=CGFloat.random(in:42...75)*speed*sign
                let beam=SKShapeNode(rectOf:CGSize(width:710,height:10),cornerRadius:3)
                beam.fillColor = .systemRed;beam.strokeColor = .yellow;beam.lineWidth=2
                beam.alpha=0.23;beam.zRotation=angle + .pi/2;beam.zPosition=3
                addChild(beam)
                laserBeams.append(LaserHazard(angle:angle,offset:offset,drift:drift,born:elapsed,node:beam))
            }
        }
        for beam in laserBeams {
            let age=elapsed-beam.born
            if age>=1.75 {beam.node.removeFromParent();continue}
            let position=beam.offset+beam.drift*CGFloat(age)
            beam.node.position=CGPoint(x:cos(beam.angle)*position,y:sin(beam.angle)*position)
            beam.node.alpha=age>=1 ? 1:0.23
            beam.node.lineWidth=age>=1 ? 4:1
            if age>=1 {
                for id in fighters.indices where fighters[id].alive {
                    let p=fighters[id].node.position
                    if ArenaRules.laserHit(p,angle:beam.angle,offset:position) {
                        let flash=SKShapeNode(circleOfRadius:18);flash.position=p;flash.zPosition=15
                        flash.fillColor = .systemRed;flash.strokeColor = .yellow;addChild(flash)
                        flash.run(.sequence([.scale(to:1.8,duration:0.15),.fadeOut(withDuration:0.18),.removeFromParent()]))
                        eliminate(id)
                    }
                }
            }
        }
        laserBeams.removeAll{$0.node.parent == nil}
    }
    private func laserDistance(_ beam:LaserHazard,at point:CGPoint)->CGFloat {
        let age=max(1,min(1.7,elapsed-beam.born))
        let predicted=beam.offset+beam.drift*CGFloat(age)
        return abs(point.x*cos(beam.angle)+point.y*sin(beam.angle)-predicted)
    }
    private func fishing(_ dt:Double){if spawn>1 {spawn = 0;spawnItem(kind:"fish",value:Int.random(in:1...3))};for item in objects where item.name?.hasPrefix("item")==true {item.position.x+=CGFloat(sin(elapsed))*CGFloat(dt)*30};pickups()}
    private func maze(_ dt:Double){
        let goal=mazePoint(mazeColumns*mazeRows-1)
        let visible=fighters.filter{$0.alive}.map{$0.node.position}
        let blend=min(1,CGFloat(dt)*7)
        for wall in mazeWallNodes {
            let nearest=visible.map{distance($0,wall.position)}.min() ?? 1000
            let desired=max(0,min(1,(105-nearest)/55))
            wall.alpha+=(desired-wall.alpha)*blend
        }
        if let exit=mazeExit {
            let nearest=visible.map{distance($0,goal)}.min() ?? 1000
            let desired=max(0,min(1,(80-nearest)/45))
            exit.alpha+=(desired-exit.alpha)*blend
        }
        for i in fighters.indices where fighters[i].alive {
            let p=fighters[i].node.position
            if distance(p,goal)<18 {fighters[i].score=10000;endGame();return}
        }
    }
    private func collect(_ dt:Double,kind:String,interval:Double){if spawn>interval {spawn = 0;spawnItem(kind:kind)};pickups()}
    private func pickups(){for item in objects where item.name?.hasPrefix("item")==true {for i in fighters.indices where fighters[i].alive && distance(item.position,fighters[i].node.position)<26 {let points=Int(String(item.name?.dropFirst(4) ?? "1")) ?? 1;fighters[i].score+=points;if game==13 {if i<humans {AchievementCenter.shared.increment("coins",by:points)};let plus=label("+\(points)",at:item.position,size:19,color:.systemYellow);plus.run(.sequence([.moveBy(x:0,y:27,duration:0.4),.fadeOut(withDuration:0.2),.removeFromParent()]))};item.removeFromParent();break}};objects.removeAll{$0.parent == nil}}
    private func parkour(_ dt:Double){for i in fighters.indices where fighters[i].alive {if fighters[i].node.position.x>235 {fighters[i].score+=3;fighters[i].node.position.x = -235};if abs(fighters[i].node.position.x.truncatingRemainder(dividingBy:95))<8 && abs(fighters[i].node.position.y)<25 {fighters[i].velocity.dx *= -0.5}}}
    private func tilePoint(_ key:Int)->CGPoint {CGPoint(x:CGFloat(key/5)*46-253,y:CGFloat(key%5)*46-92)}
    private func fallingTiles(_ dt:Double){
        if spawn>1.35 {
            spawn=0
            let candidates=(0..<60).filter{!fallenTiles.contains($0) && fallingWarnings[$0]==nil}
            if let key=candidates.randomElement() {
                fallingWarnings[key]=elapsed+1.35
                if let tile=childNode(withName:"tile\(key)") as? SKShapeNode {
                    tile.run(.customAction(withDuration:1.3){node,time in
                        let fraction=min(1,max(0,time/1.3))
                        (node as? SKShapeNode)?.fillColor=SKColor(red:0.2*(1-fraction)+0.04,green:0.55*(1-fraction)+0.02,blue:0.60*(1-fraction)+0.04,alpha:1)
                    })
                }
            }
        }
        for (key,deadline) in Array(fallingWarnings) where elapsed>=deadline {
            fallenTiles.insert(key);fallingWarnings.removeValue(forKey:key)
            if let tile=childNode(withName:"tile\(key)") {
                tile.run(.sequence([.group([.scale(to:0.05,duration:0.45),.moveBy(x:0,y:-42,duration:0.45),.fadeOut(withDuration:0.45)]),.removeFromParent()]))
            }
        }
        for i in fighters.indices where fighters[i].alive {
            let p=fighters[i].node.position
            let x=Int(round((p.x+253)/46)),y=Int(round((p.y+92)/46))
            if x<0 || x>=12 || y<0 || y>=5 || fallenTiles.contains(x*5+y) {eliminate(i)}
        }
    }
    private func territory(_ dt:Double){for i in fighters.indices where fighters[i].alive {let p = fighters[i].node.position;let key = Int((p.x+270)/45)*10+Int((p.y+125)/42);if tiles[key] != i {tiles[key] = i;fighters[i].score+=1;let paint = SKShapeNode(rectOf:CGSize(width:42,height:39));paint.fillColor = SKColor.players[i].withAlphaComponent(0.4);paint.strokeColor = .clear;paint.position = CGPoint(x:CGFloat(key/10)*45-248,y:CGFloat(key%10)*42-104);paint.zPosition = -1;addChild(paint)}}}
    private func meteors(_ dt:Double){
        if spawn>max(0.18,0.58-elapsed*0.006) {
            spawn=0
            let x=CGFloat.random(in:field.minX+25...field.maxX-25)
            let warning=SKShapeNode(circleOfRadius:18);warning.position=CGPoint(x:x,y:field.minY+22)
            warning.fillColor = .systemRed.withAlphaComponent(0.28);warning.strokeColor = .systemYellow;addChild(warning)
            warning.run(.sequence([.fadeOut(withDuration:0.75),.removeFromParent()]))
            spawnItem(at:CGPoint(x:x,y:field.maxY-8),kind:"meteor",value:0)
        }
        for item in objects where item.name=="item0" {
            item.position.y-=CGFloat(dt)*(210+CGFloat(min(elapsed*4,130)))
            if item.position.y<field.minY {item.removeFromParent()}
            for i in fighters.indices where fighters[i].alive && distance(item.position,fighters[i].node.position)<23 {
                let flash=SKShapeNode(circleOfRadius:20);flash.position=item.position;flash.fillColor = .systemOrange;flash.strokeColor = .yellow;addChild(flash)
                flash.run(.sequence([.scale(to:2,duration:0.18),.fadeOut(withDuration:0.2),.removeFromParent()]))
                eliminate(i);item.removeFromParent()
            }
        }
        objects.removeAll{$0.parent == nil}
    }
    private func chase(_ dt:Double){
        guard participants>1 && fighters[0].alive else{return}
        for id in 1..<participants where fighters[id].alive && distance(fighters[0].node.position,fighters[id].node.position)<32 {
            caughtAt[id]=elapsed;eliminate(id)
        }
        if fighters.dropFirst().allSatisfy({!$0.alive}) {endGame()}
    }
    private func eliminate(_ id:Int){
        guard fighters[id].alive else{return}
        fighters[id].alive=false;fighters[id].health=0;fighters[id].velocity = .zero;fighters[id].input = .zero
        placements.insert(id,at:0)
        if [5,7,8,16,26,27].contains(game) {
            fighters[id].node.run(.sequence([.group([.scale(to:0.3,duration:0.28),.fadeOut(withDuration:0.28)]),.removeFromParent()]))
            if id<humans,let stick=childNode(withName:"stick\(id)") {
                let cross=label("✕",at:stick.position,size:64,color:.systemRed,name:"eliminated\(id)")
                cross.zPosition=13;stick.removeFromParent()
            }
        } else {fighters[id].node.run(.fadeAlpha(to:0.25,duration:0.25))}
        if game==5 {for segment in snakeBodies[id]{segment.run(.fadeAlpha(to:0.25,duration:0.35))}}
    }
    private func damage(_ id:Int,_ amount:Int){guard fighters[id].alive && fighters[id].cooldown <= 0 else{return};fighters[id].health-=amount;fighters[id].cooldown = 0.7;fighters[id].node.run(.sequence([.fadeAlpha(to:0.3,duration:0.1),.fadeAlpha(to:1,duration:0.1)]));if fighters[id].health<=0 {eliminate(id);for j in fighters.indices where j != id && fighters[j].alive {fighters[j].score+=1}}}
    private func endGame(skipVictoryDelay:Bool=false){guard !finished else{return};finished = true
        if game==12 {
            for id in fighters.indices where fighters[id].score<10000 {
                let p=fighters[id].node.position
                let x=max(0,min(mazeColumns-1,Int(round((p.x+348)/58))))
                let y=max(0,min(mazeRows-1,Int(round((p.y+116)/58))))
                fighters[id].score=max(0,mazeColumns*mazeRows-mazeDistances[mazeCell(x,y)])
            }
        }
        let draw=game==27 ? false : game==1 ? teamGoals[0]==teamGoals[1] :
            fighters.allSatisfy{!$0.alive} || ArenaRules.scorelessDraw(fighters.map{$0.score},living:fighters.filter{$0.alive}.count,timedOut:clock<=0)
        let order = fighters.indices.sorted{
        if game==27 {
            let left=fighters.dropFirst().contains{$0.alive}
            let priority: (Int)->Int = { id in id==0 ? (left ? 1:0) : (self.fighters[id].alive ? 0:2) }
            if priority($0) != priority($1) {return priority($0)<priority($1)}
            return caughtAt[$0]>caughtAt[$1]
        }
        if game==1 && teamGoals[0] != teamGoals[1] {
            let winner=teamGoals[0]>teamGoals[1] ? 0:1
            if soccerTeam($0) != soccerTeam($1) {return soccerTeam($0)==winner}
        }
        if fighters[$0].alive != fighters[$1].alive {return fighters[$0].alive}
        if !fighters[$0].alive && !fighters[$1].alive, let a=placements.firstIndex(of:$0),let b=placements.firstIndex(of:$1){return a<b}
        return fighters[$0].score == fighters[$1].score ? fighters[$0].health>fighters[$1].health : fighters[$0].score>fighters[$1].score
    }
        let winning=game==27 ? (fighters.dropFirst().contains{$0.alive} ? Array((1..<participants).filter{fighters[$0].alive}):[0]) : game==1 ? fighters.indices.filter{soccerTeam($0)==soccerTeam(order[0])}:[order[0]]
        if skipVictoryDelay {showEndResult(order:order,draw:draw,winning:winning)}
        else {
            presentVictory(at:draw ? []:winning.map{fighters[$0].node.position},draw:draw){[weak self] in
                self?.showEndResult(order:order,draw:draw,winning:winning)
            }
        }
    }
    private func showEndResult(order:[Int],draw:Bool,winning:[Int]){
        AchievementCenter.shared.recordMatch(game:game,winners:draw ? []:winning.map{original($0)},humans:humans,bots:bots,draw:draw)
        if draw {Store.shared.recordDraw()}
        else if game==1 {Store.shared.recordTeam(winning.map{original($0)})}
        else if game==27 {Store.shared.recordTeam(winning.map{original($0)})}
        else {Store.shared.record(original(order[0]))}
        if let tournament = tournament {
            if game==1 {tournament.awardTeams(winning,order:order,draw:draw)}
            else if game==27 {
                let survivors=winning.count
                let ranks=order.enumerated().map{index,id in winning.contains(id) ? 0 : index}
                tournament.award(order,draw:false,tieRanks:survivors>1 ? ranks:nil)
            }
            else {tournament.award(order,draw:draw)}
            if tournament.round>=tournament.games.count {Store.shared.completeTournament()}
            controller?.show(TournamentResultScene(size:size,controller:controller!,tournament:tournament,order:tournament.lastOrder))
            return
        }
        let shade = SKShapeNode(rectOf:CGSize(width:620,height:315),cornerRadius:26);shade.fillColor = .black.withAlphaComponent(0.96);shade.strokeColor = .systemYellow;shade.zPosition = 30;addChild(shade)
        let headline=draw ? "НИЧЬЯ":game==27 && winning.count>1 ? "ПОБЕДИЛИ БАНДИТЫ" : game==1 ? "ПОБЕДИЛИ \(soccerTeam(order[0])==0 ? "КРАСНЫЙ И ЖЁЛТЫЙ":"СИНИЙ И ЗЕЛЁНЫЙ")":"ПОБЕДИЛ \(["КРАСНЫЙ","СИНИЙ","ЗЕЛЁНЫЙ","ЖЁЛТЫЙ"][original(order[0])])"
        let title = label(headline,at:CGPoint(x:0,y:116),size:25,color:SKColor.players[original(order[0])]);title.zPosition = 31
        for (rank,id) in order.enumerated(){
            let detail=game==27 ? (id==0 ? "ПОЛИЦЕЙСКИЙ":fighters[id].alive ? "ВЫЖИЛ":String(format:"пойман на %.1f с",caughtAt[id])):"\(fighters[id].score)"
            let line=label("\(rank+1). \(["Красный","Синий","Зелёный","Жёлтый"][id]) — \(detail)",at:CGPoint(x:0,y:75-CGFloat(rank)*26),size:16);line.zPosition = 31
        }
        postMatchButtons(y:-117)
    }
    private func distance(_ a:CGPoint,_ b:CGPoint)->CGFloat {hypot(a.x-b.x,a.y-b.y)}
    private func unit(from a:CGPoint,to b:CGPoint)->CGVector {let x = b.x-a.x,y = b.y-a.y,m = max(1,hypot(x,y));return CGVector(dx:x/m,dy:y/m)}
}

