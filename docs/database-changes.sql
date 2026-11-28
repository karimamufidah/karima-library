-- =============================================
-- 2026-11-28: RLS policies
-- =============================================
create policy "Anyone can read books"
on books for select
using (true);

-- =============================================
-- 2026-11-28: Add location to book copies
-- =============================================
alter table book_copies
add column location text
check (location in ('sidoarjo', 'singapore'));

-- =============================================
-- 2026-11-28: add_book function
-- =============================================
create or replace function add_book(
  p_title text,
  p_authors text[],
  p_book_type text,
  p_status text,
  p_location text,
  p_ownership_type text,
  p_condition text,
  p_cover text default null,
  p_language text default null,
  p_is_gifted boolean default false,
  p_price numeric default null,
  p_currency text default null,
  p_buy_date date default null,
  p_store text default null
)
returns bigint
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_book_id bigint;
  v_author_name text;
  v_author_id bigint;
begin
  if coalesce(trim(p_title), '') = '' then
    raise exception 'Title is required';
  end if;

  if p_authors is null or array_length(p_authors, 1) is null then
    raise exception 'At least one author is required';
  end if;

  -- 1. Books
  insert into books (title, cover, book_type, language)
  values (trim(p_title), nullif(trim(p_cover), ''), p_book_type, p_language)
  returning id into v_book_id;

  -- 2 & 3. Author and its relationship with book
  foreach v_author_name in array p_authors loop
    v_author_name := trim(v_author_name);
    continue when v_author_name = '';

    insert into authors (name)
    values (v_author_name)
    on conflict (name) do update set name = excluded.name
    returning id into v_author_id;

    insert into book_authors (book_id, author_id)
    values (v_book_id, v_author_id)
    on conflict do nothing;
  end loop;

  -- 4. Reading status
  insert into reading_status (book_id, status)
  values (v_book_id, p_status);

  -- 5. Book copies
  insert into book_copies (
    book_id, location, ownership_type, condition, is_gifted,
    price, currency, buy_date, store
  )
  values (
    v_book_id, p_location, p_ownership_type, p_condition,
    coalesce(p_is_gifted, false),
    p_price, p_currency, p_buy_date, nullif(trim(p_store), '')
  );

  return v_book_id;
end;
$$;

-- Only logged in user can call this function
revoke execute on function add_book from public, anon;
grant execute on function add_book to authenticated;

-- =============================================
-- 2026-11-28: updated_book function
-- =============================================

create or replace function update_book(
  p_book_id bigint,
  p_title text,
  p_authors text[],
  p_book_type text,
  p_status text,
  p_cover text default null,
  p_language text default null
)
returns void
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_author_name text;
  v_author_id bigint;
begin
  if coalesce(trim(p_title), '') = '' then
    raise exception 'Title is required';
  end if;

  if p_authors is null or array_length(p_authors, 1) is null then
    raise exception 'At least one author is required';
  end if;

  -- 1. Informasi buku
  update books
  set title = trim(p_title),
      cover = nullif(trim(p_cover), ''),
      book_type = p_book_type,
      language = p_language,
      updated_at = now()
  where id = p_book_id;

  if not found then
    raise exception 'Book % not found or not allowed', p_book_id;
  end if;

  -- 2. Penulis: hapus hubungan lama, pasang yang baru
  delete from book_authors where book_id = p_book_id;

  foreach v_author_name in array p_authors loop
    v_author_name := trim(v_author_name);
    continue when v_author_name = '';

    insert into authors (name)
    values (v_author_name)
    on conflict (name) do update set name = excluded.name
    returning id into v_author_id;

    insert into book_authors (book_id, author_id)
    values (p_book_id, v_author_id)
    on conflict do nothing;
  end loop;

  -- 3. Status baca: perbarui, atau buat kalau belum ada
  insert into reading_status (book_id, status)
  values (p_book_id, p_status)
  on conflict (book_id) do update
  set status = excluded.status,
      updated_at = now();
end;
$$;

revoke execute on function update_book from public, anon;
grant execute on function update_book to authenticated;

-- =============================================
-- 2026-11-28: Standardize language codes
-- Notion CSV import stored full names; switch to ISO 639-1 codes
-- =============================================
update books set language = 'id' where language = 'Bahasa Indonesia';
update books set language = 'en' where language = 'English';
update books set language = 'ko' where language = 'Korean';

alter table books
add constraint books_language_check
check (language in ('id', 'en', 'ko'));