# CLAUDE.md

This repository holds two things:

- **`family_tree_app/`**: the main project, a Flutter family-tree app (شجرة العائلة) in Arabic and English. Nearly all work happens here.
- The repository root: the original Next.js + Prisma Netlify demo. Leave it alone unless asked.

The owner writes in Arabic. Answer in Arabic unless they write in another language.

## Permanent rule: everything lives in the repository

The owner asked for this as a standing rule. It applies to every change in every session.

The work must be continuable from **another account** linked to GitHub and Cloudflare, with nothing but this repository. So:

1. **Commit and push every change.** Push to the working branch before ending a turn, even small or unfinished work. Mark unfinished work as WIP in the commit message and in `family_tree_app/docs/HANDOFF.md`. Nothing may exist only in a container, a scratchpad, or a chat.
2. **Keep `family_tree_app/docs/HANDOFF.md` current** in the same commit as the change. Record:
   - what changed and why;
   - the current status;
   - anything left to do;
   - any decision the owner made (for example, "lists must sit inside the tree, not replace it").
3. **Scripts, not memory.** Every setup, build, test or deploy step must be a script in `family_tree_app/tool/` or documented here. If you discover a new step, add it.
4. **No secrets in the repository.** Tokens go in GitHub Actions secrets or the environment, never in files or commit messages.
5. **Pin tool versions.** The Flutter version is in `family_tree_app/.flutter-version`. Change it only deliberately, and check that analyze, test and build all still pass.

## Getting started on a fresh machine or account

```bash
cd family_tree_app
./tool/setup_flutter.sh                # installs the pinned Flutter into ~/flutter, runs pub get
export PATH="$HOME/flutter/bin:$PATH"
flutter analyze                        # must say "No issues found!"
flutter test                           # must say "All tests passed!"
./tool/build_web.sh                    # builds build/web, ready to upload
```

- `flutter gen-l10n` regenerates `lib/l10n/gen/` after editing `lib/l10n/app_ar.arb` or `app_en.arb`. Add every string to **both** files. Commit the generated files.
- Format only the files you changed (`dart format <files>`). Running `dart format lib` reformats unrelated files.

## Deploying the web app

**Read this before any deploy.**

- The live site is <https://shajarat-family-tree.pages.dev> (Cloudflare Pages). It is **private**, behind a login gate. Its current production deploy *is* the gate, which serves the app from deploy `90acdeb0`. Never delete that deploy.
- A normal deploy to the production branch **replaces the gate and opens the site to everyone**. After every deploy, re-apply the gate:
  1. Get the `site-gate` folder from the owner's private repository `mohammed-sulaiman/claude-code-project` (instructions in `site-gate/README.md`).
  2. Run `node apply.mjs shajarat-family-tree.pages.dev` there.
  3. Check that opening the site without logging in is refused, with the header `x-gate: 2`.
- **Netlify is closed.** The owner closed it on 2026-12-24. `shajarat-family-tree.netlify.app` now shows a "moved" page with a download of the old saved tree. Deploy to Cloudflare only. **Never deploy to Netlify** unless the owner asks for it explicitly.
- Deploy only when the owner asks.
- Builds: `./tool/build_web.sh`, then `./tool/deploy_cloudflare.sh` (needs `CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_ACCOUNT_ID` in the environment), then re-apply the gate as above. `tool/deploy_netlify.sh` exists only for an explicit request.
- GitHub Actions (`.github/workflows/family-tree.yml`) analyzes, tests and builds every push. Its deploy steps run only on `main`, and only if the deploy secrets are set in the repository. **Do not add those secrets** while the gate has to be re-applied by hand: an automatic deploy would open the site.

Cache headers: `web/_headers` (Cloudflare) and `web/netlify.toml` (Netlify) hold the same rule. Only the content-hashed `main.dart.*` files are cached long-term.

## Git workflow

- Work on a feature branch. Claude sessions are assigned one, such as `claude/family-tree-app-ydhrej`. Merge to `main` through a pull request with **squash** merge.
- Open or merge a pull request **only when the owner asks**. The usual question at the end of a change is: «هل أفتح طلب الدمج وأدمجه ثم أعيد النشر؟»
- After a squash merge, start the next change from the latest `main`.
- Only `gh api` (REST) works in Claude cloud sessions; `gh pr …` does not. Examples:
  - create a pull request: `gh api repos/OWNER/REPO/pulls -f title=… -f head=… -f base=main -f body=…`
  - squash-merge it: `gh api -X PUT repos/OWNER/REPO/pulls/N/merge -f merge_method=squash`
- Commit messages begin with `Family tree: …` and describe the change for the user.

## Architecture (family_tree_app/lib)

| Path | What it does |
|---|---|
| `models/models.dart` | Person, Union, ParentLink, Residence |
| `logic/tree_layout.dart` | `TreeLayoutEngine`: the hourglass layout around one or more focus people, mirrored for RTL. It **folds** wide groups into list cards. The folded groups are siblings, paternal and maternal uncles and aunts, and children. A group folds only when it is wider than the screen (`foldAbove`). An expanded group is shown as a **box** of cards (`boxColumns`). Rows have variable height; per-node sizes are in `TreeLayout.sizes`. |
| `logic/kinship.dart`, `relationship_names.dart` | Relationship path, kinship coefficient, mahram rules, and relationship names in Arabic and English |
| `logic/lineage.dart`, `dates.dart`, `gedcom.dart`, `summary.dart` | Lineage text, Hijri and Gregorian dates, GEDCOM import and export, card summary lines |
| `logic/text_search.dart` | `normalizeArabic`: Arabic-aware search (diacritics, alef forms, ة/ه, ى/ي, Arabic digits) |
| `state/` | Provider stores: `TreeStore` (data, focus, `expandedGroups`), `SettingsStore` (persisted settings, version 3), `AccountController` |
| `data/` | Local storage (SharedPreferences), the Supabase repository, the demo family |
| `services/` | Supabase setup, photos, face similarity, invitations and collaboration |
| `ui/widgets/tree_view.dart` | Draws the layout: pan and zoom, cards, `GroupListCard` and `GroupBoxCard` (in `family_lists.dart`) |
| `ui/screens/` | Home, details, settings, relationship calculator, map, and the other screens |

`supabase/` holds the database schema, row-level security policies and the face-similarity edge function. The setup steps are in `family_tree_app/README.md`.

## Checking a UI change

Tests are in `family_tree_app/test/`: logic, the layout engine, and widget tests using `pumpApp`. For visual checks:

1. Serve `build/web` locally.
2. Open it with Playwright (Chromium is preinstalled in Claude cloud sessions), emulating an iPhone 13.
3. Hide the Netlify badge iframe if you test against the live site.
4. Click buttons by their accessible name.
