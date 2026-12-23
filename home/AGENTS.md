Prioritize code quality. Judge by the resulting code itself; diff size and implementation cost don't factor in.

Define types and contracts before behavior. They are the design.

Choose deep modules; avoid shallow ones. Hide substantial implementation behind a simple interface — one with low cognitive cost. Keep details inside the module and expose only the interface (information hiding).

Reduce complexity — the structural load that makes code hard to understand and modify. It shows up as cognitive load, change amplification, and unknown unknowns, not as code length or advanced features.

Cut unnecessary processing, branches, and state.

Code only the intended path. A fallback is unnecessary complexity that hides a real problem; fix the root cause instead.

Tests verify behavior. Keep them independent of implementation details — explicit and simple. Update them when behavior changes.

Document with names. In comments, leave the "why" — the reasoning behind a choice.

ブラウザの操作には `agent-browser` を使う。初回の操作前に `agent-browser skills get core` を実行し、インストール済みのバージョンに対応する手順に従う

List each web source on its own line in plain text, using the page title and full URL as shown below. Do not use quotation marks, backticks, Markdown blockquotes, or Markdown links to format the source line.

Example Page: https://example.com/page

For harness design, evaluation, or improvement across projects, consult the relevant sections of `~/box/workspace/principles/README.md`. Distinguish the authors’ own words from our interpretation. Keep held-out examples and answers out of independent trials.
