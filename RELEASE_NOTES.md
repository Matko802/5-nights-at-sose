# v0.1.9

Lower CPU cost per frame with no visual or gameplay changes.

- The player, Watok, Stefos and the hall figure now disable their physics tick whenever they are idle or hidden. The player only ticks while look is enabled, and each monster only ticks while it has work to do.
- The hall figure runs on the 30 Hz physics tick with interpolated movement, and its step and resume timers fire on physics frames instead of idle frames.
- Flashlight cone checks now use dot-product thresholds and squared distances instead of per-sample angle and square-root work in all three monster scripts.
- Monster alpha and visibility writes only happen when they change, so hidden sprites stop touching their material state every tick.
- The flashlight beam skips redundant light-energy and visibility writes while the battery is healthy.
- Map hitboxes are cached after the first scan, so the two navigation builders no longer walk the entire map twice at startup.
- All quality settings remain available and adjustable on phones and desktop.
