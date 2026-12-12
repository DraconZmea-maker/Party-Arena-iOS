import Foundation
import CoreGraphics

enum ArenaRules {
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
    static func tournamentGames(_ count:Int,from games:Range<Int>)->[Int]{Array(games.shuffled().prefix(count))}
    static func dangerousTooth()->Int{Int.random(in:0..<12)}
    static func shuffledPairs()->[Int]{(Array(0..<15)+Array(0..<15)).shuffled()}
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
