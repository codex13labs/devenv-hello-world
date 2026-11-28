import { readFile } from 'node:fs/promises';
import { resolve } from 'node:path';
import { describe, expect, it } from 'vitest';

const root = resolve(import.meta.dirname, '../..');

describe('public task contract', () => {
  it('keeps the Docker-host smoke task independent of host pnpm', async () => {
    const taskfile = await readFile(resolve(root, 'Taskfile.yml'), 'utf8');
    const smokeTask = taskfile.match(/ {2}test:smoke:\n(?<body>(?: {4}.*\n)+)/u);

    expect(smokeTask?.groups?.body).toContain('bash scripts/smoke/compose.sh');
    expect(smokeTask?.groups?.body).not.toContain('pnpm');
  });

  it('documents every public task context in machine-readable form', async () => {
    const contract = JSON.parse(
      await readFile(resolve(root, 'docs/command-contract.json'), 'utf8'),
    ) as { commands: { command: string; context: string }[] };
    const commands = new Set(contract.commands.map((entry) => entry.command));

    expect(commands).toContain('task test:smoke');
    expect(commands).toContain('task doctor:report');
    expect(commands).toContain('task compose:down');
    expect(contract.commands.every((entry) => entry.context.length > 0)).toBe(true);
  });
});
