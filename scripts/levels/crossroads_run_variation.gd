extends RefCounted
## D12: derive run-local variation from the already durable started counter.
## No profile migration, mid-run reroll, persistent RNG state or new stock.
static func director_seed(run_number: int) -> int:
    return clampi(run_number,1,1000000)*73939+11011

static func ambient_seed(run_number: int) -> int:
    return clampi(run_number,1,1000000)*104729+29009

static func patrol_start(run_number: int) -> int:
    return posmod(maxi(1,run_number)-1,3)

static func patrol_direction(run_number: int) -> int:
    return -1 if posmod(maxi(1,run_number)-1,2)==1 else 1

static func document_text(id: String,base_text: String,run_number: int) -> String:
    # Existing physical notes remain at fixed locations; only optional marginal
    # observations vary. Run one and all non-active reads retain D07 wording.
    if run_number<=1:
        return base_text
    var variant := posmod(run_number-1,3)
    if id=="clue_dread_departure":
        if variant==1:
            return base_text+"\nMargin: A spare key was found on the seat. Nobody claimed it."
        if variant==2:
            return base_text+"\nMargin: The return column was filled in before the departure."
    elif id=="clue_dread_roll_call":
        if variant==1:
            return base_text+"\nMargin: Someone has drawn a second tally beside the first."
        if variant==2:
            return base_text+"\nMargin: The same initials appear in two different rows."
    return base_text
