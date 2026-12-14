'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');

const packageRoot = path.resolve(__dirname, '../../../../');
const packageJson = JSON.parse(fs.readFileSync(path.join(packageRoot, 'package.json'), 'utf8'));

test('npm exposes the vaws launcher through the package bin mapping', () => {
  assert.equal(packageJson.bin.vaws, './bin/vaws.cjs');

  const launcher = path.join(packageRoot, packageJson.bin.vaws);
  assert.equal(fs.statSync(launcher).isFile(), true);
  assert.match(fs.readFileSync(launcher, 'utf8').split(/\r?\n/, 1)[0], /^#!\/usr\/bin\/env node$/);
});
