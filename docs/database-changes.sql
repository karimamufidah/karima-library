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