'use strict';
const fs = require('node:fs');
const path = require('node:path');
const { execFileSync } = require('node:child_process');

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
const REQUEST_TIMEOUT_MS = 20000;
const LANGUAGE_TIMEOUT_MS = 10 * 60 * 1000;
const isText = value => typeof value === 'string' && value.trim().length > 0;
const hasTargetScript = value => /[\u0600-\u06FF]/u.test(value);
function validateTranslation(value, source, lang, label) {
  const text = String(value || '').trim();
  const compact = value => String(value || '').toLocaleLowerCase().replace(/[\s.,!?؛،:;'"“”‘’()\[\]{}<>]/gu, '');
  if (!isText(text) || !hasTargetScript(text) || compact(text) === compact(source) ||
      /\[(?:translation|ترجمة|ترجمه|translated term|مصطلح)[^\]]*\]/iu.test(text) ||
      /response error|quota exceeded|translation unavailable/iu.test(text)) {
    throw new Error('Rejected invalid ' + lang + ' translation for ' + label + ': ' + text.slice(0, 180));
  }
  return text;
}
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
const usedCharsByLang = { fa: 0, ar: 0 };
let usedRequests = 0;
let completedFields = 0;
let stoppedByBudget = false;
let stoppedByLanguageTimeout = false;
let stoppedByLanguageBudget = false;
const cache = { fa: new Map(), ar: new Map() };

async function translateSegment(text, lang) {
  const params = new URLSearchParams({
    q: text,
    langpair: 'en|' + lang,
    de: CONTACT_EMAIL
  });
  let lastError;
  for (let attempt = 0; attempt < 3; attempt++) {
    try {
      const response = await fetch('https://api.mymemory.translated.net/get?' + params.toString(), {
        headers: { accept: 'application/json' },
        signal: AbortSignal.timeout(REQUEST_TIMEOUT_MS)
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
      return { translatedText: body.responseData.translatedText, httpStatus: response.status, responseStatus: body.responseStatus };
    } catch (error) {
      lastError = error;
      if (/limit reached/.test(String(error))) throw error;
      if (attempt < 2) await new Promise(resolve => setTimeout(resolve, 1000 * (2 ** attempt)));
    }
  }
  throw lastError;
}

function saveProgress() {
  fs.writeFileSync(FILE, JSON.stringify(content) + '\n');
}

function pushStoryProgress(label) {
  saveProgress();
  if (!process.env.GITHUB_ACTIONS) {
    console.log('[CHECKPOINT] Saved locally after story ' + label + '.');
    return;
  }
  const branch = process.env.GITHUB_REF_NAME;
  if (!branch) throw new Error('GITHUB_REF_NAME is missing; cannot push checkpoint.');
  execFileSync('git', ['add', 'iqra_app/assets/data/content.json'], { stdio: 'inherit' });
  try {
    execFileSync('git', ['diff', '--cached', '--quiet'], { stdio: 'ignore' });
    console.log('[CHECKPOINT] No changes after story ' + label + '.');
    return;
  } catch {}
  execFileSync('git', ['commit', '-m', 'Save IQRA translation checkpoint: ' + label], { stdio: 'inherit' });
  execFileSync('git', ['push', 'origin', 'HEAD:' + branch], { stdio: 'inherit' });
  console.log('[CHECKPOINT PUSHED] Story ' + label + ' committed and pushed.');
}

async function run() {
  const summary = {};

  // Smoke-test the API with one harmless English word before touching story data.
  for (const lang of ['fa', 'ar']) {
    console.log('[TEST] Starting English -> ' + lang + ' smoke test: Hello');
    const test = await translateSegment('Hello', lang);
    if (!isText(test.translatedText) || test.translatedText.toLowerCase().includes('hello') || !hasTargetScript(test.translatedText) || /\[.*(?:translation|ترجمة|ترجمه).*(?:hello|term|مصطلح).*\]/iu.test(test.translatedText)) {
      throw new Error('Smoke test did not return a genuine translation for ' + lang + ': ' + test.translatedText);
    }
    console.log('[TEST] PASS English -> ' + lang + ' | HTTP ' + test.httpStatus + ' | API ' + test.responseStatus + ' | result: ' + test.translatedText);
  }

  for (const lang of ['fa', 'ar']) {
    const languageStartedAt = Date.now();
    const list = jobs[lang];
    let done = 0;
    for (let jobIndex = 0; jobIndex < list.length; jobIndex++) {
      const job = list[jobIndex];
      const storyKey = job.label.split('.')[0];
      const nextStoryKey = list[jobIndex + 1]?.label.split('.')[0];
      const isLastJobForStory = storyKey !== nextStoryKey;
      if (Date.now() - languageStartedAt >= LANGUAGE_TIMEOUT_MS) {
        stoppedByLanguageTimeout = true;
        console.log('[TIME LIMIT] ' + lang + ' reached its 10-minute limit; remaining fields will be resumed next run.');
        break;
      }
      if (cache[lang].has(job.source)) {
        job.setter(cache[lang].get(job.source));
        done++;
        if (isLastJobForStory) pushStoryProgress(storyKey);
        continue;
      }
      console.log('[FIELD START] ' + lang + ' | ' + job.label + ' | ' + job.source.length + ' chars');
      const parts = splitText(job.source, MAX_SEGMENT);
      const translatedParts = [];
      for (const part of parts) {
        if (Date.now() - languageStartedAt >= LANGUAGE_TIMEOUT_MS) {
          stoppedByLanguageTimeout = true;
          console.log('[TIME LIMIT] ' + lang + ' reached its 10-minute limit during ' + job.label + '; this field will be retried next run.');
          break;
        }
        if (usedChars + part.length > MAX_CHARS || usedRequests >= MAX_REQUESTS) {
          stoppedByBudget = true;
          break;
        }
        if (usedCharsByLang[lang] + part.length > Math.floor(MAX_CHARS / 2)) {
          stoppedByLanguageBudget = true;
          console.log('[LANGUAGE BUDGET] ' + lang + ' reached its half of the daily quota; continuing with the other language.');
          break;
        }
        try {
          const response = await translateSegment(part, lang);
          usedChars += part.length;
          usedCharsByLang[lang] += part.length;
          usedRequests++;
          translatedParts.push(response.translatedText);
          await new Promise(resolve => setTimeout(resolve, 120));
        } catch (error) {
          if (/limit reached|429/.test(String(error))) {
            stoppedByBudget = true;
            break;
          }
          throw error;
        }
      }
      if (stoppedByBudget || stoppedByLanguageTimeout || stoppedByLanguageBudget) break;
      const result = validateTranslation(translatedParts.join(' '), job.source, lang, job.label);
      cache[lang].set(job.source, result);
      job.setter(result);
      console.log('[FIELD DONE] ' + lang + ' | ' + job.label);
      done++;
      completedFields++;
      if (isLastJobForStory) pushStoryProgress(storyKey);
      if (completedFields % 10 === 0) {
        saveProgress();
        console.log('Progress: ' + completedFields + ' fields completed; ' + usedRequests + ' API requests; ' + usedChars + ' source characters.');
      }
    }
    summary[lang] = { completed: done, pending: list.length - done };
    if (stoppedByBudget || stoppedByLanguageTimeout) break;
    if (stoppedByLanguageBudget) {
      stoppedByLanguageBudget = false;
      continue;
    }
  }

  saveProgress();
  console.log(JSON.stringify({
    totalStories: discover.stories.length,
    translatedFieldsThisRun: completedFields,
    sourceCharactersSent: usedChars,
    sourceCharactersByLanguage: usedCharsByLang,
    requestsSent: usedRequests,
    stoppedByDailyBudget: stoppedByBudget,
    stoppedByLanguageTimeout,
    stoppedByLanguageBudget,
    summary
  }, null, 2));
  if (stoppedByBudget) console.log('Progress saved. Run this workflow again after the MyMemory quota resets; existing translations are preserved.');
}

run().catch(error => {
  saveProgress();
  console.error(error);
  process.exitCode = 1;
});
