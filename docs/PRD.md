# Karima's Library — PRD v0.1

Nov 28, 2026 · @Karima

## Overview and problem statement

Karima Library (working name, live at karima-library.vercel.app) is a personal, mobile-first reading tracker with a public catalogue, built to replace a Notion + Goodreads setup that splits one reader's data across two tools.

As an avid reader with 179+ books across two countries (Indonesia and Singapore), I track my collection in Notion and my reviews in Goodreads. This split creates three problems:

1. **Limited insight:** Notion's free plan allows only one dashboard view, so I can't see my reading progress, goals, and collection breakdown at the same time.
2. **Fragmented data:** I use Goodreads for its social features, such as following friends' reading updates, but my reviews and ratings live only there, separate from my collection in Notion. I have to update two places, and neither gives me the full picture.
3. **Poor tracking of physical books:** I can't easily see which books are in which country, or who has borrowed them and when. Because of this, I've even bought duplicate copies of books I already owned (my collection has 183 copies across 179 titles).

**Evidence so far:** my own Notion data (183 copies vs 179 titles; one book lent to a friend is still not returned) and posts on X/Twitter where readers describe tracking their books in more than one app.

## Goals and non-goals

One app becomes the single source of truth for my reading, with a private side for me and a public side for visitors.

**Goals**

1. **One place for everything:** collection, reading progress, reviews, quotes, and insights.
2. **No double entry:** reviews and reading status written on Goodreads appear in the app automatically.
3. **Know where every physical book is:** location (Indonesia or Singapore), copies owned, and who borrowed it.
4. **Multiple dashboards:** reading goal, collection breakdown, and reviews, without Notion's one-view limit.
5. **Share my reading publicly:** an aesthetic public catalogue and blog that help me connect with fellow readers as a content creator.
6. **Portfolio:** document the product process (problem, research, PRD, design, build, metrics) as a case study for fintech product management roles.

**Non-goals**

- **Replacing Goodreads as a social platform.** Goodreads stays the place to follow friends and run the reading challenge.
- **Multi-user accounts.** The app has one owner (me) and anonymous public visitors.
- **E-books and audiobooks.** I read mostly physical books, so these are out of scope for now.
- **Writing back to Goodreads.** Data flows one way: Goodreads → the app.

* **Running a book rental service.** I used to rent out books (tracked as "Rented" in Notion); the service is paused, so rentals are a future idea, not v1 scope.

## Target users

The app serves two users: me as the owner (private side) and visitors who find my reading content (public side).

### Primary persona: Karima, "The Intentional Reader"

- **Profile:** Master of Digital FinTech student at NUS, former system analyst (5 years). Moved from Sidoarjo, Indonesia to Singapore in July 2026; expects to travel home about once a year. Aspiring fintech PM and reading content creator.
- **Reading habits:** mostly physical books. Read 28 books in 2024, 30 in 2025, and 24 so far in 2026. Has joined the Goodreads Reading Challenge every year since 2023, aiming for at least one book a month.
- **Where and when:** no fixed routine. Reads in her room and on planes, buses, and trains; makes time at least once a week to read in a café, library, or park.
- **Sources of books:** used to buy most of them, some were gifts; now borrows mainly from Singapore's National Library (NLB).
- **Current workflow:** updates Goodreads first from her phone (progress and reviews), then updates Notion afterwards for status only. Occasionally saves quotes on her phone for reviews.
- **Motivations:** offload memory ("I'd rather save that space for other things"); record her perspective on each book; reduce screen time; build a catalogue for a future mini café library; grow an audience as a reading content creator.
- **Pain points:** one dashboard in Notion's free plan; collection and reviews in separate tools; bought a duplicate; a book lent to a friend still hasn't come back; no public, reading-focused space (Medium posts cover many topics).

### Secondary persona: the visitor (to be completed)

A fellow reader who finds Karima's content on social media, browses her catalogue and blog, and wants to suggest a book. To be shaped from the X/Twitter posts collected during desk research.

## Feature inventory and prioritization

Five Must features make up v1.0: one source of truth for my collection, with my Goodreads reviews included. Everything public-facing comes after the private side works. Priorities use MoSCoW against the v1.0 launch.

| Feature | Problem it solves | Priority | Release |
| --- | --- | --- | --- |
| Owner login (single account) | Private data stays private | Must | v1.0 |
| Book CRUD: title, author, status, language, category, genre, copies, location, price | Collection in one place | Must | v1.0 |
| Mobile-first library list with search and filters (status, location, genre) | I update from my phone; avoid duplicate purchases | Must | v1.0 |
| Import collection from Notion CSV | Move 179 titles without retyping | Must | v1.0 (done as a one-time migration) |
| Import ratings and reviews from Goodreads CSV | Fragmented data | Must | v1.0 |
| Reading progress log (page updates, start and finish dates) | Notion doesn't track pages | Should | v1.2 |
| Automatic Goodreads sync via RSS (new reviews and status) | No double entry | Should | v1.3 |
| Multiple dashboards (goal, collection, reviews) | Notion's one-dashboard limit | Should | v1.2 |
| Yearly reading goal (12+ books) | Keep the one-book-a-month habit | Should | v1.2 |
| Lending tracker: who borrowed, when, returned | Lost books | Should | v1.4 |
| Public catalogue with private fields hidden (price, lending) | Share my reading as a creator | Should | v2.0 |
| "Recommend me" form for visitors | Connect with fellow readers | Could | v2.0 |
| Blog on reading topics (spots in Singapore, genre lists) | A reading-focused space outside Medium | Could | v2.1 |
| Quotes and notes per book | Quotes scattered in phone notes | Could | v2.1 |
| NLB loans with due dates | Borrowed books aren't part of the collection | Could | Later |
| Add a book by ISBN lookup (Open Library) | Faster data entry | Could | Later |
| E-books and audiobooks | Out of scope | Won't (now) | — |
| Writing back to Goodreads | No official API since Dec 2020 | Won't (now) | — |

## MVP (v1.0) scope

v1.0 is done when my whole Notion collection and my Goodreads reviews live in the app, and I can check from my phone whether I own a book and where it is.

1. **Log in as the owner.** As Karima, I want to log in to a private area so that only I can add or change books.
   - Only one owner account exists; there is no public sign-up.
   - Logged-out visitors cannot call create, update, or delete endpoints.
2. **Import my Notion collection.** As Karima, I want to upload my Notion CSV export so that I don't retype 179 titles.
   - The import maps Title, Author, Status, Language, Quantity, Category, Sub Genre, Rating, Rented, and Location.
   - A summary shows how many rows were imported and lists the rows that failed and why.
   - Importing the same file twice does not create duplicates.
3. **Add, edit, and delete a book.** As Karima, I want to manage a book's details so that my collection stays accurate.
   - Required fields: title and author. Status defaults to To Be Read.
   - Price is stored but marked private (hidden from any future public view).
   - Deleting asks for confirmation.
4. **Find a book from my phone.** As Karima, I want to search and filter my collection on mobile so that I never buy a book I already own.
   - Search matches title and author, including partial words.
   - Filters: status, location, language, genre.
   - Usable on a 390 px-wide screen with touch targets of at least 44 px.
5. **See a book's location and copies.** As Karima, I want each book to show where it is and how many copies I own so that I know what's in Indonesia vs Singapore.
   - The library list shows location on every row.
   - A title with more than one copy is flagged, so duplicates are easy to review.

6) **Import my Goodreads ratings and reviews.** As Karima, I want to upload my Goodreads CSV export so that my reviews sit next to my collection.
   - The import reads My Rating, My Review, Date Read, and Exclusive Shelf.
   - Each Goodreads row is matched to a book by ISBN, then by title and author; unmatched rows are listed for manual review.
   - Importing a newer export updates existing reviews instead of duplicating them.

**Out of v1.0:** automatic Goodreads sync, dashboards, reading progress, lending, and anything public.

### v1.0 release status (2 Dec 2026)

All six stories shipped, and v1.0 was released on 2 Dec 2026 (git tag v1.0).

| Story | Status | Notes |
| --- | --- | --- |
| 1. Owner login | Done | Supabase Auth, public sign-up off, RLS on every table |
| 2. Import Notion collection | Done, descoped | One-time CSV upload plus SQL instead of an in-app importer: 179 titles, 183 copies |
| 3. Add, edit and delete | Done | Books and individual copies; delete asks for confirmation |
| 4. Find a book from my phone | Done | Search by title or author; filters for status, language and location (location owner-only) |
| 5. Book location and copies | Done | Location per copy; 168 Sidoarjo, 14 Singapore, 1 Jakarta to fix by hand |
| 6. Import Goodreads ratings and reviews | Done | Ratings and reviews for 85 books imported once from the Goodreads export; RSS sync moves to v1.3 |

Beyond the original stories, v1.0 also gained a bookshelf homepage (spines grouped by status), a covers catalog view for everyone, "Borrowed" and "Not on Goodreads" labels for the owner, and 8 books read but not owned (borrowed from NLB and friends).

## v1.1 scope: shelf redesign

v1.1 turns the homepage into an editorial bookshelf where every book looks different and can be opened to read its synopsis and my review. It was prioritised ahead of reading progress because the shelf is the first thing visitors see.

1. **Varied spines.** Each book gets its own colour, font and height; spine thickness follows the real page count.
2. **Books turn to show their cover.** On phones, the book nearest the middle opens once the shelf stops scrolling; on desktop, a book opens on hover after 0.2 s; tapping a spine opens it anywhere. The open book takes its own space, so neighbours stay visible.
3. **Book detail panel.** Tapping a cover opens the cover, rating, page count, language, read date, synopsis (five-line preview with "Read more" and its source), my review and a Goodreads link. The owner also gets an Edit button. Closes with ×, a tap outside or Esc.
4. **Data to support it.** ISBN, page count and Goodreads link added for 174 of 187 books from the Goodreads export; synopses fetched from Google Books and Open Library for 158 books.

### v1.1 release status (5 Dec 2026)

All four stories shipped through pull request #1 and are tagged v1.1.

**Out of v1.1:** synopses for the remaining 29 books (to add by hand), opening the detail panel from catalog cards, and server rendering for search engines and link previews.

## Decision log

Decisions made while building, newest first, so the reasoning survives the code.

| Date | Decision | Why |
| --- | --- | --- |
| 5 Dec 2026 | New changes go through a branch, a Vercel preview and a pull request | main always matches the live site, and previews can be tested on my phone first |
| 5 Dec 2026 | Removed the "Shelf 01" labels; review text set in Poppins | The labels added nothing; the large serif felt too heavy for longer reviews |
| 5 Dec 2026 | The open book takes its own space instead of covering its neighbours | Matches the reference design and keeps neighbouring spines readable |
| 5 Dec 2026 | On desktop, books open on hover after 0.2 s and the shelf doesn't move | A passing cursor shouldn't open every book or slide the shelf under the cursor |
| 5 Dec 2026 | On phones, a book opens only after the shelf stops scrolling | Opening books mid-scroll shifted their neighbours and made the shelf jitter |
| 5 Dec 2026 | Google Books API key kept only in the local .env, without the VITE\_ prefix | Requests without a key were rate-limited; without the prefix the key never reaches the browser |
| 5 Dec 2026 | The synopsis script writes SQL to review instead of writing to the database | No service-role key on my laptop, and I can check title-based matches before they go in |
| 5 Dec 2026 | Synopses come from Google Books, with Open Library as a fallback | Goodreads has no public API and its export contains no descriptions |
| 5 Dec 2026 | Store ISBN and page count on books | Page count sets spine thickness; ISBN unlocks synopsis lookups |
| 5 Dec 2026 | Shelf redesign becomes v1.1, ahead of reading progress | The shelf is what visitors see first, and it suits sharing my reading as a creator |
| 2 Dec 2026 | Catalog view opened to visitors; tags, locations and the Borrowed label stay owner-only | Covers are easier to browse than spines; the labels only matter to me |
| 2 Dec 2026 | "Not on Goodreads" stored as a tag in the existing tags table | Reuses the schema, and lets the Goodreads sync skip these books instead of flagging them as unmatched |
| 2 Dec 2026 | Borrowed books recorded as copies with ownership "borrowed"; the label shows when every copy is borrowed | No new table needed; a book with one owned copy still counts as owned |
| 2 Dec 2026 | Added 8 books read but not owned (NLB and friends) from Goodreads | Keeps my reading history complete, not just my collection |
| 2 Dec 2026 | Goodreads ratings replace Notion ratings | Goodreads allows half stars; Notion's star icons could not |
| 2 Dec 2026 | Goodreads reviews imported once via SQL instead of an in-app uploader | Same reasoning as the Notion import; ongoing updates come with the RSS sync |
| 30 Nov 2026 | Dropped Notion's "Rented" field | It tracked a book rental service that is now paused |
| 30 Nov 2026 | Descoped the in-app Notion importer | The migration is a one-time need; a CSV upload plus SQL did it in minutes |
| 29 Nov 2026 | Currency stored as lowercase codes (idr, sgd, krw, thb); cleared where no price | The Notion import stored "IDR" on every copy, even without a price |
| 29 Nov 2026 | Bookshelf homepage for visitors, covers catalog for the owner | Spines feel like a real shelf; covers are easier to scan when managing books |
| 28 Nov 2026 | Languages stored as ISO 639-1 codes (id, en, ko) with a check constraint | The Notion import stored full names, which mixed with codes from the form |
| 28 Nov 2026 | Location lives on each copy, limited to sidoarjo and singapore | A physical copy has a place; one title can sit in two cities |
| 28 Nov 2026 | Multi-table saves run in Postgres functions (add\_book, update\_book) | All-or-nothing writes: no half-saved books |
| 28 Nov 2026 | Owner-only writes enforced with RLS tied to my user ID | The UI hides buttons, but only the database can actually block changes |
| 28 Nov 2026 | Kept the existing React + Vite + Supabase project instead of Next.js + FastAPI | A working base and schema already existed, and the goal was to go live the same day |
| 28 Nov 2026 | Working name "Karima Library" at karima-library.vercel.app | Keep it simple now; revisit branding before the public launch (v2.0) |

## Release roadmap

Two releases have shipped (v1.0 on 2 Dec and v1.1 on 5 Dec 2026); reading progress comes next in v1.2, and the public profile still waits until the private side is stable.

&#91;embedded content: release roadmap · 6 releases, 1 gate\]

The shelf redesign moved ahead of reading progress, pushing the later private releases back by one version (see the Decision log). Releases stay ordered by dependency rather than dated.

## Success metrics

The north star is simple: I stop opening Notion for my books, and I never update the same thing twice. Targets below are first proposals, to be adjusted after a month of real use.

| Metric | Proposed target | How it's measured | From |
| --- | --- | --- | --- |
| Collection migrated | 100% of Notion titles imported, 0 duplicates | Import summary vs Notion row count | v1.0 |
| Notion retired | No Notion edits for books after launch | Self-reported, checked monthly | v1.0 |
| Duplicate purchases | 0 per year | Titles with copies > 1 added after launch | v1.0 |
| Double entry removed | Reviews written once (on Goodreads) appear in the app within 24 hours | Sync log: review date vs import date | v1.3 |
| Weekly use | App opened on 3+ days a week | Simple event log of owner sessions | v1.0 |
| Reading goal | 12+ books a year (at least one a month) | Finished books on the goal dashboard | v1.2 |
| Books returned | Every lent book has a borrower and a date; none older than 3 months unreturned | Lending tracker | v1.4 |
| Public reach | Baseline only: visitors and recommendations per month | Analytics and Recommend me submissions | v2.0 |

## Tech stack, constraints and open questions

A React + Vite frontend talks directly to Supabase (PostgreSQL, Auth and an auto-generated REST API); this replaced the earlier Next.js + FastAPI plan on 28 Nov 2026 (see Decision log).

| Layer | Choice |
| --- | --- |
| Frontend | React + Vite, plain CSS with light and dark themes |
| Backend | Supabase: PostgreSQL, Auth, Row Level Security, Postgres functions (add\_book, update\_book) |
| Data access | One service file per area in src/services, so the backend can change without touching components |
| Hosting | Vercel (frontend), Supabase (database) |
| Repo | GitHub karima-library (public); database changes logged in docs/database-changes.sql |
| Later | FastAPI for the scheduled Goodreads RSS sync (v1.3); Next.js if the public pages need server rendering for search and link previews (v2.0) |

**Constraints**

- **Goodreads has no official API for new developers** (no new keys since December 2020). Use the CSV export for the first import and shelf RSS feeds for ongoing sync. Shelf feeds only return the latest 100 books, which is enough for new updates. No scraping.
- **Solo builder, part-time,** learning React and SQL alongside Python coursework. Scope stays small per release.
- **Private data:** price and lending details must never reach public endpoints.

**Open questions**

- [ ] Who is the visitor? Summarise the X/Twitter posts into the secondary persona.
- [ ] Are the second copies of Serendipity and Jingga dalam Elegi true duplicate purchases?
- [ ] Refine the public bookshelf look and the product name before v2.0.

**Resolved**

- **NLB loans:** recorded as copies with ownership "borrowed", so they stay separate from owned books.
- **The 4 extra copies (183 vs 179):** 4 titles have 2 copies. For Cewek!!! one was a gift; for Laut Bercerita one is the 100th-printing edition.
- **"Rented" in Notion:** books available through a book rental service that is now paused; not migrated.

**Future ideas**

- **Book rental, revived:** a "can be rented" flag, rental records with due dates, and rental payments. A genuine fintech feature, and groundwork for the café library.
- **Price in IDR locked at purchase date:** store the converted price so totals don't move with today's exchange rate.
- **Cover photo upload** to Supabase Storage, alongside image URLs.
- **Add a book by ISBN** using Open Library.
