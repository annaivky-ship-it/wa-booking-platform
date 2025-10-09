-- Seed data for Flavor Entertainers
-- NOTE: The `user_id` values referenced here must correspond to
-- existing rows in the `auth.users` table.  Replace these UUIDs with
-- real user IDs after creating accounts in Supabase.

-- Insert sample performers
insert into public.performers (id, user_id, stage_name, bio, rate_base_cents, categories, whatsapp_number, is_available, media_urls)
values
  (uuid_generate_v4(), '00000000-0000-0000-0000-000000000001', 'Ruby', 'Lively and passionate entertainer from Perth.', 30000, ARRAY['GFE','Massage'], '+61411111111', true, ARRAY['/placeholder_light_gray_block.png']),
  (uuid_generate_v4(), '00000000-0000-0000-0000-000000000002', 'Jade', 'Sweet and adventurous companion.', 28000, ARRAY['Dinner','Companionship'], '+61411111112', false, ARRAY['/placeholder_light_gray_block.png']),
  (uuid_generate_v4(), '00000000-0000-0000-0000-000000000003', 'Sapphire', 'Elegant and refined experience.', 35000, ARRAY['GFE','Dinner'], '+61411111113', true, ARRAY['/placeholder_light_gray_block.png']),
  (uuid_generate_v4(), '00000000-0000-0000-0000-000000000004', 'Amber', 'Playful and energetic performer.', 25000, ARRAY['Massage','Strip Shows'], '+61411111114', true, ARRAY['/placeholder_light_gray_block.png']),
  (uuid_generate_v4(), '00000000-0000-0000-0000-000000000005', 'Scarlet', 'Charming and sophisticated.', 32000, ARRAY['GFE','Couples'], '+61411111115', false, ARRAY['/placeholder_light_gray_block.png']),
  (uuid_generate_v4(), '00000000-0000-0000-0000-000000000006', 'Pearl', 'Mysterious and captivating.', 30000, ARRAY['Virtual','Dinner'], '+61411111116', true, ARRAY['/placeholder_light_gray_block.png']);

-- Insert sample services
insert into public.services (id, name, category, description, unit, min_duration_min, base_price, active)
values
  (uuid_generate_v4(), 'GFE', 'GFE', 'Girlfriend experience', 'hour', 60, 30000, true),
  (uuid_generate_v4(), 'Massage', 'Massage', 'Relaxing massage session', 'hour', 60, 20000, true),
  (uuid_generate_v4(), 'Dinner Date', 'Companionship', 'Accompany you for dinner', 'hour', 120, 40000, true),
  (uuid_generate_v4(), 'Overnight', 'Companionship', 'Overnight stay', 'hour', 480, 150000, true),
  (uuid_generate_v4(), 'Strip Shows', 'Entertainment', 'Sensual strip show', 'minute', 30, 15000, true),
  (uuid_generate_v4(), 'Couples', 'GFE', 'Couples experience', 'hour', 60, 50000, true),
  (uuid_generate_v4(), 'Virtual Session', 'Virtual', 'Online virtual companionship', 'minute', 30, 10000, true),
  (uuid_generate_v4(), 'Companionship', 'Companionship', 'General companionship', 'hour', 60, 25000, true);

-- Additional services reflecting the updated price list
insert into public.services (id, name, category, description, unit, min_duration_min, base_price, active)
values
  -- Waitressing variants
  (uuid_generate_v4(), 'Skimpy Barmaid or Waitress', 'Waitressing', 'Skimpy barmaid or waitress in licensed venues (price negotiable)', 'hour', 60, 5000, true),
  (uuid_generate_v4(), 'Lingerie or Bikini Waitressing', 'Waitressing', 'Serve drinks/food in racy bikinis or lingerie at private parties', 'hour', 60, 12000, true),
  (uuid_generate_v4(), 'Topless Waitressing', 'Waitressing', 'Topless waitress serving with only booty shorts/panties or a gstring', 'hour', 60, 17000, true),
  (uuid_generate_v4(), 'Nude Waitressing', 'Waitressing', 'Fully naked waitressing—no bra or underwear', 'hour', 60, 27000, true),
  (uuid_generate_v4(), 'Lap Dances by Waitresses', 'Waitressing', 'Erotic lapdance by waitress at private parties', 'each', null, 10000, true),

  -- Strip show variants
  (uuid_generate_v4(), '10 minute G-String Strip Show', 'Strip Shows', 'Start in costume and strip down to a g-string with lapdance and audience interaction', 'minute', 10, 30000, true),
  (uuid_generate_v4(), '12 minute Nude Striptease', 'Strip Shows', 'Stripper goes fully nude (no open leg dancing)', 'minute', 12, 35000, true),
  (uuid_generate_v4(), '15 minute Hot Cream Strip Show', 'Strip Shows', 'Fully nude with body lotion and audience interaction', 'minute', 15, 40000, true),
  (uuid_generate_v4(), '20 minute Deluxe Hot Cream Show', 'Strip Shows', 'Hot cream strip show with fire or bath and extended performance', 'minute', 20, 45000, true),
  (uuid_generate_v4(), '25 minute Pearl Show', 'Strip Shows', 'Hot cream show including pearl insertion and audience participation', 'minute', 25, 50000, true),
  (uuid_generate_v4(), '25 minute Vibrator Show', 'Strip Shows', 'Hot cream show including use of a vibrator for insertion performance', 'minute', 25, 55000, true),
  (uuid_generate_v4(), '25 minute Fruit and Vegetable Show', 'Strip Shows', 'Hot cream show using fruits and vegetables for unique X‑rated performance', 'minute', 25, 60000, true),
  (uuid_generate_v4(), '30 minute Pearl and Vibrator Show', 'Strip Shows', 'Combination of pearl and vibrator show with deluxe hot cream performance', 'minute', 30, 65000, true),
  (uuid_generate_v4(), '35 minute The Works Show', 'Strip Shows', 'Complete show combining all features (hot cream, pearls, vibrators)', 'minute', 35, 70000, true),
  (uuid_generate_v4(), '40 minute Extended Deluxe XXX Works Show', 'Strip Shows', 'Extended deluxe XXX works show', 'minute', 40, 75000, true),
  (uuid_generate_v4(), '40+ minute Deluxe XXX Works Show + Fisting', 'Strip Shows', 'Deluxe XXX works show with fisting demonstration', 'minute', 40, 80000, true),
  (uuid_generate_v4(), '40+ minute Deluxe XXX Works Show + Squirting', 'Strip Shows', 'Deluxe XXX works show with squirting demonstration', 'minute', 40, 85000, true),
  (uuid_generate_v4(), '40+ minute Deluxe XXX Works Show + Anal', 'Strip Shows', 'Deluxe XXX works show with anal demonstration', 'minute', 40, 90000, true),
  (uuid_generate_v4(), '45+ minute Jaiden''s The Lot Show', 'Strip Shows', 'Deluxe XXX works show with fisting, squirting and anal (Jaiden''s full show)', 'minute', 45, 110000, true),
  (uuid_generate_v4(), 'Lesbian Duo Striptease or XXX Show (DUO)', 'Strip Shows', 'Double‑act striptease or XXX show (price is double the chosen show)', 'minute', 40, 120000, true),

  -- Pole show variants
  (uuid_generate_v4(), 'Pole Show (Skimpy)', 'Entertainment', 'Pole show ending with performer joining as drinks waitress, undressing to skimpy level', 'hour', 60, 50000, true),
  (uuid_generate_v4(), 'Pole Show (Topless)', 'Entertainment', 'Pole show ending with performer joining as drinks waitress, undressing to topless', 'hour', 60, 60000, true),
  (uuid_generate_v4(), 'Pole Show (Nude)', 'Entertainment', 'Pole show ending with performer joining as drinks waitress, undressing to nude', 'hour', 60, 75000, true),

  -- Add‑on services
  (uuid_generate_v4(), 'Jelly Wrestling Party Kit', 'Add Ons', 'Jelly wrestling kit for parties (bonuses to performers)', 'each', null, 15000, true),
  (uuid_generate_v4(), 'Glamour Cocktail Hostessing', 'Waitressing', 'Glamour cocktail hostessing', 'hour', 60, 8500, true);

-- Link performers to services with optional custom prices
-- (Using base prices; performers can customise later)
-- Link performers to services based on matching categories.
-- A performer will automatically offer any service whose `category` is present
-- in their `categories` array.  This simplifies the seed logic and ensures
-- new services are linked consistently.
insert into public.performer_services (id, performer_id, service_id, custom_price)
select uuid_generate_v4(), p.id, s.id, null
from public.performers p
join public.services s on s.category = any(p.categories);

-- Insert sample clients
insert into public.clients (id, user_id, full_name, email, phone, whatsapp_number)
values
  (uuid_generate_v4(), '00000000-0000-0000-0000-000000000010', 'Alice Client', 'alice@example.com', '+61422222222', '+61422222222'),
  (uuid_generate_v4(), '00000000-0000-0000-0000-000000000011', 'Bob Client', 'bob@example.com', '+61422222223', '+61422222223');

-- Insert sample bookings (pending)
-- Note: Adjust dates to current year when seeding
insert into public.bookings (id, client_id, performer_id, service_id, start_ts, end_ts, location, notes, status, total_amount_cents, deposit_cents, referral_cents)
select uuid_generate_v4(), c.id, p.id, s.id,
  now() + interval '3 days', now() + interval '3 days 2 hours', 'Perth CBD', 'Looking forward to meeting.', 'pending',
  s.base_price * 2, s.base_price * 2 * 0.15, s.base_price * 2 * 0.05
from public.clients c, public.performers p, public.services s
where c.full_name = 'Alice Client' and p.stage_name = 'Ruby' and s.name = 'GFE'
limit 1;