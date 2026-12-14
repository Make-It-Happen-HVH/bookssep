-- Bookssep: repeatable setup for the original Bookssep schema.
-- Preserves existing table rows. If the schema differs, errors roll back the transaction.
begin;
create table if not exists public.reader_access (user_id uuid primary key references auth.users(id) on delete cascade, birth_date date not null check (birth_date <= current_date), is_admin boolean not null default false);
create table if not exists public.books (id uuid primary key default gen_random_uuid(), title text not null, author text not null default '', genre text not null default '', description text not null default '', min_age integer not null check (min_age in (0,7,12,15,16,18)), published boolean not null default false, created_at timestamptz not null default now());
create table if not exists public.book_texts (book_id uuid primary key references public.books(id) on delete cascade, content text not null);
alter table public.reader_access enable row level security;
alter table public.books enable row level security;
alter table public.book_texts enable row level security;
revoke all on public.reader_access, public.books, public.book_texts from anon, authenticated;
grant select on public.reader_access to authenticated;
grant select on public.books, public.book_texts to anon, authenticated;
grant insert, update, delete on public.books, public.book_texts to authenticated;
drop policy if exists own_access on public.reader_access;
create policy own_access on public.reader_access for select to authenticated using (user_id = auth.uid());
create or replace function public.is_admin() returns boolean language sql stable security definer set search_path = '' as $$ select exists(select 1 from public.reader_access where user_id = auth.uid() and is_admin) $$;
create or replace function public.can_read(required_age integer) returns boolean language sql stable security definer set search_path = '' as $$ select required_age = 0 or public.is_admin() or exists(select 1 from public.reader_access where user_id = auth.uid() and birth_date <= (current_date - make_interval(years => required_age))::date) $$;
revoke all on function public.is_admin(), public.can_read(integer) from public;
grant execute on function public.is_admin(), public.can_read(integer) to anon, authenticated;
drop policy if exists catalogue on public.books;
create policy catalogue on public.books for select using (published or public.is_admin());
drop policy if exists manage_books on public.books;
create policy manage_books on public.books for all to authenticated using (public.is_admin()) with check (public.is_admin());
drop policy if exists read_content on public.book_texts;
create policy read_content on public.book_texts for select using (exists(select 1 from public.books b where b.id = book_id and (public.is_admin() or (b.published and public.can_read(b.min_age)))));
drop policy if exists manage_text on public.book_texts;
create policy manage_text on public.book_texts for all to authenticated using (public.is_admin()) with check (public.is_admin());
-- Atomic save: runs with caller permissions and RLS, not elevated privileges.
create or replace function public.save_book(p_id uuid,p_title text,p_author text,p_genre text,p_description text,p_age integer,p_published boolean,p_content text) returns uuid language plpgsql security invoker set search_path = '' as $$
declare bid uuid;
begin
 if not public.is_admin() then raise exception 'Administrator required'; end if;
 if p_id is null then insert into public.books(title,author,genre,description,min_age,published) values(p_title,p_author,p_genre,p_description,p_age,p_published) returning id into bid;
 else update public.books set title=p_title,author=p_author,genre=p_genre,description=p_description,min_age=p_age,published=p_published where id=p_id returning id into bid; end if;
 if bid is null then raise exception 'Book not found'; end if;
 insert into public.book_texts(book_id,content) values(bid,p_content) on conflict(book_id) do update set content=excluded.content;
 return bid;
end $$;
revoke all on function public.save_book(uuid,text,text,text,text,integer,boolean,text) from public;
grant execute on function public.save_book(uuid,text,text,text,text,integer,boolean,text) to authenticated;

commit;
