import assert from 'node:assert/strict';
import { once } from 'node:events';
import test from 'node:test';

import { createAIService } from '../src/http.js';
import { createGenerator } from '../src/providers/chat-completions.js';
import { createFinanceSkill } from '../src/skills/finance/index.js';

test('finance menemukan panduan yang paling relevan dan menyertakan sumber', async () => {
  const finance = await createFinanceSkill();
  const result = await finance({ message: 'Apa itu Safe-to-Spend?' });

  assert.equal(result.mode, 'retrieval');
  assert.equal(result.sources[0].id, 'finance.safe-to-spend');
  assert.match(result.answer, /estimasi pengeluaran per hari/);
});

test('topik panduan baru punya skema stabil, sumber, dan kueri teratas yang tepat', async () => {
  const fs = await import('node:fs/promises');
  const documents = JSON.parse(await fs.readFile(new URL('../knowledge/finance.json', import.meta.url), 'utf8'));
  const expected = new Map([
    ['finance.coverage', ['cakupan runway terhadap sisa hari', 'apa arti coverage keuangan']],
    ['finance.reserve', ['dana cadangan mengurangi dana tersedia', 'apakah dana cadangan otomatis dipindah']],
    ['finance.projected-balance', ['bagaimana proyeksi saldo dihitung', 'apa arti projected balance']],
    ['finance.obligations', ['kewajiban belum dibayar jatuh tempo', 'bagaimana tagihan dicatat saat dilunasi']],
    ['finance.student-saving', ['cara mahasiswa mengatur uang bulanan', 'tips menabung mahasiswa rantau']],
  ]);
  const original = [
    { id: 'finance.available-funds', title: 'Dana tersedia', keywords: 'dana uang saldo cadangan kewajiban tagihan pemasukan pengeluaran available funds', text: 'Dana tersedia adalah saldo awal periode ditambah pemasukan yang diterima, lalu dikurangi pengeluaran, kewajiban belum dibayar yang jatuh tempo sebelum pemasukan berikutnya, dan dana cadangan. Nilai negatif menunjukkan defisit.' },
    { id: 'finance.safe-to-spend', title: 'Safe-to-Spend', keywords: 'safe to spend batas harian belanja pengeluaran aman sisa hari', text: 'Safe-to-Spend adalah estimasi pengeluaran per hari hingga pemasukan berikutnya. Rantau+ membagi dana tersedia dengan sisa hari dan menampilkan nol ketika dana tersedia nol atau defisit.' },
    { id: 'finance.runway', title: 'Financial Runway', keywords: 'runway runway days bertahan ketahanan cukup berapa lama rata rata', text: 'Financial Runway memperkirakan berapa lama dana tersedia akan bertahan jika pola pengeluaran berlanjut. Rantau+ membagi dana tersedia dengan rata-rata pengeluaran harian. Runway belum tersedia ketika belum ada pengeluaran.' },
    { id: 'finance.risk', title: 'Status risiko keuangan', keywords: 'risiko resiko status aman waspada berisiko coverage cakupan', text: 'Rantau+ membandingkan runway dengan sisa hari hingga pemasukan. Cakupan 1 atau lebih berstatus Aman. Cakupan dari 0,8 hingga kurang dari 1 berstatus Waspada. Cakupan di bawah 0,8 atau dana tersedia nol maupun defisit berstatus Berisiko. Jika dana tersedia positif dan pengeluaran belum tercatat, statusnya Belum Cukup Data.' },
  ];
  assert.equal(documents.length, 9);
  assert.equal(new Set(documents.map((document) => document.id)).size, documents.length);
  for (const document of documents) {
    assert.deepEqual(Object.keys(document), ['id', 'title', 'keywords', 'text']);
    for (const value of Object.values(document)) assert.equal(typeof value, 'string');
    assert.ok(Object.values(document).every((value) => value.trim()));
  }
  assert.deepEqual(documents.slice(0, 4), original);
  const added = documents.slice(4);
  assert.deepEqual(added.map(({ id }) => id), [...expected.keys()]);
  for (const document of added) {
    assert.match(document.text, /S[1-4]/);
    const finance = await createFinanceSkill();
    for (const message of expected.get(document.id)) {
      const result = await finance({ message });
      assert.equal(result.sources[0]?.id, document.id, `${document.id}: ${message}`);
    }
  }
});

test('topik lama tetap menjadi hasil teratas untuk kueri sebelumnya', async () => {
  const finance = await createFinanceSkill();
  for (const [message, id] of [
    ['Apa itu Safe-to-Spend?', 'finance.safe-to-spend'],
    ['Jelaskan Financial Runway', 'finance.runway'],
    ['Bagaimana status risiko keuangan?', 'finance.risk'],
    ['Apa arti dana tersedia?', 'finance.available-funds'],
  ]) {
    const result = await finance({ message });
    assert.equal(result.sources[0]?.id, id, message);
  }
});

test('pertanyaan tanpa konteks tidak dikirim ke model', async () => {
  const generate = () => assert.fail('model tidak seharusnya dipanggil');
  const finance = await createFinanceSkill({ generate });
  const result = await finance({ message: 'Apa itu fotosintesis?' });

  assert.equal(result.mode, 'no_context');
  assert.deepEqual(result.sources, []);
});

test('RAG mengirim hasil retrieval ke adapter model', async (t) => {
  for (const [question, id, answer] of [
    ['Jelaskan Financial Runway', 'finance.runway', 'Perkiraan ketahanan dana.'],
    ['Jelaskan proyeksi saldo hingga pemasukan', 'finance.projected-balance', 'Perkiraan berdasarkan catatan.'],
  ]) {
    await t.test(id, async () => {
      const generate = createGenerator(
        { url: 'https://provider.example/v1/chat/completions', model: 'test-model' },
        async (url, request) => {
          assert.equal(url.pathname, '/v1/chat/completions');
          const body = JSON.parse(request.body);
          const prompt = JSON.parse(body.messages[1].content);
          assert.equal(body.model, 'test-model');
          assert.equal(prompt.context[0].id, id);
          assert.equal(prompt.question, question);
          return Response.json({ choices: [{ message: { content: answer } }] });
        },
      );
      const finance = await createFinanceSkill({ generate });
      const result = await finance({ message: question });
      assert.equal(result.mode, 'rag');
      assert.equal(result.answer, answer);
      assert.equal(result.sources[0].id, id);
    });
  }
});

test('kegagalan model menampilkan kutipan dokumen', async () => {
  const finance = await createFinanceSkill({
    generate: async () => { throw new Error('timeout'); },
  });
  for (const [message, id] of [
    ['Financial Runway', 'finance.runway'],
    ['Kewajiban belum dibayar jatuh tempo', 'finance.obligations'],
  ]) {
    const result = await finance({ message });
    assert.equal(result.mode, 'retrieval');
    assert.equal(result.sources[0].id, id);
    assert.ok(result.answer.trim());
  }
});

test('panduan nominal pribadi tetap berisi konsep, bukan hasil hitung akun', async () => {
  const finance = await createFinanceSkill();
  const result = await finance({ message: 'Berapa proyeksi saldo saya jika uang saya Rp1234567?' });
  assert.equal(result.mode, 'retrieval');
  assert.equal(result.sources[0].id, 'finance.projected-balance');
  assert.doesNotMatch(result.answer, /1234567|1[.,]234[.,]567/);
  assert.match(result.answer, /Financial Engine Go/);
});

test('HTTP merutekan finance dan menolak skill yang belum terdaftar', async (t) => {
  const finance = await createFinanceSkill();
  const server = createAIService(new Map([['finance', finance]]));
  t.after(() => server.close());
  server.listen(0, '127.0.0.1');
  await once(server, 'listening');
  const endpoint = `http://127.0.0.1:${server.address().port}/internal/v1/chat`;

  async function chat(payload) {
    return fetch(endpoint, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(payload),
    });
  }

  for (const [message, id] of [
    ['Apa itu Financial Runway?', 'finance.runway'],
    ['Apa arti coverage keuangan?', 'finance.coverage'],
  ]) {
    const ok = await chat({ message });
    assert.equal(ok.status, 200);
    const body = await ok.json();
    assert.equal(body.data.skill, 'finance');
    assert.equal(body.data.sources[0].id, id);
  }

  const unknown = await chat({ skill: 'other', message: 'Pertanyaan' });
  assert.equal(unknown.status, 400);
  assert.equal((await unknown.json()).error.code, 'UNKNOWN_SKILL');
});
