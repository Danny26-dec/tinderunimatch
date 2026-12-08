const test = require('node:test');
const assert = require('node:assert/strict');
const {PDFDocument, PDFName} = require('pdf-lib');
const sharp = require('sharp');
const {dateFilter, pdf} = require('../server/admin_stage2.cjs');
const {auditLabel, safeAuditDetail} = require('../server/admin_audit.cjs');

test('Los rangos administrativos validan el día de Bolivia y su límite final', () => {
  const now = new Date('2026-11-23T02:00:00Z');
  assert.throws(() => dateFilter({to: '2026-11-23'}, now), {status: 400});
  assert.throws(() => dateFilter({from: '2026-11-22', to: '2026-11-21'}, now), {status: 400});
  assert.throws(() => dateFilter({to: '2026-02-30'}, now), {status: 400});
  assert.throws(() => dateFilter({from: '2026-11-13'}, now), {status: 400, message: 'La fecha es anterior al inicio de los registros.'});
  assert.throws(() => dateFilter({from: '2026-11-24'}, now), {status: 400, message: 'No puedes seleccionar una fecha futura.'});
  assert.throws(() => dateFilter({from: '2026-11-22', to: '2026-11-21'}, new Date('2026-11-24T02:00:00Z')), {status: 400, message: 'La fecha Desde no puede ser posterior a la fecha Hasta.'});
  const period = dateFilter({from: '2026-11-22', to: '2026-11-22'}, now);
  assert.equal(period('2026-11-23T03:59:59Z'), true);
  assert.equal(period('2026-11-23T04:00:00Z'), false);
});

test('La auditoría presenta descripciones en español y descarta detalles de eventos desconocidos', () => {
  for (const [action, label] of Object.entries({
    report_generated: 'Generó un reporte',
    profile_content_viewed: 'Consultó el contenido de un perfil',
    student_history_viewed: 'Consultó el historial de un estudiante',
    preferences_saved: 'Guardó sus preferencias',
    report_exported_pdf: 'Exportó un reporte en PDF',
  })) {
    assert.equal(auditLabel(action), label);
  }
  for (const action of ['legacy_internal_action', 'constructor', null, undefined]) {
    assert.equal(auditLabel(action), 'Actividad histórica sin descripción');
    assert.equal(safeAuditDetail(action, 'clave_privada'), '');
  }
});

test('Un informe A4 conserva las filas largas en varias páginas', async () => {
  const bytes = await pdf({
    title: 'Detalle de estudiante',
    actor: 'Administrador de prueba',
    date: '2026-11-22T16:30:00Z',
    filters: [],
    counts: {matches: 1},
    charts: {},
    sections: {'Datos personales': [{label: 'Biografía', value: 'Descripción de prueba con varias palabras. '.repeat(420)}]},
  });
  const document = await PDFDocument.load(bytes);
  assert.ok(document.getPageCount() > 1);
  for (const page of document.getPages()) {
    assert.ok(Math.abs(page.getWidth() - 595.28) < 0.1);
    assert.ok(Math.abs(page.getHeight() - 841.89) < 0.1);
  }
});

test('La primera página del informe individual contiene la foto en ambos temas', async () => {
  const subjectImage = await sharp({
    create: {width: 80, height: 100, channels: 3, background: '#78356f'},
  }).jpeg().toBuffer();
  const report = {
    title: 'Detalle de estudiante',
    actor: 'Administrador de prueba',
    date: '2026-11-22T16:30:00Z',
    filters: [],
    subject: {name: 'Estudiante de prueba', university: 'Universidad', career: 'Arte', accountStatus: 'active'},
    subjectImage,
    counts: {},
    charts: {},
    sections: {},
  };
  for (const theme of ['light', 'dark']) {
    const document = await PDFDocument.load(await pdf(report, theme));
    assert.equal(document.getPageCount(), 1);
    assert.equal(document.getPage(0).node.Resources().lookup(PDFName.of('XObject')).keys().length, 1);
  }
  const placeholder = await PDFDocument.load(await pdf({...report, subjectImage: null}));
  assert.equal(placeholder.getPage(0).node.Resources().lookup(PDFName.of('XObject'))?.keys().length ?? 0, 0);
});
