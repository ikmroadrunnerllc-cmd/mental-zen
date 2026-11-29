const test = require('node:test');
const assert = require('node:assert/strict');

const AUTH_PORT = process.env.AUTH_PORT || '9099';
const FS_PORT = process.env.FS_PORT || '8080';
const AUTH_URL = `http://127.0.0.1:${AUTH_PORT}/identitytoolkit.googleapis.com/v1`;
const FS_URL =
  `http://127.0.0.1:${FS_PORT}/v1/projects/mental-zen-ikm/databases/(default)/documents`;

async function signUp(email) {
  const res = await fetch(`${AUTH_URL}/accounts:signUp?key=fake-api-key`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, password: 'password123', returnSecureToken: true }),
  });
  const data = await res.json();
  return { uid: data.localId, token: data.idToken };
}

test('enforces owner-only Firestore rules across accounts and aiEval', async () => {
  const suffix = Date.now();
  const userA = await signUp(`usera_${suffix}@example.edu`);
  const userB = await signUp(`userb_${suffix}@example.edu`);

  const createRes = await fetch(`${FS_URL}/users/${userA.uid}/entries?documentId=e1`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${userA.token}`,
    },
    body: JSON.stringify({
      fields: {
        mood: { integerValue: '4' },
        text: { stringValue: 'Private journal note for User A' },
      },
    }),
  });
  assert.equal(createRes.status, 200);

  const ownerReadRes = await fetch(`${FS_URL}/users/${userA.uid}/entries/e1`, {
    headers: { Authorization: `Bearer ${userA.token}` },
  });
  assert.equal(ownerReadRes.status, 200);

  const crossReadRes = await fetch(`${FS_URL}/users/${userA.uid}/entries/e1`, {
    headers: { Authorization: `Bearer ${userB.token}` },
  });
  assert.equal(crossReadRes.status, 403);

  const crossWriteRes = await fetch(`${FS_URL}/users/${userA.uid}/entries?documentId=e2`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${userB.token}`,
    },
    body: JSON.stringify({
      fields: { mood: { integerValue: '1' }, text: { stringValue: 'Tamper' } },
    }),
  });
  assert.equal(crossWriteRes.status, 403);

  const unauthReadRes = await fetch(`${FS_URL}/users/${userA.uid}/entries/e1`);
  assert.equal(unauthReadRes.status, 403);

  const aiEvalWriteRes = await fetch(`${FS_URL}/aiEval?documentId=run_${suffix}`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${userA.token}`,
    },
    body: JSON.stringify({
      fields: { accuracy: { doubleValue: 0.99 } },
    }),
  });
  assert.equal(aiEvalWriteRes.status, 403);
});
