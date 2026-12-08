# Saif Mini Mart POS

A bilingual (English/Urdu) starter web POS using React, Supabase, Netlify and camera barcode scanning.

## Included
- Email/password sign-in and account creation through Supabase Auth
- Dashboard with today's sales, product count, low-stock count and estimated gross profit
- Product list, create and delete
- POS cart, quantities, cash/other payment choice and atomic checkout
- Stock decrement on completed sale
- Expenses
- Sales history and basic reports
- English/Urdu toggle
- Camera barcode scanner (browser camera permission required); USB/Bluetooth scanners that type into the search box can also be used
- PKR currency display

## 1. Create the database
1. Open your Supabase project `Saif-mini-mart-pos`.
2. Open **SQL Editor** → **New query**.
3. Open `supabase/schema.sql`, copy all SQL, paste it into SQL Editor, then click **Run**.
4. Do not run the schema repeatedly unless you understand SQL migrations. It creates tables/policies and replaces the checkout function.

## 2. Configure the app
1. On a computer, extract this ZIP.
2. Copy `.env.example` to `.env`.
3. In Supabase open **Project Settings → API** (or API Keys).
4. Copy the Project URL into `VITE_SUPABASE_URL`.
5. Copy the `anon` / publishable key into `VITE_SUPABASE_ANON_KEY`.
6. Never put the `service_role` or secret key in this app.

## 3. Run locally
Install Node.js (LTS), then in the project folder run:
```bash
npm install
npm run dev
```
Open the local URL Vite prints.

## 4. Deploy to Netlify
1. Push this folder to a GitHub repository.
2. In Netlify choose **Add new site → Import an existing project** and connect that repository.
3. Build command: `npm run build`; publish directory: `dist`.
4. Add the two environment variables from `.env` in **Site configuration → Environment variables**.
5. Deploy.

## 5. Supabase Auth URL settings
In Supabase **Authentication → URL Configuration**:
- Site URL: set this to the final deployed Netlify site URL.
- Redirect URLs: add the final URL and `https://YOUR-SITE.netlify.app/**`.
Use the final site URL for the actual POS deployment, not the temporary password-reset test site unless that is where you deploy this app.

## Important limitations / next development
- This is a working starter, not a finished commercial POS. Test it with sample products before real transactions.
- Customers and suppliers menu entries are placeholders in this first version.
- Purchase entry, supplier balances, refunds/returns, receipt printer layout, user roles, tax settings, offline mode, backup/export, and full stock adjustment UI are not yet implemented.
- Sales checkout is handled by a database function to reduce stock consistently.
- Use HTTPS for camera barcode scanning. Browser camera permission is required.
- Back up your database before production use.
