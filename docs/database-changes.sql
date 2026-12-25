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

-- =============================================
-- 2026-12-02: Import ratings and reviews from the Goodreads export
-- One row per book; matched by title (case-insensitive, trimmed).
-- Updates a book's existing review, or adds one if it has none.
-- =============================================
with goodreads (title, rating, review, read_at) as (
  values
    ('A Midsummer’s Equation', 5.0, 'Plot twistnya rumit bgttt tapi seruuu', '2026-08-07'::date),
    ('Aksi Massa', 3.0, 'Bagian awal buku mudah dimengerti. Isinya sangat erat dengan sejarah Indonesia yang belum pernah aku baca di bangku sekolah. Tapi di pertengahan hingga akhir buku saya merasa bahasanya terlalu kompleks dan butuh dibaca berulang kali', '2025-06-27'::date),
    ('Aku Bukannya Menyerah, Hanya Sedang Lelah', 4.0, 'Penuh dengan words of affirmation. Bacaannya ringan. Isi bukunya tentang how to love yourself and why you should love yourself', '2023-05-19'::date),
    ('Animal Farm', 4.5, 'Harusnya di bagian terakhir Napoleon jadi babi guling', '2025-10-04'::date),
    ('Autumn Rhapsody', 0.5, 'Banyak typo, plotnya janggal, dan menurut saya ada beberapa hal yang ngga logis', '2024-01-23'::date),
    ('Babel', 5.0, null, null::date),
    ('Backstreet Aja', 1.0, 'Nope, tapi plot twist-nya kocak', '2026-01-04'::date),
    ('Berjuta Rasanya', 4.0, 'Bagus!!! And my top three goes to: Cinta Zooplankton, Cintanometer, dan Kupu-Kupu Monarch', '2024-07-17'::date),
    ('Beyond His Cold Heart 1', 4.5, '4.5 stars! Surprisingly it’s very good', '2024-07-26'::date),
    ('Beyond His Cold Heart 2', 4.0, 'What a sweet ending!
Sebenarnya udah bisa ketebak siapa pelakunya, mungkin itu yang membuat saya agak ragu di pertengahan cerita untuk melanjutkan buku ini. Tapi ternyata ada plottwist yang cukup bikin saya kaget dan membuat reading pace saya meningkat karena ceritanya mendadak seru hehe. Selain itu saya juga suka dengan style tulisannya', '2025-04-23'::date),
    ('Bumi (Bumi #1)', 3.0, 'Agak bingung karena hampir the whole story plot nya ada di Bulan tapi judulnya Bumi 😂
Meskipun Ra karakter utamanya, entah kenapa aku ga terlalu suka. Si Ra itu keras kepala banget, apalagi yang di akhir cerita yang bikin semuanya runyam. Tapi ya mungkin itu karakter anak remaja.
Mungkin ekspektasiku terlalu tinggi atau memang buku ini ngga cocok sama aku. Aku baca buku ini karena banyak yang baca dan ngasih review bagus. Aku juga tertarik sama cover series nya. Tapi kayaknya bakal pikir-pikir ulang buat baca semuanya kalo ceritanya mirip-mirip.', '2024-05-13'::date),
    ('Cantik Itu Luka', 4.0, 'Jalan cerita yang penuh misteri. Banyak plot twist di dalamnya. Semua karakter dalam tokoh di novel ini abnomal. Pemilihan kata untuk menggambarkan sebuah kejadian sangat vulgar tapi itu sepertinya karakter si penulis. Tapi overall buku ini bagus sih. One of books you have to read once in your lifetime', '2024-01-17'::date),
    ('Celebrity Wedding', 1.0, 'It was difficult to finish this book.
Sebenarnya premisnya oke, tapi character development-nya big no. Untuk ukuran tokoh berumur 30an karakternya immature, bahkan sampai akhir cerita pun saya masih merasa kedua tokoh utama tidak memiliki chemistry atau emotional connection. Masalah dan penyelesaiannya pun terlalu berbelit-belit to the extent that I felt sick of it', '2026-03-09'::date),
    ('Cewek!!!', 5.0, 'Akhirnya saya berkesempatan buat baca novel ini lagi! Nggak pernah bosan dengan karya mba Esti, dan yang paling saya suka adalah novel ini. Ceritanya ringan tapi komplit! Nggak melulu soal percintaan, tapi kisah tentang persahabatan tokoh di dalamnya juga patut diacungi jempol. Selalu amaze dengen ide-ide gila Langen cs yang sering bikin saya jadi nyengir bahkan ketawa saat membaca. I strongly recommend this book to everyone!', '2025-05-12'::date),
    ('Circle of Love', 0.25, 'Unfortunately this platform doesn’t support minus ratings', '2024-07-05'::date),
    ('Convenience Store Woman - Gadis Minimarket', 4.0, 'Bacaan yang ringan tapi tersirat pesan di dalamnya. Permasalahan Keiko sangat relate dengan zaman sekarang dimana orang-orang menuntut kita untuk sama dengan mereka. Padahal setiap orang memiliki fase hidup berbeda', '2024-06-09'::date),
    ('Cruel King (Royal Elite #0)', 4.5, '4.5/5

Officially entering Rina Kent’s universe! This book was entertaining and I like the plot twist', '2026-09-02'::date),
    ('Days at the Morisaki Bookshop', 3.0, 'Actually I’d expected more from this book. To be frank, I wasn’t into the story but I love Satoru’s point of view about living his life. “It’s important to stand still sometimes. Think of it as a little rest in the long journey of your life. This is your harbor. And your boat is just dropping anchor here for a little while. And after you’re well rested, you can set sail again”. 

This book motivates me to do more travels in my young ages so I wouldn’t be disappointed when I’m becoming old someday.', '2024-12-22'::date),
    ('Dealova', 1.0, 'Sorry bgt tapi menurut aku ini overrated. Banyak plot hole di novel ini. To be honest aku ga tau apa yang bikin ini populer. Aku cuma tau filmnya tapi belum nonton karena emang berniat baca novelnya dulu. Tapi setelah baca novelnya aku jadi ngga tertarik buat nonton filmnya :(', '2025-08-18'::date),
    ('Devotion of Suspect X', 5.0, 'Plot twist nya selalu dapet', '2026-04-11'::date),
    ('Dia Tanpa Aku', 2.0, 'Surprisingly ngga kayak novelnya mba Esti yang lain yang menurutku sangat page turner. Pas aku baca ini entah kenapa ngantuk mulu. Tokohnya masih kerasa bocah banget, apalagi si Citra karena diceritakan punya karakter yang usil dan sering ngisengin temennya. Lumayan ketolong sama endingnya sihh', '2025-08-16'::date),
    ('Dilan 1990 (Dilan #1)', 3.0, 'B aja sih. Ceritanya mudah dibaca, chapter-nya pendek-pendek dan ada ilustrasinya juga', '2025-06-16'::date),
    ('Educated', 5.0, '“The most powerful determinant of who you are is inside you”', '2023-08-13'::date),
    ('Emperor’s Consort', 2.0, 'Awalnya tidak sengaja melihat buku ini di event BBW. Karena familiar sama penulis akhirnya saya memutuskan untuk membeli buku ini. 

Secara keseluruhan, penulis cukup baik dalam membangun konflik cerita. Ada beberapa plot twist yang tidak terduga. Di awal cerita, kepolosan dan keluguan Aiko (pemeran utama wanita) membuat saya tersenyum sendiri karena lucu. Namun lama kelamaan saya berpikir sepertinya karakter Aiko terlalu polos cenderung seperti anak-anak padahal harusnya bisa sedikit lebih dewasa. Untuk karakter Kaisa Shen, penggambarannya di awal cukup mengerikan. Memiliki sifat diktator, berwibawa, dan kejam. Tapi setiap kali ada konflik dengan Aiko, saya merasa sifatnya malah seperti bocah tantrum yang ingin dibelikan mainan. Saya merasa ini seperti grooming karena perbedaan umur yang jauh dan si Aiko masih di bawah umur (16 tahun). Bahkan di awal diceritakan bahwa Kaisar Shen jatuh cinta saat umur Aiko 10 tahun sedangkan saat itu ia sudah berusaia 21 tahun. Selain itu, karakter Tabib Zhou juga menurut saya kekanak-kanakan tapi cukup menghibur sedikit. Diantara semua tokoh, menurut saya pengembangan karakter yang paling baik adalah Hiro. Meskipun ia yang paling muda diantara semua tokoh laki-laki, Hiro dapat memikirkan solusi yang lebih bijak dan dewasa, bahkan dibandingkan dengan Kaisar Shen. 

Untuk penulisannya, terdapat typo yang bisa dibilang tidak sedikit.', '2024-04-15'::date),
    ('Fairish', 4.0, 'I have had this novel for a long time. The story is so lovely and Esti Kinasih''s work has been a must-read for me since I was in high school.', '2024-07-04'::date),
    ('GERPOLEK Gerilya-Politik-Ekonomi', 3.0, 'Pembahasan terkait perang ekonomi masih sangat relate di era sekarang', '2025-08-23'::date),
    ('Gadis Kretek', 5.0, 'Ceritanya ringan dan bikin nagih untuk baca terus! Konfliknya nggak terlalu complicated. Cocok untuk pemula yang ingin meningkatkan hobi membaca', '2023-09-18'::date),
    ('He Loves Her Till The End', 4.0, 'I read this book when I was in junior high school, perhaps around 2012-2013, and I decided to re-read again in my mid 20s. This novel was reminiscent of my pure of joy era. Lol. I understood that the problem in this story was very classic but it gave me a lot of lesson learn. 

First and foremost, please be honest to yourself. The main character, Gadis, was naive and I think it’s very common issue for teenager. Secondly, donnot trust people easily, even tho it’s your close friends. And last but not least, be grateful for everything that you have :)', '2024-06-30'::date),
    ('How Much Land Does a Man Need?', 5.0, 'It’s short but meaningful', '2026-02-17'::date),
    ('In a Blue Moon', 2.0, 'I’m sorry but… I didn’t get the spark', '2025-11-02'::date),
    ('Inevitably in Love', 1.0, 'I know this is a fiction novel but it is exaggerated. Banyak banget inconsistency di cerita ini. Beberapa di antaranya:

Halaman 72 — Di paragraf ke-4 disebutkan Tavella mengalami deja vu terakhir kali ke restoran tersebut 4 tahun yang lalu. Tapi di paragraf terakhir pada halaman yang sama disebutkan 2 tahun yang lalu ketika masih menikah bersama Marshall, mereka berdua sering kali menghabiskan waktu di restoran tersebut.

Halaman 107 — Alia memulai topik pembicaraan dengan menanyakan kabar Marshall tapi di beberapa kalimat selanjutnya dia bilang “Bisa kita berhenti membicarakan Marshall?”. I was like ???? 

Halaman 113 — I never met seorang pelayan tanya ke customer “Maaf, apa password-nya?” pada saat dimintai tolong untuk memoto. Dude that is confidential thing :/

Halaman 163 — Di awal diceritakan kalau Tania adalah saudara sepupu Tavella but this page stated “sedangkan Tania menatap temannya (Tavella) dengan tatapan tidak percaya”.

Halaman 266 — Inconsistency Conrad menggunakan “kamu” dan “lo” pada saat berbicara dengan Marshall. Idk it’s bothering me.

Halaman 271 — Ini yang paling aneh. Di pertengahan buku (I didn’t recall which page) diceritakan sebelum Marshall kembali dari Houston ke Jakarta, hubungan mereka merenggang karena rasa bersalah Tavella terhadap Alia. Saat Marshall sampai di rumah dan bertemu dengan Caki, ART mereka, ia menanyakan keberadaan Tavella dan mengapa Tavella tidak memasak untuknya. On the other hand, pada saat itu Tavella pergi ke apartment Alia dan menunggui Alia yang sedang sakit hingga pulih. BUT in this chapter, another story came up! Does it have multiple universe? Lol. Di halaman 271 diceritakan bahwa Tavella memergoki Alia menjemput Marshall ke bandara! Dan sebelum itu Tavella menyempatkan masak sebelum menuju ke bandara. That’s very strange….

Halaman 300 — Inconsistency mbak-mbak penjual makanan memanggil Tavella “mbak” dan “non”.

Halaman (lupa) — Why does she (Tavella) always have problem with parking lot? Beberapa plot menyebutkan dia susah menemukan mobilnya di parkiran. However, from the beginning of the story, it stated that she came from a RICH family. Why she didn’t use valey parking instead?!?!

Saya merasa kesal dengan Tavella. She looks strong enough and she often gaslight Marshall, mostly about their past issues. But whenever Tavella berhadapan dengan Alia atau Alissa (ibu Alia) dia malah kena gaslight mulu dan iya-iya aja. 

Dan untuk endingnya anti-klimaks banget. Saya kira dengan banyak huru-hara tidak jelas pada cerita tersebut setidaknya akan mendapatkan ending yang jelas tapi ternyata tidak.

Anyway, keep fighting Cecil! I write this cause I support you!', '2024-06-16'::date),
    ('Invitation Only', 4.0, 'It’s a huge enhancement knowing that this book is her 2nd released. 

The story is so sweet! And the cover is insanely beautiful. Maybe I should get some of her new works <3', '2024-06-23'::date),
    ('Jingga dalam Elegi (Jingga dan Senja #2)', 5.0, 'I shed my tears when Ari opened the gifts and the messages from his mom and twin brother :’D

Nggak tau kenapa buku-buku Esti Kinasih yang sudah aku baca selalu mengingatkanku pada era awal tahun 2000-an yang masih jaman serba analog, and it makes me wanna go back to that moment', '2025-01-12'::date),
    ('Jingga dan Senja (Jingga dan Senja #1)', 5.0, 'I read this for the second time. Pertama kali baca buku ini waktu SMP (2012). This book had me a little throwback ke jaman pulang sekolah jam 13:00 and then tidur siang dan sorenya lanjut les. I really miss the old days T_T. Since the series has already completed, I decided to re-read this book and collect all of them', '2024-12-24'::date),
    ('Jingga untuk Matahari (Jingga dan Senja #3)', 5.0, 'Aku inget banget nungguin buku ini terbit bertahun-tahun. Saking lamanya malah sempet dianggap rumor, hahaha. And fortunately aku berkesempatan buat baca buku ini!

Di awal sebenernya agak bingung kok ceritanya si Tari udah pacaran sama Ari, soalnya di ending buku Jingga Dalam Elegi ngga secara gamblang dijelaskan meskipun di sepanjang cerita juga sebenernya udah keliatan mereka saling suka.

Aku kira Jingga series ini mirip kayak buku-buku Esti Kinasih yang lain, yang mana mengusung percintaan remaja dan persahabatan. Tapi di seri ini juga mengangkat tema keluarga, terutama di buku Jingga untuk Matahari. Di buku ini agak disayangkan nggak banyak scene lucu dan romantis Ari-Tari karena lebih membahas permasalahan di keluarga Ata-Ari.

Pas baca bagian Ata pertama kali bertemu Papa sejak pindah ke Jakarta dan kemudian dia membeberkan fakta yang sebenernya ke Ari, aku langsung nurunin buku dan memandang kosong ke tembok kamar. Bener-bener speechless.

Perasaan pas baca buku ini bener-bener campur aduk. Adegan kocak pengawalan Ata-Ari di sekolah oleh temen-teman cowoknya, sampai bagian pertemuan Ari-Tari di taman favorit Ari, yang ada patung perempuan kebaya membawa kendi di tengah kolam, yang bikin mataku ikutan berkaca-kaca.

Menurut aku, di sini peran Tari agak kurang. Idk, I think she can do better sebagai ceweknya Ari. Tari kurang jadi “cegil” buat Ari wkwk. Tapi overall ceritanya bagus!! Ngga sabar buat baca buku ke-4 nya', '2025-05-18'::date),
    ('Jingga untuk Sendyakala Part 1 (Jingga dan Senja #4)', 5.0, 'Saking penasarannya, I finished this book less than a day! 

Di sini Tari mulai beraksi. Agak nyesek baca momen Ari-Tari bubaran, kayak, kenapa harus bubar?!?! Rating sempurna aku kasih karena buku ini bener-bener bikin penasaran.', '2025-05-19'::date),
    ('Jingga untuk Sendyakala Part 2 (Jingga dan Senja #5)', 5.0, 'AKHIRNYA BISA TIDUR NYENYAK!!

Aku sangat amat bersyukur bisa membaca series ini dengan semua buku yang sudah terbit, komplit. Nggak bisa ngebayangin kalo bacanya masih bersambung, pasti jengkel banget karena saking penasarannya!

Di awal membaca buku terakhir Jingga series sempat terbesit pikiran kalau ini bakalan sad ending, atau open ending. Sumpah kalau beneran begitu, aku pasti bakal langsung ngasih rating jelek! Wkwk. Untungnya enggak, hehe.

Di buku ini Tari beneran keren banget. Ini ngejawab rasa kecewaku saat baca buku sebelumnya, yang mana Tari terlihat useless. Di sini Tari bahkan benar-benar menjadi sosok penerang. Usaha yang menguras tenaga, pikiran, bahkan hati, patut diacungi jempol!

Sempet dibuat nangis dengan adegan reunian Ata-Ari-Papa. Narasinya amat sangat mengharukan. Apa yang telah dilakukan Papa untuk anak kembarnya bikin hati jadi nyesek. 

Akhir yang sangat manis untuk keluarga Ata-Ari, hubungan Ari-Tari dan juga kembalinya Angga dengan cinta pertamanya. Buku ini bener-bener page turner banget! Siapapun yang baca review ini, aku sangat amat merekomendasikan baca bukunya saja tanpa menonton TV seriesnya. Buku ini jauuuhhhh lebih indah. Beneran, nggak bohong!

Meskipun ada penyesuaian teknologi, dari buku pertama yang pakai media SMS namun di buku ketiga yang mulai mengadaptasi aplikasi chatting (WhatsApp) sebagai media komunikasi antar tokoh di dalamnya, karena rentang waktu terbit antara buku kedua dengan ketiga cukup lama, hal itu tetap nggak menyurutkan aku buat ngasih rating sempurna untuk series ini. 

Makasih banget mba Esti, gara-gara baca buku ini, seharian aku nggak fokus kerja sampe akhirnya bener-bener namatin buku 582 halaman ini dalam waktu kurang dari 24 jam :) tapi gapapa akhirnya aku bisa tidur nyenyak hahaha', '2025-05-19'::date),
    ('Keajaiban Toko Kelontong Namiya', 5.0, 'Kemana aja aku baru baca buku ini??? Sooo heartwarming!!', '2026-03-20'::date),
    ('Ketika Aku Tak Tahu Apa yang Aku Inginkan', 3.0, 'Isi buku ini tidak hanya tulisan dari penulis tapi mengutip banyak tulisan dari penulis lain juga. Ada beberapa kalimat yang relate dengan saya tapi banyak juga yang tidak', '2023-08-25'::date),
    ('King of Wrath (King of Sin #1)', 5.0, 'Love it!!', '2024-12-25'::date),
    ('Laut Bercerita', 4.0, 'Pertama kali baca novel dengan timeline maju mundur. Tapi overall bagus karena penulisannya mudah dipahami. Setelah membaca ini saya jadi tertarik untuk mengetahui sejarah Indonesia', '2023-12-27'::date),
    ('Le Petit Prince - Pangeran Cilik', 5.0, 'Terkadang menjadi dewasa terasa melelahkan, bahkan hanya sekedar membuat imajinasi. Kenyataan membuat kita, orang dewasa, menjadi perhitungan yang merasa semua hal bernilai angka. 

Buku ini berisi nilai-nilai yang sangat implisit. Setiap orang bebas untuk menginterpretasikannya. Setelah membaca ini, saya sangat menyadari, terkadang manusia menjadi lupa dengan apa yang menjadi tujuannya karena terlalu sibuk. Sibuk dengan rutinitas, sibuk dengan hal-hal tidak penting, bahkan sibuk mengerjakan hal yang bukan menjadi tujuannya.', '2025-05-13'::date),
    ('Malam Terakhir', 2.0, 'Saya hanya mampu mencerna 3 dari 9 cerita pendek di buku ini. Susah sekali untuk menelaah jalan ceritanya karena banyak kalimat implisit', '2024-05-22'::date),
    ('Malice', 5.0, 'I was flabbergasted', '2025-11-17'::date),
    ('More Days at the Morisaki Bookshop', 4.0, 'I cried. This is better than the previous one', '2025-05-31'::date),
    ('Morning Sunshine', 1.0, 'Plotnya secepat kilat. Konflik yang cliche dan terlalu nggak masuk akal. Mirip kayak cerita FTV', '2025-05-29'::date),
    ('Nadira', 3.0, 'Bukan bacaan yang ringan karena di dalamnya mengisahkan hidup Nadira yang cukup rumit. Beberapa mengandung bahasa kiasan yang membuat saya sedikit bingung untuk menerka maksudnya. 

Mendekati akhir cerita, terdapat plot twist yang membuat saya sedikit kesal dengan Nadira. Saya menjadi kasihan dengan tokoh-tokoh lain yang menjadi dampak sikap plin-plan Nadira.', '2024-04-19'::date),
    ('Not A Perfect Wedding', 1.0, 'Ini kalo aku kulitin satu per satu bakal panjang banget dan pegel ngetiknya. Intinya cuma satu, don’t ever think to read this book!!! It''s literally a waste of time', '2025-12-29'::date),
    ('Pasien', 3.5, '3,5⭐️
Premisnya oke tapi ceritanya kurang deep. Harusnya kalau polisi yang bener pasti ngecek alibi sekampung satu-satu, apalagi ini korbannya banyak. Tapi kalau di sini kayaknya ngga boleh berharap lebih wkwk. Terus vibesnya kayak lagi baca novel terjemahan dengan gaya yang kaku. Apalagi tokohnya digambarkan masih usia muda, jadi kurang match aja kalau pembawaanya formal banget. Lastly, aku masih bingung maksudnya bab terakhir tuh gimana…', '2026-05-03'::date),
    ('Pasta Kacang Merah', 5.0, 'I bawled my eyes out during the last two chapters. I actually hoped Sentaro would open his own dorayaki shop at the end of this book', '2026-02-15'::date),
    ('Pernikahan Status', 0.25, 'What did I just read…? The whole story is nonsense. I deserve MUCH better', '2025-09-03'::date),
    ('Petualangan Don Quixote', 2.0, 'It actually has a good lesson, but I was confused at the beginning and felt annoyed throughout the story.', '2025-12-13'::date),
    ('Positive', 2.0, 'I know it’s just a story tapi tokoh Kinari keras kepala banget dan suka overthinking dengan spekulasinya sendiri. Endingnya juga kurang smooth. Terus saya juga kurang suka dengan interaksi Genta dan Mama Ki di bab epilog. To me that’s very unusual :/', '2024-12-22'::date),
    ('Pulang', 5.0, 'Plotnya bagus, pesan yang disampaikan juga rapi. Aku sangat suka kutipan Alam, “Siapakah pemilik sejarah? Siapa yang menentukan siapa yang jadi pahlawan dan siapa yang penjahat? Siapa pula yang menentukan akurasi setiap peristiwa?”. 

Membaca kisah Dimas Suryo sang eksil politik yang terjebak di negeri orang membuatku ikut nelangsa. Rangkaian kata Bu Leila membuatku seolah tau bagaimana rasanya meskipun tidak pernah mengalaminya. Selain itu, kecintaan Dimas Suryo pada kisah Ekalaya dan Bima membuatku tertarik untuk membaca kisah Mahabarata, Ramayana, Drupadi, dan sejenisnya. 

Tapi aku sangat menyayangkan sikap Lintang menjelang akhir cerita. Karena ini buku pertama dari sebuah trilogi, aku harap di buku selanjutnya akan mengisahkan kejelasan cinta segitiga Lintang, Nara, dan Alam.', '2025-06-09'::date),
    ('Putih: Warna Kulit, Ras, dan Kecantikan di Indonesia Transnasional', 3.0, 'Hampir 2 bulan akhirnya aku menamatkan buku ini. Aku suka hal-hal yang berbau sejarah dan buku ini berhasil menguak sejarah kulit putih, khususnya di Indonesia. Terlepas dari itu, tata bahasa dan tulisan di dalamnya sangat akademis dan baku. Sangat susah bagiku untuk membaca lebih dari 10 halaman dalam sekali duduk karena pasti mengantuk. Bahkan tidak jarang aku membaca satu kalimat secara berulang-ulang demi memahami maknanya', '2025-03-10'::date),
    ('Rayhan & Angela', 0.5, 'Cringe bgtt', '2023-12-15'::date),
    ('Retied', 5.0, 'All time favorite!!!', '2024-08-02'::date),
    ('Salvation of a Saint', 4.0, 'Keren sih bisa kepikiran kayak gitu tapi aku ngerasa di buku ini penyelidikannya agak lamban…', '2026-04-26'::date),
    ('Satine', 3.0, 'Bercerita tentang dua orang dewasa yang karirnya melejit tapi komunikasi syuliiit….

Sebenernya ceritanya oke tapi endingnya nanggung banget duhh', '2026-04-29'::date),
    ('Sean & Valeria', 0.5, null, '2023-07-20'::date),
    ('Sebelum Berpisah', 2.0, 'Kayaknya buku ini bakal cuma 300an halaman kalo Sankara nikahnya sama Antari.

Demi apapun gua benci banget sama Agnita. Kayak… lo bisa ngga sih waras dikit?! Hampir di tiap romantic scenes dia selalu bikin turn off, entah tiba-tiba nyebut mantan Sankara lah, tiba-tiba bawa patriarki, aneh banget lo. Salut sama Sankara yang ngga ikutan gila, gua baca hampir 700 halaman stress mampus sama kelakuan  Agnita. Bahkan sampai punya anak pun tantrumnya ngga hilang. Bener-bener ngga ada character development.

Terus untuk issue politik, permasalahan dan penyelesaiannya ngga jelas banget. Okelah konteksnya adalah korupsi. Terus kenapa? Banyak plot holes buat topik ini.

Sebagai pembaca yang menganut no DNF, prinsip gua diuji banget sama buku ini wkwk', '2025-11-15'::date),
    ('Sekeping Hati', 4.5, '4.5 stars!', '2024-07-27'::date),
    ('Seni Mencintai', 2.0, 'I get the point tapi bahasannya muter-muter', '2026-08-22'::date),
    ('Serendipity', 3.0, 'Penyelesaian konfliknya terlalu dibuat-buat. Terkesan untuk memaksakan happy ending yang mana semua tokoh berbaikan. Tapi gaya penulisannya cukup bagus. Menurut saya cocok sebagai bacaan anak remaja.', '2024-02-09'::date),
    ('Sjahrir: Peran Besar Bung Kecil', 2.0, 'Tulisannya sukar dipahami. Banyak kejadian yang disebutkan berulangkali sehingga membingungkan. Menurut saya karena banyak tanggal-tanggal penting, lebih baik diceritakan dalam bentuk timeline yang runut. Tapi terlepas dari itu tetap menambah pengetahuan saya mengenai sejarah Indonesia', '2025-08-07'::date),
    ('Still…', 5.0, 'Bener-bener baca buku ini cuma dalam waktu kurang dari 3 jam saking serunya! Bacanya ikut nyesek :( tapi untungnya dapat ending yang sangat manis untuk Bima-Fani dan Rei-Langen.', '2025-05-12'::date),
    ('Summer in Seoul (Season #1)', 3.0, 'Easy to read and light. The plot is predictable', '2025-01-25'::date),
    ('Teka-Teki Gambar Aneh', 5.0, 'GONGGGG!!! KEREN BGTTT!!!
Plot twist nya bikin merinding gilaaa', '2026-04-13'::date),
    ('Teka-Teki Rumah Aneh', 5.0, 'Entertaining', '2026-01-13'::date),
    ('Tentang Suatu Tempat di Wilayah Kinki', 4.5, 'My first horror novel ever. Creepy-nya dapet even I googled ini fiksi atau enggak wkwkw. Revelationnya bagus cuma endingnya agak…. hmm… jadi cerita yang ditulis bohong tuh yang mana?', '2026-08-26'::date),
    ('The Alpha Girl’s Guide', 5.0, 'Pembahasannya ringan dan mudah dipahami. Bagian yang saya suka adalah kutipan dari Alpha Female yang tersebar di dalam buku dan wawancara dengan Alpha Female di akhir bab', '2023-09-15'::date),
    ('The Architecture of Love', 4.0, 'Jadi pengen ke New York', '2026-01-04'::date),
    ('The Fine Print (Dreamland Billionaires #1)', 3.0, 'the first half was fun but the rest was a bit off', '2026-02-08'::date),
    ('The First Frost (Book I)', 5.0, '“Apa permohonanmu?”
“Katanya kalau diucapkan nggak bakal terkabul?”
“Kalau kamu nggak memberitahuku… Bagaimana aku bisa mewujudkannya?”

WAS THE SMOOTHEST PICK-UP LINE EVER😩', '2026-05-10'::date),
    ('The Naked Traveler 2', 4.0, 'Saya suka ketika penulis menceritakan pengalaman sailing, diving, snorkeling, dan water sport lain, kemudian mendeskripsikan suasana alam dan kecantikan flora dan fauna yang ia temukan', '2025-07-26'::date),
    ('The Naked Traveler 3', 4.0, 'Ceritanya seru! Setiap babnya ngga panjang jadi ngga merasa bosan. Saya baca buku ini di tahun 2024 dan saya sangat mengapresiasi kegigihan Trinity pada waktu itu untuk bisa traveling dengan resource informasi yang terbatas. Tapi kekurangan buku ini adalah gambarnya yang kurang jelas karena dicetak di paperbook', '2024-06-08'::date),
    ('The Newcomer - Pembunuhan di Nihonbashi', 4.5, '⭐️4.5/5
Proses penyelidikan Detektif Kaga kali ini banyak mengungkap cerita yang heartwarming. Tapi sempet pusing juga karena banyak nama tokoh yang bermunculan di setiap chapternya 😂', '2025-12-22'::date),
    ('The Seven Year Slip', 5.0, 'At first, I thought the storyline would be predictable, but it turned out not to be entirely true. I liked how Clementine finally opened up about her feelings. Her traveling experiences with Analea was heartwarming as well as her relationship with Iwan', '2026-09-10'::date),
    ('The Vegetarian', 1.0, 'I don’t get why most people like this book. It’s frustrating and absurd', '2025-11-20'::date),
    ('Twisted Games (Twisted #2)', 3.75, '3.75 stars but I rounded it up.

It was quite boring in the middle of the book. However it finished with sweet ending', '2024-06-22'::date),
    ('Twisted Hate (Twisted #3)', 3.5, '3.5⭐️
I love Jules and Josh’s sense of humor. I think they are the most realistic ones, in terms of their background, among of all the couples in the Twisted series', '2024-07-20'::date),
    ('Twisted Lies (Twisted #4)', 5.0, 'Everything is so sweet', '2024-08-11'::date),
    ('Twisted Love (Twisted #1)', 4.0, 'This was my first Ana Huang’s book. Overall the story was good and the plot was unbelievable —Alex Volkov was the plot. Somehow the conflict was cliché but I still get the sparks of Ava and Alex.', '2024-05-18'::date),
    ('Untied', 4.0, 'Penulisannya ringan tapi konfliknya kayak roller coaster. Overall bagus!', '2023-06-06'::date),
    ('Wiji Thukul: Teka-Teki Orang Hilang', 5.0, 'Nama Wiji Thukul tidak asing bagi saya. Nama ini pertama kali saya dengar sejak saya berada di bangku sekolah menengah. Namun pada saat itu saya tidak tahu siapa dia. Pada waktu itu saya terlalu kecil untuk bisa memahami peristiwa kelam yang pernah terjadi di negeri ini. 

Setelah tumbuh dewasa dan memiliki ketertarikan untuk membaca, saya akhirnya mendapatkan literatur yang menarik. Thanks to Goodreads yang memunculkan buku ini sebagai rekomendasi setelah saya membaca buku Laut Bercerita.

Buku ini mengisahkan perjalanan Wiji Thukul yang berkarir sebagai seniman dan menjelaskan secara runut timeline dari awal karir hingga ia dinyatakan hilang di pertengahan 1998. Saya sangat berharap kelak Wiji Thukul dapat ditemukan dan kebenaran akan terungkap. Sangat miris melihat para penculik yang sekarang malah berada di atas langit. Semoga sejarah kelam ini tidak akan terulang', '2024-06-11'::date)
),
matched as (
  select b.id as book_id, g.rating, g.review, g.read_at
  from books b
  join goodreads g on lower(trim(b.title)) = lower(trim(g.title))
),
updated as (
  update reviews r
  set rating = m.rating,
      description = coalesce(m.review, r.description),
      read_at = coalesce(m.read_at, r.read_at),
      updated_at = now()
  from matched m
  where r.book_id = m.book_id
  returning r.book_id
),
inserted as (
  insert into reviews (book_id, rating, description, read_at)
  select m.book_id, m.rating, m.review, m.read_at
  from matched m
  where not exists (select 1 from reviews r where r.book_id = m.book_id)
  returning book_id
)
select
  (select count(*) from goodreads) as rows_in_file,
  (select count(*) from matched) as matched_books,
  (select count(*) from updated) as reviews_updated,
  (select count(*) from inserted) as reviews_added;

-- =============================================
-- 2026-12-05: Add ISBN and page count to books
-- Page count sets spine thickness on the shelf; ISBN is used to fetch synopses.
-- Data filled from the Goodreads export: see docs/data-imports/add-isbn-pages.sql
-- =============================================
alter table books add column if not exists isbn text;
alter table books add column if not exists page_count integer check (page_count > 0);


-- =============================================
-- 2026-12-05: Add blurb_source 
-- =============================================
alter table books add column if not exists blurb_source text;

-- =============================================
-- 2026-12-25: Add blurb_source 
-- =============================================
-- v1.2 Reading progress

-- 1. Start and finish dates on reading_status
alter table reading_status
  add column if not exists started_at date,
  add column if not exists finished_at date;

-- 2. Backfill finish dates from Goodreads read dates (books marked as read)
update reading_status rs
set finished_at = r.read_at::date
from (
  select book_id, max(read_at) as read_at
  from reviews
  where read_at is not null
  group by book_id
) r
where r.book_id = rs.book_id
  and rs.status = 'read'
  and rs.finished_at is null;

-- 3. One row per page update
create table if not exists reading_progress (
  id bigint generated always as identity primary key,
  book_id bigint not null references books(id) on delete cascade,
  page integer not null check (page > 0),
  logged_at timestamptz not null default now()
);

create index if not exists reading_progress_book_idx
  on reading_progress (book_id, logged_at desc);

-- 4. Owner-only access, like book_copies
alter table reading_progress enable row level security;

create policy "Owner manages reading progress"
  on reading_progress
  for all
  to authenticated
  using (auth.uid() = 'YOUR-USER-ID'::uuid)
  with check (auth.uid() = 'YOUR-USER-ID'::uuid);