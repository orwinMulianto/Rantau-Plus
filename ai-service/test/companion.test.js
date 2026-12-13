import test from 'node:test';
import assert from 'node:assert/strict';
import { createCompletion } from '../src/providers/chat-completions.js';
import { createCompanion, isCurhat } from '../src/skills/companion.js';

test('Ollama receives context and returns a function proposal', async () => {
  const complete = createCompletion({ url: 'http://127.0.0.1:11434/v1/chat/completions', model: 'test' },
    async (url, request) => {
      const { messages, tools } = JSON.parse(request.body);
      assert.equal(url.hostname, '127.0.0.1');
      assert.equal(messages[1].content, 'Aku mau beli kado 50k.');
      assert.equal(messages.at(-1).role, 'user');
      assert.ok(tools.some(t => t.function.name === 'simulate_purchase'));
      return Response.json({ choices: [{ message: { tool_calls: [{ type: 'function',
        function: { name: 'simulate_purchase', arguments: '{"amounts":[50000,25000]}' },
      }] } }] });
    });
  const plan = await createCompanion(complete)({ message: 'Kalau makan 25k juga?',
    history: [{ role: 'user', content: 'Aku mau beli kado 50k.' }] });
  assert.deepEqual(plan, { tool: 'simulate_purchase', arguments: { amounts: [50000, 25000] } });
});

test('companion offers the spending recap without figures of its own', async () => {
  const companion = createCompanion(async ({ messages, tools }) => {
    const recap = tools.find(t => t.function.name === 'spending_recap');
    assert.ok(recap);
    assert.deepEqual(Object.keys(recap.function.parameters.properties), ['category']);
    assert.equal(recap.function.parameters.additionalProperties, false);
    assert.match(messages[0].content, /spending_recap/);
    return { tool_calls: [{ type: 'function', function: { name: 'spending_recap', arguments: '{"category":"Makan"}' } }] };
  });
  assert.deepEqual(await companion({ message: 'Rekap Makan 7 hari' }),
    { tool: 'spending_recap', arguments: { category: 'Makan' } });
});

test('companion answers curhat and rejects unsupported tool or history roles', async () => {
  const companion = createCompanion(async ({ tools }) => {
    assert.equal(tools, undefined);
    return { content: 'Ceritakan saja.' };
  });
  assert.deepEqual(await companion({ message: 'Aku cuma mau cerita.' }), { answer: 'Ceritakan saja.' });
  await assert.rejects(companion({ message: 'halo', history: [{ role: 'system', content: 'x' }] }));
  await assert.rejects(createCompanion(async () => ({
    tool_calls: [{ function: { name: 'unknown', arguments: '{}' } }],
  }))({ message: 'halo' }));
  assert.throws(() => createCompletion({ url: 'http://example.org/v1/chat/completions', model: 'test' }));
});

test('feelings without money talk are curhat', () => {
  for (const message of ['Aku lagi kangen rumah', 'Capek banget kuliah, rasanya pengen pulang aja',
    'Aku ngerasa kesepian di kos', 'Lagi sedih, tadi dimarahin dosen', 'Aku cuma mau cerita.']) {
    assert.equal(isCurhat(message), true, message);
  }
  for (const message of ['Sedih, uangku tinggal 50rb', 'Takut saldo nggak cukup sampai gajian',
    'Capek, cari tempat makan dekat sini', 'Galau mau beli sepatu Rp300.000', 'Ide kado buat ibu dong',
    'Berapa batas belanja hari ini?']) {
    assert.equal(isCurhat(message), false, message);
  }
});

test('curhat gets listening rules and no tools', async () => {
  const companion = createCompanion(async ({ messages, tools }) => {
    assert.equal(tools, undefined);
    assert.match(messages[0].content, /Pesan terakhir pengguna adalah curhat/);
    assert.match(messages[0].content, /satu pertanyaan terbuka/);
    return { content: 'Kangen rumah itu wajar banget. Apa yang paling kamu kangenin?' };
  });
  assert.deepEqual(await companion({ message: 'Aku lagi kangen rumah' }),
    { answer: 'Kangen rumah itu wajar banget. Apa yang paling kamu kangenin?' });
});

test('money worries keep tools and gift ideas stay on request', async () => {
  const companion = createCompanion(async ({ messages, tools }) => {
    assert.ok(tools.some(t => t.function.name === 'financial_summary'));
    assert.doesNotMatch(messages[0].content, /Pesan terakhir pengguna adalah curhat|satu pertanyaan terbuka/);
    assert.match(messages[0].content, /Hanya jika pengguna meminta ide kado/);
    return { tool_calls: [{ type: 'function', function: { name: 'financial_summary', arguments: '{}' } }] };
  });
  assert.deepEqual(await companion({ message: 'Takut saldo nggak cukup sampai gajian' }),
    { tool: 'financial_summary', arguments: {} });
});
