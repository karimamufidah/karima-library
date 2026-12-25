import { supabase } from "../supabase";

// Today's date in the user's time zone, as YYYY-MM-DD
function today() {
  return new Date().toLocaleDateString("en-CA");
}

// All page updates for one book, newest first
export async function getProgress(bookId) {
  const { data, error } = await supabase
    .from("reading_progress")
    .select("id, page, logged_at")
    .eq("book_id", bookId)
    .order("logged_at", { ascending: false });

  if (error) throw error;
  return data;
}

// Save a page update; the first update also sets the start date
export async function logProgress(bookId, page) {
  const { error } = await supabase
    .from("reading_progress")
    .insert({ book_id: bookId, page });
  if (error) throw error;

  // Only fills started_at when it is still empty
  const { error: statusError } = await supabase
    .from("reading_status")
    .update({ started_at: today() })
    .eq("book_id", bookId)
    .is("started_at", null);
  if (statusError) throw statusError;
}

// Mark a book as finished today
export async function finishBook(bookId) {
  const { data, error } = await supabase
    .from("reading_status")
    .update({ status: "read", finished_at: today() })
    .eq("book_id", bookId)
    .select("book_id");

  if (error) throw error;
  if (!data?.length) throw new Error("Reading status was not updated.");
}

// Remove a page update logged by mistake
export async function deleteProgress(progressId) {
  const { error } = await supabase
    .from("reading_progress")
    .delete()
    .eq("id", progressId);
  if (error) throw error;
}
