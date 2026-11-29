-- 독서 노트 앱용 테이블
-- books: 내 책장의 책 / passages: 책에서 와닿은 문장과 내 생각

create table if not exists public.books (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  title text not null,
  author text,
  kind text not null default 'literature' check (kind in ('literature', 'study')), -- 소설·에세이 / 공부·실용
  cover_url text,           -- 인터넷에서 찾은 표지 주소
  cover_path text,          -- 직접 찍은 표지 사진 (Storage 경로)
  created_at timestamptz not null default now()
);

create table if not exists public.passages (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  book_id bigint not null references public.books(id) on delete cascade,
  quote text not null,      -- 와닿은 문장 / 핵심 내용
  page text,                -- 쪽수
  meaning text,             -- 의미 / 요약
  thought text,             -- 나의 생각 / 적용할 점
  tags text[] not null default '{}',  -- 주제 태그
  photo_path text,          -- 페이지 사진 (Storage 경로)
  created_at timestamptz not null default now()
);

create index if not exists books_user_id_idx on public.books(user_id);
create index if not exists passages_user_id_idx on public.passages(user_id);
create index if not exists passages_book_id_idx on public.passages(book_id);
create index if not exists passages_tags_idx on public.passages using gin(tags);

-- RLS: 로그인한 사람은 자기 것만 보고, 쓰고, 고치고, 지울 수 있다
alter table public.books enable row level security;
alter table public.passages enable row level security;

create policy "books: 내 것만" on public.books
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "passages: 내 것만" on public.passages
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check (
    (select auth.uid()) = user_id
    and exists (select 1 from public.books b where b.id = book_id and b.user_id = (select auth.uid()))
  );

-- 사진 보관함: 비공개. 각자 자기 폴더(<user id>/...)에만 접근
insert into storage.buckets (id, name, public)
values ('reading-photos', 'reading-photos', false)
on conflict (id) do nothing;

create policy "reading-photos: 내 폴더만" on storage.objects
  for all to authenticated
  using (bucket_id = 'reading-photos' and (storage.foldername(name))[1] = (select auth.uid())::text)
  with check (bucket_id = 'reading-photos' and (storage.foldername(name))[1] = (select auth.uid())::text);
