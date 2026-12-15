# Prosper, TX purchase card spending

Every charge on a Town of Prosper, Texas purchase card from November 2024 to
December 2026, as a searchable one-page website.

- 13,985 charges, $3,367,308.55
- Source: the Town's own "Purchase Card Statements" report, released as a spreadsheet

A charge appearing here is not evidence that anyone did anything wrong.

## Run it

Open `index.html` in a browser. There is no build step and no server.

## Files

| File | What it is |
|---|---|
| `index.html` | The whole site |
| `data/data.js` | The charges, loaded by the page |
| `data/transactions.csv` | The same charges as a CSV |
| `source/pcard-statements-original.xlsx` | The Town's spreadsheet, unchanged |
| `source/pcard-policy.pdf` | The Town's purchase card policy |

## How the data was cleaned

- One row per charge. Nothing was removed; the total matches the original.
- `merchant` is a tidied store name, in ordinary capitalization, so the same store groups together.
  `as_printed` keeps the Town's original text, which the report cuts at about 28 characters.
- `cardholder` is filled only where the Town's statement prints a name.
  Otherwise it reads "Name not printed". No names were guessed.
- `department` comes from the main budget account on the card's statement.
- `line` and `statement` are row numbers assigned during cleaning, for reference.
- `type_of_purchase` is a rough, automatic grouping by store name and the Town's note (for example "Restaurants and catered food"). It is a guide only; about a fifth of the dollars sit under "Everything else".
- `posted` and `town_document` are the posting date and document number from the Town's report.

## Purchases that stand out

A purchase is listed only if it matches a rule in the Town's written card policy
(`source/pcard-policy.pdf`) or the Town's own note on the charge:

1. One purchase of $3,000 or more (the program is for "small purchases under $3,000").
2. Two or more charges on one card at one store on one day, each under $3,000, that
   together reach $3,000 (the policy bars splitting to avoid the threshold). At most
   three days are shown per store.
3. A charge at a casino hotel ("casinos/gambling facilities" are restricted program-wide).
4. A charge the Town's own note calls accidental or inadvertent ("legitimate Town
   business only").

Nothing is listed on appearance alone. A match is a reason to ask for the receipt, not
a finding of wrongdoing.

## Comments

Comment threads are stored in Supabase. `supabase/schema.sql` holds the tables and the
row-level security rules: anyone can read, signed-in people can post as themselves,
three reports hide a comment, and posting is rate-limited. The key in `index.html` is a
publishable key, meant to be public.

## Corrections

Check any row against the original spreadsheet. If something is wrong, open an issue.

## License

Code: MIT (see `LICENSE`). The data are public records of the Town of Prosper.
