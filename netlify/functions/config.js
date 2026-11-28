// Exposes the PUBLIC Supabase URL + anon key to the browser at runtime.
// Set SUPABASE_URL and SUPABASE_ANON_KEY in Netlify > Site configuration > Environment variables.
// Never put the service_role key here.
exports.handler = async () => {
  const url = process.env.SUPABASE_URL;
  const anonKey = process.env.SUPABASE_ANON_KEY;

  if (!url || !anonKey) {
    return {
      statusCode: 500,
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ error: "SUPABASE_URL or SUPABASE_ANON_KEY is not set in Netlify." }),
    };
  }

  return {
    statusCode: 200,
    headers: { "Content-Type": "application/json", "Cache-Control": "public, max-age=300" },
    body: JSON.stringify({ url, anonKey }),
  };
};
