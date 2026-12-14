# Bookssep — your online library

This is a static website plus a Supabase database. The site has no sample book content and does not include credentials. No build step is required.

## Setup
1. Create a project at https://supabase.com/dashboard. In SQL Editor, run `setup.sql` once in a new project.
2. In Authentication > Providers, disable public email signups (accounts are invite-only). Under Authentication > Users, create your own account with a strong password and confirmed email. Copy its UUID.
3. Run this SQL (replace UUID and date with your real values):
   ```sql
   insert into public.reader_access(user_id,birth_date,is_admin)
   values ('YOUR-USER-UUID','YYYY-MM-DD',true);
   ```
4. Copy the project URL and **publishable** key (or legacy anon key) into `config.js`. Never put a secret or service_role key into the website.
5. Upload index.html, style.css, app.js, config.js to a new GitHub repository. Enable Pages under Settings > Pages, deploy from the main branch root. You can also serve locally with `python3 -m http.server 8000` and visit http://localhost:8000.
6. Sign in, click Publish, fill in title, age, text and optional details, tick Published, and save. Untick Published to make a draft. Edit or delete from Manage books.

## Reader accounts and age limits
Anyone can read all-ages published books. For other books, create reader accounts in Supabase Authentication > Users, and only after checking age with a suitable method, add an approved birth date via SQL Editor:
```sql
insert into public.reader_access(user_id,birth_date,is_admin)
values ('READER-USER-UUID','YYYY-MM-DD',false);
```
Readers cannot insert/update their own birth date or admin flag. No automatic identity/age verification is included. Only collect age information with appropriate permission and minimise personal data; consider storing verified age eligibility instead of dates of birth for a public launch. If you're a minor, involve a parent/guardian in operating the service and handling reader data. Only post books you own or have permission to publish.

## Before making public
Test in an incognito browser and with a non-admin reader below the chosen age, one above it, and an account without a reader_access row. For each, attempt to read published restricted text via the UI and direct Supabase REST API (`/rest/v1/book_texts?select=*`, using your publishable key and the relevant user's access token if signed in). Disallowed rows must be absent; published all-ages text should be present. Confirm readers cannot write books, modify reader_access or call save_book. Check drafts are not visible to anyone except admin. Do not put restricted content in public descriptions. Authorized readers can still copy their own delivered text. No live deployment or database integration test has been performed here.
