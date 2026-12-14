import UIKit
import SpriteKit

@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = GameController()
        window.makeKeyAndVisible()
        self.window = window
        return true
    }
}

final class GameController: UIViewController {
    let viewSK = SKView()
    var activeTournament:Tournament?
    var randomSession=false
    var activeTrack:Int?
    var activeGame:Int?
    var activeHumans=1,activeBots=1
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }
    override var prefersStatusBarHidden: Bool { true }
    override func loadView() { view = viewSK }
    override func viewDidLoad() {
        super.viewDidLoad()
        viewSK.isMultipleTouchEnabled = true
        viewSK.ignoresSiblingOrder = true
        let env=ProcessInfo.processInfo.environment
        if env["ARENA_SMOKE_ALL"]=="1" {smokeAllScenes()}
        else if let value=env["ARENA_SMOKE_GAME"],let index=Int(value),MiniGame.availableIDs.contains(index) {
            let people=min(4,max(1,Int(env["ARENA_SMOKE_HUMANS"] ?? "1") ?? 1))
            let bots=min(4-people,max(0,Int(env["ARENA_SMOKE_BOTS"] ?? "0") ?? 0))
            startGame(index,humans:people,bots:bots,track:[15,28,35].contains(index) ? 0:nil)
        } else {openMenu()}
        NotificationCenter.default.addObserver(self, selector: #selector(saveTime), name: UIApplication.willResignActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(resumeTime), name: UIApplication.didBecomeActiveNotification, object: nil)
    }
    @objc private func saveTime() { Store.shared.flushTime(); viewSK.isPaused = true }
    @objc private func resumeTime() { Store.shared.resumeTime(); viewSK.isPaused = false }
    func show(_ scene: SKScene) {
        scene.scaleMode = .resizeFill
        viewSK.presentScene(scene, transition: .fade(withDuration: 0.25))
    }
    func openMenu() {
        if let tournament=activeTournament,tournament.round<tournament.games.count {
            show(TournamentExitScene(size:CGSize(width:852,height:393),controller:self,tournament:tournament))
        } else {showMainMenu()}
    }
    func showMainMenu(){activeTournament=nil;randomSession=false;show(MenuScene(size:CGSize(width:852,height:393),controller:self))}
    func replay(){guard let id=activeGame else{return};startGame(id,humans:activeHumans,bots:activeBots,track:activeTrack)}
    private func smokeAllScenes(){
        UserDefaults.standard.set(0,forKey:"smokeScenesCompleted")
        var next=0
        Timer.scheduledTimer(withTimeInterval:1.2,repeats:true){[weak self] timer in
            guard let self=self else{timer.invalidate();return}
            if next>=93 {timer.invalidate();return}
            if next<MiniGame.availableIDs.count {let id=MiniGame.availableIDs[next];self.startGame(id,humans:1,bots:3,track:[15,28,35].contains(id) ? 0:nil)}
            else if next<38 {self.startGame(1,humans:next-33,bots:0)}
            else if next<48 {self.startGame(28,humans:1,bots:3,track:next-38)}
            else if next<63 {self.startGame(15,humans:1,bots:3,track:next-48)}
            else {self.startGame(35,humans:1,bots:3,track:next-63)}
            next+=1
            UserDefaults.standard.set(next,forKey:"smokeScenesCompleted")
        }
    }
    func startGame(_ game:Int,humans:Int,bots:Int,tournament:Tournament?=nil,track:Int?=nil){
        guard MiniGame.availableIDs.contains(game) else{return}
        activeTournament=tournament
        activeGame=game;activeHumans=humans;activeBots=bots
        activeTrack=track ?? tournament.flatMap{$0.roundTracks[$0.round]} ?? ((game==2 || [15,28,35].contains(game) && (tournament != nil || randomSession)) ? Int.random(in:0..<(game==2 ? 5:game==15 ? 15:game==28 ? 10:30)):nil)
        if let tournament=tournament,let selected=activeTrack {tournament.roundTracks[tournament.round]=selected}
        tournament?.save()
        AchievementCenter.shared.useAccessories(humans:humans)
        let size=CGSize(width:852,height:393)
        let bots=game==1 && humans+bots==3 && tournament==nil ? bots+1:bots
        if game==14 {show(ArcheryScene(size:size,controller:self,humans:humans,bots:bots,tournament:tournament))}
        else if game==17 {show(PinballScene(size:size,controller:self,humans:humans,bots:bots,tournament:tournament))}
        else if game==28 {
            if tournament==nil && track==nil {show(HorseLevelScene(size:size,controller:self,humans:humans,bots:bots))}
            else {show(HorseRaceScene(size:size,controller:self,humans:humans,bots:bots,tournament:tournament,track:activeTrack ?? 0))}
        }
        else if game==25 {show(ChickenScene(size:size,controller:self,humans:humans,bots:bots,tournament:tournament))}
        else if game==4 {show(TapRaceScene(size:size,controller:self,humans:humans,bots:bots,tournament:tournament))}
        else if game==35 {
            if tournament==nil && track==nil {show(GravityLevelScene(size:size,controller:self,humans:humans,bots:bots))}
            else {show(GravityScene(size:size,controller:self,humans:humans,bots:bots,tournament:tournament,level:activeTrack ?? 0))}
        }
        else if game==24 {show(MemoryGameScene(size:size,controller:self,humans:humans,bots:bots,tournament:tournament))}
        else if game>=30 || game==23 {show(SpecialGameScene(size:size,controller:self,game:game,humans:humans,bots:bots,tournament:tournament))}
        else if game==15 && tournament==nil && track==nil {show(ParkourLevelScene(size:size,controller:self,humans:humans,bots:bots))}
        else if game==2 || game==15 {
            show(CourseScene(size:size,controller:self,game:game,humans:humans,bots:bots,tournament:tournament,track:activeTrack ?? 0))
        } else {show(PlayScene(size:size,controller:self,game:game,humans:humans,bots:bots,tournament:tournament))}
    }
}

struct MiniGame {
    let title: String
    let rule: String
    let symbol: String
    // Keep old IDs for existing saved statistics and achievements.
    static let availableIDs:[Int] = (0..<39).filter { $0 != 9 && $0 != 18 && $0 != 19 && $0 != 20 }
    static func stableID(_ index:Int)->String {
        if index==4 {return "tap_race"}
        if index==17 {return "pinball"}
        if index==35 {return "gravity"}
        return String(format:"game_%02d",index)
    }
    static let all: [MiniGame] = [
        .init(title:"Танковая битва",rule:"Стреляй и уничтожь танки соперников",symbol:"🛡️"),
        .init(title:"Футбол",rule:"Забей мяч в ворота соперника",symbol:"⚽"),
        .init(title:"Автогонки",rule:"Собери круги быстрее соперников",symbol:"🏎️"),
        .init(title:"Сумо",rule:"Вытолкни соперников за круг",symbol:"🥋"),
        .init(title:"Тап-гонка",rule:"Нажимай на свою полосу, чтобы первым довести машину до финиша",symbol:"▰"),
        .init(title:"Змейки",rule:"Собирай яблоки; касаться красных границ нельзя",symbol:"🐍"),
        .init(title:"Ледяная арена",rule:"Скользи и вытолкни соперников",symbol:"🧊"),
        .init(title:"Горячая картошка",rule:"Передай динамит касанием; молния ускоряет на 2 секунды",symbol:"💣"),
        .init(title:"Лазерная арена",rule:"Переживи волны лазеров и сужение карты",symbol:"🔴"),
        .init(title:"Баскетбол",rule:"Бросай мяч в корзину",symbol:"🏀"),
        .init(title:"Космическая битва",rule:"Стреляй по кораблям соперников",symbol:"🚀"),
        .init(title:"Рыбалка",rule:"Лови рыбу, пока идёт время",symbol:"🎣"),
        .init(title:"Лабиринт",rule:"Исследуй скрытые коридоры и первым найди выход",symbol:"🧩"),
        .init(title:"Золотая лихорадка",rule:"Собери больше золота",symbol:"🪙"),
        .init(title:"Лучники",rule:"Сделай два выстрела по мишени, выбирая угол и силу",symbol:"🏹"),
        .init(title:"Паркур",rule:"Преодолей трассу первым",symbol:"🏃"),
        .init(title:"Падающие платформы",rule:"Останься на безопасной плитке",symbol:"🟪"),
        .init(title:"Пинг-понг",rule:"Поворачивай ракетки и забивай мяч в ворота",symbol:"◉"),
        .init(title:"Морская битва (архив)",rule:"Недоступна в актуальной библиотеке",symbol:""),
        .init(title:"Гонки на лодках (архив)",rule:"Недоступна в актуальной библиотеке",symbol:""),
        .init(title:"Пинг-понг",rule:"Отбей мяч ракеткой",symbol:"🏓"),
        .init(title:"Снежки",rule:"Попади снежком в соперника",symbol:"⛄"),
        .init(title:"Захват территории",rule:"Закрась больше клеток",symbol:"🎨"),
        .init(title:"Реакция",rule:"Нажми после сигнала первым",symbol:"⚡"),
        .init(title:"Повтори цвет",rule:"Запомни цвета за 7 секунд и нажми сетку 3×3 в том же порядке",symbol:"🧠"),
        .init(title:"Сбор куриц",rule:"За 60 секунд загони 31 курицу в свой загон",symbol:"🐔"),
        .init(title:"Метеоритный дождь",rule:"Избегай падающих метеоритов",symbol:"☄️"),
        .init(title:"Полицейская погоня",rule:"Полицейский ловит всех до 01:00; выжившие бандиты побеждают",symbol:"🚓"),
        .init(title:"Гонки на лошадях",rule:"Перепрыгни барьеры и выиграй",symbol:"🐎"),
        .init(title:"Королевская битва",rule:"Выживи в сужающемся прямоугольнике",symbol:"👑"),
        .init(title:"Зубастый крокодил",rule:"По очереди нажимайте на зубы — опасный зуб выбивает игрока",symbol:"🐊"),
        .init(title:"Быстрая реакция",rule:"Нажми после зелёного сигнала быстрее соперников",symbol:"🚦"),
        .init(title:"Поймай цель",rule:"Касайся мишеней в своей зоне за 30 секунд",symbol:"🎯"),
        .init(title:"Чувство времени",rule:"Останови скрытый таймер ближе к заданному времени",symbol:"⏱️"),
        .init(title:"Счастливый сундук",rule:"Открой сундуки и собери больше сокровищ",symbol:"🎁"),
        .init(title:"Гравитация",rule:"Переключай притяжение между полом и потолком, чтобы добежать до финиша",symbol:"⇅"),
        .init(title:"Найди пару",rule:"Найди больше совпадающих пар из 30 карточек",symbol:"🃏"),
        .init(title:"Не потеряй круг",rule:"Следи за своим кругом во время перемешивания",symbol:"🔵"),
        .init(title:"Пчелиные ульи",rule:"Посчитай от 1 до 30 пчёл в каждом улье и выбери самый полный",symbol:"🐝")
    ]
    static func guide(_ id:Int)->(control:String,win:String,loss:String){
        let control:String
        switch id {
        case 23,31: control="Коснись своей части экрана после зелёного сигнала"
        case 30,34,36,37,38: control="По очереди нажимай на доступный предмет"
        case 4: control="Быстро нажимай на свою полосу; удержание не добавляет шаги"
        case 35: control="Один человек: касание экрана; несколько: нажатие своего джойстика"
        case 10: control="Джойстик — движение и выстрел по нажатию; один человек также стреляет касанием экрана"
        case 14: control="Установи угол и силу 0–100%, затем нажми «ВЫСТРЕЛ»; два выстрела на участника"
        case 17: control="Нажми свой джойстик, чтобы повернуть ракетку; один человек может нажимать на поле"
        case 32: control="Нажимай на мишени только в своей области"
        case 33: control="Нажми свою кнопку СТОП в нужный момент"
        case 24: control="Нажимай цветные квадраты в своей области по порядку"
        case 5: control="Джойстик меняет направление движения змеи"
        default: control="Джойстик — движение; касание свободной зоны — действие"
        }
        let win:String
        switch id {
        case 2: win="Первым пройди три круга через контрольные точки"
        case 5: win="Собирай яблоки и останься последней живой змеёй"
        case 12: win="Первым достигни выхода из лабиринта"
        case 15: win="Первым преодолей препятствия и доберись до финиша"
        case 14: win="Набери больше очков за два попадания в мишень"
        case 17: win="Забей больше мячей в ворота соперников за 45 секунд"
        case 27: win="Полицейский ловит всех; бандиты побеждают, если выжили 60 секунд"
        case 3,6,7,8,29,30: win="Останься последним участником в игре"
        case 4: win="Первым пересечь финиш после серии нажатий"
        case 35: win="Достигни финиша или пройди дальше соперников"
        case 23,31: win="Покажи наименьшее время реакции без фальстарта"
        case 33: win="Останови таймер ближе всех к заданному времени"
        case 24: win="Без ошибки повторяй всё более длинные последовательности"
        case 36: win="Найди больше всего пар из 15"
        case 37: win="Угадай свой круг чаще других за пять раундов"
        case 38: win="Верно выбери улей с максимумом пчёл быстрее других"
        default: win="Набери больше очков или переживи соперников"
        }
        let loss:String
        switch id {
        case 3,6: loss="Выбываешь при падении за край арены"
        case 5: loss="Столкновение головы со стеной или телом змеи выбивает игрока"
        case 7: loss="Выбываешь, если динамит взорвётся у тебя; затем пауза 3 секунды"
        case 12: loss="Остальных ранжируют по близости к выходу через коридоры"
        case 23,31: loss="Раннее нажатие — фальстарт"
        case 30: loss="Опасный зуб захлопывает пасть и выбивает игрока"
        case 35: loss="Опасное препятствие выбивает из забега"
        case 2,15,33,36,37,38: loss="Итоговое место определяется результатом раунда"
        default: loss="Потеря здоровья или меньше очков к концу матча"
        }
        return (control,win,loss)
    }
}

final class Store {
    static let shared = Store()
    private let defaults = UserDefaults.standard
    private var activeSince = Date()
    var theme: Int { get { defaults.integer(forKey:"theme") } set { defaults.set(newValue,forKey:"theme") } }
    var difficulty: Int { get { defaults.integer(forKey:"difficulty") } set { defaults.set(newValue,forKey:"difficulty") } }
    var music: Float { get { defaults.object(forKey:"music") as? Float ?? 0.5 } set { defaults.set(newValue,forKey:"music") } }
    var effects: Float { get { defaults.object(forKey:"effects") as? Float ?? 0.7 } set { defaults.set(newValue,forKey:"effects") } }
    var haptics: Bool { get { defaults.object(forKey:"haptics") as? Bool ?? true } set { defaults.set(newValue,forKey:"haptics") } }
    var controlSize: Int { get { defaults.integer(forKey:"controls") } set { defaults.set(newValue,forKey:"controls") } }
    var joystickScale: Double {
        let value=defaults.object(forKey:"joystickScale") as? Int ?? 100
        return Double(value)/100
    }
    func cycleJoystickScale() {
        let value=Int(joystickScale*100)
        defaults.set(value>=150 ? 75:value+25,forKey:"joystickScale")
    }
    var interfaceScale: Int { get { defaults.integer(forKey:"interfaceScale") } set { defaults.set(newValue,forKey:"interfaceScale") } }
    func option(_ name:String,default fallback:Int=0)->Int {defaults.object(forKey:"appearance.\(name)") as? Int ?? fallback}
    func setOption(_ name:String,_ value:Int){defaults.set(value,forKey:"appearance.\(name)")}
    func cycleOption(_ name:String,count:Int,default fallback:Int=0){setOption(name,(option(name,default:fallback)+1)%count)}
    var joystickOpacity:CGFloat {CGFloat(option("joystickOpacity",default:3)+2)/10}
    func resetAppearance(){
        theme=0;interfaceScale=0
        for name in ["primaryHue","secondaryHue","background","backgroundMotion","buttonStyle","buttonOpacity","joystickOpacity","joystickHue","joystickSensitivity","textSize","particles","glow","shadows","confetti","decorSpeed","volume"] {defaults.removeObject(forKey:"appearance.\(name)")}
        defaults.removeObject(forKey:"joystickScale")
    }
    func bodyColor(_ slot:Int)->SKColor {
        let defaults:[SKColor]=[.systemRed,.systemBlue,.systemGreen,.systemYellow]
        guard let hue=self.defaults.object(forKey:"player.\(slot).body") as? Int else{return defaults[slot%4]}
        return SKColor(hue:CGFloat(hue%360)/360,saturation:0.86,brightness:0.95,alpha:1)
    }
    func faceColor(_ slot:Int)->SKColor {
        guard let hue=defaults.object(forKey:"player.\(slot).face") as? Int else{return bodyColor(slot)}
        return SKColor(hue:CGFloat(hue%360)/360,saturation:0.75,brightness:1,alpha:1)
    }
    func hue(_ slot:Int,face:Bool)->Int {defaults.integer(forKey:"player.\(slot).\(face ? "face":"body")")}
    func setHue(_ hue:Int,slot:Int,face:Bool){defaults.set((hue+360)%360,forKey:"player.\(slot).\(face ? "face":"body")")}
    func hat(_ slot:Int)->Int {defaults.integer(forKey:"player.\(slot).hat")}
    func mask(_ slot:Int)->Int {defaults.integer(forKey:"player.\(slot).mask")}
    func setHat(_ value:Int,slot:Int){defaults.set(value,forKey:"player.\(slot).hat")}
    func setMask(_ value:Int,slot:Int){defaults.set(value,forKey:"player.\(slot).mask")}
    var totalTime: TimeInterval { defaults.double(forKey:"totalTime") + Date().timeIntervalSince(activeSince) }
    func flushTime() { defaults.set(totalTime,forKey:"totalTime"); activeSince = Date() }
    func resumeTime() { activeSince = Date() }
    private func timeKey(_ index:Int)->String {[4,17,35].contains(index) ? "time.\(MiniGame.stableID(index))":"time\(index)"}
    func addTime(_ index: Int, _ seconds: Double) { let key=timeKey(index);defaults.set(defaults.double(forKey:key)+seconds,forKey:key) }
    func gameTime(_ index: Int) -> Double { defaults.double(forKey:timeKey(index)) }
    func record(_ winner: Int) { defaults.set(defaults.integer(forKey:"matches")+1,forKey:"matches"); defaults.set(defaults.integer(forKey:"win\(winner)")+1,forKey:"win\(winner)") }
    func recordTeam(_ winners:[Int]) {
        defaults.set(defaults.integer(forKey:"matches")+1,forKey:"matches")
        for id in Set(winners) {defaults.set(defaults.integer(forKey:"win\(id)")+1,forKey:"win\(id)")}
    }
    func recordDraw() { defaults.set(defaults.integer(forKey:"matches")+1,forKey:"matches") }
    func completeTournament() { defaults.set(defaults.integer(forKey:"tournaments")+1,forKey:"tournaments") }
    var matches: Int { defaults.integer(forKey:"matches") }
    var tournaments: Int { defaults.integer(forKey:"tournaments") }
    func wins(_ id: Int) -> Int { defaults.integer(forKey:"win\(id)") }
}

