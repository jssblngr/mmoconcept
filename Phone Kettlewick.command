#!/bin/bash
# Double-click from Finder: the game as an iPhone shows it, in a window, with the mouse for
# a finger (docs/ios.md). For an iPad, run it from Terminal with: pad
exec "$(dirname "$0")/Kettlewick.command" "${1:-phone}"
