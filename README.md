# AICON Partners Staff Portal

Two static sites sharing one Supabase project (database, auth, file storage):

- `apps/employee` for the daily report form, check in/out and personal history
- `apps/admin` for all reports, file downloads, attendance and filters
- `supabase/schema.sql` for tables, security rules, attendance functions and the private `report-files` bucket

## 1. Supabase
1. supabase.com > New project (pick the closest region, save the database password).
2. SQL Editor > New query > paste `supabase/schema.sql` > Run.
3. Authentication > Sign In / Providers > Email: keep "Allow new users to sign up" **on** and turn **off** "Confirm email", so employees can sign in right after creating their account.
4. Project Settings > API: copy the **Project URL** and the **anon / publishable key**.

## 2. Accounts
1. Employees create their own account on the employee site ("Create account": full name, email, password).
2. You: Authentication > Users > Add user > Create new user, tick **Auto Confirm User**. Then make yourself admin (SQL Editor):
   `update public.profiles set role='admin' where email='YOUR_EMAIL';`

## 3. Connect the sites
Edit `config.js` in **both** `apps/employee` and `apps/admin`: replace `YOUR_SUPABASE_URL` and `YOUR_SUPABASE_ANON_KEY`. Never put the `service_role` key anywhere in this project.

Optional local test: `npx serve apps/employee` (or `apps/admin`).

## 3b. Office check-in location
Employees can only check in near the office. Run `supabase/location-update.sql` once if you ran an older `schema.sql` (new installs already have it). Then in the admin site open **Office location**, stand at the office, press **Use my current location**, tick the box and **Save location**. Browsers need HTTPS and location permission (Vercel provides HTTPS).

## 4. GitHub
```
cd aicon-portal
git init && git add . && git commit -m "AICON staff portal"
git branch -M main
git remote add origin https://github.com/YOUR_USER/aicon-portal.git
git push -u origin main
```

## 5. Vercel (two projects, one repo)
1. vercel.com > Add New > Project > import the repo. Name it `aicon-employee`.
2. **Root Directory**: `apps/employee`. Framework Preset: Other. Leave build and output settings empty. Deploy.
3. Repeat: Add New > Project > same repo, name `aicon-admin`, Root Directory `apps/admin`. Deploy.
4. Every `git push` redeploys both.

Times use the Beirut timezone (`Asia/Beirut`); change it in `schema.sql` and `config.js` if needed.
