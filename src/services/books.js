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
    .select(`
      id,
      title,
      cover,
      book_authors ( authors ( name ) ),
      reviews ( rating ),
      reading_status ( status )
    `)
    .order("title");

  if (error) throw error;

  return data.map((book) => {
    const status = Array.isArray(book.reading_status)
      ? book.reading_status[0]?.status
      : book.reading_status?.status;

    return {
      id: book.id,
      title: book.title,
      cover: book.cover,
      author: book.book_authors
        .map((link) => link.authors?.name)
        .filter(Boolean)
        .join(", "),
      rating: book.reviews?.[0]?.rating ?? null,
      status: STATUS_LABELS[status] ?? null,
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