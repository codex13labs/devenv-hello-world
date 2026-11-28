// SPDX-License-Identifier: MIT
/* global process */

import { readFile } from 'node:fs/promises';
import { resolve } from 'node:path';

const target = resolve(
  process.cwd(),
  process.argv[2] ?? 'labs/01-first-contribution/developer.json',
);
const allowedKeys = ['displayName', 'environment', 'message', 'ready'];
const allowedEnvironments = ['windows-native', 'wsl', 'linux', 'devcontainer'];

let document;
try {
  document = JSON.parse(await readFile(target, 'utf8'));
} catch (error) {
  process.stderr.write(`Invalid or unreadable JSON: ${error.message}\n`);
  process.exit(1);
}

const keys = Object.keys(document).sort();
const valid =
  document !== null &&
  !Array.isArray(document) &&
  JSON.stringify(keys) === JSON.stringify(allowedKeys) &&
  typeof document.displayName === 'string' &&
  document.displayName.trim().length >= 2 &&
  typeof document.message === 'string' &&
  document.message.trim().length >= 2 &&
  allowedEnvironments.includes(document.environment) &&
  typeof document.ready === 'boolean';

if (!valid) {
  process.stderr.write(
    `Unexpected structure. Required keys: ${allowedKeys.join(', ')}; environment: ${allowedEnvironments.join(' | ')}.\n`,
  );
  process.exit(1);
}

process.stdout.write(`Valid first-contribution data: ${target}\n`);
