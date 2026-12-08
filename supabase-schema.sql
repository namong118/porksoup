-- 멤버 테이블
create table public.members (
  id uuid primary key default gen_random_uuid(),
  nickname text not null unique,
  created_at timestamptz default now()
);

-- 캐릭터 테이블
create table public.characters (
  id uuid primary key default gen_random_uuid(),
  member_id uuid references public.members(id) on delete cascade not null,
  name text not null,
  class text not null,
  role text not null check (role in ('dps', 'support')),
  created_at timestamptz default now()
);

-- 레이드 테이블
create table public.raids (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  size integer not null check (size in (4, 8)),
  day_of_week text check (day_of_week in ('월','화','수','목','금','토','일')),
  time text,
  created_at timestamptz default now()
);

-- 레이드-캐릭터 매핑 테이블
create table public.raid_characters (
  id uuid primary key default gen_random_uuid(),
  raid_id uuid references public.raids(id) on delete cascade not null,
  character_id uuid references public.characters(id) on delete cascade not null,
  unique(raid_id, character_id)
);

-- 주간 스케줄 테이블
create table public.weekly_schedules (
  id uuid primary key default gen_random_uuid(),
  member_id uuid references public.members(id) on delete cascade not null,
  week_start date not null,
  available_days text[] not null default '{}',
  note text,
  updated_at timestamptz default now(),
  unique(member_id, week_start)
);

-- 배너 갤러리 테이블
create table public.banner_gallery (
  id uuid primary key default gen_random_uuid(),
  url text not null,
  created_at timestamptz default now()
);

-- RLS 비활성화 (소규모 그룹용 — 전체 공개)
alter table public.members enable row level security;
alter table public.characters enable row level security;
alter table public.raids enable row level security;
alter table public.raid_characters enable row level security;
alter table public.weekly_schedules enable row level security;

create policy "전체 허용" on public.members for all using (true) with check (true);
create policy "전체 허용" on public.characters for all using (true) with check (true);
create policy "전체 허용" on public.raids for all using (true) with check (true);
create policy "전체 허용" on public.raid_characters for all using (true) with check (true);
create policy "전체 허용" on public.weekly_schedules for all using (true) with check (true);

alter table public.banner_gallery enable row level security;
create policy "전체 허용" on public.banner_gallery for all using (true) with check (true);

-- 마이그레이션: 일정 관리 탭 수정 잠금 (관리자별 비밀번호)
-- Supabase SQL Editor에서 한 번만 실행하세요.
alter table public.members add column if not exists is_admin boolean not null default false;
alter table public.members add column if not exists edit_password_hash text;

update public.members set is_admin = true where nickname in ('나몽', '계란');

-- 마이그레이션: 폭숲 앨범 탭 (이미지 + 댓글 + 이모지 반응)
-- Supabase SQL Editor에서 한 번만 실행하세요.
create table public.doodle_images (
  id uuid primary key default gen_random_uuid(),
  url text not null,
  member_id uuid references public.members(id) on delete cascade not null,
  created_at timestamptz default now()
);

create table public.doodle_comments (
  id uuid primary key default gen_random_uuid(),
  image_id uuid references public.doodle_images(id) on delete cascade not null,
  member_id uuid references public.members(id) on delete cascade not null,
  content text not null,
  created_at timestamptz default now()
);

create table public.doodle_reactions (
  id uuid primary key default gen_random_uuid(),
  image_id uuid references public.doodle_images(id) on delete cascade not null,
  member_id uuid references public.members(id) on delete cascade not null,
  emoji text not null,
  created_at timestamptz default now(),
  unique(image_id, member_id, emoji)
);

alter table public.doodle_images enable row level security;
alter table public.doodle_comments enable row level security;
alter table public.doodle_reactions enable row level security;

create policy "전체 허용" on public.doodle_images for all using (true) with check (true);
create policy "전체 허용" on public.doodle_comments for all using (true) with check (true);
create policy "전체 허용" on public.doodle_reactions for all using (true) with check (true);

-- 마이그레이션: 내 캐릭터 탭 - 캐릭터별 골드 받을 레이드 체크 (파티 편성용 raid_characters와는 별개)
-- Supabase SQL Editor에서 한 번만 실행하세요.
create table public.character_gold_raids (
  id uuid primary key default gen_random_uuid(),
  character_id uuid references public.characters(id) on delete cascade not null,
  raid_name text not null,
  created_at timestamptz default now(),
  unique(character_id, raid_name)
);

alter table public.character_gold_raids enable row level security;
create policy "전체 허용" on public.character_gold_raids for all using (true) with check (true);

-- 마이그레이션: 레이드 관리 - 레이드에 골드 종류(13개 고정 목록 중 하나) 수동 태그
-- character_gold_raids.raid_name과 동일한 형식("벨가르딘 하드" 등)으로 저장, 미지정이면 null
-- Supabase SQL Editor에서 한 번만 실행하세요.
alter table public.raids add column if not exists gold_tag text;

-- 마이그레이션: 관리자 비밀번호를 브라우저에서 읽을 수 없게 옮김 (2026-12-08)
-- Supabase SQL Editor에서 한 번만 실행하세요. **이 SQL을 실행한 뒤에 앱을 배포하세요.**
--
-- 이전 방식: members.edit_password_hash(솔트 없는 SHA-256)를 브라우저가 읽어 비교했다.
--   anon 키로 누구나 해시를 읽을 수 있어, 해시만 있으면 잠금을 풀 수 있었다.
-- 바뀐 방식: 해시는 member_secrets 에 bcrypt 로 두고 anon 은 이 테이블에 접근할 수 없다.
--   확인·설정은 아래 security definer 함수(RPC)로만 한다.
--   기존 SHA-256 해시는 legacy 칸으로 옮겨 두고, 관리자가 다음에 잠금을 풀 때 bcrypt 로 바꾼다.
--   (관리자가 비밀번호를 다시 설정할 필요 없음)
-- 한계: 이 사이트는 로그인이 없어서 레이드·일정 테이블 자체는 여전히 anon 이 쓸 수 있다.
--   잠금은 화면에서의 실수 방지용이다. README "보안 구조와 한계" 참고.

create extension if not exists pgcrypto with schema extensions;

create table if not exists public.member_secrets (
  member_id uuid primary key references public.members(id) on delete cascade,
  password_hash text,          -- bcrypt
  legacy_sha256 text,          -- 이전 방식 해시. 첫 잠금 해제 때 bcrypt 로 바뀌고 지워진다
  updated_at timestamptz default now()
);

-- RLS 는 켜고 정책은 두지 않는다 → anon/authenticated 는 읽기·쓰기 모두 불가
alter table public.member_secrets enable row level security;
revoke all on public.member_secrets from anon, authenticated;

insert into public.member_secrets (member_id, legacy_sha256)
select id, edit_password_hash from public.members where edit_password_hash is not null
on conflict (member_id) do nothing;

alter table public.members drop column if exists edit_password_hash;

-- is_admin 은 SQL Editor 에서만 바꿀 수 있게 막는다 (anon 이 자기 자신을 관리자로 만드는 것 방지)
create or replace function public.guard_member_admin()
returns trigger language plpgsql as $$
begin
  if current_user in ('anon', 'authenticated') then
    if tg_op = 'INSERT' then
      new.is_admin := false;
    elsif new.is_admin is distinct from old.is_admin then
      raise exception 'is_admin 은 변경할 수 없습니다';
    end if;
  end if;
  return new;
end $$;

drop trigger if exists guard_member_admin on public.members;
create trigger guard_member_admin before insert or update on public.members
  for each row execute function public.guard_member_admin();

-- 잠금 해제 토큰: bcrypt 해시에서 만든 값. 비밀번호가 바뀌면 토큰도 바뀌어 다른 기기의 해제 상태가 풀린다.
create or replace function public.edit_lock_token(p_hash text)
returns text language sql immutable
set search_path = public, extensions as $$
  select encode(extensions.digest(p_hash, 'sha256'), 'hex')
$$;
revoke all on function public.edit_lock_token(text) from public, anon, authenticated;

-- 현재 상태: { is_admin, has_password, unlocked }
create or replace function public.get_edit_lock_state(p_member_id uuid, p_token text)
returns json language plpgsql security definer
set search_path = public, extensions as $$
declare
  v_admin boolean;
  v_hash text;
  v_legacy text;
begin
  select is_admin into v_admin from members where id = p_member_id;
  select password_hash, legacy_sha256 into v_hash, v_legacy from member_secrets where member_id = p_member_id;
  return json_build_object(
    'is_admin', coalesce(v_admin, false),
    'has_password', v_hash is not null or v_legacy is not null,
    'unlocked', v_hash is not null and p_token is not null and p_token = edit_lock_token(v_hash)
  );
end $$;

-- 비밀번호 확인. 맞으면 잠금 해제 토큰, 틀리면 null.
create or replace function public.verify_edit_password(p_member_id uuid, p_password text)
returns text language plpgsql security definer
set search_path = public, extensions as $$
declare
  v_hash text;
  v_legacy text;
begin
  if not exists (select 1 from members where id = p_member_id and is_admin) then
    return null;
  end if;
  select password_hash, legacy_sha256 into v_hash, v_legacy from member_secrets where member_id = p_member_id;

  if v_hash is not null then
    if crypt(p_password, v_hash) = v_hash then
      return edit_lock_token(v_hash);
    end if;
    return null;
  end if;

  -- 이전 방식 해시와 맞으면 bcrypt 로 바꾼다
  if v_legacy is not null and v_legacy = encode(digest(p_password, 'sha256'), 'hex') then
    v_hash := crypt(p_password, gen_salt('bf'));
    update member_secrets set password_hash = v_hash, legacy_sha256 = null, updated_at = now()
      where member_id = p_member_id;
    return edit_lock_token(v_hash);
  end if;
  return null;
end $$;

-- 비밀번호 설정·변경. 처음 설정이면 p_current 는 무시. 성공하면 새 토큰, 실패하면 예외.
create or replace function public.set_edit_password(p_member_id uuid, p_current text, p_new text)
returns text language plpgsql security definer
set search_path = public, extensions as $$
declare
  v_has boolean;
  v_hash text;
begin
  if not exists (select 1 from members where id = p_member_id and is_admin) then
    raise exception '관리자가 아닙니다';
  end if;
  if p_new is null or length(p_new) < 4 then
    raise exception '4자 이상 입력하세요';
  end if;

  select (password_hash is not null or legacy_sha256 is not null) into v_has
    from member_secrets where member_id = p_member_id;

  if coalesce(v_has, false) and verify_edit_password(p_member_id, p_current) is null then
    raise exception '현재 비밀번호가 틀렸습니다';
  end if;

  v_hash := crypt(p_new, gen_salt('bf'));
  insert into member_secrets (member_id, password_hash, legacy_sha256, updated_at)
    values (p_member_id, v_hash, null, now())
    on conflict (member_id) do update
      set password_hash = excluded.password_hash, legacy_sha256 = null, updated_at = now();
  return edit_lock_token(v_hash);
end $$;

revoke all on function public.get_edit_lock_state(uuid, text) from public;
revoke all on function public.verify_edit_password(uuid, text) from public;
revoke all on function public.set_edit_password(uuid, text, text) from public;
grant execute on function public.get_edit_lock_state(uuid, text) to anon, authenticated;
grant execute on function public.verify_edit_password(uuid, text) to anon, authenticated;
grant execute on function public.set_edit_password(uuid, text, text) to anon, authenticated;
