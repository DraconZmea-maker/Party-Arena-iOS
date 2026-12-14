import Foundation
import CoreGraphics

var checks=0
precondition(ArenaRules.victoryDelay==3)
checks+=1
precondition(ArcheryPhysics.points(ArcheryPhysics.targetY)==100)
precondition(ArcheryPhysics.points(ArcheryPhysics.targetY+25)==50)
precondition(ArcheryPhysics.points(ArcheryPhysics.targetY+45)==25)
precondition(ArcheryPhysics.points(nil)==0)
precondition(ArcheryPhysics.markerX>ArcheryPhysics.targetX)
for power in 0...100 {
    let first=ArcheryPhysics.impactHeight(power:power,angle:0.27)
    precondition(first==ArcheryPhysics.impactHeight(power:power,angle:0.27))
    checks+=1
}
precondition((0..<4).map(ArenaRules.soccerTeam)==[0,1,1,0])
precondition(ArenaRules.scorelessDraw([0,0,0,0],living:4,timedOut:true))
precondition(!ArenaRules.scorelessDraw([0,0],living:1,timedOut:true))
precondition(!ArenaRules.scorelessDraw([0,1],living:2,timedOut:true))
precondition((1...5).map(ArenaRules.memoryLength)==[4,5,6,7,8])
precondition(ArenaRules.teamAwards(4,winners:[0,3],draw:false)==[3,0,0,3])
precondition(ArenaRules.teamAwards(4,winners:[0,3],draw:true)==[0,0,0,0])
precondition(ArenaRules.teamAwards(2,winners:[1],draw:false)==[0,2])
checks+=8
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
    for count in 2...4 {
        let positions=ArenaRules.battleSpawns(count)
        precondition(positions.count==count)
        for i in positions.indices {
            precondition(hypot(positions[i].x,positions[i].y)<85)
            for j in positions.indices where j>i {
                precondition(hypot(positions[i].x-positions[j].x,positions[i].y-positions[j].y)>35)
            }
        }
        checks+=1
    }
}
precondition([0,10,20,30,40,60].map{ArenaRules.laserCount(Double($0))}==[1,2,3,4,4,4])
precondition(ArenaRules.laserSpeed(40)==1.75)
precondition(ArenaRules.laserHit(CGPoint(x:10,y:0),angle:0,offset:10))
precondition(!ArenaRules.laserHit(CGPoint(x:40,y:0),angle:0,offset:10))
let aim=ArenaRules.projectileDirection(from:.zero,to:CGPoint(x:100,y:0),velocity:.zero,lead:0,error:0)
precondition(aim.dx>0.999 && abs(aim.dy)<0.001)
precondition(ArenaRules.botShotInterval().lowerBound>0.42)
checks+=6
for _ in 0..<100 {
    let maze=MazeLayout(columns:13,rows:5)
    precondition(maze.passages.count==64 && maze.route.first==0 && maze.route.last==64)
    for (a,b) in zip(maze.route,maze.route.dropFirst()) {precondition(maze.passages.contains(MazeLayout.edge(a,b)))}
    let teeth=(0..<12).map{_ in ArenaRules.dangerousTooth()}
    precondition(teeth.allSatisfy{(0..<12).contains($0)})
    let cards=ArenaRules.shuffledPairs()
    precondition(cards.count==30 && (0..<15).allSatisfy{value in cards.filter{$0==value}.count==2})
    for rounds in [3,5,7,10] {
        let available=(0..<39).filter{$0 != 9 && $0 != 18 && $0 != 19 && $0 != 20}
        precondition(available.count==35)
        let selection=ArenaRules.tournamentGames(rounds,from:available)
        precondition(!selection.contains(9) && !selection.contains(18) && !selection.contains(19) && !selection.contains(20))
        precondition(selection.count==rounds && Set(selection).count==rounds)
    }
    checks+=1
}
precondition(ArenaRules.awards(2)==[2,0] && ArenaRules.awards(3)==[3,2,0] && ArenaRules.awards(4)==[3,2,1,0])
precondition(ArenaRules.leaders([9,7,9,3],count:4)==[0,2])
precondition(ArenaRules.originalOrder([1,0],active:[0,2])==[2,0])
checks+=5
for count in [3,5,7,10] {
    let slots=ArenaRules.tournamentSlots(count)
    precondition(slots.count==count)
    for i in slots.indices {
        precondition(slots[i].minX >= -365 && slots[i].maxX <= 365)
        for j in slots.indices where j>i {precondition(!slots[i].intersects(slots[j]))}
    }
    checks+=1
}
for _ in 0..<100 {
    let angle=Double.random(in:-Double.pi...Double.pi)
    var cars=[CGPoint(x:0,y:0),CGPoint(x:cos(angle)*12,y:sin(angle)*12)]
    var speed=[CGVector(dx:90,dy:15),CGVector(dx:-60,dy:-10)]
    RaceCollision.resolve(&cars,&speed)
    precondition(hypot(cars[0].x-cars[1].x,cars[0].y-cars[1].y)>=37.99)
    precondition(speed.allSatisfy{$0.dx.isFinite && $0.dy.isFinite})
    checks+=1
}
var cluster=[CGPoint(x:0,y:0),CGPoint(x:0,y:0),CGPoint(x:1,y:1),CGPoint(x:-1,y:-1)]
var speeds=Array(repeating:CGVector.zero,count:4)
RaceCollision.resolve(&cluster,&speeds)
for i in cluster.indices {for j in cluster.indices where j>i {precondition(hypot(cluster[i].x-cluster[j].x,cluster[i].y-cluster[j].y)>37.9)}}
checks+=1
let walls=[CGRect(x:10,y:-20,width:6,height:40)]
let slide=MazeCollision.slide(from:CGPoint(x:0,y:0),to:CGPoint(x:30,y:18),radius:3,walls:walls)
precondition(slide.x<7 && slide.y>15)
checks+=1
for marked in 2...4 {
    for _ in 0..<100 {
        var cups=Array(0..<6)
        let moves=ArenaRules.cupSwaps(marked:marked,steps:8)
        let immutableColors=Array(0..<6).map{"color:\($0)"}
        for (a,b) in moves {cups.swapAt(a,b)}
        precondition(Set(cups).count==6)
        for identity in 0..<marked {
            let ending=cups.firstIndex(of:identity)!
            precondition(ending != identity && cups[ending]==identity && immutableColors[cups[ending]]=="color:\(identity)")
        }
        var answers=Array(repeating:false,count:marked)
        for index in answers.indices {
            precondition(!ArenaRules.cupsReadyToReveal(answers,count:marked))
            answers[index]=true
        }
        precondition(ArenaRules.cupsReadyToReveal(answers,count:marked))
        checks+=1
    }
}
print("PASS: \(checks) randomized rule checks, including 100 spawn trials per arena")
