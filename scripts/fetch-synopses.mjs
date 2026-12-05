// Look up book synopses and write them to synopses.sql
// Run with: node --env-file=.env scripts/fetch-synopses.mjs
//
// Order of attempts per book:
// 1. Google Books by ISBN
// 2. Google Books by title + author (helps with local editions)
// 3. Open Library by ISBN
import { writeFileSync } from "node:fs";
import { createClient } from "@supabase/supabase-js";

const supabase = createClient(
  process.env.VITE_SUPABASE_URL,
  process.env.VITE_SUPABASE_ANON_KEY,
);

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
const sqlString = (value) => `'${value.replace(/'/g, "''")}'`;

function cleanText(text) {
  return text
    .replace(/<br\s*\/?>/gi, "\n")
    .replace(/<\/p>/gi, "\n\n")
    .replace(/<[^>]+>/g, "")
    .replace(/&amp;/g, "&")
    .replace(/&quot;/g, '"')
    .replace(/&#39;/g, "'")
    .replace(/\n{3,}/g, "\n\n")
    .trim();
}

// Remove series info like "(When in Rome #1)" before searching by title
const baseTitle = (title) => title.replace(/\s*\(.*?\)\s*/g, " ").trim();

// Fetch with retries when Google says we are sending too many requests
async function fetchJson(url) {
  for (let attempt = 1; attempt <= 4; attempt++) {
    const response = await fetch(url);
    if (response.ok) return response.json();
    if (response.status === 429) {
      const wait = attempt * 5000;
      console.log(`  rate limited, waiting ${wait / 1000}s...`);
      await sleep(wait);
      continue;
    }
    if (response.status !== 404) {
      console.log(`  ${new URL(url).hostname} answered ${response.status}`);
    }
    return null;
  }
  console.log("  still rate limited, giving up on this request");
  return null;
}

async function googleBooks(query) {
  const key = process.env.GOOGLE_BOOKS_API_KEY;
  const url = `https://www.googleapis.com/books/v1/volumes?q=${encodeURIComponent(query)}&maxResults=5${key ? `&key=${key}` : ""}`;
  const data = await fetchJson(url);
  const match = data?.items?.find((item) => item.volumeInfo?.description);
  return match ? cleanText(match.volumeInfo.description) : null;
}

async function openLibrary(isbn) {
  const edition = await fetchJson(`https://openlibrary.org/isbn/${isbn}.json`);
  if (!edition) return null;

  let description = edition.description;
  // If the edition has no description, fall back to its "work" record
  if (!description && edition.works?.[0]?.key) {
    const work = await fetchJson(
      `https://openlibrary.org${edition.works[0].key}.json`,
    );
    description = work?.description;
  }

  const text =
    typeof description === "string" ? description : description?.value;
  return text ? cleanText(text) : null;
}

const { data: books, error } = await supabase
  .from("books")
  .select("id, title, isbn, book_authors ( authors ( name ) )")
  .is("blurb", null)
  .order("title");

if (error) {
  console.error("Couldn't read books:", error.message);
  process.exit(1);
}

console.log(`Looking up ${books.length} books...\n`);

const updates = [];
const notFound = [];

for (const book of books) {
  const author = book.book_authors?.[0]?.authors?.name ?? "";
  const attempts = [
    book.isbn && ["Google Books", () => googleBooks(`isbn:${book.isbn}`)],
    [
      "Google Books",
      () => googleBooks(`intitle:${baseTitle(book.title)} inauthor:${author}`),
    ],
    book.isbn && ["Open Library", () => openLibrary(book.isbn)],
  ].filter(Boolean);

  let synopsis = null;
  let source = null;
  for (const [name, attempt] of attempts) {
    synopsis = await attempt();
    if (synopsis) {
      source = name;
      break;
    }
    await sleep(1000);
  }

  if (synopsis) {
    console.log(`✓ ${book.title} (${source})`);
    updates.push(
      `update books set blurb = ${sqlString(synopsis)}, blurb_source = ${sqlString(source)}, updated_at = now() where id = ${book.id} and blurb is null;`,
    );
  } else {
    console.log(`✗ ${book.title}`);
    notFound.push(book.title);
  }

  await sleep(1000); // pause between books to stay within the free API limits
}

const header = [
  `-- Synopses fetched on ${new Date().toISOString().slice(0, 10)}`,
  `-- Found: ${updates.length}, not found: ${notFound.length}`,
  ...notFound.map((title) => `-- not found: ${title}`),
  "",
];

writeFileSync("synopses.sql", [...header, ...updates].join("\n"));
console.log(`\nDone. ${updates.length} found, ${notFound.length} not found.`);
console.log(
  "Open synopses.sql, check it, then run it in the Supabase SQL Editor.",
);
