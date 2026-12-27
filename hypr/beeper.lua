-- omarchy-beeper: start hidden at login, and open without an animation.
o.launch_on_start(os.getenv("HOME") .. "/.local/bin/omarchy-beeper start")
o.window({ class = "^(BeeperTexts|beepertexts|Beeper)$" }, { no_anim = true })
