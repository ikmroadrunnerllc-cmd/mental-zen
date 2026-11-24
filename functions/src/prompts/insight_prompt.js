const PROMPT_VERSION = '1.0.0';

function buildInsightPrompt({ text, mood, recentHistory }) {
  const historySummary = Array.isArray(recentHistory)
    ? recentHistory
        .slice(0, 14)
        .map((d) => `${d.date}: mood=${d.mood}, sentiment=${d.sentiment}`)
        .join('; ')
    : '';

  return [
    `Prompt-Version: ${PROMPT_VERSION}`,
    'You are a supportive mood journal reflection assistant.',
    'Return strict JSON with keys: sentiment (-1.0 to 1.0), topics (max 5 lowercase strings), insight (<=160 chars, actionable and non-judgmental), confidence ("low"|"medium"|"high").',
    `Current mood (1-5): ${mood}`,
    `Recent 14-day numeric summary: ${historySummary || 'none'}`,
    `Sanitized entry text: ${text}`,
  ].join('\n');
}

module.exports = {
  PROMPT_VERSION,
  buildInsightPrompt,
};
