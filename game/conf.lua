-- Caribbean Age of Sail - LÖVE2D Configuration
function love.conf(t)
    t.identity = "caribbean-age-of-sail"
    t.version = "11.4"
    t.title = "Caribbean Age of Sail v1.0"
    t.window.width = 1280
    t.window.height = 720
    t.window.minwidth = 960
    t.window.minheight = 540
    t.window.resizable = true
    t.window.vsync = 1

    t.modules.joystick = false
    t.modules.physics = false
    t.modules.video = false
end
