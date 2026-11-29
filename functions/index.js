const { onCall, HttpsError } = require('firebase-functions/v2/https');
const admin = require('firebase-admin');
const { GoogleGenAI } = require('@google/genai');
const { handleGenerateDailyInsight } = require('./src/insight');

exports.generateDailyInsight = onCall(
  { timeoutSeconds: 4 },
  async (request) => {
    if (!admin.apps.length) {
      admin.initializeApp();
    }
    const db = admin.firestore();
    const apiKey = process.env.GEMINI_API_KEY;

    try {
      return await handleGenerateDailyInsight({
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
          const ai = new GoogleGenAI({ apiKey });
          const response = await ai.models.generateContent({
            model: 'gemini-2.5-flash',
            contents: prompt,
            config: { responseMimeType: 'application/json' },
          });
          return JSON.parse(response.text);
        },
      });
    } catch (err) {
      if (err && err.code === 'UNAUTHENTICATED') {
        throw new HttpsError('unauthenticated', err.message);
      }
      if (err && err.code === 'RESOURCE_EXHAUSTED') {
        throw new HttpsError('resource-exhausted', err.message);
      }
      if (err && err.code === 'INVALID_ARGUMENT') {
        throw new HttpsError('invalid-argument', err.message);
      }
      throw new HttpsError('internal', err?.message || 'Insight generation failed');
    }
  }
);
