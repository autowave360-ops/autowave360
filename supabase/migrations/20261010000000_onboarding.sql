-- Sign-up questions: answers drivers and mechanics give while setting up
-- (car, how they drive, team size, training...). Stored as one JSON object on
-- the profile. Written only through save_my_onboarding.

alter table public.profiles add column if not exists onboarding jsonb not null default '{}'::jsonb;

create or replace function public.save_my_onboarding(p_answers jsonb)
returns void language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Not signed in'; end if;
  update public.profiles
     set onboarding = coalesce(p_answers, '{}'::jsonb), updated_at = now()
   where id = auth.uid();
end $$;

revoke all on function public.save_my_onboarding(jsonb) from public;
grant execute on function public.save_my_onboarding(jsonb) to authenticated;
