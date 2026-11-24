const test = require('node:test');
const assert = require('node:assert/strict');
const {
  MAX_CALLS_PER_HOUR,
  redactPii,
  validateInput,
  handleGenerateDailyInsight,
} = require('../src/insight');

test('rejects unauthenticated caller', async () => {
  await assert.rejects(
    () =>
      handleGenerateDailyInsight({
        auth: null,
        data: { text: 'hello', mood: 3, recentHistory: [] },
        checkAndIncrementRateLimit: async () => true,
        callModel: async () => ({}),
      }),
    (err) => err.code === 'UNAUTHENTICATED'
  );
});

test('enforces rate limit at 20 calls per hour', async () => {
  let count = MAX_CALLS_PER_HOUR;
  await assert.rejects(
    () =>
      handleGenerateDailyInsight({
        auth: { uid: 'u1' },
        data: { text: 'Feeling calm today', mood: 4, recentHistory: [] },
        checkAndIncrementRateLimit: async () => count < MAX_CALLS_PER_HOUR,
        callModel: async () => ({}),
      }),
    (err) => err.code === 'RESOURCE_EXHAUSTED'
  );
});

test('redacts capitalized names and emails and clamps response', async () => {
  const cleaned = redactPii('Talked with Sarah at test@example.com');
  assert.equal(cleaned.includes('Sarah'), false);
  assert.equal(cleaned.includes('test@example.com'), false);

  const valid = validateInput({ text: 'Good day', mood: 5, recentHistory: [] });
  assert.equal(valid.mood, 5);

  const res = await handleGenerateDailyInsight({
    auth: { uid: 'u1' },
    data: { text: 'Good day studying', mood: 5, recentHistory: [] },
    checkAndIncrementRateLimit: async () => true,
    callModel: async () => ({
      sentiment: 1.8,
      topics: ['academics', 'sleep', 'health', 'work', 'mindfulness', 'extra'],
      insight: 'x'.repeat(200),
      confidence: 'high',
    }),
  });

  assert.equal(res.sentiment, 1);
  assert.equal(res.topics.length, 5);
  assert.equal(res.insight.length, 160);
  assert.equal(res.confidence, 'high');
});
