module main

import os
import internal.command

fn main() {
	command.run(os.args[1..]) or {
		eprintln('vaws: ${err}')
		exit(1)
	}
}
