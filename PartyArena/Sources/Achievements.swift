import UIKit
import SpriteKit

struct Achievement {
    let id:Int
    let name:String
    let metric:String
    let goal:Int
    var category:Int {(id-1)/20}
    var rarity:String {id>90 ? "Легендарное":id>70 ? "Эпическое":id>40 ? "Редкое":"Обычное"}
}

final class AchievementCenter {
    static let shared=AchievementCenter()
    private let defaults=UserDefaults.standard
    private let titles=[
        "Первый улов|Рыбак-профессионал|Укротитель крокодилов|Снежный снайпер|Космический ас|Неуловимый|Король арены|Опасный преступник|Закон и порядок|Скоростные пальцы|Гонщик|Футболист|Золотая лихорадка|Отличная память|Знаток цветов|Пчеловод|Ловкие ноги|Проводник|Тяжеловес|Взрывной характер",
        "Быстрая реакция|Молния|Сверхскорость|Терпеливый|Человек-секундомер|Идеальное чувство времени|Почти атомные часы|Фотографическая память|Суперпамять|Внимательный|Острый глаз|Мастер подсчёта|Снайпер|Звёздный стрелок|Танец с лазерами|Лазерный призрак|Бомбардир|Пальцы в огне|Без единой ошибки|Мастер выживания",
        "Первый чемпион|Короткая дистанция|Уверенная победа|Выносливый|Марафонец|Коллекционер кубков|Чемпион арены|Великий чемпион|Легенда турниров|Абсолютный чемпион|Без поражений|Непобедимый|Возвращение|Рискованный выбор|Любимая подборка|Максимальный результат|Серебряный призёр|Двойной чемпион|Победная серия|Турнирный ветеран",
        "Человек против машины|Двойная угроза|Один против всех|Укротитель машин|Восстание человека|Конец восстания машин|Дружеская встреча|Третий не лишний|Полная компания|Вечеринка|Большая вечеринка|Командный дух|Отличная команда|Общая победа|Равные соперники|Дуэлянт|Тройная битва|Повелитель четвёрки|Смешанная компания|Универсальный игрок",
        "Новичок|Любитель|Опытный игрок|Ветеран|Профессионал|Легенда Party Arena|Первая победа|Победитель|Великий победитель|Машина побед|Исследователь|Искатель приключений|Знаток Party Arena|Мастер Party Arena|Удачная серия|Непобедимая серия|Модник|Маскарад|Коллекционер образов|Абсолютный мастер"
    ]
    private let metrics=[
        "win11|win11|crocBotWins|win21|win10|win8|win29|banditWins|policeWins|win4|win2|win1|coins|win36|win24|beeAnswers|win15|win12|win3|win7",
        "react350|react250|react200|reactionNoFault|time25|time10|time03|color8|color12|pairsStreak|circleStreak|beesStreak|snowHits|spaceHits|laser30|laser60|goals|tapBurst|colorPerfect|survivalWins",
        "tournamentWins|tournament3|tournament5|tournament7|tournament10|tournamentWins|tournamentWins|tournamentWins|tournamentWins|tournamentWins|perfect3|perfect5|comeback|randomTournament|manualTournament|max30|silver|sharedTournament|tournamentStreak|tournaments",
        "bot1|bot2|bot3|botWins|botWins|botWins|mode2Played|mode3Played|mode4Played|friendsPlayed|friendsPlayed|soccerTeamWins|soccerTeamWins|sharedWin|fullDraw|duelWins|tripleWins|quadWins|mixedWin|modesWon",
        "games|games|games|games|games|games|wins|wins|wins|wins|distinctPlayed|distinctPlayed|distinctPlayed|distinctWon|streak|streak|hatsUsed|masksUsed|accessoriesUsed|allAchievements"
    ]
    private let goals=[
        [1,10,5,10,10,5,10,5,5,10,10,10,500,10,10,10,10,10,10,10],
        [1,1,1,10,1,1,1,1,1,5,5,3,100,100,1,1,50,1,1,25],
        [1,1,1,1,1,5,10,25,50,100,1,1,1,1,1,1,10,1,3,200],
        [1,1,1,25,50,100,1,1,1,25,100,1,10,1,1,25,25,25,1,4],
        [1,25,100,250,500,1000,1,50,100,500,10,25,35,35,5,10,5,5,23,1]
    ]
    lazy var all:[Achievement]={
        (0..<5).flatMap { cat in
            let names=titles[cat].split(separator:"|").map(String.init)
            let keys=metrics[cat].split(separator:"|").map(String.init)
            precondition(names.count==20 && keys.count==20 && goals[cat].count==20)
            return (0..<20).map{Achievement(id:cat*20+$0+1,name:names[$0],metric:keys[$0],goal:goals[cat][$0])}
        }
    }()
    private func key(_ metric:String)->String{"achievement.\(metric)"}
    func value(_ metric:String)->Int {
        if metric=="distinctPlayed" || metric=="distinctWon" {
            let list=metric=="distinctPlayed" ? "playedIDs":"wonIDs"
            let stored=Set(defaults.array(forKey:key(list)) as? [String] ?? [])
            return stored.intersection(Set(MiniGame.availableIDs.map(MiniGame.stableID))).count
        }
        return defaults.integer(forKey:key(metric))
    }
    func increment(_ metric:String,by amount:Int=1){
        guard amount>0 else{return}
        defaults.set(value(metric)+amount,forKey:key(metric))
        refreshUnlocks()
    }
    func mark(_ metric:String){defaults.set(1,forKey:key(metric));refreshUnlocks()}
    func distinct(_ metric:String,value:Int,total:Int){
        var values=Set(defaults.array(forKey:key(metric+".set")) as? [Int] ?? [])
        values.insert(value)
        defaults.set(Array(values),forKey:key(metric+".set"))
        defaults.set(min(total,values.count),forKey:key(metric))
        refreshUnlocks()
    }
    func useAccessories(humans:Int){
        for slot in 0..<humans {
            let hat=Store.shared.hat(slot),mask=Store.shared.mask(slot)
            if hat>0 && hat<12 {distinct("hatsUsed",value:hat,total:11);distinct("accessoriesUsed",value:hat,total:23)}
            if mask>0 {distinct("masksUsed",value:mask,total:12);distinct("accessoriesUsed",value:mask+11,total:23)}
        }
    }
    func recordMatch(game:Int,winners:[Int],humans:Int,bots:Int,draw:Bool){
        guard MiniGame.availableIDs.contains(game) else{return}
        increment("games")
        var played=Set(defaults.array(forKey:key("playedIDs")) as? [String] ?? [])
        played.insert(MiniGame.stableID(game));defaults.set(Array(played),forKey:key("playedIDs"))
        defaults.set(played.intersection(Set(MiniGame.availableIDs.map(MiniGame.stableID))).count,forKey:key("distinctPlayed"))
        if humans>=2 {increment("friendsPlayed");mark("mode\(humans)Played")}
        if draw {mark("fullDraw")}
        let humanWinners=winners.filter{$0<humans}
        if !draw && !humanWinners.isEmpty {
            increment("wins");increment("win\(game)")
            if bots>0 {increment("botWins");mark("bot\(bots)")}
            if humans>1 && bots>0 {mark("mixedWin")}
            if humans+bots==2 {increment("duelWins")}
            if humans+bots==3 {increment("tripleWins")}
            if humans+bots==4 {increment("quadWins")}
            if game==1 {increment("soccerTeamWins")}
            if game==27 {increment(humanWinners.contains(0) ? "policeWins":"banditWins")}
            if game==30 && bots>0 {increment("crocBotWins")}
            if game==24 {mark("colorPerfect")}
            if [3,5,6,7,8,16,21,26,29,30,35].contains(game){increment("survivalWins")}
            var won=Set(defaults.array(forKey:key("wonIDs")) as? [String] ?? [])
            won.insert(MiniGame.stableID(game));defaults.set(Array(won),forKey:key("wonIDs"))
            defaults.set(won.intersection(Set(MiniGame.availableIDs.map(MiniGame.stableID))).count,forKey:key("distinctWon"))
            increment("streak")
        } else {defaults.set(0,forKey:key("streak"))}
        if humanWinners.count>1 {mark("sharedWin")}
        var modes=Set(defaults.array(forKey:key("wonModes")) as? [Int] ?? [])
        if !humanWinners.isEmpty {modes.insert(humans+bots);defaults.set(Array(modes),forKey:key("wonModes"));defaults.set(modes.count,forKey:key("modesWon"))}
        refreshUnlocks()
    }
    func recordTournament(winners:[Int],humans:Int,rounds:Int,random:Bool,points:Int){
        increment("tournaments")
        if winners.contains(where:{$0<humans}) {
            increment("tournamentWins");increment("tournament\(rounds)")
            increment(random ? "randomTournament":"manualTournament")
            if winners.count>1 {mark("sharedTournament")}
            if rounds==10 && points>=30 {mark("max30")}
            increment("tournamentStreak")
        } else {defaults.set(0,forKey:key("tournamentStreak"))}
        refreshUnlocks()
    }
    func reaction(_ seconds:Double,fault:Bool){
        if !fault {
            increment("reactionNoFault")
            let ms=Int((seconds*1000).rounded())
            if ms<350 {mark("react350")};if ms<250 {mark("react250")};if ms<200 {mark("react200")}
        }
    }
    func timeError(_ seconds:Double){
        if seconds<=0.25 {mark("time25")};if seconds<=0.1 {mark("time10")};if seconds<=0.03 {mark("time03")}
    }
    func progress(_ item:Achievement)->Int {
        if unlocked(item) {return item.goal}
        if item.id==100 {return all.prefix(99).filter{unlocked($0)}.count>=99 ? 1:0}
        return min(item.goal,max(0,value(item.metric)))
    }
    func unlocked(_ item:Achievement)->Bool {defaults.object(forKey:"achievement.unlocked.\(item.id)") != nil}
    var completed:Int {all.filter{unlocked($0)}.count}
    var crownUnlocked:Bool {completed==100}
    private func refreshUnlocks(){
        for item in all where !unlocked(item) && progress(item)>=item.goal {
            defaults.set(Date(),forKey:"achievement.unlocked.\(item.id)")
        }
    }
    func date(_ item:Achievement)->Date? {defaults.object(forKey:"achievement.unlocked.\(item.id)") as? Date}
    func detail(_ item:Achievement)->String {
        switch item.metric {
        case "react350","react250","react200":return "Реакция быстрее \(item.metric.dropFirst(5)) мс без фальстарта"
        case "time25","time10","time03":return "Погрешность не более \(["time25":"0,25","time10":"0,10","time03":"0,03"][item.metric] ?? "0") с"
        case "distinctPlayed":return "Сыграть в \(item.goal) разных мини-игр"
        case "distinctWon":return "Победить во всех \(item.goal) мини-играх"
        case "allAchievements":return "Выполнить предыдущие 99 достижений"
        default:return "\(item.name) • цель: \(item.goal)"
        }
    }
    var showNumbers:Bool {
        get{defaults.bool(forKey:"achievement.showNumbers")}
        set{defaults.set(newValue,forKey:"achievement.showNumbers")}
    }
}

final class AchievementsScene:ArenaScene {
    private var category=0,page=0,viewFilter=0
    override func didMove(to view:SKView){draw()}
    private func draw(){
        removeAllChildren();buttons.removeAll();background()
        let center=AchievementCenter.shared,all=center.all
        label("ДОСТИЖЕНИЯ \(center.completed)/100 • \(center.completed)%",at:CGPoint(x:0,y:161),size:25,color:.systemYellow)
        button("НАЗАД",at:CGPoint(x:-350,y:155),width:82){[weak self] in self?.controller?.openMenu()}
        let sections=["МИНИ-ИГРЫ","МАСТЕРСТВО","ТУРНИРЫ","ДРУЗЬЯ","ЛЕГЕНДА"]
        for cat in 0..<5 {
            button("\(sections[cat]) \(all.filter{$0.category==cat && center.unlocked($0)}.count)/20",at:CGPoint(x:CGFloat(cat)*150-300,y:109),width:140,color:cat==category ? .systemPurple:.systemIndigo){[weak self] in self?.category=cat;self?.page=0;self?.draw()}
        }
        button(["ВСЕ","ПОЛУЧЕНЫ","НЕ ПОЛУЧЕНЫ"][viewFilter],at:CGPoint(x:0,y:-163),width:185){[weak self] in self?.viewFilter=(self!.viewFilter+1)%3;self?.page=0;self?.draw()}
        let visible=all.filter{$0.category==category && (viewFilter==0 || center.unlocked($0)==(viewFilter==1))}
        for (index,item) in visible.dropFirst(page*5).prefix(5).enumerated() {
            let y=CGFloat(2-index)*43-23,done=center.unlocked(item)
            let panel=SKShapeNode(rectOf:CGSize(width:650,height:38),cornerRadius:8)
            panel.position=CGPoint(x:0,y:y);panel.fillColor=done ? .systemIndigo:.darkGray
            panel.strokeColor=done ? .systemGreen:.lightGray;addChild(panel)
            if item.metric.hasPrefix("win"),let game=Int(item.metric.dropFirst(3)),MiniGame.availableIDs.contains(game) {
                let icon=ArenaArt.cover(game,size:CGSize(width:29,height:29))
                icon.position=CGPoint(x:-310,y:y);icon.setScale(0.72);icon.alpha=done ? 1:0.5;addChild(icon)
            } else {
                let icon=SKShapeNode(path:CGPath(ellipseIn:CGRect(x:-11,y:-11,width:22,height:22),transform:nil))
                icon.position=CGPoint(x:-310,y:y);icon.fillColor=SKColor(hue:CGFloat(item.id%100)/100,saturation:0.8,brightness:done ? 1:0.4,alpha:1)
                icon.strokeColor = .white;addChild(icon)
            }
            let title=label("\(item.id). \(item.name)",at:CGPoint(x:-267,y:y+7),size:12,color:done ? .white:.lightGray)
            title.horizontalAlignmentMode = .left
            let detail=label(center.detail(item),at:CGPoint(x:-267,y:y-10),size:8,color:.lightGray)
            detail.horizontalAlignmentMode = .left
            label(item.rarity,at:CGPoint(x:74,y:y+7),size:9,color:.systemYellow)
            let amount=center.progress(item)
            let percent=done ? 100:min(99,Int(Double(amount)/Double(item.goal)*100))
            let track=SKShapeNode(rectOf:CGSize(width:96,height:6),cornerRadius:3)
            track.fillColor = .darkGray;track.strokeColor = .clear;track.position=CGPoint(x:160,y:y-10);addChild(track)
            let bar=SKShapeNode(rectOf:CGSize(width:max(1,CGFloat(percent)*0.96),height:6),cornerRadius:3)
            bar.fillColor = done ? .systemGreen:.systemTeal;bar.strokeColor = .clear
            bar.position=CGPoint(x:112+CGFloat(percent)*0.48,y:y-10);addChild(bar)
            let status=center.showNumbers ? "\(amount)/\(item.goal)":"\(percent)%"
            let key="progress\(item.id)"
            let count=label(status,at:CGPoint(x:270,y:y),size:14,color:done ? .systemGreen:.white,name:key)
            count.zPosition=4
            buttons[key]={[weak self] in center.showNumbers.toggle();self?.draw()}
        }
        button("◀",at:CGPoint(x:-220,y:-163),width:55){[weak self] in self?.page=max(0,(self?.page ?? 0)-1);self?.draw()}
        button("▶",at:CGPoint(x:220,y:-163),width:55){[weak self] in self?.page=min(max(0,(visible.count-1)/5),(self?.page ?? 0)+1);self?.draw()}
    }
}
