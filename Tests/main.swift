import Foundation
import CoreGraphics

var checks=0
for game in [3,6] {
    for _ in 0..<100 {
        for count in 2...4 {
            let positions=ArenaRules.arenaSpawns(count)
            precondition(positions.count==count)
            for i in positions.indices {
                precondition(hypot(positions[i].x,positions[i].y)<78,"\(game): outside safe circle")
                for j in positions.indices where j>i {
                    precondition(hypot(positions[i].x-positions[j].x,positions[i].y-positions[j].y)>35,"\(game): overlap")
                }
            }
            checks+=1
        }
    }
}
for _ in 0..<100 {
    let maze=MazeLayout(columns:15,rows:7)
    precondition(maze.passages.count==104 && maze.route.first==0 && maze.route.last==104)
    for (a,b) in zip(maze.route,maze.route.dropFirst()) {precondition(maze.passages.contains(MazeLayout.edge(a,b)))}
    let teeth=(0..<12).map{_ in ArenaRules.dangerousTooth()}
    precondition(teeth.allSatisfy{(0..<12).contains($0)})
    let cards=ArenaRules.shuffledPairs()
    precondition(cards.count==30 && (0..<15).allSatisfy{value in cards.filter{$0==value}.count==2})
    for rounds in [3,5,7,10] {
        let selection=ArenaRules.tournamentGames(rounds,from:0..<39)
        precondition(selection.count==rounds && Set(selection).count==rounds)
    }
    checks+=1
}
print("PASS: \(checks) randomized rule checks, including 100 spawn trials per arena")
