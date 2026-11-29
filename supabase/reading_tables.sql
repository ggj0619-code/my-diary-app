-- 독서 노트 앱용 테이블
-- books: 내가 읽는 책 / passages: 책에서 와닿은 문장과 내 생각

create table if not exists public.books (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  title text not null,
  author text,
  created_at timestamptz not null default now()
);

create table if not exists public.passages (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  book_id bigint not null references public.books(id) on delete cascade,
  quote text not null,      -- 와닿은 문장/구절
  page text,                -- 쪽수 (예: "123", "45-46")
  meaning text,             -- 이 문장의 의미
  thought text,             -- 나의 생각
  created_at timestamptz not null default now()
);

create index if not exists books_user_id_idx on public.books(user_id);
create index if not exists passages_user_id_idx on public.passages(user_id);
create index if not exists passages_book_id_idx on public.passages(book_id);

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
