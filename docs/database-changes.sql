-- 2026-11-28: add location to book copies
alter table book_copies
add column location text
check (location in ('sidoarjo', 'singapore'));