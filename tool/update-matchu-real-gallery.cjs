const fs = require('node:fs');
const path = require('node:path');

const gallery = path.resolve('visual-review-matchu/index.html');
const contents = fs.readFileSync(gallery, 'utf8');
const noticeStart = contents.indexOf('    <div class="notice">');
const noticeEnd = contents.indexOf('    <nav class="toolbar"', noticeStart);
const sectionStart = contents.indexOf('    <section data-section="real">');
const sectionEnd = contents.indexOf('    <section data-section="concept">', sectionStart);
if ([noticeStart, noticeEnd, sectionStart, sectionEnd].some(index => index < 0)) {
  throw new Error('Expected gallery sections were not found; left the gallery unchanged.');
}

const screenshots = [];
for (const theme of ['sweet-love', 'romantic-night']) {
  for (const screen of ['login', 'registro']) {
    for (const viewport of ['desktop', 'movil']) {
      const label = screen === 'login' ? 'Inicio de sesión' : 'Registro';
      const size = viewport === 'desktop' ? 'Escritorio' : 'Móvil';
      const filename = `captura-real-${screen}-${theme}-${viewport}.png`;
      if (!fs.existsSync(path.resolve('visual-review-matchu/imagenes', filename))) {
        throw new Error(`Missing screenshot ${filename}; gallery left unchanged.`);
      }
      screenshots.push(`<article class="card actual" data-kind="real" data-role="student"><div class="card-head"><h3>${label} · ${size}</h3><p>Flutter Web real en el tema ${theme === 'sweet-love' ? 'Sweet Love' : 'Romantic Night'}.</p><div class="tags"><span class="tag real">Flutter real</span><span class="tag">${size}</span><span class="tag">${theme === 'sweet-love' ? 'Sweet Love' : 'Romantic Night'}</span></div></div><button class="image-button" data-zoom aria-label="Ampliar captura real de ${label.toLowerCase()} ${size.toLowerCase()}"><img src="imagenes/${filename}" alt="Captura real de Flutter: ${label}, ${theme}, ${size.toLowerCase()}"></button><div class="card-foot">Build local con Firebase base-af85d y API Render. Sin iniciar sesión ni acceder a datos de cuenta.</div></article>`);
    }
  }
}

const notice = `    <div class="notice">
      <article><strong>Ejecución local actual</strong><p>Rama <b>feature/matchu-ui</b> · Firebase <b>base-af85d</b> · API Render <b>e39e84d1d40d</b>. Flutter se compiló con emuladores desactivados y usa un puente local restringido a loopback.</p></article>
      <article><strong>Capturas reales de esta rama</strong><p>Login y Registro en Sweet Love y Romantic Night, escritorio y móvil. Son capturas de Flutter Web real; no se introdujeron credenciales y no se realizaron escrituras en producción. Las secciones conceptuales siguen claramente identificadas.</p></article>
    </div>
`;
const section = `    <section data-section="real">
      <div class="section-head"><div><h2>Capturas reales · build local de presentación</h2><p>Flutter Web · producción base-af85d · sin sesión de usuario</p></div><span class="section-mark">● Flutter real</span></div>
      <div class="grid">
        ${screenshots.join('\n        ')}
      </div>
    </section>

`;
let updated = contents.slice(0, noticeStart) + notice + contents.slice(noticeEnd, sectionStart) + section + contents.slice(sectionEnd);
const heroStart = updated.indexOf('    <p>Propuestas visuales');
const heroEnd = updated.indexOf('</p>', heroStart) + 4;
const footerStart = updated.indexOf('  <footer>');
const footerEnd = updated.indexOf('</footer>', footerStart) + 9;
if (heroStart < 0 || heroEnd < 4 || footerStart < 0 || footerEnd < 9) {
  throw new Error('Expected gallery title or footer was not found; left the gallery unchanged.');
}
updated = updated.slice(0, heroStart) +
  '    <p>Capturas reales de Flutter en Firebase base-af85d y referencias visuales aprobadas de MatchU. Las propuestas conceptuales están identificadas por separado.</p>' +
  updated.slice(heroEnd, footerStart) +
  '  <footer>Capturas reales de Flutter Web local · referencias originales conservadas · contenido no publicado.</footer>' +
  updated.slice(footerEnd);
fs.writeFileSync(gallery, updated, 'utf8');
console.log('Updated gallery with eight real Flutter screenshots from the current local production-configured build.');
