# Gameplay kits for starters

Add path dependencies on `gameplay`, `core` and `tags`. The player package has no host capabilities. Compile tables, reserve storage and prepare hooks when loading a revision. Keep the mutable kits in the authoritative world and dispatch each simulation tick in increasing `(tick, seq)` order. The examples share a namespace and use `id(seq)` for tick zero. A real schedule supplies the current tick and a distinct sequence for every occurrence.

```blood
priv fn id(seq: u32) -> core.EventOccurrenceId {
    core.EventOccurrenceId { tick: 0, seq }
}
```

## Combat and interaction

At startup, create one ledger and effect set per actor. Attribute 0 is health and attribute 1 bounds it. Flat modifiers use stat units. Additive and multiplicative modifiers use basis points, so 1,500 means +15%. The five-stage route freezes hook order at preparation.

```blood
let player = core.EntityId { slot: 1, gen: 1 }
let other = core.EntityId { slot: 2, gen: 1 }
let reg = tags.TagRegistry.compile(["Damage.Fire", "Item.Crafted", "State.Guard"])?
let fire = reg.lookup("Damage.Fire") ?? tags.TAG_INVALID
let guard = reg.lookup("State.Guard") ?? tags.TAG_INVALID
let stats = gameplay.StatLedger.new(player)
stats.define(1, gameplay.StatSpec { base: 100 })?
stats.define(0, gameplay.StatSpec { base: 100, upper: 1 })?
let effects = gameplay.EffectSet.new(player)
let route = tags.DamagePipeline.new().prepare()?
let focus = gameplay.Focus.new(6, 2)
```

Apply effects before stepping them. Reserve up to 16 consecutive sequences for pulses. Delayed pulses include the expiry tick. Immediate pulses include the application tick instead. Rebuild stats when equipment or stacks change. Consume the damage outcome and route follow-ups once per new hit.

```blood
let armor = gameplay.EffectDef { id: 7, duration_ticks: 60, reduction_status: 3 }
let _ = effects.apply(reg, id(0), player, armor)?
let _ = effects.step(0, 1)?
effects.rebuild_stats(mut stats, [])?
let hit = tags.DamageContainer { event_id: id(17), source: other, target: player, damage_tag: fire, base: 12.0 }
let outcome = stats.damage(0, effects, reg, mut route, hit, guard)?
assert outcome.is_some() && stats.read(0)? == 91
let chest = gameplay.FocusCandidate { entity: other, aim_angle: 4, distance: 75, prompt: 0 }
let _ = focus.step(id(18), [chest])
assert focus.prompt_index() == .Some(0)
```

Feed `Focus` reachable candidates with integer angles and distances in consistent units. Map `prompt_index()` to an i18n key such as `hud.prompt.open` in presentation. Keep localized strings out of the tick.

For opt-in last-chance health gating ("1 HP rescue"), keep one `gameplay.LastChanceState` per actor alongside `StatLedger` and call `stats.damage_with_last_chance(mut gate, config, health, effects, reg, mut route, hit, invulnerable)?`. When `before >= config.min_hp_before_hit` and `!gate.spent`, a lethal uncanceled blow clamps to `config.survive_hp` (`rescued = true`, `outcome.died = false`) and opens a `config.grace_invuln_ticks` grace window that cancels follow-up burst hits (`grace_blocked = true`). Healing never re-arms the gate; call `gate.reset_encounter()` explicitly between encounters and include `gate.clone_checkpoint()` / `gate.state_hash()` in world checkpoints.

## Inventory, loot and crafting

Cook item IDs once. Containers hold up to 64 slots. Weight uses grams. Category caps count units. Matching item IDs with different `instance_state` values never merge.

```blood
let items = gameplay.ItemTable.compile([
    gameplay.ItemDef { id: 1, name_key: "item.ore", max_stack: 10, mass_grams: 20 }
    gameplay.ItemDef { id: 2, name_key: "item.key", mass_grams: 15 }
])?
let stash = gameplay.Container.new(items, 8, .Slots)?
let bag = gameplay.Container.new(items, 4, .Weight { grams: 100 })?
let table = gameplay.LootTable { id: 1, pity_after: 4, entries: [
    gameplay.LootEntry { item: 1, weight: 9, minimum: 2, maximum: 2 }
    gameplay.LootEntry { item: 1, weight: 1, minimum: 3, maximum: 3, rare: true }
] }
let loot = gameplay.LootState.new(table, 77)?
let recipe = gameplay.Recipe { id: 1, inputs: [gameplay.ItemStack { item: 1, quantity: 2 }],
    outputs: [gameplay.ItemStack { item: 2, quantity: 1 }] }
```

A failed move or craft leaves all slots unchanged. A roll advances its own stream. Save the drop for retry if its destination is full.

```blood
if loot.roll(id(19))? is .Some(drop) {
    let _ = stash.try_add(items, drop.id, drop.stack)?
}
let _ = stash.try_move(mut bag, items, id(20), 0, 2)?
let _ = bag.craft(items, id(21), recipe)?
assert bag.count(2) == 1
```

## Quests, currency and XP

Use account zero (`RESERVE`) for issuance and sinks. Every posting has a debit and a credit. A full journal refuses further postings. Budget its capacity for the session. A quest tracks the cause of progress and takes a separate occurrence for its reward.

```blood
let ledger = gameplay.Ledger.new(256)
let quest = gameplay.QuestState.new(gameplay.QuestDef {
    id: 1, title_key: "quest.key", objectives: [gameplay.ObjectiveDef { event_tag: "Item.Crafted", subject: 2 }]
    reward: .Some(gameplay.QuestReward { kind: .Experience, subject: 1, amount: 20 })
}, reg)?
let curve = gameplay.CurveTable { id: 1, kind: .XpToNext, samples: [10, 20, 40] }
let progress = gameplay.Progression.new(curve)?
quest.accept(0, 1, ledger)?
let crafted = reg.lookup("Item.Crafted") ?? tags.TAG_INVALID
let _ = quest.observe(reg, gameplay.QuestSignal { id: id(21), tag: crafted, subject: 2 })?
if quest.claim(mut ledger, id(22))? {
    let reward = ledger.entries()[ledger.entries().len() - 1]
    let _ = progress.gain(reward.id, reward.amount.to_u64())?
}
assert progress.unlocked(gameplay.Unlock { id: 8, level: 2 })?
let _ = ledger.post(gameplay.Posting { id: id(23), from: gameplay.RESERVE, to: 1,
    kind: .Currency, subject: 1, amount: 5, reason: .Loot })?
```

Call `quest.advance(tick)` on quiet ticks for deadlines. Use `curve.at(index)` for clamped integer lookups. A progression curve lists XP costs between successive levels. Option unlocks are the default. Permanent power gates require a nonzero cap of at most 10,000 basis points.

## Spawn pacing

Construct the director once. Each tick pass per-seat intensity, the engagement mask and the number of actors removed. The game resolves returned card IDs to prefabs and reachable positions at its structural barrier.

```blood
let director = gameplay.SpawnDirector.new(gameplay.DirectorDef { base_credits: 10, max_alive: 6 },
    [gameplay.SpawnCard { id: 1, cost: 8 }], 77)?
let spawn = director.step(id(24), gameplay.DirectorInput { intensity: [12, 0, 0, 0] })?
assert spawn.is_some()
```

## Screens and respawn

Implement `RespawnState` on the room data that rewinds. Keep banked inventory and the ledger outside that room when they survive death. The sample uses stable ID 7 for a pickup.

```blood
@derive(Copy)
priv struct Room { hp: u32, pickup: bool }

impl gameplay.RespawnState for Room {
    fn clone_checkpoint(r: Room) -> Room { r }
    fn state_hash(r: Room) -> u64 { core.fnv1a_bool(core.fnv1a_u32(core.FNV1A_OFFSET_BASIS, r.hp), r.pickup) }
    fn restore(mut r: Room, cp: Room) { r = cp }
    fn rebuild(mut r: Room, key: u32) { if key == 7 { r.pickup = true } }
    fn apply_persistent(mut r: Room, key: u32) { if key == 7 { r.pickup = false } }
}
```

Call `begin_step` once before inputs. Supply any in-flight guards, for example `[.SceneTransition]`. Deferred requests remain pending. A respawn restores the snapshot, rebuilds stable IDs in ascending order and reapplies banked facts.

```blood
let room = Room { hp: 100, pickup: true }
let flow = gameplay.Flow.new(gameplay.ScreenEntry { screen: 1 }, room, [7])?
flow.request_checkpoint()
assert flow.begin_step(0, [], room)
flow.push(gameplay.ScreenEntry { screen: 2, pauses_world: true })?
assert !flow.world_advances()
let _ = flow.pop()?
let _ = flow.persist(7)?
room.hp = 0
let _ = flow.respawn(id(25), mut room)?
assert room.hp == 100 && !room.pickup
```

## Replay and tooling

At a settled tick boundary, call `clone_checkpoint()` on each mutable kit and include each `state_hash()` in the world digest. Use `restore(cp)` to reuse storage. Ledger, progression and director restores use `?` to reject mismatched capacities or definitions. Keep the game RNG, sequence allocator and world state alongside these checkpoints. Consume transient pulse and damage outputs before capture.

For data tooling, iterate `gameplay.SCHEMA_KINDS` and call `gameplay.schema_document(kind)?`. The names are `item`, `loot`, `recipe`, `quest` and `curve`. Decode with `std.json.decode<T>` and validate or construct the corresponding runtime type. `gameplay.loot_preview(table, seed, rolls)?` runs the same draw algorithm on an independent stream.
