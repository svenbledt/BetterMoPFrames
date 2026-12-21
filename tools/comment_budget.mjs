// Longest run of consecutive comment lines per file. Ported from trojan_discordlogs
// (tools/comment_budget.mjs) for a Lua tree: `--` lines and `--[[ ]]` blocks.
import { readFileSync } from 'node:fs';
import { execSync } from 'node:child_process';

export const LIMIT = 2;

export const GLOBS = ['*.lua', '**/*.lua', '*.xml', '**/*.xml', 'tools/**/*.mjs'];

// Third-party libraries are kept verbatim so they stay diffable against upstream.
export const EXCLUDE = /(^|\/)(Libs|node_modules|Options\/ForeverUI)\//;

const LUA = /\.lua$/;
const XML = /\.xml$/;

// `---@` LuaLS annotations are type declarations, not prose, so they break a run.
function luaClassifier() {
  let close = null;
  return (l) => {
    if (close) {
      if (l.includes(close)) close = null;
      return true;
    }
    const block = /^\s*--\[(=*)\[/.exec(l);
    if (block) {
      const end = `]${block[1]}]`;
      if (!l.slice(block.index + block[0].length).includes(end)) close = end;
      return true;
    }
    return /^\s*--/.test(l) && !/^\s*---@/.test(l);
  };
}

function cStyleClassifier() {
  let open = false;
  return (l) => {
    if (open) { open = !/\*\//.test(l); return true; }
    if (/^\s*\/\*/.test(l)) { open = !/\*\//.test(l.slice(l.indexOf('/*') + 2)); return true; }
    return /^\s*\/\//.test(l);
  };
}

function xmlClassifier() {
  let open = false;
  return (l) => {
    if (open) { open = !l.includes('-->'); return true; }
    if (/^\s*<!--/.test(l)) { open = !l.slice(l.indexOf('<!--') + 4).includes('-->'); return true; }
    return false;
  };
}

function classifierFor(file) {
  if (LUA.test(file)) return luaClassifier();
  if (XML.test(file)) return xmlClassifier();
  return cStyleClassifier();
}

// A run starting at line 1 is a file header and exempt; everything else is prose
// that must justify its length. A block comment counts for every line it spans.
export function longestRun(text, file = 'x.lua') {
  const lines = text.split(/\r?\n/);
  const isComment = classifierFor(file);
  let run = 0, start = 0, max = 0, at = 0;
  for (let i = 0; i <= lines.length; i++) {
    if (i < lines.length && isComment(lines[i])) {
      if (run === 0) start = i + 1;
      run++;
    } else {
      if (run > max && start > 1) { max = run; at = start; }
      run = 0;
    }
  }
  return { max, at };
}

export function trackedFiles(cwd = process.cwd()) {
  const args = GLOBS.map((g) => `"${g}"`).join(' ');
  const out = execSync(`git ls-files --cached --others --exclude-standard ${args}`, { cwd, encoding: 'utf8' });
  return [...new Set(out.split(/\r?\n/).filter(Boolean))].filter((f) => !EXCLUDE.test(f));
}

export function scan(files, cwd = process.cwd()) {
  const out = {};
  for (const f of files) {
    let text;
    try { text = readFileSync(`${cwd}/${f}`, 'utf8'); } catch { continue; }
    const { max, at } = longestRun(text, f);
    if (max > LIMIT) out[f] = { max, at };
  }
  return out;
}

// Run directly to sweep the whole tree.
if (process.argv[1]?.endsWith('comment_budget.mjs')) {
  const found = scan(trackedFiles());
  const files = Object.entries(found);
  for (const [f, r] of files) console.error(`${f}:${r.at} has a ${r.max}-line comment run`);
  if (files.length) {
    console.error(`\n${files.length} file(s) over budget (limit ${LIMIT}).`);
    process.exit(1);
  }
  console.log('comment budget: clean');
}
