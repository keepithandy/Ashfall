extends "res://tests/smoke_verbove_startup.gd"
## Run with --headless --verbose --script res://tests/smoke_verbove_load_diagnostics.gd.
## Reuse the real F2 interruption, return to Verbove and final map switch.

class LoadLog extends Logger:
    const PREFIX := "ASHFALL_STARTUP_RESOURCE_LOAD: "
    var records: Array[String] = []

    func _log_message(message: String, _error: bool) -> void:
        if message.begins_with(PREFIX):
            records.append(message.trim_prefix(PREFIX).strip_edges())

var trace := LoadLog.new()
var switches := 0

func run() -> void:
    if not OS.is_stdout_verbose():
        push_error("Startup diagnostics require --verbose")
        quit(2)
        return
    OS.add_logger(trace)
    await super.run()
    OS.remove_logger(trace)

func wait_ready() -> void:
    await super.wait_ready()
    var expected := [
        ["Verbove canceled", "main_thread"],
        ["Verbove staged"],
        ["main_thread"],
    ]
    var observed := []
    for record in trace.records:
        var fields := record.split(" ms=")
        check(fields.size()==2 and fields[1].is_valid_int() and fields[1].to_int()>=0,
            "Load time in milliseconds for %s" % fields[0])
        observed.append(fields[0])
    check(switches < expected.size() and observed==expected[switches],
        "Switch %d reported %s" % [switches+1, observed])
    switches+=1
    trace.records.clear()
