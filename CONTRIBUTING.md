# Contributing

Contributions to `asciiunits` are welcome.

## Development

```bash
bundle install
bundle exec rake ci      # full pipeline: tables, oracle, artifact, corpus, model, tests
bundle exec rspec        # specs only
```

The `rake ci` pipeline verifies the committed grammar artifacts, terminal
tables, oracle corpus and generated model against fresh runs. Changes to
`grammars/`, `tables/` or `artifacts/` must be regenerated with the
corresponding `rake <namespace>:regen` or `:compile` task and committed
together. Do not hand-edit generated files (for example
`lib/asciiunits/model/nodes.rb`).

## Pull Requests

- Branch from `main`; never commit or push directly to `main`.
- Keep changes focused and add or update specs for behavior changes.
- Run `bundle exec rspec` and, when the environment allows, `bundle exec rake ci`.
- Do not change gem dependency requirements without maintainer agreement.

By contributing, you agree to follow the project's
[Code of Conduct](CODE_OF_CONDUCT.md).
