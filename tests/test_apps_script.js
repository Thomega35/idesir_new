const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const vm = require('node:vm');

const root = path.join(__dirname, '..');
const properties = {
  DB_HOST: 'db.example.invalid',
  DB_PORT: '3306',
  DB_NAME: 'example',
  DB_USER: 'example',
  DB_PASSWORD: 'test-password',
  DB_TABLE_NAME: 'answers',
  PROFILE_URL_BASE: 'https://example.invalid/user/',
};

function loadScript(filename, values) {
  const calls = [];
  const failure = new Error('test connection');
  const context = vm.createContext({
    PropertiesService: {
      getScriptProperties: () => ({ getProperty: (name) => values[name] || null }),
    },
    SpreadsheetApp: {
      getActive: () => ({
        getSheetByName: () => ({ getRange: () => ({ getValues: () => [] }) }),
      }),
    },
    Jdbc: {
      getConnection: (...args) => {
        calls.push(args);
        throw failure;
      },
    },
    console,
  });
  vm.runInContext(fs.readFileSync(path.join(root, filename), 'utf8'), context);
  return { context, calls, failure };
}

for (const filename of ['gsheets_to_metabase.js.dist', 'wordpress_to_sheet.js.dist']) {
  test(`${filename} signale les paramètres absents`, () => {
    assert.throws(() => loadScript(filename, {}), /Configuration manquante : DB_HOST/);
  });
}

test('la synchronisation Metabase utilise les propriétés JDBC', () => {
  const { context, calls, failure } = loadScript('gsheets_to_metabase.js.dist', properties);
  assert.throws(() => vm.runInContext('init_bdd()', context), failure);
  assert.deepEqual(calls, [['jdbc:mysql://db.example.invalid:3306/example', 'example', 'test-password']]);
});

test('la synchronisation WordPress utilise les propriétés JDBC et le préfixe de profil', () => {
  const { context, calls, failure } = loadScript('wordpress_to_sheet.js.dist', properties);
  assert.throws(() => vm.runInContext('readData()', context), failure);
  assert.deepEqual(calls, [['jdbc:mysql://db.example.invalid:3306/example', 'example', 'test-password']]);

  context.getOfficialsForThisStudent = (row) => row;
  let first = true;
  context.result = {
    next: () => {
      const current = first;
      first = false;
      return current;
    },
    getString: () => '42',
  };
  assert.equal(
    vm.runInContext('traitementDesResultats(result, 1)[0][0]', context),
    '=HYPERLINK("https://example.invalid/user/42";42)',
  );
});

test('la synchronisation WordPress ne demande pas les mots de passe et aligne ses colonnes', () => {
  const { context } = loadScript('wordpress_to_sheet.js.dist', properties);
  const query = vm.runInContext('SQL_Request', context);
  assert.doesNotMatch(query, /\bu\.user_pass\b/i);

  let header;
  context.sheet = {
    clearContents() {},
    getRange: () => ({ setValue() {} }),
    appendRow: (row) => { header = row; },
  };
  vm.runInContext('miseEnPage(sheet)', context);
  const selectedColumns = query.split(/\bFROM\b/i)[0].split(',').length;
  assert.equal(header.length, selectedColumns + 7);
  assert.equal(header.includes('password'), false);
});
