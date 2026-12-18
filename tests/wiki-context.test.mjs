import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, mkdirSync, writeFileSync, rmSync, symlinkSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import plugin from '../scripts/opencode/wiki-context.mjs';

test('server hooks only inject the uniquely mapped local wiki', async t => {
  const root = mkdtempSync(join(tmpdir(), 'wiki test '));
  const config = join(root, 'contexts.json');
  const router = fileURLToPath(new URL('../dot_local/bin/executable_wiki-ctx', import.meta.url));
  const env = { WIKI_CTX_BIN: router, WIKI_CTX_CONFIG: config };
  for (const [key, value] of Object.entries(env)) {
    const old = process.env[key];
    t.after(() => { if (old === undefined) delete process.env[key]; else process.env[key] = old; });
    process.env[key] = value;
  }
  t.after(() => rmSync(root, { recursive: true, force: true }));
  const contexts = {};
  for (const id of ['work', 'personal']) {
    const project = join(root, id + ' project');
    const wiki = join(root, id + ' wiki');
    mkdirSync(project);
    mkdirSync(wiki);
    contexts[id] = { project_dirs: [project], wiki_dir: wiki, wiki_url: 'https://example.invalid/private' };
  }
  const save = () => writeFileSync(config, JSON.stringify({ contexts }));
  const setup = async directory => {
    const hooks = {};
    await plugin.setup({ location: { directory }, session: {
      get: ({ sessionID }) => ({ location: { directory: contexts[sessionID]?.project_dirs[0] } }),
      hook: (name, fn) => { hooks[name] = fn; },
    } });
    return hooks;
  };
  save();
  for (const id of ['work', 'personal']) {
    const hooks = await setup(contexts[id].project_dirs[0]);
    for (const name of ['context', 'compaction']) {
      const event = { sessionID: id, system: [] };
      await hooks[name](event);
      assert.equal(event.system.length, 1);
      assert.ok(event.system[0].text.includes(contexts[id].wiki_dir));
      assert.ok(!event.system[0].text.includes(contexts[id === 'work' ? 'personal' : 'work'].wiki_dir));
      assert.doesNotMatch(event.system[0].text, /example\.invalid/);
      for (const sessionID of [undefined, 'unknown', id === 'work' ? 'personal' : 'work']) {
        const other = { sessionID, system: [] };
        await hooks[name](other);
        assert.deepEqual(other.system, []);
      }
    }
  }
  assert.deepEqual(await setup(root), {});
  assert.deepEqual(await setup(undefined), {});
  const work = contexts.work.project_dirs[0];
  const previous = await setup(work);
  contexts.personal.project_dirs.push(work);
  save();
  assert.deepEqual(await setup(work), {});
  const event = { sessionID: 'work', system: [] };
  await previous.context(event);
  assert.deepEqual(event.system, []);
  contexts.personal.project_dirs.pop();
  contexts.work.wiki_dir = contexts.personal.wiki_dir;
  save();
  assert.deepEqual(await setup(work), {});
  const alias = join(root, 'wiki alias');
  symlinkSync(contexts.personal.wiki_dir, alias, process.platform === 'win32' ? 'junction' : 'dir');
  contexts.work.wiki_dir = alias;
  save();
  assert.deepEqual(await setup(work), {});
  contexts.work.wiki_dir = '';
  save();
  assert.deepEqual(await setup(work), {});
  writeFileSync(config, 'bad json');
  assert.deepEqual(await setup(work), {});
});
