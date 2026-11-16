// Only reports booleans and paths. Never print environment values or matching lines.
const fs = require('node:fs');
const path = require('node:path');
const {execFileSync} = require('node:child_process');
require('../server/env.cjs').loadLocalEnv();
const root = path.resolve(__dirname, '..');
const keys = ['CLOUDINARY_CLOUD_NAME', 'CLOUDINARY_API_KEY', 'CLOUDINARY_API_SECRET'];
const values = keys.map(key => process.env[key]).filter(Boolean);
const cloudinaryConfigured = values.length === keys.length;
const privateFile = path.join(root, 'secrets', 'firebase-service-account.json');
let firebasePrivateKeyChecked = false;
if (fs.existsSync(privateFile)) {
  const account = JSON.parse(fs.readFileSync(privateFile, 'utf8').replace(/^\uFEFF/, ''));
  if (account.project_id !== 'base-af85d' || account.type !== 'service_account' ||
      typeof account.private_key !== 'string' || typeof account.private_key_id !== 'string') {
    throw new Error('La cuenta privada no corresponde al proyecto autorizado');
  }
  values.push(account.private_key, account.private_key_id,
    JSON.stringify(account.private_key).slice(1, -1));
  firebasePrivateKeyChecked = true;
}
function files(dir) {
  if (!fs.existsSync(dir)) return [];
  return fs.readdirSync(dir, {withFileTypes:true}).flatMap(entry => {
    const target = path.join(dir, entry.name);
    return entry.isDirectory() ? files(target) : [target];
  });
}
const extraFrontend = process.argv[2] ? path.resolve(process.argv[2]) : null;
if(extraFrontend && !extraFrontend.toLowerCase().startsWith((path.join(root,'build')+path.sep).toLowerCase()))throw Error('Artefacto fuera de build');
const frontendFiles = ['lib', 'web', 'build/web'].flatMap(dir => files(path.join(root, dir))).concat(extraFrontend ? files(extraFrontend) : []);
const tracked = execFileSync('git', ['ls-files', '-z'], {cwd:root}).toString().split('\0').filter(Boolean);
const trackedFiles = tracked.map(file => path.join(root, file)).filter(file => fs.existsSync(file) && fs.statSync(file).isFile());
function leakedPaths(list) {
  return list.filter(file => {
    const content = fs.readFileSync(file);
    return values.some(value => content.includes(Buffer.from(value)));
  }).map(file => path.relative(root, file));
}
let ignored = false;
try { execFileSync('git', ['check-ignore', '-q', '.env.local'], {cwd:root}); ignored = true; } catch {}
const trackedEnv = tracked.includes('.env.local');
const frontendLeaks = leakedPaths(frontendFiles), trackedLeaks = leakedPaths(trackedFiles);
const report = {configured:cloudinaryConfigured, envIgnored:ignored, envTracked:trackedEnv,
  frontendFilesChecked:frontendFiles.length, trackedFilesChecked:trackedFiles.length,
  frontendLeaks, trackedLeaks, firebasePrivateKeyChecked, secretsPrinted:false};
console.log(JSON.stringify(report));
if (!report.configured || !ignored || trackedEnv || frontendLeaks.length || trackedLeaks.length) process.exitCode = 1;
