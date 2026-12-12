#!/usr/bin/env node
'use strict';

const { spawn } = require('node:child_process');
const fs = require('node:fs');
const path = require('node:path');

const packageRoot = path.resolve(__dirname, '..');
const { binaryName } = require('../scripts/npm/platform.cjs');

let executable;
try {
  executable = binaryName();
} catch (error) {
  console.error(error.message);
  process.exit(1);
}
const binary = path.join(__dirname, 'native', executable);

if (!fs.existsSync(binary)) {
  console.error(`vaws native binary is not installed for ${process.platform}/${process.arch}.`);
  console.error('Run npm rebuild @vaws-jp/vaws, or npm run install:native from a source checkout.');
  process.exit(1);
}

const child = spawn(binary, process.argv.slice(2), {
  stdio: 'inherit',
  env: {
    ...process.env,
    VAWS_HOME: process.env.VAWS_HOME || packageRoot,
  },
});

child.on('error', (err) => {
  console.error(err.message);
  process.exit(1);
});

child.on('exit', (code, signal) => {
  if (signal) {
    process.kill(process.pid, signal);
    return;
  }
  process.exit(code ?? 0);
});
