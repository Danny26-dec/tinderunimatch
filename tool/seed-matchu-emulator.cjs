const { initializeApp } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore } = require('firebase-admin/firestore');

const projectId = 'demo-matchu';
const authEmulator = '127.0.0.1:9099';
const firestoreEmulator = '127.0.0.1:8080';

if (process.env.MATCHU_ENV !== 'emulator' ||
    process.env.FIREBASE_AUTH_EMULATOR_HOST !== authEmulator ||
    process.env.FIRESTORE_EMULATOR_HOST !== firestoreEmulator) {
  console.error('Refusing to seed: set MATCHU_ENV=emulator and point both Admin SDK services to demo-matchu emulators first.');
  process.exit(1);
}

const studentPassword = 'MatchU-QA-Usuario-2026!';
const students = Array.from({ length: 8 }, (_, index) => {
  const number = String(index + 1).padStart(2, '0');
  return {
    email: index === 0 ? 'usuario@matchu.test' : `usuario${number}@matchu.test`,
    password: studentPassword,
    displayName: `QA MatchU ${number}`,
    firstName: 'Perfil',
    lastName: `QA ${number}`,
    dob: `200${index % 8}-0${(index % 8) + 1}-15`,
    gender: index % 2 === 0 ? 'Mujer' : 'Hombre',
    role: 'estudiante',
  };
});

const administrator =
  {
    email: 'admin@matchu.test',
    password: 'MatchU-QA-Admin-2026!',
    displayName: 'Administrador QA',
    role: 'administrador',
  };

async function upsertUser(auth, fixture) {
  let user;
  try {
    user = await auth.getUserByEmail(fixture.email);
    user = await auth.updateUser(user.uid, {
      password: fixture.password,
      displayName: fixture.displayName,
      emailVerified: true,
      disabled: false,
    });
  } catch (error) {
    if (error.code !== 'auth/user-not-found') throw error;
    user = await auth.createUser({
      email: fixture.email,
      password: fixture.password,
      displayName: fixture.displayName,
      emailVerified: true,
    });
  }
  return user;
}

async function main() {
  const app = initializeApp({ projectId });
  try {
    const auth = getAuth(app);
    const db = getFirestore(app);
    for (const fixture of [...students, administrator]) {
      const user = await upsertUser(auth, fixture);
      const userRef = db.doc(`users/${user.uid}`);
      if (fixture.role === 'administrador') {
        const accessVersion = 'local-qa-v1';
        await auth.setCustomUserClaims(user.uid, {
          role: 'administrador',
          accessVersion,
        });
        await userRef.set({
          uid: user.uid,
          email: fixture.email,
          displayName: fixture.displayName,
          role: fixture.role,
          status: 'active',
        }, { merge: true });
        await db.doc(`staff/${user.uid}`).set({
          active: true,
          role: 'administrador',
          fullAdministration: true,
          accessVersion,
          permissions: [
            'categories', 'verifications', 'team', 'audit', 'security',
            'reports', 'users', 'dashboard', 'operationalReports',
          ],
        }, { merge: true });
      } else {
        await auth.setCustomUserClaims(user.uid, null);
        await userRef.set({
          uid: user.uid,
          email: fixture.email,
          displayName: fixture.displayName,
          role: fixture.role,
          status: 'active',
        dob: fixture.dob,
        qaFixture: true,
        }, { merge: true });
        const photoId = require('node:crypto')
          .createHash('sha256')
          .update(`${projectId}:${fixture.email}`)
          .digest('hex')
          .slice(0, 32);
        await db.doc(`profiles/${user.uid}`).set({
          uid: user.uid,
          firstName: fixture.firstName,
          lastName: fixture.lastName,
          displayName: fixture.displayName,
          age: 20 + Number(fixture.email.match(/(\d+)@/)?.[1] ?? 1),
          gender: fixture.gender,
          city: 'La Paz',
          bio: `Perfil sintético QA ${fixture.displayName}. Sin datos de personas reales.`,
          career: 'Medicina',
          careerLabel: 'Medicina',
          semester: 4,
          photos: [{
            id: photoId,
            assetId: `qa-fixture-${photoId}`,
            publicId: `qa-fixtures/${photoId}`,
            resourceType: 'image',
            type: 'authenticated',
            format: 'jpg',
          }],
          mainPhotoId: photoId,
          coverPhotoId: photoId,
          complete: true,
          eligible: true,
          verificationStatus: 'approved',
          visible: true,
          qaFixture: true,
        }, { merge: true });
      }
    }
    console.log(`Seeded ${students.length} verified, published synthetic student profiles and 1 administrator in ${projectId} emulators.`);
    console.log('Student accounts: usuario@matchu.test and usuario02@matchu.test through usuario08@matchu.test / MatchU-QA-Usuario-2026!');
    console.log('Admin: admin@matchu.test / MatchU-QA-Admin-2026!');
  } finally {
    await app.delete();
  }
}

main().catch((error) => {
  console.error(`Emulator seed failed: ${error.code || error.name || 'error'}`);
  process.exitCode = 1;
});
