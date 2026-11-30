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

-- =============================================
-- 2026-11-29: Clean up currency on book copies
-- Notion import stored "IDR" on every copy, even without a price
-- =============================================
update book_copies set currency = null where price is null;
update book_copies set currency = lower(currency) where currency is not null;

alter table book_copies
add constraint book_copies_currency_check
check (currency in ('idr', 'sgd', 'krw', 'thb'));

-- =============================================
-- 2026-11-30: Fill book copy locations from the Notion export
-- Matches books by title (case-insensitive, trimmed).
-- Only fills copies whose location is still empty.
-- "Lebih Putih Dariku" (Jakarta in Notion) is handled separately.
-- =============================================
with notion (title, location) as (
  values
    ('Rantau 1 Muara', 'sidoarjo'),
    ('Ranah 3 Warna', 'sidoarjo'),
    ('Negeri 5 Menara', 'sidoarjo'),
    ('The Atlantis Gene - Gen Manusia Atlantis', 'sidoarjo'),
    ('Positive', 'sidoarjo'),
    ('Under Ex Control', 'sidoarjo'),
    ('Ronggeng Dukuh Paruk', 'singapore'),
    ('Dua Pasang Mata', 'sidoarjo'),
    ('Love on the Brain', 'sidoarjo'),
    ('Loathe to Love You', 'sidoarjo'),
    ('Celebrity Wedding', 'sidoarjo'),
    ('The Wanker', 'sidoarjo'),
    ('Retied', 'sidoarjo'),
    ('Untied', 'sidoarjo'),
    ('Autumn Rhapsody', 'sidoarjo'),
    ('King of Greed (King of Sin #3)', 'singapore'),
    ('King of Pride (King of Sin #2)', 'sidoarjo'),
    ('King of Wrath (King of Sin #1)', 'sidoarjo'),
    ('Twisted Lies (Twisted #4)', 'sidoarjo'),
    ('Twisted Hate (Twisted #3)', 'sidoarjo'),
    ('Twisted Games (Twisted #2)', 'sidoarjo'),
    ('Twisted Love (Twisted #1)', 'sidoarjo'),
    ('Laskar Pelangi', 'sidoarjo'),
    ('GRIT', 'sidoarjo'),
    ('Le Petit Prince - Pangeran Cilik', 'sidoarjo'),
    ('The Seven Year Slip', 'singapore'),
    ('Not A Perfect Wedding', 'sidoarjo'),
    ('Putih: Warna Kulit, Ras, dan Kecantikan di Indonesia Transnasional', 'sidoarjo'),
    ('Bilangan Fu', 'sidoarjo'),
    ('Beyond His Cold Heart 2', 'sidoarjo'),
    ('Beyond His Cold Heart 1', 'sidoarjo'),
    ('Meet Me at the Lake', 'sidoarjo'),
    ('Invitation Only', 'sidoarjo'),
    ('Inevitably in Love', 'sidoarjo'),
    ('Everything I Never Told You', 'sidoarjo'),
    ('The Power of Habit', 'sidoarjo'),
    ('Binding 13', 'sidoarjo'),
    ('The Supernova Era', 'sidoarjo'),
    ('Maybe Now', 'sidoarjo'),
    ('Living Simple, Free & Happy', 'sidoarjo'),
    ('Tell It To Naomi', 'sidoarjo'),
    ('Rapijali 1: Mencari', 'singapore'),
    ('Supernova: Ksatria, Puteri, dan Bintang Jatuh (Supernova #1)', 'sidoarjo'),
    ('Supernova: Akar', 'sidoarjo'),
    ('The Secret History', 'sidoarjo'),
    ('Dale Carnegie’s Scrapbook', 'sidoarjo'),
    ('Pasta Kacang Merah', 'sidoarjo'),
    ('Dealova', 'sidoarjo'),
    ('Cantik Itu Luka', 'sidoarjo'),
    ('Funny You Should Ask', 'sidoarjo'),
    ('Good Girl Complex (Avalon Bay #1)', 'sidoarjo'),
    ('The Graham Effect (Campus Diaries #1)', 'sidoarjo'),
    ('People We Meet On Vacation', 'sidoarjo'),
    ('Seni Mencintai', 'singapore'),
    ('Serendipity', 'sidoarjo'),
    ('Sekeping Hati', 'sidoarjo'),
    ('Dia Tanpa Aku', 'sidoarjo'),
    ('Still…', 'sidoarjo'),
    ('Cewek!!!', 'sidoarjo'),
    ('Jingga untuk Sendyakala Part 2 (Jingga dan Senja #5)', 'sidoarjo'),
    ('Jingga untuk Sendyakala Part 1 (Jingga dan Senja #4)', 'sidoarjo'),
    ('Jingga untuk Matahari (Jingga dan Senja #3)', 'sidoarjo'),
    ('Jingga dan Senja (Jingga dan Senja #1)', 'sidoarjo'),
    ('Fairish', 'sidoarjo'),
    ('Jingga dalam Elegi (Jingga dan Senja #2)', 'sidoarjo'),
    ('Tomorrow and Tomorrow and Tomorrow', 'sidoarjo'),
    ('Animal Farm', 'sidoarjo'),
    ('Aku Bukannya Menyerah, Hanya Sedang Lelah', 'sidoarjo'),
    ('Backstreet Aja', 'sidoarjo'),
    ('The Vegetarian', 'sidoarjo'),
    ('Wildfire', 'sidoarjo'),
    ('Never Gonna Happen', 'sidoarjo'),
    ('Filosofi Teras', 'sidoarjo'),
    ('The Alpha Girl’s Guide', 'sidoarjo'),
    ('Satine', 'sidoarjo'),
    ('The Architecture of Love', 'sidoarjo'),
    ('Winter in Tokyo (Season #3)', 'sidoarjo'),
    ('Spring in London (Season #4)', 'sidoarjo'),
    ('In a Blue Moon', 'sidoarjo'),
    ('Sunshine Becomes You', 'sidoarjo'),
    ('Autumn in Paris (Season #2)', 'sidoarjo'),
    ('Summer in Seoul (Season #1)', 'sidoarjo'),
    ('Morning Sunshine', 'sidoarjo'),
    ('Chicken Soup for the Woman’s Soul', 'sidoarjo'),
    ('Atomic Habits', 'sidoarjo'),
    ('Ketika Aku Tak Tahu Apa yang Aku Inginkan', 'sidoarjo'),
    ('Wish You Were Here', 'sidoarjo'),
    ('Black Showman dan Pembunuhan di Kota Tak Bernama', 'singapore'),
    ('Masquerade Hotel', 'singapore'),
    ('Silent Parade', 'sidoarjo'),
    ('A Midsummer’s Equation', 'singapore'),
    ('Tragedi Pedang Keadilan', 'sidoarjo'),
    ('Devotion of Suspect X', 'sidoarjo'),
    ('Salvation of a Saint', 'sidoarjo'),
    ('Keajaiban Toko Kelontong Namiya', 'sidoarjo'),
    ('The Newcomer - Pembunuhan di Nihonbashi', 'sidoarjo'),
    ('Malice', 'sidoarjo'),
    ('Before I Let Go', 'sidoarjo'),
    ('Ini Buku Strategi', 'sidoarjo'),
    ('The Great Alone', 'sidoarjo'),
    ('Amba', 'sidoarjo'),
    ('Pernikahan Status', 'sidoarjo'),
    ('The Fine Print (Dreamland Billionaires #1)', 'sidoarjo'),
    ('Pulang', 'sidoarjo'),
    ('Namaku Alam Jilid 1', 'singapore'),
    ('Malam Terakhir', 'sidoarjo'),
    ('Laut Bercerita', 'sidoarjo'),
    ('Nadira', 'sidoarjo'),
    ('How Much Land Does a Man Need?', 'sidoarjo'),
    ('Mile High (Windy City #1)', 'singapore'),
    ('Things We Never Got Over (Knockemout #1)', 'sidoarjo'),
    ('Sebuah Seni Untuk Bersikap Bodo Amat', 'sidoarjo'),
    ('Sean & Valeria', 'sidoarjo'),
    ('Rayhan & Angela', 'sidoarjo'),
    ('What Would You Do If You Weren’t Afraid?', 'sidoarjo'),
    ('Selene: Putri Sang Cleopatra', 'sidoarjo'),
    ('Nefertari: Sang Ratu Heretik', 'sidoarjo'),
    ('Becoming', 'sidoarjo'),
    ('Petualangan Don Quixote', 'sidoarjo'),
    ('Pachinko', 'sidoarjo'),
    ('He Loves Her Till The End', 'sidoarjo'),
    ('Circle of Love', 'sidoarjo'),
    ('The Psychology of Money', 'sidoarjo'),
    ('Pasien', 'sidoarjo'),
    ('Sebelum Berpisah', 'sidoarjo'),
    ('No Longer Human', 'sidoarjo'),
    ('Dilan 1990 (Dilan #1)', 'sidoarjo'),
    ('Because the Baby', 'sidoarjo'),
    ('Babel', 'sidoarjo'),
    ('Maps', 'sidoarjo'),
    ('Gadis Kretek', 'sidoarjo'),
    ('Wedding Debt', 'sidoarjo'),
    ('The Book of Membuat Prioritas', 'sidoarjo'),
    ('Jangan Membuat Masalah Kecil Jadi Masalah Besar', 'sidoarjo'),
    ('Cruel King (Royal Elite #0)', 'singapore'),
    ('Rich Dad Poor Dad', 'sidoarjo'),
    ('The General’s Wife: Regeneration Part 1', 'sidoarjo'),
    ('The General’s Wife: Revolution', 'sidoarjo'),
    ('Emperor’s Consort', 'sidoarjo'),
    ('When in Rome (When in Rome #1)', 'sidoarjo'),
    ('How to Belong', 'sidoarjo'),
    ('More Days at the Morisaki Bookshop', 'sidoarjo'),
    ('Days at the Morisaki Bookshop', 'sidoarjo'),
    ('Convenience Store Woman - Gadis Minimarket', 'sidoarjo'),
    ('Sjahrir: Peran Besar Bung Kecil', 'sidoarjo'),
    ('Wiji Thukul: Teka-Teki Orang Hilang', 'sidoarjo'),
    ('Tentang Suatu Tempat di Wilayah Kinki', 'singapore'),
    ('After Wedding', 'sidoarjo'),
    ('Yang Tak Kunjung Padam', 'sidoarjo'),
    ('Seks dalam Ketetapan Negara dan Tuhan', 'sidoarjo'),
    ('Dari Dalam Kubur', 'singapore'),
    ('Pembuhunan Zodiak Tokyo (The Tokyo Zodiac Murders)', 'sidoarjo'),
    ('Pembuhunan di Rumah Miring (Murder in the Crooked House)', 'sidoarjo'),
    ('Deep Diving', 'sidoarjo'),
    ('GERPOLEK Gerilya-Politik-Ekonomi', 'sidoarjo'),
    ('Aksi Massa', 'sidoarjo'),
    ('Educated', 'sidoarjo'),
    ('Carrie Soto Is Back', 'sidoarjo'),
    ('Bulan (Bumi #2)', 'sidoarjo'),
    ('Bumi (Bumi #1)', 'sidoarjo'),
    ('Teruslah Bodoh Jangan Pintar', 'sidoarjo'),
    ('Berjuta Rasanya', 'sidoarjo'),
    ('Building a Second Brain', 'sidoarjo'),
    ('The Naked Traveler 4', 'sidoarjo'),
    ('The Naked Traveler 2', 'sidoarjo'),
    ('The Naked Traveler 3', 'sidoarjo'),
    ('Teka-Teki Gambar Aneh', 'sidoarjo'),
    ('Teka-Teki Rumah Aneh', 'sidoarjo'),
    ('A Day at the Beach Hut', 'sidoarjo'),
    ('Babad Tanah Jawi', 'sidoarjo'),
    ('Einstein: His Life and Universe', 'sidoarjo'),
    ('Almond', 'singapore'),
    ('The List', 'sidoarjo'),
    ('Irian Barat', 'sidoarjo'),
    ('The First Frost (Book II)', 'sidoarjo'),
    ('The First Frost (Book I)', 'sidoarjo'),
    ('As Long As the Lemon Trees Grow', 'sidoarjo'),
    ('토끼 집을 돌려줘', 'sidoarjo')
)
update book_copies c
set location = n.location,
    updated_at = now()
from books b
join notion n on lower(trim(b.title)) = lower(trim(n.title))
where c.book_id = b.id
  and c.location is null
returning c.id as copy_id, b.title, c.location;