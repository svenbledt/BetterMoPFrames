#!/usr/bin/env node
// PostToolUse(Edit|Write) gate: runs tools/apilint.lua on an edited addon Lua file
// and blocks when it reads a global not verified to exist in the 5.4.8 client.
import { readFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { relative, resolve, sep } from 'node:path';

const repoRoot = resolve(import.meta.dirname, '..');

let payload;
try { payload = JSON.parse(readFileSync(0, 'utf8')); } catch { process.exit(0); }

const abs = payload?.tool_response?.filePath || payload?.tool_input?.file_path;
if (!abs) process.exit(0);

const rel = relative(repoRoot, resolve(abs)).split(sep).join('/');
if (rel.startsWith('..') || !rel.endsWith('.lua')) process.exit(0);
if (/^(Libs|tests|tools)\//.test(rel)) process.exit(0);

const res = spawnSync(process.env.LUA || 'lua', ['tools/apilint.lua', rel], {
  cwd: repoRoot,
  encoding: 'utf8',
});
if (res.error) {
  process.stdout.write(JSON.stringify({ systemMessage: `apilint skipped: ${res.error.message}` }));
  process.exit(0);
}
if (res.status === 0) process.exit(0);

process.stdout.write(
  JSON.stringify({
    decision: 'block',
    reason: `${res.stdout.trim()}\nSee CLAUDE.md "5.4.8 API discipline" before adding to tools/api548.txt.`,
  }),
);
