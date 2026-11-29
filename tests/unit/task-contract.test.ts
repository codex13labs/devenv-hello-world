import { execFileSync, spawnSync } from 'node:child_process';
import { mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { resolve } from 'node:path';
import { afterEach, describe, expect, it } from 'vitest';

const root = resolve(import.meta.dirname, '../..');
const temporaryDirectories: string[] = [];

afterEach(async () => {
  await Promise.all(
    temporaryDirectories.splice(0).map((path) => rm(path, { recursive: true })),
  );
});

describe('public task contract', () => {
  it('keeps the Docker-host smoke task independent of host pnpm', async () => {
    const taskfile = await readFile(resolve(root, 'Taskfile.yml'), 'utf8');
    const smokeTask = taskfile.match(/ {2}test:smoke:\n(?<body>(?: {4}.*\n)+)/u);

    expect(smokeTask?.groups?.body).toContain('bash scripts/smoke/compose.sh');
    expect(smokeTask?.groups?.body).not.toContain('pnpm');
  });

  it('documents every public task context in machine-readable form', async () => {
    const taskfile = await readFile(resolve(root, 'Taskfile.yml'), 'utf8');
    const documentation = await readFile(
      resolve(root, 'docs/command-contract.md'),
      'utf8',
    );
    const contract = JSON.parse(
      await readFile(resolve(root, 'docs/command-contract.json'), 'utf8'),
    ) as { commands: { command: string; context: string }[] };
    const commands = new Set(contract.commands.map((entry) => entry.command));

    expect(commands).toContain('task test:smoke');
    expect(commands).toContain('task lab:validate');
    expect(commands).toContain('task doctor:report');
    expect(commands).toContain('task compose:config');
    expect(commands).toContain('task compose:down');
    expect(contract.commands.every((entry) => entry.context.length > 0)).toBe(true);
    for (const entry of contract.commands) {
      const taskName = entry.command.replace(/^task /u, '');
      expect(taskfile).toContain(`  ${taskName}:`);
      expect(documentation).toContain(`\`${entry.command}\``);
    }
  });

  it('validates the first-contribution structure without Python', async () => {
    const directory = await mkdtemp(resolve(tmpdir(), 'devenv-lab-contract-'));
    temporaryDirectories.push(directory);
    const validPath = resolve(directory, 'valid.json');
    const invalidPath = resolve(directory, 'invalid.json');
    await writeFile(
      validPath,
      JSON.stringify({
        displayName: 'Sample Learner',
        message: 'The environment works.',
        environment: 'devcontainer',
        ready: true,
      }),
    );
    await writeFile(invalidPath, JSON.stringify({ displayName: 'Sample Learner' }));

    expect(() =>
      execFileSync(
        'node',
        ['scripts/labs/validate-first-contribution.mjs', validPath],
        {
          cwd: root,
        },
      ),
    ).not.toThrow();
    expect(
      spawnSync('node', ['scripts/labs/validate-first-contribution.mjs', invalidPath], {
        cwd: root,
      }).status,
    ).toBe(1);
  });
});
