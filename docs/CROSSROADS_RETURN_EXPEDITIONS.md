> [Crossroads archive](archive/crossroads/README.md) · Development closed. Earlier priorities and pending checks are historical.

# Crossroads return expeditions

Design proposal for the [South Road safehouse](CROSSROADS_SAFEHOUSE.md). Prototype the workshop key first. The question for a two-run playtest is whether a player who reaches extraction can already name somewhere they want to go next.

## The workshop key

Let the player pass a recognizable locked workshop on the way into the village. Farther along, a stamped workshop key gives them a choice between doubling back with their current supplies and carrying it home. A successful return puts the key on a labeled hook by the safehouse door. The player can take it down before deploying. Show the empty hook while the key is out. Opening the workshop should leave the door unlocked on later visits.

Walk this across two runs with a restart between them. Check that the player can identify the right building from the key, retrieve it from the hook, and open the door. If a carried key is lost before opening the workshop, give the player another chance to find it. A banked key or an unlocked door should survive a failed expedition.

## The kitchen radio

Place an optional portable radio where it can be spotted through a kitchen window on the way home. Once recovered, the owner can sell it or install it on the safehouse shelf. Let the player see its price and try tuning it before committing to either use. A short transmission mentions pump parts on the porch with the blue tarp. Players who explore that porch can discover the parts before hearing the broadcast. Selling the radio gives up a clue while keeping the destination accessible.

## The rear gate

When the hostile brushes the loose gate, let it knock twice. From inside the kitchen the player can glimpse movement through the fence. On a later approach from outside, the same sound should let them judge where the hostile just passed. Test whether someone hearing the knocks for the second time chooses to wait, retreat or take the road. Reserve the double knock for actual movement at that gate.

## The return desk

Show the extraction payout, the items deposited and the new balance as separate entries. Show sale proceeds when the player trades. On the following trip, use the stretch from a recognizable porch to the extraction turnoff to judge whether the field harness changes where a player stops to rest. For the ration kit, observe whether a longer salvage detour saves a supply. Use those observations to decide whether either price or effect needs tuning.

## Implemented return milestone — workshop reserve

The first durably successful recovery authorizes the mechanic's tool case reserve on future expeditions, derived from the existing persisted completed count. It is reached from the physical tool-case search panel, with a separate stock ledger of radio components, circuit board and bearing. Stock is finite during a run and resets on a subsequent authorized run. Failure does not revoke previous authorization. Items use existing mass, trade and recovery rules. No new save fields, physical lock/key, or workshop-door changes yet; this is an initial return incentive, not the full key proposal. Runtime acceptance pending.
