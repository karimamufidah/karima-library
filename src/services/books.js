import { supabase } from "../supabase";

const STATUS_LABELS = {
  to_read: "To Be Read",
  currently_reading: "Reading",
  read: "Read",
  dnf: "Did not finish",
};

export async function getBooks() {
  const { data, error } = await supabase
    .from("books")
    .select(
      `
      id,
      title,
      cover,
      book_type,
      language,
      book_authors ( authors ( name ) ),
      page_count,
      blurb,
      blurb_source,
      goodreads_link,
      reviews ( rating, description, read_at ),
      reading_status ( status, started_at, finished_at ),
      reading_progress ( page, logged_at ),
      book_copies ( location, ownership_type ),
      book_tags ( tags ( name ) )
    `,
    )
    .order("title")
    // NEW: only the latest page update per book (owner-only, so empty for visitors)
    .order("logged_at", {
      referencedTable: "reading_progress",
      ascending: false,
    })
    .limit(1, { referencedTable: "reading_progress" });

  if (error) throw error;

  return data.map((book) => {
    // NEW: keep the whole reading_status row, not just the status
    const readingStatus = Array.isArray(book.reading_status)
      ? book.reading_status[0]
      : book.reading_status;
    const status = readingStatus?.status;

    const authorList = book.book_authors
      .map((link) => link.authors?.name)
      .filter(Boolean);

    const copies = book.book_copies ?? [];
    const locations = [
      ...new Set(copies.map((copy) => copy.location).filter(Boolean)),
    ];

    // A book can have several reviews; prefer one with written text
    const reviews = book.reviews ?? [];
    const review = reviews.find((r) => r.description) ?? reviews[0];

    // NEW: latest logged page, if any
    const latestProgress = book.reading_progress?.[0];

    return {
      id: book.id,
      title: book.title,
      cover: book.cover,
      bookType: book.book_type,
      language: book.language,
      authorList,
      author: authorList.join(", "),
      rating: review?.rating ?? null,
      review: review?.description ?? null,
      readAt: review?.read_at ?? null,
      pageCount: book.page_count,
      blurb: book.blurb,
      blurbSource: book.blurb_source,
      goodreadsLink: book.goodreads_link,
      statusCode: status ?? null,
      status: STATUS_LABELS[status] ?? null,
      startedAt: readingStatus?.started_at ?? null, // NEW
      finishedAt: readingStatus?.finished_at ?? null, // NEW
      currentPage: latestProgress?.page ?? null, // NEW
      lastLoggedAt: latestProgress?.logged_at ?? null, // NEW
      locations,
      copyCount: copies.length,
      tags: (book.book_tags ?? [])
        .map((link) => link.tags?.name)
        .filter(Boolean),
      isBorrowed:
        copies.length > 0 &&
        copies.every((copy) => copy.ownership_type === "borrowed"),
    };
  });
}

export async function addBook(book) {
  const { data, error } = await supabase.rpc("add_book", {
    p_title: book.title,
    p_authors: book.authors,
    p_book_type: book.bookType,
    p_status: book.status,
    p_location: book.location,
    p_ownership_type: book.ownershipType,
    p_condition: book.condition,
    p_cover: book.cover || null,
    p_language: book.language || null,
    p_is_gifted: book.isGifted,
    p_price: book.price === "" ? null : Number(book.price),
    p_currency: book.price === "" ? null : book.currency,
    p_buy_date: book.buyDate || null,
    p_store: book.store || null,
  });

  if (error) throw error;
  return data;
}

export async function updateBook(id, book) {
  const { error } = await supabase.rpc("update_book", {
    p_book_id: id,
    p_title: book.title,
    p_authors: book.authors,
    p_book_type: book.bookType,
    p_status: book.status,
    p_cover: book.cover || null,
    p_language: book.language || null,
  });

  if (error) throw error;
}

export async function deleteBook(id) {
  const { data, error } = await supabase
    .from("books")
    .delete()
    .eq("id", id)
    .select("id");

  if (error) throw error;
  if (!data || data.length === 0) {
    throw new Error("Book was not deleted. Are you logged in?");
  }
}

// Save the synopsis and where it came from; empty text clears both
export async function updateSynopsis(bookId, blurb, blurbSource) {
  const text = blurb.trim();
  const { data, error } = await supabase
    .from("books")
    .update({
      blurb: text || null,
      blurb_source: text ? blurbSource.trim() || null : null,
      updated_at: new Date().toISOString(),
    })
    .eq("id", bookId)
    .select("id");

  if (error) throw error;
  if (!data?.length) throw new Error("Synopsis was not saved.");
}
