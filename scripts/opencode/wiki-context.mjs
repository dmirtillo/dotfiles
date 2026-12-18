import { execFile } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { promisify } from 'node:util';

const run = promisify(execFile);
const windows = process.platform === 'win32';

async function resolveWiki(directory) {
  if (!directory || !path.isAbsolute(directory)) return null;
  const config = path.join(process.env.XDG_CONFIG_HOME || path.join(os.homedir(), '.config'), 'opencode');
  const router = process.env.WIKI_CTX_BIN || (windows
    ? path.join(config, 'wiki-ctx.py') : path.join(os.homedir(), '.local', 'bin', 'wiki-ctx'));
  const args = ['--json', directory];
  try {
    const { stdout } = await run(windows ? 'python.exe' : router, windows ? ['-I', router, ...args] : args, {
      timeout: 3000, windowsHide: true, encoding: 'utf8',
      env: { ...process.env, WIKI_CTX_CONFIG: process.env.WIKI_CTX_CONFIG || path.join(config, 'memory-contexts.json') },
    });
    const { context, wiki_dir: wiki } = JSON.parse(stdout);
    if (!['work', 'personal'].includes(context) || !wiki || !path.isAbsolute(wiki)) return null;
    if (!fs.statSync(wiki).isDirectory()) return null;
    return { context, wiki, real: fs.realpathSync(wiki) };
  } catch {
    // No context on timeout, conflicting remotes, ambiguous roots or unavailable wiki.
    return null;
  }
}

function note({ context, wiki, real }) {
  const search = fs.existsSync(path.join(wiki, '.wiki', 'scripts', 'search.py'));
  return [
    '[Active Context Wiki]',
    `- Context: ${context} (isolated; never access the opposite context)`,
    `- Wiki Dir: ${wiki}${wiki === real ? '' : ` (realpath: ${real})`}`,
    '- Follow AGENTS.md and WIKI.md if present. Never write secrets.',
    search ? `- Search from Wiki Dir with ${windows ? 'python' : 'python3'} .wiki/scripts/search.py "<terms>" -k 8.`
      : '- Search Wiki Dir with grep/glob before investigating prior decisions.',
    '- After non-trivial work, update the active wiki, including both human and knowledge layers when present, and run its checks.',
  ].join('\n');
}

export default {
  id: 'wiki-context',
  async setup(ctx) {
    const directory = ctx.location?.directory;
    const initial = await resolveWiki(directory);
    if (!initial) return;
    const inject = async event => {
      if (!event.sessionID || !Array.isArray(event.system)) return;
      // A shared server may receive events after the session moved to another project.
      try {
        const session = await ctx.session.get({ sessionID: event.sessionID });
        if (session?.location?.directory !== directory) return;
      } catch {
        return;
      }
      const current = await resolveWiki(directory);
      if (!current || current.context !== initial.context || current.real !== initial.real) return;
      if (event.system.some(part => part?.text?.startsWith('[Active Context Wiki]'))) return;
      event.system.push({ type: 'text', text: note(current) });
    };
    await ctx.session.hook('context', inject);
    await ctx.session.hook('compaction', inject);
  },
};
