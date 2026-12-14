import Foundation
import CoreGraphics

enum MazeCollision {
    static func slide(from origin:CGPoint,to destination:CGPoint,radius:CGFloat,walls:[CGRect])->CGPoint {
        let dx=destination.x-origin.x,dy=destination.y-origin.y
        let steps=max(1,Int(ceil(max(abs(dx),abs(dy))/7)))
        var position=origin
        for _ in 0..<steps {
            let x=CGPoint(x:position.x+dx/CGFloat(steps),y:position.y)
            if !walls.contains(where:{$0.insetBy(dx:-radius,dy:-radius).contains(x)}) {position.x=x.x}
            let y=CGPoint(x:position.x,y:position.y+dy/CGFloat(steps))
            if !walls.contains(where:{$0.insetBy(dx:-radius,dy:-radius).contains(y)}) {position.y=y.y}
        }
        return position
    }
}

enum ArenaRules {
    static let victoryDelay:Double=3
    static func soccerTeam(_ color:Int)->Int {color==0 || color==3 ? 0:1}
    static func scorelessDraw(_ scores:[Int],living:Int,timedOut:Bool)->Bool {
        timedOut && living>1 && scores.allSatisfy{$0==0}
    }
    static func memoryLength(_ round:Int)->Int {max(1,round)+3}
    static func teamAwards(_ count:Int,winners:[Int],draw:Bool)->[Int]{
        guard count>=2 && count<=4 else{return []}
        let points=awards(count)[0]
        return (0..<count).map{!draw && winners.contains($0) ? points:0}
    }
    static func awards(_ count:Int)->[Int]{count==2 ? [2,0]:count==3 ? [3,2,0]:[3,2,1,0]}
    static func leaders(_ scores:[Int],count:Int)->[Int]{
        guard count>0 else{return []}
        let top=scores.prefix(count).max() ?? 0
        return (0..<count).filter{scores[$0]==top}
    }
    static func originalOrder(_ local:[Int],active:[Int])->[Int]{
        local.compactMap{active.indices.contains($0) ? active[$0]:nil}
    }
    static func arenaSpawns(_ count:Int)->[CGPoint] {
        switch count {
        case 2: return [CGPoint(x:-58,y:0),CGPoint(x:58,y:0)]
        case 3: return [CGPoint(x:0,y:-59),CGPoint(x:58,y:38),CGPoint(x:-58,y:38)]
        default: return [CGPoint(x:-49,y:-49),CGPoint(x:49,y:49),CGPoint(x:-49,y:49),CGPoint(x:49,y:-49)]
        }
    }
    static func battleSpawns(_ count:Int)->[CGPoint] {
        switch count {
        case 2:return [CGPoint(x:-58,y:0),CGPoint(x:58,y:0)]
        case 3:return [CGPoint(x:-56,y:32),CGPoint(x:56,y:32),CGPoint(x:0,y:-57)]
        default:return [CGPoint(x:-48,y:48),CGPoint(x:48,y:48),CGPoint(x:-48,y:-48),CGPoint(x:48,y:-48)]
        }
    }
    static func laserCount(_ seconds:Double)->Int {min(4,max(1,Int(max(0,seconds)/10)+1))}
    static func laserSpeed(_ seconds:Double)->CGFloat {CGFloat(1+0.25*Double(laserCount(seconds)-1))}
    static func laserHit(_ point:CGPoint,angle:CGFloat,offset:CGFloat)->Bool {
        let normal=abs(point.x*cos(angle)+point.y*sin(angle)-offset)
        let along=abs(-point.x*sin(angle)+point.y*cos(angle))
        return normal<15 && along<350
    }
    static func projectileDirection(from origin:CGPoint,to target:CGPoint,velocity:CGVector,lead:CGFloat,error:CGFloat)->CGVector {
        let x=target.x+velocity.dx*lead-origin.x,y=target.y+velocity.dy*lead-origin.y
        let angle=atan2(y,x)+error
        return CGVector(dx:cos(angle),dy:sin(angle))
    }
    static func botShotInterval()->ClosedRange<Double> {0.62...1.15}
    static func tournamentGames(_ count:Int,from games:Range<Int>)->[Int]{Array(games.shuffled().prefix(count))}
    static func tournamentGames(_ count:Int,from games:[Int])->[Int]{Array(games.shuffled().prefix(count))}
    static func tournamentSlots(_ count:Int)->[CGRect]{
        let rows:[Int]
        switch count {case 3:rows=[3];case 5:rows=[3,2];case 7:rows=[4,3];default:rows=[5,5]}
        let width:CGFloat=count==3 ? 170:count==5 ? 150:count==7 ? 140:130
        let height:CGFloat=count==3 ? 98:76
        let step:CGFloat=count==3 ? 190:count==5 ? 170:count==7 ? 156:144
        var result:[CGRect]=[]
        for (row,total) in rows.enumerated(){
            let y:CGFloat=rows.count==1 ? 0:(row==0 ? 51:-49)
            for col in 0..<total {
                let x=(CGFloat(col)-CGFloat(total-1)/2)*step
                result.append(CGRect(x:x-width/2,y:y-height/2,width:width,height:height))
            }
        }
        return result
    }
    static func dangerousTooth()->Int{Int.random(in:0..<12)}
    static func shuffledPairs()->[Int]{(Array(0..<15)+Array(0..<15)).shuffled()}
    static func cupSwaps(marked:Int,steps:Int)->[(Int,Int)] {
        precondition((1...6).contains(marked))
        var positions=Array(0..<6),moves:[(Int,Int)]=[]
        var moved=Set<Int>()
        for _ in 0..<max(steps,marked*2) {
            let a=Int.random(in:0..<6),other=Int.random(in:0..<5)
            let b=other>=a ? other+1:other
            moved.insert(positions[a]);moved.insert(positions[b])
            positions.swapAt(a,b);moves.append((a,b))
        }
        for identity in 0..<6 where !moved.contains(identity) {
            let a=positions.firstIndex(of:identity)!,b=(a+1)%6
            positions.swapAt(a,b);moves.append((a,b))
        }
        // End with a derangement of all tracked identities, preserving the animated moves.
        for identity in 0..<marked where positions.firstIndex(of:identity)==identity {
            let a=identity
            let choices=(0..<6).filter{$0 != a && positions[$0] != a && !(positions[a]<marked && positions[a]==$0)}
            let b=choices.randomElement() ?? (a+1)%6
            positions.swapAt(a,b);moves.append((a,b))
        }
        return moves
    }
    static func cupsReadyToReveal(_ answered:[Bool],count:Int)->Bool {
        guard (1...4).contains(count),answered.count>=count else{return false}
        return answered.prefix(count).allSatisfy{$0}
    }
}

enum ArcheryPhysics {
    static let gravity:CGFloat=140
    static let launch=CGPoint(x:-310,y:-65)
    static let targetX:CGFloat=115
    static let targetY:CGFloat = -15
    static let groundY:CGFloat = -130
    static func position(power:Int,angle:CGFloat,time:CGFloat)->CGPoint {
        let speed=CGFloat(max(0,min(100,power)))*6.5
        return CGPoint(x:launch.x+cos(angle)*speed*time,
                       y:launch.y+sin(angle)*speed*time-gravity*time*time/2)
    }
    static func impactHeight(power:Int,angle:CGFloat)->CGFloat? {
        let vx=CGFloat(power)*6.5*cos(angle)
        guard vx>0.01 else{return nil}
        let t=(targetX-launch.x)/vx
        let point=position(power:power,angle:angle,time:t)
        return point.y>=groundY ? point.y:nil
    }
    static func points(_ height:CGFloat?)->Int {
        guard let height=height else{return 0}
        let error=abs(height-targetY)
        if error<=16{return 100}
        if error<=35{return 50}
        if error<=62{return 25}
        return 0
    }
    static var markerX:CGFloat {
        launch.x+650*sqrt(2*(launch.y-groundY)/gravity)
    }
}

enum RaceCollision {
    static func resolve(_ positions:inout [CGPoint],_ velocities:inout [CGVector],diameter:CGFloat=38) {
        guard positions.count==velocities.count else{return}
        for _ in 0..<10 {
            var changed=false
            for i in positions.indices {
                for j in positions.indices where j>i {
                    let dx=positions[j].x-positions[i].x,dy=positions[j].y-positions[i].y
                    let distance=hypot(dx,dy)
                    guard distance<diameter else{continue}
                    changed=true
                    let nx=distance<0.0001 ? CGFloat((i+j)%2==0 ? 1:0):dx/distance
                    let ny=distance<0.0001 ? CGFloat((i+j)%2==0 ? 0:1):dy/distance
                    let overlap=(diameter-distance+0.02)/2
                    positions[i].x-=nx*overlap;positions[i].y-=ny*overlap
                    positions[j].x+=nx*overlap;positions[j].y+=ny*overlap
                    let closing=(velocities[i].dx-velocities[j].dx)*nx+(velocities[i].dy-velocities[j].dy)*ny
                    if closing>0 {
                        let impulse=min(closing*0.5,24)
                        velocities[i].dx-=nx*impulse;velocities[i].dy-=ny*impulse
                        velocities[j].dx+=nx*impulse;velocities[j].dy+=ny*impulse
                    }
                }
            }
            if !changed {break}
        }
    }
}

struct MazeLayout {
    let columns:Int,rows:Int
    let passages:Set<String>
    let route:[Int]
    static func edge(_ a:Int,_ b:Int)->String{"\(min(a,b))-\(max(a,b))"}
    init(columns:Int,rows:Int) {
        self.columns=columns;self.rows=rows
        var visited=Set([0]),stack=[0],edges=Set<String>()
        while let cell=stack.last {
            let x=cell%columns,y=cell/columns
            let neighbours=[(x-1,y),(x+1,y),(x,y-1),(x,y+1)]
                .filter{$0.0>=0 && $0.0<columns && $0.1>=0 && $0.1<rows}
                .map{$0.1*columns+$0.0}.filter{!visited.contains($0)}
            if let next=neighbours.randomElement(){visited.insert(next);edges.insert(Self.edge(cell,next));stack.append(next)}
            else {stack.removeLast()}
        }
        var queue=[0],parent=[0:0],index=0
        while index<queue.count {
            let cell=queue[index];index+=1
            let x=cell%columns,y=cell/columns
            for (nx,ny) in [(x-1,y),(x+1,y),(x,y-1),(x,y+1)] where nx>=0 && nx<columns && ny>=0 && ny<rows {
                let next=ny*columns+nx
                if edges.contains(Self.edge(cell,next)) && parent[next]==nil {parent[next]=cell;queue.append(next)}
            }
        }
        var cursor=columns*rows-1,path=[cursor]
        while cursor != 0,let previous=parent[cursor]{cursor=previous;path.insert(cursor,at:0)}
        passages=edges;route=path
    }
}
