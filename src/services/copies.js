import { supabase } from "../supabase";

function toRow(values) {
  const hasPrice = values.price !== "" && values.price != null;
  return {
    location: values.location || null,
    ownership_type: values.ownershipType,
    condition: values.condition,
    is_gifted: values.isGifted,
    price: hasPrice ? Number(values.price) : null,
    currency: hasPrice ? values.currency : null,
    buy_date: values.buyDate || null,
    store: values.store?.trim() || null,
  };
}

export async function getCopies(bookId) {
  const { data, error } = await supabase
    .from("book_copies")
    .select("*")
    .eq("book_id", bookId)
    .order("created_at");

  if (error) throw error;
  return data;
}

export async function addCopy(bookId, values) {
  const { error } = await supabase
    .from("book_copies")
    .insert({ book_id: bookId, ...toRow(values) });

  if (error) throw error;
}

export async function updateCopy(id, values) {
  const { data, error } = await supabase
    .from("book_copies")
    .update({ ...toRow(values), updated_at: new Date().toISOString() })
    .eq("id", id)
    .select("id");

  if (error) throw error;
  if (!data?.length) throw new Error("Copy was not updated.");
}

export async function deleteCopy(id) {
  const { data, error } = await supabase
    .from("book_copies")
    .delete()
    .eq("id", id)
    .select("id");

  if (error) throw error;
  if (!data?.length) throw new Error("Copy was not deleted.");
}
