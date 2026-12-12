#!/usr/bin/env node
'use strict';

const { spawn } = require('node:child_process');
const fs = require('node:fs');
const path = require('node:path');

const packageRoot = path.resolve(__dirname, '..');
const supportedTargets = new Set([
  'darwin/amd64',
  'darwin/arm64',
  'linux/amd64',
  'linux/arm64',
  'win32/amd64',
  'win32/arm64',
]);

function targetArch() {
  switch (process.arch) {
    case 'x64':
      return 'amd64';
    case 'arm64':
      return 'arm64';
    default:
      return process.arch;
  }
}

function target() {
  return `${process.platform}/${targetArch()}`;
}

function binaryPlatform() {
  return process.platform === 'win32' ? 'windows' : process.platform;
}

if (!supportedTargets.has(target())) {
  console.error(`vaws does not provide a native binary for ${process.platform}/${process.arch}.`);
  process.exit(1);
}

const executable = process.platform === 'win32'
  ? `vaws-${binaryPlatform()}-${targetArch()}.exe`
  : `vaws-${binaryPlatform()}-${targetArch()}`;
const binary = path.join(__dirname, 'native', executable);

if (!fs.existsSync(binary)) {
  console.error(`vaws native binary is not installed for ${process.platform}/${process.arch}.`);
  console.error('Reinstall the package, or run npm run build:npm-binaries from a source checkout.');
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
