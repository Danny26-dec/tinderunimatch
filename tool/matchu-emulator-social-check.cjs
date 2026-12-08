const crypto = require('node:crypto');
const { initializeApp } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore } = require('firebase-admin/firestore');

const projectId = 'demo-matchu';
const authHost = '127.0.0.1:9099';
const firestoreHost = '127.0.0.1:8080';
const backend = 'http://127.0.0.1:8788';
const webKey = 'fake-api-key';
const studentEmails = [
  'usuario@matchu.test',
  ...Array.from({ length: 7 }, (_, i) => `usuario${String(i + 2).padStart(2, '0')}@matchu.test`),
];
const studentPassword = 'MatchU-QA-Usuario-2026!';
const adminEmail = 'admin@matchu.test';
const adminPassword = 'MatchU-QA-Admin-2026!';

if (process.env.MATCHU_ENV !== 'emulator' ||
    process.env.FIREBASE_AUTH_EMULATOR_HOST !== authHost ||
    process.env.FIRESTORE_EMULATOR_HOST !== firestoreHost) {
  console.error('Refusing social QA: expected only the local demo-matchu emulators.');
  process.exit(1);
}

const pairId = (a, b) => crypto.createHash('sha256')
  .update(JSON.stringify([a, b].sort()))
  .digest('hex');

async function main() {
  const healthResponse = await fetch(`${backend}/healthz`);
  const health = await healthResponse.json();
  if (!healthResponse.ok || health.project !== projectId || health.status !== 'ok') {
    throw new Error('Local backend did not confirm demo-matchu.');
  }

  const app = initializeApp({ projectId });
  const auth = getAuth(app);
  const db = getFirestore(app);
  try {
    const accounts = await Promise.all([
      ...studentEmails.map(email => auth.getUserByEmail(email)),
      auth.getUserByEmail(adminEmail),
    ]);
    const students = accounts.slice(0, 8).map(user => user.uid);
    const adminUid = accounts[8].uid;
    if (accounts.some(user => !user.emailVerified || user.disabled)) {
      throw new Error('Every QA account must be enabled and email-verified.');
    }

    await resetQaSocialData(db, students);
    const tokens = new Map();
    for (const email of studentEmails) {
      tokens.set(email, await signIn(email, studentPassword));
    }
    tokens.set(adminEmail, await signIn(adminEmail, adminPassword));

    const uidFor = index => students[index];
    const emailFor = index => studentEmails[index];
    const call = (email, path, body = {}, expectedStatus = 200) =>
      backendCall(tokens.get(email), path, body, expectedStatus);

    for (const email of [...studentEmails, adminEmail]) {
      await call(email, '/session');
    }
    const discovered = await call(emailFor(0), '/social/discover');
    if (discovered.items.length !== 7 || discovered.items.some(item => item.email || item.dob)) {
      throw new Error('Discover did not return seven public QA profiles without private fields.');
    }

    const pass = await call(emailFor(0), '/social/vote', { uid: uidFor(1), kind: 'pass' });
    const afterPass = await call(emailFor(0), '/social/discover');
    if (pass.matched || afterPass.items.some(item => item.uid === uidFor(1))) {
      throw new Error('PASS did not persist or remove the candidate.');
    }

    const before = await call(adminEmail, '/admin/stage2/dashboard');
    const firstPair = [uidFor(2), uidFor(3)];
    const secondPair = [uidFor(4), uidFor(5)];
    const matches = [];
    for (const [a, b] of [firstPair, secondPair]) {
      const firstLike = await call(emailFor(students.indexOf(a)), '/social/vote', {
        uid: b,
        kind: 'like',
      });
      const reciprocal = await call(emailFor(students.indexOf(b)), '/social/vote', {
        uid: a,
        kind: 'like',
      });
      if (firstLike.matched || firstLike.pending !== true || reciprocal.matched !== true ||
          !reciprocal.matchId) {
        throw new Error('Reciprocal likes did not create exactly one Match.');
      }
      const retry = await call(emailFor(students.indexOf(b)), '/social/vote', {
        uid: a,
        kind: 'like',
      });
      if (retry.existing !== true || retry.matched === true) {
        throw new Error('Repeated vote did not remain idempotent.');
      }
      matches.push(reciprocal.matchId);
    }

    const requestIds = [
      ['qa_message_pair_01_sender_a', 'qa_message_pair_01_sender_b'],
      ['qa_message_pair_02_sender_a', 'qa_message_pair_02_sender_b'],
    ];
    for (let pairIndex = 0; pairIndex < matches.length; pairIndex++) {
      const [a, b] = pairIndex === 0 ? firstPair : secondPair;
      const [requestA, requestB] = requestIds[pairIndex];
      const first = {
        matchId: matches[pairIndex],
        requestId: requestA,
        text: `Mensaje QA pareja ${pairIndex + 1}, participante A.`,
      };
      const reply = {
        matchId: matches[pairIndex],
        requestId: requestB,
        text: `Respuesta QA pareja ${pairIndex + 1}, participante B.`,
      };
      await call(emailFor(students.indexOf(a)), '/social/message', first);
      const retry = await call(emailFor(students.indexOf(a)), '/social/message', first);
      await call(emailFor(students.indexOf(b)), '/social/message', reply);
      if (retry.existing !== true) throw new Error('Repeated message was not idempotent.');
    }

    const denied = await call(emailFor(6), '/social/message', {
      matchId: matches[0],
      requestId: 'qa_message_unauthorized_01',
      text: 'Este intento debe ser denegado.',
    }, 403);
    if (denied.error !== 'Chat no disponible.') {
      throw new Error('Unexpected unauthorized chat response.');
    }
    await call(emailFor(6), '/admin/stage2/dashboard', {}, 403);

    const pairRows = await Promise.all(matches.map(id => db.doc(`matches/${id}`).get()));
    const messageCounts = await Promise.all(matches.map(async id =>
      (await db.collection(`matches/${id}/messages`).get()).size));
    const matchNotices = await Promise.all(matches.flatMap((id, pairIndex) =>
      (pairIndex === 0 ? firstPair : secondPair).map(uid =>
        db.doc(`notifications/match_${id}_${uid}`).get())));
    const privateRead = await verifyFirestoreIsolation({
      db,
      studentEmails,
      students,
      tokens,
      matches,
      firstPair,
    });

    const after = await call(adminEmail, '/admin/stage2/dashboard');
    const statsDelta = {
      matches: after.counts.matches - before.counts.matches,
      messages: after.counts.messages - before.counts.messages,
      overviewMatches: after.overview.matches - before.overview.matches,
      overviewMessages: after.overview.messages - before.overview.messages,
      conversations: after.overview.withConversation - before.overview.withConversation,
    };
    if (pairRows.some(snapshot => !snapshot.get('active')) ||
        messageCounts.some(count => count !== 2) ||
        matchNotices.some(snapshot => !snapshot.exists) ||
        Object.values(statsDelta).some((count, i) => count !== [2, 4, 2, 4, 2][i]) ||
        !privateRead.ownerOnlyMessages || !privateRead.ownerOnlyPrivateAccounts ||
        !privateRead.recipientOnlyNotifications) {
      throw new Error('Social isolation, unique messages, notifications or admin metrics did not match expectations.');
    }

    console.log(JSON.stringify({
      environment: projectId,
      accounts: { verifiedStudents: students.length, administrators: 1 },
      discover: { status: 200, visibleProfiles: discovered.items.length, privateFieldsOmitted: true },
      pass: { stored: true, excludedFromNextDiscover: true, matchCreated: false },
      reciprocalMatch: { pairs: pairRows.length, duplicateVoteCreatedExtraMatch: false },
      chats: { separatePairs: matches.length, messagesPerPair: messageCounts, retryDuplicated: false },
      notifications: { matchPerParticipant: matchNotices.every(x => x.exists), isolated: privateRead.recipientOnlyNotifications },
      authorization: { outsiderMessageDenied: true, outsiderAdminDenied: true, firestoreIsolation: privateRead },
      adminStatsDelta: statsDelta,
      cloudinaryCalled: false,
    }, null, 2));
  } finally {
    await app.delete();
  }
}

async function signIn(email, password) {
  const response = await fetch(
    `http://${authHost}/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${webKey}`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email, password, returnSecureToken: true }),
    },
  );
  const result = await response.json();
  if (!response.ok || typeof result.idToken !== 'string') {
    throw new Error(`Auth emulator sign-in failed with HTTP ${response.status}.`);
  }
  return result.idToken;
}

async function backendCall(token, path, body, expectedStatus = 200) {
  const response = await fetch(`${backend}${path}`, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${token}`,
      'Content-Type': 'application/json',
      Origin: 'http://localhost:64091',
    },
    body: JSON.stringify(body),
  });
  let result = {};
  try { result = await response.json(); } catch { /* No response body needed for status checks. */ }
  if (response.status !== expectedStatus) {
    throw new Error(`${path} returned HTTP ${response.status}; expected ${expectedStatus}.`);
  }
  return result;
}

async function resetQaSocialData(db, students) {
  const deletes = [];
  for (let i = 0; i < students.length; i++) {
    const uid = students[i];
    const notices = await db.collection('notifications').where('recipientUid', '==', uid).get();
    deletes.push(...notices.docs.map(doc => doc.ref));
    await db.doc(`preferences/${uid}`).delete();
    await db.doc(`notificationPreferences/${uid}`).delete();
    for (let j = i + 1; j < students.length; j++) {
      const pair = pairId(uid, students[j]);
      const messages = await db.collection(`matches/${pair}/messages`).get();
      deletes.push(...messages.docs.map(doc => doc.ref));
      deletes.push(
        db.doc(`matches/${pair}`),
        db.doc(`socialBlocks/${pair}`),
        db.doc(`votes/${uid}/targets/${students[j]}`),
        db.doc(`votes/${students[j]}/targets/${uid}`),
        db.doc(`interactionEvents/${pair}_${uid}`),
        db.doc(`interactionEvents/${pair}_${students[j]}`),
        db.doc(`messageEvents/${pair}_qa_message_pair_01_sender_a`),
        db.doc(`messageEvents/${pair}_qa_message_pair_01_sender_b`),
        db.doc(`messageEvents/${pair}_qa_message_pair_02_sender_a`),
        db.doc(`messageEvents/${pair}_qa_message_pair_02_sender_b`),
        db.doc(`chatUnread/${uid}/conversations/${pair}`),
        db.doc(`chatUnread/${students[j]}/conversations/${pair}`),
        db.doc(`matchCelebrations/${uid}/pending/${pair}`),
        db.doc(`matchCelebrations/${students[j]}/pending/${pair}`),
      );
    }
  }
  for (let i = 0; i < deletes.length; i += 400) {
    const batch = db.batch();
    for (const ref of deletes.slice(i, i + 400)) batch.delete(ref);
    await batch.commit();
  }
}

async function verifyFirestoreIsolation({ db, studentEmails, students, tokens, matches, firstPair }) {
  const base = `http://${firestoreHost}/v1/projects/${projectId}/databases/(default)/documents`;
  const runQuery = async (email, parentPath, collectionName, field, value) => {
    const response = await fetch(`${base}${parentPath ? `/${parentPath}` : ''}:runQuery`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${tokens.get(email)}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ structuredQuery: {
        from: [{ collectionId: collectionName }],
        limit: 50,
        where: { fieldFilter: {
          field: { fieldPath: field },
          op: 'EQUAL',
          value: { stringValue: value },
        } },
      } }),
    });
    return { status: response.status, rows: response.ok ? (await response.json()).filter(row => row.document) : [] };
  };
  const ownerMatches = await firestoreArrayQuery(base, tokens.get(studentEmails[2]), students[2]);
  const otherMatches = await firestoreArrayQuery(base, tokens.get(studentEmails[4]), students[4]);
  const outsiderMatches = await firestoreArrayQuery(base, tokens.get(studentEmails[6]), students[6]);
  const ownerMessages = await runQuery(studentEmails[2], `matches/${matches[0]}`, 'messages', 'senderUid', students[2]);
  const recipientNotices = await runQuery(studentEmails[3], '', 'notifications', 'recipientUid', students[3]);
  const outsiderNotices = await runQuery(studentEmails[6], '', 'notifications', 'recipientUid', students[6]);

  const ownPrivate = await fetch(`${base}/users/${students[3]}`, {
    headers: { Authorization: `Bearer ${tokens.get(studentEmails[2])}` },
  });
  const foreignMessageId = 'qa_message_pair_01_sender_a';
  const foreignMessage = await fetch(`${base}/matches/${matches[0]}/messages/${foreignMessageId}`, {
    headers: { Authorization: `Bearer ${tokens.get(studentEmails[6])}` },
  });
  if (ownerMatches.status !== 200 || otherMatches.status !== 200 || outsiderMatches.status !== 200 ||
      ownerMatches.rows.length !== 1 || otherMatches.rows.length !== 1 || outsiderMatches.rows.length !== 0 ||
      ownerMessages.status !== 200 || ownerMessages.rows.length !== 1 ||
      recipientNotices.status !== 200 || recipientNotices.rows.length !== 2 ||
      outsiderNotices.status !== 200 || outsiderNotices.rows.length !== 0 ||
      ownPrivate.status !== 403 || foreignMessage.status !== 403) {
    const ids = rows => rows.map(row => row.document?.fields?.members?.arrayValue?.values?.map(value => value.stringValue) ?? row.document?.fields?.recipientUid?.stringValue ?? null);
    throw new Error(`Firestore isolation mismatch: ${JSON.stringify({ownerMatches: [ownerMatches.status, ownerMatches.rows.length, ids(ownerMatches.rows)], otherMatches: [otherMatches.status, otherMatches.rows.length, ids(otherMatches.rows)], outsiderMatches: [outsiderMatches.status, outsiderMatches.rows.length, ids(outsiderMatches.rows)], ownerMessages: [ownerMessages.status, ownerMessages.rows.length], recipientNotices: [recipientNotices.status, recipientNotices.rows.length], outsiderNotices: [outsiderNotices.status, outsiderNotices.rows.length, ids(outsiderNotices.rows)], privateRead: ownPrivate.status, foreignMessage: foreignMessage.status})}`);
  }
  return {
    ownerOnlyMessages: true,
    ownerOnlyPrivateAccounts: true,
    recipientOnlyNotifications: true,
    outsidersSeeNoConversations: true,
  };
}

async function firestoreArrayQuery(base, token, memberUid) {
  const response = await fetch(`${base}:runQuery`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ structuredQuery: {
      from: [{ collectionId: 'matches' }],
      where: { fieldFilter: {
        field: { fieldPath: 'members' },
        op: 'ARRAY_CONTAINS',
        value: { stringValue: memberUid },
      } },
      limit: 50,
    } }),
  });
  if (!response.ok) return { status: response.status, rows: [] };
  return { status: response.status, rows: (await response.json()).filter(row => row.document) };
}

main().catch(error => {
  console.error(`Social emulator check failed: ${error.message}`);
  process.exitCode = 1;
});
