'use strict';

function binaryName(platform = process.platform, arch = process.arch) {
  if (!['darwin', 'linux', 'win32'].includes(platform) || !['x64', 'arm64'].includes(arch)) {
    throw new Error(`unsupported platform/architecture: ${platform}/${arch}`);
  }
  const os = platform === 'win32' ? 'windows' : platform;
  const cpu = arch === 'x64' ? 'amd64' : arch;
  return `vaws-${os}-${cpu}${platform === 'win32' ? '.exe' : ''}`;
}

module.exports = { binaryName };
