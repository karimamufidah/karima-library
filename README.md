# Karima Library

A personal, mobile-first reading tracker for my book collection across Indonesia and Singapore.

**Live:** [karima-library.vercel.app](https://karima-library.vercel.app)

![Bookshelf homepage](docs/screenshots/shelf.png)

## Why

My books were tracked in Notion and reviewed on Goodreads, so the data was split across two apps, and I couldn't easily tell which books were in which country. This app brings my collection, reading status, reviews and book locations into one place.

## Features

- Bookshelf and catalog views, grouped by reading status
- Search, plus filters by status, language and location
- Add, edit and delete books and their physical copies
- Ratings and reviews imported from Goodreads
- Owner-only editing; prices and locations stay private

## Tech stack

React + Vite, Supabase (PostgreSQL, Auth, Row Level Security), deployed on Vercel.

## Run locally

```bash
npm install
npm run dev
```

Add a `.env` file in the project root:

```
VITE_SUPABASE_URL=your-supabase-project-url
VITE_SUPABASE_ANON_KEY=your-supabase-publishable-key
```

## Docs

- PRD <!-- add link -->
- Database changes: [`docs/database-changes.sql`](docs/database-changes.sql)
