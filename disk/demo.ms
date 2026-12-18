// demo.ms: run the demo scene.  Press Esc to quit.
import "scene"
scene.setup
while not key.pressed("escape")
	scene.update
	yield
end while
key.clear
clear
text.color = color.red
