extends Node
## Put this first in a standalone scene that uses the production mix. Capture
## before the other children install buses or retune the obstruction filters.
var _previous: AudioBusLayout

func _enter_tree() -> void:
    _previous = AudioServer.generate_bus_layout()
    # Work on copies so original effect resources keep their settings and identity.
    AudioServer.set_bus_layout(_previous.duplicate_deep(Resource.DEEP_DUPLICATE_ALL))

func _exit_tree() -> void:
    AudioServer.set_bus_layout(_previous)
    _previous = null
