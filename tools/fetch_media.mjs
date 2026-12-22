// Copies every file listed in tools/media_manifest.txt from a shallow clone of its
// source addon (kept in the git-ignored reference/) into Media/. Fails on a missing source.
import { copyFileSync, existsSync, mkdirSync, readFileSync } from 'node:fs';
import { execFileSync } from 'node:child_process';
import { dirname, resolve } from 'node:path';

const root = resolve(import.meta.dirname, '..');

const SOURCES = {
  dfui: { dir: 'reference/WoW-DragonflightUI', url: 'https://github.com/Karl-HeinzSchneider/WoW-DragonflightUI.git' },
  dragonui: { dir: 'reference/DragonUI', url: 'https://github.com/NeticSoul/DragonUI.git' },
};

function ensureClone(source) {
  const dir = resolve(root, source.dir);
  if (!existsSync(dir)) execFileSync('git', ['clone', '--depth', '1', source.url, dir], { stdio: 'inherit' });
  return dir;
}

const lines = readFileSync(resolve(root, 'tools/media_manifest.txt'), 'utf8').split(/\r?\n/);
const missing = [];
let copied = 0;
for (const raw of lines) {
  const line = raw.replace(/#.*$/, '').trim();
  if (!line) continue;
  const m = /^(\w+):(\S+)\s*->\s*(\S+)$/.exec(line);
  // Retail art comes out of a local install, not a clone: tools/extract_retail.ps1.
  if (m && m[1] === 'retail') continue;
  if (!m || !SOURCES[m[1]]) throw new Error(`bad manifest line: ${raw}`);
  const src = resolve(ensureClone(SOURCES[m[1]]), m[2]);
  const dst = resolve(root, 'Media', m[3]);
  if (!existsSync(src)) { missing.push(`${m[1]}:${m[2]}`); continue; }
  mkdirSync(dirname(dst), { recursive: true });
  copyFileSync(src, dst);
  copied++;
}

if (missing.length) {
  console.error(`missing sources:\n  ${missing.join('\n  ')}`);
  process.exit(1);
}
console.log(`fetch_media: copied ${copied} file(s)`);
