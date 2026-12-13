import UIKit
import SpriteKit

final class CharacterScene:ArenaScene {
    private var slot=0
    private let hats=["НЕТ","БЕЙСБОЛКА","ЦИЛИНДР","КОВБОЙСКАЯ","ПИРАТСКАЯ","ПОЛИЦЕЙСКАЯ","ВОЕННАЯ","РЫЦАРСКАЯ","КОСМОНАВТ","ДЕД МОРОЗ","ПОМПОН","ВОЛШЕБНИК","КОРОНА"]
    private let masks=["НЕТ","НИНДЗЯ","САМУРАЙ","РОБОТ","ЛИСА","КОТ","ЧЕРЕП","ПРОТИВОГАЗ","СОЛНЦЕЗАЩИТНЫЕ","ГОРНОЛЫЖНЫЕ","ПОВЯЗКА","СУПЕРГЕРОЙ","МЕДИЦИНСКАЯ"]
    override func didMove(to view:SKView){draw()}
    private func draw(){
        removeAllChildren();buttons.removeAll();background()
        label("ПЕРСОНАЖИ",at:CGPoint(x:0,y:159),size:27,color:.systemYellow)
        button("НАЗАД",at:CGPoint(x:-348,y:155),width:90){[weak self] in self?.controller?.openMenu()}
        for id in 0..<4 {
            button("ИГРОК \(id+1)",at:CGPoint(x:CGFloat(id)*151-225,y:111),width:140,color:SKColor.players[id]){[weak self] in self?.slot=id;self?.draw()}
        }
        let avatar=ArenaArt.avatar(slot,mode:4)
        avatar.position=CGPoint(x:-225,y:-20);avatar.setScale(3);addChild(avatar)
        avatar.run(.repeatForever(.sequence([.moveBy(x:0,y:5,duration:0.55),.moveBy(x:0,y:-5,duration:0.55)])))
        let store=Store.shared
        button("ЦВЕТ ТЕЛА ◀",at:CGPoint(x:0,y:64),width:155){[weak self] in store.setHue(store.hue(self!.slot,face:false)-10,slot:self!.slot,face:false);self?.draw()}
        button("▶",at:CGPoint(x:130,y:64),width:65){[weak self] in store.setHue(store.hue(self!.slot,face:false)+10,slot:self!.slot,face:false);self?.draw()}
        button("ЦВЕТ ЛИЦА ◀",at:CGPoint(x:0,y:12),width:155){[weak self] in store.setHue(store.hue(self!.slot,face:true)-10,slot:self!.slot,face:true);self?.draw()}
        button("▶",at:CGPoint(x:130,y:12),width:65){[weak self] in store.setHue(store.hue(self!.slot,face:true)+10,slot:self!.slot,face:true);self?.draw()}
        button("ШАПКА: \(hats[store.hat(slot)%13])",at:CGPoint(x:42,y:-46),width:290){[weak self] in
            guard let self=self else{return}
            let next=(store.hat(self.slot)+1)%13
            if next != 12 || AchievementCenter.shared.crownUnlocked {store.setHat(next,slot:self.slot)}
            self.draw()
        }
        button("МАСКА: \(masks[store.mask(slot)%13])",at:CGPoint(x:42,y:-96),width:290){[weak self] in
            guard let self=self else{return};store.setMask((store.mask(self.slot)+1)%13,slot:self.slot);self.draw()
        }
        let total=AchievementCenter.shared.completed
        label(total==100 ? "КОРОНА ОТКРЫТА" : "КОРОНА: ЗАМОК • \(total)/100",at:CGPoint(x:42,y:-146),size:16,color:total==100 ? .systemYellow:.lightGray)
    }
}
