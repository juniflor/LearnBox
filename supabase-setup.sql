-- Run this once in Supabase: SQL Editor > New query > paste > Run.

create table shared_sets (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  title text not null check (char_length(title) between 1 and 120),
  description text check (char_length(description) <= 500),
  author text check (char_length(author) <= 40),
  question_count int not null check (question_count between 1 and 2000),
  data jsonb not null check (octet_length(data::text) < 1500000),
  hidden boolean not null default false
);

create table set_reports (
  id bigint generated always as identity primary key,
  set_id uuid not null references shared_sets(id) on delete cascade,
  created_at timestamptz not null default now()
);

alter table shared_sets enable row level security;
alter table set_reports enable row level security;

-- Anyone can read visible sets and publish new ones. Nobody can edit or delete through the website.
create policy "read visible sets" on shared_sets for select using (not hidden);
create policy "anyone can publish" on shared_sets for insert with check (hidden = false);
create policy "anyone can report" on set_reports for insert with check (true);

-- A set with 5 or more reports is hidden automatically.
create or replace function hide_reported() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  update shared_sets set hidden = true
  where id = new.set_id and (select count(*) from set_reports where set_id = new.set_id) >= 5;
  return new;
end $$;

create trigger trg_hide_reported after insert on set_reports
for each row execute function hide_reported();
