'use strict';
const fs = require('node:fs');
const path = require('node:path');

const CONTACT_EMAIL = process.env.MYMEMORY_EMAIL;
if (!CONTACT_EMAIL || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(CONTACT_EMAIL)) {
  throw new Error('Set MYMEMORY_EMAIL to one valid contact email. Do not create multiple accounts to bypass service limits.');
}

const FILE = path.join(__dirname, '..', 'iqra_app', 'assets', 'data', 'content.json');
const content = JSON.parse(fs.readFileSync(FILE, 'utf8'));
const discover = content.discover;
if (!discover || !Array.isArray(discover.stories) || !discover.deep) {
  throw new Error('Expected discover.stories and discover.deep.');
}

const MAX_CHARS = Number(process.env.MYMEMORY_MAX_CHARS || 45000);
const MAX_REQUESTS = Number(process.env.MYMEMORY_MAX_REQUESTS || 850);
const MAX_SEGMENT = 450; // MyMemory's documented maximum is 500 UTF-8 bytes.
const isText = value => typeof value === 'string' && value.trim().length > 0;
const jobs = { fa: [], ar: [] };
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
  add('fa', story.title, story.faTitle, value => { story.faTitle = value; }, id + '.faTitle');
  add('ar', story.title, story.arTitle, value => { story.arTitle = value; }, id + '.arTitle');

  for (const field of ['p', 'l']) {
    const source = Array.isArray(story[field]) ? story[field] : [];
    for (const lang of ['fa', 'ar']) {
      const key = lang + (field === 'p' ? 'P' : 'L');
      const target = ensureArray(story, key, source.length);
      source.forEach((value, i) => add(lang, value, target[i], translated => { target[i] = translated; }, id + '.' + key + '[' + i + ']'));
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
        add(lang, fact[col], target[i][col], translated => { target[i][col] = translated; }, id + '.' + key + '[' + i + '][' + col + ']');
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
      add(lang, section.h, out.h, translated => { out.h = translated; }, id + '.' + key + '[' + i + '].h');
      const paragraphs = Array.isArray(section.t) ? section.t : [];
      const translated = ensureArray(out, 't', paragraphs.length);
      paragraphs.forEach((paragraph, j) => add(lang, paragraph, translated[j], value => { translated[j] = value; }, id + '.' + key + '[' + i + '].t[' + j + ']'));
    });
  }
}

function splitText(text, maxBytes) {
  const tokens = text.trim().split(/(\\s+)/u).filter(Boolean);
  const parts = [];
  let current = '';
  for (const token of tokens) {
    if (Buffer.byteLength(token, 'utf8') > maxBytes) {
      if (current.trim()) parts.push(current.trim());
      current = '';
      let piece = '';
      for (const character of Array.from(token)) {
        if (Buffer.byteLength(piece + character, 'utf8') > maxBytes) {
          if (piece) parts.push(piece);
          piece = character;
        } else {
          piece += character;
        }
      }
      current = piece;
      continue;
    }
    if (Buffer.byteLength(current + token, 'utf8') > maxBytes) {
      if (current.trim()) parts.push(current.trim());
      current = token.trimStart();
    } else {
      current += token;
    }
  }
  if (current.trim()) parts.push(current.trim());
  return parts;
}

let usedChars = 0;
let usedRequests = 0;
let completedFields = 0;
let stoppedByBudget = false;
const cache = { fa: new Map(), ar: new Map() };

async function translateSegment(text, lang) {
  const params = new URLSearchParams({
    q: text,
    langpair: 'en|' + lang,
    de: CONTACT_EMAIL
  });
  let lastError;
  for (let attempt = 0; attempt < 5; attempt++) {
    try {
      const response = await fetch('https://api.mymemory.translated.net/get?' + params.toString(), {
        headers: { accept: 'application/json' },
        signal: AbortSignal.timeout(25000)
      });
      const body = await response.json();
      if (response.status === 429 || body.responseStatus === 429) {
        const wait = Number(response.headers.get('retry-after') || 60);
        await new Promise(resolve => setTimeout(resolve, Math.max(5, wait) * 1000));
        throw new Error('MyMemory daily/request limit reached (429).');
      }
      if (!response.ok || body.responseStatus !== 200 || !isText(body.responseData?.translatedText)) {
        throw new Error('MyMemory response ' + response.status + ': ' + (body.responseDetails || body.responseData?.translatedText || response.statusText));
      }
      return body.responseData.translatedText;
    } catch (error) {
      lastError = error;
      if (/limit reached/.test(String(error))) throw error;
      if (attempt < 4) await new Promise(resolve => setTimeout(resolve, 1200 * (2 ** attempt)));
    }
  }
  throw lastError;
}

function saveProgress() {
  fs.writeFileSync(FILE, JSON.stringify(content) + '\n');
}

async function run() {
  const summary = {};
  for (const lang of ['fa', 'ar']) {
    const list = jobs[lang];
    let done = 0;
    for (const job of list) {
      if (cache[lang].has(job.source)) {
        job.setter(cache[lang].get(job.source));
        done++;
        continue;
      }
      const parts = splitText(job.source, MAX_SEGMENT);
      const translatedParts = [];
      for (const part of parts) {
        if (usedChars + part.length > MAX_CHARS || usedRequests >= MAX_REQUESTS) {
          stoppedByBudget = true;
          break;
        }
        try {
          const translated = await translateSegment(part, lang);
          usedChars += part.length;
          usedRequests++;
          translatedParts.push(translated);
          await new Promise(resolve => setTimeout(resolve, 120));
        } catch (error) {
          if (/limit reached|429/.test(String(error))) {
            stoppedByBudget = true;
            break;
          }
          throw error;
        }
      }
      if (stoppedByBudget) break;
      const result = translatedParts.join(' ');
      if (!isText(result)) throw new Error('Empty translation: ' + job.label);
      cache[lang].set(job.source, result);
      job.setter(result);
      done++;
      completedFields++;
      if (completedFields % 10 === 0) {
        saveProgress();
        console.log('Progress: ' + completedFields + ' fields completed; ' + usedRequests + ' API requests; ' + usedChars + ' source characters.');
      }
    }
    summary[lang] = { completed: done, pending: list.length - done };
    if (stoppedByBudget) break;
  }

  saveProgress();
  console.log(JSON.stringify({
    totalStories: discover.stories.length,
    translatedFieldsThisRun: completedFields,
    sourceCharactersSent: usedChars,
    requestsSent: usedRequests,
    stoppedByDailyBudget: stoppedByBudget,
    summary
  }, null, 2));
  if (stoppedByBudget) console.log('Progress saved. Run this workflow again after the MyMemory quota resets; existing translations are preserved.');
}

run().catch(error => {
  saveProgress();
  console.error(error);
  process.exitCode = 1;
});
