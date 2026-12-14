import UIKit
import SpriteKit

enum FavoriteGames {
    private static let key="arena.favoriteGames.v1"
    static var ids:[Int] {UserDefaults.standard.array(forKey:key) as? [Int] ?? []}
    static func contains(_ id:Int)->Bool {MiniGame.availableIDs.contains(id) && ids.contains(id)}
    static func toggle(_ id:Int){
        guard MiniGame.availableIDs.contains(id) else{return}
        var current=ids.filter{MiniGame.availableIDs.contains($0)}
        if let index=current.firstIndex(of:id){current.remove(at:index)}else{current.append(id)}
        UserDefaults.standard.set(current,forKey:key)
    }
}

enum GameRoulette {
    static func actions(for chosen:Int,display:@escaping(Int)->Void)->[SKAction] {
        (0..<12).flatMap { step -> [SKAction] in
            let candidate=step==11 ? chosen:(MiniGame.availableIDs.randomElement() ?? chosen)
            return [.run{display(candidate)},.wait(forDuration:0.045+Double(step)*0.025)]
        }
    }
}

extension SKColor {
    static let arenaBackground = SKColor(red:0.075,green:0.09,blue:0.19,alpha:1)
    static var players: [SKColor] {(0..<4).map{Store.shared.bodyColor($0)}}
}

class ArenaScene: SKScene {
    weak var controller: GameController?
    var buttons: [String: () -> Void] = [:]
    init(size: CGSize, controller: GameController) { self.controller = controller; super.init(size:size); anchorPoint = CGPoint(x:0.5,y:0.5) }
    required init?(coder: NSCoder) { fatalError() }
    func label(_ text: String, at point: CGPoint, size: CGFloat = 20, color: SKColor = .white, name: String? = nil) -> SKLabelNode {
        let node = SKLabelNode(fontNamed:"AvenirNext-Bold")
        node.text = text; node.fontSize = size * [1,1.1,0.9][Store.shared.option("textSize")%3]; node.fontColor = color; node.verticalAlignmentMode = .center; node.position = point; node.name = name; addChild(node); return node
    }
    func button(_ text: String, at point: CGPoint, width: CGFloat = 140, color: SKColor = .systemIndigo, action: @escaping () -> Void) {
        let key = UUID().uuidString
        let node = SKShapeNode(rectOf: CGSize(width:width,height:42),cornerRadius:14)
        node.fillColor = color; node.strokeColor = Store.shared.option("buttonStyle")==2 ? .cyan:.white.withAlphaComponent(0.2); node.lineWidth = Store.shared.option("buttonStyle")==1 ? 0:2; node.position = point; node.name = key
        node.alpha=1-CGFloat(Store.shared.option("buttonOpacity")%4)*0.1
        node.setScale(1 + CGFloat(Store.shared.interfaceScale % 3) * 0.08)
        addChild(node)
        let caption = SKLabelNode(fontNamed:"AvenirNext-DemiBold")
        caption.text = text; caption.fontSize = 15; caption.verticalAlignmentMode = .center; caption.name = key
        node.addChild(caption); buttons[key] = action
    }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            var node:SKNode?=atPoint(touch.location(in:self))
            while let current=node {
                if let name=current.name,let action=buttons[name]{action();break}
                node=current.parent
            }
        }
    }
    func background() {
        let store=Store.shared
        backgroundColor = store.theme==3 ? .black:store.theme==0 ? SKColor(red:0.15,green:0.19,blue:0.33,alpha:1):store.theme==2 ? .systemTeal:store.theme==4 ? SKColor(hue:CGFloat(store.option("primaryHue")%12)/12,saturation:0.65,brightness:0.35,alpha:1):.arenaBackground
        if store.option("background")==1 {
            for i in 0..<12 {
                let stripe=SKShapeNode(rectOf:CGSize(width:850,height:34))
                stripe.position.y=CGFloat(i*34-198);stripe.fillColor=SKColor(hue:CGFloat((i+store.option("secondaryHue"))%12)/12,saturation:0.5,brightness:0.35,alpha:0.32)
                stripe.strokeColor = .clear;stripe.zPosition = -100;addChild(stripe)
            }
        }
        if store.option("particles")==1 {return}
        for i in 0..<14 {
            let star = SKShapeNode(circleOfRadius: CGFloat((i%3)+1))
            star.fillColor = .white.withAlphaComponent(0.25); star.strokeColor = .clear
            star.position = CGPoint(x:CGFloat((i*97)%790)-395,y:CGFloat((i*59)%310)-155)
            addChild(star)
            if store.option("backgroundMotion")==0 {star.run(.repeatForever(.sequence([.fadeAlpha(to:0.1,duration:1.2),.fadeAlpha(to:0.8,duration:1.2)])))}
        }
    }
    func showVictory(at positions:[CGPoint],draw:Bool){
        let points=draw ? [CGPoint(x:0,y:0)]:positions
        for point in points {
            let title=label(draw ? "НИЧЬЯ":"WINNER!",at:CGPoint(x:point.x,y:min(130,point.y+43)),size:27,color:.systemYellow)
            title.zPosition=50;title.setScale(0.2)
            title.run(.sequence([.group([.scale(to:1.3,duration:0.35),.fadeIn(withDuration:0.35)]),.scale(to:1,duration:0.2)]))
            for i in 0..<8 {
                let spark=SKShapeNode(circleOfRadius:3);spark.fillColor=SKColor.players[i%4];spark.strokeColor = .clear
                spark.position=point;spark.zPosition=49;addChild(spark)
                let angle=CGFloat(i)*(.pi/4)
                spark.run(.sequence([.group([.moveBy(x:cos(angle)*62,y:sin(angle)*40,duration:0.7),.fadeOut(withDuration:0.7)]),.removeFromParent()]))
            }
        }
    }
    func presentVictory(at positions:[CGPoint],draw:Bool,completion:@escaping()->Void){
        showVictory(at:positions,draw:draw)
        run(.sequence([.wait(forDuration:ArenaRules.victoryDelay),.run(completion)]))
    }
    func beginCountdown(_ completion:@escaping()->Void){
        let count=label("3",at:CGPoint(x:0,y:0),size:83,color:.systemYellow,name:"matchCountdown")
        count.zPosition=80
        count.setScale(0.7)
        let change:(String)->SKAction={ value in .run {
            count.text=value;count.setScale(0.7);count.alpha=1
            count.run(.group([.scale(to:1.3,duration:0.75),.fadeAlpha(to:0.25,duration:0.95)]))
        }}
        count.run(.group([.scale(to:1.3,duration:0.75),.fadeAlpha(to:0.25,duration:0.95)]))
        run(.sequence([.wait(forDuration:1),change("2"),.wait(forDuration:1),change("1"),.wait(forDuration:1),.run {
            count.removeAllActions();count.text="START!";count.alpha=1;count.setScale(1)
            completion()
        },.wait(forDuration:0.55),.run {count.removeFromParent()}]))
    }
    func postMatchButtons(y:CGFloat){
        guard let controller=controller else{return}
        func resultButton(_ title:String,_ x:CGFloat,_ width:CGFloat,_ color:SKColor,_ action:@escaping()->Void){
            button(title,at:CGPoint(x:x,y:y),width:width,color:color,action:action)
            children.last?.zPosition=31
        }
        if controller.randomSession {
            resultButton("ИГРАТЬ СНОВА",-205,170,.systemGreen){[weak controller] in controller?.replay()}
            resultButton("ДРУГАЯ СЛУЧАЙНАЯ ИГРА",0,215,.systemOrange){[weak controller] in
                guard let controller=controller else{return}
                controller.show(RandomGameScene(size:CGSize(width:852,height:393),controller:controller,humans:controller.activeHumans,bots:controller.activeBots))
            }
            resultButton("МЕНЮ",195,125,.systemIndigo){[weak controller] in controller?.openMenu()}
        } else {
            resultButton("ИГРАТЬ СНОВА",-105,175,.systemGreen){[weak controller] in controller?.replay()}
            resultButton("МЕНЮ",115,140,.systemIndigo){[weak controller] in controller?.openMenu()}
        }
    }
}

final class MenuScene: ArenaScene {
    override func didMove(to view: SKView) {
        background()
        label("✦ PARTY ARENA 2.9 ✦",at:CGPoint(x:0,y:140),size:36,color:.systemYellow)
        label("ИГРАЙТЕ ВМЕСТЕ",at:CGPoint(x:0,y:110),size:11,color:.lightGray)
        for n in 1...4 {
            button("\(n) \(n == 1 ? "ИГРОК" : "ИГРОКА")",at:CGPoint(x:CGFloat(n-1)*163-244,y:44),color:SKColor.players[n-1]) { [weak self] in self?.controller?.show(LibraryScene(size:self!.size,controller:self!.controller!,players:n)) }
        }
        button("ТУРНИР",at:CGPoint(x:-160,y:-21),color:.systemPurple) { [weak self] in self?.controller?.show(TournamentScene(size:self!.size,controller:self!.controller!)) }
        button("🎲 СЛУЧАЙНАЯ ИГРА",at:CGPoint(x:0,y:-21),width:170,color:.systemOrange) { [weak self] in self?.controller?.show(RandomGameScene(size:self!.size,controller:self!.controller!)) }
        button("35 МИНИ-ИГР",at:CGPoint(x:160,y:-21),color:.systemPink) { [weak self] in self?.controller?.show(LibraryScene(size:self!.size,controller:self!.controller!,players:2)) }
        button("ДОСТИЖЕНИЯ",at:CGPoint(x:0,y:-77),width:180,color:.systemPurple){[weak self] in self?.controller?.show(AchievementsScene(size:self!.size,controller:self!.controller!))}
        button("ПЕРСОНАЖИ",at:CGPoint(x:200,y:-77),width:180,color:.systemTeal){[weak self] in self?.controller?.show(CharacterScene(size:self!.size,controller:self!.controller!))}
        button("⚙",at:CGPoint(x:330,y:153),width:48,color:.darkGray) { [weak self] in self?.controller?.show(SettingsScene(size:self!.size,controller:self!.controller!)) }
        button("◷",at:CGPoint(x:274,y:153),width:48,color:.darkGray) { [weak self] in self?.controller?.show(StatisticsScene(size:self!.size,controller:self!.controller!)) }
        button("?",at:CGPoint(x:218,y:153),width:48,color:.darkGray) { [weak self] in self?.controller?.show(RulesScene(size:self!.size,controller:self!.controller!)) }
        if let saved=Tournament.restore() {
            button("ПРОДОЛЖИТЬ ТУРНИР \(saved.round)/\(saved.games.count)",at:CGPoint(x:0,y:-142),width:290,color:.systemGreen){[weak self] in
                guard let self=self else{return}
                if saved.round>=saved.games.count {
                    self.controller?.show(TournamentResultScene(size:self.size,controller:self.controller!,tournament:saved,order:saved.lastOrder))
                } else {self.controller?.startGame(saved.games[saved.round],humans:saved.humans,bots:saved.bots,tournament:saved)}
            }
        }
        label("Один телефон • До четырёх игроков • Без интернета",at:CGPoint(x:0,y:-118),size:15,color:.systemTeal)
    }
}

final class LibraryScene: ArenaScene {
    let playersCount: Int
    var page = 0
    var bots = 0
    let random: Bool
    private var favoritesOnly=false
    private var visible:[Int] {favoritesOnly ? MiniGame.availableIDs.filter{FavoriteGames.contains($0)}:MiniGame.availableIDs}
    init(size: CGSize, controller: GameController, players: Int, random: Bool = false) { playersCount = players; self.random = random; bots = players == 1 ? 1 : 0; super.init(size:size,controller:controller) }
    required init?(coder:NSCoder) { fatalError() }
    override func didMove(to view:SKView) { if random { start(MiniGame.availableIDs.randomElement()!); return }; draw() }
    func draw() {
        removeAllChildren(); buttons.removeAll(); background()
        label(favoritesOnly ? "ИЗБРАННОЕ":"ВЫБЕРИ ИГРУ",at:CGPoint(x:0,y:160),size:26,color:.systemYellow)
        button("←",at:CGPoint(x:-340,y:155),width:45) { [weak self] in self?.controller?.openMenu() }
        button(favoritesOnly ? "ВСЕ":"★ ИЗБРАННОЕ",at:CGPoint(x:160,y:155),width:125,color:.systemOrange){[weak self] in self?.favoritesOnly.toggle();self?.page=0;self?.draw()}
        button("БОТЫ: \(bots)",at:CGPoint(x:320,y:155),width:120,color:.systemTeal) { [weak self] in guard let self = self else{return}; self.bots = (self.bots+1)%(5-self.playersCount); self.draw() }
        for i in 0..<10 where page*10+i < visible.count {
            let index = visible[page*10+i]
            let game = MiniGame.all[index]
            let x = CGFloat(i%5)*155-310, y = CGFloat(1-i/5)*110-57
            let tile=ArenaArt.cover(index,size:CGSize(width:145,height:92))
            tile.position=CGPoint(x:x,y:y);tile.name="game\(index)";addChild(tile)
            let title=label(game.title,at:CGPoint(x:x,y:y-32),size:11)
            title.zPosition=3;title.name="game\(index)"
            buttons["game\(index)"] = { [weak self] in self?.start(index) }
            button(FavoriteGames.contains(index) ? "★":"☆",at:CGPoint(x:x+54,y:y+29),width:32,color:.systemOrange){[weak self] in FavoriteGames.toggle(index);self?.draw()}
        }
        if visible.isEmpty {label("Пока нет избранных игр",at:.zero,size:19)}
        let pages = max(1,(visible.count+9)/10)
        label("\(page+1) / \(pages)",at:CGPoint(x:0,y:-160),size:15)
        button("◀",at:CGPoint(x:-80,y:-160),width:55) { [weak self] in guard let self = self else{return}; self.page = (self.page+pages-1)%pages; self.draw() }
        button("▶",at:CGPoint(x:80,y:-160),width:55) { [weak self] in guard let self = self else{return}; self.page = (self.page+1)%pages; self.draw() }
    }
    func start(_ index:Int) { controller?.startGame(index,humans:playersCount,bots:bots) }
}

final class RandomGameScene: ArenaScene {
    var humans=1,bots=1
    convenience init(size:CGSize,controller:GameController,humans:Int,bots:Int){self.init(size:size,controller:controller);self.humans=humans;self.bots=bots}
    private var choosing=false
    override func didMove(to view:SKView){draw()}
    func draw(){
        removeAllChildren();buttons.removeAll();background()
        label("СЛУЧАЙНАЯ ИГРА",at:CGPoint(x:0,y:135),size:30,color:.systemYellow)
        button("←",at:CGPoint(x:-350,y:147),width:50){[weak self] in self?.controller?.showMainMenu()}
        button("ЛЮДИ: \(humans)",at:CGPoint(x:-125,y:30),width:180){[weak self] in
            guard let self=self else{return};self.humans=self.humans%4+1
            self.bots=max(0,min(self.bots,4-self.humans));if self.humans+self.bots<2 {self.bots=1};self.draw()
        }
        button("БОТЫ: \(bots)",at:CGPoint(x:125,y:30),width:180){[weak self] in
            guard let self=self else{return};self.bots=(self.bots+1)%(5-self.humans)
            if self.humans+self.bots<2 {self.bots=1};self.draw()
        }
        label("Всего: \(humans+bots) • персонажи и аксессуары сохраняются",at:CGPoint(x:0,y:-32),size:16)
        button("ВЫБРАТЬ ИГРУ",at:CGPoint(x:0,y:-115),width:235,color:.systemOrange){[weak self] in self?.spin()}
    }
    func spin(){
        guard !choosing else{return};choosing=true
        removeAllChildren();buttons.removeAll();background()
        label("СЛУЧАЙНЫЙ ВЫБОР",at:CGPoint(x:0,y:145),size:26,color:.systemYellow)
        let chosen=MiniGame.availableIDs.randomElement()!
        let holder=SKNode();addChild(holder)
        let caption=label("",at:CGPoint(x:0,y:-100),size:23,color:.systemYellow)
        var actions=GameRoulette.actions(for:chosen){id in
            holder.removeAllChildren();holder.addChild(ArenaArt.cover(id,size:CGSize(width:260,height:170)))
            caption.text=MiniGame.all[id].title
        }
        actions.append(.wait(forDuration:0.8));actions.append(.run{[weak self] in
            guard let self=self else{return};self.controller?.randomSession=true
            self.controller?.startGame(chosen,humans:self.humans,bots:self.bots)
        })
        run(.sequence(actions))
    }
}

final class TournamentExitScene: ArenaScene {
    let tournament:Tournament
    init(size:CGSize,controller:GameController,tournament:Tournament){self.tournament=tournament;super.init(size:size,controller:controller)}
    required init?(coder:NSCoder){fatalError()}
    override func didMove(to view:SKView){
        background();label("НЕЗАВЕРШЁННЫЙ ТУРНИР",at:CGPoint(x:0,y:125),size:27,color:.systemYellow)
        label("Завершено \(tournament.round) из \(tournament.games.count) игр",at:CGPoint(x:0,y:74),size:18)
        button("СОХРАНИТЬ И ВЫЙТИ",at:CGPoint(x:0,y:15),width:265,color:.systemGreen){[weak self] in self?.tournament.save();self?.controller?.showMainMenu()}
        button("ПРОДОЛЖИТЬ ТУРНИР",at:CGPoint(x:0,y:-48),width:265){[weak self] in
            guard let self=self else{return}
            self.controller?.startGame(self.tournament.games[self.tournament.round],humans:self.tournament.humans,bots:self.tournament.bots,tournament:self.tournament)
        }
        button("ЗАВЕРШИТЬ БЕЗ СОХРАНЕНИЯ",at:CGPoint(x:0,y:-111),width:290,color:.systemRed){[weak self] in Tournament.clear();self?.controller?.showMainMenu()}
    }
}

final class SettingsScene: ArenaScene {
    private var page=0
    override func didMove(to view:SKView) { draw() }
    func draw() {
        removeAllChildren(); buttons.removeAll(); background()
        label("НАСТРОЙКИ",at:CGPoint(x:0,y:155),size:30,color:.systemYellow)
        button("←",at:CGPoint(x:-340,y:155),width:48) { [weak self] in self?.controller?.openMenu() }
        let store = Store.shared
        let names=["ТЕМЫ И ЦВЕТ","ФОН И КНОПКИ","УПРАВЛЕНИЕ","ЭФФЕКТЫ И ЗВУК"]
        label(names[page],at:CGPoint(x:0,y:114),size:17,color:.systemTeal)
        button("◀",at:CGPoint(x:-320,y:-157),width:55){[weak self] in self?.page=(self!.page+3)%4;self?.draw()}
        button("▶",at:CGPoint(x:320,y:-157),width:55){[weak self] in self?.page=(self!.page+1)%4;self?.draw()}
        label("\(page+1)/4 • изменения сохраняются сразу",at:CGPoint(x:0,y:-158),size:14)
        func option(_ key:String,_ title:String,_ values:[String])->(String,()->Void){
            ("\(title): \(values[store.option(key)%values.count])",{store.cycleOption(key,count:values.count)})
        }
        let rows:[(String,()->Void)]
        switch page {
        case 0:
            rows=[("ТЕМА: \(["СВЕТЛАЯ","ТЁМНАЯ","ЦВЕТНАЯ","AMOLED","СВОЯ"][store.theme%5])",{store.theme=(store.theme+1)%5}),
                  option("primaryHue","ОСНОВНОЙ ЦВЕТ",(0..<12).map{"№\($0+1)"}),
                  option("secondaryHue","ДОП. ЦВЕТ",(0..<12).map{"№\($0+1)"}),
                  ("БОТЫ: \(["ЛЁГКИЕ","СРЕДНИЕ","СЛОЖНЫЕ"][store.difficulty%3])",{store.difficulty=(store.difficulty+1)%3})]
        case 1:
            rows=[option("background","ФОН",["ОДНОТОННЫЙ","ГРАДИЕНТ"]),
                  option("backgroundMotion","ДВИЖЕНИЕ ФОНА",["ДА","НЕТ"]),
                  option("buttonStyle","КНОПКИ",["ОБЪЁМНЫЕ","ПЛОСКИЕ","НЕОН"]),
                  option("buttonOpacity","ПРОЗРАЧНОСТЬ КНОПОК",["100%","90%","80%","70%"]),
                  ("ИНТЕРФЕЙС: \(["100%","108%","116%"][store.interfaceScale%3])",{store.interfaceScale=(store.interfaceScale+1)%3})]
        case 2:
            rows=[("ДЖОЙСТИК: \(Int(store.joystickScale*100))%",{store.cycleJoystickScale()}),
                  option("joystickOpacity","ПРОЗРАЧНОСТЬ",["20%","30%","40%","50%","60%","70%"]),
                  option("joystickSensitivity","ЧУВСТВИТЕЛЬНОСТЬ",["75%","100%","125%"]),
                  option("textSize","РАЗМЕР ТЕКСТА",["100%","110%","90%"])]
        default:
            rows=[("МУЗЫКА: \(Int(store.music*100))%",{store.music=Float((Int(store.music*10)+1)%11)/10}),
                  ("ЭФФЕКТЫ: \(Int(store.effects*100))%",{store.effects=Float((Int(store.effects*10)+1)%11)/10}),
                  ("ВИБРАЦИЯ: \(store.haptics ? "ДА":"НЕТ")",{store.haptics.toggle()}),
                  option("particles","ЧАСТИЦЫ",["ДА","НЕТ"]),
                  option("glow","СВЕЧЕНИЕ",["ДА","НЕТ"]),
                  option("confetti","КОНФЕТТИ",["ДА","НЕТ"])]
        }
        for (i,row) in rows.enumerated() {
            button(row.0,at:CGPoint(x:i%2 == 0 ? -155:155,y:CGFloat(1-i/2)*58-18),width:292) { [weak self] in row.1(); self?.draw() }
        }
        button("СБРОСИТЬ ОФОРМЛЕНИЕ",at:CGPoint(x:0,y:-114),width:250,color:.darkGray){[weak self] in store.resetAppearance();self?.draw()}
    }
}

final class StatisticsScene: ArenaScene {
    override func didMove(to view:SKView) {
        background(); let store = Store.shared
        label("СТАТИСТИКА",at:CGPoint(x:0,y:158),size:29,color:.systemYellow)
        button("←",at:CGPoint(x:-340,y:155),width:48) { [weak self] in self?.controller?.openMenu() }
        let time=Int(store.totalTime)
        label("Время: \(time/86400) д \((time%86400)/3600) ч \((time%3600)/60) мин \(time%60) сек",at:CGPoint(x:0,y:111),size:21)
        label("Матчи: \(store.matches)   •   Турниры: \(store.tournaments)",at:CGPoint(x:0,y:88),size:13)
        for i in 0..<4 { label("\(["КРАСНЫЙ","СИНИЙ","ЗЕЛЁНЫЙ","ЖЁЛТЫЙ"][i]): \(store.wins(i)) побед",at:CGPoint(x:-230+CGFloat(i%2)*460,y:65-CGFloat(i/2)*30),size:16,color:SKColor.players[i]) }
        let ranked = MiniGame.availableIDs.sorted { store.gameTime($0)>store.gameTime($1) }
        label("ЧАЩЕ ВСЕГО: \(MiniGame.all[ranked[0]].title)",at:CGPoint(x:0,y:-6),size:17)
        let popular=ArenaArt.cover(ranked[0],size:CGSize(width:55,height:37))
        popular.position=CGPoint(x:-227,y:-5);addChild(popular)
        let total = ranked.reduce(0.0){$0+store.gameTime($1)}
        var angle:CGFloat = -.pi/2
        for i in ranked where store.gameTime(i)>0 {
            let amount = CGFloat(store.gameTime(i)/max(total,1)) * 2 * .pi
            let path = UIBezierPath(); path.move(to:.zero); path.addArc(withCenter:.zero,radius:67,startAngle:angle,endAngle:angle+amount,clockwise:false); path.close()
            let slice = SKShapeNode(path:path.cgPath); slice.position = CGPoint(x:0,y:-100); slice.fillColor = SKColor.players[i%4]; slice.strokeColor = .arenaBackground; slice.name = "slice\(i)"; addChild(slice)
            buttons["slice\(i)"] = { [weak self] in self?.childNode(withName:"detail")?.removeFromParent(); self?.label("\(MiniGame.all[i].title): \(Int(store.gameTime(i))) с",at:CGPoint(x:235,y:-95),size:14,name:"detail") }
            angle += amount
        }
        if total == 0 { label("Сыграй матч, чтобы увидеть диаграмму",at:CGPoint(x:0,y:-100),size:16) }
    }
}

final class RulesScene: ArenaScene {
    private var page=0, selected:Int?=nil
    override func didMove(to view:SKView){draw()}
    private func draw(){
        removeAllChildren();buttons.removeAll();background()
        label("ПРАВИЛА 36 ИГР",at:CGPoint(x:0,y:155),size:29,color:.systemYellow)
        button("←",at:CGPoint(x:-340,y:155),width:48){[weak self] in
            guard let self=self else{return}
            if self.selected != nil {self.selected=nil;self.draw()} else {self.controller?.openMenu()}
        }
        if let id=selected {
            let game=MiniGame.all[id]
            let guide=MiniGame.guide(id)
            label(game.title,at:CGPoint(x:0,y:91),size:27,color:.systemTeal)
            label("Цель: \(game.rule)",at:CGPoint(x:0,y:48),size:15)
            label("Управление: \(guide.control)",at:CGPoint(x:0,y:10),size:14)
            label("Победа: \(guide.win)",at:CGPoint(x:0,y:-28),size:14)
            label("Поражение: \(guide.loss)",at:CGPoint(x:0,y:-66),size:14)
            label("Турнирные баллы: 2/0, 3/2/0 или 3/2/1/0",at:CGPoint(x:0,y:-104),size:13)
        } else {
            for i in 0..<10 where page*10+i<MiniGame.availableIDs.count {
                let id=MiniGame.availableIDs[page*10+i]
                let x=CGFloat(i%5)*155-310,y=CGFloat(1-i/5)*102-45
                let card=ArenaArt.cover(id,size:CGSize(width:148,height:82))
                card.position=CGPoint(x:x,y:y);card.name="rule\(id)";addChild(card)
                let title=label(MiniGame.all[id].title,at:CGPoint(x:x,y:y-29),size:11,name:"rule\(id)")
                title.zPosition=4
                buttons["rule\(id)"]={[weak self] in self?.selected=id;self?.draw()}
            }
            label("\(page+1) / 4",at:CGPoint(x:0,y:-157),size:16)
            button("◀",at:CGPoint(x:-95,y:-157),width:53){[weak self] in guard let self=self else{return};self.page=(self.page+3)%4;self.draw()}
            button("▶",at:CGPoint(x:95,y:-157),width:53){[weak self] in guard let self=self else{return};self.page=(self.page+1)%4;self.draw()}
        }
    }
}

final class TournamentScene: ArenaScene {
    override func didMove(to view:SKView) {
        background(); label("ТУРНИР",at:CGPoint(x:0,y:145),size:32,color:.systemYellow)
        button("←",at:CGPoint(x:-360,y:145),width:50) { [weak self] in self?.controller?.openMenu() }
        for (i,n) in [3,5,7,10].enumerated() {
            button("\(n) ИГР",at:CGPoint(x:CGFloat(i)*158-237,y:55),color:SKColor.players[i]) { [weak self] in guard let self = self else{return}; self.controller?.show(TournamentSetupScene(size:self.size,controller:self.controller!,count:n)) }
        }
        label("Победа: 3 • Второе место: 2 • Третье: 1",at:CGPoint(x:0,y:-65),size:17)
    }
}

final class TournamentSetupScene: ArenaScene {
    let count:Int
    var humans = 2, bots = 0, manual = false, page = 0, favoritesOnly=false
    var selected: [Int] = []
    private var visibleGames:[Int] {favoritesOnly ? MiniGame.availableIDs.filter{FavoriteGames.contains($0)}:MiniGame.availableIDs}
    private var randomSelecting=false
    init(size:CGSize,controller:GameController,count:Int){self.count = count;super.init(size:size,controller:controller)}
    required init?(coder:NSCoder){fatalError()}
    override func didMove(to view:SKView){draw()}
    func draw(){
        removeAllChildren();buttons.removeAll();background()
        label("ТУРНИР: \(count) ИГР",at:CGPoint(x:0,y:155),size:27,color:.systemYellow)
        button("←",at:CGPoint(x:-340,y:155),width:48){[weak self] in guard let self = self else{return};self.controller?.show(TournamentScene(size:self.size,controller:self.controller!))}
        button("ДРУЗЬЯ: \(humans)",at:CGPoint(x:-245,y:95),width:150){[weak self] in
            guard let self=self else{return};self.humans=self.humans%4+1
            self.bots=self.humans==1 ? 3:0;self.draw()
        }
        button("БОТЫ: \(bots)",at:CGPoint(x:-65,y:95),width:145){[weak self] in
            guard let self=self else{return}
            if self.humans==2 || self.humans==3 {self.bots=self.bots==0 ? 4-self.humans:0}
            self.draw()
        }
        button(manual ? "ВЫБОР ИГР":"РАНДОМ",at:CGPoint(x:185,y:95),width:180,color:.systemPink){[weak self] in self?.manual.toggle();self?.draw()}
        if manual {
            button(favoritesOnly ? "ВСЕ ИГРЫ":"★ ИЗБРАННОЕ",at:CGPoint(x:340,y:95),width:120,color:.systemOrange){[weak self] in self?.favoritesOnly.toggle();self?.page=0;self?.draw()}
            for i in 0..<8 where page*8+i < visibleGames.count {
                let id = visibleGames[page*8+i], x = CGFloat(i%4)*177-265, y = CGFloat(1-i/4)*56-24
                let card=ArenaArt.cover(id,size:CGSize(width:166,height:52))
                card.position=CGPoint(x:x,y:y);card.name="pick\(id)";addChild(card)
                if selected.contains(id){let ring=SKShapeNode(rectOf:CGSize(width:166,height:52),cornerRadius:14);ring.strokeColor = .systemGreen;ring.lineWidth=5;ring.fillColor = .clear;card.addChild(ring)}
                let title=label(MiniGame.all[id].title,at:CGPoint(x:x,y:y-18),size:11,name:"pick\(id)");title.zPosition=5
                buttons["pick\(id)"]={[weak self] in guard let self=self else{return};if let at=self.selected.firstIndex(of:id){self.selected.remove(at:at)}else if self.selected.count<self.count{self.selected.append(id)};self.draw()}
            }
            let pages=max(1,(visibleGames.count+7)/8)
            button("◀",at:CGPoint(x:-315,y:-116),width:48){[weak self] in guard let self = self else{return};self.page = (self.page+pages-1)%pages;self.draw()}
            label("\(selected.count)/\(count) • стр. \(page+1)/\(pages)",at:CGPoint(x:0,y:-116),size:14)
            button("▶",at:CGPoint(x:315,y:-116),width:48){[weak self] in guard let self = self else{return};self.page = (self.page+1)%pages;self.draw()}
        } else {
            label("Нажми «НАЧАТЬ»: карточки выберутся без повторов",at:CGPoint(x:0,y:0),size:17)
        }
        button("НАЧАТЬ",at:CGPoint(x:0,y:-162),width:185,color:.systemGreen){[weak self] in
            guard let self=self,!self.randomSelecting,self.humans+self.bots>=2 else{return}
            if self.manual {guard self.selected.count==self.count else{return};self.startTournament(self.selected)}
            else {self.animateRandom()}
        }
        if humans+bots<2 {label("Добавь хотя бы одного соперника",at:CGPoint(x:260,y:-158),size:11,color:.systemYellow)}
    }
    private func startTournament(_ games:[Int]){
        guard games.count==count else{return}
        if Tournament.restore() != nil {
            buttons.removeAll();removeAllChildren();background()
            label("ЗАМЕНИТЬ СОХРАНЁННЫЙ ТУРНИР?",at:CGPoint(x:0,y:80),size:24,color:.systemYellow)
            button("ОСТАВИТЬ",at:CGPoint(x:-120,y:-30),width:180){[weak self] in self?.draw()}
            button("ЗАМЕНИТЬ",at:CGPoint(x:120,y:-30),width:180,color:.systemRed){[weak self] in
                Tournament.clear();self?.launchTournament(games)
            }
            return
        }
        launchTournament(games)
    }
    private func launchTournament(_ games:[Int]){
        let teamBots=humans==3 && bots==0 && games.contains(1) ? 1:bots
        let tournament=Tournament(games:games,humans:humans,bots:teamBots)
        tournament.randomSelection = !manual
        controller?.startGame(games[0],humans:humans,bots:teamBots,tournament:tournament)
    }
    private func animateRandom(){
        randomSelecting=true;buttons.removeAll();removeAllChildren()
        backgroundColor=SKColor(red:0.29,green:0.05,blue:0.56,alpha:1)
        let games=ArenaRules.tournamentGames(count,from:MiniGame.availableIDs)
        let title=label("СЛУЧАЙНЫЙ ВЫБОР 0/\(count)",at:CGPoint(x:0,y:145),size:26,color:.systemYellow)
        let slots=ArenaRules.tournamentSlots(count)
        let previews:[SKNode]=slots.map { slot in
            let holder=SKNode();holder.position=CGPoint(x:slot.midX,y:slot.midY)
            addChild(holder);return holder
        }
        let captions:[SKLabelNode]=slots.enumerated().map { index,slot in
            label("Игра \(index+1)",at:CGPoint(x:slot.midX,y:slot.minY-15),size:11)
        }
        var actions:[SKAction]=[]
        for (index,game) in games.enumerated(){
            actions.append(contentsOf:GameRoulette.actions(for:game){[weak self] candidate in
                    guard let self=self else{return}
                    let preview=previews[index]
                    preview.removeAllChildren()
                    preview.addChild(ArenaArt.cover(candidate,size:slots[index].size))
                    captions[index].text=MiniGame.all[candidate].title
                    if candidate==game {title.text="СЛУЧАЙНЫЙ ВЫБОР \(index+1)/\(self.count)"}
                })
        }
        actions.append(.wait(forDuration:1.1));actions.append(.run{[weak self] in self?.startTournament(games)})
        run(.sequence(actions))
    }
}

final class Tournament: Codable {
    var identifier=UUID().uuidString
    var roundTracks:[Int:Int]=[:]
    var games:[Int]
    let humans:Int, bots:Int
    var round = 0, scores = [Int](repeating:0,count:4)
    var lastAwards = [Int](repeating:0,count:4)
    var lastDraw = false
    var randomSelection=false,achievementsRecorded=false
    var humanFirstRounds=0,firstRoundsByPlayer=[Int](repeating:0,count:4)
    var lastAtHalf=false
    private(set) var activeIDs:[Int]
    private(set) var lastOrder:[Int]=[]
    var activeHumans:Int{activeIDs.filter{$0<humans}.count}
    var activeBots:Int{activeIDs.count-activeHumans}
    init(games:[Int],humans:Int,bots:Int){self.games = games;self.humans = humans;self.bots = bots;activeIDs=Array(0..<(humans+bots))}
    func save(){
        guard let data=try? JSONEncoder().encode(self) else{return}
        UserDefaults.standard.set(data,forKey:"arena.tournament.v1")
    }
    static func restore()->Tournament? {
        guard let data=UserDefaults.standard.data(forKey:"arena.tournament.v1"),
              let result=try? JSONDecoder().decode(Tournament.self,from:data),result.round<=result.games.count else{return nil}
        for index in result.games.indices where !MiniGame.availableIDs.contains(result.games[index]) {
            result.games[index]=MiniGame.availableIDs[(index+result.round)%MiniGame.availableIDs.count]
        }
        result.save()
        return result
    }
    static func clear(){UserDefaults.standard.removeObject(forKey:"arena.tournament.v1")}
    func award(_ order:[Int],draw:Bool=false,tieRanks:[Int]?=nil) {
        lastDraw=draw
        lastAwards = [Int](repeating:0,count:4)
        lastOrder=ArenaRules.originalOrder(order,active:activeIDs)
        if !draw && lastOrder.first.map({$0<humans})==true {
            humanFirstRounds+=1;firstRoundsByPlayer[lastOrder[0]]+=1
        }
        for (rank,id) in lastOrder.enumerated() where id<4 && !draw {
            let awards = ArenaRules.awards(lastOrder.count)
            let points = awards[tieRanks?.indices.contains(rank)==true ? min(max(0,tieRanks![rank]),awards.count-1):rank]
            lastAwards[id] = points; scores[id] += points
        }
        round += 1
        if round==games.count/2 {lastAtHalf=scores.prefix(humans).max() == scores.prefix(humans+bots).min()}
        save()
    }
    func awardTeams(_ winning:[Int],order:[Int],draw:Bool){
        lastDraw=draw;lastAwards=[Int](repeating:0,count:4)
        lastOrder=ArenaRules.originalOrder(order,active:activeIDs)
        if !draw && winning.contains(where:{$0<activeIDs.count && activeIDs[$0]<humans}) {
            humanFirstRounds+=1
            for id in winning where id<activeIDs.count && activeIDs[id]<humans {firstRoundsByPlayer[activeIDs[id]]+=1}
        }
        if !draw {
            let awards=ArenaRules.teamAwards(activeIDs.count,winners:winning,draw:draw)
            for local in awards.indices where activeIDs.indices.contains(local) {
                let id=activeIDs[local];scores[id]+=awards[local];lastAwards[id]=awards[local]
            }
        }
        round+=1
        if round==games.count/2 {lastAtHalf=scores.prefix(humans).max() == scores.prefix(humans+bots).min()}
        save()
    }
}

final class TournamentResultScene: ArenaScene {
    let tournament:Tournament, order:[Int]
    init(size:CGSize,controller:GameController,tournament:Tournament,order:[Int]){
        self.tournament = tournament;self.order = order;super.init(size:size,controller:controller)
    }
    required init?(coder:NSCoder){fatalError()}
    override func didMove(to view:SKView){
        backgroundColor=SKColor(red:0.24,green:0.06,blue:0.57,alpha:1)
        for i in 0..<24 {
            let ray=SKShapeNode(rectOf:CGSize(width:13,height:510))
            ray.fillColor = .white.withAlphaComponent(0.035);ray.strokeColor = .clear
            ray.zRotation=CGFloat(i)*(.pi/12);ray.zPosition = -3;addChild(ray)
        }
        let complete = tournament.round >= tournament.games.count
        if complete {Tournament.clear();controller?.activeTournament=nil}
        if complete && !tournament.achievementsRecorded {
            tournament.achievementsRecorded=true
            let leaders=ArenaRules.leaders(tournament.scores,count:tournament.humans+tournament.bots)
            AchievementCenter.shared.recordTournament(winners:leaders,humans:tournament.humans,rounds:tournament.games.count,random:tournament.randomSelection,points:tournament.scores.max() ?? 0)
            if leaders.contains(where:{$0<tournament.humans}) {
                if tournament.games.count==3 && leaders.contains(where:{tournament.firstRoundsByPlayer[$0]==3}) {AchievementCenter.shared.mark("perfect3")}
                if tournament.games.count==5 && leaders.contains(where:{tournament.firstRoundsByPlayer[$0]==5}) {AchievementCenter.shared.mark("perfect5")}
                if tournament.lastAtHalf {AchievementCenter.shared.mark("comeback")}
            }
            let standings=Array(0..<(tournament.humans+tournament.bots)).sorted{tournament.scores[$0]>tournament.scores[$1]}
            if standings.indices.contains(1) && standings[1]<tournament.humans {AchievementCenter.shared.increment("silver")}
        }
        label(complete ? "ПОБЕДИТЕЛЬ ТУРНИРА" : "РАУНД \(tournament.round)/\(tournament.games.count)",at:CGPoint(x:0,y:156),size:25,color:.systemYellow)
        let standings=Array(0..<(tournament.humans+tournament.bots)).sorted{
            tournament.scores[$0]==tournament.scores[$1] ?
                (order.firstIndex(of:$0) ?? 99)<(order.firstIndex(of:$1) ?? 99):tournament.scores[$0]>tournament.scores[$1]
        }
        let cup=SKShapeNode(path:cupPath())
        cup.fillColor = .systemYellow;cup.strokeColor = .white;cup.lineWidth=4;cup.position=CGPoint(x:0,y:2)
        cup.zPosition=4;addChild(cup)
        let star=label("★",at:CGPoint(x:0,y:28),size:38,color:.white);star.zPosition=5
        let leaders=ArenaRules.leaders(tournament.scores,count:tournament.humans+tournament.bots)
        if complete {
            label(leaders.count==tournament.humans+tournament.bots ? "НИЧЬЯ" : "ПОБЕДИЛИ: \(leaders.map(player).joined(separator:", "))",at:CGPoint(x:0,y:113),size:20,color:.systemYellow)
        } else {label(tournament.lastDraw ? "НИЧЬЯ" : "ПОБЕДИЛ: \(player(order[0]))",at:CGPoint(x:0,y:113),size:18)}
        let locations=[CGPoint(x:-293,y:-89),CGPoint(x:293,y:89),CGPoint(x:293,y:-89),CGPoint(x:-293,y:89)]
        let positions=[CGPoint(x:-293,y:-89),CGPoint(x:293,y:89),CGPoint(x:293,y:-89),CGPoint(x:-293,y:89)]
        _ = locations
        for id in 0..<(tournament.humans+tournament.bots) {
            let previous=tournament.scores[id]-tournament.lastAwards[id]
            let position=positions[id]
            let panel=SKShapeNode(rectOf:CGSize(width:235,height:121),cornerRadius:19)
            panel.fillColor=SKColor.players[id].withAlphaComponent(0.75)
            panel.strokeColor = .white;panel.lineWidth=4;panel.position=position;panel.zPosition=2;addChild(panel)
            let rotated=id==1 || id==3
            panel.zRotation=rotated ? .pi:0
            let icon=ArenaArt.avatar(id,mode:4)
            icon.position=CGPoint(x:position.x+(position.x<0 ? -72:72),y:position.y)
            icon.zPosition=5;icon.setScale(1.65);addChild(icon)
            icon.run(.sequence([.scale(to:0,duration:0),.wait(forDuration:0.2+Double(id)*0.2),.scale(to:1.65,duration:0.35)]))
            if complete && leaders.count < tournament.humans+tournament.bots && leaders.contains(id) {
                icon.run(.repeatForever(.sequence([.scale(to:2.1,duration:0.5),.scale(to:1.65,duration:0.5)])))
                let crown=label("♛",at:CGPoint(x:icon.position.x,y:position.y+42),size:34,color:.systemYellow)
                crown.zPosition=6
            }
            let text=label("\(player(id)) • \(standings.firstIndex(of:id)!+1) место",at:CGPoint(x:position.x,y:position.y+41),size:13)
            text.zPosition=6;text.zRotation=rotated ? .pi:0
            let score=label("\(previous)",at:CGPoint(x:position.x,y:position.y-12),size:36,color:.white)
            score.zPosition=6;score.zRotation=rotated ? .pi:0
            let gain=label("+\(tournament.lastAwards[id])",at:CGPoint(x:position.x,y:position.y+12),size:23,color:.systemYellow)
            gain.zPosition=7;gain.zRotation=rotated ? .pi:0;gain.alpha=0
            gain.run(.sequence([.wait(forDuration:0.8+Double(id)*0.35),.fadeIn(withDuration:0.15),.move(to:score.position,duration:0.4),.run{score.text="\(self.tournament.scores[id])"},.fadeOut(withDuration:0.15)]))
        }
        if !complete {
            let next=label("ДАЛЬШЕ: \(MiniGame.all[tournament.games[tournament.round]].title)",at:CGPoint(x:0,y:-149),size:16,color:.white)
            next.zPosition=7
            run(.sequence([.wait(forDuration:4.2),.run{[weak self] in
                guard let self=self,self.scene?.view != nil else{return}
                let game=self.tournament.games[self.tournament.round]
                self.controller?.startGame(game,humans:self.tournament.activeHumans,bots:self.tournament.activeBots,tournament:self.tournament)
            }]))
        } else {
            for i in 0..<55 {
                let bit=SKShapeNode(rectOf:CGSize(width:5,height:9))
                bit.fillColor=SKColor.players[i%4];bit.strokeColor = .clear
                bit.position=CGPoint(x:CGFloat.random(in:-350...350),y:185)
                bit.zPosition=8;addChild(bit)
                bit.run(.sequence([.wait(forDuration:Double(i%10)*0.12),
                    .moveTo(y:-190,duration:5-Double(i%10)*0.12),.removeFromParent()]))
            }
            run(.sequence([.wait(forDuration:5),.run{[weak self] in
                guard let self=self else{return}
                self.button("ГЛАВНОЕ МЕНЮ",at:CGPoint(x:0,y:-145),width:250,color:.systemGreen){[weak self] in self?.controller?.openMenu()}
            }]))
        }
    }
    private func cupPath()->CGPath{
        let path=CGMutablePath()
        path.move(to:CGPoint(x:-38,y:53));path.addLine(to:CGPoint(x:38,y:53))
        path.addCurve(to:CGPoint(x:0,y:-28),control1:CGPoint(x:36,y:-5),control2:CGPoint(x:18,y:-26))
        path.addCurve(to:CGPoint(x:-38,y:53),control1:CGPoint(x:-18,y:-26),control2:CGPoint(x:-36,y:-5))
        path.closeSubpath();path.addRect(CGRect(x:-6,y:-48,width:12,height:22));path.addRect(CGRect(x:-28,y:-54,width:56,height:8))
        return path
    }
    private func player(_ id:Int)->String{
        let color = ["Красный","Синий","Зелёный","Жёлтый"][id]
        return "\(color) \(id<tournament.humans ? "игрок":"бот")"
    }
}

