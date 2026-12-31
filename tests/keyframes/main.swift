// Values of KeyframeTimeline.  Built against Apple's SwiftUI and against ours: the lines must be the same.
// Written for pearOS (BSD-2-Clause).
import SwiftUI

func line<V>(_ name: String, _ timeline: KeyframeTimeline<V>, _ show: (V) -> String, steps: Int = 12) {
    var out = "\(name) duration \(String(format: "%.3f", timeline.duration)):"
    for i in 0...steps {
        let time = timeline.duration * Double(i) / Double(steps)
        out += " " + show(timeline.value(time: time))
    }
    print(out)
}

/// Two decimals.  The bias keeps a value that falls halfway from rounding apart on the last bit.
func one(_ v: Double) -> String { String(format: "%.2f", v > 0.001 ? v - 1e-9 : v) }

func run() {
    line("linear", KeyframeTimeline(initialValue: 0.0) {
        LinearKeyframe(10.0, duration: 1)
        LinearKeyframe(4.0, duration: 0.5)
    }, one)
    line("eased", KeyframeTimeline(initialValue: 0.0) {
        LinearKeyframe(10.0, duration: 1, timingCurve: .easeInOut)
    }, one)
    line("move", KeyframeTimeline(initialValue: 0.0) {
        MoveKeyframe(5.0)
        LinearKeyframe(10.0, duration: 1)
        MoveKeyframe(2.0)
        LinearKeyframe(3.0, duration: 1)
    }, one)
    line("cubic1", KeyframeTimeline(initialValue: 0.0) {
        CubicKeyframe(10.0, duration: 1)
    }, one)
    line("cubic3", KeyframeTimeline(initialValue: 0.0) {
        CubicKeyframe(10.0, duration: 1)
        CubicKeyframe(12.0, duration: 0.5)
        CubicKeyframe(0.0, duration: 2)
    }, one)
    line("cubicVelocity", KeyframeTimeline(initialValue: 0.0) {
        CubicKeyframe(10.0, duration: 1, startVelocity: 20, endVelocity: -5)
    }, one)
    line("linearCubic", KeyframeTimeline(initialValue: 0.0) {
        LinearKeyframe(10.0, duration: 1)
        CubicKeyframe(12.0, duration: 1)
        LinearKeyframe(13.0, duration: 1)
    }, one)
    line("spring", KeyframeTimeline(initialValue: 0.0) {
        SpringKeyframe(10.0, duration: 1, spring: .bouncy)
        LinearKeyframe(4.0, duration: 0.5)
    }, one)
    line("springFree", KeyframeTimeline(initialValue: 0.0) {
        SpringKeyframe(10.0)
    }, one)
    line("springCubic", KeyframeTimeline(initialValue: 0.0) {
        SpringKeyframe(10.0, duration: 0.5)
        CubicKeyframe(0.0, duration: 0.5)
    }, one)
    for target in [0.1, 1.0, 10.0, 1000.0] {
        line("free\(target)", KeyframeTimeline(initialValue: 0.0) { SpringKeyframe(target) }, one, steps: 2)
        line("freeBouncy\(target)", KeyframeTimeline(initialValue: 0.0) { SpringKeyframe(target, spring: .bouncy) }, one, steps: 2)
    }
    print("settling", Spring().settlingDuration, Spring.bouncy.settlingDuration)
    line("cubicMove", KeyframeTimeline(initialValue: 0.0) {
        CubicKeyframe(10.0, duration: 1)
        MoveKeyframe(20.0)
        CubicKeyframe(0.0, duration: 1)
    }, one, steps: 8)
    line("cubicSpring", KeyframeTimeline(initialValue: 0.0) {
        CubicKeyframe(10.0, duration: 1)
        SpringKeyframe(0.0, duration: 1)
    }, one, steps: 8)
    line("linearSpring", KeyframeTimeline(initialValue: 0.0) {
        LinearKeyframe(10.0, duration: 1)
        SpringKeyframe(0.0, duration: 1)
    }, one, steps: 8)
    line("empty", KeyframeTimeline(initialValue: 7.0) {
        LinearKeyframe(7.0, duration: 0)
    }, one, steps: 1)

    struct Two { var a = 0.0; var b = 100.0 }
    line("tracks", KeyframeTimeline(initialValue: Two()) {
        KeyframeTrack(\Two.a) {
            LinearKeyframe(1.0, duration: 1)
        }
        KeyframeTrack(\Two.b) {
            LinearKeyframe(50.0, duration: 0.5)
            CubicKeyframe(0.0, duration: 1.5)
        }
    }, { one($0.a) + "/" + one($0.b) })
}

run()
