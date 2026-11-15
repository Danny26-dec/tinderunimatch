const fs = require('node:fs');
const PROJECT = 'base-af85d';
const HOSTING_ORIGINS = ['https://base-af85d.web.app', 'https://base-af85d.firebaseapp.com'];
function runtime(env = process.env) {
  const mode = env.MATCHU_ENV || 'local';
  if (!['local', 'production', 'emulator'].includes(mode)) throw new Error('MATCHU_ENV inválido');
  if (mode !== 'emulator') {
    for (const key of ['FIREBASE_PROJECT_ID', 'GOOGLE_CLOUD_PROJECT', 'GCLOUD_PROJECT']) {
      if (env[key] && env[key] !== PROJECT) throw new Error('Proyecto Firebase no autorizado');
    }
    if (env.FIRESTORE_EMULATOR_HOST || env.FIREBASE_AUTH_EMULATOR_HOST) throw new Error('Emuladores no permitidos fuera del modo de pruebas');
  }
  const port = mode === 'production' ? Number(env.PORT || 8080) : mode === 'emulator' ? 8788 : 8787;
  if (!Number.isInteger(port) || port < 1 || port > 65535) throw new Error('Puerto inválido');
  return {mode, project: mode === 'emulator' ? 'demo-matchu' : PROJECT, port, host: mode === 'production' ? '0.0.0.0' : '127.0.0.1'};
}
function allowedOrigin(origin, mode) {
  return HOSTING_ORIGINS.includes(origin) || (mode !== 'production' && /^http:\/\/(localhost|127\.0\.0\.1):\d+$/.test(origin || ''));
}
function validateServiceAccount(file) {
  if (!file || !fs.existsSync(file)) throw new Error('Configura GOOGLE_APPLICATION_CREDENTIALS con el archivo privado del servidor');
  let account;
  try { account = JSON.parse(fs.readFileSync(file, 'utf8').replace(/^\uFEFF/, '')); }
  catch { throw new Error('Archivo de credenciales de servidor inválido'); }
  if (account.type !== 'service_account' || account.project_id !== PROJECT || typeof account.private_key !== 'string' || typeof account.client_email !== 'string') {
    throw new Error('Se requiere una cuenta de servicio exclusiva de base-af85d');
  }
}
module.exports = {PROJECT, runtime, allowedOrigin, validateServiceAccount};
