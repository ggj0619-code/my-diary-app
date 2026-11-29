// 카카오 책 검색으로 한국 책 표지를 찾아주는 Supabase Edge Function.
// 카카오 REST API 키는 Supabase 비밀값(KAKAO_REST_KEY)에만 두고, 브라우저에는 노출하지 않는다.
// 이 함수가 없거나 실패하면 앱은 Google Books 검색으로 대신 찾는다.

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });

  const key = Deno.env.get('KAKAO_REST_KEY');
  if (!key) return Response.json({ error: 'KAKAO_REST_KEY not set' }, { status: 500, headers: cors });

  const { query } = await req.json().catch(() => ({ query: '' }));
  if (!query || typeof query !== 'string') return Response.json({ books: [] }, { headers: cors });

  const url = 'https://dapi.kakao.com/v3/search/book?size=12&query=' + encodeURIComponent(query.slice(0, 100));
  const res = await fetch(url, { headers: { Authorization: 'KakaoAK ' + key } });
  if (!res.ok) return Response.json({ error: 'kakao ' + res.status }, { status: 502, headers: cors });

  const data = await res.json();
  const books = (data.documents ?? []).map((d: Record<string, unknown>) => ({
    title: d.title,
    author: ((d.authors as string[]) ?? []).join(', '),
    publisher: d.publisher,
    cover: d.thumbnail || null,
  }));
  return Response.json({ books }, { headers: cors });
});
