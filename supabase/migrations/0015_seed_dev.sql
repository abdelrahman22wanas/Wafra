-- 0015_seed_dev.sql (dev/staging only)
insert into public.pharmacies
  (id, name, name_ar, address, address_ar, phone, latitude, longitude, is_mock, is_verified)
values
  ('ph_001', 'Al Nour Pharmacy', 'صيدلية النور',
   'Kafr Az-Zayyat, Gharbia', 'كفر الزيات، الغربية',
   '01000000001', 30.8300, 30.8100, true, true),
  ('ph_002', 'Al Shifa Pharmacy', 'صيدلية الشفاء',
   'Kafr Az-Zayyat, Gharbia', 'كفر الزيات، الغربية',
   '01000000002', 30.8320, 30.8120, true, true)
on conflict (id) do nothing;
