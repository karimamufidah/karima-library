import { supabase } from "../supabase";
import { NOT_ON_GOODREADS } from "../constants";

async function getTagId(name) {
  const { data, error } = await supabase
    .from("tags")
    .select("id")
    .eq("name", name)
    .single();

  if (error) throw error;
  return data.id;
}

export async function setNotOnGoodreads(bookId, isNotOnGoodreads) {
  const tagId = await getTagId(NOT_ON_GOODREADS);

  if (isNotOnGoodreads) {
    const { error } = await supabase
      .from("book_tags")
      .upsert(
        { book_id: bookId, tag_id: tagId },
        { onConflict: "book_id,tag_id", ignoreDuplicates: true },
      );
    if (error) throw error;
  } else {
    const { error } = await supabase
      .from("book_tags")
      .delete()
      .eq("book_id", bookId)
      .eq("tag_id", tagId);
    if (error) throw error;
  }
}
