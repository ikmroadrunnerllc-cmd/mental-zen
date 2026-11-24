const { handleGenerateDailyInsight } = require('./src/insight');

exports.generateDailyInsight = async (request) => {
  const { GoogleGenerativeAI } = require('@google/generative-ai');
  const admin = require('firebase-admin');
  if (!admin.apps.length) {
    admin.initializeApp();
  }
  const db = admin.firestore();
  const apiKey = process.env.GEMINI_API_KEY;

  return handleGenerateDailyInsight({
    auth: request.auth,
    data: request.data,
    checkAndIncrementRateLimit: async (uid, nowMs, limit, windowMs) => {
      const ref = db.doc(`users/${uid}/rate_limits/ai_insight`);
      return db.runTransaction(async (tx) => {
        const snap = await tx.get(ref);
        const current = snap.exists ? snap.data() : null;
        if (!current || nowMs - current.windowStartMs >= windowMs) {
          tx.set(ref, { windowStartMs: nowMs, count: 1 });
          return true;
        }
        if (current.count >= limit) {
          return false;
        }
        tx.update(ref, { count: current.count + 1 });
        return true;
      });
    },
    callModel: async (prompt) => {
      if (!apiKey) {
        throw { code: 'FAILED_PRECONDITION', message: 'GEMINI_API_KEY missing' };
      }
      const genAI = new GoogleGenerativeAI(apiKey);
      const model = genAI.getGenerativeModel({
        model: 'gemini-2.5-flash',
        generationConfig: { responseMimeType: 'application/json' },
      });
      const result = await model.generateContent(prompt);
      return JSON.parse(result.response.text());
    },
  });
};
