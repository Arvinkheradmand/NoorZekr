'use strict';
const fs = require('node:fs');
const path = require('node:path');
const API_KEY = process.env.GOOGLE_TRANSLATE_API_KEY;
if (!API_KEY) throw new Error('Set GOOGLE_TRANSLATE_API_KEY before running.');

const FILE = path.join(__dirname, '..', 'iqra_app', 'assets', 'data', 'content.json');
const content = JSON.parse(fs.readFileSync(FILE, 'utf8'));
const discover = content.discover;
if (!discover || !Array.isArray(discover.stories) || !discover.deep) throw new Error('Expected discover.stories and discover.deep.');

const jobs = { fa: [], ar: [] };
const isText = v => typeof v === 'string' && v.trim().length > 0;
const add = (lang, source, current, setter, label) => {
  if (isText(source) && !isText(current)) jobs[lang].push({ source, setter, label });
};
const ensureArray = (obj, key, length) => {
  if (!Array.isArray(obj[key])) obj[key] = [];
  while (obj[key].length < length) obj[key].push('');
  return obj[key];
};

for (const story of discover.stories) {
  if (!story || !story.id || !isText(story.title)) continue;
  const id = story.id;
  add('fa', story.title, story.faTitle, v => { story.faTitle = v; }, id + '.faTitle');
  add('ar', story.title, story.arTitle, v => { story.arTitle = v; }, id + '.arTitle');
  for (const field of ['p', 'l']) {
    const source = Array.isArray(story[field]) ? story[field] : [];
    for (const lang of ['fa', 'ar']) {
      const key = lang + (field === 'p' ? 'P' : 'L');
      const target = ensureArray(story, key, source.length);
      source.forEach((value, i) => add(lang, value, target[i], v => { target[i] = v; }, id + '.' + key + '[' + i + ']'));
    }
  }
  const deep = discover.deep[id];
  if (!deep || typeof deep !== 'object') continue;
  const facts = Array.isArray(deep.facts) ? deep.facts : [];
  for (const lang of ['fa', 'ar']) {
    const key = lang + 'Facts';
    const target = ensureArray(deep, key, facts.length);
    facts.forEach((fact, i) => {
      if (!Array.isArray(fact)) return;
      if (!Array.isArray(target[i])) target[i] = ['', ''];
      for (let col = 0; col < Math.min(fact.length, 2); col++) {
        add(lang, fact[col], target[i][col], v => { target[i][col] = v; }, id + '.' + key + '[' + i + '][' + col + ']');
      }
    });
  }
  const sections = Array.isArray(deep.s) ? deep.s : [];
  for (const lang of ['fa', 'ar']) {
    const key = lang + 'S';
    const target = ensureArray(deep, key, sections.length);
    sections.forEach((section, i) => {
      if (!target[i] || typeof target[i] !== 'object') target[i] = { h: '', t: [] };
      const out = target[i];
      add(lang, section.h, out.h, v => { out.h = v; }, id + '.' + key + '[' + i + '].h');
      const paragraphs = Array.isArray(section.t) ? section.t : [];
      const translated = ensureArray(out, 't', paragraphs.length);
      paragraphs.forEach((p, j) => add(lang, p, translated[j], v => { translated[j] = v; }, id + '.' + key + '[' + i + '].t[' + j + ']'));
    });
  }
}

async function translateBatch(texts, target) {
  const endpoint = new URL('https://translation.googleapis.com/language/translate/v2');
  endpoint.searchParams.set('key', API_KEY);
  let lastError;
  for (let attempt = 0; attempt < 5; attempt++) {
    try {
      const response = await fetch(endpoint, {
        method: 'POST',
        headers: { 'content-type': 'application/json; charset=utf-8' },
        body: JSON.stringify({ q: texts, source: 'en', target, format: 'text' }),
      });
      const body = await response.json();
      if (!response.ok) throw new Error('Google Translation API (' + response.status + '): ' + (body?.error?.message || response.statusText));
      const rows = body?.data?.translations;
      if (!Array.isArray(rows) || rows.length !== texts.length) throw new Error('Unexpected translation response length.');
      return rows.map(x => x.translatedText);
    } catch (error) {
      lastError = error;
      if (attempt < 4) await new Promise(resolve => setTimeout(resolve, 1000 * (2 ** attempt)));
    }
  }
  throw lastError;
}

async function translateLanguage(lang) {
  const list = jobs[lang];
  const unique = [...new Set(list.map(x => x.source))];
  const cache = new Map();
  for (let start = 0; start < unique.length; start += 50) {
    const batch = unique.slice(start, start + 50);
    const results = await translateBatch(batch, lang);
    batch.forEach((source, i) => cache.set(source, results[i]));
    console.log(lang + ': ' + Math.min(start + batch.length, unique.length) + '/' + unique.length);
  }
  for (const job of list) {
    const value = cache.get(job.source);
    if (!isText(value)) throw new Error('Empty translation: ' + job.label);
    job.setter(value);
  }
  return { fields: list.length, unique: unique.length };
}

(async () => {
  const summary = {};
  for (const lang of ['fa', 'ar']) summary[lang] = await translateLanguage(lang);
  const missing = [];
  for (const story of discover.stories) {
    for (const lang of ['fa', 'ar']) {
      if (!isText(story[lang + 'Title'])) missing.push(story.id + '.' + lang + 'Title');
      for (const [i, v] of (story[lang + 'P'] || []).entries()) if (!isText(v)) missing.push(story.id + '.' + lang + 'P[' + i + ']');
      for (const [i, v] of (story[lang + 'L'] || []).entries()) if (!isText(v)) missing.push(story.id + '.' + lang + 'L[' + i + ']');
      const deep = discover.deep[story.id];
      if (!deep) continue;
      for (const [i, fact] of (deep[lang + 'Facts'] || []).entries()) {
        for (const [col, v] of (fact || []).entries()) if (!isText(v)) missing.push(story.id + '.' + lang + 'Facts[' + i + '][' + col + ']');
      }
      for (const [i, section] of (deep[lang + 'S'] || []).entries()) {
        if (!isText(section.h)) missing.push(story.id + '.' + lang + 'S[' + i + '].h');
        for (const [j, v] of (section.t || []).entries()) if (!isText(v)) missing.push(story.id + '.' + lang + 'S[' + i + '].t[' + j + ']');
      }
    }
  }
  if (missing.length) throw new Error('Incomplete translations (' + missing.length + '):\n' + missing.slice(0, 40).join('\n'));
  fs.writeFileSync(FILE, JSON.stringify(content) + '\n');
  console.log(JSON.stringify({ stories: discover.stories.length, summary, missing: 0 }, null, 2));
})().catch(error => { console.error(error); process.exitCode = 1; });
