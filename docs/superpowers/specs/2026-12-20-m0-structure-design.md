# M0: project location and folder structure (short design)

## Intent

Start milestone M0 from `CLAUDE.md` and give the repo a tidy, documented folder
structure, so sessions from the Android phone (Termux / cloud) and from Linux
share one map.

## Decisions

- **Location:** project lives at `~/projects/Codagame` (Termux home), not
  `/storage/emulated/0/...`. Shared Android storage has no symlinks or exec
  bits, so `npm install` (`node_modules/.bin`) breaks there. GitHub is the sync
  path to Linux and cloud sessions. The old copy of `CLAUDE.md` in shared
  storage is kept until the owner says to delete it.
- **Branch:** work on `m0-setup`; never commit to `main` directly.

## Approaches

| Approach | Trade-off | Verdict |
|---|---|---|
| Layer structure from `CLAUDE.md` §12, extended | Matches the spec; flat and easy to find | **Picked** |
| Feature folders (`src/features/lesson/...`) | Groups by feature, but conflicts with §12 and the rule against renaming big folders | Rejected |
| Monorepo (several packages) | Too heavy for a single-app MVP | Rejected |

## Structure

```
app/                      # Expo Router routes (§11)
  _layout.tsx index.tsx path.tsx auth.tsx settings.tsx +not-found.tsx
  lesson/[id]/index.tsx lesson/[id]/done.tsx
  project/[chapterId].tsx reward/[chapterId].tsx
src/
  components/ exercises/ sandbox/ checks/ lib/ store/ supabase/
  theme/                  # new: colors, spacing, 44px touch target
content/                  # lesson JSON (§7)
assets/                   # icons, splash (required by Expo)
supabase/migrations/ supabase/tests/   # tests = RLS tests
__tests__/                # mirrors src: lib/, checks/, content/
docs/superpowers/specs/   # design docs
CLAUDE.md PROGRESS.md DECISIONS.md README.md .env.example
app.json tsconfig.json eslint.config.js .prettierrc jest.config.js
```

Naming: components `PascalCase.tsx`, logic `camelCase.ts`, content
`kebab-case` with a numeric prefix (`01-what-is-html.json`).

Empty folders get `.gitkeep`. Route files in M0 are placeholders only; real
screens come in later milestones.

## Left to the builder

- Exact Expo SDK version (latest stable at install time).
- Lint/format config details, within ESLint + Prettier.
- `CLAUDE.md` §12 is extended with this tree and the naming rules.
