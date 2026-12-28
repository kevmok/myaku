# Active humanoids

`myaku_motion.physical` is an optional bridge between the animation package and `phys3`. Each actor has 16 rigid bodies, driven joints, a capture-point balance controller and a bank of procedural get-up poses. A game can use the ordinary animation package without linking this bridge.

## Run the reference tape

```blood
let demo = myaku_motion.physical.Demo.new()?
for tick in 0..myaku_motion.physical.DEMO_TICKS {
    if !demo.step() { break }
    let pose = demo.actor.frame
    let events = demo.actor.events()
    // Consume this tick's world-space pose and event slice here.
}
```

See [the tape](demo.blood) for world capacity, fixed step, collision filters and solver settings. `Demo.advance` accepts your own `Input`. An impulse uses world axes and newton-seconds. A hit offset uses metres in the local frame of the selected body.

## Integrate a shared world

1. Spawn once with `ActiveRagdoll.spawn(mut world, def, config)`. Reserve enough bodies, joints, contact pairs and event storage for the entire scene. Keep the support geometry on a layer distinct from the ragdoll. Ground probes exclude the rig layer. Adjacent links filter each other while nonadjacent parts can collide.
2. Prepare the in-place animation target. `HumanoidBinding.new(skeleton)` can infer the correspondence. Use `HumanoidBinding.from_map` for a manually corrected profile. Sample the animated palette into `actor.animation` before each tick. The physical controller owns root translation and heading.
3. Call `actor.prepare(mut world, input)` on **every actor**, checking its return value. Step the world once. Then call `actor.finish(world)` on each actor. Keep this order stable across playback and rollback.
4. Read `actor.frame` and `actor.events()` before the next prepare. Use `binding.write_pose` to put the measured body transforms back on the visual rig. The [Lab integration](../../lab/recovery_review.blood) uses the same explorer mesh before and after the fall.
5. Snapshot the world with the controller. `clone_checkpoint()` and `state_hash()` cover controller state. The demo also exposes combined checkpoint and digest methods. Presentation, camera kick and sound stay outside the checkpoint.

A `StepTaken` event announces a **planned** foothold. Wait for support after lift before playing a landing sound. A ragdoll can abort the catch step. `EnteredRagdoll`, `GetUpBegan` and `GetUpCompleted` identify the other transitions. Use both the actor identity and occurrence ID when relaying events from several actors.

## What the default controller assumes

The default aims for recoverable, stylized impacts. A 350 N·s shove on 75 kg can send the capture point well beyond a human step. The controller uses bounded assistance while supported, with a finite step reach and a configurable fall threshold. Muscle strength and regional weights scale the drives. Inspect [support](support.blood), [drives](drives.blood) and [balance](../balance.blood) before tuning a different mass or size.

Recovery waits for low linear and angular velocity and a stable pose. It compares the settled joints against 19 procedural entries, aligns the selected entry to the fall, then blends into standing. These poses were tested on level ground. A game that allows falls under low ceilings or inside obstacles should add its own clearance policy. Wall adhesion, climbing and permanent death states are separate gameplay decisions.

For the 510-tick animated take, run `myaku feature-clip recovery --out recovery.mp4`. For numerical regression coverage use `blood test --release pkg/motion/physical pkg/lab/recovery_review_tests.blood`.
