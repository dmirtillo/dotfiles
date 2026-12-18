import { existsSync } from 'node:fs';
import { homedir } from 'node:os';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';

export default {
  id: 'ecc-hooks',
  async setup(ctx) {
    const entry = join(homedir(), '.local/share/ecc/.opencode/dist/index.js');
    if (!existsSync(entry)) return;
    const { default: ecc } = await import(pathToFileURL(entry).href);
    // Preserve OpenCode's permission decisions, including restricted work/personal reads.
    const { location, tool, session, shell, event } = ctx;
    return ecc.setup({ location, tool, session, shell, event });
  },
};
