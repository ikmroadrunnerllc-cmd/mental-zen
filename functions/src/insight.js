const { buildInsightPrompt, PROMPT_VERSION } = require('./prompts/insight_prompt');

const MAX_CALLS_PER_HOUR = 20;
const ONE_HOUR_MS = 60 * 60 * 1000;

function redactPii(text) {
  let out = String(text || '').replace(
    /\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b/g,
    '[email]'
  );
  out = out.replace(
    /\b(?:\+?\d{1,3}[\s.-]?)?\(?\d{3}\)?[\s.-]?\d{3}[\s.-]?\d{4}\b/g,
    '[phone]'
  );
  const starters = new Set([
    'I', 'The', 'A', 'An', 'Today', 'Yesterday', 'My', 'We', 'They', 'He', 'She', 'It',
    'Feeling', 'Felt', 'Had', 'Got', 'Went', 'Woke', 'Finally', 'Enjoyed', 'Hard'
  ]);
  return out.replace(/\b([A-Z][a-z]{2,})\b/g, (word) =>
    starters.has(word) ? word : '[name]'
  );
}

function validateInput(data) {
  if (!data || typeof data !== 'object') {
    throw { code: 'INVALID_ARGUMENT', message: 'Payload is required' };
  }
  const text = typeof data.text === 'string' ? data.text.trim() : '';
  if (!text || text.length > 1000) {
    throw { code: 'INVALID_ARGUMENT', message: 'Text must be 1..1000 characters' };
  }
  const mood = Number(data.mood);
  if (!Number.isInteger(mood) || mood < 1 || mood > 5) {
    throw { code: 'INVALID_ARGUMENT', message: 'Mood must be integer 1..5' };
  }
  const recentHistory = Array.isArray(data.recentHistory)
    ? data.recentHistory.slice(0, 14).map((item) => ({
        date: String(item.date || ''),
        mood: Number(item.mood || 3),
        sentiment: Number(item.sentiment || 0),
      }))
    : [];
  return { text: redactPii(text), mood, recentHistory };
}

function normalizeResponse(raw) {
  const sentiment = Math.max(-1, Math.min(1, Number(raw.sentiment || 0)));
  const topics = Array.isArray(raw.topics)
    ? raw.topics.map((t) => String(t).toLowerCase()).slice(0, 5)
    : ['reflection'];
  const insight = String(raw.insight || '').trim().slice(0, 160);
  const allowedConfidence = new Set(['low', 'medium', 'high']);
  const confidence = allowedConfidence.has(raw.confidence) ? raw.confidence : 'low';
  return { sentiment, topics, insight, confidence, promptVersion: PROMPT_VERSION };
}

async function handleGenerateDailyInsight({ auth, data, checkAndIncrementRateLimit, callModel }) {
  if (!auth || !auth.uid) {
    throw { code: 'UNAUTHENTICATED', message: 'Authentication required' };
  }
  const cleanInput = validateInput(data);
  const allowed = await checkAndIncrementRateLimit(auth.uid, Date.now(), MAX_CALLS_PER_HOUR, ONE_HOUR_MS);
  if (!allowed) {
    throw { code: 'RESOURCE_EXHAUSTED', message: 'Hourly AI insight limit reached (20/hr)' };
  }
  const prompt = buildInsightPrompt(cleanInput);
  const raw = await callModel(prompt);
  return normalizeResponse(raw);
}

module.exports = {
  MAX_CALLS_PER_HOUR,
  redactPii,
  validateInput,
  normalizeResponse,
  handleGenerateDailyInsight,
};
